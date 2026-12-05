-- Q44 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q44.sql
-- Técnicas: subconsulta correlacionada por junção; seleção antecipada; reordenação de junções
-- Explicação: o "último estorno da inscrição" deixa de ser um MAX correlacionado no WHERE (que fazia
-- o otimizador estimar 1 linha e escolher laço aninhado com varredura da inscrição) e vira uma tabela
-- derivada agrupada por inscrição, unida pela chave do pagamento. O evento entra depois do agrupamento.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       x.ano_edicao,
       x.pc_reembolso,
       x.nr_dias_limite_reembolso,
       x.situacao,
       x.nr_estornos,
       x.vl_reembolsado,
       x.vl_esperado,
       x.vl_diferenca
FROM (SELECT y.ce_evento,
             y.ano_edicao,
             y.pc_reembolso,
             y.nr_dias_limite_reembolso,
             CASE
                 WHEN y.vl_reembolso = y.vl_esperado THEN 'CONFORME'
                 WHEN y.vl_reembolso > y.vl_esperado THEN 'ACIMA_DA_POLITICA'
                 ELSE 'ABAIXO_DA_POLITICA'
             END AS situacao,
             COUNT(*) AS nr_estornos,
             SUM(y.vl_reembolso) AS vl_reembolsado,
             SUM(y.vl_esperado) AS vl_esperado,
             SUM(y.vl_reembolso - y.vl_esperado) AS vl_diferenca
      FROM (SELECT ed.ce_evento,
                   ed.ano_edicao,
                   ed.pc_reembolso,
                   ed.nr_dias_limite_reembolso,
                   COALESCE(pg.vl_reembolso, 0) AS vl_reembolso,
                   CASE
                       WHEN COALESCE(i.dt_cancelamento, pg.dt_reembolso)
                            <= ed.dt_inicio_evento - ed.nr_dias_limite_reembolso * INTERVAL '1' DAY
                       THEN CAST(pg.vl_pagamento * ed.pc_reembolso / 100 AS numeric(10,2))
                       ELSE 0
                   END AS vl_esperado
            FROM (SELECT ce_inscricao,
                         MAX(cp_id_pagamento) AS cp_id_pagamento
                  FROM tbl_pagamento
                  WHERE status_pagamento = 'ESTORNADO'
                  GROUP BY ce_inscricao) u
            JOIN tbl_pagamento pg ON pg.cp_id_pagamento = u.cp_id_pagamento
            JOIN tbl_inscricao i ON i.cp_id_inscricao = u.ce_inscricao
            JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao) y
      GROUP BY y.ce_evento,
               y.ano_edicao,
               y.pc_reembolso,
               y.nr_dias_limite_reembolso,
               CASE
                   WHEN y.vl_reembolso = y.vl_esperado THEN 'CONFORME'
                   WHEN y.vl_reembolso > y.vl_esperado THEN 'ACIMA_DA_POLITICA'
                   ELSE 'ABAIXO_DA_POLITICA'
               END) x
JOIN tbl_evento ev ON ev.cp_id_evento = x.ce_evento
ORDER BY ev.sg_evento, x.ano_edicao, x.situacao;
