-- Q24 · Intermediária
-- Requisito(s): RF23
-- Pergunta: Quantas respostas e qual a taxa de aceite por versão de termo e edição?
-- Justificativa: o RF23 guarda termos versionados e as respostas de cada inscrição; a consulta mede a taxa de aceite de cada versão por edição.
-- Tabelas: tbl_resposta_termo, tbl_termo, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       t.nm_termo,
       t.nr_versao,
       COUNT(*) AS nr_respostas,
       SUM(CASE WHEN rt.ind_aceite THEN 1 ELSE 0 END) AS nr_aceites,
       CAST(100.0 * SUM(CASE WHEN rt.ind_aceite THEN 1 ELSE 0 END) / COUNT(*) AS numeric(5,2)) AS pc_aceite
FROM tbl_resposta_termo rt
JOIN tbl_termo t ON t.cp_id_termo = rt.ce_termo
JOIN tbl_inscricao i ON i.cp_id_inscricao = rt.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, t.cp_id_termo, t.nm_termo, t.nr_versao
ORDER BY ev.sg_evento, ed.ano_edicao, t.nm_termo, t.nr_versao;
