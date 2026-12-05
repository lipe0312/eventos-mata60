-- Q03 · Intermediária
-- Requisito(s): RF26, RF6
-- Pergunta: Como as inscrições se acumulam dia a dia no período de vendas de cada edição, e em que faixa de preço?
-- Justificativa: é o relatório ii do RF26; ao mostrar a faixa comprada em cada dia, expõe o efeito das faixas de preço (RF6) sobre as vendas.
-- Tabelas: tbl_inscricao, tbl_edicao_evento, tbl_evento, tbl_faixa_inscricao
-- Recursos: JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       CAST(i.dt_inscricao AS date) AS dt_dia,
       f.nm_faixa,
       COUNT(*) AS nr_dia,
       SUM(COUNT(*)) OVER (PARTITION BY ed.cp_id_edicao
                           ORDER BY CAST(i.dt_inscricao AS date), f.nr_faixa
                           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS nr_acumulado
FROM tbl_inscricao i
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
JOIN tbl_faixa_inscricao f ON f.ce_edicao = i.ce_edicao
                          AND f.nr_faixa = i.nr_faixa
WHERE i.dt_inscricao BETWEEN ed.dt_inicio_inscricao AND ed.dt_fim_inscricao
GROUP BY ev.sg_evento, ed.cp_id_edicao, ed.ano_edicao, CAST(i.dt_inscricao AS date), f.nr_faixa, f.nm_faixa
ORDER BY ev.sg_evento, ed.ano_edicao, dt_dia, f.nr_faixa;
