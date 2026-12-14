# Plataforma `doom-de2-115`: o DOOM na Terasic DE2-115

🌐 [Português](doom-de2-115.md) · [English](../../en/platform/doom-de2-115.md)

## 1. O que ela é

A plataforma `doom-de2-115` é a [doom](doom.md) na DE2-115 (Cyclone IV E `EP4CE115F29C7`). O núcleo, as caches, a memória interna da cache de dados, os periféricos e o mapa de endereços são os mesmos, de modo que o mesmo `doom.bin` roda nas duas placas. Esta página descreve só o que muda com a placa. A plataforma não tem topo de simulação próprio, e o SoC com estes periféricos é simulado pelo topo da `doom`.

## 2. Diferenças para a `doom`

| Item | `doom` (DE0-CV) | `doom-de2-115` |
| :--- | :--- | :--- |
| SDRAM da placa | 64 MB, um chip de 16 bits | 128 MB, dois chips de 16 bits em um barramento de 32 bits |
| Byte do chip onde a memória de instruções começa | `0x3C01000` | `0x7C01000` |
| Relógio do núcleo e da busca | 100 MHz | 100 MHz |
| Relógio da SDRAM | 133,33 MHz, latência CAS 2 | 133,333 MHz, latência CAS 2 |
| Fase do `DRAM_CLK` | 3750 ps, meio período | 5000 ps |
| Memória interna `scratch` da cache de dados | 32 KiB em `0x43BE8000` | 64 KiB em `0x43BD0000` |
| Cor da paleta do vídeo | 12 bits | 24 bits |
| LEDs vermelhos e dígitos do display | 10 e 6 | 18 e 8 |
| IDCODE | `02B050DD` | `020F70DD` |

A memória de instruções ocupa os 4 MiB do topo dos 128 MB e a memória de dados os 60 MiB do começo, e o restante da SDRAM fica sem uso. O programa lê a largura da cor no registrador de formato do vídeo e monta a paleta de acordo.

### 2.1. Relógio e fase da SDRAM

A VCO do PLL roda a 800 MHz, e os degraus de fase do `DRAM_CLK` são múltiplos de 156,25 ps. A fase de 5000 ps é a menor que passa no teste da SDRAM na placa sem erro nos padrões, e a de 5625 ps também passa; as de 3750 ps e 4375 ps falham no setup de escrita ($-0{,}686$ ns e $-0{,}061$ ns) e no teste da placa.

### 2.2. Memória interna `scratch` de 64 KiB

O `scratch` de 64 KiB começa em `0x43BD0000`, porque a cache de dados exige a base múltipla do tamanho. A janela termina em `0x43BE0000`, abaixo do bloco de resultado em `0x43BFF000`. O ganho de tempo depende de o DOOM guardar o quadro nessa janela, o que o DOOM compilado com `FB_SCRATCH=1` faz. O build do DOOM para esta plataforma usa `FB_SCRATCH=1`; sem ele, a pilha em `0x43BEF000` fica fora da janela do `scratch` e o quadro continua na SDRAM.

## 3. Conectores

| Periférico | Base | Conector da placa | Pinos do topo |
| :--- | :--- | :--- | :--- |
| `VIDEO` | `0x80100000` | VGA, pelo conversor ADV7123 | `VGA_R[7:0]`, `VGA_G[7:0]`, `VGA_B[7:0]`, `VGA_HS`, `VGA_VS`, `VGA_CLK`, `VGA_BLANK_N`, `VGA_SYNC_N` |
| `KBD` | `0x80007000` | PS/2 | `PS2_CLK`, `PS2_DAT` |
| `SD` | `0x80008000` | microSD, modo nativo de 4 bits | `SD_CLK`, `SD_CMD`, `SD_DAT[3:0]` |

O modo de vídeo é o 640x480 a 60 Hz do pacote da placa, com a mesma ampliação em 4:3 da [doom](doom.md). O botão de reset é o `KEY[0]`, que reinicia só o núcleo e preserva o conteúdo da SDRAM.

## 4. Compilar e carregar

O projeto do Quartus exige o `riscv-tools` 1.54.1 ou mais novo, que liga o `VGA_CLK` do conversor ao relógio de pixel. Na raiz deste repositório, com o Quartus Prime Lite 25.1 no `PATH`:

```bash
riscv-tools --root . --config src/cyclone-iv-e/doom-de2-115/config.yaml program --compile-only --seed 6
```

O `riscv-tools board generate` copia o `boot_memory_init.mif` e o `init.mif` da pasta da plataforma para o projeto, e sem eles a BOOT_MEMORY sai zerada no `.sof` e o núcleo não inicia.

O `.sof` sai em `build/doom-de2-115-de2-115/output_files/doom_de2_115_de2_115.sof`. O `doom_de2_115_de2_115.sta.summary`, na mesma pasta, lista a folga de cada relógio, e todas precisam ser positivas.

| Passo | Operação |
| :--- | :--- |
| 1 | Programar o FPGA com o `.sof` |
| 2 | Gravar o `doom.bin` a partir de `0x1000` pela porta de depuração da SDRAM, com o `scripts/load_flash.py` do repositório [DOOM](https://github.com/insper-riscv/DOOM) e a placa `de2-115` no terceiro argumento |
| 3 | Programar o `.sof` de novo, o que reinicia o núcleo, e a BOOT_MEMORY salta para `0x1000` |

Uma reconfiguração do FPGA preserva a imagem enquanto a placa fica ligada. Depois de desligar a placa, os três passos se repetem.

## 5. Restrição de tempo da leitura da SDRAM

O `.sdc` gerado declara um caminho multiciclo de 2 ciclos no setup e de 1 no hold da leitura da SDRAM, do relógio do pino `DRAM_CLK` para o do controlador. A declaração de hold relaxa a análise: com a checagem estrita (multiciclo de hold igual a 0), a folga de hold da leitura fica entre $-1{,}01$ ns e $-0{,}44$ ns, sem contar os atrasos das trilhas da placa.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
