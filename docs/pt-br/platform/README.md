# Plataformas

🌐 [Português](README.md) · [English](../../en/platform/README.md)

Uma plataforma liga o núcleo, as memórias e os periféricos em algo que executa. Este repositório tem sete, mais as [dez plataformas](dez-plataformas.md) (quatro de teste, quatro na FPGA e duas de UART), que rodam o mesmo topo `modular_sim_top`.

| Plataforma | Caminho | Descrição |
| :--- | :--- | :--- |
| [de0-cv](de0-cv.md) | `src/cyclone-v/de0-cv/` | A placa DE0-CV (Cyclone V), com a BOOT_MEMORY no núcleo e a FLASH e a SDRAM atrás das caches |
| [doom](doom.md) | `src/cyclone-v/doom/` | A placa DE0-CV com a FLASH e a RAM na SDRAM e o vídeo em 4:3, para rodar o DOOM |
| [doom-de2-115](doom-de2-115.md) | `src/cyclone-iv-e/doom-de2-115/` | A plataforma `doom` na placa DE2-115 (Cyclone IV E) |
| [external-data](external-data.md) | `src/cyclone-v/external-data/` | A placa DE0-CV, com a BOOT_MEMORY e a FLASH de duas portas dentro da FPGA e a SDRAM atrás da cache de dados |
| [internal-mem](internal-mem.md) | `src/simulation/internal-mem/` | Plataforma só de simulação, com BOOT_MEMORY, FLASH e RAM dentro da FPGA |
| [modular](modular.md) | `src/simulation/modular/` | Topo de simulação configurável que cobre as 16 combinações de ROM e RAM internas ou externas com e sem cache de instruções e de dados, com memórias e caches de tamanho em potência de dois, e roda os programas do repositório Tests |
| [template](template.md) | `src/simulation/template/` | Plataforma modelo mínima (RAM e ROM internas, UART sobre JTAG opcional, perfil `rv32i`) que o guia de nova arquitetura copia |

Os documentos comuns às duas descrevem o que o programa enxerga.

| Documento | Conteúdo |
| :--- | :--- |
| [memoria.md](memoria.md) | Arquitetura de memória BOOT_MEMORY, FLASH e RAM |
| [boot.md](boot.md) | Estado de boot, `crt0` da picolibc e `boot_memory.S` |
| [contrato-de-entrada.md](contrato-de-entrada.md) | Contrato de entrada da BOOT_MEMORY com o firmware |
| [runtime.md](runtime.md) | Runtime C, arquivo de plataforma, `stdout` e Spike |
| [atualizacao-de-programa.md](atualizacao-de-programa.md) | Substituição de um programa por outro e passagem de boot entre testes |
| [interrupcoes.md](interrupcoes.md) | Interrupções de máquina: o PLIC, as fontes de cada periférico e os registradores de cada evento |
| [stepper-motor.md](stepper-motor.md) | Ligação, mapa de registradores, sequência e teste do motor 28BYJ-48 com ULN2003 |
| [timing/README.md](timing/README.md) | Linha de base de tempo (Fmax, caminhos críticos), de ciclos por instrução e dos cruzamentos de domínio da `de0-cv` |

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
