# Platforms

🌐 [Português](../../pt-br/platform/README.md) · [English](README.md)

A platform wires the core, the memories and the peripherals into something that runs. This repository has the ones in the table below and the [ten platforms](dez-plataformas.md) (four for tests, four with DE0-CV peripherals and two for the UART), which run the same `modular_sim_top` top.

## 1. Platforms

| Platform | Path | Description |
| :--- | :--- | :--- |
| [de0-cv](de0-cv.md) | `src/cyclone-v/de0-cv/` | The DE0-CV board (Cyclone V), with the BOOT_MEMORY in the core and the instruction memory and the SDRAM behind the caches |
| [de0-cv-emulated](de0-cv-emulated.md) | `src/cyclone-v/de0-cv-emulated/` | Simulation only, with the emulated instruction memory behind the FLASH controller |
| [de0-nano](../boards/de0-nano.md) | `src/cyclone-iv-e/de0-nano/` | The DE0-Nano board, with the reduced profile |
| [de10-lite](../boards/de10-lite.md) | `src/max-10/de10-lite/` | The DE10-Lite board (MAX 10) |
| [de2-115](../boards/de2-115.md) | `src/cyclone-iv-e/de2-115/` | The DE2-115 board, with the NOR FLASH and the SDRAM |
| [de2-115-n2](../boards/de2-115.md) | `src/cyclone-iv-e/de2-115-n2/` | The DE2-115 board, with every memory inside the FPGA |
| [doom](doom.md) | `src/cyclone-v/doom/` | The DE0-CV board with the instruction memory and the data memory in the SDRAM and 4:3 video, to run DOOM |
| [doom-de2-115](doom-de2-115.md) | `src/cyclone-iv-e/doom-de2-115/` | The `doom` platform on the DE2-115 board (Cyclone IV E) |
| [external-data](external-data.md) | `src/cyclone-v/external-data/` | The DE0-CV board, with the BOOT_MEMORY and the two-port instruction memory inside the FPGA and the SDRAM behind the data cache |
| [internal-mem](internal-mem.md) | `src/simulation/internal-mem/` | Simulation-only platform, with BOOT_MEMORY, instruction memory and data memory inside the FPGA |
| [modular](modular.md) | `src/simulation/modular/` | Configurable simulation top that covers the 9 valid combinations of internal or external instruction memory and data memory with and without instruction and data caches, with memories and caches sized in powers of two, and runs the programs of the Tests repository |
| [template](template.md) | `src/simulation/template/` | Minimal model platform (internal data memory and instruction memory, optional UART over JTAG, `rv32i` profile) that the new architecture guide copies |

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
| `template` | Only `rtl/` is its own |
| `modular` | Uses the simulation top and testbench of `Platform`, and has the memory variants in `variants/` |
| `external-data` | Keeps the Quartus project, the top and the synthesis and programming scripts in its own folder |
| `de0-cv`, `de0-cv-emulated` and `doom` | Keep the simulation top and the `.mif` images in their own folder |
| Boards with a generated project | `riscv-tools board generate` writes the Quartus project in `build/<platform>-<board>/` |

There are also two families of folders without a program of their own.

| Path | Content |
| :--- | :--- |
| `src/calibration/<board>/` | Platforms measured by the [calibration](../boards/calibracao.md) of the resource estimator |
| `src/periph-examples/<board>/` | Example platforms of the [external peripherals](../boards/perifericos-por-placa.md) |

The per-entity tests of the platforms' VHDL are in `tests/python/`, with the `tests.json` catalog that drives them.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
