# Memory architecture: BOOT_MEMORY + instruction memory + data memory (modified Harvard)

This document describes the memory of the `internal-mem` platform. The one of `de0-cv`, with the instruction memory and the SDRAM behind the caches, is in [de0-cv.md](de0-cv.md).

## 1. Summary

The core models the memory hierarchy of a real SoC with **3 logical roles**, implemented in **3 physical memory instances**:

| Role | Physical instance | Rewritten over JTAG? | Who accesses it |
| :--- | :--- | :--- | :--- |
| BOOT_MEMORY | `BOOT_MEMORY` | No, only at the initial compile | Instruction fetch only (IF) |
| Instruction memory | `FLASH` | Yes, at each test change, by the JTAG loader | Port A for the IF and port B for the MEM and the loader |
| Data memory | `RAM` | No (JTAG only reads and writes data) | IF never. MEM always |

This is called **modified Harvard**. A "true" Harvard would have fully independent instruction and data buses, with no overlap. Here, IF fetches instructions from the BOOT_MEMORY and the instruction memory (never from the data memory), and the MEM stage (load and store) only touches the data memory, **except** for one deliberate opening. The MEM stage can also read the instruction memory through its port B, only so `crt0` copies `.data` from the instruction memory to the data memory at boot. This is the only exception to the instruction and data separation, see [Instruction memory: the firmware of each test](#22-instruction-memory-the-firmware-of-each-test) below.

## 2. The three roles in detail

### 2.1. BOOT_MEMORY: the fixed bootloader

Programmed **once**, as part of the initial full Quartus compile (`quartus_sh --flow compile` and `quartus_pgm`), and never rewritten over JTAG afterwards, unlike the instruction memory. It holds `boot_memory.S` (`Platform/src/test/internal-mem/runtime/boot_memory.S`). That is the reset vector, which clears tohost, fromhost and the `stdout` header and jumps to the instruction memory, and the wait and restart loop (`rv32_wait_restart`) that lets `riscv-tools run` change tests without reprogramming the whole FPGA. See [atualizacao-de-programa.md](atualizacao-de-programa.md) for the full flow of that change.

It is generic on purpose and knows nothing about a test. The picolibc `crt0`, inside the image of each test (starting at `0x1000`), copies `.data`, zeroes `.bss` and calls `main`. What the BOOT_MEMORY and the program agree on is only the entry point, the address of `rv32_wait_restart` and the words at the top of the data memory. See [runtime.md](runtime.md) and [atualizacao-de-programa.md](atualizacao-de-programa.md).

### 2.2. Instruction memory: the "firmware" of each test

The real program of each test (`.init`, `.text` and `.rodata`, plus the initial image of `.data`), rewritten by the JTAG loader (`flash_loader`, from Memory) every time a test changes. Physically it is a true dual-port `altsyncram` (not a real flash), **a single copy**, but architecturally it represents the non-volatile storage. It is only rewritten explicitly between runs, never by the CPU at run time.

Port A is the instruction fetch (IF) and port B is the data read of the MEM stage, which the `.data` copy loop of `crt0` uses (`lw a0, 0(t1)`, where `t1` points into the instruction memory, the LMA of `.data`). The loader halts the core (its halt output feeds `core_reset`), writes the image through port B and releases the core, which restarts from the BOOT_MEMORY. With the core running the write enable is forced to `'0'` in hardware, and the core only reads. The protocol is in the Memory documentation (`flash_loader`), and the host picks this path with `quartus.instr_write_method: jtag_loader`.

### 2.3. Data memory: the real data

`.data`, `.sdata`, `.sbss`, `.bss`, stack and heap. It is the only memory the MEM stage (load and store) always reaches for writing. `.rodata` (large constants) stays resident in the instruction memory and is never copied here. The last 1056 bytes of the physical space of the IP are reserved (outside the `__ram_size` that `rv32im-fpga.specs` gives the test) for tohost and fromhost (4 words, HTIF convention, with 2 free words) and the `stdout` buffer (1032 bytes, see [runtime.md](runtime.md)).

## 3. Memory map

| Region | Base | Size | Words | widthad |
| :--- | :--- | :--- | :--- | :--- |
| BOOT_MEMORY | `0x00000000` | 4K | 1024 | 10 |
| Instruction memory | `0x00001000` | 28K | 7168 | 13 |
| Data memory (map window) | `0x00008000` | 160K | 40960 | N/A |
| Data memory (physical memory) | `0x00008000` | 256K | 65536 | 16 |
| Data memory (usable, `rv32im-fpga.specs`) | `0x00008000` | 160K minus 24 minus 1032 bytes | N/A | N/A |
| `stdout` (header and data) | `0x0002FBE0` | 1032 bytes | N/A | N/A |
| fromhost | `0x0002FFF0` | 2 words | N/A | N/A |
| tohost | `0x0002FFE8` | 2 words | N/A | N/A |
| `__stack` (initial sp) | `0x0002FBE0` | N/A | N/A | N/A |

The instruction memory takes `0x00001000` to `0x00008000` (**28K**), where the data memory starts.

### 3.1. The RAM block limit

The Cyclone V 5CEBA4F23 has 308 M10K blocks of 10 Kbit, a limit on the number of blocks as well as on total bits. The Fitter report of the current map records the usage below, 288 blocks (94 % of the ceiling).

| Memory | M10K blocks |
| :--- | ---: |
| `BOOT_MEMORY` | 4 |
| `FLASH` | 28 |
| `RAM` | 256 |
| **Total** | **288 of 308** |

## 4. JTAG indexes (`config.yaml: quartus:`)

Only the `RAM` declares `ENABLE_RUNTIME_MOD`, so it is the only In-System Memory Content Editor instance and has index 0 (`quartus.data_mem_instance`; `tohost` and `fromhost` live inside the data memory, so they share its index). The `BOOT_MEMORY` is written only at the initial compile, and the `FLASH`, rewritten by the loader, has no index (`quartus.instr_mem_instances: []`).

## 5. LEDs (`core_fpga_test.vhd`)

| LED | Signal | Meaning |
| :--- | :--- | :--- |
| o_ledr(0) | `Blinky` | Blinks straight from `i_clock_50`, unrelated to the core, "board alive" |
| o_ledr(1) | `pll_locked` | Should stay **always on** after the FPGA is configured. Off means the PLL never locked |
| o_ledr(2) | `i_fpga_reset_n` | On means the physical reset button is **released**. Off means it is pressed |
| o_ledr(3) | `not core_reset` | On means the core is out of reset and running. Off means the core is in reset (PLL without lock, or button pressed) |
| o_ledr(4) | `flash_halt` | Lit = core halted by the instruction memory loader (reset held while the image is written) |
| o_ledr(5) | `trap_seen` | On means the core took an exception (`o_trap_take`, with or without Zicsr) since the last reset; the `KEY4` button clears it |
| o_ledr(6-9) | (unused) | Free |

As a quick diagnostic without opening a JTAG session, if o_ledr(1) or o_ledr(3) is off, the problem is **before** the core (PLL or reset) and no test will run. If both are on and a test still does not pass, the problem is in the software or the core logic, not in the board configuration.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
