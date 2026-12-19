"""Gera as imagens dos programas mínimos das plataformas de placa.

Uso, da raiz do repositório, com o ``riscv-tools`` da imagem
``dev_tools``:

    PYTHONPATH=. /opt/riscv-tools/riscv-tools/bin/python \
        tests/python/gen_platform_images.py

As plataformas ``fpga-*`` de ``Platform/src/test/board`` têm cada uma
a sua pasta em ``tests/python/unittests/rtl/data/platforms/``. A
BOOT_MEMORY salta para o início da memória de instruções
(``boot_to_rom.hex``) e a memória de instruções tem o programa a partir
dali. Todas rodam o programa mínimo (``rom_program.hex``), que guarda
0x5A na base da memória de dados, lê de volta, soma 1 e guarda o
resultado na palavra seguinte, e o ``board_program.hex``, das chaves,
botões e display. O mapa é o do ``platform.yaml`` de cada uma.
"""

from pathlib import Path

from riscv_tools.memory_map import load_platform, symbols

from tests.python.unittests.rtl.modular_common import FIRST
from tests.python.utils.rv32_asm import (
    T0,
    T1,
    T2,
    T3,
    T4,
    X0,
    addi,
    hex_lines,
    jal,
    lui,
    lw,
    sw,
)

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "tests/python/unittests/rtl/data/platforms"
T5 = 30
T6 = 31
# Valor que o programa das placas grava no display (HEX0 mostra 5).
DISPLAY_VALUE = 0x5A5
# Deslocamento, em bytes, do registrador de pinos sincronizados do GPIO.
GPIO_PINS = 0x24
# Marcador que fecha o programa; o teste o espera antes de conferir.
DONE = FIRST + 1
NOP = addi(X0, X0, 0)

BOARD = (
    "fpga-integrated",
    "fpga-external-instruction",
    "fpga-external",
)


def platform_dir(name: str) -> Path:
    """Return the folder of a platform.

    Parameters
    ----------
    name : str
        Platform name, which is the name of its folder.

    Returns
    -------
    Path
        The folder with the ``platform.yaml``.
    """
    return ROOT / "Platform/src/test/board" / name


def body(ram_hi20: int) -> list[int]:
    """Return the minimal program: store 0x5A, read, add 1, store.

    Parameters
    ----------
    ram_hi20 : int
        Upper 20 bits of the data memory base.

    Returns
    -------
    list of int
        The instructions, ending in a loop on itself.
    """
    return [
        lui(T0, ram_hi20),
        addi(T1, X0, FIRST),
        sw(T1, T0, 0),
        lw(T2, T0, 0),
        addi(T2, T2, 1),
        sw(T2, T0, 4),
        jal(X0, 0),
    ]


def board_body(
    ram_hi20: int, switches: int, keys: int, display: int
) -> list[int]:
    """Return the program of the switches, buttons and displays.

    It writes the display, reads the switches and the buttons through
    the synchronized pins of their GPIO, reads the display back and
    stores the three words at data memory+0, +4 and +8, and DONE at data
    memory+12.

    Parameters
    ----------
    ram_hi20 : int
        Upper 20 bits of the data memory base.
    switches, keys, display : int
        Bases of the three peripherals.

    Returns
    -------
    list of int
        The instructions, ending in a loop on itself.
    """
    return [
        lui(T0, ram_hi20),
        lui(T1, display >> 12),
        lui(T2, switches >> 12),
        lui(T3, keys >> 12),
        *[NOP] * 12,
        addi(T4, X0, DISPLAY_VALUE),
        sw(T4, T1, 0),
        lw(T5, T2, GPIO_PINS),
        sw(T5, T0, 0),
        lw(T5, T3, GPIO_PINS),
        sw(T5, T0, 4),
        lw(T6, T1, 0),
        sw(T6, T0, 8),
        addi(T4, X0, DONE),
        sw(T4, T0, 12),
        jal(X0, 0),
    ]


def write(folder: Path, name: str, words: list[int]) -> None:
    """Write one image.

    Parameters
    ----------
    folder : Path
        Folder of the platform.
    name : str
        File name.
    words : list of int
        The words of the image.
    """
    folder.mkdir(parents=True, exist_ok=True)
    (folder / name).write_text(hex_lines(words))


def main() -> None:
    """Write the images of the board platforms."""
    for name in BOARD:
        table = symbols(load_platform(platform_dir(name) / "platform.yaml"))
        instr_words = table["INSTR.base"] // 4
        ram_hi20 = table["DATA.base"] >> 12
        folder = DATA / name
        write(folder, "boot_to_rom.hex", [jal(X0, instr_words * 4)])
        write(folder, "rom_program.hex", [0] * instr_words + body(ram_hi20))
        program = board_body(
            ram_hi20,
            table["SWITCHES.base"],
            table["KEYS.base"],
            table["DISPLAY.base"],
        )
        write(folder, "board_program.hex", [0] * instr_words + program)


if __name__ == "__main__":
    main()
