# P3 · Otimização de consultas

Vinte consultas de `sql/06_consultas` (10 intermediárias e 10 avançadas) medidas em três planos: o baseline (consulta original, sem alteração), o Plano 1 (reescrita por álgebra relacional) e o Plano 2 (consulta original com índices). Cada plano roda 20 vezes por consulta, depois de uma execução de aquecimento descartada, e é comparado ao baseline pelo speedup médio (média dos quocientes pareados) e seu desvio padrão. Tudo roda dentro do PostgreSQL, em SQL e PL/pgSQL, pelo psql ou pelo PSQL Tool do pgAdmin.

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
| `benchmark/02_executar.sql` | para cada consulta: BASELINE e ALGEBRA sem índices, cria os 14 índices, INDICE, remove os índices |
| `benchmark/03_resultados.sql` | média, desvio, mínimo, máximo, speedup pareado e razão das médias por consulta e plano, resumo geral e exportação |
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

Tempo aproximado num notebook (PostgreSQL 18.6, Homebrew, macOS): `main.sql` cerca de 7 s; `01_estrutura` e `99_equivalencia` menos de 1 s; `02_executar` cerca de 18 s (1.260 execuções, contando os aquecimentos, mais o `VACUUM ANALYZE` e as 20 criações e remoções dos índices); `03_resultados` menos de 1 s.

## Como a medição funciona

`benchmark.fn_medir(consulta, plano, sql, vezes)` executa a consulta uma vez para aquecer o cache e depois `vezes` vezes com `EXPLAIN (ANALYZE, FORMAT JSON)`, gravando em `benchmark.tbl_medicao` o campo `Execution Time` e o instante real de cada execução (`clock_timestamp()`). Esse tempo é medido pelo servidor e não inclui rede nem exibição. A instrumentação do EXPLAIN ANALYZE acrescenta pouco: na Q42, a consulta direta pelo psql e a medida pelo EXPLAIN diferiram em cerca de 3%.

A tabela e a função ficam no schema `benchmark`, separado do `eventos`. Assim as medições não entram no dicionário de dados nem nas conferências de metadado do projeto, os papéis de acesso não as enxergam e tudo sai com `DROP SCHEMA benchmark CASCADE`. O `01_estrutura.sql` faz exatamente isso no início, então pode ser executado de novo (inclusive depois de `03_resultados.sql`, cuja visão depende da tabela).

O `02_executar.sql` começa removendo índices que tenham sobrado e rodando um único `VACUUM ANALYZE`, que atualiza as estatísticas e o mapa de visibilidade. Depois percorre as 20 consultas e, para cada uma, roda em sequência os três tratamentos: BASELINE (20 execuções), ALGEBRA (20), criação dos 14 índices do Plano 2, INDICE (20) e remoção dos índices. Cada bloco tem o seu aquecimento descartado. Os três blocos de uma consulta acontecem dentro de cerca de um segundo, então a execução i do baseline e a execução i de cada plano são feitas no mesmo momento da máquina. Os scripts de índice não rodam `ANALYZE` (os índices são sobre colunas simples e não mudam as estatísticas da tabela), e os três tratamentos são planejados com as mesmas estatísticas. O INDICE usa o conjunto inteiro, e não só os índices da consulta, porque um índice criado para uma consulta pode entrar no plano de outra (a Q05 usa `ix_inscricao_preco`, criado para a Q50).

Os textos das consultas no script são cópia literal dos arquivos de `06_consultas` e de `algebra` (sem cabeçalho, sem `SET SCHEMA` e sem o ponto e vírgula final). Se uma consulta mudar, o trecho correspondente em `02_executar.sql` e em `99_equivalencia.sql` tem de ser atualizado junto.

O speedup de uma consulta num plano é a média dos 20 quocientes pareados, baseline_i ÷ plano_i, com o par formado pelo `nr_execucao` dentro da mesma consulta; o ± é o desvio padrão amostral desses 20 quocientes. A razão das médias (média do baseline ÷ média do plano) fica como coluna auxiliar. As fórmulas estão comentadas em `03_resultados.sql`.

## Técnicas do Plano 1

| Técnica | Onde foi usada |
|---------|----------------|
| seleção antecipada | Q02, Q05, Q09, Q16, Q20, Q26, Q28, Q30, Q31, Q32, Q38, Q40, Q42, Q43, Q44, Q50 |
| projeção antecipada | Q02, Q05, Q09, Q16, Q17, Q20, Q24, Q26, Q28, Q31, Q40, Q44, Q48, Q50 |
| reordenação de junções | as 20 |
| agregação antecipada (agregar pelas chaves antes de juntar as tabelas descritivas) | todas, exceto Q40 |
| subconsulta correlacionada por junção ou semijunção | Q32, Q38, Q42, Q43 |

A Q35 usa duas técnicas e as outras 19 usam três ou quatro; no conjunto são cinco técnicas diferentes. A conferência `99_equivalencia.sql` deu OK nas 20.

## Resultados (execução completa de 05/12/2026, PostgreSQL 18.6)

Tempos médios em ms, 20 execuções por plano. Speedup = média dos 20 quocientes pareados baseline_i ÷ plano_i, ± o desvio padrão desses quocientes. "Razão" é a média do baseline ÷ média do plano, só para conferência. A coluna "Usa" diz se o plano da consulta original com os índices usa pelo menos um deles (conferido com `EXPLAIN`; a lista por consulta está em `indices/README.md`).

| Q | Baseline (ms) | Plano 1 (ms) | Speedup Plano 1 | Razão P1 | Plano 2 (ms) | Speedup Plano 2 | Razão P2 | Usa |
|---|--------------:|-------------:|----------------:|---------:|-------------:|----------------:|---------:|:---:|
| Q02 | 9,34 | 3,33 | 2,81 ± 0,10 | 2,81 | 9,52 | 0,98 ± 0,01 | 0,98 | S |
| Q05 | 4,25 | 2,37 | 1,79 ± 0,03 | 1,79 | 3,79 | 1,12 ± 0,02 | 1,12 | S |
| Q09 | 12,27 | 3,39 | 3,62 ± 0,08 | 3,62 | 11,58 | 1,06 ± 0,06 | 1,06 | S |
| Q16 | 13,07 | 5,05 | 2,60 ± 0,18 | 2,59 | 13,36 | 0,99 ± 0,09 | 0,98 | S |
| Q17 | 11,02 | 3,56 | 3,10 ± 0,33 | 3,09 | 10,07 | 1,09 ± 0,10 | 1,09 | S |
| Q20 | 12,50 | 4,23 | 2,96 ± 0,02 | 2,96 | 12,15 | 1,03 ± 0,01 | 1,03 | S |
| Q24 | 7,66 | 3,17 | 2,42 ± 0,06 | 2,42 | 7,72 | 0,99 ± 0,02 | 0,99 | S |
| Q26 | 78,26 | 17,42 | 4,50 ± 0,37 | 4,49 | 77,43 | 1,01 ± 0,10 | 1,01 | S |
| Q28 | 21,89 | 10,86 | 2,02 ± 0,06 | 2,02 | 21,44 | 1,02 ± 0,02 | 1,02 | S |
| Q30 | 11,52 | 1,69 | 6,83 ± 0,18 | 6,83 | 11,07 | 1,06 ± 0,11 | 1,04 | S |
| Q31 | 10,04 | 5,53 | 1,81 ± 0,06 | 1,81 | 9,17 | 1,09 ± 0,03 | 1,09 | S |
| Q32 | 19,93 | 7,55 | 2,64 ± 0,05 | 2,64 | 14,08 | 1,42 ± 0,04 | 1,42 | S |
| Q35 | 5,05 | 3,15 | 1,60 ± 0,02 | 1,60 | 4,80 | 1,05 ± 0,03 | 1,05 | S |
| Q38 | 38,39 | 1,08 | 35,64 ± 0,44 | 35,64 | 0,57 | 69,16 ± 9,50 | 67,57 | S |
| Q40 | 11,70 | 9,63 | 1,22 ± 0,03 | 1,22 | 8,32 | 1,41 ± 0,04 | 1,41 | S |
| Q42 | 66,75 | 1,97 | 33,83 ± 2,42 | 33,84 | 4,02 | 16,65 ± 1,31 | 16,62 | S |
| Q43 | 27,01 | 0,95 | 28,61 ± 2,39 | 28,53 | 0,46 | 59,31 ± 4,33 | 59,21 | S |
| Q44 | 0,86 | 0,84 | 1,02 ± 0,06 | 1,02 | 0,58 | 1,50 ± 0,06 | 1,49 | S |
| Q48 | 17,36 | 12,77 | 1,36 ± 0,08 | 1,36 | 16,80 | 1,03 ± 0,03 | 1,03 | S |
| Q50 | 7,73 | 5,47 | 1,41 ± 0,05 | 1,41 | 7,28 | 1,07 ± 0,10 | 1,06 | S |

Resumo por plano (média e desvio dos 20 speedups pareados):

| Plano | Speedup médio | Desvio | Mínimo | Máximo | Speedup < 1 | Speedup ≥ 1,10 |
|-------|--------------:|-------:|-------:|-------:|------------:|---------------:|
| Plano 1 (álgebra) | 7,09 | 11,18 | 1,02 | 35,64 | 0 | 19 |
| Plano 2 (índices) | 8,20 | 19,54 | 0,98 | 69,16 | 3 | 7 |

Por categoria, o Plano 1 deu 3,26 ± 1,47 nas intermediárias e 10,92 ± 15,13 nas avançadas; o Plano 2 deu 1,04 ± 0,05 nas intermediárias e 15,37 ± 26,30 nas avançadas.

Em relação à rodada anterior, três consultas mudaram de texto por correção de lógica (Q35, Q38 e Q44; ver o histórico do repositório), e a Q44 deixou de ter a subconsulta correlacionada: o baseline caiu de 30 ms para 0,86 ms e os speedups dela caíram para 1,02 (Plano 1) e 1,50 (Plano 2). A Q38 ficou mais cara no baseline (de 22,8 para 38,4 ms), porque a subconsulta correlacionada também filtra a situação da inscrição. A ordem de medição também mudou (os três tratamentos de cada consulta em sequência, sem `ANALYZE` extra antes do Plano 2), e o speedup passou a ser a média dos quocientes pareados, e não a razão das médias. Nesta rodada as duas medidas quase coincidem: a maior diferença é na Q38 do Plano 2 (69,16 contra 67,57), onde a consulta leva 0,57 ms e poucas execuções mais rápidas puxam a média dos quocientes.

## Leitura dos resultados

A reescrita ganhou em 19 consultas e empatou na Q44 (1,02), que depois da correção já lê só os 117 estornos e não tem mais o que a álgebra transformar. Os maiores ganhos vêm da troca de subconsulta correlacionada por junção ou semijunção (Q38, Q42 e Q43, de 28 a 36 vezes). Nas consultas que agregam tabelas inteiras, o ganho de 1,4 a 7 vezes vem de agrupar pelas chaves inteiras antes de juntar evento, edição e categoria: o `COUNT(DISTINCT)` deixa de exigir a ordenação de milhares de linhas por texto. A seleção antecipada e a reordenação de junções, sozinhas, quase não mudam o tempo, porque o otimizador do PostgreSQL já empurra filtros e escolhe a ordem das junções.

Os índices dão ganho grande onde há acesso seletivo: nos subplanos correlacionados (Q38, Q42 e Q43, de 16,7 a 69 vezes) e, em menor grau, na seleção dos estornos da Q44 (1,50), na auditoria filtrada (Q40, 1,41) e nas subconsultas escalares da Q32 (1,42). Na Q38 e na Q43 o índice ganha da reescrita, porque o subplano passa a ler uma ou duas entradas por execução; na Q42 a semijunção por hash da reescrita é mais rápida que 660 buscas no índice.

Nas consultas que agregam tabelas inteiras, os índices de cobertura e os parciais são usados, mas só trocam a varredura sequencial de uma tabela larga (a inscrição tem 338 páginas) pela leitura de um índice estreito, ou entregam as linhas na ordem da edição. O speedup fica entre 0,98 e 1,12, porque o tempo dessas consultas está na ordenação e na agregação. Três consultas ficaram abaixo de 1 no Plano 2 (Q02 0,98; Q16 0,99; Q24 0,99). As três usam índice e perdem no máximo 2%, o que fica na faixa de variação entre blocos; não há no plano um passo que explique a perda. Os valores foram mantidos como saíram. Os candidatos que o otimizador recusou estão em `indices/README.md`, com o custo do caminho escolhido e o do caminho por índice.

## Observações sobre a medição

O desvio dentro de um bloco é pequeno: a mediana do desvio padrão é 2,3% da média. Os maiores casos são o INDICE da Q38 (18%: roda em cerca de 0,57 ms, entre 0,47 e 0,86 ms) e o INDICE da Q30 (17%: uma execução de 19,0 ms, enquanto as outras ficaram perto de 10,3 a 11 ms). Como os três tratamentos de cada consulta rodam em sequência, a deriva lenta da máquina, que na rodada anterior chegava a 8% entre fases separadas por alguns segundos, quase não entra no quociente pareado.

O banco inteiro ocupa 44 MB e cabe no `shared_buffers` de 128 MB. Depois da execução de aquecimento, as páginas que a consulta usa já estão no cache, então os números medem sobretudo processamento (junção, ordenação, agregação) e quase nada de E/S.

O estado das estatísticas pesa no baseline. Num banco recém-carregado, só com `ANALYZE`, o subplano da Q42 usou varredura sequencial e levou cerca de 205 ms; depois do `VACUUM ANALYZE` que o `02_executar.sql` faz no início, ele passa a usar a chave única `uq_inscricao_pessoa_edicao` com *skip scan* e cai para cerca de 67 ms. Os números acima são todos do estado após o `VACUUM ANALYZE`.

Versão do PostgreSQL. Os números são do PostgreSQL 18.6, e reproduzi-los exige o PostgreSQL 18: em outra versão os planos mudam. O *skip scan* que define o baseline da Q42 só existe a partir do 18. Num teste externo no PostgreSQL 16, o baseline da Q42 ficou em cerca de 445 ms, a reescrita da Q48 deu speedup 0,95, e o resumo ficou em 9,08 ± 15,63 no Plano 1 e 18,86 ± 37,51 no Plano 2.

O JIT do PostgreSQL não está disponível nesta instalação (`pg_jit_available()` devolve falso), então não entrou em nenhum tempo, mesmo nas consultas com custo estimado acima de `jit_above_cost`.
