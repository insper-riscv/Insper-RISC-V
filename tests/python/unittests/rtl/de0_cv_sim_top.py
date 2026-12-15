"""O topo de simulação da DE0-CV, com as memórias na SDRAM.

O programa tem um pedaço em cada região do mapa. A BOOT_MEMORY guarda
uma marca na memória de dados e salta para a memória de instruções; a
memória de instruções guarda outra marca, escreve no registrador do
display, tenta gravar nela mesma (a falha de acesso de causa 7 chega ao
tratador, e a memória de instruções não muda), copia o código da memória
de dados para a memória de dados e salta para ele; esse guarda a
terceira marca e escreve em `tohost`. O teste lê o chip pela porta de
depuração do modelo e confere as marcas, a falha, o display e a parada.
As imagens saem de `gen_de0_cv_images.py`.
"""

from typing import Any

import cocotb

from tests.python.gen_de0_cv_images import (
    BOOT_MARK,
    DATA_BASE,
    DISPLAY_VALUE,
    FLASH_MARK,
    INSTR_BASE,
    INSTR_END,
    MARK_WORD,
    PROTECTED_OFFSET,
    PROTECTED_VALUE,
    SDRAM_MARK,
    STORE_ACCESS_FAULT,
    TOHOST,
    WORD,
)
from tests.python.unittests.rtl.sdram_sim_common import sdram_word, start
from tests.python.unittests.rtl.sdram_sim_common import (
    wait_for_tohost as wait_for_word,
)
from tests.python.utils.checks import check

# Ciclos do núcleo até desistir de esperar o `tohost`.
TIMEOUT_CYCLES = 600_000
# A memória de dados começa dentro do chip logo depois da memória de
# instruções (INSTR_END do mapa).
DATA_CHIP_OFFSET = INSTR_END
# A palavra da memória de instruções que o programa tenta gravar.
PROTECTED_ADDRESS = INSTR_BASE + PROTECTED_OFFSET


def ram_word(address: int) -> int:
    """Return the chip word index of an address of the data memory.

    Parameters
    ----------
    address : int
        A byte address of the data memory in the map of the SoC.

    Returns
    -------
    int
        The index of the 32-bit word in the SDRAM chip.
    """
    return (DATA_CHIP_OFFSET + address - DATA_BASE) // WORD


TOHOST_WORD = ram_word(TOHOST)
BOOT_WORD = ram_word(DATA_BASE + WORD * MARK_WORD["boot"])
SDRAM_WORD = ram_word(DATA_BASE + WORD * MARK_WORD["data"])
FLASH_WORD = ram_word(DATA_BASE + WORD * MARK_WORD["instr"])
READBACK_WORD = ram_word(DATA_BASE + WORD * MARK_WORD["readback"])
CAUSE_WORD = ram_word(DATA_BASE + WORD * MARK_WORD["cause"])
TVAL_WORD = ram_word(DATA_BASE + WORD * MARK_WORD["tval"])


async def wait_for_tohost(dut: Any) -> None:
    """Wait until the program writes a nonzero value to tohost.

    Parameters
    ----------
    dut : Any
        The device under test.
    """
    await wait_for_word(dut, TOHOST_WORD, TIMEOUT_CYCLES)


@cocotb.test()
async def test_boot_flash_and_ram_code_run_and_stop_on_tohost(
    dut: Any,
) -> None:
    """Each region leaves its mark and the program stops on tohost."""
    await start(dut)
    await wait_for_tohost(dut)
    boot = await sdram_word(dut, BOOT_WORD)
    flash = await sdram_word(dut, FLASH_WORD)
    sdram = await sdram_word(dut, SDRAM_WORD)
    tohost = await sdram_word(dut, TOHOST_WORD)
    check(boot == BOOT_MARK, f"BOOT_MEMORY mark {boot:#x}")
    check(flash == FLASH_MARK, f"instruction memory mark {flash:#x}")
    check(sdram == SDRAM_MARK, f"data memory code mark {sdram:#x}")
    check(tohost == 1, f"tohost {tohost:#x}")


@cocotb.test()
async def test_a_store_to_the_flash_is_an_access_fault_and_changes_nothing(
    dut: Any,
) -> None:
    """The store faults with cause 7 and the word stays unchanged."""
    await start(dut)
    await wait_for_tohost(dut)
    cause = await sdram_word(dut, CAUSE_WORD)
    tval = await sdram_word(dut, TVAL_WORD)
    readback = await sdram_word(dut, READBACK_WORD)
    in_chip = await sdram_word(dut, PROTECTED_ADDRESS // WORD)
    check(cause == STORE_ACCESS_FAULT, f"mcause {cause:#x}, want 7")
    check(tval == PROTECTED_ADDRESS, f"mtval {tval:#x}")
    check(readback == PROTECTED_VALUE, f"read back {readback:#x}")
    check(in_chip == PROTECTED_VALUE, f"the chip holds {in_chip:#x}")


@cocotb.test()
async def test_the_display_register_takes_the_flash_write(dut: Any) -> None:
    """The write to the display slot reaches the display value."""
    await start(dut)
    await wait_for_tohost(dut)
    value = int(dut.o_display_value.value)
    check(value == DISPLAY_VALUE, f"display {value:#x}")
