-- Q26 · Intermediária
-- Requisito(s): RF25, RF9
-- Pergunta: Quantas operações auditadas sobre inscrições ocorreram por edição, operação e mês?
-- Justificativa: o RF25 exige rastreabilidade das operações e as transições de situação do RF9 ficam na auditoria; a consulta mostra o volume por edição e mês.
-- Tabelas: tbl_auditoria, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       au.tp_operacao,
       EXTRACT(YEAR FROM au.dt_operacao) AS nr_ano,
       EXTRACT(MONTH FROM au.dt_operacao) AS nr_mes,
       COUNT(*) AS nr_operacoes,
       COUNT(DISTINCT au.cd_registro) AS nr_inscricoes
FROM tbl_auditoria au
JOIN tbl_inscricao i ON i.cp_id_inscricao = au.cd_registro
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE au.nm_tabela = 'tbl_inscricao'
GROUP BY ev.sg_evento, ed.ano_edicao, au.tp_operacao, EXTRACT(YEAR FROM au.dt_operacao), EXTRACT(MONTH FROM au.dt_operacao)
ORDER BY ev.sg_evento, ed.ano_edicao, nr_ano, nr_mes, au.tp_operacao;
