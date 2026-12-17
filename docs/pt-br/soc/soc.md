# SoC (`soc`)

🌐 [Português](../../pt-br/soc/soc.md) · [English](../../en/soc/soc.md)

## 1. O que é

A entidade `soc` (`Platform/src/soc/soc.vhd`) é o sistema em chip independente de placa. Ela contém o núcleo, as caches, as pontes e os roteadores de memória, a interconexão, o CLINT, o PLIC e os periféricos de E/S, e liga tudo por contratos de interface. Não tem pino de placa, nome de família nem modelo de chip. Quem a instancia fornece os dois relógios, o reset e os backends das regiões de memória.

O topo de simulação `modular_sim_top` a instancia e acrescenta o gerador de relógio de três fases e os modelos de chip. Um topo de placa instancia o mesmo `soc` e acrescenta o PLL, o anel de pinos e os controladores dos chips reais. Toda a lógica do SoC existe uma só vez, e a escolha entre simulação e placa fica fora dele.

### 1.1. Blocos

A entidade `soc` valida os generics e liga quatro blocos, que trocam sinais por records. Os records, as linhas padrão do PLIC e a tabela de periféricos ficam no pacote `soc_pkg`, que todos os blocos leem. Cada entidade e o pacote têm o seu arquivo em `Platform/src/soc/`.

| Bloco | Conteúdo | Instâncias |
| :--- | :--- | :--- |
| `soc_tile` | Núcleo, interconexão de dados e caches de instruções e de dados | Uma por hart |
| `soc_memory` | Roteadores, árbitro e ponte de busca até as faces dos chips | Uma |
| `soc_interrupts` | CLINT e PLIC | Uma |
| `soc_peripherals` | GPIO, display, consoles, controlador de FLASH, temporizadores e periféricos externos | Uma |

Na hierarquia elaborada, o núcleo é `inst_soc.inst_tile.inst_core`.

## 2. Relógios e reset

| Porta | Papel |
| :--- | :--- |
| `i_clk_core` | Núcleo, memórias de dados, interconexão, caches de dados e periféricos |
| `i_clk_fetch` | Memórias de instrução (BOOT_MEMORY e memória de instruções direta), em fase com o relógio do núcleo |
| `i_rst` | Reset, ativo em `'1'` |

O SoC não gera relógio. O topo escolhe a fase de cada um e a latência do reset.

## 3. Faces de memória

Cada região que o núcleo alcança tem uma face de portas. A face de uma região que não está no barramento fica parada, com as saídas em zero e as entradas ignoradas.

| Região | Portas do SoC | Backend que o topo liga |
| :--- | :--- | :--- |
| BOOT_MEMORY | `o_if_addr`, `o_if_rden`, `i_boot_data` | Bloco de memória do FPGA com imagem inicial |
| Memória de instruções direta | `o_if_addr`, `o_if_rden`, `i_imem_data`, `o_imem_addr2`, `o_imem_rden2`, `i_imem_data2` | Bloco de memória de duas portas |
| Memória de instruções no barramento | `o_flash_*`, `i_flash_*` | Chip de FLASH, emulado ou de dispositivo |
| Memória de dados direta | `o_dmem_*`, `i_dmem_rdata` | Bloco de memória do FPGA |
| Memória de dados no barramento | `o_dmemd_*` e `o_dmemi_*`, com `i_dmemd_*` e `i_dmemi_*` | Chip de memória de dados, emulado ou de dispositivo |

Uma cache só existe do lado do barramento: a cache de instruções exige `instr_on_bus` e a cache de dados exige `data_on_bus`, a regra estrita do `check_config` do `config_pkg`. As combinações válidas de memória de instruções, memória de dados e caches são as 9 que o `check_config` do `config_pkg` aceita, e o núcleo alcança cada memória pelo barramento exatamente quando a plataforma a liga a ele.

O núcleo alcança a memória de instruções pelo barramento com `instr_on_bus` e a memória de dados com `data_on_bus`.

Todo endereço fora da BOOT_MEMORY, da memória de instruções e da de dados sai pela porta externa e chega ao interconector, que o envia a um periférico da tabela de janelas ou o termina em erro (ver [interconector](../interconnect/ext_interconnect.md)). Sem interconector, todo acesso externo termina em erro.

A face do chip de FLASH leva o endereço de byte, a leitura, o pedido de linha, o avanço e a linha de 96 bits, e devolve a resposta pronta, a palavra, a linha e o sinal de ocupado que alimenta o Zihpm. A face do chip de memória de dados tem uma porta de dados e uma de instruções, com os mesmos sinais do contrato de memória. Os caminhos de dados entre o núcleo e essas faces estão em [modular](../platform/modular.md).

## 4. Papéis de E/S

Os papéis de E/S têm a largura por generic, e um papel de largura zero é omitido junto com o seu periférico. A polaridade do pino é um generic por papel, que o topo resolve. O programa vê sempre o valor ativo em `'1'`.

| Papel | Presença | Largura | Polaridade | Porta |
| :--- | :--- | :--- | :--- | :--- |
| Chaves | `soc_switches` | `switches_width` | `switches_active_low` | `io_switches` |
| Botões | `soc_keys` | `keys_width` | `keys_active_low` | `io_keys` |
| Display | `soc_display` | `display_digits` | `display_active_low` | `o_display_hex`, `o_display_value` |

As chaves e os botões são blocos GPIO, e o display é o registrador `seg_display`. Cada papel de GPIO é um único grupo com os pinos em ordem natural e a polaridade do papel replicada em todos os pinos (`pin_active_low`), e o SoC liga a palavra de leitura inteira à janela do periférico, com os bits acima da largura em zero. O GPIO e o display aceitam largura zero (o papel é omitido) e têm generic de polaridade, descritos nos documentos do repositório Peripherals. O console em pinos recebe a polaridade das suas duas linhas de `uart_tx_invert` e `uart_rx_invert`. O console sobre JTAG e o console em pinos têm as portas `i_uart_*`, `o_uart_tdo`, `i_uart_rx` e `o_uart_tx`, e o temporizador, o CLINT e o PLIC não têm porta de placa.

## 5. Mapa e generics

O mapa de memória chega por generics, sem valor padrão: `boot_memory_size_bytes`, `instr_end_kib`, `data_base_kib` e `data_end_kib`. Os valores vêm do `platform.yaml`, pelo pacote que o topo lê. O núcleo lê o mesmo mapa do `config_pkg` que o `platform.yaml` gera para a plataforma (`generate.config_pkg`), e o SoC confere em asserções que esses generics concordam com ele. A base, as extensões do núcleo, as interrupções e a cache de dados (`RVE`, `ISA_*`, `PRIV_*`) não são generics: o núcleo e o SoC as leem do `config_pkg`. As caches de instruções (`mem_l1i` e os tamanhos), os parâmetros do PLIC e do CLINT (`plic_*`, `clint_*`) e os índices dos periféricos na tabela de janelas são generics. A tabela (`periph_count`, `periph_bases`, `periph_masks` e `strict_periph`) vem do pacote de mapa da plataforma e o SoC liga cada periférico pelo índice dele.

### 5.1. Generics do mapa e das caches

| Grupo | Generics | Valor padrão |
| :--- | :--- | :--- |
| Mapa | `boot_memory_size_bytes`, `instr_end_kib`, `data_base_kib`, `data_end_kib` | sem padrão |
| Regiões no barramento | `instr_on_bus`, `data_on_bus` | `false` |
| Tabela de janelas | `periph_count`, `periph_bases`, `periph_masks`, `strict_periph` | a tabela padrão de oito janelas de 256 MiB, 64 KiB de registradores e `true` |
| Cache de instruções | `mem_l1i` | `false` |
| Tamanho das caches | `mem_l1i_size_bits`, `mem_l1d_size_bits` | 4096 bits |
| Janela das caches | `cache_window_bits`, de 26 a 29 (26 é 64 MiB, 27 é 128 MiB, a janela de endereços que a tag cobre) | 26 |
| Contadores do Zihpm | `hpm_counters`, de 0 a 29, e `hpm_width`, de 0 a 64 bits | 29 e 64 |
| Interrupções | `clint_tick_cycles`, `clint_index`, `plic_index`, `plic_n_sources`, `plic_priority_bits`, `plic_addr_width` | 1 ciclo, CLINT no índice 6 e PLIC no 7, 6 fontes, 3 bits, 20 bits |
| Temporizadores | `timer_indices` (o índice de cada um na tabela de janelas) e `timer_irq_ids` (a fonte de cada um no PLIC, 0 sem linha); um temporizador por elemento, sem teto | `NO_INTEGERS`, um marcador de tabela vazia, e nenhum temporizador |
| Índices dos periféricos | `switches_index`, `keys_index`, `uart_pins_index`, `uart_jtag_index`, `display_index`, `flash_ctrl_index` | 1, 2, 3, 4, 5 e 3 |
| Presença dos periféricos | `soc_switches`, `soc_keys`, `soc_display`, `soc_uart_jtag`, `soc_uart_pins` | `false` |
| Largura dos papéis | `switches_width`, `keys_width`, `display_digits` | 10, 4 e 6 |
| Polaridade dos pinos | `switches_active_low`, `keys_active_low`, `display_active_low`, `uart_tx_invert`, `uart_rx_invert` | `false`, exceto o display (`true`) |
| Linhas do PLIC dos periféricos únicos | `switches_irq_id`, `keys_irq_id`, `uart_pins_irq_id`, `uart_jtag_irq_id`, `flash_ctrl_irq_id` (0 é sem linha) | 3, 4, 1, 2 e 6 |
| Periféricos externos | `ext_indices`, `ext_irq_ids`, `ext_addr_width` (o SoC leva a janela deles às portas `o_ext_*`, `i_ext_rdata` e `i_ext_irq`) | nenhum, nenhum e 16 |

### 5.2. Cortes de caminho crítico e atualização de programa

Os generics abaixo ligam o que as placas de relógio alto precisam, todos desligados por padrão.

| Generic | Efeito |
| :--- | :--- |
| `registered_irqs` | As três linhas de interrupção entram no núcleo por um registrador, um ciclo de latência a mais, e saem do caminho que decide a tomada da interrupção |
| `fast_mem_l1i_select` | A cache de instruções escolhe a região pelo endereço registrado e não confere o endereço a cada consulta; exige o relógio de busca defasado do relógio do núcleo |
| `mem_l1d_write_buffer`, `mem_l1d_scratch_kib`, `mem_l1d_scratch_base_kib` | Fila de escrita e memória interna da cache de dados (0 não tem) |
| `early_fetch_addr` | As memórias de instrução leem o endereço do PC do ciclo seguinte; com cache de instruções exige `fast_mem_l1i_select` |
| `mem_l1d_bypass` e `mem_l1d_bypass_page` | A página de 4 KiB indicada (a do topo da memória de dados) nunca fica na cache de dados, porque ali estão as palavras que o hospedeiro compartilha com o programa |
| `soc_flash_ctrl` e `flash_ctrl_index` | O controlador de FLASH da atualização de programa fica na janela do índice indicado, com a interrupção na linha `flash_ctrl_irq_id` (6 por padrão) e os comandos do chip em `o_flash_cmd_*` e `i_flash_cmd_*` |
| `i_inval_valid`, `i_inval_first` e `i_inval_last` (portas) | A região regravada da memória de instruções, que derruba as linhas das duas caches |
| `i_display_*`, `o_display_tdo` e `o_display_fail` (portas) | O Virtual JTAG pelo qual o hospedeiro lê e grava o registrador do display e a bandeira de falha; o topo da placa liga o nó de índice 2 |

### 5.3. Validação dos generics

A elaboração do SoC para com `severity failure` quando uma combinação de generics não tem sentido, e a mensagem traz o nome do generic e a causa.

| Regra | Generics |
| :--- | :--- |
| A BOOT_MEMORY é potência de dois e múltipla de 1 KiB | `boot_memory_size_bytes` |
| O mapa é ordenado, sem sobreposição: BOOT_MEMORY, memória de instruções e de dados | `instr_end_kib`, `data_base_kib`, `data_end_kib` |
| As regiões e as caches concordam com o `config_pkg`, e uma cache exige a memória dela no barramento | `instr_on_bus`, `data_on_bus`, `mem_l1i` |
| A tabela de janelas é alinhada, de máscara contígua e sem sobreposição | `periph_bases`, `periph_masks`, `periph_count` |
| A memória de instruções e a de dados no barramento cabem nas janelas das caches | `cache_window_bits`, `instr_end_kib`, `data_base_kib`, `data_end_kib` |
| Cada cache existente tem tamanho em potência de dois de pelo menos 256 bits | `mem_l1i_size_bits`, `mem_l1d_size_bits` |
| As opções de uma cache só valem com ela | `mem_l1d_bypass` exige `MEM_L1D` do `config_pkg`, `fast_mem_l1i_select` exige `mem_l1i`, `early_fetch_addr` com cache de instruções exige `fast_mem_l1i_select` |
| A polaridade dos pinos da UART só vale no papel de pinos | `uart_tx_invert` e `uart_rx_invert` exigem `soc_uart_pins` |
| Um periférico presente tem índice dentro da tabela, e dois não dividem o mesmo índice | `clint_index`, `plic_index`, `switches_index`, `keys_index`, `display_index`, `uart_jtag_index`, `uart_pins_index`, `flash_ctrl_index` |
| Um periférico presente tem linha até `plic_n_sources`, e dois não dividem a mesma | `switches_irq_id`, `keys_irq_id`, `uart_jtag_irq_id`, `uart_pins_irq_id`, `flash_ctrl_irq_id`, `timer_irq_ids`, `ext_irq_ids` |

A coerência entre as extensões (os contadores exigem Zicsr, as interrupções e o Sscofpmf exigem Zicsr) é conferida pelo `config_pkg`, que o `riscv-tools generate-config-pkg` gera do `platform.yaml`.

## 6. Linhas do PLIC

Cada periférico de instância única liga a sua interrupção à linha do PLIC do seu generic `*_irq_id`, cujo padrão é a constante `LINE_*` do `soc_pkg`. Os temporizadores não têm linha padrão. Cada um usa a sua, de `timer_irq_ids`, que o gerador escolhe a partir da 5 pulando as linhas padrão.

| Linha padrão | Fonte |
| ---: | :--- |
| 1 | Console em pinos |
| 2 | Console sobre JTAG |
| 3 | Chaves |
| 4 | Botões |
| 5, 7, 8 e seguintes | Um temporizador por linha, na ordem de `peripherals` (a 5 é a primeira livre) |
| 6 | Controlador de FLASH |

O número de fontes (`plic_n_sources`) cobre a maior linha de temporizador. O `make check-irq-sources` confere as linhas padrão contra a lista `interrupts.sources` dos `platform.yaml` da `modular` e da `de0-cv` e recusa um temporizador preso numa delas.

### 6.1. N temporizadores

O `soc` gera, por `for generate` sobre `timer_indices`, uma instância do temporizador para cada elemento, com `p_we`, `p_re` e a fatia de `p_rdata` do índice dele. A saída de interrupção vai para a linha `timer_irq_ids` correspondente, e zero deixa o temporizador sem linha. As tabelas vêm do pacote de mapa (`TIMER_INDICES` e `TIMER_IRQ_IDS`), e o topo `modular_sim_top` as liga com `soc_timer`.

| A elaboração recusa | Condição |
| :--- | :--- |
| Índice | Fora da tabela ou de outro periférico |
| Linha | Repetida, acima de `plic_n_sources` ou na linha de outro periférico presente |

## 7. Verificação

A entrada `SocRoles` do `tests.json` instancia só o `soc`, sem modelo de chip. O teste faz o papel da BOOT_MEMORY e do relógio de três fases, roda um programa que lê quatro chaves ativas em nível baixo e guarda a palavra lida na memória de dados, e confere que o programa a vê com a polaridade invertida e que as faces dos chips ficam paradas com as memórias internas. As entradas `SocTimers0`, `SocTimers1` e `SocTimers3` instanciam o `soc` pelo `soc_timers_top` com zero, um e três temporizadores: o programa grava um valor de topo diferente em cada uma das três janelas e o lê de volta (cada temporizador responde só na sua janela), liga os temporizadores 0 e 2 com a interrupção habilitada e lê o registrador de pendências do PLIC (só sobem as linhas 5 e 8 dos temporizadores que existem). As plataformas do `modular_sim_top` provam o SoC com todas as combinações de memória e cache, e o `make check-tops` o elabora nas dez plataformas.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
