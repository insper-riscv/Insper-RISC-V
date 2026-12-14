"""A boot memory da DE0-CV escolhe a banca de programa pelo cabeçalho.

O topo de simulação roda a `boot_memory.S` de verdade, cujas palavras
estão em `data/de0_cv_boot/images.json`, geradas por
`gen_de0_cv_boot_images.py`. Cada caso do arquivo é uma simulação:
`cases` escreve a imagem da BOOT_MEMORY e a da memória de instruções do
caso, com as duas bancas montadas pelo `riscv-tools flash-image pack` e
estragadas como o caso pede (uma banca mais nova, uma carga corrompida,
uma atualização interrompida com o cabeçalho apagado, as duas
inválidas), e o runner as passa como genéricos do topo. O programa da
banca que roda guarda uma marca na SDRAM, `a0 + 0x55` e `a1 + 0x66`; o
teste confere a marca, os registradores de entrada e, quando nenhuma
banca vale, que o núcleo fica parado no `rv32_wait_restart` sem rodar
nada.
"""

import json
import os
from pathlib import Path
from typing import Any

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

from tests.python.gen_de0_cv_images import DATA_BASE
from tests.python.unittests.rtl.de0_cv_sim_top import (
    TOHOST_WORD,
    ram_word,
    sdram_word,
)
from tests.python.unittests.rtl.sdram_sim_common import CLK_MEM_NS, CLK_NS
from tests.python.utils.checks import check

IMAGES = Path(__file__).parent / "data/de0_cv_boot/images.json"
POLL_CYCLES = 2000
TIMEOUT_CYCLES = 3_000_000
SETTLE_CYCLES = 4000
PARK_CYCLES = 150_000
PARK_SAMPLES = 8
WAIT_RESTART = 0x100
# A busca passa três instruções do desvio do laço, que é resolvido em
# EX e aplicado no ciclo seguinte.
WAIT_RESTART_END = 0x118
MARK_WORD = ram_word(DATA_BASE)
A0_WORD, A1_WORD = MARK_WORD + 1, MARK_WORD + 2
A0_SEEN, A1_SEEN = 0x55, 0x66
RESET_CYCLES = 5


def cases(build_dir: Path) -> list[dict[str, Any]]:
    """Write each case's instruction memory images and list the runs.

    Parameters
    ----------
    build_dir : Path
        Where the images are written.

    Returns
    -------
    list of dict of {str: Any}
        One simulation per case: its name, the image files as generics
        and the case in the environment.
    """
    content = json.loads(IMAGES.read_text())
    boot_path = build_dir / "boot_memory.hex"
    boot_path.write_text(hex_text(content["boot_memory"]))
    runs: list[dict[str, Any]] = []
    for case in content["cases"]:
        words: list[int] = []
        for bank in case["banks"].values():
            words += [0] * (bank["index"] - len(words))
            words += bank["words"]
        chip_path = build_dir / f"sdram-{case['name']}.hex"
        chip_path.write_text(hex_text(words or [0]))
        runs.append(
            {
                "name": case["name"],
                "parameters": {
                    "BOOT_MEMORY_FILE": str(boot_path),
                    "SDRAM_FILE": str(chip_path),
                },
                "env": {"BOOT_CASE": case["name"]},
                "wave": False,
            }
        )
    return runs


def hex_text(words: list[int]) -> str:
    """Format words as an image file, one hexadecimal word per line.

    Parameters
    ----------
    words : list of int
        The words.

    Returns
    -------
    str
        The text of the file.
    """
    return "".join(f"{word:08X}\n" for word in words)


async def wait_for_tohost(dut: Any) -> bool:
    """Wait for the program to write tohost.

    Parameters
    ----------
    dut : Any
        The device under test.

    Returns
    -------
    bool
        True when tohost became nonzero before the timeout.
    """
    waited = 0
    while waited < TIMEOUT_CYCLES:
        await ClockCycles(dut.i_clk, POLL_CYCLES)
        waited += POLL_CYCLES
        if await sdram_word(dut, TOHOST_WORD) != 0:
            return True
    return False


async def check_parked(dut: Any, name: str) -> None:
    """Check that no bank ran and the core waits in rv32_wait_restart.

    Parameters
    ----------
    dut : Any
        The device under test.
    name : str
        The case, for the messages.
    """
    await ClockCycles(dut.i_clk, PARK_CYCLES)
    for _ in range(PARK_SAMPLES):
        await ClockCycles(dut.i_clk, 7)
        address = int(dut.if_addr.value)
        check(
            WAIT_RESTART <= address < WAIT_RESTART_END,
            f"{name}: the core is at {address:#x}, not in rv32_wait_restart",
        )
    check(
        await sdram_word(dut, TOHOST_WORD) == 0, f"{name}: tohost was written"
    )
    mark = await sdram_word(dut, MARK_WORD)
    check(mark == 0, f"{name}: a program stored the mark {mark:#x}")


@cocotb.test()
async def test_the_boot_memory_chooses_the_bank(dut: Any) -> None:
    """The case of the environment boots the bank the policy says."""
    name = os.environ["BOOT_CASE"]
    case = next(
        c for c in json.loads(IMAGES.read_text())["cases"] if c["name"] == name
    )
    cocotb.start_soon(Clock(dut.i_clk, CLK_NS, unit="ns").start())
    cocotb.start_soon(Clock(dut.i_clk_mem, CLK_MEM_NS, unit="ns").start())
    dut.i_rst.value = 1
    dut.i_dbg_word_addr.value = 0
    await ClockCycles(dut.i_clk, RESET_CYCLES)
    dut.i_rst.value = 0
    await ClockCycles(dut.i_clk, SETTLE_CYCLES)
    if case["expect"] == "none":
        await check_parked(dut, name)
        return
    check(await wait_for_tohost(dut), f"{name}: no program wrote tohost")
    mark = await sdram_word(dut, MARK_WORD)
    check(
        mark == case["mark"],
        f"{name}: mark {mark:#x}, want {case['mark']:#x} "
        f"(bank {case['expect']})",
    )
    a0 = await sdram_word(dut, A0_WORD)
    a1 = await sdram_word(dut, A1_WORD)
    check(a0 == A0_SEEN, f"{name}: a0 + 0x55 is {a0:#x}, a0 was not 0")
    check(a1 == A1_SEEN, f"{name}: a1 + 0x66 is {a1:#x}, a1 was not 0")
