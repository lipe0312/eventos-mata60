-- Q19 · Intermediária
-- Requisito(s): RF15, RE15
-- Pergunta: Quantos estornos e quanto foi reembolsado por edição, comparado ao percentual da política?
-- Justificativa: o RF15 define a política de reembolso da edição e o RE15 registra o reembolso no próprio pagamento; a consulta põe os dois lado a lado.
-- Tabelas: tbl_pagamento, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       ed.pc_reembolso AS pc_politica,
       COUNT(*) AS nr_estornos,
       SUM(pg.vl_pagamento) AS vl_estornado,
       SUM(COALESCE(pg.vl_reembolso, 0)) AS vl_reembolsado,
       CAST(100.0 * SUM(COALESCE(pg.vl_reembolso, 0)) / SUM(pg.vl_pagamento) AS numeric(5,2)) AS pc_reembolsado
FROM tbl_pagamento pg
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE pg.status_pagamento = 'ESTORNADO'
GROUP BY ev.sg_evento, ed.ano_edicao, ed.pc_reembolso
ORDER BY ev.sg_evento, ed.ano_edicao;
