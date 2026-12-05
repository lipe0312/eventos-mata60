-- Q44 · Avançada
-- Requisito(s): RF15, RE15
-- Pergunta: Os reembolsos respeitam o percentual e o prazo da política de reembolso da edição?
-- Justificativa: o RF15 define percentual e prazo de reembolso por edição e o RE15 registra o valor devolvido; a consulta compara o devolvido com o que a política manda devolver.
-- Tabelas: tbl_pagamento, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT x.sg_evento,
       x.ano_edicao,
       x.pc_reembolso,
       x.nr_dias_limite_reembolso,
       CASE
           WHEN x.vl_reembolso = x.vl_esperado THEN 'CONFORME'
           WHEN x.vl_reembolso > x.vl_esperado THEN 'ACIMA_DA_POLITICA'
           ELSE 'ABAIXO_DA_POLITICA'
       END AS situacao,
       COUNT(*) AS nr_estornos,
       SUM(x.vl_reembolso) AS vl_reembolsado,
       SUM(x.vl_esperado) AS vl_esperado,
       SUM(x.vl_reembolso - x.vl_esperado) AS vl_diferenca
FROM (SELECT ev.sg_evento,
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
      FROM tbl_pagamento pg
      JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      WHERE pg.status_pagamento = 'ESTORNADO'
        AND pg.cp_id_pagamento = (SELECT MAX(p2.cp_id_pagamento)
                                  FROM tbl_pagamento p2
                                  WHERE p2.ce_inscricao = pg.ce_inscricao
                                    AND p2.status_pagamento = 'ESTORNADO')) x
GROUP BY x.sg_evento, x.ano_edicao, x.pc_reembolso, x.nr_dias_limite_reembolso,
         CASE
             WHEN x.vl_reembolso = x.vl_esperado THEN 'CONFORME'
             WHEN x.vl_reembolso > x.vl_esperado THEN 'ACIMA_DA_POLITICA'
             ELSE 'ABAIXO_DA_POLITICA'
         END
ORDER BY x.sg_evento, x.ano_edicao, situacao;
