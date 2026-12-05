-- Q11 · Intermediária
-- Requisito(s): RF6, RE1
-- Pergunta: Quanto o preço muda de uma faixa para a seguinte, por categoria e modalidade?
-- Justificativa: mostra a tabela de preços por faixa (RF6) e o acréscimo a cada mudança de faixa, que é a base do valor congelado pelo RE1.
-- Tabelas: tbl_preco, tbl_categoria_inscricao, tbl_faixa_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       pr.tp_associacao,
       f.nm_faixa,
       f.dt_inicio_faixa,
       pr.vl_inscricao,
       pr.vl_inscricao - LAG(pr.vl_inscricao) OVER (PARTITION BY pr.ce_edicao, pr.nr_categoria, pr.tp_associacao
                                                    ORDER BY f.dt_inicio_faixa, f.nr_faixa) AS vl_variacao
FROM tbl_preco pr
JOIN tbl_categoria_inscricao c ON c.ce_edicao = pr.ce_edicao
                              AND c.nr_categoria = pr.nr_categoria
JOIN tbl_faixa_inscricao f ON f.ce_edicao = pr.ce_edicao
                          AND f.nr_faixa = pr.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = pr.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, pr.tp_associacao, f.dt_inicio_faixa, f.nr_faixa;
