-- Q27 · Intermediária
-- Requisito(s): RF2, RE3
-- Pergunta: Em cada edição agregadora, quantas seleções foram feitas em atividades das edições agregadas a ela?
-- Justificativa: o RF2 liga edições co-localizadas e o RE3 libera as atividades das agregadas a quem se inscreve na agregadora; a consulta mede esse uso.
-- Tabelas: tbl_edicao_evento, tbl_inscricao, tbl_inscricao_atividade, tbl_atividade, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT evg.sg_evento AS sg_evento_agregadora,
       ag.ano_edicao AS ano_agregadora,
       eva.sg_evento AS sg_evento_agregada,
       ea.ano_edicao AS ano_agregada,
       COUNT(*) AS nr_selecoes,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscricoes
FROM tbl_edicao_evento ag
JOIN tbl_evento evg ON evg.cp_id_evento = ag.ce_evento
JOIN tbl_inscricao i ON i.ce_edicao = ag.cp_id_edicao
JOIN tbl_inscricao_atividade ia ON ia.ce_inscricao = i.cp_id_inscricao
JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade
                    AND a.nr_atividade = ia.nr_atividade
JOIN tbl_edicao_evento ea ON ea.cp_id_edicao = a.ce_edicao
JOIN tbl_evento eva ON eva.cp_id_evento = ea.ce_evento
WHERE ea.ce_edicao_agregadora = ag.cp_id_edicao
  AND ia.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA')
GROUP BY evg.sg_evento, ag.ano_edicao, eva.sg_evento, ea.ano_edicao
ORDER BY evg.sg_evento, ag.ano_edicao, eva.sg_evento, ea.ano_edicao;
