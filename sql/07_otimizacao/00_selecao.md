# Seleção das 20 consultas para otimização

Das 50 consultas de `sql/06_consultas`, foram escolhidas 10 intermediárias e 10 avançadas. O enunciado aceita três critérios: requisito nuclear (inscrição, financeiro e certificação), mais requisitos atendidos e maior custo no EXPLAIN ANALYZE. Para medir o custo, as 50 consultas foram executadas 5 vezes cada com `benchmark.fn_medir` (triagem); depois, as 20 escolhidas foram detalhadas com `EXPLAIN (ANALYZE, BUFFERS)`.

## Proposta inicial e trocas

A proposta do planejamento tinha Q01, Q02, Q03, Q04, Q05, Q16, Q20, Q24, Q26 e Q30 (intermediárias) e Q31, Q32, Q33, Q34, Q35, Q40, Q41, Q44, Q46 e Q50 (avançadas). A triagem mostrou que sete delas rodam em menos de 5,5 ms, o que deixa pouco para otimizar e torna o speedup sensível ao ruído da medição. Foram trocadas por consultas mais caras que também atendem requisitos do núcleo:

| Sai | Tempo (ms) | Entra | Tempo (ms) | Motivo |
|-----|-----------:|-------|-----------:|--------|
| Q01 | 3,2 | Q09 | 13,9 | RF26 nas duas; a Q09 junta pessoa e conta participantes distintos |
| Q03 | 4,1 | Q17 | 10,8 | a Q17 cobre RF13 e RF14 (financeiro) com dois COUNT(DISTINCT) |
| Q04 | 2,6 | Q28 | 22,3 | RF26 nas duas; a Q28 é a segunda intermediária mais cara |
| Q33 | 3,3 | Q42 | 66,9 | a Q42 tem o maior custo estimado das 50 (4,1 milhões) |
| Q34 | 0,5 | Q43 | 26,0 | subconsulta correlacionada que lê 567 mil linhas |
| Q46 | 2,7 | Q38 | 22,2 | duas subconsultas correlacionadas, 729 mil linhas lidas |
| Q41 | 5,1 | Q48 | 18,8 | 6 tabelas e dois COUNT(DISTINCT); RF30 |

Ficaram da proposta, mesmo abaixo de 6 ms, a Q05 (receita confirmada, núcleo financeiro) e a Q35 (aptidão a certificado, 4 requisitos, núcleo de certificação). As avançadas que não entraram ficam todas abaixo de 7 ms (Q49 6,6; Q39 6,4; Q41 5,1; Q36 4,9; Q47 4,2; Q33 3,3; Q46 2,7; Q37 1,3; Q45 0,5; Q34 0,5), assim como as intermediárias (Q23 4,7; Q03 4,1; Q12 3,6; Q07 3,5; Q01 3,2; Q04 2,6 e as demais abaixo de 2,5).

## As 20 escolhidas

Legenda das colunas de complexidade: **Tab.** tabelas distintas; **Jun.** junções; **Agr.** blocos com GROUP BY e quantos COUNT(DISTINCT); **Subc.** subconsultas (derivadas no FROM ou correlacionadas); **Jan.** funções de janela; **Linhas** linhas lidas pelas varreduras de tabela e índice, somando todas as repetições dos subplanos; **Páginas** blocos de 8 kB acessados (buffers); **Custo** custo total estimado pelo otimizador; **Tempo** média das 20 execuções do baseline na rodada final do benchmark (`benchmark/resultados.csv`). Linhas, páginas e custo vêm de `EXPLAIN (ANALYZE, BUFFERS)` com o banco carregado por `sql/main.sql` após `VACUUM ANALYZE`, sem os índices do Plano 2, no mesmo estado em que o baseline é medido.

| Q | Categoria | Requisitos | Critério da escolha | Tab. | Jun. | Agr. | Subc. | Jan. | Linhas | Páginas | Custo | Tempo (ms) |
|---|-----------|------------|---------------------|-----:|-----:|------|-------|-----:|-------:|--------:|------:|-----------:|
| Q02 | Intermediária | RF26, RF16 | nuclear (RF26) e custo: junção por intervalo de datas entre vínculo (6.600) e inscrição (9.000) | 5 | 4 | 1 GB, 1 CD | 0 | 0 | 15.670 | 391 | 1.135 | 9,3 |
| Q05 | Intermediária | RF26, RF14 | nuclear financeiro: receita confirmada por categoria e forma de pagamento | 5 | 4 | 1 GB | 0 | 0 | 17.833 | 546 | 1.138 | 4,2 |
| Q09 | Intermediária | RF26, RE13 | nuclear (RF26) e custo: ordena 8.110 linhas por texto para o COUNT(DISTINCT) | 5 | 4 | 1 GB, 1 CD | 0 | 0 | 15.110 | 485 | 1.538 | 12,3 |
| Q16 | Intermediária | RF12 | nuclear financeiro e custo: item financeiro (12.268), ordena 11.124 linhas | 4 | 3 | 1 GB, 1 CD | 0 | 0 | 21.298 | 470 | 1.932 | 13,1 |
| Q17 | Intermediária | RF13, RF14 | nuclear financeiro, 2 requisitos, custo: ordena 8.723 pagamentos | 4 | 3 | 1 GB, 2 CD | 0 | 0 | 17.753 | 545 | 1.709 | 11,0 |
| Q20 | Intermediária | RF16, RE14 | custo: mesma junção por intervalo da Q02 com a categoria pela chave composta | 5 | 4 | 1 GB, 1 CD | 0 | 0 | 15.710 | 391 | 1.125 | 12,5 |
| Q24 | Intermediária | RF23 | custo: resposta ao termo (18.000), a maior tabela depois da auditoria | 5 | 4 | 1 GB | 0 | 0 | 27.034 | 474 | 1.356 | 7,7 |
| Q26 | Intermediária | RF25, RF9 | maior custo entre as intermediárias: auditoria (68.104) e ordenação de 37.553 linhas | 4 | 3 | 1 GB, 1 CD | 0 | 0 | 77.134 | 2.144 | 9.164 | 78,3 |
| Q28 | Intermediária | RF3, RF26 | nuclear (RF26) e custo: cálculo de idade por linha e COUNT(DISTINCT) | 4 | 3 | 1 GB, 1 CD | 1 derivada | 0 | 15.030 | 484 | 4.519 | 21,9 |
| Q30 | Intermediária | RE5, RF27 | nuclear financeiro (RF27, troca de categoria), duas junções externas | 5 | 4 | 1 GB, 2 CD | 0 | 0 | 21.378 | 471 | 1.657 | 11,5 |
| Q31 | Avançada | RF26, RF13, RE15 | nuclear (RF26), 3 requisitos, duas tabelas grandes pré-agregadas | 5 | 4 | 3 GB | 2 derivadas | 1 | 30.021 | 675 | 2.114 | 10,0 |
| Q32 | Avançada | RF9, RF12, RF13 | nuclear, 3 requisitos, custo estimado de 327 mil: 5 subplanos por inscrição | 5 | 2 | 1 GB | 1 derivada, 2 correlacionadas | 0 | 27.819 | 50.537 | 326.682 | 19,9 |
| Q35 | Avançada | RF26, RF20, RF21, RF22 | nuclear certificação e 4 requisitos | 4 | 3 | 2 GB | 1 derivada | 0 | 13.539 | 448 | 1.690 | 5,0 |
| Q38 | Avançada | RF17, RE6 | custo: duas subconsultas correlacionadas iguais, 729 mil linhas lidas | 5 | 4 | 1 GB | 2 correlacionadas | 0 | 729.074 | 27.393 | 268.482 | 38,4 |
| Q40 | Avançada | RF25, RF9 | custo: auditoria (68.104) agregada e ranqueada por janela | 5 | 4 | 1 GB | 2 derivadas | 1 | 77.214 | 2.145 | 5.257 | 11,7 |
| Q42 | Avançada | RE2, RE11 | maior custo estimado das 50 (4,1 milhões): EXISTS correlacionado por inscrição expirada | 4 | 3 | 1 GB | 1 correlacionada | 0 | 9.750* | 60.402 | 4.127.331 | 66,8 |
| Q43 | Avançada | RE4, RF11 | custo: EXISTS correlacionado que varre as seleções 262 vezes | 4 | 3 | 1 GB | 1 correlacionada | 0 | 566.827 | 18.487 | 3.604 | 27,0 |
| Q44 | Avançada | RF15, RE15 | nuclear financeiro: audita cada pagamento estornado contra a política de reembolso da edição (ver nota) | 4 | 3 | 1 GB | 1 derivada | 0 | 17.753 | 554 | 816 | 0,9 |
| Q48 | Avançada | RF30, RE8 | custo: 6 tabelas, dois COUNT(DISTINCT), ordena 9.000 linhas por texto | 6 | 5 | 3 GB, 2 CD | 2 derivadas | 0 | 36.021 | 819 | 3.016 | 17,4 |
| Q50 | Avançada | RE1, RF27, RF6 | 3 requisitos; junção pela FK composta de 4 colunas inscrição → preço | 6 | 5 | 2 GB | 1 derivada | 0 | 22.318 | 479 | 1.415 | 7,7 |

GB = bloco com GROUP BY; CD = COUNT(DISTINCT).

\* Na Q42 o subplano usa a chave única `uq_inscricao_pessoa_edicao` (cp_id_inscricao, ce_pessoa, ce_edicao) com *skip scan* do PostgreSQL 18: ele percorre o índice inteiro a cada uma das 660 execuções, mas devolve 0 ou 1 linha. Por isso a contagem de linhas fica baixa e o custo aparece nas 60 mil páginas acessadas. Esse plano só existe no PostgreSQL 18; em versões anteriores, sem *skip scan*, o subplano é outro e o tempo do baseline muda (ver `README.md`).

Nota sobre a Q44. Ela entrou pelo custo do `MAX` correlacionado que escolhia o último estorno de cada inscrição (643 mil linhas lidas, 30 ms). A revisão mostrou que esse `MAX` era um defeito: o cancelamento estorna todos os pagamentos confirmados da inscrição, e a auditoria tem de olhar cada um. Na forma corrigida a consulta lê só os 117 estornos e roda em menos de 1 ms. Ela foi mantida no conjunto por ser do núcleo financeiro e por já ter reescrita e índice próprios; os números acima são da forma corrigida.

A Q35 e a Q38 também foram corrigidas depois da seleção (a Q35 passou a usar o predicado de aptidão da emissão do certificado; a Q38 deixou de contar inscrições canceladas e expiradas, o que torna a subconsulta correlacionada mais cara: de 22,8 para 38,4 ms).

## Onde está o custo do baseline

Os planos do baseline mostram dois padrões:

1. **Subconsulta correlacionada executada por linha** (Q32, Q38, Q42, Q43; a Q44 também, antes da correção descrita acima). O otimizador não transforma em junção um EXISTS dentro de CASE, nem uma subconsulta escalar no SELECT, e executa um subplano por linha externa, cada um com varredura sequencial ou de índice inteiro. Aqui as duas técnicas atuam: a reescrita transforma o subplano em junção ou semijunção, e o índice transforma a varredura do subplano em acesso direto.
2. **Ordenação de milhares de linhas por texto** (Q02, Q09, Q16, Q17, Q20, Q26, Q28, Q30, Q35, Q48). O `GROUP BY` com `COUNT(DISTINCT)` ou chaves textuais (sigla do evento, nome da categoria) leva a `Sort` + `GroupAggregate` sobre todas as linhas da junção, e a comparação de texto na collation `en_US.UTF-8` domina o tempo (na Q26, o nó Sort responde por cerca de 60% do tempo do plano). Agregar antes pelas chaves inteiras e juntar as tabelas descritivas só no fim resolve. Aqui o índice ajuda pouco: como a consulta lê a tabela inteira, o máximo que ele faz é trocar a varredura sequencial de uma tabela larga por um índice estreito de cobertura, e o speedup medido ficou entre 0,98 e 1,09 (ver `indices/README.md`).
