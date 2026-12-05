-- Q17 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q17.sql
-- Técnicas: projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: o pagamento é agregado por inscrição e forma antes da junção; o COUNT(DISTINCT
-- ce_inscricao) vira COUNT(*) sobre esses grupos e as somas são reagregadas por edição. Edição e
-- evento entram por último, sobre ~50 grupos.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.tp_pagamento,
       x.nr_tentativas,
       x.nr_confirmados,
       x.nr_recusados,
       x.nr_inscricoes,
       CAST(1.0 * x.nr_tentativas / x.nr_inscricoes AS numeric(6,2)) AS nr_tentativas_por_inscricao
FROM (SELECT i.ce_edicao,
             pg.tp_pagamento,
             CAST(SUM(pg.nr_tentativas) AS bigint) AS nr_tentativas,
             CAST(SUM(pg.nr_confirmados) AS bigint) AS nr_confirmados,
             CAST(SUM(pg.nr_recusados) AS bigint) AS nr_recusados,
             COUNT(*) AS nr_inscricoes
      FROM (SELECT ce_inscricao,
                   tp_pagamento,
                   COUNT(*) AS nr_tentativas,
                   SUM(CASE WHEN status_pagamento = 'CONFIRMADO' THEN 1 ELSE 0 END) AS nr_confirmados,
                   SUM(CASE WHEN status_pagamento = 'RECUSADO' THEN 1 ELSE 0 END) AS nr_recusados
            FROM tbl_pagamento
            GROUP BY ce_inscricao, tp_pagamento) pg
      JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
      GROUP BY i.ce_edicao, pg.tp_pagamento) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.tp_pagamento;
