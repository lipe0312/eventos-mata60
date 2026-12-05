-- Q23 · Intermediária
-- Requisito(s): RF22, RE16
-- Pergunta: Quantos certificados há por edição, tipo e situação (válido ou revogado)?
-- Justificativa: o RF22 trata da emissão de certificados e o RE16 da revogação; a consulta resume os certificados de cada edição pelos dois eixos.
-- Tabelas: tbl_certificado, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       ce.tp_certificado,
       ce.status_certificado,
       COUNT(*) AS nr_certificados,
       COUNT(DISTINCT ce.ce_pessoa) AS nr_pessoas
FROM tbl_certificado ce
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = ce.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, ce.tp_certificado, ce.status_certificado
ORDER BY ev.sg_evento, ed.ano_edicao, ce.tp_certificado, ce.status_certificado;
