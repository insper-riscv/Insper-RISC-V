# SoC (`soc`)

🌐 [Português](../../pt-br/soc/soc.md) · [English](../../en/soc/soc.md)

## 1. What it is

The `soc` entity (`Platform/src/soc/soc.vhd`) is the board-independent system on chip. It holds the core, the caches, the memory bridges and routers, the interconnect, the CLINT, the PLIC and the I/O peripherals, and connects everything through interface contracts. It has no board pin, no family name and no chip model. Whoever instantiates it supplies the two clocks, the reset and the backends of the memory regions.

The simulation top `modular_sim_top` instantiates it and adds the three-phase clock generator and the chip models. A board top instantiates the same `soc` and adds the PLL, the pin ring and the controllers of the real chips. All the SoC logic exists once, and the choice between simulation and board stays outside it.

### 1.1. Blocks

The `soc` entity validates the generics and connects four blocks, which exchange signals through records. The records, the default PLIC lines and the peripheral table live in the `soc_pkg` package, which every block reads. Each entity and the package have their own file in `Platform/src/soc/`.

| Block | Content | Instances |
| :--- | :--- | :--- |
| `soc_tile` | Core, data interconnect, instruction cache and data cache | One per hart |
| `soc_memory` | Routers, arbiter and fetch bridge up to the chip faces | One |
| `soc_interrupts` | CLINT and PLIC | One |
| `soc_peripherals` | GPIO, display, consoles, FLASH controller, timers and external peripherals | One |

In the elaborated hierarchy, the core is `inst_soc.inst_tile.inst_core`.

## 2. Clocks and reset

| Port | Role |
| :--- | :--- |
| `i_clk_core` | Core, data memories, interconnect, data caches and peripherals |
| `i_clk_fetch` | Instruction memories (BOOT_MEMORY and direct instruction memory), in phase with the core clock |
| `i_rst` | Reset, active at `'1'` |

The SoC generates no clock. The top picks the phase of each one and the reset latency.

## 3. Memory faces

Each region the core reaches has a face of ports. The face of a region that is not on the bus stays idle, with outputs at zero and inputs ignored.

| Region | SoC ports | Backend the top connects |
| :--- | :--- | :--- |
| BOOT_MEMORY | `o_if_addr`, `o_if_rden`, `i_boot_data` | FPGA memory block with an initial image |
| Direct instruction memory | `o_if_addr`, `o_if_rden`, `i_imem_data`, `o_imem_addr2`, `o_imem_rden2`, `i_imem_data2` | Dual-port memory block |
| Instruction memory on the bus | `o_flash_*`, `i_flash_*` | FLASH chip, emulated or device |
| Direct data memory | `o_dmem_*`, `i_dmem_rdata` | FPGA memory block |
| Data memory on the bus | `o_dmemd_*` and `o_dmemi_*`, with `i_dmemd_*` and `i_dmemi_*` | Data memory chip, emulated or device |

A cache exists only on the bus side: the instruction cache requires `instr_on_bus` and the data cache requires `data_on_bus`, the strict rule of the `check_config` of the `config_pkg`. The valid combinations of instruction memory, data memory and caches are the 9 that the `check_config` of the `config_pkg` accepts, and the core reaches each memory over the bus exactly when the platform puts it there.

The core reaches the instruction memory through the bus with `instr_on_bus` and the data memory with `data_on_bus`.

Every address outside the BOOT_MEMORY, the instruction memory and the data memory leaves through the external port and reaches the interconnect, which sends it to a peripheral of the window table or ends it in an error (see the [interconnect](../interconnect/ext_interconnect.md)). With no interconnect, every external access ends in an error.

The FLASH chip face carries the byte address, the read, the line request, the advance and the 96-bit line, and returns the ready response, the word, the line and the busy signal that feeds the Zihpm. The data memory chip face has a data port and an instruction port, with the same signals as the memory contract. The data paths between the core and these faces are in [modular](../platform/modular.md).

## 4. I/O roles

The I/O roles have their width set by a generic, and a role of width zero is omitted together with its peripheral. The pin polarity is one generic per role, which the top resolves. The program always sees the value active at `'1'`.

| Role | Presence | Width | Polarity | Port |
| :--- | :--- | :--- | :--- | :--- |
| Switches | `soc_switches` | `switches_width` | `switches_active_low` | `io_switches` |
| Keys | `soc_keys` | `keys_width` | `keys_active_low` | `io_keys` |
| Display | `soc_display` | `display_digits` | `display_active_low` | `o_display_hex`, `o_display_value` |

The switches and keys are GPIO blocks, and the display is the `seg_display` register. Each GPIO role is a single group with the pins in natural order and the role polarity replicated on every pin (`pin_active_low`), and the SoC wires the whole read word to the peripheral window, with the bits above the width at zero. The GPIO and the display accept width zero (the role is omitted) and have a polarity generic, described in the documents of the Peripherals repository. The console in pins mode takes the polarity of its two lines from `uart_tx_invert` and `uart_rx_invert`. The JTAG console and the pins console have the ports `i_uart_*`, `o_uart_tdo`, `i_uart_rx` and `o_uart_tx`, and the timer, the CLINT and the PLIC have no board port.

## 5. Map and generics

The memory map arrives by generics with no default: `boot_memory_size_bytes`, `instr_end_kib`, `data_base_kib` and `data_end_kib`. The values come from `platform.yaml`, through the package that the top reads. The core reads the same map from the `config_pkg` that `platform.yaml` generates for the platform (`generate.config_pkg`), and the SoC checks in assertions that these generics agree with it. The base, the core extensions, the interrupts and the data cache (`RVE`, `ISA_*`, `PRIV_*`) are not generics: the core and the SoC read them from the `config_pkg`. The instruction cache (`mem_l1i` and the sizes), the PLIC and CLINT parameters (`plic_*`, `clint_*`) and the table indices of the peripherals are generics. The window table (`periph_count`, `periph_bases`, `periph_masks` and `strict_periph`) comes from the map package of the platform, and the SoC connects each peripheral by its index.

### 5.1. Map and cache generics

| Group | Generics | Default |
| :--- | :--- | :--- |
| Map | `boot_memory_size_bytes`, `instr_end_kib`, `data_base_kib`, `data_end_kib` | none |
| Regions on the bus | `instr_on_bus`, `data_on_bus` | `false` |
| Window table | `periph_count`, `periph_bases`, `periph_masks`, `strict_periph` | the default table of eight 256 MiB windows, 64 KiB of registers and `true` |
| Instruction cache | `mem_l1i` | `false` |
| Cache sizes | `mem_l1i_size_bits`, `mem_l1d_size_bits` | 4096 bits |
| Cache window | `cache_window_bits`, from 26 to 29 (26 is 64 MiB, 27 is 128 MiB, the address window the tag covers) | 26 |
| Zihpm counters | `hpm_counters`, from 0 to 29, and `hpm_width`, from 0 to 64 bits | 29 and 64 |
| Interrupts | `clint_tick_cycles`, `clint_index`, `plic_index`, `plic_n_sources`, `plic_priority_bits`, `plic_addr_width` | 1 cycle, CLINT at index 6 and PLIC at 7, 6 sources, 3 bits, 20 bits |
| Timers | `timer_indices` (the index of each one in the window table) and `timer_irq_ids` (the PLIC source of each one, 0 for no line); one timer per element, no ceiling | `NO_INTEGERS`, an empty-table marker, and no timer |
| Peripheral indices | `switches_index`, `keys_index`, `uart_pins_index`, `uart_jtag_index`, `display_index`, `flash_ctrl_index` | 1, 2, 3, 4, 5 and 3 |
| Peripheral presence | `soc_switches`, `soc_keys`, `soc_display`, `soc_uart_jtag`, `soc_uart_pins` | `false` |
| Role widths | `switches_width`, `keys_width`, `display_digits` | 10, 4 and 6 |
| Pin polarity | `switches_active_low`, `keys_active_low`, `display_active_low`, `uart_tx_invert`, `uart_rx_invert` | `false`, except the display (`true`) |
| PLIC lines of the single peripherals | `switches_irq_id`, `keys_irq_id`, `uart_pins_irq_id`, `uart_jtag_irq_id`, `flash_ctrl_irq_id` (0 means no line) | 3, 4, 1, 2 and 6 |
| External peripherals | `ext_indices`, `ext_irq_ids`, `ext_addr_width` (the SoC takes their window to the `o_ext_*`, `i_ext_rdata` and `i_ext_irq` ports) | none, none and 16 |

### 5.2. Critical path cuts and program update

The generics below turn on what boards with a high clock need, all off by default.

| Generic | Effect |
| :--- | :--- |
| `registered_irqs` | The three interrupt lines enter the core through a register, one more cycle of latency, and leave the path that decides taking the interrupt |
| `fast_mem_l1i_select` | The instruction cache picks the region from the registered address and does not check the address on every lookup; it needs the fetch clock to be staggered from the core clock |
| `mem_l1d_write_buffer`, `mem_l1d_scratch_kib`, `mem_l1d_scratch_base_kib` | Write queue and internal memory of the data cache (0 means none) |
| `early_fetch_addr` | The instruction memories read the address of the next-cycle PC; with an instruction cache it requires `fast_mem_l1i_select` |
| `mem_l1d_bypass` and `mem_l1d_bypass_page` | The 4 KiB page given (the one at the top of the data memory) is never kept in the data cache, because the words the host shares with the program live there |
| `soc_flash_ctrl` and `flash_ctrl_index` | The program update FLASH controller sits in the window of the given index, with the interrupt on line `flash_ctrl_irq_id` (6 by default) and the chip commands on `o_flash_cmd_*` and `i_flash_cmd_*` |
| `i_inval_valid`, `i_inval_first` and `i_inval_last` (ports) | The rewritten instruction memory region, which drops the lines of both caches |
| `i_display_*`, `o_display_tdo` and `o_display_fail` (ports) | The Virtual JTAG through which the host reads and writes the display register and the failure flag; the board top wires the node of index 2 |

### 5.3. Generic validation

Elaboration of the SoC stops with `severity failure` when a combination of generics makes no sense, and the message names the generic and the cause.

| Rule | Generics |
| :--- | :--- |
| The BOOT_MEMORY is a power of two and a multiple of 1 KiB | `boot_memory_size_bytes` |
| The map is ordered with no overlap: BOOT_MEMORY, instruction memory and data memory | `instr_end_kib`, `data_base_kib`, `data_end_kib` |
| The regions and the caches agree with the `config_pkg`, and a cache requires its memory on the bus | `instr_on_bus`, `data_on_bus`, `mem_l1i` |
| The window table is aligned, has contiguous masks and no overlap | `periph_bases`, `periph_masks`, `periph_count` |
| The instruction memory and the data memory on the bus fit the cache windows | `cache_window_bits`, `instr_end_kib`, `data_base_kib`, `data_end_kib` |
| Each existing cache has a power-of-two size of at least 256 bits | `mem_l1i_size_bits`, `mem_l1d_size_bits` |
| The options of a cache only apply with it | `mem_l1d_bypass` requires `MEM_L1D` of the `config_pkg`, `fast_mem_l1i_select` requires `mem_l1i`, `early_fetch_addr` with an instruction cache requires `fast_mem_l1i_select` |
| The polarity of the UART pins only applies to the pins role | `uart_tx_invert` and `uart_rx_invert` require `soc_uart_pins` |
| A present peripheral has an index inside the table, and two do not share one | `clint_index`, `plic_index`, `switches_index`, `keys_index`, `display_index`, `uart_jtag_index`, `uart_pins_index`, `flash_ctrl_index` |
| A present peripheral has a line up to `plic_n_sources`, and two do not share one | `switches_irq_id`, `keys_irq_id`, `uart_jtag_irq_id`, `uart_pins_irq_id`, `flash_ctrl_irq_id`, `timer_irq_ids`, `ext_irq_ids` |

The coherence among the extensions (the counters require Zicsr, the interrupts and Sscofpmf require Zicsr) is checked by the `config_pkg`, which `riscv-tools generate-config-pkg` generates from `platform.yaml`.

## 6. PLIC lines

Each single-instance peripheral connects its interrupt to the PLIC line of its `*_irq_id` generic, whose default is the `LINE_*` constant of `soc_pkg`. The timers have no default line. Each one uses its own, from `timer_irq_ids`, which the generator picks from 5 up, skipping the default lines.

| Default line | Source |
| ---: | :--- |
| 1 | Console in pins mode |
| 2 | Console over JTAG |
| 3 | Switches |
| 4 | Keys |
| 5, 7, 8 and on | One timer per line, in the order of `peripherals` (5 is the first free one) |
| 6 | FLASH controller |

The number of sources (`plic_n_sources`) covers the highest timer line. `make check-irq-sources` checks the default lines against the `interrupts.sources` list of the `platform.yaml` of `modular` and `de0-cv` and refuses a timer pinned to one of them.

### 6.1. N timers

The `soc` generates, with a `for generate` over `timer_indices`, one timer instance per element, with `p_we`, `p_re` and the `p_rdata` slice of its index. The interrupt output goes to the matching `timer_irq_ids` line, and zero leaves the timer without a line. The tables come from the map package (`TIMER_INDICES` and `TIMER_IRQ_IDS`), and the `modular_sim_top` top connects them with `soc_timer`.

| Elaboration refuses | Condition |
| :--- | :--- |
| Index | Outside the table or shared with another peripheral |
| Line | Repeated, above `plic_n_sources` or on the line of another present peripheral |

## 7. Verification

The `SocRoles` entry of `tests.json` instantiates only the `soc`, with no chip model. The test plays the BOOT_MEMORY and the three-phase clock, runs a program that reads four active-low switches and stores the word read in the data memory, and checks that the program sees it with the polarity inverted and that the chip faces stay idle with internal memories. The `SocTimers0`, `SocTimers1` and `SocTimers3` entries instantiate the `soc` through `soc_timers_top` with zero, one and three timers: the program writes a different top value to each of the three windows and reads it back (each timer answers only on its window), starts timers 0 and 2 with the interrupt enabled and reads the pending register of the PLIC (only the lines 5 and 8 of the timers that exist are raised). The `modular_sim_top` platforms prove the SoC with every memory and cache combination, and `make check-tops` elaborates it on the ten platforms.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](../../../LICENSE).
