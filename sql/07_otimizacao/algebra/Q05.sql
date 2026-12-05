-- Q05 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q05.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: o pagamento confirmado junta só com a inscrição (de onde vêm edição e categoria) e é
-- agregado por chaves inteiras; categoria, edição e evento entram depois, sobre ~150 grupos e não
-- sobre ~7.300 pagamentos.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       x.tp_pagamento,
       x.nr_pagamentos,
       x.vl_receita
FROM (SELECT i.ce_edicao,
             i.nr_categoria,
             pg.tp_pagamento,
             COUNT(*) AS nr_pagamentos,
             SUM(pg.vl_pagamento) AS vl_receita
      FROM tbl_pagamento pg
      JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
      WHERE pg.status_pagamento = 'CONFIRMADO'
      GROUP BY i.ce_edicao, i.nr_categoria, pg.tp_pagamento) x
JOIN tbl_categoria_inscricao c ON c.ce_edicao = x.ce_edicao
                              AND c.nr_categoria = x.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, x.tp_pagamento;
