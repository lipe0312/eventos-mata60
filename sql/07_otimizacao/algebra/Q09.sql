-- Q09 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q09.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: os pares distintos (edição, categoria, pessoa) saem da inscrição ativa antes de qualquer
-- junção; a pessoa entra só para dar a UF, e como cada par já é único o COUNT(DISTINCT) vira COUNT(*).
-- Categoria, edição e evento entram depois da agregação.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.uf_pessoa,
       c.nm_categoria,
       x.nr_participantes
FROM (SELECT d.ce_edicao,
             d.nr_categoria,
             COALESCE(p.uf_pessoa, '--') AS uf_pessoa,
             COUNT(*) AS nr_participantes
      FROM (SELECT ce_edicao,
                   nr_categoria,
                   ce_pessoa
            FROM tbl_inscricao
            WHERE status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
            GROUP BY ce_edicao, nr_categoria, ce_pessoa) d
      JOIN tbl_pessoa p ON p.cp_id_pessoa = d.ce_pessoa
      GROUP BY d.ce_edicao, d.nr_categoria, COALESCE(p.uf_pessoa, '--')) x
JOIN tbl_categoria_inscricao c ON c.ce_edicao = x.ce_edicao
                              AND c.nr_categoria = x.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.uf_pessoa, c.nr_categoria;
