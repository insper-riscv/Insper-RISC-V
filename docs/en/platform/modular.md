# `modular` platform: memories and caches in any combination

## 1. What it is

A single simulation top, `modular_sim_top` (`src/simulation/modular/`), instantiates the [SoC](../soc/soc.md) and adds the three-phase clock and the chip models to it. The SoC builds the core with four independent choices: the instruction memory and the data memory direct or on the bus, and the instruction cache and the data cache present or not. A memory on the bus sits in a simulated chip model of configurable size. It serves any variation of the core (the `config_pkg` picks the extensions), runs the programs of the test repositories (section 7) and is the base of the ACT4 simulation of the Core profiles.

The top also wires, through generics, optional board peripherals (switches, buttons, displays and the two UARTs) that the [ten platforms](dez-plataformas.md) use; the window table always carries the peripherals of `platform.yaml`, and without the generic the peripheral is not instantiated.

Every combination has the BOOT_MEMORY, the boot memory that leaves the CPU in a known state, and the instruction memory always starts right after it.

## 2. The choices and the architectures

| Choice | Generic | Values |
| :--- | :--- | :--- |
| Instruction memory | `instr_external` | direct (false) or on the bus (true) |
| Data memory | `data_external` | direct (false) or on the bus (true) |
| Instruction cache | `mem_l1i` | without or with |
| Data cache | `mem_l1d` | without or with |

The caches speak the bus protocol, so a cache exists only on the bus side: the instruction cache requires `instr_external` and the data cache requires `data_external`, the strict rule of the `check_isa` of the `config_pkg`. Of the 16 combinations of `instr_external`, `data_external`, `mem_l1i` and `mem_l1d`, 9 are valid and 7 are refused.

| `instr_external` | `data_external` | Valid cache combinations |
| :---: | :---: | :--- |
| false | false | no cache |
| false | true | no cache or only the data cache |
| true | false | no cache or only the instruction cache |
| true | true | all four: no cache, only instruction, only data or both |

Each memory is in the core or on the bus, and the simulated chip plays it when it is on the bus. The 9 valid combinations give distinct structures, one per pair of sides.

| Instruction memory side | Instruction fetch | Instruction memory data |
| :--- | :--- | :--- |
| Direct | Two-port internal instruction memory | Second port of the internal instruction memory |
| On the bus, no cache | Fetch bridge, which keeps only the current line | Data router, arbiter and FLASH chip |
| On the bus, with cache | Instruction cache | Data router, arbiter and FLASH chip |

| Data memory side | Data access |
| :--- | :--- |
| Direct | Internal data memory of the core |
| On the bus, no cache | Interconnect, word by word, straight to the data memory chip |
| On the bus, with cache | Interconnect, data cache and data memory chip |

The four architectures that the test repositories and ACT4 use are the following.

| Architecture | `--memory` | Instruction memory | Data memory | Caches |
| :--- | :--- | :--- | :--- | :--- |
| A | `instr=int,data=int,icache=off,dcache=off` | internal | internal | none |
| B | `instr=int,data=ext,icache=off,dcache=on` | internal | external | data |
| C | `instr=ext,data=int,icache=on,dcache=off` | external | internal | instruction |
| D | `instr=ext,data=ext,icache=on,dcache=on` | external | external | both |

When not given, the `mem_l1i` and `mem_l1d` generics are `instr_external` or `MEM_L1I` of the package, and `data_external` or `MEM_L1D` of the package. The names `integrated`, `external-data`, `external-instruction` and `external` stand for the architectures A, B, C and D, chosen by `instr_external` and `data_external`.

## 3. Data paths

### 3.1. Data via port

When the instruction memory or the data memory is on the bus, the core has the external data port. The interconnect splits off the peripherals of the window table, ends in an error what has no slave and hands the request to the data cache or, without one, straight to the memory side, with the addresses of the map and one word at a time.

| Instruction memory on the bus | Data memory on the bus | Destination of the data requests |
| :--- | :--- | :--- |
| no | yes | Data memory chip |
| yes | no | Data router: the instruction memory goes to the FLASH chip and what falls outside it answers zero |
| yes | yes | Data router: the instruction memory goes to the FLASH chip and the rest to the data memory chip |

With the instruction memory via port, the data router and the instruction memory arbiter sit between the core and the chip, and the instruction fetch is the other input of the arbiter. With both via port, a second router sends the fetch to the instruction memory or to the data memory chip.

### 3.2. Data read without a data cache

The write-back stage (WB) reads the data of a load after the request ends, and by then the address of the core has changed. The data cache keeps the data, but without it the data router would choose the region by the new address and return the wrong data. The data router then uses `hold_rdata`, which makes the data read follow the region of the last completed request (documented in the `mem_region_router` of Memory).

### 3.3. Memory on the bus with and without a cache

| Combination | How the simulation builds it |
| :--- | :--- |
| Memory on the bus with a cache | The cache sits over the chip model, with the latency of the chip generics; the cache only adds latency on a miss |
| Instruction memory on the bus without an instruction cache | The fetch bridge reads the FLASH chip, which serves word and line requests |
| Data memory on the bus without a data cache | The interconnect talks to the data memory chip with word requests |

Both simulated chips serve word requests without a cache. The instruction memory and the SDRAM of the DE0-CV board stay behind the caches in the board top, which does not change with the choice.

## 4. Memory map

The map comes from generics and holds for the core and for the top. Its source is `src/simulation/modular/platform.yaml`, and the values are those of the ACT4 simulation.

| Item | Origin and use |
| :--- | :--- |
| Generated files | `riscv-tools generate-memory-map` writes the `modular_map_pkg.vhd` package, `memory_map.h`, the linker specs file and the linker script of the BOOT_MEMORY (`make generate`; CI verifies with `make generate-check`) |
| `ISA_*` and `PRIV_*` constants | They come from `core.extensions`; the core and the SoC read them from the `config_pkg`, and the top does not pass them on as generics. `ISA_SSCOFPMF` needs `Zihpm` and `Interrupts` |
| Fixed sizes | `BOOT_MEMORY_BITS` (12) and `INSTR_STORAGE_BYTES` (1048576) |
| Memory choice | The `memory` section gives the default (both memories in the core, no cache), which yields `INSTR_ON_BUS`, `DATA_ON_BUS`, `MEM_L1I` and `MEM_L1D`. `--memory` of `riscv-tools` replaces the choice for one run, and each test overrides it through the parameters of `tests.json` |
| Checks | `riscv-tools check-memory-map` covers, through the `checks` section, the handwritten copy of the data memory base in the tests and the platform header of the test repository |

| Region | Start | End | Generics |
| :--- | :--- | :--- | :--- |
| BOOT_MEMORY | `0x00000000` | `0x00001000` | `boot_memory_size_bytes` |
| Instruction memory | right after the BOOT_MEMORY, `0x00001000` | `0x00100000` | `instr_end_kib` |
| Data memory | `0x00100000` | `0x00200000` | `data_base_kib`, `data_end_kib` |
| Peripherals | the windows of the table of the map package, from `0x80000000` | | `periph_count`, `periph_bases`, `periph_masks` |

The limits are in KiB. The words that the host and the program share (the standard output, `tohost` and `fromhost`) sit at the top of the data memory, in the last 4 KiB page, which the caches bypass. The BOOT_MEMORY clears those words and jumps to the start of the instruction memory.

## 5. Sizes

Every size is a power of two, checked at elaboration time by the `log2_exact` of `utils_pkg`, and a value outside the rule fails the elaboration.

| Generic | Unit | Default |
| :--- | :--- | :--- |
| `boot_memory_size_bytes` | bytes | 4096, power of two of at least 1 KiB |
| `instr_size_bytes` | bytes | 1048576 (1 MB) |
| `data_size_bytes` | bytes | 1048576 (1 MB) |
| `icache_size_bits` | bits | 4096 (4 kbit) |
| `dcache_size_bits` | bits | 4096 (4 kbit) |

The `flash_first_latency`, `flash_next_latency` and `ext_ram_latency` generics give the latency of the chips in clock edges.

## 6. How to use

The images enter through the `boot_memory_file`, `instr_file` and `data_file` generics, one 32-bit word per line in hexadecimal.

| Port | Use |
| :--- | :--- |
| `i_clk`, `i_rst` | Base clock and reset |
| `i_dbg_word_addr`, `o_dbg_word_data` | Reads a word of the data memory chip by index, without going through the caches. It is how the testbench sees `tohost` when it is in the chip |
| `o_dmem_en`, `o_dmem_wren`, `o_dmem_addr`, `o_dmem_wdata`, `o_dmem_byteena` | The bus of the internal data memory of the core, which the testbench watches when the data memory is in the core |

GHDL allocates the memory arrays on the stack, so simulating 1 MB memories needs the stack limit raised (`ulimit -s unlimited` or `--max-stack-alloc=0`).

## 7. Programs of the test repositories

`src/simulation/modular/config.yaml` takes the platform to `riscv-tools`: the runtime (`boot_memory.S`, `_exit.c`, `stdio.c`, `spike_exit.S`), the linker script and the specs file generated from the map, the cocotb testbench and the list of VHDL sources. Nothing of the map is written in it. The profile and the memories of a run come from the command line, without changing any versioned file.

```bash
ulimit -s unlimited
riscv-tools --profile rv32im_zicclsm_zicntr_zihpm_zifencei_zimop_zicond \
  --memory instr=ext,data=int,icache=on,dcache=off \
  platform sync --prefix Insper-RISC-V \
  --source Insper-RISC-V/src/simulation/modular/config.yaml \
  --output tools/riscv_build/config.generated.yaml
```

The command writes, in the test repository, `config.generated.yaml` with the `INSTR_EXTERNAL`, `DATA_EXTERNAL`, `MEM_L1I`, `MEM_L1D`, `ICACHE_SIZE_BITS` and `DCACHE_SIZE_BITS` generics and the text of the `config_pkg` of the profile in `sim.config_pkg`, which the simulation compiles in place of the `config_pkg.vhd` of the platform (the base and the extensions of the profile are not generics of the top). A file that extends it and points `paths.include_dir` to the header directory of the modular platform (`tools/riscv_build/include-modular` of the test repository, with the map of section 4) compiles and simulates the programs of `c/` and `asm/` with `compile --emit hex` and `sim`.

| Item | Behavior on the modular platform |
| :--- | :--- |
| BOOT_MEMORY | Clears the standard-output header, `tohost` and `fromhost` and jumps to the instruction memory; it runs `fence.i` only when the profile has Zifencei |
| Standard output | Linear 1 KiB buffer at the top of the data memory |
| Display | Not wired; the timer, the switches, the keys and both UARTs are on |
| Testbench | Watches the bus of the data memory of the core and the external bus at the same time, detects the `tohost` write and, in tests with a `golden.json`, checks the data memory rebuilt from the writes |
| Time limit | 2000000 core cycles |

## 8. Verification

`tests/python/runner.py` runs a minimal program on the structures of section 2. The program stores `0x5A` at the data memory base, reads it back, adds 1 and stores the result in the next word, and the test checks the two words in the data memory of the core or in the external chip. Every entry uses the same two images, `boot_to_rom.hex` and `rom_program.hex`, generated by `tests/python/gen_modular_images.py`.

| `tests.json` entry | Instruction memory | Data memory |
| :--- | :--- | :--- |
| `ModularIntegrated` (A) | in the core | in the core |
| `ModularExternalData` (B) | in the core | via port, data cache |
| `ModularExternalInstruction` (C) | via port, instruction cache | in the core |
| `ModularExternal` (D) | via port, instruction cache | via port, data cache |
| `ModularRomBridge` | via port, fetch bridge | in the core |
| `ModularRamDirect` | in the core | via port, direct |
| `ModularBridgeDirect` | via port, fetch bridge | via port, direct |
| `ModularBridgeDcache` | via port, fetch bridge | via port, data cache |
| `ModularIcacheDirect` | via port, instruction cache | via port, direct |
| `ModularBridgeCaches` | via port, instruction cache | via port, data cache |
| `ModularInterrupts` | in the core, with `ISA_ZICSR` of the `config_pkg` and the CLINT in the peripheral window | in the core |

The entries that extend `ModularIntegrated` (`extends` in `tests.json`) inherit the list of sources and change only the parameters. `make check-tops` elaborates the top and `make check-generics` checks that the top declares the switch generics of the generated package that are neither ISA nor privilege ones (the caches).

`ModularInterrupts` runs the `integrated` model with `ISA_ZICSR` on in the `config_pkg` and the `rom_irq_program.hex` image: the program writes the largest value to `mtimecmp`, reads `mip` (MTIP low), arms `mtimecmp` a few ticks ahead of `mtime` and waits for the MTIP bit of `mip`. The `mtimecmp` of the CLINT is cleared synchronously and the clock generator stops the clocks in reset, so the program writes it before reading `mip`.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
