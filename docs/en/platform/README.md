# Platforms

🌐 [Português](../../pt-br/platform/README.md) · [English](README.md)

A platform wires the core, the memories and the peripherals into something that runs. This repository has the board examples, DOOM, FreeRTOS and the calibration. The test and simulation platforms live in `src/test/` of [Platform](https://github.com/insper-riscv/Platform), mounted as the `Platform/` submodule.

## 1. Platforms

| Platform | Path | Description |
| :--- | :--- | :--- |
| `internal` example | `src/example/<board>/internal/` | Program and data in BRAM behind the L1 caches, with the peripherals of the board that are not memories |
| `external` example | `src/example/<board>/external/` | Program and data in the external memories of the board (SDRAM, and on the DE2-115 also the NOR and the SRAM) behind the L1 caches |
| [DOOM](doom.md) | `src/DOOM/DE0-CV/` | The DE0-CV board with both memories in the SDRAM and 4:3 video |
| [DOOM on the DE2-115](doom-de2-115.md) | `src/DOOM/DE2-115/` | The DOOM platform on the DE2-115 board |
| FreeRTOS | `src/FreeRTOS/<board>/` | DE0-CV and DE2-115, with `Zca` and `Zcb`, a CLINT with a 10 MHz `mtime` and without the `A` extension |
| Calibration | `src/calibration/<board>/` | Platforms measured by the [calibration](../boards/calibracao.md) of the resource estimator |

The test platforms of Platform that the other texts refer to are documented in [de0-cv](de0-cv.md), [de0-cv-emulated](de0-cv-emulated.md), [internal-mem](internal-mem.md) and [modular](modular.md).

## 2. Common documents

The documents common to the platforms describe what the program sees.

| Document | Content |
| :--- | :--- |
| [memoria.md](memoria.md) | BOOT_MEMORY, instruction memory and data memory architecture |
| [boot.md](boot.md) | Boot state, the picolibc `crt0` and `boot_memory.S` |
| [contrato-de-entrada.md](contrato-de-entrada.md) | Entry contract between the BOOT_MEMORY and the firmware |
| [runtime.md](runtime.md) | C runtime, platform file, `stdout` and Spike |
| [atualizacao-de-programa.md](atualizacao-de-programa.md) | Replacing one program with another and the boot handoff between tests |
| [interrupcoes.md](interrupcoes.md) | Machine interrupts: the PLIC, the sources of each peripheral and the registers of each event |
| [stepper-motor.md](stepper-motor.md) | Wiring, register map, sequence and test for the 28BYJ-48 motor with ULN2003 |
| [timing/README.md](timing/README.md) | Timing baseline (Fmax, critical paths), cycles per instruction and clock domain crossings of the `de0-cv` |

## 3. Contents of a platform folder

| Folder or file | Content |
| :--- | :--- |
| `platform.yaml` | Memory map, core profile and the list of every handwritten copy of the map, checked by `riscv-tools check-memory-map` |
| `config.yaml` | `riscv-tools` configuration for toolchain, memory, Quartus and simulation |
| `config_pkg.vhd` and `*_map_pkg.vhd` | Elaboration constants and map in VHDL, generated from `platform.yaml` by `make generate` |
| `runtime/` | `.specs` file, boot code, linker script and the output and termination functions of the program |
| `rtl/` | Simulation top and modules of the platform itself |
| `quartus/` and `pll/` | Handwritten Quartus project and PLL IP |
| `testbench/` | cocotb testbench that decides PASS or FAIL of a program |

Each platform has only what it uses.

| Platform | Particularity of the folder |
| :--- | :--- |
| `internal-mem` | The Quartus project is in `quartus/` and its own modules in `rtl/` |
| `modular` | Uses the simulation top and testbench of `Platform`, and has the memory variants in `variants/` |
| `de0-cv`, `de0-cv-emulated` and `doom` | Keep the simulation top and the `.mif` images in their own folder |
| Boards with a generated project | `riscv-tools board generate` writes the Quartus project in `build/<platform>-<board>/` |

The per-entity tests of the platforms' VHDL are in `tests/python/`, with the `tests.json` catalog that drives them.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
