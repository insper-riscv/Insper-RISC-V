# A verificação do mapa de memória leu a SDRAM como se fosse a memória de dados

## 1. Resumo

A verificação do mapa de memória confere a base da memória de dados escrita no VHDL do core contra o
mapa da plataforma, procurando a constante por um padrão de texto. Quando o core ganhou a
constante da base da SDRAM, o padrão da memória de dados passou a casar com ela também.

| | |
| :--- | :--- |
| Sintoma | `check-memory-map` acusa "esperava a base da memória de dados (0x8000), achei 0x40000000" |
| Causa | o nome da constante da memória de dados está contido no nome da constante da SDRAM, e o padrão não marca o início da palavra |
| Correção | o padrão passa a começar numa fronteira de palavra |
| Impacto evitado | a verificação da plataforma `internal-mem` quebraria sozinha assim que o core com a SDRAM fosse integrado |

## 2. O mecanismo

Na época do defeito, o core declarava uma constante para a base da memória de dados interna e outra para a base da SDRAM.
O nome da segunda termina exatamente com o nome da primeira:

| Constante | Valor | Nome |
| :--- | :--- | :--- |
| base da memória de dados interna | `0x8000` | termina em `RAM_BASE_BYTES` |
| base da SDRAM | `0x40000000` | termina em `RAM_BASE_BYTES`, com `SD` na frente |

O padrão que procurava a primeira não exigia que o nome começasse ali. A busca pegou a
primeira ocorrência do texto no arquivo; como a da SDRAM aparece antes, o valor lido foi
`0x40000000`.

## 3. Quando acontece

Só com o core declarando as duas constantes. Antes disso o padrão casava uma única
vez e a verificação passava.

## 4. A correção

O padrão dos dois mapas (o da `internal-mem` e o da `sdram`) passou a exigir uma fronteira de
palavra antes do nome. Uma fronteira não existe entre `D` e `R` dentro de `SDRAM`, então só a
constante da memória de dados casa.

## 5. Como a prova aparece

| Situação | Resultado |
| :--- | :--- |
| padrão antigo, core com as duas constantes | 1 divergência |
| padrão novo, mesmo core | `internal-mem` com 43 verificações ok e `sdram` com 47 ok |

## 6. Como evitar

Um padrão que procura um nome em código-fonte deve marcar o início e o fim da palavra. Todo
nome novo que contém um nome antigo (ou é contido por ele) pode desviar uma busca por texto.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
