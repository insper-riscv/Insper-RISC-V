# Platforms

🌐 [Português](../../pt-br/platform/README.md) · [English](README.md)

A platform wires the core, the memories and the peripherals into something that runs. This repository has twelve, plus the [ten platforms](dez-plataformas.md) (four for tests, four on the FPGA and two for the UART), which run the same `modular_sim_top` top.

| Platform | Path | Description |
| :--- | :--- | :--- |
| [de0-cv](de0-cv.md) | `src/cyclone-v/de0-cv/` | The DE0-CV board (Cyclone V), with the BOOT_MEMORY in the core and the FLASH and the SDRAM behind the caches |
| [de0-cv-emulated](de0-cv-emulated.md) | `src/cyclone-v/de0-cv-emulated/` | Simulation only, with the emulated FLASH behind the FLASH controller |
| [de0-nano](../boards/de0-nano.md) | `src/cyclone-iv-e/de0-nano/` | The DE0-Nano board, with the reduced profile |
| [de10-lite](../boards/de10-lite.md) | `src/max-10/de10-lite/` | The DE10-Lite board (MAX 10) |
| [de2-115](../boards/de2-115.md) | `src/cyclone-iv-e/de2-115/` | The DE2-115 board, with the NOR FLASH and the SDRAM |
| [de2-115-n2](../boards/de2-115.md) | `src/cyclone-iv-e/de2-115-n2/` | The DE2-115 board, with every memory inside the FPGA |
| [doom](doom.md) | `src/cyclone-v/doom/` | The DE0-CV board with the FLASH and the RAM in the SDRAM and 4:3 video, to run DOOM |
| [doom-de2-115](doom-de2-115.md) | `src/cyclone-iv-e/doom-de2-115/` | The `doom` platform on the DE2-115 board (Cyclone IV E) |
| [external-data](external-data.md) | `src/cyclone-v/external-data/` | The DE0-CV board, with the BOOT_MEMORY and the two-port FLASH inside the FPGA and the SDRAM behind the data cache |
| [internal-mem](internal-mem.md) | `src/simulation/internal-mem/` | Simulation-only platform, with BOOT_MEMORY, FLASH and RAM inside the FPGA |
| [modular](modular.md) | `src/simulation/modular/` | Configurable simulation top that covers the 9 valid combinations of internal or external ROM and RAM with and without instruction and data caches, with memories and caches sized in powers of two, and runs the programs of the Tests repository |
| [template](template.md) | `src/simulation/template/` | Minimal model platform (internal RAM and ROM, optional UART over JTAG, `rv32i` profile) that the new architecture guide copies |

The documents common to the platforms describe what the program sees.

| Document | Content |
| :--- | :--- |
| [memoria.md](memoria.md) | BOOT_MEMORY, FLASH and RAM memory architecture |
| [boot.md](boot.md) | Boot state, the picolibc `crt0` and `boot_memory.S` |
| [contrato-de-entrada.md](contrato-de-entrada.md) | Entry contract between the BOOT_MEMORY and the firmware |
| [runtime.md](runtime.md) | C runtime, platform file, `stdout` and Spike |
| [atualizacao-de-programa.md](atualizacao-de-programa.md) | Replacing one program with another and the boot handoff between tests |
| [interrupcoes.md](interrupcoes.md) | Machine interrupts: the PLIC, the sources of each peripheral and the registers of each event |
| [stepper-motor.md](stepper-motor.md) | Wiring, register map, sequence and test for the 28BYJ-48 motor with ULN2003 |
| [timing/README.md](timing/README.md) | Timing baseline (Fmax, critical paths), cycles per instruction and clock domain crossings of the `de0-cv` |

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
