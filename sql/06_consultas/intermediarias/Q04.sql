-- Q04 · Intermediária
-- Requisito(s): RF26, RF9
-- Pergunta: Quantas e que percentual das inscrições de cada edição estão em cada situação?
-- Justificativa: é o relatório iii do RF26 e mostra a distribuição do ciclo de vida da inscrição definido no RF9.
-- Tabelas: tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       i.status_inscricao,
       COUNT(*) AS nr_inscricoes,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY ed.cp_id_edicao) AS numeric(5,2)) AS pc_inscricoes
FROM tbl_inscricao i
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.cp_id_edicao, ed.ano_edicao, i.status_inscricao
ORDER BY ev.sg_evento, ed.ano_edicao, i.status_inscricao;
