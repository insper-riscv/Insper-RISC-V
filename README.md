# Insper-RISC-V

🌐 [Português](README.md) · [English](README.en.md)

O Insper-RISC-V é o topo do projeto Insper RISC-V, um SoC RISC-V de 32 bits em VHDL, **modular** e de código aberto. O processador tem um pipeline em ordem de cinco estágios. Núcleo, memórias e periféricos são módulos independentes, cada um no seu repositório. Este repositório fixa uma versão de cada módulo e os reúne em plataformas completas, prontas para simular ou gravar numa placa.

O mesmo código VHDL serve para três destinos.

| Destino | O que existe hoje |
| :--- | :--- |
| FPGA | Exemplos para as sete placas (Terasic DE0-CV, DE2-115, DE0-Nano, DE0-Nano-SoC, DE10-Lite, DE10-Nano e Arduino MKR Vidor 4000), DOOM e FreeRTOS na DE0-CV e na DE2-115 |
| ASIC | Projeto sem biblioteca de processo, com ROM de máscara e SRAM como caixas-pretas e conferência estrutural da netlist. A síntese para um processo, o layout e a fabricação ficam com quem usa |
| Simulação | GHDL e cocotb, sem placa |

Para montar a sua própria CPU ou SoC, siga o passo a passo da [organização insper-riscv](https://github.com/insper-riscv).

![Diagrama do pipeline](https://raw.githubusercontent.com/insper-riscv/Core/main/docs/img/multi-stage-rv32m_pipeline_final-Pipeline.jpg)

## 1. O que há no SoC

Uma **plataforma** é uma combinação de núcleo, memórias e periféricos, descrita num arquivo `platform.yaml`. A **BOOT_MEMORY** é a memória de inicialização, a **memória de instruções** guarda o programa e a **memória de dados** guarda os dados.

| Parte | O que oferece |
| :--- | :--- |
| Base | RV32I (32 registradores) ou RV32E (16 registradores) |
| Extensões | M ou Zmmul, Zicsr, Zicntr, Zihpm, Zifencei, Zicclsm, Zimop, Zicond, Zihintntl, Zihintpause e Sscofpmf |
| Interrupções | De software e de timer pelo CLINT, externas pelo controlador PLIC |
| Memórias | BOOT_MEMORY dentro do núcleo; memórias de instruções e de dados ligadas direto a ele ou pelo barramento, com caches opcionais |
| Periféricos | GPIO, timer, UART, display e os demais do [Peripherals](https://github.com/insper-riscv/Peripherals) |

A seção `core` do `platform.yaml` escolhe a base e as extensões de cada plataforma.

## 2. Começar

O submódulo `Platform`, com os módulos que ele carrega, vem junto com o clone.

```bash
git clone --recurse-submodules https://github.com/insper-riscv/Insper-RISC-V.git
cd Insper-RISC-V
make all
```

As ferramentas vêm da imagem `ghcr.io/insper-riscv/ci-vhdl`, a mesma da integração contínua. O `make all` roda os alvos abaixo, que também podem ser chamados um a um.

| Alvo | O que verifica |
| :--- | :--- |
| `make paths` | Os caminhos do `paths.yaml`, a forma da árvore e os pacotes de placa |
| `make check` | A construção dos topos de simulação, o projeto de placa de cada plataforma, os nomes repetidos entre repositórios e os arquivos gerados |
| `make unit-tests` | Os testes cocotb de integração (SoC, interconector e DOOM) e o mapa de memória |
| `make formal` | As provas formais do interconector |

Os testes e as provas de cada módulo rodam no repositório dele.

## 3. Plataformas

| Categoria | Pasta | Conteúdo |
| :--- | :--- | :--- |
| Exemplos | `src/example/<placa>/internal/` | Programa e dados em BRAM e todos os periféricos da placa que não são de memória |
| Exemplos | `src/example/<placa>/external/` | Programa e dados nas memórias externas da placa atrás das caches, com todos os periféricos |
| DOOM | `src/DOOM/<placa>/` | DE0-CV e DE2-115, com vídeo, teclado e cartão SD |
| FreeRTOS | `src/FreeRTOS/<placa>/` | DE0-CV e DE2-115, com compressão e CLINT |
| Calibração | `src/calibration/<placa>/` | Plataformas medidas pela calibração do estimador de recursos |

A DE10-Nano e a DE0-Nano-SoC só têm o exemplo `internal`, porque nenhuma memória externa delas é ligada à FPGA. As plataformas usadas pelos testes e pela certificação ficam em [`src/test/` do Platform](https://github.com/insper-riscv/Platform/tree/main/src/test), e os benchmarks no repositório [Benchmarks](https://github.com/insper-riscv/Benchmarks). A [lista de plataformas](docs/pt-br/platform/README.md) descreve os arquivos de cada pasta.

## 4. Rodar numa placa

Um comando do `riscv-tools` escreve o projeto do Quartus a partir do `platform.yaml`, por exemplo o da DE0-CV com as memórias externas.

```bash
uv run riscv-tools --root . board generate --platform src/example/DE0-CV/external/platform.yaml --out build/de0-cv \
  --boards-dir Platform/boards --chips-dir Platform/Memory/chips --accept-inferred-pins --no-boot-image
```

O [guia de placa](docs/pt-br/guide/placa.md) traz as outras placas e a execução de testes.

## 5. Repositórios

Só o `Platform` é submódulo deste repositório; Common-Components, Core, Memory e Peripherals vêm por ele, em `Platform/Common-Components`, `Platform/Core`, `Platform/Memory` e `Platform/Peripherals`.

| Repositório | Responsabilidade |
| :--- | :--- |
| [Core](https://github.com/insper-riscv/Core) | O processador, organizado por extensão da ISA |
| [Memory](https://github.com/insper-riscv/Memory) | Memórias, caches, controladores e modelos de simulação |
| [Peripherals](https://github.com/insper-riscv/Peripherals) | Os periféricos e seus testes |
| [Common-Components](https://github.com/insper-riscv/Common-Components) | Blocos genéricos de VHDL |
| [Platform](https://github.com/insper-riscv/Platform) | SoC, interconector externo, boot, pacotes de placa, plataformas de teste e SDK de programas |
| [Benchmarks](https://github.com/insper-riscv/Benchmarks) | Embench sobre os perfis do processador |
| [Tools](https://github.com/insper-riscv/Tools) | `riscv-tools`, para compilar, simular, gravar na placa e verificar |
| [Infra](https://github.com/insper-riscv/Infra) | Imagens de ferramentas e infraestrutura de CI |
| [Tests](https://github.com/insper-riscv/Tests) | Programas de teste e os fluxos que os executam |
| [Certification](https://github.com/insper-riscv/Certification) | A suíte oficial ACT4 (riscv-arch-test) |

## 6. Documentação

| Assunto | Onde ler |
| :--- | :--- |
| Guias passo a passo (placa, placa nova, simulação, KPIs) | [docs/pt-br/guide/](docs/pt-br/guide/README.md) |
| Plataformas, mapa de memória, boot, runtime e atualização de programa | [docs/pt-br/platform/](docs/pt-br/platform/README.md) |
| Placas e geração de projetos para FPGA | [docs/pt-br/boards/](docs/pt-br/boards/README.md) |
| SoC | [docs/pt-br/soc/soc.md](docs/pt-br/soc/soc.md) |
| Interconector externo | [docs/pt-br/interconnect/ext_interconnect.md](docs/pt-br/interconnect/ext_interconnect.md) |
| Conformidade com o RISC-V | [fase 1](docs/pt-br/conformance/fase-1.md), [não privilegiado](docs/pt-br/conformance/riscv-nao-privilegiado.md) e [privilegiado](docs/pt-br/conformance/riscv-privilegiado.md) |
| Defeitos diagnosticados | [docs/pt-br/bugs/](docs/pt-br/bugs) |
| Programas em C, C++ e Rust de um projeto seu | [SDK do Platform](https://github.com/insper-riscv/Platform/tree/main/sdk) |
| Como contribuir | [CONTRIBUTING.md](CONTRIBUTING.md) |
| Autores e citação | [AUTHORS.md](AUTHORS.md) e [CITATION.cff](CITATION.cff) |

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](LICENSE), com exceção de [Platform/boards/mkr-vidor-4000](https://github.com/insper-riscv/Platform/blob/main/boards/mkr-vidor-4000/README.md), no submódulo, sob a GPL versão 3.
