"""Gera as imagens do teste do topo de simulação da DE0-CV.

Uso, da raiz do repositório:

    PYTHONPATH=. /opt/riscv-tools/riscv-tools/bin/python \
        tests/python/gen_de0_cv_images.py

O mapa é o do `platform.yaml` de `Platform/src/test/board/de0-cv`: a
SDRAM é um
chip só, com a memória de instruções no começo (o endereço dela no chip
é o do SoC) e a memória de dados depois dela. A imagem do chip
(`sdram.hex`, da palavra 0) tem só a memória de instruções, e o programa
roda assim:

- a BOOT_MEMORY guarda `BOOT_MARK` na palavra 0 da memória de dados e
  salta para a memória de instruções;
- a memória de instruções guarda `FLASH_MARK` na palavra 3, o valor
  `DISPLAY_VALUE` no registrador do display, instala um tratador de
  exceção, tenta gravar na própria memória de instruções (o núcleo tem
  `AccessFaults`, então é uma falha de acesso de causa 7 com o endereço
  em `mtval`, e o dado não muda), copia o código da memória de dados
  para a memória de dados e salta para ele;
- o código da memória de dados guarda `SDRAM_MARK` na palavra 2 e `1` em
  `tohost`, e fica em laço.

As imagens ficam em tests/python/unittests/rtl/data/de0_cv/.
"""

import sys
from pathlib import Path

# O riscv-tools vem da imagem do CI, fora do ambiente do projeto, e os
# testes cocotb importam este módulo no ambiente do uv.
IMAGE_PACKAGES = Path(
    "/opt/riscv-tools/riscv-tools/lib/python3.14/site-packages"
)
if IMAGE_PACKAGES.is_dir() and str(IMAGE_PACKAGES) not in sys.path:
    sys.path.append(str(IMAGE_PACKAGES))

from riscv_tools.memory_map import (  # noqa: E402  # pylint: disable=C0413
    load_platform,
    symbols,
)

from tests.python.utils.rv32_asm import (  # noqa: E402  # pylint: disable=C0413
    T0,
    T1,
    T2,
    T3,
    T4,
    X0,
    addi,
    csrrs,
    csrrw,
    hex_lines,
    jal,
    jalr,
    lui,
    lw,
    mret,
    sw,
)

DATA = Path(__file__).resolve().parent / "unittests/rtl/data/de0_cv"
ROOT = Path(__file__).resolve().parents[2]
MAP = symbols(
    load_platform(ROOT / "Platform/src/test/board/de0-cv/platform.yaml")
)
INSTR_BASE = MAP["INSTR.base"]
INSTR_END = MAP["INSTR.end"]
DATA_BASE = MAP["DATA.base"]
TOHOST = MAP["tohost.base"]
DISPLAY_BASE = MAP["DISPLAY.base"]
# Onde o código da memória de dados começa, 4 KiB depois da base da
# memória de dados.
RAM_CODE_OFFSET = 0x1000
# Onde o tratador de exceção fica na memória de instruções, depois do
# programa.
HANDLER_OFFSET = 0x800
# A palavra protegida da memória de instruções que o programa tenta
# gravar, e o que a imagem guarda nela.
PROTECTED_OFFSET = 0x1000
PROTECTED_VALUE = 0xC0FFEE11
STORE_VALUE = 0x7B
BOOT_MARK = 0xB0
FLASH_MARK = 0xF1
SDRAM_MARK = 0x5D
DISPLAY_VALUE = 0x123
# Palavras da memória de dados (índice a partir da base) que o programa
# preenche.
MARK_WORD = {
    "boot": 0,
    "data": 2,
    "instr": 3,
    "readback": 4,
    "cause": 5,
    "tval": 6,
}
STORE_ACCESS_FAULT = 7
CSR_MTVEC, CSR_MEPC, CSR_MCAUSE, CSR_MTVAL = 0x305, 0x341, 0x342, 0x343
BITS_LOW = 12
LOW_MASK = (1 << BITS_LOW) - 1
SIGN_BIT = 1 << (BITS_LOW - 1)
WORD = 4


def load_address(rd: int, address: int) -> list[int]:
    """Return the instructions that put an address in a register.

    Parameters
    ----------
    rd : int
        Destination register.
    address : int
        The 32-bit address.

    Returns
    -------
    list of int
        A lui and, when the low bits are not zero, an addi that
        compensates the sign extension of the immediate.
    """
    low = address & LOW_MASK
    high = address >> BITS_LOW
    if low & SIGN_BIT:
        high += 1
        low -= 1 << BITS_LOW
    words = [lui(rd, high & 0xFFFFF)]
    if low:
        words.append(addi(rd, rd, low))
    return words


def store_value(address: int, value: int) -> list[int]:
    """Return the instructions that store a small value at an address.

    Parameters
    ----------
    address : int
        Where to store.
    value : int
        The value, at most 11 bits.

    Returns
    -------
    list of int
        The instructions, using t0 for the address and t1 for the value.
    """
    return [*load_address(T0, address), addi(T1, X0, value), sw(T1, T0, 0)]


def store_word(address: int, value: int) -> list[int]:
    """Return the instructions that store a 32-bit value at an address.

    Parameters
    ----------
    address : int
        Where to store.
    value : int
        The value.

    Returns
    -------
    list of int
        The instructions, using t0 for the address and t1 for the value.
    """
    return [
        *load_address(T0, address),
        *load_address(T1, value),
        sw(T1, T0, 0),
    ]


def ram_code() -> list[int]:
    """Return the program that runs from the data memory.

    Returns
    -------
    list of int
        The mark in the data memory, `tohost` and the loop.
    """
    return [
        *store_value(DATA_BASE + WORD * MARK_WORD["data"], SDRAM_MARK),
        *store_value(TOHOST, 1),
        jal(X0, 0),
    ]


def handler() -> list[int]:
    """Return the exception handler that records the cause.

    Returns
    -------
    list of int
        It stores `mcause` and `mtval` in the data memory, steps `mepc`
        over the instruction that faulted and returns.
    """
    return [
        *load_address(T4, DATA_BASE),
        csrrs(T3, CSR_MCAUSE, X0),
        sw(T3, T4, WORD * MARK_WORD["cause"]),
        csrrs(T3, CSR_MTVAL, X0),
        sw(T3, T4, WORD * MARK_WORD["tval"]),
        csrrs(T3, CSR_MEPC, X0),
        addi(T3, T3, WORD),
        csrrw(X0, CSR_MEPC, T3),
        mret(),
    ]


def flash_program() -> list[int]:
    """Return the main program of the instruction memory.

    Returns
    -------
    list of int
        The marks, the protected store, the copy of the data memory code
        and the jump to it.
    """
    protected = INSTR_BASE + PROTECTED_OFFSET
    words = [
        *store_value(DATA_BASE + WORD * MARK_WORD["instr"], FLASH_MARK),
        *store_value(DISPLAY_BASE, DISPLAY_VALUE),
        *load_address(T0, INSTR_BASE + HANDLER_OFFSET),
        csrrw(X0, CSR_MTVEC, T0),
        *store_value(protected, STORE_VALUE),
        *load_address(T0, protected),
        lw(T1, T0, 0),
        *load_address(T2, DATA_BASE),
        sw(T1, T2, WORD * MARK_WORD["readback"]),
    ]
    for index, word in enumerate(ram_code()):
        words += [
            *load_address(T0, DATA_BASE + RAM_CODE_OFFSET + WORD * index),
            *load_address(T1, word),
            sw(T1, T0, 0),
        ]
    words += [*load_address(T0, DATA_BASE + RAM_CODE_OFFSET), jalr(X0, T0, 0)]
    return words


def chip_image() -> list[int]:
    """Return the chip image, with the instruction memory at word 0.

    Returns
    -------
    list of int
        The words of the chip, the instruction memory at its own
        address.

    Raises
    ------
    ValueError
        If the main program runs into the handler.
    """
    program = flash_program()
    if WORD * len(program) > HANDLER_OFFSET:
        message = "the main program of the instruction memory is too long"
        raise ValueError(message)
    words = [0] * (INSTR_BASE // WORD)
    words += program
    words += [0] * ((HANDLER_OFFSET - WORD * len(program)) // WORD)
    words += handler()
    words += [0] * (
        (PROTECTED_OFFSET - HANDLER_OFFSET - WORD * len(handler())) // WORD
    )
    words.append(PROTECTED_VALUE)
    return words


def write(name: str, words: list[int]) -> None:
    """Write one image.

    Parameters
    ----------
    name : str
        File name inside the data folder.
    words : list of int
        The words of the image.
    """
    DATA.mkdir(parents=True, exist_ok=True)
    (DATA / name).write_text(hex_lines(words))


def main() -> None:
    """Write the images."""
    boot = store_value(DATA_BASE, BOOT_MARK)
    boot.append(jal(X0, INSTR_BASE - WORD * len(boot)))
    write("boot_memory.hex", boot)
    write("sdram.hex", chip_image())
    (DATA / "flash.hex").unlink(missing_ok=True)


if __name__ == "__main__":
    main()
