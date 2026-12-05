-- Q31 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q31.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: em vez de agregar pagamento e item por inscrição (~7.500 e ~8.100 grupos) e depois
-- somar por edição, cada tabela é agregada direto por edição (20 grupos) depois de juntar só com a
-- chave da inscrição. Edição e evento entram sobre 20 linhas, e a janela roda sobre elas.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       n.nr_inscricoes,
       CAST(COALESCE(pg.nr_pagamentos, 0) AS numeric) AS nr_pagamentos,
       COALESCE(dv.vl_devido, 0) AS vl_devido,
       COALESCE(pg.vl_bruto, 0) AS vl_receita_bruta,
       COALESCE(pg.vl_reembolso, 0) AS vl_reembolsado,
       COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0) AS vl_receita_liquida,
       CAST(100.0 * (COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0))
            / NULLIF(SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0))
                       OVER (PARTITION BY ed.ce_evento), 0) AS numeric(5,2)) AS pc_no_evento
FROM (SELECT ce_edicao,
             COUNT(*) AS nr_inscricoes
      FROM tbl_inscricao
      GROUP BY ce_edicao) n
LEFT JOIN (SELECT i.ce_edicao,
                  COUNT(*) AS nr_pagamentos,
                  SUM(p.vl_pagamento) AS vl_bruto,
                  SUM(COALESCE(p.vl_reembolso, 0)) AS vl_reembolso
           FROM tbl_pagamento p
           JOIN tbl_inscricao i ON i.cp_id_inscricao = p.ce_inscricao
           WHERE p.status_pagamento IN ('CONFIRMADO', 'ESTORNADO')
           GROUP BY i.ce_edicao) pg ON pg.ce_edicao = n.ce_edicao
LEFT JOIN (SELECT i.ce_edicao,
                  SUM(CASE WHEN it.tp_item = 'DESCONTO' THEN -it.vl_item ELSE it.vl_item END) AS vl_devido
           FROM tbl_item_financeiro it
           JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
           WHERE it.status_item = 'VALIDO'
           GROUP BY i.ce_edicao) dv ON dv.ce_edicao = n.ce_edicao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = n.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao;
