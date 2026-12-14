# Platform `doom-de2-115`: DOOM on the Terasic DE2-115

🌐 [Português](../../pt-br/platform/doom-de2-115.md) · [English](doom-de2-115.md)

## 1. What it is

The `doom-de2-115` platform is [doom](doom.md) on the DE2-115 (Cyclone IV E `EP4CE115F29C7`). The core, the caches, the internal memory of the data cache, the peripherals and the address map are the same, so the same `doom.bin` runs on both boards. This page describes only what changes with the board. The platform has no simulation top of its own, and the SoC with these peripherals is simulated by the top of `doom`.

## 2. Differences from `doom`

| Item | `doom` (DE0-CV) | `doom-de2-115` |
| :--- | :--- | :--- |
| SDRAM of the board | 64 MB, one 16-bit chip | 128 MB, two 16-bit chips on a 32-bit bus |
| Chip byte where the instruction memory starts | `0x3C01000` | `0x7C01000` |
| Core and fetch clock | 100 MHz | 100 MHz |
| SDRAM clock | 133.33 MHz, CAS latency 2 | 133.333 MHz, CAS latency 2 |
| Phase of `DRAM_CLK` | 3750 ps, half a period | 5000 ps |
| `scratch` internal memory of the data cache | 32 KiB at `0x43BE8000` | 64 KiB at `0x43BD0000` |
| Colour of the video palette | 12 bits | 24 bits |
| Red LEDs and display digits | 10 and 6 | 18 and 8 |
| IDCODE | `02B050DD` | `020F70DD` |

The instruction memory takes the 4 MiB at the top of the 128 MB and the data memory the 60 MiB at the start, and the rest of the SDRAM is unused. The program reads the colour width from the format register of the video and builds the palette to match.

### 2.1. SDRAM clock and phase

The VCO of the PLL runs at 800 MHz, and the phase steps of `DRAM_CLK` are multiples of 156.25 ps. The 5000 ps phase is the smallest that passes the SDRAM test on the board with no errors in the patterns, and 5625 ps also passes; 3750 ps and 4375 ps fail the write setup ($-0.686$ ns and $-0.061$ ns) and the board test.

### 2.2. The 64 KiB `scratch` internal memory

The 64 KiB `scratch` starts at `0x43BD0000`, because the data cache requires the base to be a multiple of the size. The window ends at `0x43BE0000`, below the result block at `0x43BFF000`. The time gain depends on the DOOM keeping the frame in this window, which the DOOM built with `FB_SCRATCH=1` does. The DOOM build for this platform uses `FB_SCRATCH=1`; without it, the stack at `0x43BEF000` falls outside the `scratch` window and the frame stays in the SDRAM.

## 3. Connectors

| Peripheral | Base | Board connector | Pins of the top |
| :--- | :--- | :--- | :--- |
| `VIDEO` | `0x80100000` | VGA, through the ADV7123 converter | `VGA_R[7:0]`, `VGA_G[7:0]`, `VGA_B[7:0]`, `VGA_HS`, `VGA_VS`, `VGA_CLK`, `VGA_BLANK_N`, `VGA_SYNC_N` |
| `KBD` | `0x80007000` | PS/2 | `PS2_CLK`, `PS2_DAT` |
| `SD` | `0x80008000` | microSD, 4-bit native mode | `SD_CLK`, `SD_CMD`, `SD_DAT[3:0]` |

The video mode is the 640x480 at 60 Hz of the board package, with the same 4:3 scaling as [doom](doom.md). The reset button is `KEY[0]`, which restarts only the core and keeps the content of the SDRAM.

## 4. Compile and load

The Quartus project needs `riscv-tools` 1.54.1 or newer, which connects the `VGA_CLK` of the converter to the pixel clock. At the root of this repository, with Quartus Prime Lite 25.1 on the `PATH`:

```bash
riscv-tools --root . --config src/cyclone-iv-e/doom-de2-115/config.yaml program --compile-only --seed 6
```

`riscv-tools board generate` copies the `boot_memory_init.mif` and the `init.mif` of the platform folder into the project, and without them the BOOT_MEMORY comes out zeroed in the `.sof` and the core does not start.

The `.sof` comes out as `build/doom-de2-115-de2-115/output_files/doom_de2_115_de2_115.sof`. `doom_de2_115_de2_115.sta.summary`, in the same folder, lists the slack of each clock, and all of them must be positive.

| Step | Operation |
| :--- | :--- |
| 1 | Program the FPGA with the `.sof` |
| 2 | Write `doom.bin` from `0x1000` through the debug port of the SDRAM, with `scripts/load_flash.py` of the [DOOM](https://github.com/insper-riscv/DOOM) repository and the board `de2-115` as the third argument |
| 3 | Program the `.sof` again, which restarts the core, and the BOOT_MEMORY jumps to `0x1000` |

Reconfiguring the FPGA keeps the image while the board stays powered. After a power cycle, the three steps are repeated.

## 5. Timing constraint of the SDRAM read

The generated `.sdc` declares a multicycle path of 2 cycles for setup and 1 for hold on the SDRAM read, from the clock of the `DRAM_CLK` pin to the clock of the controller. The hold declaration relaxes the analysis: with the strict check (hold multicycle equal to 0), the hold slack of the read is between $-1.01$ ns and $-0.44$ ns, without counting the delays of the board traces.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
