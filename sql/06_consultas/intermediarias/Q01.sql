-- Q01 · Intermediária
-- Requisito(s): RF26, RF1, RF5
-- Pergunta: Quantos inscritos ativos há por evento, edição e categoria?
-- Justificativa: é o relatório i do RF26 (por evento e categoria); usa as edições de cada evento (RF1) e as categorias definidas por edição (RF5).
-- Tabelas: tbl_evento, tbl_edicao_evento, tbl_categoria_inscricao, tbl_inscricao
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nr_categoria,
       c.nm_categoria,
       COUNT(*) AS nr_inscritos
FROM tbl_evento ev
JOIN tbl_edicao_evento ed ON ed.ce_evento = ev.cp_id_evento
JOIN tbl_categoria_inscricao c ON c.ce_edicao = ed.cp_id_edicao
JOIN tbl_inscricao i ON i.ce_edicao = c.ce_edicao
                    AND i.nr_categoria = c.nr_categoria
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria;
