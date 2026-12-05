-- Q22 · Intermediária
-- Requisito(s): RF19, RE9
-- Pergunta: Quantos trabalhos são cobertos por inscrições de cada categoria, por edição e tipo de trabalho?
-- Justificativa: o RF19 e o RE9 exigem que a cobertura venha de uma inscrição em categoria de autor; a consulta mostra de que categorias vêm as coberturas.
-- Tabelas: tbl_autoria, tbl_inscricao, tbl_categoria_inscricao, tbl_trabalho, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       c.ind_categoria_autor,
       t.tp_trabalho,
       COUNT(DISTINCT au.nr_trabalho) AS nr_trabalhos_cobertos,
       COUNT(*) AS nr_coberturas
FROM tbl_autoria au
JOIN tbl_inscricao i ON i.cp_id_inscricao = au.ce_inscricao_cobertura
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_trabalho t ON t.ce_edicao = au.ce_edicao
                   AND t.nr_trabalho = au.nr_trabalho
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = au.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE au.ce_inscricao_cobertura IS NOT NULL
GROUP BY ev.sg_evento, ed.ano_edicao, au.ce_edicao, c.nr_categoria, c.nm_categoria, c.ind_categoria_autor, t.tp_trabalho
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, t.tp_trabalho;
