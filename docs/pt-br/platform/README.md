# Plataformas

🌐 [Português](README.md) · [English](../../en/platform/README.md)

Uma plataforma liga o núcleo, as memórias e os periféricos em algo que executa. Este repositório tem os exemplos das placas, o DOOM, o FreeRTOS e a calibração. As plataformas de teste e de simulação ficam em `src/test/` do [Platform](https://github.com/insper-riscv/Platform), montado como o submódulo `Platform/`.

## 1. Plataformas

| Plataforma | Caminho | Descrição |
| :--- | :--- | :--- |
| Exemplo `internal` | `src/example/<placa>/internal/` | Programa e dados em BRAM atrás das caches L1, com os periféricos da placa que não são de memória |
| Exemplo `external` | `src/example/<placa>/external/` | Programa e dados nas memórias externas da placa (SDRAM, e na DE2-115 também a NOR e a SRAM) atrás das caches L1 |
| [DOOM](doom.md) | `src/DOOM/DE0-CV/` | A placa DE0-CV com as duas memórias na SDRAM e o vídeo em 4:3 |
| [DOOM na DE2-115](doom-de2-115.md) | `src/DOOM/DE2-115/` | A plataforma DOOM na placa DE2-115 |
| FreeRTOS | `src/FreeRTOS/<placa>/` | DE0-CV e DE2-115, com `Zca` e `Zcb`, CLINT com `mtime` de 10 MHz e sem a extensão `A` |
| Calibração | `src/calibration/<placa>/` | Plataformas medidas pela [calibração](../boards/calibracao.md) do estimador de recursos |

Os documentos das plataformas de teste do Platform usadas como referência nos demais textos são [de0-cv](de0-cv.md), [de0-cv-emulated](de0-cv-emulated.md), [internal-mem](internal-mem.md) e [modular](modular.md).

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
| `modular` | Usa o topo de simulação e o testbench do `Platform`, e tem as variantes de memória em `variants/` |
| `de0-cv`, `de0-cv-emulated` e `doom` | Guardam o topo de simulação e as imagens `.mif` na própria pasta |
| Placas com projeto gerado | O `riscv-tools board generate` escreve o projeto do Quartus em `build/<plataforma>-<placa>/` |

Os testes por entidade do VHDL das plataformas ficam em `tests/python/`, com o catálogo `tests.json` que os conduz.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
