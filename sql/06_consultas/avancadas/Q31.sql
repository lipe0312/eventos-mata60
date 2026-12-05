-- Q31 · Avançada
-- Requisito(s): RF26, RF13, RE15
-- Pergunta: Qual a receita bruta e líquida de cada edição, frente ao valor devido, e sua participação na receita líquida do evento?
-- Justificativa: é o relatório iv do RF26; a receita bruta soma os pagamentos confirmados ou estornados (RF13), a líquida desconta o reembolso (RE15) e o devido vem dos itens válidos.
-- Tabelas: tbl_pagamento, tbl_inscricao, tbl_item_financeiro, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       COUNT(i.cp_id_inscricao) AS nr_inscricoes,
       SUM(COALESCE(pg.nr_pagamentos, 0)) AS nr_pagamentos,
       SUM(COALESCE(dv.vl_devido, 0)) AS vl_devido,
       SUM(COALESCE(pg.vl_bruto, 0)) AS vl_receita_bruta,
       SUM(COALESCE(pg.vl_reembolso, 0)) AS vl_reembolsado,
       SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0)) AS vl_receita_liquida,
       CAST(100.0 * SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0))
            / NULLIF(SUM(SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0)))
                       OVER (PARTITION BY ev.cp_id_evento), 0) AS numeric(5,2)) AS pc_no_evento
FROM tbl_inscricao i
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT ce_inscricao,
                  COUNT(*) AS nr_pagamentos,
                  SUM(vl_pagamento) AS vl_bruto,
                  SUM(COALESCE(vl_reembolso, 0)) AS vl_reembolso
           FROM tbl_pagamento
           WHERE status_pagamento IN ('CONFIRMADO', 'ESTORNADO')
           GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
LEFT JOIN (SELECT ce_inscricao,
                  SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
           FROM tbl_item_financeiro
           WHERE status_item = 'VALIDO'
           GROUP BY ce_inscricao) dv ON dv.ce_inscricao = i.cp_id_inscricao
GROUP BY ev.cp_id_evento, ev.sg_evento, ed.cp_id_edicao, ed.ano_edicao
ORDER BY ev.sg_evento, ed.ano_edicao;
