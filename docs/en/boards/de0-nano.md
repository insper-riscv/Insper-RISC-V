# DE0-Nano

This page describes the `de0-nano` platform, the Terasic DE0-Nano (Cyclone IV E, EP4CE22F17C6) with the reduced profile, and what was measured on it. The package of the board is in `Platform/boards/de0-nano/` and the platform in `src/cyclone-iv-e/de0-nano/`.

## 1. Profile and memory map

The device has 22,320 LEs and 608 kbit of M9K. The full profile of the DE0-CV does not fit, so the platform turns on only RV32I with the Zicsr and Zifencei extensions, with no counters, multiplier or interrupts. The Zifencei is there because the platform has an instruction cache and a data cache, and the `fence.i` that the BOOT executes at every reset (the one of the Zifencei fragment, which exists only with the extension) drops the lines of the previous program.

| Region | Base | Size | Realization |
| :--- | :--- | ---: | :--- |
| `BOOT_MEMORY` | `0x00000000` | 4 KiB | M9K, inside the core |
| `FLASH` | `0x00001000` | 28 KiB | Emulated in M9K, behind the caches, with 24 cycles for the first word of a burst and 4 for the following ones |
| `RAM` | `0x40000000` | 32 MiB | SDRAM of the board, behind the caches |

The FLASH is 28 KiB because the block store takes the power of two that the address asks for (32 KiB with the `BOOT_MEMORY` in front), and the next one, 64 KiB, would take more than 85 % of the blocks. The banks of the program updater are A (`0x1000`, 12 KiB) and B (`0x4000`, 16 KiB). The instruction and data caches have 8 kbit each. The core clock is 50 MHz and the SDRAM controller clock is 100 MHz.

## 2. What the board offers and what the platform leaves out

| Role | Use |
| :--- | :--- |
| `leds` | 8 LEDs, required |
| `switches` and `keys` | Left out of the platform |
| `display` | The board has none |
| Console | JTAG UART, no pin |
| Reset | `KEY[0]` |

The `KEY` button gives a low level when pressed (manual, section 3.2), so `KEY[0]` is active low as the reset.

The four `DIP` switches and `KEY[1]` sit on pins that the Quartus accepts only as inputs, and the GPIO cell of the SoC is bidirectional (error 169009 in the fit). The platform therefore does not ask for the `switches` and `keys` roles.

## 3. SDRAM

The chip is the ISSI IS42S16160B-7 (256 Mbit, 16M x 16, 143 MHz, CL3), in the catalog `Memory/chips/IS42S16160B-7.yaml`. The timings are those of the `-7` column of the ISSI datasheet (tRCD and tRP of 20 ns, tRAS of 45 ns, tRC of 67.5 ns, tDPL of 14 ns). The manual of the board does not name the chip, and the name comes from a third-party VHDL port, so the identification remains inferred. The organization (13 row bits, 9 column bits, 4 banks) gives the 32 MiB, and the controller is the one of the DE0-CV with these values in its generics.

The phase of `DRAM_CLK` is 7000 ps (the -3 ns shift of the Terasic demonstration for 100 MHz), and the memory tests on the board passed with it.

## 4. Fit

The estimator runs in `board generate` and in `check-memory-map` and writes `capacity.json` in the project.

| Resource | Estimated | Quartus fit | Capacity |
| :--- | ---: | ---: | ---: |
| Logic elements | 7,465 | 8,992 | 22,320 |
| RAM blocks | 35 | 316,096 bits | 66 blocks, 608,256 bits |
| PLLs | 1 | 1 | 4 |
| Pins | | 49 | 154 |

The estimate is 17 % below the fit, because the fit over synthesis ratio of the Cyclone IV E table is inverted for the LE unit. The full profile of the DE0-CV on this board is refused with error V11: it needs 240 RAM blocks, and the board has 66.

## 5. Timing

The core runs 8250 ps behind the fetch clock, as on the DE2-115 and on the DE0-CV, because the instruction memories read on the fetch clock one cycle ahead of the core, and without the phase the core skips instructions. With seed 5 and the core at 50 MHz, the smallest setup slack is 1.09 ns (85 C, fetch clock) and the smallest hold slack is 0.17 ns, both positive.

## 6. On the board

The bitstream comes out of `program` with the boot memory embedded, and `board_run.py --stages de0-nano-regression de0-nano-sdram` runs the programs of Tests that the profile can run (those whose `RV32_EXT` header has only Zicsr and Zifencei).

| Stage | Programs | Result |
| :--- | ---: | :--- |
| `de0-nano-regression` | 71 | 71 pass |
| `de0-nano-sdram` | 7 | 7 pass |

Left out are `code-sweep` (17 KiB, more than the 12 KiB bank A), `flash-const` (it asks for the access fault, an extra that the platform does not turn on), `monitor` and `hex-id` (they need a person), and the three UART-on-pins programs (the board has no UART). The address bus test of `sdram-memtest` stops before the end of the 32 MiB RAM, and the SDRAM test window is 8 MiB, from 8 MiB above the base.

## 7. Expansion pins

The `gpio` role is bidirectional and numbers the pins of `GPIO_0` (0 to 33), `GPIO_1` (34 to 67) and `GPIO_2` (68 to 80), in that order.

| Role | Signals | Pins | Manual | Level |
| :--- | :--- | ---: | :--- | :--- |
| `gpio` | `GPIO_0[33:0]`, `GPIO_1[33:0]`, `GPIO_2[12:0]` | 81 | 3.5 and 3.6, tables 3-6, 3-7 and 3-8 | 3.3 V |

The input-only pins `GPIO_0_IN[1:0]`, `GPIO_1_IN[1:0]` and `GPIO_2_IN[2:0]` stay out of the `gpio` role and only in `pins.yaml`, because Quartus refuses a bidirectional cell on them. The ADC128S022 (section 3.6, table 3-9, with `ADC_CS_N`, `ADC_SADDR`, `ADC_SCLK`, `ADC_SDAT`) and the ADXL345 accelerometer (section 3.7, table 3-10, with `G_SENSOR_CS_N`, `G_SENSOR_INT` and the EEPROM I2C, table 3-5) are the `adc` and `adxl345` roles of `buses`, and the pair `I2C_SCLK` and `I2C_SDAT` is also the `i2c` role; section 6.1 of [perifericos-por-placa.md](perifericos-por-placa.md) says who owns that pair.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
