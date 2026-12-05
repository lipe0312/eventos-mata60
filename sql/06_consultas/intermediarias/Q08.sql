-- Q08 · Intermediária
-- Requisito(s): RF26, RF21
-- Pergunta: Quantas presenças cada atividade teve em relação às seleções confirmadas?
-- Justificativa: é o relatório x do RF26 (presença por atividade), usando a presença registrada por atividade do RF21.
-- Tabelas: tbl_inscricao_atividade, tbl_atividade, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       a.nr_atividade,
       a.nm_atividade,
       COUNT(*) AS nr_confirmadas,
       COUNT(ia.dt_presenca) AS nr_presentes,
       CAST(100.0 * COUNT(ia.dt_presenca) / COUNT(*) AS numeric(5,2)) AS pc_presenca
FROM tbl_inscricao_atividade ia
JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade
                    AND a.nr_atividade = ia.nr_atividade
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE ia.status_inscricao_atividade = 'CONFIRMADA'
GROUP BY ev.sg_evento, ed.ano_edicao, a.nr_atividade, a.nm_atividade
ORDER BY ev.sg_evento, ed.ano_edicao, a.nr_atividade;
