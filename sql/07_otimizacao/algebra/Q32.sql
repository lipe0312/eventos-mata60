-- Q32 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q32.sql
-- Técnicas: subconsulta correlacionada por junção; agregação antecipada; seleção antecipada; reordenação de junções
-- Explicação: as subconsultas escalares de saldo (executadas por inscrição e repetidas em cada CASE)
-- viram duas tabelas derivadas agregadas uma vez por inscrição e unidas por junção externa. A contagem
-- é feita por edição e situação antes de juntar edição e evento.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       s.status_inscricao,
       s.nr_inscricoes,
       s.nr_quitada_sem_pagamento,
       s.nr_aguardando_ja_paga
FROM (SELECT i.ce_edicao,
             i.status_inscricao,
             COUNT(*) AS nr_inscricoes,
             SUM(CASE WHEN i.status_inscricao IN ('PAGA', 'CONCLUIDA')
                       AND COALESCE(pg.vl_pago, 0) < COALESCE(dv.vl_devido, 0) THEN 1 ELSE 0 END) AS nr_quitada_sem_pagamento,
             SUM(CASE WHEN i.status_inscricao = 'AGUARDANDO_PAGAMENTO'
                       AND COALESCE(dv.vl_devido, 0) > 0
                       AND COALESCE(pg.vl_pago, 0) >= COALESCE(dv.vl_devido, 0) THEN 1 ELSE 0 END) AS nr_aguardando_ja_paga
      FROM tbl_inscricao i
      LEFT JOIN (SELECT ce_inscricao,
                        SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
                 FROM tbl_item_financeiro
                 WHERE status_item = 'VALIDO'
                 GROUP BY ce_inscricao) dv ON dv.ce_inscricao = i.cp_id_inscricao
      LEFT JOIN (SELECT ce_inscricao,
                        SUM(vl_pagamento) AS vl_pago
                 FROM tbl_pagamento
                 WHERE status_pagamento = 'CONFIRMADO'
                 GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
      WHERE i.status_inscricao IN ('PAGA', 'CONCLUIDA', 'AGUARDANDO_PAGAMENTO')
      GROUP BY i.ce_edicao, i.status_inscricao) s
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = s.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, s.status_inscricao;
