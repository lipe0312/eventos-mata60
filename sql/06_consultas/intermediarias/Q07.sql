-- Q07 · Intermediária
-- Requisito(s): RF26, RF20
-- Pergunta: Quantos participantes foram credenciados por dia em cada edição?
-- Justificativa: é o relatório x do RF26 (presença por dia), medido pelo credenciamento registrado conforme o RF20.
-- Tabelas: tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       CAST(i.dt_credenciamento AS date) AS dt_dia,
       COUNT(*) AS nr_credenciados,
       COUNT(DISTINCT i.ce_pessoa) AS nr_pessoas
FROM tbl_inscricao i
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.dt_credenciamento IS NOT NULL
GROUP BY ev.sg_evento, ed.ano_edicao, CAST(i.dt_credenciamento AS date)
ORDER BY ev.sg_evento, ed.ano_edicao, dt_dia;
