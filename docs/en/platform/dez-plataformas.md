# The ten platforms: four for tests, four with DE0-CV peripherals and two for the UART

## 1. What they are

Each combination of memory and peripherals is a platform with its own `platform.yaml`, `config.yaml` and `runtime/`. All ten run the same simulation top, `modular_sim_top` (`src/simulation/modular/`), and differ by the map, by the memory combination and by the peripherals wired in. The `platform:` field of each `platform.yaml` is the name of the folder.

| Group | How many | Where it runs | Peripherals |
| :--- | ---: | :--- | :--- |
| Test | 4 | Simulation | None |
| FPGA | 4 | Simulation | Switches, seven-segment displays and buttons of the DE0-CV |
| UART | 2 | Simulation | UART over JTAG or UART on the pins |

## 2. The memory combinations

The four combinations come from `instr_external` and `data_external`, derived from the `memory` section of the `platform.yaml`, and the caches exist only on the bus side.

| Combination | Instruction memory | Data memory | Caches | `modular` architecture |
| :--- | :--- | :--- | :--- | :--- |
| `integrated` | internal | internal | none | A |
| `external-data` | internal | external | data | B |
| `external-instruction` | external | internal | instruction | C |
| `external` | external | external | instruction and data | D |

## 3. The platforms

| # | Platform | Folder | Combination | Profile | Peripherals |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 1 | `test-integrated` | `src/simulation/` | `integrated` | `rv32im_zicclsm` | none |
| 2 | `test-external-data` | `src/simulation/` | `external-data` | `rv32im_zicclsm` | none |
| 3 | `test-external-instruction` | `src/simulation/` | `external-instruction` | `rv32im_zicclsm_zifencei` | none |
| 4 | `test-external` | `src/simulation/` | `external` | `rv32im_zicclsm_zifencei` | none |
| 5 | `fpga-integrated` | `src/cyclone-v/` | `integrated` | `rv32im_zicclsm_zicntr_zihpm` | switches, buttons, displays |
| 6 | `fpga-external-data` | `src/cyclone-v/` | `external-data` | `rv32im_zicclsm_zicntr_zihpm_zifencei` | switches, buttons, displays |
| 7 | `fpga-external-instruction` | `src/cyclone-v/` | `external-instruction` | `rv32im_zicclsm_zicntr_zihpm_zifencei` | switches, buttons, displays |
| 8 | `fpga-external` | `src/cyclone-v/` | `external` | `rv32im_zicclsm_zicntr_zihpm_zifencei` | switches, buttons, displays |
| 9 | `fpga-uart-jtag` | `src/cyclone-v/` | `external` | `rv32im_zicclsm_zicntr_zihpm_zifencei` | UART over JTAG |
| 10 | `fpga-uart-pins` | `src/cyclone-v/` | `external` | `rv32im_zicclsm_zicntr_zihpm_zifencei` | UART on the pins |

All of them turn on the `Zimop` and `Zicond` extensions in `core.extensions`. The platforms with an instruction cache also list `Zifencei`.

## 4. Memory maps

The 4 KiB BOOT_MEMORY starts at `0x00000000` in all ten, and the instruction memory starts right after it.

| Platforms | Instruction memory | Data memory |
| :--- | :--- | :--- |
| 1 to 4 | `0x00001000` to `0x00100000` | `0x00100000`, 1 MiB |
| 5 | `0x00001000`, 28 KiB | `0x00008000`, 160 KiB |
| 7 | `0x00001000`, 252 KiB | `0x00040000`, 160 KiB |
| 6, 8, 9 and 10 | `0x00001000`, 252 KiB | `0x40000000`, 32 MiB |

The words that the host and the program share (`stdout`, `tohost` and `fromhost`) sit at the top of the data memory of each platform. The board SDRAM has 64 MiB and the map uses 32 MiB of it, the largest size of the data memory chip model of the simulation (`ram_chip`).

## 5. Peripherals and windows

Each peripheral takes a window of the region from `0x80000000`, whose base and size come from `platform.yaml`. The interconnect hits it through the table of the map package, and the index of each peripheral is its position in the `peripherals` list.

| Peripheral | Block | Board pin | Index | Base | Platforms |
| :--- | :--- | :--- | ---: | :--- | :--- |
| `SWITCHES` | 10-pin GPIO | `SW` | 0 | `0x90000000` | 5 to 8 |
| `KEYS` | 4-pin GPIO | `KEY` | 1 | `0xA0000000` | 5 to 8 |
| `UART` on the pins | `UART/serial` | two pins, TX and RX | 0 | `0xB0000000` | 10 |
| `UART` over JTAG | `UART/jtag` | JTAG cable | 0 | `0xC0000000` | 9 |
| `DISPLAY` | display | `HEX0` to `HEX5` | 2 | `0xD0000000` | 5 to 8 |

On the test platforms the peripheral window has no device: a read answers zero and a write has no effect. The GPIO blocks read the synchronized pins at word 9 of the window (offset `0x24`), with the pins as inputs after the reset.

## 6. How they are built

1. `riscv-tools generate-memory-map` writes, from each `platform.yaml`, the `modular_map_pkg.vhd` package in the folder of the platform, the `runtime/memory_map.h` header, the linker specs file and the linker script of the BOOT_MEMORY (`make generate`, and `make generate-check` verifies).
2. The package of each platform is called `modular_map_pkg`, the name the top uses, and the source list of the platform carries the package of its own folder. The `<name>_sim_top` component of the `provides` (with the platform name in snake_case) lists the sources in the right order.
3. The memory combination and the `ISA_*` and `PRIV_*` constants of the profile reach the top through the package. The peripherals enter through the generics of the table below, which the `sim.parameters` of each platform `config.yaml` turns on. Both UARTs enter through the same `console` entity of the Peripherals (see `Platform/Peripherals/docs/en/UART/console.md`), and each stays wired to its PLIC source (`UART` at id 1 and `UART_JTAG` at id 2).
4. The I/O roles take their width and polarity from generics (`switches_width`, `keys_width`, `display_digits`, `*_active_low`), with the DE0-CV values as default. Width zero omits the role (see the [SoC](../soc/soc.md) document).

| Peripheral | Presence generic | Index generic | Top ports |
| :--- | :--- | :--- | :--- |
| Switches | `soc_switches` | `switches_index` | `io_sw` |
| Buttons | `soc_keys` | `keys_index` | `io_key` |
| Display | `soc_display` | `display_index` | `o_display_hex`, `o_display_value` |
| UART over JTAG | `soc_uart_jtag` | `uart_jtag_index` | `i_uart_*`, `o_uart_tdo` |
| UART on the pins | `soc_uart_pins` | `uart_pins_index` | `i_uart_rx`, `o_uart_tx` |

## 7. How to use

```bash
ulimit -s unlimited
riscv-tools --root . generate-memory-map --platform src/cyclone-v/fpga-external/platform.yaml
riscv-tools --profile rv32im_zicclsm_zicntr_zihpm_zifencei_zimop_zicond \
  --config src/cyclone-v/fpga-external/config.yaml compile --emit hex ...
```

`--memory` of `riscv-tools` replaces the memory combination for one run, and `--profile` replaces the profile.

## 8. Verification

`make unit-tests` runs the minimal program on the ten (`PlatformTestIntegrated` to `PlatformFpgaUartPins` of `tests.json`), which stores `0x5A` at the data memory base, reads it back, adds 1 and stores the result in the next word. The test reads the base and the side of the data memory from the generics of the top, so the same check holds for all of them.

| `tests.json` entry | What it checks |
| :--- | :--- |
| `Platform<Name>` (ten) | The two words of the minimal program, in the data memory of the core or in the external chip |
| `Platform<Name>Board` (5 to 8) | The program reads the switches and buttons that the test drives, writes the display value and reads it back; `o_display_value` and the `HEX0` digit match |
| `PlatformFpgaUartPinsUart` | The program sends `0x55` on TX, the test closes the line back to RX and the program receives the byte with `RX_VALID` |
| `PlatformFpgaUartJtagUart` | The host reads the `H` that the program sends over the Virtual JTAG, delivers a byte and reads the echo plus 1 |

`make check-tops` elaborates the top of each one, `make check-generics` checks that the top declares the switch generics of the package that are neither ISA nor privilege ones (the caches) and `make sources-check` checks the generated source lists.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
