-- Q21 · Intermediária
-- Requisito(s): RF18
-- Pergunta: Quantos trabalhos há por edição e tipo, e quantos autores por trabalho em média e no máximo?
-- Justificativa: o RF18 exige trabalhos com pelo menos um autor; a consulta mostra o volume de trabalhos e o tamanho das equipes de autores.
-- Tabelas: tbl_trabalho, tbl_autoria, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT, SUBCONSULTA
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       t.tp_trabalho,
       COUNT(*) AS nr_trabalhos,
       CAST(AVG(au.nr_autores) AS numeric(6,2)) AS nr_autores_media,
       MAX(au.nr_autores) AS nr_autores_maximo
FROM (SELECT ce_edicao, nr_trabalho, COUNT(*) AS nr_autores
      FROM tbl_autoria
      GROUP BY ce_edicao, nr_trabalho) au
JOIN tbl_trabalho t ON t.ce_edicao = au.ce_edicao
                   AND t.nr_trabalho = au.nr_trabalho
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = t.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, t.tp_trabalho
ORDER BY ev.sg_evento, ed.ano_edicao, t.tp_trabalho;
