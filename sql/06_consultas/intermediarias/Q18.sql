-- Q18 · Intermediária
-- Requisito(s): RF14
-- Pergunta: Quantos boletos e empenhos pendentes já venceram em cada edição, e qual o maior atraso?
-- Justificativa: o RF14 obriga data de vencimento para boleto e empenho; a consulta lista os pendentes vencidos que o financeiro precisa cobrar.
-- Tabelas: tbl_pagamento, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       pg.tp_pagamento,
       COUNT(*) AS nr_vencidos,
       SUM(pg.vl_pagamento) AS vl_vencido,
       MAX(CURRENT_DATE - pg.dt_vencimento) AS nr_dias_maior_atraso
FROM tbl_pagamento pg
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE pg.tp_pagamento IN ('BOLETO', 'EMPENHO')
  AND pg.status_pagamento = 'PENDENTE'
  AND pg.dt_vencimento < CURRENT_DATE
GROUP BY ev.sg_evento, ed.ano_edicao, pg.tp_pagamento
ORDER BY ev.sg_evento, ed.ano_edicao, pg.tp_pagamento;
