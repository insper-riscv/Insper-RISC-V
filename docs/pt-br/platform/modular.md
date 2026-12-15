# Plataforma `modular`: memórias e caches em qualquer combinação

## 1. O que ela é

Um único topo de simulação, `modular_sim_top` (`src/simulation/modular/`), instancia o [SoC](../soc/soc.md) e lhe acrescenta o relógio de três fases e os modelos de chip. O SoC monta o núcleo com quatro escolhas independentes: a memória de instruções e a de dados direta ou no barramento, e a cache de instruções e a de dados presentes ou não. Uma memória no barramento fica num modelo de chip simulado, de tamanho configurável. Serve a qualquer variação do núcleo (o `config_pkg` escolhe as extensões), roda os programas dos repositórios de teste (seção 7) e é a base da simulação do ACT4 dos perfis do Core.

O topo liga também, por genéricos, periféricos opcionais da placa (chaves, botões, displays e as duas UART) que as [dez plataformas](dez-plataformas.md) usam; a tabela de janelas traz sempre os periféricos do `platform.yaml`, e sem o genérico o periférico não é instanciado.

Todas as combinações têm a BOOT_MEMORY, a memória de inicialização que deixa a CPU num estado conhecido, e a memória de instruções sempre começa logo depois dela.

## 2. As escolhas e as arquiteturas

| Escolha | Genérico | Valores |
| :--- | :--- | :--- |
| Memória de instruções | `instr_external` | direta (falso) ou no barramento (verdadeiro) |
| Memória de dados | `data_external` | direta (falso) ou no barramento (verdadeiro) |
| Cache de instruções | `mem_l1i` | sem ou com |
| Cache de dados | `mem_l1d` | sem ou com |

O núcleo só conhece o protocolo do barramento nas caches, então uma cache só existe do lado dele: a cache de instruções exige `instr_external` e a cache de dados exige `data_external`, a regra estrita do `check_isa` do `config_pkg`. Das 16 combinações de `instr_external`, `data_external`, `mem_l1i` e `mem_l1d`, 9 são válidas e 7 são recusadas.

| `instr_external` | `data_external` | Combinações de caches válidas |
| :---: | :---: | :--- |
| falso | falso | nenhuma cache |
| falso | verdadeiro | sem cache ou só a de dados |
| verdadeiro | falso | sem cache ou só a de instruções |
| verdadeiro | verdadeiro | as quatro: sem cache, só a de instruções, só a de dados ou as duas |

Cada memória está no núcleo ou no barramento, e o chip simulado faz o papel dela quando está no barramento. As 9 combinações válidas resultam em estruturas distintas, uma por par de lados.

| Lado da memória de instruções | Busca de instrução | Dado da memória de instruções |
| :--- | :--- | :--- |
| Direta | Memória de instruções interna de duas portas | Segunda porta da memória de instruções interna |
| No barramento, sem cache | Ponte de busca, que guarda só a linha corrente | Roteador dos dados, árbitro e chip de FLASH |
| No barramento, com cache | Cache de instruções | Roteador dos dados, árbitro e chip de FLASH |

| Lado da memória de dados | Acesso a dados |
| :--- | :--- |
| Direta | Memória de dados interna do núcleo |
| No barramento, sem cache | Interconexão, palavra a palavra, direto ao chip de memória de dados |
| No barramento, com cache | Interconexão, cache de dados e chip de memória de dados |

As quatro arquiteturas que os repositórios de teste e o ACT4 usam são as seguintes.

| Arquitetura | `--memory` | Memória de instruções | Memória de dados | Caches |
| :--- | :--- | :--- | :--- | :--- |
| A | `instr=int,data=int,icache=off,dcache=off` | interna | interna | nenhuma |
| B | `instr=int,data=ext,icache=off,dcache=on` | interna | externa | de dados |
| C | `instr=ext,data=int,icache=on,dcache=off` | externa | interna | de instruções |
| D | `instr=ext,data=ext,icache=on,dcache=on` | externa | externa | as duas |

Os genéricos `mem_l1i` e `mem_l1d` valem, quando não informados, `instr_external` ou `MEM_L1I` do pacote e `data_external` ou `MEM_L1D` do pacote. Os nomes `integrated`, `external-data`, `external-instruction` e `external` designam as arquiteturas A, B, C e D, escolhidas por `instr_external` e `data_external`.

## 3. Caminhos de dados

### 3.1. Dados via porta

Quando a memória de instruções ou a memória de dados está no barramento, o núcleo tem a porta externa de dados. A interconexão separa os periféricos da tabela de janelas, termina em erro o que não tem escravo e entrega o pedido à cache de dados ou, sem ela, direto ao lado da memória, com os endereços do mapa e uma palavra por vez.

| Memória de instruções no barramento | Memória de dados no barramento | Destino dos pedidos de dados |
| :--- | :--- | :--- |
| não | sim | Chip de memória de dados |
| sim | não | Roteador dos dados: a memória de instruções vai ao chip de FLASH e o que cai fora dela responde zero |
| sim | sim | Roteador dos dados: a memória de instruções vai ao chip de FLASH e o resto ao chip de memória de dados |

Com a memória de instruções no barramento, o roteador dos dados e o árbitro da memória de instruções ficam entre o núcleo e o chip, e a busca de instruções é a outra entrada do árbitro. Com as duas no barramento, um segundo roteador leva a busca à memória de instruções ou ao chip de memória de dados.

### 3.2. Dado lido sem cache de dados

O estágio de escrita (WB) lê o dado de um load depois que o pedido termina, e o endereço do núcleo já mudou nessa hora. A cache de dados guarda o dado, mas sem ela o roteador dos dados escolheria a região pelo endereço novo e entregaria o dado errado. O roteador dos dados usa então `hold_rdata`, que faz o dado lido seguir a região do último pedido concluído (documentado no `mem_region_router` do Memory).

### 3.3. Memória no barramento com e sem cache

| Combinação | Como a simulação a monta |
| :--- | :--- |
| Memória no barramento com cache | A cache fica sobre o modelo de chip, com a latência dos genéricos do chip; a cache só soma latência numa falha |
| Memória de instruções no barramento sem cache de instruções | A ponte de busca lê o chip de FLASH, que atende pedido de palavra e de linha |
| Memória de dados no barramento sem cache de dados | A interconexão fala com o chip de memória de dados em pedidos de palavra |

Os dois chips simulados atendem pedidos de palavra sem cache. A memória de instruções e a SDRAM da placa DE0-CV ficam atrás das caches no topo da placa, que não muda com a escolha.

## 4. Mapa de memória

O mapa vem de genéricos e vale para o núcleo e para o topo. A fonte dele é `src/simulation/modular/platform.yaml`, e os valores são os da simulação do ACT4.

| Item | Origem e uso |
| :--- | :--- |
| Arquivos gerados | O `riscv-tools generate-memory-map` escreve o pacote `modular_map_pkg.vhd`, o `memory_map.h`, o arquivo de specs do ligador e o script de ligação da BOOT_MEMORY (`make generate`; o CI confere com `make generate-check`) |
| Constantes `ISA_*` e `PRIV_*` | Vêm de `core.extensions`; o núcleo e o SoC as leem do `config_pkg`, e o topo não as repassa como genéricos. `ISA_SSCOFPMF` exige `Zihpm` e `Interrupts` |
| Tamanhos fixos | `BOOT_MEMORY_BITS` (12) e `INSTR_STORAGE_BYTES` (1048576) |
| Escolha de memória | A seção `memory` dá o padrão (as duas memórias no núcleo, sem cache), de onde saem `INSTR_ON_BUS`, `DATA_ON_BUS`, `MEM_L1I` e `MEM_L1D`. O `--memory` do `riscv-tools` troca a escolha numa execução, e cada teste a sobrescreve pelos parâmetros do `tests.json` |
| Conferências | O `riscv-tools check-memory-map` cobre, pela seção `checks`, a cópia manuscrita da base da memória de dados nos testes e o cabeçalho de plataforma do repositório de teste |

| Região | Início | Fim | Genéricos |
| :--- | :--- | :--- | :--- |
| BOOT_MEMORY | `0x00000000` | `0x00001000` | `boot_memory_size_bytes` |
| Memória de instruções | logo depois da BOOT_MEMORY, `0x00001000` | `0x00100000` | `instr_end_kib` |
| Memória de dados | `0x00100000` | `0x00200000` | `data_base_kib`, `data_end_kib` |
| Periféricos | as janelas da tabela do pacote de mapa, a partir de `0x80000000` | | `periph_count`, `periph_bases`, `periph_masks` |

Os limites estão em KiB. As palavras que o hospedeiro e o programa compartilham (a saída padrão, `tohost` e `fromhost`) ficam no topo da memória de dados, na última página de 4 KiB, que as caches contornam. A BOOT_MEMORY zera essas palavras e salta para o início da memória de instruções.

## 5. Tamanhos

Todo tamanho é uma potência de dois, verificada em tempo de elaboração pelo `log2_exact` do `utils_pkg`, e um valor fora da regra falha a elaboração.

| Genérico | Unidade | Padrão |
| :--- | :--- | :--- |
| `boot_memory_size_bytes` | bytes | 4096, potência de dois de pelo menos 1 KiB |
| `instr_size_bytes` | bytes | 1048576 (1 MB) |
| `data_size_bytes` | bytes | 1048576 (1 MB) |
| `icache_size_bits` | bits | 4096 (4 kbit) |
| `dcache_size_bits` | bits | 4096 (4 kbit) |

Os genéricos `flash_first_latency`, `flash_next_latency` e `ext_ram_latency` dão a latência dos chips em bordas de clock.

## 6. Como usar

As imagens entram pelos genéricos `boot_memory_file`, `instr_file` e `data_file`, uma palavra de 32 bits por linha em hexadecimal.

| Porta | Uso |
| :--- | :--- |
| `i_clk`, `i_rst` | Clock base e reset |
| `i_dbg_word_addr`, `o_dbg_word_data` | Lê uma palavra do chip de memória de dados pelo índice, sem passar pelas caches. É como o testbench vê o `tohost` quando ele está no chip |
| `o_dmem_en`, `o_dmem_wren`, `o_dmem_addr`, `o_dmem_wdata`, `o_dmem_byteena` | O barramento da memória de dados interna do núcleo, que o testbench observa quando a memória de dados é do núcleo |

O GHDL aloca os arrays das memórias na pilha, então a simulação de memórias de 1 MB pede o limite de pilha elevado (`ulimit -s unlimited` ou `--max-stack-alloc=0`).

## 7. Programas dos repositórios de teste

O `src/simulation/modular/config.yaml` leva a plataforma ao `riscv-tools`: o runtime (`boot_memory.S`, `_exit.c`, `stdio.c`, `spike_exit.S`), o script de ligação e o arquivo de specs gerados do mapa, o testbench cocotb e a lista de fontes VHDL. Nada do mapa é escrito nele. O perfil e as memórias de uma execução vêm da linha de comando, sem alterar arquivo versionado.

```bash
ulimit -s unlimited
riscv-tools --profile rv32im_zicclsm_zicntr_zihpm_zifencei_zimop_zicond \
  --memory instr=ext,data=int,icache=on,dcache=off \
  platform sync --prefix Insper-RISC-V \
  --source Insper-RISC-V/src/simulation/modular/config.yaml \
  --output tools/riscv_build/config.generated.yaml
```

O comando escreve, no repositório de teste, o `config.generated.yaml` com os genéricos `INSTR_EXTERNAL`, `DATA_EXTERNAL`, `MEM_L1I`, `MEM_L1D`, `ICACHE_SIZE_BITS` e `DCACHE_SIZE_BITS`, e o texto do `config_pkg` do perfil em `sim.config_pkg`, que a simulação compila no lugar do `config_pkg.vhd` da plataforma (a base e as extensões do perfil não são genéricos do topo). Um arquivo que o estenda e aponte `paths.include_dir` para o diretório de cabeçalhos da plataforma modular (`tools/riscv_build/include-modular` do repositório de teste, com o mapa da seção 4) compila e simula os programas de `c/` e `asm/` com `compile --emit hex` e `sim`.

| Item | Comportamento na plataforma modular |
| :--- | :--- |
| BOOT_MEMORY | Zera o cabeçalho da saída padrão, `tohost` e `fromhost` e salta para a memória de instruções; executa o `fence.i` só quando o perfil tem Zifencei |
| Saída padrão | Buffer linear de 1 KiB no topo da memória de dados |
| Display | Sem periférico ligado; o temporizador, as chaves, os botões e as duas UART estão ligados |
| Testbench | Vigia o barramento da memória de dados do núcleo e o barramento externo ao mesmo tempo, detecta a escrita de `tohost` e, nos testes com `golden.json`, confere a memória de dados reconstruída das escritas |
| Tempo limite | 2000000 ciclos do núcleo |

## 8. Verificação

`tests/python/runner.py` roda um programa mínimo nas estruturas da seção 2. O programa guarda `0x5A` na base da memória de dados, lê de volta, soma 1 e guarda o resultado na palavra seguinte, e o teste confere as duas palavras na memória de dados do núcleo ou no chip externo. Todas as entradas usam as mesmas duas imagens, `boot_to_rom.hex` e `rom_program.hex`, geradas por `tests/python/gen_modular_images.py`.

| Entrada de `tests.json` | Memória de instruções | Memória de dados |
| :--- | :--- | :--- |
| `ModularIntegrated` (A) | do núcleo | do núcleo |
| `ModularExternalData` (B) | do núcleo | via porta, cache de dados |
| `ModularExternalInstruction` (C) | via porta, cache de instruções | do núcleo |
| `ModularExternal` (D) | via porta, cache de instruções | via porta, cache de dados |
| `ModularRomBridge` | via porta, ponte de busca | do núcleo |
| `ModularRamDirect` | do núcleo | via porta, direto |
| `ModularBridgeDirect` | via porta, ponte de busca | via porta, direto |
| `ModularBridgeDcache` | via porta, ponte de busca | via porta, cache de dados |
| `ModularIcacheDirect` | via porta, cache de instruções | via porta, direto |
| `ModularBridgeCaches` | via porta, cache de instruções | via porta, cache de dados |
| `ModularInterrupts` | do núcleo, com `ISA_ZICSR` do `config_pkg` e CLINT na janela de periféricos | do núcleo |

As entradas que estendem `ModularIntegrated` (`extends` no `tests.json`) herdam a lista de fontes e trocam só os parâmetros. `make check-tops` elabora o topo e `make check-generics` confere que o topo declara os generics de chave do pacote gerado que não são da ISA nem do privilégio (as caches).

O `ModularInterrupts` roda o modelo `integrated` com `ISA_ZICSR` ligado no `config_pkg` e a imagem `rom_irq_program.hex`: o programa escreve o maior valor no `mtimecmp`, lê o `mip` (MTIP baixo), arma o `mtimecmp` poucos ticks à frente do `mtime` e espera o bit MTIP do `mip`. O `mtimecmp` do CLINT é limpo de forma síncrona e o gerador de clock para os clocks durante o reset, então o programa o escreve antes de ler o `mip`.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
