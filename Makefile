# The parent repository: it pins only Platform (the SoC, the external interconnect, the boot code, the board packages and
# the modular simulation top), which carries Common-Components, Core, Memory and Peripherals as its own submodules.
# This Makefile runs only what is its own or integrates them (each module runs its own checks, tests and proofs in its CI).
# `git submodule update --init --recursive` first. The riscv-tools command comes from
# the toolchain image of insper-riscv/Infra.
SHELL := /bin/bash

SUBREPOS := Platform/Common-Components Platform/Core Platform/Memory Platform/Peripherals
# Core, Memory and Peripherals carry their own copy of Common-Components as a submodule
# (Core in src/common since its R.1 layout); those nested copies are left out of the checks over the tree.
NESTED   := ! -path 'Platform/Core/src/common/*' ! -path 'Platform/Memory/src/common/*' ! -path 'Platform/Peripherals/src/common/*'
# The platforms of this repository: the simulation-only ones and the board ones.
P  := src/simulation/internal-mem
PF := src/cyclone-v/de0-cv
PD := src/cyclone-v/doom
# The DOOM platform on the DE2-115: a board platform with no simulation top of its own.
PD2 := src/cyclone-iv-e/doom-de2-115
PE := src/cyclone-v/external-data
PM := src/simulation/modular
PT := src/simulation/template
# The platforms of the two small boards: the reduced profile of the DE0-Nano and the full profile of the DE10-Lite.
PN := src/cyclone-iv-e/de0-nano
PL := src/max-10/de10-lite
# The ten platforms of the family (four for the tests, four on the board, two for the UART): one directory each, with its
# platform.yaml, and all of them run the same modular_sim_top (the sources of one are `sources <name>_map modular_sim_top`).
TEN := test-integrated test-external-data test-external-instruction test-external \
  fpga-integrated fpga-external-data fpga-external-instruction fpga-external fpga-uart-jtag fpga-uart-pins
# The directory of platform $$n of TEN, for a shell loop of a recipe.
TEN_DIR = $$(case $$n in test-*) echo src/simulation;; *) echo src/cyclone-v;; esac)/$$n
# The example platforms of the external peripherals, one per board in src/periph-examples (docs/pt-br/boards/perifericos-por-placa.md).
PERIPH := de0-cv de2-115 de0-nano de10-lite de10-nano de0-nano-soc mkr-vidor-4000
GHDL := ghdl
STD  := --std=08
WDIR := build/ghdl
# The source files of a top, in analysis order, from the provides of this repository and of its submodules.
SOURCES := riscv-tools --root . sources

# What is not a source of the design: tests, proofs, vendor code, build output and the Quartus IPs.
NOT_RTL  := ! -path '*/tests/*' ! -path '*/formal/*' ! -path '*/vendor/*' ! -path '*/build/*' ! -path '*/hw/*' ! -path '*/quartus/*' ! -path '*/.git/*' \
  ! -path 'Platform/Peripherals/src/ETH/rgmii/sim/*' ! -path 'Platform/Peripherals/src/MIPI/ddr/sim/*' ! -path 'Platform/Peripherals/src/HDMI/tmds/sim/*'

.PHONY: all sync paths check variants variants-check check-tops check-generics check-irq-sources check-sdram-split check-unique memory-map generate generate-check generate-sources sources-check test unit-tests formal clean

all: paths check unit-tests formal

sync:
	@set -e; uv sync -q; for s in $(SUBREPOS); do (cd $$s && uv sync -q); done

# Every file path that the configuration of this repository lists exists (its paths.yaml, its platforms
# included), and the tree has the shape the Capstone defines. The paths of the submodules are checked in
# the CI of each one.
paths:
	riscv-tools --root . check-paths --manifest paths.yaml
	riscv-tools --root . check-tree --kind top
	riscv-tools --root . check-boards

# What only this repository can check: the two simulation tops of the platforms build with the pinned
# submodules and no name is defined twice across them. The VHDL syntax of each submodule (and the profiles of
# the Core) is checked in the CI of each one.
check: sources-check variants-check check-tops check-generics check-unique check-irq-sources check-sdram-split

# GHDL analyzes and elaborates the simulation top of each platform. The instruction memory models open their image when
# they are elaborated (default.hex, from their generic), so a one-word one is put in the work directory.
check-tops:
	@rm -rf $(WDIR) && mkdir -p $(WDIR)
	@$(GHDL) -a $(STD) --work=work --workdir=$(WDIR) $$($(SOURCES) internal_mem_sim_top)
	@printf '00000000\n' > $(WDIR)/default.hex
	@cd $(WDIR) && $(GHDL) -e $(STD) --workdir=. rv32i3stage_core_sim_test
	@echo "the simulation top of internal-mem builds"
	@rm -rf $(WDIR) && mkdir -p $(WDIR) && $(GHDL) -a $(STD) --work=work --workdir=$(WDIR) $$($(SOURCES) de0_cv_sim_top)
	@cd $(WDIR) && $(GHDL) -e $(STD) --workdir=. rv32im_sdram_flash_sim_test
	@echo "the simulation top of the de0-cv platform builds"
	@rm -rf $(WDIR) && mkdir -p $(WDIR) && $(GHDL) -a $(STD) --work=work --workdir=$(WDIR) $$($(SOURCES) de0_cv_emulated_sim_top)
	@cd $(WDIR) && $(GHDL) -e $(STD) --workdir=. rv32im_sdram_flash_emulated_sim_test
	@echo "the simulation top of the de0-cv-emulated platform builds"
	@rm -rf $(WDIR) && mkdir -p $(WDIR) && $(GHDL) -a $(STD) --work=work --workdir=$(WDIR) $$($(SOURCES) doom_sim_top)
	@cd $(WDIR) && $(GHDL) -e $(STD) --workdir=. doom_sim_test
	@echo "the simulation top of the doom platform builds"
	@rm -rf $(WDIR) && mkdir -p $(WDIR) && $(GHDL) -a $(STD) --work=work --workdir=$(WDIR) $$($(SOURCES) external_data_sim_top)
	@cd $(WDIR) && $(GHDL) -e $(STD) --workdir=. rv32im_external_data_sim_test
	@echo "the simulation top of the external-data platform builds"
	@rm -rf $(WDIR) && mkdir -p $(WDIR) && $(GHDL) -a $(STD) --work=work --workdir=$(WDIR) $$($(SOURCES) template_sim_top)
	@cd $(WDIR) && $(GHDL) -e $(STD) --workdir=. template_sim_top
	@echo "the simulation top of the template platform builds"
	@rm -rf $(WDIR) && mkdir -p $(WDIR) && $(GHDL) -a $(STD) --work=work --workdir=$(WDIR) $$($(SOURCES) modular_map Platform/modular_sim_top)
	@cd $(WDIR) && $(GHDL) -e $(STD) --workdir=. modular_sim_top
	@echo "the simulation top of the modular platform builds"
	@for n in $(TEN); do \
	  rm -rf $(WDIR)/ten && mkdir -p $(WDIR)/ten && \
	  $(GHDL) -a $(STD) --work=work --workdir=$(WDIR)/ten $$($(SOURCES) $$(echo $$n | tr - _)_map Platform/modular_sim_top) && \
	  (cd $(WDIR)/ten && $(GHDL) -e $(STD) --workdir=. modular_sim_top) || exit 1; \
	  echo "the simulation top of the $$n platform builds"; \
	done

# Every switch constant of the generated package of a platform is a generic of its tops: the generics
# that the generate step and riscv-tools platform sync pass to GHDL must exist there.
check-generics:
	uv run --no-project python scripts/check_top_generics.py

# The numbers of the PLIC sources of the modular top and of every platform.yaml agree.
check-irq-sources:
	uv run --no-project --with pyyaml python scripts/check_irq_sources.py

# The split of the SDRAM of the de0-cv in instruction memory and data memory comes from its platform.yaml: other sizes that fit the chip are
# accepted, and the ones that do not fit are refused.
check-sdram-split:
	uv run --no-project --with pyyaml python tests/python/check_sdram_split.py

# No entity or package is defined in two repositories: they would clash in the library of any design
# that uses both. The asic/ folders are alternative implementations of the same entity, never listed together with the FPGA one.
check-unique:
	@dups=$$(find Platform -name '*.vhd' $(NESTED) $(NOT_RTL) ! -path '*/asic/*' -print0 \
	  | xargs -0 grep -HioE '^[[:space:]]*(entity|package)[[:space:]]+[A-Za-z0-9_]+[[:space:]]+is' \
	  | sed -E 's/^([^:]+):[[:space:]]*(entity|package)[[:space:]]+([A-Za-z0-9_]+).*/\3 \1/I' \
	  | awk '{n = tolower($$1); c[n]++; f[n] = f[n] " " $$2} END {for (k in c) if (c[k] > 1) print k ":" f[k]}'); \
	if [ -n "$$dups" ]; then echo "defined more than once:"; echo "$$dups"; exit 1; fi; \
	echo "no entity or package is defined twice"

# Every copy of the memory map (config, linker flags, boot memory, runtime, the core's VHDL, the Quartus IPs)
# agrees with platform.yaml, in each platform.
memory-map:
	riscv-tools --root . check-memory-map --platform $(P)/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PF)/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PF)-emulated/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PD)/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PD2)/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PE)/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PM)/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PT)/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PN)/platform.yaml
	riscv-tools --root . check-memory-map --platform $(PL)/platform.yaml
	@for n in $(TEN); do riscv-tools --root . check-memory-map --platform $(TEN_DIR)/platform.yaml || exit 1; done
	@for b in $(PERIPH); do riscv-tools --root . check-memory-map --platform src/periph-examples/$$b/platform.yaml || exit 1; done
	$(MAKE) generate-check variants-check sources-check

# The files written from the map of each platform (the linker flags, the linker script of the boot memory and
# the VHDL package of the generics): `make generate` writes them and `make generate-check` fails when one
# is out of date.
generate:
	riscv-tools --root . generate-memory-map --platform $(P)/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PF)/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PF)-emulated/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PD)/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PD2)/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PE)/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PM)/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PT)/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PN)/platform.yaml
	riscv-tools --root . generate-memory-map --platform $(PL)/platform.yaml
	@for n in $(TEN); do riscv-tools --root . generate-memory-map --platform $(TEN_DIR)/platform.yaml || exit 1; done
	@for b in $(PERIPH); do riscv-tools --root . generate-memory-map --platform src/periph-examples/$$b/platform.yaml || exit 1; done
	$(MAKE) variants

generate-check:
	riscv-tools --root . generate-memory-map --platform $(P)/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PF)/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PF)-emulated/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PD)/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PD2)/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PE)/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PM)/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PT)/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PN)/platform.yaml --check
	riscv-tools --root . generate-memory-map --platform $(PL)/platform.yaml --check
	@for n in $(TEN); do riscv-tools --root . generate-memory-map --platform $(TEN_DIR)/platform.yaml --check || exit 1; done
	@for b in $(PERIPH); do riscv-tools --root . generate-memory-map --platform src/periph-examples/$$b/platform.yaml --check || exit 1; done
	$(MAKE) variants-check

# The config_pkg of the modular platform with another memory combination, for the matrix tests of tests.json (each
# combination needs its own package, because the core reads the map from it): `make variants` writes them and
# `make variants-check` fails when one is out of date.
VARIANTS := rom_bridge:instr=external,data=internal,icache=off,dcache=off ram_direct:instr=internal,data=external,icache=off,dcache=off bridge_direct:instr=external,data=external,icache=off,dcache=off bridge_dcache:instr=external,data=external,icache=off,dcache=on icache_direct:instr=external,data=external,icache=on,dcache=off bridge_caches:instr=external,data=external,icache=on,dcache=on
VARIANT_DIR := src/simulation/modular/variants

variants:
	@for v in $(VARIANTS); do n=$${v%%:*}; m=$${v#*:}; mkdir -p $(VARIANT_DIR)/$$n; \
	  riscv-tools --root . --memory "$$m" generate-config-pkg --platform $(PM)/platform.yaml \
	    --output $(VARIANT_DIR)/$$n/config_pkg.vhd || exit 1; done

variants-check:
	@mkdir -p $(WDIR); for v in $(VARIANTS); do n=$${v%%:*}; m=$${v#*:}; \
	  riscv-tools --root . --memory "$$m" generate-config-pkg --platform $(PM)/platform.yaml \
	    --output $(WDIR)/variant_$$n.vhd >/dev/null || exit 1; \
	  cmp -s $(WDIR)/variant_$$n.vhd $(VARIANT_DIR)/$$n/config_pkg.vhd \
	    || { echo "out of date: $(VARIANT_DIR)/$$n/config_pkg.vhd (run make variants)"; exit 1; }; done; \
	echo "the config_pkg variants are up to date"

# The source lists of the tops (the config*.yaml, tests/python/tests.json and the .qsf files) come from the
# provides of the repositories, through `riscv-tools sources`: `make generate-sources` writes them and
# `make sources-check` fails when one is out of date. A new file of a submodule enters the tops through
# the provides of that submodule, never by editing a list here.
generate-sources:
	uv run --no-project python scripts/generate_sources.py

sources-check:
	uv run --no-project python scripts/generate_sources.py --check

# Per-entity cocotb tests of the RTL of the platforms (`make test TEST=clk_gen_3way`).
test:
	uv run python tests/python/runner.py $(TEST)

# The per-entity cocotb tests of this repository (the platforms) and the memory map check. The tests of
# Common-Components, Core, Memory and Peripherals run in the CI of each one (`make test` there), not here.
unit-tests: sync memory-map test

# The formal proofs of this repository only: the external interconnect (Platform/src/interconnect), with the engine
# FORMAL_ENGINE (yices, bitwuzla or abc-bmc3; bitwuzla by default). The proofs of the submodules
# run in the CI of each one. FORMAL_JOBS is empty by construction and stays as the list of the proofs
# of the submodules that this repository does not run. Each proof works in its own folder, -k lets the
# others finish when one fails and -O keeps the output of each target together.
FORMAL_JOBS :=

.PHONY: formal formal-run formal-interconnect

formal:
	$(MAKE) -k -O -j$(words $(FORMAL_JOBS) formal-interconnect) formal-run

formal-run: $(FORMAL_JOBS) formal-interconnect

# The proofs of this repository: the external interconnect (Platform/src/interconnect), whose result is
# build/formal/result-<engine>.tsv, read by formal/aggregate.sh.
formal-interconnect:
	FORMAL_ENGINE=$(FORMAL_ENGINE) bash formal/interconnect.sh

clean:
	rm -rf build
	find . -path ./.git -prune -o -type f \( -name '*.vcd' -o -name '*.ghw' \) -print -delete
