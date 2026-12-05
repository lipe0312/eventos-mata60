-- Q43 · Avançada
-- Requisito(s): RE4, RF11
-- Pergunta: Quantas reservas de vaga expiraram por atividade, e quantas vagas liberadas foram ocupadas por outra seleção depois?
-- Justificativa: o RE4 dá prazo à reserva de vaga e o RF11 controla a capacidade; a consulta mostra as reservas expiradas e se a vaga liberada foi reaproveitada.
-- Tabelas: tbl_inscricao_atividade, tbl_atividade, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       a.nr_atividade,
       a.nm_atividade,
       a.nr_capacidade,
       COUNT(*) AS nr_expiradas,
       SUM(CASE WHEN EXISTS (SELECT 1
                             FROM tbl_inscricao_atividade ia2
                             WHERE ia2.ce_edicao_atividade = ia.ce_edicao_atividade
                               AND ia2.nr_atividade = ia.nr_atividade
                               AND ia2.dt_inclusao > COALESCE(ia.dt_expira_reserva, ia.dt_inclusao)
                               AND ia2.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA'))
                THEN 1 ELSE 0 END) AS nr_reaproveitadas
FROM tbl_inscricao_atividade ia
JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade
                    AND a.nr_atividade = ia.nr_atividade
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE ia.status_inscricao_atividade = 'EXPIRADA'
GROUP BY ev.sg_evento, ed.ano_edicao, a.nr_atividade, a.nm_atividade, a.nr_capacidade
ORDER BY ev.sg_evento, ed.ano_edicao, a.nr_atividade;
