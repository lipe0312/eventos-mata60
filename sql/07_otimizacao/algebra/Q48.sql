-- Q48 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q48.sql
-- Técnicas: projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: inscrição, pagamento e item são agregados por (edição, pessoa) antes de juntar a
-- pessoa; assim os dois COUNT(DISTINCT) por pessoa viram COUNT(*) e SUM de um indicador 0/1, sem
-- ordenar 9.000 linhas por texto. Edição e evento entram sobre os 20 grupos finais.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.ind_anonimizada,
       x.nr_pessoas,
       x.nr_inscricoes,
       x.nr_pagamentos_confirmados,
       x.vl_pago,
       x.nr_itens_validos,
       x.vl_devido,
       x.nr_anonimizadas_com_residuo
FROM (SELECT d.ce_edicao,
             p.ind_anonimizada,
             COUNT(*) AS nr_pessoas,
             CAST(SUM(d.nr_inscricoes) AS bigint) AS nr_inscricoes,
             SUM(d.nr_pagamentos) AS nr_pagamentos_confirmados,
             SUM(d.vl_pago) AS vl_pago,
             SUM(d.nr_itens) AS nr_itens_validos,
             SUM(d.vl_devido) AS vl_devido,
             CAST(SUM(CASE WHEN p.ind_anonimizada
                            AND (p.dt_nascimento IS NOT NULL OR p.uf_pessoa IS NOT NULL)
                           THEN 1 ELSE 0 END) AS bigint) AS nr_anonimizadas_com_residuo
      FROM (SELECT i.ce_edicao,
                   i.ce_pessoa,
                   COUNT(*) AS nr_inscricoes,
                   SUM(COALESCE(pg.nr_pagamentos, 0)) AS nr_pagamentos,
                   SUM(COALESCE(pg.vl_pago, 0)) AS vl_pago,
                   SUM(COALESCE(it.nr_itens, 0)) AS nr_itens,
                   SUM(COALESCE(it.vl_devido, 0)) AS vl_devido
            FROM tbl_inscricao i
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
            GROUP BY i.ce_edicao, i.ce_pessoa) d
      JOIN tbl_pessoa p ON p.cp_id_pessoa = d.ce_pessoa
      GROUP BY d.ce_edicao, p.ind_anonimizada) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.ind_anonimizada;
