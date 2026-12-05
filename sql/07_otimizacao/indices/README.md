# Plano 2 · índices

`01_criar_indices.sql` cria 14 índices e `02_remover_indices.sql` remove todos. Cada índice tem um comentário com a consulta que o justifica e o que muda no plano. Todas as 20 consultas usam pelo menos um deles; a tabela abaixo foi conferida com `EXPLAIN` da consulta original com os índices criados.

| Consulta | Índices no plano |
|----------|------------------|
| Q02, Q20, Q28 | ix_inscricao_ativa_edicao |
| Q05 | ix_pagamento_confirmado, ix_inscricao_preco |
| Q09 | ix_inscricao_ativa_edicao |
| Q16, Q17, Q24 | ix_inscricao_edicao_chave |
| Q26 | ix_auditoria_tabela_operacao, ix_inscricao_edicao_chave |
| Q30 | ix_item_financeiro_substituido, ix_inscricao_preco |
| Q31 | ix_inscricao_edicao_chave, ix_pagamento_receita |
| Q32 | ix_item_financeiro_valido, ix_pagamento_confirmado, ix_inscricao_ativa_edicao |
| Q35 | ix_inscricao_atividade_confirmada |
| Q38 | ix_inscricao_beneficio |
| Q40 | ix_auditoria_tabela_operacao |
| Q42 | ix_inscricao_pessoa_edicao |
| Q43 | ix_inscricao_atividade_vaga |
| Q44 | ix_pagamento_estornado |
| Q48 | ix_pagamento_confirmado |
| Q50 | ix_inscricao_preco, ix_item_financeiro_inscricao |

O conjunto é global: um índice criado para uma consulta também pode entrar no plano de outra (por exemplo, `ix_inscricao_edicao_chave` aparece na Q26, e `ix_inscricao_preco`, criado para a Q50, aparece na Q05 e na Q30). Por isso o plano INDICE de cada consulta mede a consulta original com os 14 índices presentes: o `02_executar.sql` cria o conjunto inteiro antes do bloco INDICE de cada consulta e o remove logo depois.

Os scripts de índice não rodam `ANALYZE`. Os 14 índices são sobre colunas simples, sem expressão, e as estatísticas que o otimizador usa são as das colunas da tabela, que não mudam com a criação ou a remoção de um índice. O benchmark faz um único `VACUUM ANALYZE` no início, e os três tratamentos são planejados com as mesmas estatísticas.

A Q44 foi corrigida depois da primeira rodada: em vez de ficar só com o último estorno de cada inscrição (um `MAX` correlacionado), ela audita cada pagamento estornado. O índice `ix_pagamento_estornado` passou de `(ce_inscricao, cp_id_pagamento)`, que servia ao `MAX`, para `(ce_inscricao)`, com o mesmo predicado parcial: a seleção dos 117 estornos vira Bitmap Index Scan no lugar da varredura sequencial das 205 páginas do pagamento. Uma versão de cobertura, com `INCLUDE (vl_pagamento, vl_reembolso, dt_reembolso)`, dava Index Only Scan e o mesmo tempo (cerca de 0,57 ms contra 0,86 ms sem índice, média de 30 execuções), e ficou a versão mais simples.

## Candidatos testados e descartados

Para as dez consultas que agregam tabelas inteiras (Q02, Q05, Q09, Q16, Q17, Q20, Q24, Q28, Q31, Q50) testamos mais índices de cobertura do que os que ficaram. Os cinco abaixo foram criados, o banco foi analisado e o otimizador continuou com a varredura sequencial. Como cada uma dessas consultas já usa outro índice do conjunto, eles não entraram no Plano 2.

| Consulta | Candidato | Tabela (páginas, linhas) | Fração lida | Seq Scan escolhido: custo, tempo do nó | Index Only Scan forçado: custo, tempo do nó |
|----------|-----------|--------------------------|------------:|----------------------------------------|---------------------------------------------|
| Q02, Q20 | `tbl_vinculo_institucional (ce_pessoa, dt_inicio_vinculo, dt_fim_vinculo) INCLUDE (ce_instituicao, tp_vinculo)` | 50 páginas, 6.600 | 100% | 116,00; 0,36 ms | 315,28; 0,60 ms |
| Q09, Q28 | `tbl_pessoa (cp_id_pessoa) INCLUDE (uf_pessoa, pais_pessoa, dt_nascimento)` | 144 páginas, 6.000 | 100% | 204,00; 0,30 ms | 218,28; 0,27 ms |
| Q17 | `tbl_pagamento (ce_inscricao) INCLUDE (tp_pagamento, status_pagamento)` | 205 páginas, 8.723 | 100% | 292,23; 0,22 ms | 347,13; 0,37 ms |
| Q24 | `tbl_resposta_termo (ce_inscricao) INCLUDE (ce_termo, ind_aceite)` | 133 páginas, 18.000 | 100% | 313,00; 0,39 ms | 634,29; 0,74 ms |
| Q16 | `tbl_item_financeiro (ce_inscricao, tp_item) INCLUDE (vl_item) WHERE status_item = 'VALIDO'` | 130 páginas, 12.268 | 91% (11.124) | 283,35; 0,51 ms | 395,15; 0,43 ms |

Em todos os casos a consulta lê a tabela inteira ou quase inteira (de 91% a 100% das linhas), e a tabela já é pequena e estreita. Uma varredura sequencial lê as páginas em ordem, enquanto a varredura de índice percorre as folhas da árvore e consulta o mapa de visibilidade. O custo estimado do índice saiu maior em todos os casos, e o tempo medido do nó confirma: as diferenças ficam abaixo de 0,4 ms, ora a favor de um, ora do outro, em consultas que levam de 8 a 16 ms. O tempo está na ordenação e na agregação, não nessa leitura.

A coluna "forçado" vem de um teste à parte, feito numa transação desfeita com ROLLBACK e com `SET LOCAL enable_seqscan = off`, só para obter o custo e o tempo do caminho por índice. Esse ajuste não aparece no benchmark: o Plano 2 mede sempre a consulta original com as configurações padrão.

Uma variante de `ix_inscricao_ativa_edicao` com a chave começando por `ce_pessoa` (`(ce_pessoa, ce_edicao, nr_categoria) INCLUDE (cp_id_inscricao, dt_inscricao)`, mesmo predicado) também era usada nas Q02, Q09, Q20 e Q28, mas a Q02 passou de 10,0 ms para 12,8 ms (speedup 0,79). Nesse caso o índice entrega as inscrições ordenadas por pessoa, e a ordenação seguinte, por sigla do evento e ano, recebe as linhas embaralhadas. Com a chave começando por (ce_edicao, nr_categoria), as linhas chegam agrupadas por edição, e numa medição de teste as quatro consultas ganharam de 7% a 8%. Ficou essa versão.
