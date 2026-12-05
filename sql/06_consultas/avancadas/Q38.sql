-- Q38 · Avançada
-- Requisito(s): RF17, RE6
-- Pergunta: Algum benefício passou do limite de uso por edição ou do limite do período de vigência?
-- Justificativa: o RF17 e o RE6 limitam o uso de cada benefício por edição e por período de vigência; a consulta confere os dois limites com os usos registrados e, como o trigger do benefício, não conta inscrições canceladas ou expiradas, que liberam o uso.
-- Tabelas: tbl_beneficio, tbl_instituicao, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ins.sg_instituicao,
       b.cp_id_beneficio,
       b.tp_beneficio,
       ev.sg_evento,
       ed.ano_edicao,
       COUNT(*) AS nr_uso_edicao,
       b.nr_limite_por_edicao,
       (SELECT COUNT(*)
        FROM tbl_inscricao i2
        WHERE i2.ce_beneficio = b.cp_id_beneficio
          AND i2.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
          AND CAST(i2.dt_uso_beneficio AS date) BETWEEN b.dt_inicio_vigencia AND b.dt_fim_vigencia) AS nr_uso_periodo,
       b.nr_limite_periodo,
       CASE
           WHEN COUNT(*) > b.nr_limite_por_edicao THEN 'S'
           WHEN (SELECT COUNT(*)
                 FROM tbl_inscricao i2
                 WHERE i2.ce_beneficio = b.cp_id_beneficio
                   AND i2.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
                   AND CAST(i2.dt_uso_beneficio AS date) BETWEEN b.dt_inicio_vigencia AND b.dt_fim_vigencia)
                > b.nr_limite_periodo THEN 'S'
           ELSE 'N'
       END AS ind_acima_limite
FROM tbl_beneficio b
JOIN tbl_instituicao ins ON ins.cp_id_instituicao = b.ce_instituicao
JOIN tbl_inscricao i ON i.ce_beneficio = b.cp_id_beneficio
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.dt_uso_beneficio IS NOT NULL
  AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ins.sg_instituicao, b.cp_id_beneficio, b.tp_beneficio, b.nr_limite_por_edicao, b.nr_limite_periodo,
         b.dt_inicio_vigencia, b.dt_fim_vigencia, ev.sg_evento, ed.ano_edicao
ORDER BY ind_acima_limite DESC, ins.sg_instituicao, b.cp_id_beneficio, ev.sg_evento, ed.ano_edicao;
