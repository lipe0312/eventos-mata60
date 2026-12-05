-- Q27 · Intermediária
-- Requisito(s): RF2, RE3
-- Pergunta: Para cada par edição agregadora e edição agregada, quantas atividades a agregada oferece e quantas seleções ativas vieram de inscritos da agregadora?
-- Justificativa: o RF2 liga edições co-localizadas e o RE3 libera as atividades das agregadas a quem se inscreve na agregadora; a consulta mede esse uso, inclusive quando ele é zero. A carga sintética não tem seleção de inscrito da agregadora em atividade da agregada, por isso essa contagem sai zero; a consulta já atende o caso quando ele ocorrer.
-- Tabelas: tbl_edicao_evento, tbl_evento, tbl_atividade, tbl_inscricao_atividade, tbl_inscricao
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT evg.sg_evento AS sg_evento_agregadora,
       ag.ano_edicao AS ano_agregadora,
       eva.sg_evento AS sg_evento_agregada,
       ea.ano_edicao AS ano_agregada,
       COUNT(DISTINCT a.nr_atividade) AS nr_atividades_ofertadas,
       COUNT(i.cp_id_inscricao) AS nr_selecoes,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscricoes
FROM tbl_edicao_evento ea
JOIN tbl_edicao_evento ag ON ag.cp_id_edicao = ea.ce_edicao_agregadora
JOIN tbl_evento evg ON evg.cp_id_evento = ag.ce_evento
JOIN tbl_evento eva ON eva.cp_id_evento = ea.ce_evento
LEFT JOIN tbl_atividade a ON a.ce_edicao = ea.cp_id_edicao
LEFT JOIN (tbl_inscricao_atividade ia
           JOIN tbl_inscricao i ON i.cp_id_inscricao = ia.ce_inscricao)
       ON ia.ce_edicao_atividade = a.ce_edicao
      AND ia.nr_atividade = a.nr_atividade
      AND ia.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA')
      AND i.ce_edicao = ag.cp_id_edicao
GROUP BY evg.sg_evento, ag.ano_edicao, eva.sg_evento, ea.ano_edicao
ORDER BY evg.sg_evento, ag.ano_edicao, eva.sg_evento, ea.ano_edicao;
