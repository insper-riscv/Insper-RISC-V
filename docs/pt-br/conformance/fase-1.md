# Extensões e perfis da Fase 1

🌐 [Português](fase-1.md) · [English](../../en/conformance/fase-1.md)

Este documento lista o que o [Core](../../../Platform/Core/README.md) implementa além dos capítulos detalhados nos relatórios do [volume não privilegiado](riscv-nao-privilegiado.md) e do [volume privilegiado](riscv-privilegiado.md), e os perfis de compatibilidade que uma plataforma pode declarar. Cada linha aponta a evidência do Core que cobre a extensão.

## 1. Extensões

As evidências são entradas cocotb de `tests/python/tests.json` e provas de `formal/`, as duas no Core.

| Grupo | Extensões | Chave no `config_pkg` | Testes cocotb | Provas formais |
| :--- | :--- | :--- | :--- | :--- |
| Multiplicação e divisão | `M` e `Zmmul` | `ISA_M`, `ISA_ZMMUL` | `CoreMulDiv`, `CoreZmmul`, `MultDiv` | `muldiv_props.sv`, `muldiv_fusion_props.sv` |
| Manipulação de bits | `B` (`Zba`, `Zbb`, `Zbs`), `Zbc`, `Zbkb`, `Zbkc`, `Zbkx` | `ISA_B`, `ISA_ZB*` | `CoreBitmanip`, `BitmanipUnits` | `bitmanip_props.sv`, `bitmanip_ex_props.sv` |
| Comprimidas | `C`, `Zca`, `Zcb`, `Zcmp`, `Zcmt`, `Zcmop`, `Zce` | `ISA_C`, `ISA_ZC*` | `CoreCompressed`, `CoreZcmp`, `CoreZcmt`, `ZcDecompressor` | `zcmt_sequencer_props.sv`, `fetch_aligner_props.sv` |
| Pares de registradores | `Zilsd` e `Zclsd` | `ISA_ZILSD`, `ISA_ZCLSD` | `ZilsdSequencer` | Nenhuma própria |
| Modo usuário e proteção | `U`, `Smpmp`, `Smepmp` | `ISA_U`, `PRIV_PMP_ENTRIES`, `ISA_SMEPMP` | `CsrUmodeBank`, `PmpCheck`, `PmpCheckSmepmp`, `PmpFetch` | `priv_props.sv`, `pmp_check_props.sv`, `pmp_bank_props.sv`, `trap_priv_props.sv` |
| Interrupção não mascarável | `Smrnmi` | `ISA_SMRNMI` | `CsrRnmiBank` | `rnmi_props.sv` |
| Depuração | `Sdext` e `Sdtrig` | `ISA_SDEXT`, `ISA_SDTRIG` | `CoreSdext`, `CoreSdtrig`, `DebugCtrl` | `debug_ctrl_props.sv`, `csr_debug_bank_props.sv` |
| Trace | E-Trace (instruções e dados) e N-Trace | `DBG_TRACE`, `DBG_TRACE_DATA` | `CoreETrace`, `CoreETraceData`, `CoreNTrace`, `CoreRhti` | `trace_pipe_props.sv`, `trace_retire_props.sv` |
| Ordem de memória | `Ztso` | `ISA_ZTSO` | Nenhum próprio | Nenhuma própria |

O `Ztso` é cumprido porque o hart executa em ordem e há um hart só. A extensão `A` fica fora da fase. Os requisitos normativos linha a linha das extensões desta tabela não estão detalhados nos dois relatórios; a conferência contra o modelo de referência Sail é da suíte [ACT4](https://github.com/insper-riscv/Certification).

## 2. Depuração e trace

As conferências no SoC rodam no [Platform](https://github.com/insper-riscv/Platform), sobre a plataforma `src/test/DEBUG`, e as do núcleo no Core.

| Item | Norma | O que confere |
| :--- | :--- | :--- |
| Debug Module e JTAG | RISC-V Debug 1.0 | A suíte `riscv-tests/debug` e uma sessão do GDB pelo OpenOCD no SoC simulado |
| Interface de trace do hart | RHTI 1.0 | Cada evento contra o RVFI em todos os testes do núcleo, inclusive no modo usuário com instruções comprimidas |
| Trace de instruções | E-Trace 2.1 | O caminho reconstruído até a linha em C, C++ e Rust; sem preditor nem cache de destinos, o `etrace-decode` dá o mesmo caminho |
| Trace de dados | E-Trace 2.1 | Endereço, tamanho e valor de cada acesso, as opções de só endereços e só valores e a perda informada |
| Trace de instruções | N-Trace 1.0 | O caminho reconstruído até a linha, igual ao do `nexrv` |
| Controle | Trace Control Interface 1.0 | Configuração e leitura pelo depurador e pelo próprio hart |
| Conectores | `MIPI20` e `Mictor-38` | Os pinos de `de0-cv-trace` e `de2-115-trace` passam pelas regras da placa, e a captura simulada recebe a calibração e decodifica a E-Trace e a N-Trace |

Sem medição em placa ficam o fechamento de síntese com os pinos atribuídos e a captura física por uma sonda.

## 3. Perfis

Uma plataforma declara um perfil em `core.riscv_profile`, e o `riscv-tools` recusa a configuração em que falta uma extensão obrigatória.

| Perfil | Base | Extensões obrigatórias | Parâmetro |
| :--- | :--- | :--- | :--- |
| `RVI20U32` | RV32I | `M`, `Zca`, `Zicsr`, `Zicntr`, `Zihpm`, `Zifencei`, `Zicclsm`, `Ztso` | Nenhum |
| `MC100-32` | RV32I | As do `RVI20U32`, interrupções de máquina e falhas de acesso | PMP de 16 ou 64 entradas |
| `MC200-32` | RV32I | As do `MC100-32`, `Zba`, `Zbb`, `Zbs`, `Zcb`, `Zcmp`, `Zcmt` e `U` | PMP de 16 ou 64 entradas |

## 4. Onde cada perfil é exercitado

| Uso | Onde |
| :--- | :--- |
| Simulação do SoC com o perfil e as extensões opcionais | `tool/check.py` do [Platform](https://github.com/insper-riscv/Platform) |
| Desempenho com `C`, `Zce`, `B`, `MC100-32`, `MC200-32` e RV32E | Perfis do repositório [Benchmarks](https://github.com/insper-riscv/Benchmarks) |
| Certificação arquitetural | Repositório [Certification](https://github.com/insper-riscv/Certification) |

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
