-- Q05 · Intermediária
-- Requisito(s): RF26, RF14
-- Pergunta: Qual a receita confirmada por categoria e forma de pagamento em cada edição?
-- Justificativa: é o relatório v do RF26 e separa a receita pelas formas de pagamento previstas no RF14.
-- Tabelas: tbl_pagamento, tbl_inscricao, tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       pg.tp_pagamento,
       COUNT(*) AS nr_pagamentos,
       SUM(pg.vl_pagamento) AS vl_receita
FROM tbl_pagamento pg
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE pg.status_pagamento = 'CONFIRMADO'
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria, pg.tp_pagamento
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, pg.tp_pagamento;
