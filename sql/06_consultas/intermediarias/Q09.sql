-- Q09 · Intermediária
-- Requisito(s): RF26, RE13
-- Pergunta: Quantos participantes distintos há por UF e categoria em cada edição?
-- Justificativa: é o relatório xi do RF26 nas dimensões UF e categoria; a UF do participante existe por causa do RE13.
-- Tabelas: tbl_pessoa, tbl_inscricao, tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       COALESCE(p.uf_pessoa, '--') AS uf_pessoa,
       c.nm_categoria,
       COUNT(DISTINCT p.cp_id_pessoa) AS nr_participantes
FROM tbl_pessoa p
JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, COALESCE(p.uf_pessoa, '--'), c.nr_categoria, c.nm_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, uf_pessoa, c.nr_categoria;
