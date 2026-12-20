# Contribution Guide

🌐 [Português](CONTRIBUTING.md) · [English](CONTRIBUTING.en.md)

This document gathers what is specific to the `Insper-RISC-V` repository (structure, submodules, `make`, update order and CI). The coding and documentation rules are the organization's and live in the guides of section 1, which apply here unchanged.

## 1. Organization Guides

The guides are in the `contributing/en/` folder of the [insper-riscv/.github](https://github.com/insper-riscv/.github/tree/main/contributing/en) repository. Every changed file follows the guide of its language.

| Language | Guide | What it defines |
| :--- | :--- | :--- |
| VHDL | [vhdl.md](https://github.com/insper-riscv/.github/blob/main/contributing/en/vhdl.md) | VHDL-2008 standard, naming (`i_`, `o_`, `inst_`, `gen_`, `proc_`, `_t`, `_st`), header, docstrings, design for reuse and VSG |
| C | [c.md](https://github.com/insper-riscv/.github/blob/main/contributing/en/c.md) | C23 with `-std=gnu23`, warnings, `PascalCase` and `k` naming, formatting and behavior the standard does not define |
| Python | [python.md](https://github.com/insper-riscv/.github/blob/main/contributing/en/python.md) | PEP 8, PEP 257, NumPy docstrings, strict types, `uv` and the quality tools |
| Markdown | [markdown.md](https://github.com/insper-riscv/.github/blob/main/contributing/en/markdown.md) | Structure, punctuation, content and verification of every `.md` file |

## 2. Rules Specific to This Repository

### 2.1. VHDL

| Rule | Specification |
| :--- | :--- |
| Vendor primitives | Instantiation is always direct entity instantiation. The exception is the list of primitives with no entity visible to VHDL in the `vendor_primitives.yaml` of `riscv-tools`; `altsyncram` and `sld_virtual_jtag` (they need `library altera_mf;`) and `sdram_platform_pll` (no library) take a `component`, because Quartus Lite 25.1 refuses their direct instantiation (error 10481) |
| Generated PLL | A generated, documented PLL goes in `tree.vhdl_style.exclude` of `paths.yaml` |
| The top only connects | Each top, hand written or generated for a platform of `src/`, instantiates Core, Memory and Peripherals, and a block's logic lives in the repository that owns it; no reusable block is defined in a platform, it goes to the owning repository and arrives as a submodule |

The SoC, the external interconnect, the boot code, the board packages and calibration, the three-phase clock generator, the modular simulation top and its testbench have a single source, the `Platform` repository, mounted here as the `Platform/` submodule. Common-Components, Core, Memory and Peripherals are submodules of `Platform` and are read through it (`Platform/Core/...`), with no pointer of their own here, so the four cannot drift from what `Platform` pins. A change to them is a pull request there; here only the submodule pointer moves, and no copy of these files is versioned in this repository.

The reference standard is [IEEE Std 1076-2008](https://standards.ieee.org/ieee/1076/3666/). In academic work, cite it with the BibTeX entry below.

```bibtex
@misc{ieee1076,
  title        = {IEEE Standard VHDL Language Reference Manual},
  author       = {{IEEE}},
  year         = {2008},
  note         = {IEEE Std 1076-2008},
  howpublished = {\url{https://standards.ieee.org/ieee/1076/3666/}}
}
```

The organization into reusable blocks with explicit interfaces and parameters follows [IEEE Std 1685](https://standards.ieee.org/ieee/1685/10583/), whose BibTeX entry is the following.

```bibtex
@misc{ieee1685,
  title        = {IEEE Standard for IP-XACT, Standard Structure for Packaging, Integrating, and Reusing IP within Tool Flows},
  author       = {{IEEE}},
  year         = {2022},
  note         = {IEEE Std 1685-2022},
  howpublished = {\url{https://standards.ieee.org/ieee/1685/10583/}}
}
```

The design methodology for reuse follows the book *Reuse Methodology Manual for System-on-a-Chip Designs* (3rd edition, Springer, 2002), by Keating and Bricaud, a copyrighted work whose access depends on purchase or an institutional library.

```bibtex
@book{keating2002rmm,
  title     = {Reuse Methodology Manual for System-on-a-Chip Designs},
  author    = {Keating, Michael and Bricaud, Pierre},
  edition   = {3},
  year      = {2002},
  publisher = {Springer},
  isbn      = {978-1402071416}
}
```

### 2.2. C

C is the language of the programs that exercise the processor, and it is through them that the hardware modules are verified in simulation and on the board. The rules of the organization's C guide apply, with these points specific to the repository.

| Rule | Specification |
| :--- | :--- |
| Build | `riscv-tools` passes the flags of the guide on every compilation, and the runtime adds `-Wmissing-prototypes` |
| Execution environment | Hosted, with the picolibc of the Infra toolchain image: the runtime and the programs compile with the `--specs` of the platform, without `-ffreestanding`; `<stdio.h>` and `<sys/cdefs.h>` come from picolibc |
| Generated constants | `memory_map.h` and `instr_banks.h` are generated and read by `.S` files, so they stay as `#define` |
| Reserved identifiers | The runtime defines `stdin`, `stdout`, `stderr` and `_exit`, which the standard reserves to the library (clauses 7.1.3 and 6.4.3); this only holds in the runtime's own libc code, and the file says it is an implementation |
| Unused parameter | An unnamed parameter in the definition (clause 6.9.2), not `(void)name;` |
| MMIO, shifts, aliasing and assembly | The rules of section 1.1 of the `CONTRIBUTING.md` of the `Tests` repository apply to all C in this repository |

### 2.3. Python

The Python code of this repository (the runner and the tests in `tests/python/`) follows the organization's Python guide, and `pyproject.toml` configures the tools. The CI runs the checks of section 3.

### 2.4. Markdown

`README`, `CONTRIBUTING` and `AUTHORS` keep mirrored versions in Portuguese (`*.md`) and English (`*.en.md`), and the documentation under `docs/` keeps the mirrored folders `docs/pt-br/` and `docs/en/`. Besides the organization's Markdown guide, one rule is specific here: no tool log (Quartus, GHDL, sby) is versioned, only the scripts that generate them and the summaries (`*.resumo.txt`) that the documentation cites.

## 3. Mandatory Verification Before Opening a Pull Request

Any change to code, configuration, or documentation must pass the commands below without errors before submission:

```bash
git submodule update --init --recursive  # Initialize all submodules at the pinned versions
make all                                 # Run paths, integration checks, tests, and formal proofs specific to this repository
make generate-check                      # Verify that the files generated from each platform.yaml are up to date
make sources-check                       # Verify that the source lists of the tops are the ones the provides generates
riscv-tools --root . check-guides --lang markdown   # Check the Markdown files against the organization guide
riscv-tools --root . check-tree --kind top               # Check the tree and the mandatory root files
```

Each repository runs only its own checks, its own cocotb tests, and its own formal proofs, in its own CI. Insper-RISC-V runs only what belongs to it or is integration: the `paths.yaml` paths, the build of the simulation tops and of the board project of each platform with the pinned submodules, name uniqueness across repositories, the memory map, the integration cocotb tests, and the formal proof of the interconnect. A change to a submodule is validated in its own repository, not here.

The CI runs `make check` as the smoke check, which generates the simulation tops and the board project of every `platform.yaml`.

When a `platform.yaml` changes, run `make generate` and commit the files it generates.

The source lists of the tops (the `config*.yaml` and `tests/python/tests.json`) are not edited by hand: `make generate-sources` writes them from the `provides` of the `paths.yaml` of each repository, through `riscv-tools sources`, and `make sources-check` (part of `make check` and `make unit-tests`) fails when the committed list differs from the generated one. A new file of a submodule enters the tops by being registered in the `provides` of that submodule; after updating the submodule pointer, run `make generate-sources` and commit the result.

A pull request that changes code raises the version in `pyproject.toml` and the same version in `uv.lock`, and the `Repository: Version-Bump` job fails without it. A change only to documentation, to a submodule pointer or to CI files needs no new version.

The CI runs the proofs once per engine, in the jobs (`VHDL: Formal (yices)`, `VHDL: Formal (bitwuzla)`, and `VHDL: Formal (abc-bmc3)`) and the aggregator job `VHDL: Formal` decides from the results: every proof must have an answer, and the engines that answered must agree with each other and with the expected result. The name `VHDL: Formal` is the check the default-branch ruleset requires, so renaming it requires updating the Only-PR ruleset together; the `VHDL: Formal (<engine>)` jobs are not required.

A warning in the formal run is an error. The formal flow scans the GHDL output and the Yosys and SymbiYosys logs after every step, including on the mutants, and fails pointing at the file and line of the warning. The fix is always in the code or in the properties, never in an option that hides the warning (`-Wno-*`). The details are in [docs/en/interconnect/ext_interconnect.md](docs/en/interconnect/ext_interconnect.md).

The `Python: Lint` CI job runs `ruff`, `pycodestyle`, `pydocstyle`, `pylint`, `pyright`, `pyrefly`, `deptry`, `complexipy`, `codeclone`, `semgrep` and `uv audit` over the Python files, and the job name is the check the default-branch ruleset requires, so renaming it requires updating the Only-PR ruleset together.

The `Repository: Guides` and `Repository: Tree` jobs run in the `lint.yml` and `tree.yml` workflows, without going through `CI: Reuse`, and the ruleset does not require them yet. `Repository: Guides` runs `riscv-tools check-guides` over the Markdown and the Bash scripts (shellcheck, shfmt and the limit of 100 lines per script), and `Python: Lint` stays the Python job. `Repository: Tree` runs `riscv-tools check-tree --kind top`, which checks the standard files, the mirror between `docs/pt-br` and `docs/en` and `paths.yaml`. Before the push, run `riscv-tools --root . check-guides --lang markdown,bash` and fix whatever shows up, without suppressing the warning. The `Repository: Guides` job also runs `riscv-tools --root . check-names`, which rejects old names.

The `VHDL: Boot-Memory-Images` CI job rebuilds, in the `ci-elf` image, the boot memory test images (`tests/python/unittests/rtl/data/de0_cv_boot/images.json` and `modular/boot_memory_real.hex`) from `boot_memory.S` and fails if the result differs from what is versioned. The `--check` of `gen_de0_cv_boot_images.py` also checks the `boot_memory_real.hex` of the modular platform (`tests/python/gen_real_boot_images.py`), checks the `boot_memory_init.mif` of every board platform (`tests/python/gen_boot_memory_mifs.py`) and runs the BOOT contract on every platform (`tests/python/check_boot_contract.py`). After changing the boot memory, `boot_core.S` or a `platform.yaml` (which changes the linker script and the banks), regenerate the images with `tests/python/gen_de0_cv_boot_images.py`, `tests/python/gen_real_boot_images.py` and `tests/python/gen_boot_memory_mifs.py` and version the result.

When adding, renaming, or removing any versioned file, immediately update:
- `paths.yaml`
- the submodule pointers
- `src/*/*/platform.yaml` and the files that `make generate` produces from it
- `docs/`
- `README.md`, `README.en.md`, and the affected documentation

The CI runs these checks on every push. On a pull request from someone outside the project, it starts only after a member who can merge approves the run in the pull request page.

---

Copyright 2026 Insper. Licensed under the [Apache License, Version 2.0](LICENSE).
