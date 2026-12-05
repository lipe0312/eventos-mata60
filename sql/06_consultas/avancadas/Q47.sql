-- Q47 · Avançada
-- Requisito(s): RF4, RF7
-- Pergunta: Há inscrições como associado sem associação vigente, ou COMBO quitado sem período de associação gerado?
-- Justificativa: o RF4 exige preço coerente com a associação vigente na data e o RF7 diz que o COMBO pago gera um período de associação; a consulta procura os dois desvios.
-- Tabelas: tbl_inscricao, tbl_periodo_associacao, tbl_pagamento, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       i.tp_associacao,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN i.tp_associacao = 'ASSOCIADO'
                 AND NOT EXISTS (SELECT 1
                                 FROM tbl_periodo_associacao pa
                                 WHERE pa.ce_pessoa = i.ce_pessoa
                                   AND CAST(i.dt_inscricao AS date) BETWEEN pa.dt_inicio_associacao AND pa.dt_fim_associacao)
                THEN 1 ELSE 0 END) AS nr_associado_sem_vigencia,
       SUM(CASE WHEN i.tp_associacao IN ('COMBO_NOVA', 'COMBO_RENOVACAO')
                 AND EXISTS (SELECT 1
                             FROM tbl_pagamento pg
                             WHERE pg.ce_inscricao = i.cp_id_inscricao
                               AND pg.status_pagamento = 'CONFIRMADO')
                 AND NOT EXISTS (SELECT 1
                                 FROM tbl_periodo_associacao pa
                                 WHERE pa.ce_inscricao_origem = i.cp_id_inscricao)
                THEN 1 ELSE 0 END) AS nr_combo_sem_periodo
FROM tbl_inscricao i
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.tp_associacao <> 'NAO_ASSOCIADO'
  AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, i.tp_associacao
ORDER BY ev.sg_evento, ed.ano_edicao, i.tp_associacao;
