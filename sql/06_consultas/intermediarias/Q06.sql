-- Q06 · Intermediária
-- Requisito(s): RF26, RF17
-- Pergunta: Quantas inscrições usaram cada benefício, por instituição, tipo e edição?
-- Justificativa: é o relatório vi do RF26 e mede o uso dos benefícios institucionais do RF17.
-- Tabelas: tbl_beneficio, tbl_instituicao, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       ins.sg_instituicao,
       b.tp_beneficio,
       COUNT(*) AS nr_inscricoes,
       CAST(AVG(b.pc_desconto) AS numeric(5,2)) AS pc_desconto_medio
FROM tbl_beneficio b
JOIN tbl_instituicao ins ON ins.cp_id_instituicao = b.ce_instituicao
JOIN tbl_inscricao i ON i.ce_beneficio = b.cp_id_beneficio
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.dt_uso_beneficio IS NOT NULL
GROUP BY ev.sg_evento, ed.ano_edicao, ins.cp_id_instituicao, ins.sg_instituicao, b.tp_beneficio
ORDER BY ev.sg_evento, ed.ano_edicao, ins.sg_instituicao, ins.cp_id_instituicao, b.tp_beneficio;
