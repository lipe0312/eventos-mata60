-- Q48 · Avançada
-- Requisito(s): RF30, RE8
-- Pergunta: Quanto histórico financeiro há por edição, separando as pessoas anonimizadas das demais, e alguma anonimizada guarda dado pessoal residual?
-- Justificativa: o RE8 anonimiza a pessoa sem perder os dados financeiros e o RF30 limita os dados pessoais guardados; a consulta mostra pagamentos e itens preservados nos dois grupos. A carga sintética não tem pessoa anonimizada, por isso o grupo das anonimizadas sai zerado; a consulta já atende o caso quando ele ocorrer.
-- Tabelas: tbl_pessoa, tbl_inscricao, tbl_pagamento, tbl_item_financeiro, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       p.ind_anonimizada,
       COUNT(DISTINCT p.cp_id_pessoa) AS nr_pessoas,
       COUNT(*) AS nr_inscricoes,
       SUM(COALESCE(pg.nr_pagamentos, 0)) AS nr_pagamentos_confirmados,
       SUM(COALESCE(pg.vl_pago, 0)) AS vl_pago,
       SUM(COALESCE(it.nr_itens, 0)) AS nr_itens_validos,
       SUM(COALESCE(it.vl_devido, 0)) AS vl_devido,
       COUNT(DISTINCT CASE WHEN p.ind_anonimizada
                            AND (p.dt_nascimento IS NOT NULL OR p.uf_pessoa IS NOT NULL)
                           THEN p.cp_id_pessoa END) AS nr_anonimizadas_com_residuo
FROM tbl_pessoa p
JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT ce_inscricao, COUNT(*) AS nr_pagamentos, SUM(vl_pagamento) AS vl_pago
           FROM tbl_pagamento
           WHERE status_pagamento = 'CONFIRMADO'
           GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
LEFT JOIN (SELECT ce_inscricao,
                  COUNT(*) AS nr_itens,
                  SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
           FROM tbl_item_financeiro
           WHERE status_item = 'VALIDO'
           GROUP BY ce_inscricao) it ON it.ce_inscricao = i.cp_id_inscricao
GROUP BY ev.sg_evento, ed.ano_edicao, p.ind_anonimizada
ORDER BY ev.sg_evento, ed.ano_edicao, p.ind_anonimizada;
