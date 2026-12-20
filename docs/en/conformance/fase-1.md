# Extensions and profiles of Phase 1

🌐 [Português](../../pt-br/conformance/fase-1.md) · [English](fase-1.md)

This document lists what the [Core](../../../Platform/Core/README.md) implements beyond the chapters detailed in the reports of the [unprivileged volume](riscv-nao-privilegiado.md) and of the [privileged volume](riscv-privilegiado.md), and the compatibility profiles a platform can declare. Each row points to the evidence in the Core that covers the extension.

## 1. Extensions

The evidence is cocotb entries of `tests/python/tests.json` and proofs in `formal/`, both in the Core.

| Group | Extensions | Switch in `config_pkg` | cocotb tests | Formal proofs |
| :--- | :--- | :--- | :--- | :--- |
| Multiplication and division | `M` and `Zmmul` | `ISA_M`, `ISA_ZMMUL` | `CoreMulDiv`, `CoreZmmul`, `MultDiv` | `muldiv_props.sv`, `muldiv_fusion_props.sv` |
| Bit manipulation | `B` (`Zba`, `Zbb`, `Zbs`), `Zbc`, `Zbkb`, `Zbkc`, `Zbkx` | `ISA_B`, `ISA_ZB*` | `CoreBitmanip`, `BitmanipUnits` | `bitmanip_props.sv`, `bitmanip_ex_props.sv` |
| Compressed | `C`, `Zca`, `Zcb`, `Zcmp`, `Zcmt`, `Zcmop`, `Zce` | `ISA_C`, `ISA_ZC*` | `CoreCompressed`, `CoreZcmp`, `CoreZcmt`, `ZcDecompressor` | `zcmt_sequencer_props.sv`, `fetch_aligner_props.sv` |
| Register pairs | `Zilsd` and `Zclsd` | `ISA_ZILSD`, `ISA_ZCLSD` | `ZilsdSequencer` | None of its own |
| User mode and protection | `U`, `Smpmp`, `Smepmp` | `ISA_U`, `PRIV_PMP_ENTRIES`, `ISA_SMEPMP` | `CsrUmodeBank`, `PmpCheck`, `PmpCheckSmepmp`, `PmpFetch` | `priv_props.sv`, `pmp_check_props.sv`, `pmp_bank_props.sv`, `trap_priv_props.sv` |
| Non-maskable interrupt | `Smrnmi` | `ISA_SMRNMI` | `CsrRnmiBank` | `rnmi_props.sv` |
| Debug | `Sdext` and `Sdtrig` | `ISA_SDEXT`, `ISA_SDTRIG` | `CoreSdext`, `CoreSdtrig`, `DebugCtrl` | `debug_ctrl_props.sv`, `csr_debug_bank_props.sv` |
| Trace | E-Trace (instructions and data) and N-Trace | `DBG_TRACE`, `DBG_TRACE_DATA` | `CoreETrace`, `CoreETraceData`, `CoreNTrace`, `CoreRhti` | `trace_pipe_props.sv`, `trace_retire_props.sv` |
| Memory ordering | `Ztso` | `ISA_ZTSO` | None of its own | None of its own |

`Ztso` holds because the hart executes in order and there is a single hart. The `A` extension is out of this phase. The line by line normative requirements of the extensions in this table are not detailed in the two reports; the comparison with the Sail reference model belongs to the [ACT4](https://github.com/insper-riscv/Certification) suite.

## 2. Debug and trace

The checks on the SoC run in [Platform](https://github.com/insper-riscv/Platform), on the `src/test/DEBUG` platform, and the ones of the core in Core.

| Item | Standard | What is checked |
| :--- | :--- | :--- |
| Debug Module and JTAG | RISC-V Debug 1.0 | The `riscv-tests/debug` suite and a GDB session through OpenOCD on the simulated SoC |
| Hart trace interface | RHTI 1.0 | Each event against the RVFI in every core test, including user mode with compressed instructions |
| Instruction trace | E-Trace 2.1 | The path rebuilt down to the line in C, C++ and Rust; without predictor or jump target cache, `etrace-decode` gives the same path |
| Data trace | E-Trace 2.1 | Address, size and value of each access, the address only and value only options and the reported loss |
| Instruction trace | N-Trace 1.0 | The path rebuilt down to the line, equal to the one of `nexrv` |
| Control | Trace Control Interface 1.0 | Configuration and readout by the debugger and by the hart itself |
| Connectors | `MIPI20` and `Mictor-38` | The pins of `de0-cv-trace` and `de2-115-trace` pass the board rules, and the simulated capture receives the calibration and decodes E-Trace and N-Trace |

Synthesis closure with the assigned pins and physical capture by a probe stay without a board measurement.

## 3. Profiles

A platform declares a profile in `core.riscv_profile`, and `riscv-tools` rejects a configuration that lacks a mandatory extension.

| Profile | Base | Mandatory extensions | Parameter |
| :--- | :--- | :--- | :--- |
| `RVI20U32` | RV32I | `M`, `Zca`, `Zicsr`, `Zicntr`, `Zihpm`, `Zifencei`, `Zicclsm`, `Ztso` | None |
| `MC100-32` | RV32I | Those of `RVI20U32`, machine interrupts and access faults | PMP with 16 or 64 entries |
| `MC200-32` | RV32I | Those of `MC100-32`, `Zba`, `Zbb`, `Zbs`, `Zcb`, `Zcmp`, `Zcmt` and `U` | PMP with 16 or 64 entries |

## 4. Where each profile is exercised

| Use | Where |
| :--- | :--- |
| Simulation of the SoC with the profile and the optional extensions | `tool/check.py` of [Platform](https://github.com/insper-riscv/Platform) |
| Performance with `C`, `Zce`, `B`, `MC100-32`, `MC200-32` and RV32E | Profiles of the [Benchmarks](https://github.com/insper-riscv/Benchmarks) repository |
| Architectural certification | [Certification](https://github.com/insper-riscv/Certification) repository |

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
