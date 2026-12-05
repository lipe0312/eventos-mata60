# P3 · Otimização de consultas

Vinte consultas de `sql/06_consultas` (10 intermediárias e 10 avançadas) medidas em três planos: o baseline (consulta original, sem alteração), o Plano 1 (reescrita por álgebra relacional) e o Plano 2 (consulta original com índices). Cada plano roda 20 vezes por consulta, depois de uma execução de aquecimento descartada, e é comparado ao baseline por speedup médio e desvio padrão. Tudo roda dentro do PostgreSQL, em SQL e PL/pgSQL, pelo psql ou pelo PSQL Tool do pgAdmin.

## Arquivos

| Arquivo | Conteúdo |
|---------|----------|
| `00_selecao.md` | as 20 consultas, o critério de cada uma, a complexidade e o custo do baseline, e as trocas em relação à proposta inicial |
| `algebra/Qnn.sql` | Plano 1: a consulta reescrita, com as técnicas aplicadas no cabeçalho |
| `algebra/99_equivalencia.sql` | prova de que cada reescrita devolve o mesmo multiconjunto de linhas da original (EXCEPT ALL nos dois sentidos) |
| `indices/01_criar_indices.sql` | Plano 2: os 14 índices, cada um com a consulta que atende e o que muda no plano |
| `indices/README.md` | quais índices cada consulta usa e os candidatos testados e descartados, com o trecho do EXPLAIN |
| `indices/02_remover_indices.sql` | remove os índices e devolve o banco ao estado do baseline |
| `benchmark/01_estrutura.sql` | schema `benchmark`, tabela `tbl_medicao` e função `fn_medir` |
| `benchmark/02_executar.sql` | roda BASELINE e ALGEBRA sem índices, cria os índices, roda INDICE e remove os índices |
| `benchmark/03_resultados.sql` | média, desvio, mínimo, máximo e speedup por consulta e plano, resumo geral e exportação |
| `benchmark/resultados.csv` | resultado da última execução completa (60 linhas: 20 consultas × 3 planos) |

## Ordem de execução

A partir da raiz do repositório, com o banco criado por `sql/main.sql`:

```bash
psql -d eventos -f sql/07_otimizacao/benchmark/01_estrutura.sql
psql -d eventos -f sql/07_otimizacao/algebra/99_equivalencia.sql      # 20 linhas OK
psql -d eventos -f sql/07_otimizacao/benchmark/02_executar.sql
cd sql/07_otimizacao/benchmark && psql -d eventos -f 03_resultados.sql  # grava resultados.csv aqui
```

No pgAdmin, abrir o PSQL Tool no banco e usar `\i <caminho>/arquivo.sql` na mesma ordem; para o CSV cair na pasta do benchmark, executar antes `\cd <caminho>/sql/07_otimizacao/benchmark`. O `02_executar.sql` chama os scripts de índice com `\ir`, que resolve o caminho a partir do próprio arquivo.

Tempo aproximado num notebook (PostgreSQL 18.6, Homebrew, macOS): `main.sql` cerca de 7 s; `01_estrutura` e `99_equivalencia` menos de 1 s; `02_executar` cerca de 19 s (1.260 execuções, contando os aquecimentos, mais o `VACUUM ANALYZE` e a criação dos índices); `03_resultados` menos de 1 s.

## Como a medição funciona

`benchmark.fn_medir(consulta, plano, sql, vezes)` executa a consulta uma vez para aquecer o cache e depois `vezes` vezes com `EXPLAIN (ANALYZE, FORMAT JSON)`, gravando o campo `Execution Time` de cada execução em `benchmark.tbl_medicao`. Esse tempo é medido pelo servidor e não inclui rede nem exibição. A instrumentação do EXPLAIN ANALYZE acrescenta pouco: na Q42, a consulta direta pelo psql e a medida pelo EXPLAIN diferiram em cerca de 3%.

A tabela e a função ficam no schema `benchmark`, separado do `eventos`. Assim as medições não entram no dicionário de dados nem nas conferências de metadado do projeto, os papéis de acesso não as enxergam e tudo sai com `DROP SCHEMA benchmark CASCADE`.

O `02_executar.sql` começa removendo índices que tenham sobrado e rodando `VACUUM ANALYZE`, para que todas as execuções partam do mesmo estado. Em seguida mede, para cada consulta, as 20 execuções do BASELINE e logo depois as 20 do ALGEBRA, de modo que a execução i dos dois planos aconteça quase no mesmo instante. Os textos das consultas no script são cópia literal dos arquivos de `06_consultas` e de `algebra` (sem cabeçalho, sem `SET SCHEMA` e sem o ponto e vírgula final). Se uma consulta mudar, o trecho correspondente em `02_executar.sql` e em `99_equivalencia.sql` tem de ser atualizado junto.

O speedup médio é média do baseline ÷ média do plano. O desvio do speedup vem do speedup por execução, baseline_i ÷ plano_i, pareado pelo `nr_execucao`: tira-se a média e o desvio padrão amostral desses 20 valores. As fórmulas estão comentadas em `03_resultados.sql`.

## Técnicas do Plano 1

| Técnica | Onde foi usada |
|---------|----------------|
| seleção antecipada | Q02, Q05, Q09, Q16, Q20, Q26, Q28, Q30, Q31, Q32, Q38, Q40, Q42, Q43, Q44, Q50 |
| projeção antecipada | Q02, Q05, Q09, Q16, Q17, Q20, Q24, Q26, Q28, Q31, Q40, Q48, Q50 |
| reordenação de junções | as 20 |
| agregação antecipada (agregar pelas chaves antes de juntar as tabelas descritivas) | todas, exceto Q40 e Q44 |
| subconsulta correlacionada por junção ou semijunção | Q32, Q38, Q42, Q43, Q44 |

A Q35 usa duas técnicas e as outras 19 usam três ou quatro; no conjunto são cinco técnicas diferentes. A conferência `99_equivalencia.sql` deu OK nas 20.

## Resultados (execução completa de 05/12/2026)

Tempos médios em ms, 20 execuções por plano. Speedup = média do baseline ÷ média do plano; o ± é o desvio do speedup pareado por execução. A coluna "Usa" diz se o plano da consulta original com os índices usa pelo menos um deles (conferido com `EXPLAIN`; a lista por consulta está em `indices/README.md`).

| Q | Baseline (ms) | Plano 1 (ms) | Speedup Plano 1 | Plano 2 (ms) | Speedup Plano 2 | Usa |
|---|--------------:|-------------:|----------------:|-------------:|----------------:|:---:|
| Q02 | 10,27 | 3,52 | 2,92 ± 0,26 | 10,47 | 0,98 ± 0,07 | S |
| Q05 | 4,39 | 2,47 | 1,77 ± 0,04 | 3,88 | 1,13 ± 0,04 | S |
| Q09 | 13,34 | 3,49 | 3,82 ± 0,07 | 12,28 | 1,09 ± 0,02 | S |
| Q16 | 14,18 | 5,00 | 2,84 ± 0,05 | 14,47 | 0,98 ± 0,03 | S |
| Q17 | 10,90 | 3,55 | 3,07 ± 0,03 | 11,31 | 0,96 ± 0,01 | S |
| Q20 | 13,30 | 4,35 | 3,06 ± 0,02 | 12,66 | 1,05 ± 0,02 | S |
| Q24 | 7,86 | 3,27 | 2,40 ± 0,08 | 7,94 | 0,99 ± 0,01 | S |
| Q26 | 79,36 | 17,70 | 4,48 ± 0,20 | 80,77 | 0,98 ± 0,06 | S |
| Q28 | 23,32 | 11,85 | 1,97 ± 0,07 | 22,48 | 1,04 ± 0,03 | S |
| Q30 | 12,01 | 2,00 | 6,02 ± 1,12 | 10,39 | 1,16 ± 0,05 | S |
| Q31 | 10,13 | 5,47 | 1,85 ± 0,04 | 9,28 | 1,09 ± 0,03 | S |
| Q32 | 20,27 | 7,76 | 2,61 ± 0,07 | 14,27 | 1,42 ± 0,04 | S |
| Q35 | 5,51 | 3,13 | 1,76 ± 0,02 | 5,34 | 1,03 ± 0,01 | S |
| Q38 | 22,81 | 0,94 | 24,34 ± 0,33 | 0,39 | 58,10 ± 0,77 | S |
| Q40 | 12,54 | 9,28 | 1,35 ± 0,23 | 8,34 | 1,50 ± 0,26 | S |
| Q42 | 66,40 | 1,98 | 33,60 ± 0,52 | 3,91 | 16,98 ± 0,13 | S |
| Q43 | 27,07 | 0,94 | 28,79 ± 0,48 | 0,49 | 55,11 ± 1,16 | S |
| Q44 | 30,03 | 1,26 | 23,78 ± 0,64 | 0,46 | 65,92 ± 1,25 | S |
| Q48 | 18,03 | 12,61 | 1,43 ± 0,07 | 17,85 | 1,01 ± 0,04 | S |
| Q50 | 7,90 | 5,53 | 1,43 ± 0,06 | 7,14 | 1,11 ± 0,04 | S |

Resumo por plano (média e desvio dos 20 speedups médios):

| Plano | Speedup médio | Desvio | Mínimo | Máximo | Speedup < 1 | Speedup ≥ 1,10 |
|-------|--------------:|-------:|-------:|-------:|------------:|---------------:|
| Plano 1 (álgebra) | 7,66 | 10,46 | 1,35 | 33,60 | 0 | 20 |
| Plano 2 (índices) | 10,68 | 21,50 | 0,96 | 65,92 | 5 | 9 |

Por categoria, o Plano 1 deu 3,24 ± 1,27 nas intermediárias e 12,09 ± 13,63 nas avançadas; o Plano 2 deu 1,04 ± 0,07 nas intermediárias e 20,33 ± 27,74 nas avançadas.

## Leitura dos resultados

A reescrita ganhou nas 20 consultas. Os maiores ganhos vêm da troca de subconsulta correlacionada por junção ou semijunção (Q38, Q42, Q43 e Q44, de 24 a 34 vezes). Nas consultas que agregam tabelas inteiras, o ganho de 1,4 a 6 vezes vem de agrupar pelas chaves inteiras antes de juntar evento, edição e categoria: o `COUNT(DISTINCT)` deixa de exigir a ordenação de milhares de linhas por texto. A seleção antecipada e a reordenação de junções, sozinhas, quase não mudam o tempo, porque o otimizador do PostgreSQL já empurra filtros e escolhe a ordem das junções.

Os índices dão ganho grande onde há acesso seletivo: nos subplanos correlacionados (Q38, Q42, Q43, Q44, de 17 a 66 vezes) e, em menor grau, na auditoria filtrada (Q40, 1,50) e nas subconsultas escalares da Q32 (1,42). Na Q38, Q43 e Q44 o índice ganha da reescrita, porque o subplano passa a ler uma ou duas entradas por execução; na Q42 a semijunção por hash da reescrita é mais rápida que 660 buscas no índice.

Nas dez consultas que agregam tabelas inteiras, os índices de cobertura e os parciais são usados, mas só trocam a varredura sequencial de uma tabela larga (a inscrição tem 338 páginas) pela leitura de um índice estreito, ou entregam as linhas na ordem da edição. O ganho fica entre 0,96 e 1,13, porque o tempo dessas consultas está na ordenação e na agregação. Cinco consultas ficaram abaixo de 1 no Plano 2 (Q02 0,98; Q16 0,98; Q17 0,96; Q24 0,99; Q26 0,98). As cinco usam índice, e as diferenças estão dentro da deriva entre fases descrita abaixo. Os valores foram mantidos como saíram. Os candidatos que o otimizador recusou estão em `indices/README.md`, com o custo do caminho escolhido e o do caminho por índice.

## Observações sobre a medição

O desvio dentro de uma fase é pequeno: a mediana do desvio padrão é 1,5% da média. Os maiores casos são o ALGEBRA da Q30 (24%: roda em cerca de 1,6 ms, mas 3 das 20 execuções passaram de 2,9 ms) e o BASELINE da Q40 (17%: duas execuções de 17,4 e 19,8 ms, enquanto as outras ficaram entre 11,4 e 12,6 ms). Entre fases separadas por alguns segundos aparece uma deriva de até 8%: numa rodada de teste, a Q09 medida de novo sem índices, logo depois do benchmark, passou de 13,0 para 13,6 ms, e uma consulta com o plano idêntico ao do baseline chegou a dar speedup de 0,92 no plano INDICE. O INDICE é medido depois da fase sem índices, então essa deriva entra no speedup do Plano 2. O Plano 1 é menos afetado porque BASELINE e ALGEBRA de cada consulta rodam em sequência.

O banco inteiro ocupa 44 MB e cabe no `shared_buffers` de 128 MB. Depois da execução de aquecimento, as páginas que a consulta usa já estão no cache, então os números medem sobretudo processamento (junção, ordenação, agregação) e quase nada de E/S.

O estado das estatísticas pesa no baseline. Num banco recém-carregado, só com `ANALYZE`, o subplano da Q42 usou varredura sequencial e levou cerca de 205 ms; depois do `VACUUM ANALYZE` que o `02_executar.sql` faz no início, ele passa a usar a chave única `uq_inscricao_pessoa_edicao` com *skip scan* e cai para cerca de 66 ms. Os números acima são todos do estado após o `VACUUM ANALYZE`.

O JIT do PostgreSQL não está disponível nesta instalação (`pg_jit_available()` devolve falso), então não entrou em nenhum tempo, mesmo nas consultas com custo estimado acima de `jit_above_cost`.
