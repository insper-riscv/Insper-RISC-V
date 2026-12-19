# Insper-RISC-V

🌐 [Português](README.md) · [English](README.en.md)

Insper-RISC-V is the top of the Insper RISC-V project, a 32-bit RISC-V SoC in VHDL that is **modular** and open source. The processor has a five-stage in-order pipeline. Core, memories and peripherals are independent modules, each in its own repository. This repository pins one version of each module and combines them into complete platforms, ready to simulate or to program into a board.

The same VHDL code serves three targets.

| Target | What exists today |
| :--- | :--- |
| FPGA | Examples for the seven boards (Terasic DE0-CV, DE2-115, DE0-Nano, DE0-Nano-SoC, DE10-Lite, DE10-Nano and Arduino MKR Vidor 4000), DOOM and FreeRTOS on the DE0-CV and the DE2-115 |
| ASIC | Project without a process library, with mask ROM and SRAM as black boxes and a structural check of the netlist. Synthesis for a process, layout and fabrication are up to the user |
| Simulation | GHDL and cocotb, without a board |

To assemble your own CPU or SoC, follow the steps of the [insper-riscv organization](https://github.com/insper-riscv).

![Pipeline diagram](https://raw.githubusercontent.com/insper-riscv/Core/main/docs/img/multi-stage-rv32m_pipeline_final-Pipeline.jpg)

## 1. What is in the SoC

A **platform** is a combination of core, memories and peripherals, described in a `platform.yaml` file. The **BOOT_MEMORY** is the startup memory, the **instruction memory** holds the program and the **data memory** holds the data.

| Part | What it offers |
| :--- | :--- |
| Base | RV32I (32 registers) or RV32E (16 registers) |
| Extensions | M or Zmmul, Zicsr, Zicntr, Zihpm, Zifencei, Zicclsm, Zimop, Zicond, Zihintntl, Zihintpause and Sscofpmf |
| Interrupts | Software and timer interrupts from the CLINT, external ones from the PLIC controller |
| Memories | BOOT_MEMORY inside the core; instruction and data memories wired directly to it or behind the bus, with optional caches |
| Peripherals | GPIO, timer, UART, display and the others of [Peripherals](https://github.com/insper-riscv/Peripherals) |

The `core` section of `platform.yaml` chooses the base and the extensions of each platform.

## 2. Getting started

The `Platform` submodule, with the modules it carries, comes with the clone.

```bash
git clone --recurse-submodules https://github.com/insper-riscv/Insper-RISC-V.git
cd Insper-RISC-V
make all
```

The tools come from the `ghcr.io/insper-riscv/ci-vhdl` image, the same one the continuous integration uses. `make all` runs the targets below, which can also be called one by one.

| Target | What it checks |
| :--- | :--- |
| `make paths` | The paths of `paths.yaml`, the shape of the tree and the board packages |
| `make check` | The build of the simulation tops, the board project of each platform, names repeated across repositories and the generated files |
| `make unit-tests` | The integration cocotb tests (SoC, interconnect and DOOM) and the memory map |
| `make formal` | The formal proofs of the interconnect |

The tests and proofs of each module run in its own repository.

## 3. Platforms

| Category | Folder | Content |
| :--- | :--- | :--- |
| Examples | `src/example/<board>/internal/` | Program and data in BRAM and every peripheral of the board that is not a memory |
| Examples | `src/example/<board>/external/` | Program and data in the external memories of the board behind the caches, with every peripheral |
| DOOM | `src/DOOM/<board>/` | DE0-CV and DE2-115, with video, keyboard and SD card |
| FreeRTOS | `src/FreeRTOS/<board>/` | DE0-CV and DE2-115, with compression and CLINT |
| Calibration | `src/calibration/<board>/` | Platforms measured by the calibration of the resource estimator |

The DE10-Nano and the DE0-Nano-SoC only have the `internal` example, because none of their external memories is wired to the FPGA. The platforms used by the tests and by the certification live in [`src/test/` of Platform](https://github.com/insper-riscv/Platform/tree/main/src/test), and the benchmarks in the [Benchmarks](https://github.com/insper-riscv/Benchmarks) repository. The [platform list](docs/en/platform/README.md) describes the files of each folder.

## 4. Running on a board

One `riscv-tools` command writes the Quartus project from `platform.yaml`, for instance the DE0-CV one with the external memories.

```bash
uv run riscv-tools --root . board generate --platform src/example/DE0-CV/external/platform.yaml --out build/de0-cv \
  --boards-dir Platform/boards --chips-dir Platform/Memory/chips --accept-inferred-pins --no-boot-image
```

The [board guide](docs/en/guide/placa.md) covers the other boards and running tests.

## 5. Repositories

Only `Platform` is a submodule of this repository; Common-Components, Core, Memory and Peripherals come through it, at `Platform/Common-Components`, `Platform/Core`, `Platform/Memory` and `Platform/Peripherals`.

| Repository | Responsibility |
| :--- | :--- |
| [Core](https://github.com/insper-riscv/Core) | The processor, organized by ISA extension |
| [Memory](https://github.com/insper-riscv/Memory) | Memories, caches, controllers and simulation models |
| [Peripherals](https://github.com/insper-riscv/Peripherals) | The peripherals and their tests |
| [Common-Components](https://github.com/insper-riscv/Common-Components) | Generic VHDL blocks |
| [Platform](https://github.com/insper-riscv/Platform) | SoC, external interconnect, boot, board packages, test platforms and program SDK |
| [Benchmarks](https://github.com/insper-riscv/Benchmarks) | Embench over the profiles of the processor |
| [Tools](https://github.com/insper-riscv/Tools) | `riscv-tools`, to build, simulate, program the board and verify |
| [Infra](https://github.com/insper-riscv/Infra) | Tool images and CI infrastructure |
| [Tests](https://github.com/insper-riscv/Tests) | Test programs and the flows that run them |
| [Certification](https://github.com/insper-riscv/Certification) | The official ACT4 suite (riscv-arch-test) |

## 6. Documentation

| Subject | Where to read |
| :--- | :--- |
| Step-by-step guides (board, new board, simulation, KPIs) | [docs/en/guide/](docs/en/guide/README.md) |
| Platforms, memory map, boot, runtime and program update | [docs/en/platform/](docs/en/platform/README.md) |
| Boards and FPGA project generation | [docs/en/boards/](docs/en/boards/README.md) |
| SoC | [docs/en/soc/soc.md](docs/en/soc/soc.md) |
| External interconnect | [docs/en/interconnect/ext_interconnect.md](docs/en/interconnect/ext_interconnect.md) |
| RISC-V conformance | [phase 1](docs/en/conformance/fase-1.md), [unprivileged](docs/en/conformance/riscv-nao-privilegiado.md) and [privileged](docs/en/conformance/riscv-privilegiado.md) |
| Diagnosed defects | [docs/en/bugs/](docs/en/bugs) |
| C, C++ and Rust programs of your own project | [Platform SDK](https://github.com/insper-riscv/Platform/tree/main/sdk) |
| Contributing | [CONTRIBUTING.en.md](CONTRIBUTING.en.md) |
| Authors and citation | [AUTHORS.en.md](AUTHORS.en.md) and [CITATION.cff](CITATION.cff) |

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](LICENSE), except [Platform/boards/mkr-vidor-4000](https://github.com/insper-riscv/Platform/blob/main/boards/mkr-vidor-4000/README.md), in the submodule, under GPL version 3.
