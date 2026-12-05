-- Q43 · Avançada
-- Requisito(s): RE4, RF11
-- Pergunta: Quantas reservas de vaga expiraram por atividade, e quantas dessas reservas expiradas têm seleção posterior ativa na mesma atividade?
-- Justificativa: o RE4 dá prazo à reserva de vaga e o RF11 controla a capacidade; a consulta mostra as reservas expiradas e quantas delas têm outra seleção ativa (RESERVADA ou CONFIRMADA) incluída depois da expiração. É um indício de procura pela atividade, não a medida de vagas reaproveitadas: uma mesma seleção posterior pode contar para várias reservas expiradas, e atividades sem limite de vagas também entram.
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
                THEN 1 ELSE 0 END) AS nr_expiradas_com_selecao_posterior
FROM tbl_inscricao_atividade ia
JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade
                    AND a.nr_atividade = ia.nr_atividade
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE ia.status_inscricao_atividade = 'EXPIRADA'
GROUP BY ev.sg_evento, ed.ano_edicao, a.nr_atividade, a.nm_atividade, a.nr_capacidade
ORDER BY ev.sg_evento, ed.ano_edicao, a.nr_atividade;
