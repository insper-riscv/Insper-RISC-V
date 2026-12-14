# Plataformas

🌐 [Português](README.md) · [English](../../en/platform/README.md)

Uma plataforma liga o núcleo, as memórias e os periféricos em algo que executa. Este repositório tem as da tabela abaixo e as [dez plataformas](dez-plataformas.md) (quatro de teste, quatro com periféricos da DE0-CV e duas de UART), que rodam o mesmo topo `modular_sim_top`.

## 1. Plataformas

| Plataforma | Caminho | Descrição |
| :--- | :--- | :--- |
| [de0-cv](de0-cv.md) | `src/cyclone-v/de0-cv/` | A placa DE0-CV (Cyclone V), com a BOOT_MEMORY no núcleo e a memória de instruções e a SDRAM atrás das caches |
| [de0-cv-emulated](de0-cv-emulated.md) | `src/cyclone-v/de0-cv-emulated/` | Só simulação, com a memória de instruções emulada atrás do controlador de FLASH |
| [de0-nano](../boards/de0-nano.md) | `src/cyclone-iv-e/de0-nano/` | A placa DE0-Nano, com o perfil reduzido |
| [de10-lite](../boards/de10-lite.md) | `src/max-10/de10-lite/` | A placa DE10-Lite (MAX 10) |
| [de2-115](../boards/de2-115.md) | `src/cyclone-iv-e/de2-115/` | A placa DE2-115, com a FLASH NOR e a SDRAM |
| [de2-115-n2](../boards/de2-115.md) | `src/cyclone-iv-e/de2-115-n2/` | A placa DE2-115, com todas as memórias dentro da FPGA |
| [doom](doom.md) | `src/cyclone-v/doom/` | A placa DE0-CV com a memória de instruções e a de dados na SDRAM e o vídeo em 4:3, para rodar o DOOM |
| [doom-de2-115](doom-de2-115.md) | `src/cyclone-iv-e/doom-de2-115/` | A plataforma `doom` na placa DE2-115 (Cyclone IV E) |
| [external-data](external-data.md) | `src/cyclone-v/external-data/` | A placa DE0-CV, com a BOOT_MEMORY e a memória de instruções de duas portas dentro da FPGA e a SDRAM atrás da cache de dados |
| [internal-mem](internal-mem.md) | `src/simulation/internal-mem/` | Plataforma só de simulação, com BOOT_MEMORY, memória de instruções e de dados dentro da FPGA |
| [modular](modular.md) | `src/simulation/modular/` | Topo de simulação configurável que cobre as 9 combinações válidas de memória de instruções e de dados internas ou externas com e sem cache de instruções e de dados, com memórias e caches de tamanho em potência de dois, e roda os programas do repositório Tests |
| [template](template.md) | `src/simulation/template/` | Plataforma modelo mínima (memória de dados e de instruções internas, UART sobre JTAG opcional, perfil `rv32i`) que o guia de nova arquitetura copia |

## 2. Documentos comuns

Os documentos comuns às plataformas descrevem o que o programa enxerga.

| Documento | Conteúdo |
| :--- | :--- |
| [memoria.md](memoria.md) | Arquitetura de memória BOOT_MEMORY, memória de instruções e de dados |
| [boot.md](boot.md) | Estado de boot, `crt0` da picolibc e `boot_memory.S` |
| [contrato-de-entrada.md](contrato-de-entrada.md) | Contrato de entrada da BOOT_MEMORY com o firmware |
| [runtime.md](runtime.md) | Runtime C, arquivo de plataforma, `stdout` e Spike |
| [atualizacao-de-programa.md](atualizacao-de-programa.md) | Substituição de um programa por outro e passagem de boot entre testes |
| [interrupcoes.md](interrupcoes.md) | Interrupções de máquina: o PLIC, as fontes de cada periférico e os registradores de cada evento |
| [stepper-motor.md](stepper-motor.md) | Ligação, mapa de registradores, sequência e teste do motor 28BYJ-48 com ULN2003 |
| [timing/README.md](timing/README.md) | Linha de base de tempo (Fmax, caminhos críticos), de ciclos por instrução e dos cruzamentos de domínio da `de0-cv` |

## 3. Conteúdo da pasta de uma plataforma

| Pasta ou arquivo | Conteúdo |
| :--- | :--- |
| `platform.yaml` | Mapa de memória, perfil do núcleo e a lista de cada cópia manuscrita do mapa, conferida por `riscv-tools check-memory-map` |
| `config.yaml` | Configuração do `riscv-tools` para toolchain, memória, Quartus e simulação |
| `config_pkg.vhd` e `*_map_pkg.vhd` | Constantes de elaboração e mapa em VHDL, gerados do `platform.yaml` por `make generate` |
| `runtime/` | Arquivo `.specs`, código de boot, script de ligação e as funções de saída e de término do programa |
| `rtl/` | Topo de simulação e módulos próprios da plataforma |
| `quartus/` e `pll/` | Projeto do Quartus escrito à mão e IP da PLL |
| `testbench/` | Testbench cocotb que decide PASS ou FAIL de um programa |

Cada plataforma traz só o que usa.

| Plataforma | Particularidade da pasta |
| :--- | :--- |
| `internal-mem` | O projeto do Quartus fica em `quartus/` e os módulos próprios em `rtl/` |
| `template` | Tem só o `rtl/` de próprio |
| `modular` | Usa o topo de simulação e o testbench do `Platform`, e tem as variantes de memória em `variants/` |
| `external-data` | Guarda o projeto do Quartus, o topo e os scripts de síntese e programação na própria pasta |
| `de0-cv`, `de0-cv-emulated` e `doom` | Guardam o topo de simulação e as imagens `.mif` na própria pasta |
| Placas com projeto gerado | O `riscv-tools board generate` escreve o projeto do Quartus em `build/<plataforma>-<placa>/` |

Há ainda duas famílias de pastas sem programa próprio.

| Caminho | Conteúdo |
| :--- | :--- |
| `src/calibration/<placa>/` | Plataformas medidas pela [calibração](../boards/calibracao.md) do estimador de recursos |
| `src/periph-examples/<placa>/` | Plataformas de exemplo dos [periféricos externos](../boards/perifericos-por-placa.md) |

Os testes por entidade do VHDL das plataformas ficam em `tests/python/`, com o catálogo `tests.json` que os conduz.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
