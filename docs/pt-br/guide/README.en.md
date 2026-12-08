# Guides

🌐 [Português](README.md) · [English](README.en.md)

The guides explain how to do a task from start to end with this repository.

| Guide | What it is for |
| :--- | :--- |
| [placa.md](../../en/guide/placa.md) | Compile the Quartus project, program a board and run programs on it, with the rule of compiling and programming in the same shell |
| [adicionar-placa.md](../../en/guide/adicionar-placa.md) | Add a new board: sheet, board package, family and chip, platform, validator, calibration, levels N0 to N4 and JTAG identification |
| [simulacao.md](../../en/guide/simulacao.md) | Simulate the hardware top with the real Quartus memories in GHDL |
| [kpis.md](../../en/guide/kpis.md) | Generate and compare the KPI reports (clock, test coverage and supported instructions) |
| [nova-arquitetura.md](../../en/guide/nova-arquitetura.md) | Create a new platform from the model `src/simulation/template/`, from the memory map to certification and the board |

The platforms themselves, with memory map, boot and runtime, are in [../platform/](../../en/guide/../platform/README.md). The defects already diagnosed are in [../bugs/](../../en/guide/../bugs).

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
