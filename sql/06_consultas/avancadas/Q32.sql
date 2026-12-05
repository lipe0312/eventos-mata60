-- Q32 · Avançada
-- Requisito(s): RF9, RF12, RF13
-- Pergunta: Quantas inscrições têm situação incoerente com o saldo (quitada sem pagar, ou aguardando pagamento já pago), por edição e situação?
-- Justificativa: o RF13 só quita a inscrição com pagamento confirmado, o RF12 define o devido pelos itens e o RF9 controla a situação; a consulta acha onde os três não batem.
-- Tabelas: tbl_inscricao, tbl_item_financeiro, tbl_pagamento, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       s.status_inscricao,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN s.status_inscricao IN ('PAGA', 'CONCLUIDA')
                 AND s.vl_pago < s.vl_devido THEN 1 ELSE 0 END) AS nr_quitada_sem_pagamento,
       SUM(CASE WHEN s.status_inscricao = 'AGUARDANDO_PAGAMENTO'
                 AND s.vl_devido > 0 AND s.vl_pago >= s.vl_devido THEN 1 ELSE 0 END) AS nr_aguardando_ja_paga
FROM (SELECT i.cp_id_inscricao,
             i.ce_edicao,
             i.status_inscricao,
             COALESCE((SELECT SUM(CASE WHEN it.tp_item = 'DESCONTO' THEN -it.vl_item ELSE it.vl_item END)
                       FROM tbl_item_financeiro it
                       WHERE it.ce_inscricao = i.cp_id_inscricao
                         AND it.status_item = 'VALIDO'), 0) AS vl_devido,
             COALESCE((SELECT SUM(pg.vl_pagamento)
                       FROM tbl_pagamento pg
                       WHERE pg.ce_inscricao = i.cp_id_inscricao
                         AND pg.status_pagamento = 'CONFIRMADO'), 0) AS vl_pago
      FROM tbl_inscricao i
      WHERE i.status_inscricao IN ('PAGA', 'CONCLUIDA', 'AGUARDANDO_PAGAMENTO')) s
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = s.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, s.status_inscricao
ORDER BY ev.sg_evento, ed.ano_edicao, s.status_inscricao;
