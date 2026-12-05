-- Q17 · Intermediária
-- Requisito(s): RF13, RF14
-- Pergunta: Quantas tentativas, confirmações e recusas há por forma de pagamento e edição?
-- Justificativa: o RF13 admite várias tentativas de pagamento por inscrição e o RF14 define as formas; a consulta mede o sucesso de cada forma.
-- Tabelas: tbl_pagamento, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       pg.tp_pagamento,
       COUNT(*) AS nr_tentativas,
       SUM(CASE WHEN pg.status_pagamento = 'CONFIRMADO' THEN 1 ELSE 0 END) AS nr_confirmados,
       SUM(CASE WHEN pg.status_pagamento = 'RECUSADO' THEN 1 ELSE 0 END) AS nr_recusados,
       COUNT(DISTINCT pg.ce_inscricao) AS nr_inscricoes,
       CAST(1.0 * COUNT(*) / COUNT(DISTINCT pg.ce_inscricao) AS numeric(6,2)) AS nr_tentativas_por_inscricao
FROM tbl_pagamento pg
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, pg.tp_pagamento
ORDER BY ev.sg_evento, ed.ano_edicao, pg.tp_pagamento;
