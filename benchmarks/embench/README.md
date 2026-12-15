🌐 [Português](README.md) · [English](README.en.md)

# Embench na integração contínua

Esta integração parte da branch principal do processador, independentemente de
`kpi-benchmarks` e do Live SDK. Ela usa a plataforma de simulação modular
com seu mapa de memória e runtime, e arquivos YAML de perfil do Core explícitos.
Os fontes do processador e a configuração de plataforma versionada não são modificados.

Veja [as evidências de validação e os limites testados](VALIDATION.md) para a primeira
execução completa de 209 medições no Actions e as verificações independentes do adaptador.
O [experimento manual em FPGA](HARDWARE.md) separado registra 57 execuções físicas aprovadas,
uma verificação independente de clock e os relatórios novos do Quartus.
O workflow `embench` (após o merge em `main` ou manual) usa **somente simulação** em runners hospedados do GitHub.
Não é necessário provisionar FPGA, Quartus, JTAG nem runner de laboratório.
Veja [AUTOMATION.md](AUTOMATION.md) para o contrato atual e as métricas.
As evidências físicas e os harnesses manuais são mantidos como material
histórico; não fazem parte da verificação obrigatória do PR.

O `suite.yaml` fixa os 19 programas do Embench IoT 2.0. O upstream rotula
atualmente a 2.0 como versões de desenvolvimento; os resultados identificam o
snapshot exato, em vez de afirmar uma versão final.
O checkout do upstream e todos os verificadores permanecem intactos; veja os modos de carga abaixo.

O monitor GHDL nativo mede ciclos de clock do core e eventos de retirada
entre `start_trigger` e `stop_trigger`, após a inicialização e o aquecimento.
Ele conta desvios condicionais e saltos como branching, loads e stores como
memória, e operações inteiras de ALU/multiplicação/divisão mais LUI/AUIPC como compute.
Instruções de sistema e fence têm um grupo separado, `other`. Essas são
porcentagens dinâmicas de instruções, não porcentagens de tempo de execução nem
pontuações de desempenho independentes. O código de biblioteca dentro da região medida é incluído.

A instrumentação é inserida somente em uma cópia do Core no diretório de build.
Ela observa o pulso de retirada e o PC/opcode de EX existentes; não adiciona
contadores arquiteturais nem habilita extensões em perfis sem Zicntr.
O marcador de início é excluído, seu retorno e a chamada de stop_trigger são
incluídos, e o marcador de parada é excluído. Esse overhead fixo do gatilho
não é subtraído. O verificador original do Embench deve passar após a medição;
um registro de tempo sem saída bem-sucedida do programa nunca é um resultado válido.

O simulador usa memórias de instruções e de dados internas e nenhuma cache, de forma idêntica
para todos os perfis e lados da comparação. As pontuações de simulação descrevem esta
configuração de memória, não a Fmax em FPGA nem medições de tempo real em hardware.

As tabelas por programa e o CSV também informam o IPC (instruções retiradas por
ciclo de core), calculado como `instructions / cycles`, ao lado do CPI (`cycles /
instructions`). Com uma frequência de operação estabelecida, a vazão é
`instructions/second = IPC * frequency_Hz`, ou `MIPS = IPC * frequency_MHz`.
O IPC é, portanto, numericamente igual a MIPS/MHz. A simulação não
fabrica um clock de operação, MIPS físico nem Fmax. A velocidade de simulação no host
não é a vazão de instruções do processador.
Essas grandezas descrevem o kernel medido; a contagem de instruções e a ISA
podem diferir entre perfis, então as pontuações do Embench e as diferenças de ciclos continuam
necessárias para comparar trabalho útil.

## 1. Modos de carga e pontuações

O modo automático `ci` executa cada algoritmo completo e seu verificador
original, com uma repetição local (`LOCAL_SCALE_FACTOR=1`), GSF=1 e um
warmup. Somente essa macro de laço é alterada nas cópias do código-fonte no
diretório de build; nenhum algoritmo, entrada, resultado esperado ou verificador é alterado. Isso mantém
a simulação RTL prática em cada PR. Cada linha registra os fatores de escala original e
usado e o hash do ELF. O checkout do upstream nunca é editado.

Os benchmarks são compilados como GNU C17, em linha com os fontes C do upstream
(incluindo o typedef `bool` do WikiSort). O runtime da plataforma é compilado
separadamente como GNU C23. As identidades do compilador, da libc e do simulador são registradas.

O índice de CI por MHz exibido é:

```text
reference_ms * 1000 / (measured_cycles * original_local_scale)
```

Isso extrapola uma repetição local para a carga original. O overhead do gatilho
e do laço não é perfeitamente linear, portanto este é explicitamente um
**índice de CI estimado, não uma pontuação oficial do Embench de duração completa**. Os deltas
de velocidade do PR usam ciclos de simulação medidos com a mesma carga
nos dois lados;
eles não usam essa extrapolação.

O modo manual `full` deixa os laços do upstream inalterados (GSF=1). Sua
pontuação/MHz é `reference_ms * 1000 / measured_cycles`, seguindo a normalização
do upstream. Os tempos de referência vêm do próprio `baseline-data/speed.json`
da suíte fixada (a plataforma de referência do Embench, não uma CPU Insper mais antiga).
Não há síntese Quartus nem etapa de temporização física no CI.

O verificador XGBoost do upstream é permissivo com GSF abaixo de 12 (seu limiar
inteiro se torna zero). Um wrapper em tempo de link mantém essa verificação original
e exige adicionalmente exatamente 126 classificações corretas em 128
para uma repetição. Esse resultado exato foi reproduzido de forma independente usando
o fonte e o dataset fixados com o compilador do host. A verificação extra executa
após `stop_trigger`, portanto não entra no intervalo medido. Nenhum
algoritmo de benchmark nem dataset esperado é alterado.

As pontuações gerais exigem que os 19 programas passem. Os resumos por categoria usam os
grupos fixos de alta intensidade da Tabela 1 do artigo, DOI
[10.1109/MC.2024.3511352](https://doi.org/10.1109/MC.2024.3511352): branching
de pelo menos 19%, memória de pelo menos 30%, compute de pelo menos 72%. Os grupos se sobrepõem.
Essas pontuações de grupo de diagnóstico são adições locais, não pontuações separadas
oficiais do Embench. A pertinência aos grupos usa a classificação fixa do artigo;
as porcentagens de instruções por programa são medidas no nosso RTL.

## 2. Actions

O workflow `embench` executa automaticamente somente após o merge de um PR elegível em
main. A atividade em PR e os pushes comuns em branches de funcionalidade não disparam benchmarks.
As execuções automáticas comparam o commit resultante de main com o SHA de main anterior ao push.
O disparo manual também aceita branches de funcionalidade: selecione a branch em
`Actions > embench > Run workflow`, deixe `compare_ref=main` e escolha
`scope=named, workload=ci` para a suíte normal. Isso testa a branch selecionada
contra main sem fazer o merge. Os dois lados usam o mesmo adaptador, imagem de ferramentas,
commit de benchmark, carga e configurações de memória. Nenhuma CPU Insper histórica é usada.

A matriz padrão é descoberta a partir dos arquivos explícitos `Platform/Core/profiles/rv32*.yaml`
(11 na introdução). Os perfis dos dois lados da comparação são incluídos;
os novos ou removidos são marcados como indisponíveis no lado correspondente. Todos os
19 programas executam em cada perfil disponível. A compilação usa a ISA desse perfil,
incluindo Zicond quando habilitada, e sua configuração exata de hardware.

`Actions > embench > Run workflow` oferece:

- `scope=named, workload=ci`: a suíte normal de 11 perfis.
- `scope=all, workload=ci`: a matriz de Core gerada mais variantes explícitas,
  em lotes de três perfis (cara; manual, somente simulação).
- `scope=named, workload=full`: laços de repetição do benchmark inalterados,
  fragmentados por programa e perfil para que cada job continue limitado.
- `compare_ref=main`: resolve um alvo de comparação manual uma única vez e usa seu
  SHA exato para a comparação simulada; um valor vazio desabilita a comparação manual.

A interface do GitHub só mostra esse botão manual depois que o arquivo de workflow existe
na branch padrão; veja a
[documentação de eventos do GitHub](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch).
Para este workflow já registrado, a branch de revisão também pode ser executada
pela CLI do GitHub sem fazer merge de nada em main:

```sh
gh workflow run embench.yml --ref <sua-branch> -f scope=named -f workload=ci -f compare_ref=main
```

`all + full` excede o limite de 256 jobs da matriz do GitHub e é rejeitado com uma
mensagem explícita. Ele não é reduzido silenciosamente a uma amostra.

Até quatro jobs de simulação executam em paralelo em máquinas separadas do GitHub.
Dentro de cada job, todos os programas e lados da comparação executam em série. Os contêineres têm um limite rígido de 8 GiB de RAM e
nenhum swap; o job de resumo tem um limite de 2 GiB. Nenhuma forma de onda é gerada.
As duas cargas têm um limite de duas horas de relógio por programa, e o workflow
limita cada job de medição. A execução RTL de kernels grandes pode ser lenta mesmo
com uma repetição local; esta verificação pode levar substancialmente mais tempo do que
testes funcionais de fumaça. Acertos de cache e cancelamento evitam execuções redundantes. Um grupo de concorrência em todo o repositório serializa os workflows de benchmark entre
branches; um novo commit não cancela a execução ativa. Nenhuma placa de laboratório é acessada.

Os resultados bem-sucedidos são armazenados em cache pelo RTL real, YAMLs de perfil, mapas,
entradas de runtime e identidades do adaptador, da suíte e das ferramentas. A base e o candidato
têm caches independentes, de modo que uma base-alvo inalterada pode ser reaproveitada entre
atualizações do PR. Somente pequenos registros JSON entram no cache. Edições de apresentação e de testes unitários não
invalidam resultados medidos; essas verificações ainda executam em todo job. Um acerto de cache também deve corresponder ao
conjunto de programas solicitado e passar em todas as verificações de integridade dos resultados; seu rótulo
de revisão é atualizado para o alvo atual. O resumo mostra falhas e
resultados ausentes, e falha quando resultados obrigatórios estão ausentes. JSON, CSV,
tabelas Markdown e logs de diagnóstico são enviados com retenção de 14 dias.
As exportações CSV incluem a carga, o tipo de pontuação, os fatores de escala, a revisão e
unidades explícitas de contagem e porcentagem.

Todos os jobs usam permissões somente leitura no repositório e nenhuma credencial de implantação.
Todos os jobs de benchmark executam em máquinas hospedadas do GitHub, sem acesso a placas.
O workflow `embench` não faz merges nem commits automáticos; o `embench-comment` publica o resultado em um comentário no PR mesclado. As
verificações de CI existentes permanecem intactas.

## 3. Reprodução local

Use a mesma imagem do `.github/workflows/embench.yml` (`ci-elf:latest`). Monte este
checkout e um checkout do upstream no commit fixado da suíte. Dentro desse
contêiner, a partir da raiz deste repositório:

```sh
PY=/opt/riscv-tools/riscv-tools/bin/python
$PY -m unittest benchmarks.embench.test_reporting -v
$PY -m benchmarks.embench.check_storage --output /tmp/storage-check
$PY -m benchmarks.embench.check_counter --upstream /path/to/embench-iot \
  --output /tmp/counter-check
$PY -m benchmarks.embench.run --upstream /path/to/embench-iot \
  --profile rv32im --output /tmp/rv32im-results
$PY -m benchmarks.embench.report --candidate /tmp/rv32im-results/results.json \
  --output /tmp/rv32im-summary.md
```

Adicione `--program crc32` para um teste de fumaça ou `--workload full` para laços de
repetição inalterados. Use `--root /path/to/other-checkout` para testar uma base que
ainda não contém esta integração. Compare dois arquivos de resultado com a opção
`--base /path/to/base/results.json` do comando report. As revisões podem diferir;
os contratos de medição e as configurações de carga devem coincidir.

O observador de memória e os modelos de armazenamento eficientes são cópias
somente de simulação. O `check_storage` compara os modelos original e eficiente com
2.048 estímulos determinísticos, máscaras de byte, leitura/escrita simultâneas,
aliases de endereço, enables e dois clocks de memória de instruções independentes. O `check_counter` executa um
kernel em assembly contado de forma independente: oito eventos de retirada (três
branches, duas de memória, três de compute), uma instrução descartada que não deve
ser contada e uma saída de programa com falha que deve ser rejeitada. Essas verificações
executam antes dos benchmarks no Actions.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../LICENSE).
