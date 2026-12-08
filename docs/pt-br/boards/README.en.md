# Boards

🌐 [Português](README.md) · [English](README.en.md)

Boards are data: one package per board, one family per device and a chip catalog, and the Tools generates everything that depends on them. To add a board, follow [../guide/adicionar-placa.md](../../en/boards/../guide/adicionar-placa.md).

## 1. Reference

| Document | Content |
| :--- | :--- |
| [arquitetura.md](../../en/boards/arquitetura.md) | Layers, regions and backends, contracts K1 to K9, region, backend and board matrix, RAM budget |
| [formato.md](../../en/boards/formato.md) | Fields of the `board.yaml` and the `pins.yaml` |
| [familias.md](../../en/boards/familias.md) | Fields and values of the device families |
| [plataforma-e-placa.md](../../en/boards/plataforma-e-placa.md) | `platform.yaml` fields that link the board, chip catalog and rules V1 to V19 |
| [geracao.md](../../en/boards/geracao.md) | What the Tools generates, the generated top, the PLL and the `.sdc`, compile and program |
| [identificacao-jtag.md](../../en/boards/identificacao-jtag.md) | How the Tools finds, chooses and locks the board |
| [cabimento.md](../../en/boards/cabimento.md) | Estimator, fit policy and confirmation by the fit |
| [calibracao.md](../../en/boards/calibracao.md) | Measured calibration tables of each family |
| [equivalencia-de0-cv.md](../../en/boards/equivalencia-de0-cv.md) | Equivalence of the generated DE0-CV with the hand-written one |
| [perifericos-por-placa.md](../../en/boards/perifericos-por-placa.md) | Pin roles of the external peripherals of each board, example platforms and shared pins |

## 2. Boards

[placas.md](../../en/boards/placas.md) has the table of the boards. Each board has its own page.

| Page | Board |
| :--- | :--- |
| [de0-cv.md](../../en/boards/de0-cv.md) | Terasic DE0-CV |
| [de2-115.md](../../en/boards/de2-115.md) | Terasic DE2-115 |
| [de0-nano.md](../../en/boards/de0-nano.md) | Terasic DE0-Nano |
| [de10-lite.md](../../en/boards/de10-lite.md) | Terasic DE10-Lite |
| [de10-nano.md](../../en/boards/de10-nano.md) | Terasic DE10-Nano and DE0-Nano-SoC |
| [mkr-vidor-4000.md](../../en/boards/mkr-vidor-4000.md) | Arduino MKR Vidor 4000 |

The DE0-CV platform is in [../platform/de0-cv.md](../../en/boards/../platform/de0-cv.md).

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
