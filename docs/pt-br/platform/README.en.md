# Platforms

🌐 [Português](README.md) · [English](README.en.md)

A platform wires the core, the memories and the peripherals into something that runs. This repository has seven, plus the [ten platforms](../../en/platform/dez-plataformas.md) (four for tests, four on the FPGA and two for the UART), which run the same `modular_sim_top` top.

| Platform | Path | Description |
| :--- | :--- | :--- |
| [de0-cv](../../en/platform/de0-cv.md) | `src/cyclone-v/de0-cv/` | The DE0-CV board (Cyclone V), with the BOOT_MEMORY in the core and the FLASH and the SDRAM behind the caches |
| [doom](../../en/platform/doom.md) | `src/cyclone-v/doom/` | The DE0-CV board with the FLASH and the RAM in the SDRAM and 4:3 video, to run DOOM |
| [doom-de2-115](../../en/platform/doom-de2-115.md) | `src/cyclone-iv-e/doom-de2-115/` | The `doom` platform on the DE2-115 board (Cyclone IV E) |
| [external-data](../../en/platform/external-data.md) | `src/cyclone-v/external-data/` | The DE0-CV board, with the BOOT_MEMORY and the two-port FLASH inside the FPGA and the SDRAM behind the data cache |
| [internal-mem](../../en/platform/internal-mem.md) | `src/simulation/internal-mem/` | Simulation-only platform, with BOOT_MEMORY, FLASH and RAM inside the FPGA |
| [modular](../../en/platform/modular.md) | `src/simulation/modular/` | Configurable simulation top that covers the 16 combinations of internal or external ROM and RAM with and without instruction and data caches, with memories and caches sized in powers of two, and runs the programs of the Tests repository |
| [template](../../en/platform/template.md) | `src/simulation/template/` | Minimal model platform (internal RAM and ROM, optional UART over JTAG, `rv32i` profile) that the new architecture guide copies |

The documents common to both describe what the program sees.

| Document | Content |
| :--- | :--- |
| [memoria.md](../../en/platform/memoria.md) | BOOT_MEMORY, FLASH and RAM memory architecture |
| [boot.md](../../en/platform/boot.md) | Boot state, the picolibc `crt0` and `boot_memory.S` |
| [contrato-de-entrada.md](../../en/platform/contrato-de-entrada.md) | Entry contract between the BOOT_MEMORY and the firmware |
| [runtime.md](../../en/platform/runtime.md) | C runtime, platform file, `stdout` and Spike |
| [atualizacao-de-programa.md](../../en/platform/atualizacao-de-programa.md) | Replacing one program with another and the boot handoff between tests |
| [interrupcoes.md](../../en/platform/interrupcoes.md) | Machine interrupts: the PLIC, the sources of each peripheral and the registers of each event |
| [stepper-motor.md](../../en/platform/stepper-motor.md) | Wiring, register map, sequence and test for the 28BYJ-48 motor with ULN2003 |
| [timing/README.md](../../en/platform/timing/README.md) | Timing baseline (Fmax, critical paths), cycles per instruction and clock domain crossings of the `de0-cv` |

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
