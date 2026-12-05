-- Q16 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q16.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: o item válido é agregado por inscrição e tipo antes de juntar com a inscrição; o
-- COUNT(DISTINCT ce_inscricao) vira COUNT(*) sobre esses grupos. Edição e evento entram por último.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.tp_item,
       x.nr_itens,
       x.nr_inscricoes,
       x.vl_total
FROM (SELECT i.ce_edicao,
             it.tp_item,
             CAST(SUM(it.nr_itens) AS bigint) AS nr_itens,
             COUNT(*) AS nr_inscricoes,
             SUM(it.vl_total) AS vl_total
      FROM (SELECT ce_inscricao,
                   tp_item,
                   COUNT(*) AS nr_itens,
                   SUM(CASE tp_item WHEN 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_total
            FROM tbl_item_financeiro
            WHERE status_item = 'VALIDO'
            GROUP BY ce_inscricao, tp_item) it
      JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
      GROUP BY i.ce_edicao, it.tp_item) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.tp_item;
