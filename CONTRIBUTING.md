# Guia de Contribuição

🌐 [Português](CONTRIBUTING.md) · [English](CONTRIBUTING.en.md)

Este documento reúne o que é específico do repositório `Insper-RISC-V` (estrutura, submódulos, `make`, ordem de atualização e CI). As regras de codificação e de documentação são as da organização e ficam nos guias da seção 1, que valem sem alteração aqui.

## 1. Guias da Organização

Os guias estão na pasta `contributing/pt-br/` do repositório [insper-riscv/.github](https://github.com/insper-riscv/.github/tree/main/contributing/pt-br). Todo arquivo alterado segue o guia da sua linguagem.

| Linguagem | Guia | O que define |
| :--- | :--- | :--- |
| VHDL | [vhdl.md](https://github.com/insper-riscv/.github/blob/main/contributing/pt-br/vhdl.md) | Norma VHDL-2008, nomenclatura (`i_`, `o_`, `inst_`, `gen_`, `proc_`, `_t`, `_st`), cabeçalho, docstrings, projeto para reuso e VSG |
| C | [c.md](https://github.com/insper-riscv/.github/blob/main/contributing/pt-br/c.md) | C23 com `-std=gnu23`, avisos, nomenclatura `PascalCase` e `k`, formatação e comportamento que a norma não define |
| Python | [python.md](https://github.com/insper-riscv/.github/blob/main/contributing/pt-br/python.md) | PEP 8, PEP 257, docstrings NumPy, tipos em modo estrito, `uv` e ferramentas de qualidade |
| Markdown | [markdown.md](https://github.com/insper-riscv/.github/blob/main/contributing/pt-br/markdown.md) | Estrutura, pontuação, conteúdo e verificação de todo arquivo `.md` |

## 2. Regras Específicas Deste Repositório

### 2.1. VHDL

| Regra | Especificação |
| :--- | :--- |
| Primitivas de fabricante | A instanciação é sempre direta de entidade. A exceção é a lista de primitivas sem entidade visível ao VHDL do `vendor_primitives.yaml` do `riscv-tools`; `altsyncram` e `sld_virtual_jtag` (exigem `library altera_mf;`) e `sdram_platform_pll` (sem biblioteca) levam `component`, porque o Quartus Lite 25.1 recusa a instanciação direta delas (erro 10481) |
| PLL gerado | Um PLL gerado e documentado entra em `tree.vhdl_style.exclude` do `paths.yaml` |
| O topo só conecta | Cada topo, escrito à mão ou gerado para uma plataforma de `src/`, instancia Core, Memory e Peripherals, e a lógica de um bloco mora no repositório dono dele; nenhum bloco reutilizável é definido numa plataforma, ele vai para o repositório dono e entra como submódulo |

O SoC, o interconector externo, o código de boot, os pacotes de placa e a calibração, o gerador de relógios de três fases, o topo de simulação modular e o testbench dele têm uma fonte única, o repositório `Platform`, montado aqui como o submódulo `Platform/`. Common-Components, Core, Memory e Peripherals são submódulos do `Platform` e se leem por ele (`Platform/Core/...`), sem ponteiro próprio aqui, para que os quatro não se afastem do que o `Platform` fixa. Uma mudança neles é um pull request lá; aqui só muda o ponteiro do submódulo, e nenhuma cópia desses arquivos é versionada neste repositório.

A norma de referência é a [IEEE Std 1076-2008](https://standards.ieee.org/ieee/1076/3666/). Em trabalhos acadêmicos, cite-a com a entrada BibTeX abaixo.

```bibtex
@misc{ieee1076,
  title        = {IEEE Standard VHDL Language Reference Manual},
  author       = {{IEEE}},
  year         = {2008},
  note         = {IEEE Std 1076-2008},
  howpublished = {\url{https://standards.ieee.org/ieee/1076/3666/}}
}
```

A organização em blocos reutilizáveis com interfaces e parâmetros explícitos segue a [IEEE Std 1685](https://standards.ieee.org/ieee/1685/10583/), cuja entrada BibTeX é a seguinte.

```bibtex
@misc{ieee1685,
  title        = {IEEE Standard for IP-XACT, Standard Structure for Packaging, Integrating, and Reusing IP within Tool Flows},
  author       = {{IEEE}},
  year         = {2022},
  note         = {IEEE Std 1685-2022},
  howpublished = {\url{https://standards.ieee.org/ieee/1685/10583/}}
}
```

A metodologia de projeto para reuso segue o livro *Reuse Methodology Manual for System-on-a-Chip Designs* (3ª edição, Springer, 2002), de Keating e Bricaud, obra com direitos autorais cujo acesso depende de compra ou de biblioteca institucional.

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

O C é a linguagem dos programas que exercitam o processador, e é por meio deles que os módulos de hardware são verificados na simulação e na placa. Valem as regras do guia de C da organização, com estes pontos próprios do repositório.

| Regra | Especificação |
| :--- | :--- |
| Compilação | O `riscv-tools` passa as flags do guia em toda compilação, e o runtime acrescenta `-Wmissing-prototypes` |
| Ambiente de execução | Hospedado, com a picolibc da imagem de toolchain do Infra: o runtime e os programas compilam com o `--specs` da plataforma, sem `-ffreestanding`; `<stdio.h>` e `<sys/cdefs.h>` vêm da picolibc |
| Constantes geradas | `memory_map.h` e `instr_banks.h` são gerados e lidos por arquivos `.S`, então seguem em `#define` |
| Identificadores reservados | O runtime define `stdin`, `stdout`, `stderr` e `_exit`, que a norma reserva à biblioteca (cláusulas 7.1.3 e 6.4.3); isso só vale em código da própria libc do runtime, e o arquivo diz que é implementação |
| Parâmetro não usado | Parâmetro sem nome na definição (cláusula 6.9.2), e não `(void)nome;` |
| MMIO, deslocamentos, alias e assembly | As regras da seção 1.1 do `CONTRIBUTING.md` do repositório `Tests` valem para todo C deste repositório |

### 2.3. Python

O código Python deste repositório (runner e testes em `tests/python/`) segue o guia de Python da organização, e o `pyproject.toml` configura as ferramentas. O CI roda as verificações da seção 3.

### 2.4. Markdown

`README`, `CONTRIBUTING` e `AUTHORS` mantêm versões espelhadas em português (`*.md`) e em inglês (`*.en.md`), e a documentação em `docs/` mantém as pastas espelhadas `docs/pt-br/` e `docs/en/`. Além do guia de Markdown da organização, vale uma regra própria: nenhum log de ferramenta (Quartus, GHDL, sby) é versionado, só os scripts que o geram e os resumos (`*.resumo.txt`) que a documentação cita.

## 3. Verificação Obrigatória Antes de Abrir Pull Request

Qualquer alteração em código, configuração ou documentação deve passar sem erros pelos comandos abaixo antes do envio:

```bash
git submodule update --init --recursive  # Inicializa todos os submódulos nas versões fixadas
make all                                 # Executa paths, verificação de integração, testes e provas formais próprios deste repositório
make generate-check                      # Confere que os arquivos gerados a partir de cada platform.yaml estão em dia
make sources-check                       # Confere que as listas de fontes dos topos são as que o provides gera
riscv-tools --root . check-guides --lang markdown   # Confere os arquivos Markdown contra o guia da organização
riscv-tools --root . check-tree --kind top               # Confere a árvore e os arquivos obrigatórios da raiz
```

Cada repositório roda só as próprias verificações, os próprios testes cocotb e as próprias provas formais, no CI de cada um. O Insper-RISC-V roda só o que é dele ou de integração: os caminhos do `paths.yaml`, a construção dos topos de simulação e do projeto de placa de cada plataforma com os submódulos fixados, a unicidade dos nomes entre repositórios, o mapa de memória, os testes cocotb de integração e a prova formal do interconector. Uma alteração em um submódulo é validada no repositório dele, não aqui.

O CI roda o `make check` como verificação rápida (*smoke*), que gera os topos de simulação e o projeto de placa de cada `platform.yaml`.

Quando um `platform.yaml` muda, rode `make generate` e versione os arquivos que ele gera.

As listas de fontes dos topos (os `config*.yaml` e o `tests/python/tests.json`) não se editam à mão: `make generate-sources` as escreve a partir do `provides` do `paths.yaml` de cada repositório, pelo `riscv-tools sources`, e `make sources-check` (parte do `make check` e do `make unit-tests`) falha quando a lista versionada difere da gerada. Um arquivo novo de um submódulo entra nos topos ao ser registrado no `provides` do próprio submódulo; depois de atualizar o ponteiro do submódulo, rode `make generate-sources` e versione o resultado.

Um pull request que muda código aumenta a versão no `pyproject.toml` e a mesma versão no `uv.lock`, e o job `Repository: Version-Bump` falha sem isso. Uma mudança só de documentação, de ponteiro de submódulo ou de arquivos do CI não pede versão nova.

O CI roda as provas uma vez por engine, nos jobs (`VHDL: Formal (yices)`, `VHDL: Formal (bitwuzla)` e `VHDL: Formal (abc-bmc3)`) e o job agregador `VHDL: Formal` decide a partir dos resultados: cada prova precisa ter uma resposta e os engines que responderam precisam concordar entre si e com o esperado. O nome `VHDL: Formal` é o check que o ruleset da branch padrão exige, então renomeá-lo exige atualizar o ruleset Only-PR junto; os jobs `VHDL: Formal (<engine>)` não são exigidos.

Warning no formal é erro. O fluxo de verificação formal varre a saída do GHDL e os logs do Yosys e do SymbiYosys depois de cada passo, inclusive nos mutantes, e falha apontando o arquivo e a linha do aviso. A correção é sempre no código ou nas propriedades, nunca em uma opção que esconda o aviso (`-Wno-*`). Os detalhes estão em [docs/pt-br/interconnect/ext_interconnect.md](docs/pt-br/interconnect/ext_interconnect.md).

O job `Python: Lint` do CI roda `ruff`, `pycodestyle`, `pydocstyle`, `pylint`, `pyright`, `pyrefly`, `deptry`, `complexipy`, `codeclone`, `semgrep` e `uv audit` sobre os arquivos Python, e o nome do job é o check que o ruleset da branch padrão exige, então renomeá-lo exige atualizar o ruleset Only-PR junto.

Os jobs `Repository: Guides` e `Repository: Tree` rodam nos workflows `lint.yml` e `tree.yml`, sem passar pelo `CI: Reuse`, e o ruleset ainda não os exige. O `Repository: Guides` roda o `riscv-tools check-guides` sobre o Markdown e os scripts Bash (shellcheck, shfmt e o limite de 100 linhas por script), e o `Python: Lint` segue como o job do Python. O `Repository: Tree` roda o `riscv-tools check-tree --kind top`, que confere os arquivos padrão, o espelho entre `docs/pt-br` e `docs/en` e o `paths.yaml`. Antes do push, rode `riscv-tools --root . check-guides --lang markdown,bash` e corrija o que aparecer, sem suprimir o aviso. O job `Repository: Guides` também roda o `riscv-tools --root . check-names`, que recusa nomes antigos.

O job `VHDL: Boot-Memory-Images` do CI monta de novo, na imagem `ci-elf`, as imagens de teste da boot memory (`tests/python/unittests/rtl/data/de0_cv_boot/images.json` e `modular/boot_memory_real.hex`) a partir da `boot_memory.S` e falha se o resultado diferir do que está versionado. O `--check` do `gen_de0_cv_boot_images.py` também confere o `boot_memory_real.hex` do modular (`tests/python/gen_real_boot_images.py`), confere o `boot_memory_init.mif` de cada plataforma de placa (`tests/python/gen_boot_memory_mifs.py`) e roda o contrato da BOOT em cada plataforma (`tests/python/check_boot_contract.py`). Depois de mudar a boot memory, o `boot_core.S` ou o `platform.yaml` (que muda o linker script e as bancas), regere as imagens com `tests/python/gen_de0_cv_boot_images.py`, `tests/python/gen_real_boot_images.py` e `tests/python/gen_boot_memory_mifs.py` e versione o resultado.

Ao adicionar, renomear ou remover qualquer arquivo versionado, atualize imediatamente:
- `paths.yaml`
- os ponteiros dos submódulos
- `src/*/*/platform.yaml` e os arquivos que `make generate` produz a partir dele
- `docs/`
- `README.md`, `README.en.md` e a documentação afetada

O CI roda essas verificações a cada push. Num pull request de alguém de fora do projeto, ele só começa depois que um membro que pode fazer o merge aprova a execução na página do pull request.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](LICENSE).
