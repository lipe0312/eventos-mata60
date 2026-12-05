-- Q13 · Intermediária
-- Requisito(s): RF4
-- Pergunta: Os períodos de associação de cada pessoa são contínuos ou têm lacunas, por evento em que o período nasceu?
-- Justificativa: o RF4 registra os períodos de associação; comparar cada período com o anterior da mesma pessoa mostra se as renovações são contínuas.
-- Tabelas: tbl_periodo_associacao, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT, WINDOW, SUBCONSULTA
SET SCHEMA 'eventos';

SELECT COALESCE(ev.sg_evento, '(sem origem)') AS sg_evento,
       CASE
           WHEN x.dt_fim_anterior IS NULL THEN '1-PRIMEIRO'
           WHEN x.dt_inicio_associacao - x.dt_fim_anterior <= 1 THEN '2-CONTINUO'
           ELSE '3-COM_LACUNA'
       END AS situacao,
       COUNT(*) AS nr_periodos,
       CAST(AVG(CASE WHEN x.dt_inicio_associacao - x.dt_fim_anterior > 1
                     THEN x.dt_inicio_associacao - x.dt_fim_anterior END) AS numeric(8,1)) AS nr_dias_lacuna_media
FROM (SELECT pa.cp_id_periodo_associacao,
             pa.ce_pessoa,
             pa.ce_inscricao_origem,
             pa.dt_inicio_associacao,
             LAG(pa.dt_fim_associacao) OVER (PARTITION BY pa.ce_pessoa
                                             ORDER BY pa.dt_inicio_associacao) AS dt_fim_anterior
      FROM tbl_periodo_associacao pa) x
LEFT JOIN tbl_inscricao i ON i.cp_id_inscricao = x.ce_inscricao_origem
LEFT JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
LEFT JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY COALESCE(ev.sg_evento, '(sem origem)'),
         CASE
             WHEN x.dt_fim_anterior IS NULL THEN '1-PRIMEIRO'
             WHEN x.dt_inicio_associacao - x.dt_fim_anterior <= 1 THEN '2-CONTINUO'
             ELSE '3-COM_LACUNA'
         END
ORDER BY sg_evento, situacao;
