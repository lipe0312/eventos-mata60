# P3 · Otimização de consultas

Vinte consultas de `sql/06_consultas` (10 intermediárias e 10 avançadas) medidas em três planos: o baseline (consulta original, sem alteração), o Plano 1 (reescrita por álgebra relacional) e o Plano 2 (consulta original com índices). Cada plano roda 20 vezes por consulta, depois de uma execução de aquecimento descartada, e é comparado ao baseline por speedup médio e desvio padrão. Tudo roda dentro do PostgreSQL, em SQL e PL/pgSQL, pelo psql ou pelo PSQL Tool do pgAdmin.

## Arquivos

| Arquivo | Conteúdo |
|---------|----------|
| `00_selecao.md` | as 20 consultas, o critério de cada uma, a complexidade e o custo do baseline, e as trocas em relação à proposta inicial |
| `algebra/Qnn.sql` | Plano 1: a consulta reescrita, com as técnicas aplicadas no cabeçalho |
| `algebra/99_equivalencia.sql` | prova de que cada reescrita devolve o mesmo multiconjunto de linhas da original (EXCEPT ALL nos dois sentidos) |
| `indices/01_criar_indices.sql` | Plano 2: os 9 índices, cada um com a consulta que atende e o que muda no plano |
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

Tempo aproximado num notebook (PostgreSQL 18.6, Homebrew, macOS): `main.sql` cerca de 7 s; `01_estrutura` e `99_equivalencia` menos de 1 s; `02_executar` cerca de 18 s (1.260 execuções, contando os aquecimentos, mais o `VACUUM ANALYZE` e a criação dos índices); `03_resultados` menos de 1 s.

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

Tempos médios em ms, 20 execuções por plano. Speedup = média do baseline ÷ média do plano; o desvio é o do speedup pareado por execução.

| Q | Baseline (ms) | Plano 1 (ms) | Speedup Plano 1 | Plano 2 (ms) | Speedup Plano 2 |
|---|--------------:|-------------:|----------------:|-------------:|----------------:|
| Q02 | 10,03 | 3,32 | 3,02 ± 0,03 | 10,00 | 1,00 ± 0,01 |
| Q05 | 4,33 | 2,46 | 1,76 ± 0,02 | 4,38 | 0,99 ± 0,01 |
| Q09 | 12,80 | 3,40 | 3,76 ± 0,03 | 13,48 | 0,95 ± 0,01 |
| Q16 | 13,97 | 5,13 | 2,72 ± 0,04 | 14,57 | 0,96 ± 0,02 |
| Q17 | 11,00 | 3,51 | 3,13 ± 0,06 | 11,12 | 0,99 ± 0,02 |
| Q20 | 13,34 | 4,23 | 3,15 ± 0,07 | 13,38 | 1,00 ± 0,02 |
| Q24 | 7,72 | 3,24 | 2,38 ± 0,07 | 8,00 | 0,97 ± 0,04 |
| Q26 | 79,83 | 18,18 | 4,39 ± 0,22 | 77,74 | 1,03 ± 0,05 |
| Q28 | 23,39 | 11,78 | 1,99 ± 0,20 | 23,44 | 1,00 ± 0,11 |
| Q30 | 12,29 | 1,69 | 7,26 ± 0,18 | 11,79 | 1,04 ± 0,03 |
| Q31 | 10,09 | 5,55 | 1,82 ± 0,02 | 10,13 | 1,00 ± 0,01 |
| Q32 | 19,46 | 7,45 | 2,61 ± 0,03 | 17,88 | 1,09 ± 0,02 |
| Q35 | 5,41 | 3,05 | 1,77 ± 0,03 | 5,43 | 1,00 ± 0,01 |
| Q38 | 23,43 | 0,89 | 26,44 ± 0,45 | 0,40 | 58,98 ± 1,01 |
| Q40 | 11,33 | 9,14 | 1,24 ± 0,03 | 8,30 | 1,36 ± 0,03 |
| Q42 | 66,02 | 1,99 | 33,11 ± 0,40 | 3,82 | 17,27 ± 0,22 |
| Q43 | 26,73 | 0,93 | 28,87 ± 0,80 | 0,48 | 55,99 ± 1,87 |
| Q44 | 29,35 | 1,25 | 23,57 ± 0,44 | 0,44 | 66,63 ± 1,00 |
| Q48 | 17,45 | 12,19 | 1,43 ± 0,02 | 17,32 | 1,01 ± 0,02 |
| Q50 | 7,77 | 5,60 | 1,39 ± 0,03 | 7,95 | 0,98 ± 0,06 |

Resumo por plano (média e desvio dos 20 speedups médios):

| Plano | Speedup médio | Desvio | Mínimo | Máximo | Speedup < 1 | Speedup ≥ 1,10 |
|-------|--------------:|-------:|-------:|-------:|------------:|---------------:|
| Plano 1 (álgebra) | 7,79 | 10,57 | 1,24 | 33,11 | 0 | 20 |
| Plano 2 (índices) | 10,76 | 21,83 | 0,95 | 66,63 | 6 | 5 |

Por categoria, o Plano 1 deu 3,36 ± 1,58 nas intermediárias e 12,23 ± 13,78 nas avançadas; o Plano 2 deu 0,99 ± 0,03 nas intermediárias e 20,53 ± 28,17 nas avançadas.

## Leitura dos resultados

A reescrita ganhou nas 20 consultas. Os maiores ganhos vêm da troca de subconsulta correlacionada por junção ou semijunção (Q38, Q42, Q43 e Q44, de 23 a 33 vezes). Nas consultas que agregam tabelas inteiras, o ganho de 1,2 a 7 vezes vem de agrupar pelas chaves inteiras antes de juntar evento, edição e categoria: o `COUNT(DISTINCT)` deixa de exigir a ordenação de milhares de linhas por texto. A seleção antecipada e a reordenação de junções, sozinhas, quase não mudam o tempo, porque o otimizador do PostgreSQL já empurra filtros e escolhe a ordem das junções.

Os índices só ajudaram onde há acesso seletivo: os subplanos correlacionados (Q38, Q42, Q43, Q44) e a auditoria filtrada por tabela e operação (Q40, 1,36). Nas consultas correlacionadas, o índice ganha da reescrita em Q38, Q43 e Q44, porque o subplano passa a ler uma ou duas entradas por execução; na Q42 a semijunção por hash da reescrita é mais rápida que 660 buscas no índice.

Dez consultas não usam nenhum dos índices (Q02, Q05, Q09, Q16, Q17, Q20, Q24, Q28, Q31, Q50). O plano delas é o mesmo com e sem índices (conferido comparando o `EXPLAIN` das duas situações), então o speedup entre 0,95 e 1,00 é variação da medição. Q26, Q30, Q35 e Q48 usam um índice, mas o ganho fica entre 1,00 e 1,04, porque o tempo delas está na ordenação e não na leitura. Os seis valores abaixo de 1 no Plano 2 estão nesses grupos e foram mantidos como saíram.

## Observações sobre a medição

O desvio dentro de uma fase é pequeno: a mediana do desvio padrão é 1,2% da média, e o maior caso chega a 10,6%. Entre fases separadas por alguns segundos aparece uma deriva de até 8%: numa rodada de teste, a Q09 medida de novo sem índices, logo depois do benchmark, passou de 13,0 para 13,6 ms, e o plano INDICE dela chegou a dar 0,92 sem usar índice algum. O INDICE é medido depois da fase sem índices, então essa deriva entra no speedup do Plano 2. O Plano 1 é menos afetado porque BASELINE e ALGEBRA de cada consulta rodam em sequência.

O banco inteiro ocupa 44 MB e cabe no `shared_buffers` de 128 MB. Depois da execução de aquecimento, as páginas que a consulta usa já estão no cache, então os números medem sobretudo processamento (junção, ordenação, agregação) e quase nada de E/S.

O estado das estatísticas pesa no baseline. Num banco recém-carregado, só com `ANALYZE`, o subplano da Q42 usou varredura sequencial e levou cerca de 205 ms; depois do `VACUUM ANALYZE` que o `02_executar.sql` faz no início, ele passa a usar a chave única `uq_inscricao_pessoa_edicao` com *skip scan* e cai para cerca de 66 ms. Os números acima são todos do estado após o `VACUUM ANALYZE`.

O JIT do PostgreSQL não está disponível nesta instalação (`pg_jit_available()` devolve falso), então não entrou em nenhum tempo, mesmo nas consultas com custo estimado acima de `jit_above_cost`.
