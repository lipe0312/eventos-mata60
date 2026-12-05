-- Q02 · Intermediária
-- Requisito(s): RF26, RF16
-- Pergunta: Quantos inscritos ativos há por instituição (vínculo vigente na data da inscrição) em cada edição?
-- Justificativa: completa o relatório i do RF26 na dimensão instituição, usando o vínculo com período do RF16 avaliado na data da inscrição.
-- Tabelas: tbl_inscricao, tbl_vinculo_institucional, tbl_instituicao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       ins.cp_id_instituicao,
       ins.sg_instituicao,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscritos
FROM tbl_inscricao i
JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                AND v.dt_inicio_vinculo <= CAST(i.dt_inscricao AS date)
                                AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= CAST(i.dt_inscricao AS date))
JOIN tbl_instituicao ins ON ins.cp_id_instituicao = v.ce_instituicao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, ins.cp_id_instituicao, ins.sg_instituicao
ORDER BY ev.sg_evento, ed.ano_edicao, nr_inscritos DESC, ins.cp_id_instituicao;
