# DE10-Lite

Esta página descreve a plataforma `de10-lite`, a Terasic DE10-Lite (MAX 10, 10M50DAF484C7G) com o perfil completo da DE0-CV, e o que se mediu nela. O pacote da placa está em `Platform/boards/de10-lite/` e a plataforma em `Platform/src/test/board/de10-lite/`.

## 1. Perfil e mapa de memória

O dispositivo tem 49.760 LEs e 182 blocos M9K (1.677.312 bits), o bastante para o perfil da DE0-CV (RV32IM com Zicclsm, Zicntr, Zihpm, Zifencei, Zimop, Zicond, Zihintntl, Zihintpause, interrupções e Sscofpmf).

| Região | Base | Tamanho | Realização |
| :--- | :--- | ---: | :--- |
| `BOOT_MEMORY` | `0x00000000` | 4 KiB | M9K, dentro do núcleo |
| `FLASH` | `0x00001000` | 124 KiB | M9K emulada, atrás das caches, com 24 ciclos na primeira palavra da rajada e 4 nas seguintes |
| `RAM` | `0x40000000` | 64 MiB | SDRAM da placa, atrás das caches |

A memória de instruções tem 124 KiB porque a loja de blocos ocupa a potência de dois que o endereço pede (128 KiB com a `BOOT_MEMORY` na frente). As bancas do atualizador de programa são a A (`0x1000`, 60 KiB) e a B (`0x10000`, 64 KiB). As caches têm 32 kbit cada. O relógio do núcleo é 50 MHz e o do controlador de SDRAM, 100 MHz. A placa não tem FLASH externa, e a FLASH interna (UFM) fica para um backend à parte.

## 2. Papéis de entrada e saída

| Papel | Uso |
| :--- | :--- |
| `leds` | 10 LEDs, obrigatório |
| `switches` | 10 chaves |
| `keys` | 2 botões, e `KEY[0]` é também o reset |
| `display` | 6 dígitos de 7 segmentos |
| Console | JTAG UART, sem pino |

## 3. SDRAM

O chip é o ISSI IS42S16320D-7 (512 Mbit, 32M x 16), o mesmo da DE0-CV, no catálogo `Platform/Memory/chips/IS42S16320D-7.yaml`. O manual da placa não nomeia o chip, então a identificação nesta placa é uma hipótese da família IS42S16320. A fase do `DRAM_CLK` é de 7000 ps.

## 4. Configuração da MAX 10

O Quartus só monta o arquivo de programação de uma MAX 10 com memórias de conteúdo inicial (a `BOOT_MEMORY` e a memória de instruções emulada) no modo de imagem única com a RAM de configuração. A família `max-10` pede esse modo (`INTERNAL_FLASH_UPDATE_MODE "SINGLE IMAGE WITH ERAM"`) na chave `qsf` do arquivo `Platform/boards/families/max-10.yaml`, e o projeto gerado o carrega. O ajuste também recusa `SLEW_RATE` nos pinos 3.3-V LVTTL, o que a chave `slew_rate: false` da família trata.

## 5. Cabimento

| Recurso | Ajuste do Quartus | Capacidade |
| :--- | ---: | ---: |
| Elementos lógicos | 19.225 | 49.760 (39 %) |
| Bits de memória | 1.157.376 | 1.677.312 (69 %) |
| Blocos de RAM estimados | 126 | 182 |
| PLLs | 1 | 4 |
| Pinos | 104 | 360 |

O ajuste fecha o tempo a 50 MHz com a semente 5: a menor folga de setup é de 0,45 ns (85 C, relógio de busca) e a menor de hold, de 0,15 ns. O núcleo anda 8250 ps atrás do relógio de busca, como nas outras placas.

## 6. Na placa

O `board_run.py --stages de10-lite-regression de10-lite-sdram de10-lite-irq` roda os programas do Tests do perfil completo.

| Etapa | Programas | Resultado |
| :--- | ---: | :--- |
| `de10-lite-regression` | 128 | 128 passam |
| `de10-lite-sdram` | 18 | 18 passam |
| `de10-lite-irq` | 13 | 13 passam |

Ficam fora a `monitor`, a `hex-id` e as três de UART em pinos, que a placa não tem.

## 7. Pinos de expansão

O papel `gpio` é bidirecional e numera `GPIO` de 0 a 35 e o Arduino de 36 a 51.

| Papel | Sinais | Pinos | Manual | Nível |
| :--- | :--- | ---: | :--- | :--- |
| `gpio` | `GPIO[35:0]` | 36 | 3.5, tabela 3-7 | 3,3 V |
| `gpio` | `ARDUINO_IO[15:0]` | 16 | 3.6, tabela 3-8 | 3,3 V |
| `clock_extra` | `MAX10_CLK2_50`, `ADC_CLK_10` | 2 | 3.2, tabela 3-2 | 3,3 V |

Ficam só no `pins.yaml`, sem papel de `io`: `ARDUINO_RESET_N` (tabela 3-8) e o ponto decimal `HEX0[7]` a `HEX5[7]` (seção 3.4, tabela 3-6), pois o papel `display` tem sete segmentos por dígito. O acelerômetro ADXL345 (seção 3.10, tabela 3-13, `GSENSOR_*`) é o papel `adxl345` e o ADC interno ao MAX 10 (seção 3.7, sem pino de sinal) é o papel `adc` com `chip: max10`, ambos em `buses`, e o vídeo VGA (seção 3.8, tabela 3-11) é o papel `video` (ver [perifericos-por-placa.md](perifericos-por-placa.md)).

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
