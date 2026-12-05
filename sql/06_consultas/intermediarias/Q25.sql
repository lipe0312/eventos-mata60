-- Q25 · Intermediária
-- Requisito(s): RF24
-- Pergunta: Quem compõe a equipe de cada edição, por papel, e em quantas atuações cada membro aparece no total?
-- Justificativa: o RF24 exige uma equipe de organização por edição; a consulta lista a equipe por papel e mostra quem atua em várias edições.
-- Tabelas: tbl_organizacao_edicao, tbl_pessoa, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       o.tp_papel,
       p.cp_id_pessoa,
       p.nm_pessoa,
       COUNT(*) OVER (PARTITION BY o.ce_pessoa) AS nr_atuacoes_total,
       COUNT(*) OVER (PARTITION BY o.ce_edicao, o.tp_papel) AS nr_membros_no_papel
FROM tbl_organizacao_edicao o
JOIN tbl_pessoa p ON p.cp_id_pessoa = o.ce_pessoa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = o.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, o.tp_papel, p.nm_pessoa, p.cp_id_pessoa;
