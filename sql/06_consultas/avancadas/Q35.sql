-- Q35 · Avançada
-- Requisito(s): RF26, RF20, RF21, RF22
-- Pergunta: Quantos participantes quitados estão aptos e não aptos a certificado em cada edição, e por qual motivo?
-- Justificativa: é o relatório ix do RF26; a aptidão usa o mesmo predicado da emissão do certificado de participação e da vw_aptidao_certificado: credenciamento quando a edição o exige (RF20) e, se a edição fixa frequência mínima (RF22), ao menos uma atividade confirmada e presença nessa proporção (RF21); sem atividade confirmada o participante não é apto.
-- Tabelas: tbl_inscricao, tbl_edicao_evento, tbl_inscricao_atividade, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       CASE
           WHEN ed.ind_exige_credenciamento AND i.dt_credenciamento IS NULL THEN 'NAO_APTO: SEM CREDENCIAMENTO'
           WHEN ed.pc_frequencia_minima IS NOT NULL AND COALESCE(fr.nr_confirmadas, 0) = 0 THEN 'NAO_APTO: SEM ATIVIDADE CONFIRMADA'
           WHEN ed.pc_frequencia_minima IS NOT NULL
                AND fr.nr_presencas * 100 < ed.pc_frequencia_minima * fr.nr_confirmadas THEN 'NAO_APTO: FREQUENCIA BAIXA'
           ELSE 'APTO'
       END AS ds_motivo,
       COUNT(*) AS nr_participantes
FROM tbl_inscricao i
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT ce_inscricao,
                  COUNT(*) AS nr_confirmadas,
                  COUNT(dt_presenca) AS nr_presencas
           FROM tbl_inscricao_atividade
           WHERE status_inscricao_atividade = 'CONFIRMADA'
           GROUP BY ce_inscricao) fr ON fr.ce_inscricao = i.cp_id_inscricao
WHERE i.status_inscricao IN ('PAGA', 'CONCLUIDA')
GROUP BY ev.sg_evento, ed.ano_edicao,
         CASE
             WHEN ed.ind_exige_credenciamento AND i.dt_credenciamento IS NULL THEN 'NAO_APTO: SEM CREDENCIAMENTO'
             WHEN ed.pc_frequencia_minima IS NOT NULL AND COALESCE(fr.nr_confirmadas, 0) = 0 THEN 'NAO_APTO: SEM ATIVIDADE CONFIRMADA'
             WHEN ed.pc_frequencia_minima IS NOT NULL
                  AND fr.nr_presencas * 100 < ed.pc_frequencia_minima * fr.nr_confirmadas THEN 'NAO_APTO: FREQUENCIA BAIXA'
             ELSE 'APTO'
         END
ORDER BY ev.sg_evento, ed.ano_edicao, ds_motivo;
