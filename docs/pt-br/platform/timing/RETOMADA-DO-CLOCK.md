# Retomada do clock: do 76,9 MHz aos 100 MHz

🌐 [Português](RETOMADA-DO-CLOCK.md) · [English](../../../en/platform/timing/RETOMADA-DO-CLOCK.md)

## 1. Estado

A plataforma `de0-cv` roda o núcleo e a busca a 76,923077 MHz (1000 MHz dividido por 13), com a fase do núcleo em 7500 ps, valores de `clocks.core.mhz` e `clocks.core.phase_ps` do `platform.yaml`. As cinco sementes fecham o setup no modelo lento a 85 °C e o hold no modelo rápido a 0 °C em todos os domínios, com a pior folga de núcleo de +0,562 ns ([FRENTE-F-ONDA2.md](FRENTE-F-ONDA2.md), seção 9). O controlador da SDRAM e o `DRAM_CLK` fecham a 100 MHz com mais de +1,1 ns. Os 100 MHz faltam no laço do estágio EX.

| Frequência | Núcleo, pior de 5 sementes | Observação |
| :--- | ---: | :--- |
| 76,923 MHz | +0,562 ns | Fecha |
| 83,333 MHz | -0,771 ns | Núcleo para núcleo; o par núcleo para busca falha em quatro sementes (-1,268 ns) |
| 100 MHz | -2,300 ns | Melhor semente -1,220 ns; busca, SDRAM e `DRAM_CLK` fecham |

## 2. O laço de EX

Na medição a 76,9 MHz, o laço que limitava os 100 MHz nascia em `r_we_ok` e `r_fwd_match_rs*` (registradores de `ID/EX` e `EX/MEM`) e atravessava:

| Trecho | Níveis de LUT | Atraso típico (ns) |
| :--- | ---: | ---: |
| Seleção do adiantamento (`forwarding_unit`, fan-out 98) | 1 | 0,9 a 1,3 |
| Multiplexador do operando A (`u_mux_alu_a`) | 2 | 1,6 |
| ULA (somador, deslocador, seleção do resultado) | 4 | 4,5 a 5,0 |
| Classificação do endereço, decisão de desvio, limpeza de `IF/ID`, `ID/EX` e `EX/MEM`, habilitação do PC | 3 a 4 | 3,0 a 3,5 |

A soma dá 11,0 a 11,5 ns de dados contra o período de 10 ns. A causa é estrutural, e não de roteamento isolado: o adiantamento, a ULA e a decisão que limpa o pipeline estão em série dentro de um ciclo. Os destinos do mesmo laço que terminam em `r_alu_out` (11,0 a 11,5 ns) mostram que cortar só a limpeza não basta.

## 3. Como repetir a medição

Os arquivos estão em `dados/frente-f-onda2/` e rodam na PC1, com a trava do Quartus. Os relatórios completos e logs do Quartus não são versionados; regere-os com `run-sementes.sh` sobre a compilação da semente N.

```bash
export TIMING_DIR=/tmp/timing          # contém os .tcl desta pasta
export COPIA=/caminho/da/copia         # cópia do repositório
printf "6000 1\n6000 2\n6000 3\n6000 4\n6000 5\n" | \
  flock /tmp/quartus-workstation.lock \
  xargs -P 3 -L 1 bash -c './run-sementes.sh cem_p$0 "$COPIA" 100.000000 $0 $1'
```

O roteiro `run-sementes.sh` copia o repositório por semente, troca a frequência e a fase das saídas 2 e 3 da PLL na cópia, compila com o `de0-cv_synth.tcl` da árvore medida (o projeto do Quartus atual é gerado por `riscv-tools board generate`) e grava `pares.txt` (os 400 piores caminhos por par de relógios) e `detail-*.rpt`. `agrupa_caminhos.py pares.txt` lista os caminhos por origem e destino, `pior_por_par.py pares.txt` dá a pior folga por par, e `levels.tcl` com `niveis_resumo.py` gera a lista por níveis de lógica. Rode no máximo três sementes ao mesmo tempo na PC1.

## 4. Ideias ainda não tentadas

A seleção do adiantamento no estágio ID e o desvio registrado fazem parte do Core, descritos nos passos [F.P8](../../../../Platform/Core/docs/pt-br/timing/P8_ADIANTAMENTO_RESOLVIDO_EM_ID.md) e F.P13 dele.

1. Adiantar para a ULA só a partir de registradores: o resultado de EX é registrado e usado no ciclo seguinte. Tira a seleção e o multiplexador do adiantamento do laço, ao custo de um ciclo em cada dependência de dado imediata (CPI de código com cadeias curtas de dependência sobe). Cabe nos cinco estágios.
2. Calcular a classificação do endereço a partir de `rs1` e `imm` em paralelo com a soma: as três hipóteses do vai-um das páginas de 4 KiB, escolhidas pelo transporte do somador de 12 bits.
3. Região LogicLock para o laço de EX no `.qsf` versionado, só se medir ganho de roteamento (1,3 a 1,9 ns entre níveis nos caminhos mais longos).
4. Replicação manual de `r_we_ok` e dos seletores (o atributo `maxfan` não é aceito pelo GHDL do formal e o Quartus não o aproveitou).
5. Trocar o deslocador por uma versão de dois ciclos só para `sll`, `srl` e `sra` (o deslocamento é o ramo mais longo da ULA depois do somador).

## 5. Critério de pronto dos 100 MHz

| # | Critério | Como se verifica |
| :--- | :--- | :--- |
| 1 | As cinco sementes fecham o setup no modelo lento a 85 °C em todos os domínios (núcleo, busca, SDRAM, `DRAM_CLK`, JTAG) e o hold no modelo rápido a 0 °C | `output_files/de0-cv.sta.summary` de cada semente, tabela em `FRENTE-F-ONDA2.md` |
| 2 | `platform.yaml` traz `clocks.core.mhz: 100`, a fase que fechou ; `make memory-map` passa | `riscv-tools check-memory-map` |
| 3 | Todos os programas da placa passam e os ELFs do ACT4 do perfil completo passam, na placa | `tools/board/board_run.py run` e `certify-board` |
| 4 | `make test` e `make formal` do Core, a prova da `icache` e os testes de plataforma passam | CI dos repositórios |
| 5 | O CPI base dos programas do Tests é registrado antes e depois | [CPI-BASE.md](CPI-BASE.md) |

## 6. Tabelas por semente

Os valores vêm de `dados/frente-f-onda2/tabela-sementes.tsv`, gerado por `dados/tabelar_resumos.py` a partir dos `.sta.summary` do Timing Analyzer (modelo lento, 1100 mV, 85 °C). Cada tabela lista, por semente, o pior setup, o pior hold e o domínio em que cada um ocorre. Os domínios são `core` (saída 3 da PLL), `fetch` (saída 2), `mem` (saída 0, controlador da SDRAM), `DRAM_CLK` (pino) e `jtag`; no topo `core_fpga_test` as saídas da PLL aparecem como `pll_c0` e `pll_c1`, e `pll_dram_clk` e `pll_vco` só têm largura mínima de pulso. O TSV traz também TNS, recovery, removal, largura mínima de pulso e o pior valor entre os quatro modelos de temperatura e tensão.

As medições descrevem as árvores e os relógios da seção 2. Um novo ataque de frequência regera a tabela com `python3 dados/tabelar_resumos.py gerar dados/frente-f-onda2` sobre os `.resumo.txt` das sementes novas (o `.sta.summary` e o `.fit.summary` do Quartus renomeados), e `--check` confere o TSV contra eles. Os resumos brutos não são versionados, e as tabelas são a referência de partida para a próxima rodada.

### 6.1. `100mhz-fase6000`

| Semente | Pior setup (ns) | Domínio | Pior hold (ns) | Domínio |
| :--- | ---: | :--- | ---: | :--- |
| 1 | -1,418 | core | 0,267 | core |
| 2 | -1,647 | core | 0,266 | core |
| 3 | -1,220 | core | 0,255 | core |
| 4 | -2,300 | core | 0,267 | core |
| 5 | -1,687 | core | 0,265 | core |

### 6.2. `77mhz-fase7500-final`

| Semente | Pior setup (ns) | Domínio | Pior hold (ns) | Domínio |
| :--- | ---: | :--- | ---: | :--- |
| 1 | 0,474 | fetch | 0,256 | core |
| 2 | 0,657 | core | 0,262 | core |
| 3 | 0,225 | fetch | 0,310 | core |
| 4 | 0,427 | fetch | 0,268 | core |
| 5 | 0,707 | core | 0,265 | core |

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../../LICENSE).
