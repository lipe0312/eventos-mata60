-- Q15 · Intermediária
-- Requisito(s): RF11
-- Pergunta: Qual o ranking de ocupação das atividades com capacidade limitada em cada edição?
-- Justificativa: o RF11 limita a capacidade das atividades; a consulta compara as seleções ativas com a capacidade e ordena as mais disputadas de cada edição.
-- Tabelas: tbl_atividade, tbl_inscricao_atividade, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       a.nr_atividade,
       a.nm_atividade,
       a.nr_capacidade,
       COUNT(ia.ce_inscricao) AS nr_ocupadas,
       CAST(100.0 * COUNT(ia.ce_inscricao) / a.nr_capacidade AS numeric(6,2)) AS pc_ocupacao,
       RANK() OVER (PARTITION BY a.ce_edicao
                    ORDER BY 1.0 * COUNT(ia.ce_inscricao) / a.nr_capacidade DESC) AS nr_posicao
FROM tbl_atividade a
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN tbl_inscricao_atividade ia ON ia.ce_edicao_atividade = a.ce_edicao
                                    AND ia.nr_atividade = a.nr_atividade
                                    AND ia.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA')
WHERE a.nr_capacidade IS NOT NULL
GROUP BY ev.sg_evento, ed.ano_edicao, a.ce_edicao, a.nr_atividade, a.nm_atividade, a.nr_capacidade
ORDER BY ev.sg_evento, ed.ano_edicao, nr_posicao, a.nr_atividade;
