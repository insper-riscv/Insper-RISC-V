# DE10-Lite

This page describes the `de10-lite` platform, the Terasic DE10-Lite (MAX 10, 10M50DAF484C7G) with the full profile of the DE0-CV, and what was measured on it. The package of the board is in `Platform/boards/de10-lite/` and the platform in `Platform/src/test/board/de10-lite/`.

## 1. Profile and memory map

The device has 49,760 LEs and 182 M9K blocks (1,677,312 bits), enough for the profile of the DE0-CV (RV32IM with Zicclsm, Zicntr, Zihpm, Zifencei, Zimop, Zicond, Zihintntl, Zihintpause, interrupts and Sscofpmf).

| Region | Base | Size | Realization |
| :--- | :--- | ---: | :--- |
| `BOOT_MEMORY` | `0x00000000` | 4 KiB | M9K, inside the core |
| `FLASH` | `0x00001000` | 124 KiB | Emulated in M9K, behind the caches, with 24 cycles for the first word of a burst and 4 for the following ones |
| `RAM` | `0x40000000` | 64 MiB | SDRAM of the board, behind the caches |

The instruction memory is 124 KiB because the block store takes the power of two that the address asks for (128 KiB with the `BOOT_MEMORY` in front). The banks of the program updater are A (`0x1000`, 60 KiB) and B (`0x10000`, 64 KiB). Each cache has 32 kbit. The core clock is 50 MHz and the SDRAM controller clock is 100 MHz. The board has no external FLASH, and the internal FLASH (UFM) is left to a separate backend.

## 2. Input and output roles

| Role | Use |
| :--- | :--- |
| `leds` | 10 LEDs, required |
| `switches` | 10 switches |
| `keys` | 2 buttons, and `KEY[0]` is also the reset |
| `display` | 6 seven-segment digits |
| Console | JTAG UART, no pin |

## 3. SDRAM

The chip is the ISSI IS42S16320D-7 (512 Mbit, 32M x 16), the same as the DE0-CV, in the catalog `Platform/Memory/chips/IS42S16320D-7.yaml`. The manual of the board does not name the chip, so the identification on this board is a hypothesis of the IS42S16320 family. The phase of `DRAM_CLK` is 7000 ps.

## 4. MAX 10 configuration

The Quartus only assembles the programming file of a MAX 10 with memories that have an initial content (the `BOOT_MEMORY` and the emulated FLASH) in the single-image mode with the configuration RAM. The `max-10` family asks for that mode (`INTERNAL_FLASH_UPDATE_MODE "SINGLE IMAGE WITH ERAM"`) in the `qsf` key of `Platform/boards/families/max-10.yaml`, and the generated project carries it. The fitter also refuses `SLEW_RATE` on 3.3-V LVTTL pins, which the `slew_rate: false` key of the family handles.

## 5. Fit

| Resource | Quartus fit | Capacity |
| :--- | ---: | ---: |
| Logic elements | 19,225 | 49,760 (39 %) |
| Memory bits | 1,157,376 | 1,677,312 (69 %) |
| RAM blocks estimated | 126 | 182 |
| PLLs | 1 | 4 |
| Pins | 104 | 360 |

The fit closes the timing at 50 MHz with seed 5: the smallest setup slack is 0.45 ns (85 C, fetch clock) and the smallest hold slack is 0.15 ns. The core runs 8250 ps behind the fetch clock, as on the other boards.

## 6. On the board

`board_run.py --stages de10-lite-regression de10-lite-sdram de10-lite-irq` runs the programs of Tests of the full profile.

| Stage | Programs | Result |
| :--- | ---: | :--- |
| `de10-lite-regression` | 128 | 128 pass |
| `de10-lite-sdram` | 18 | 18 pass |
| `de10-lite-irq` | 13 | 13 pass |

Left out are `monitor`, `hex-id` and the three UART-on-pins programs, which the board lacks.

## 7. Expansion pins

The `gpio` role is bidirectional and numbers `GPIO` from 0 to 35 and the Arduino from 36 to 51.

| Role | Signals | Pins | Manual | Level |
| :--- | :--- | ---: | :--- | :--- |
| `gpio` | `GPIO[35:0]` | 36 | 3.5, table 3-7 | 3.3 V |
| `gpio` | `ARDUINO_IO[15:0]` | 16 | 3.6, table 3-8 | 3.3 V |
| `clock_extra` | `MAX10_CLK2_50`, `ADC_CLK_10` | 2 | 3.2, table 3-2 | 3.3 V |

Only in `pins.yaml`, with no `io` role: `ARDUINO_RESET_N` (table 3-8) and the decimal point `HEX0[7]` to `HEX5[7]` (section 3.4, table 3-6), because the `display` role has seven segments per digit. The ADXL345 accelerometer (section 3.10, table 3-13, `GSENSOR_*`) is the `adxl345` role and the ADC internal to the MAX 10 (section 3.7, no signal pin) is the `adc` role with `chip: max10`, both in `buses`, and the VGA video (section 3.8, table 3-11) is the `video` role (see [perifericos-por-placa.md](perifericos-por-placa.md)).

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
