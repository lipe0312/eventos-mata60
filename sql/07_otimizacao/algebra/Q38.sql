-- Q38 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q38.sql
-- Técnicas: subconsulta correlacionada por junção; seleção antecipada; agregação antecipada; reordenação de junções
-- Explicação: a subconsulta do uso no período de vigência (escrita duas vezes e executada por grupo,
-- cada vez varrendo a inscrição) vira uma tabela derivada agregada uma vez por benefício e unida por
-- junção externa. O uso por edição é contado na inscrição filtrada antes de juntar benefício,
-- instituição, edição e evento.
SET SCHEMA 'eventos';

SELECT ins.sg_instituicao,
       b.cp_id_beneficio,
       b.tp_beneficio,
       ev.sg_evento,
       ed.ano_edicao,
       u.nr_uso_edicao,
       b.nr_limite_por_edicao,
       COALESCE(pe.nr_uso_periodo, 0) AS nr_uso_periodo,
       b.nr_limite_periodo,
       CASE
           WHEN u.nr_uso_edicao > b.nr_limite_por_edicao THEN 'S'
           WHEN COALESCE(pe.nr_uso_periodo, 0) > b.nr_limite_periodo THEN 'S'
           ELSE 'N'
       END AS ind_acima_limite
FROM (SELECT ce_beneficio,
             ce_edicao,
             COUNT(*) AS nr_uso_edicao
      FROM tbl_inscricao
      WHERE dt_uso_beneficio IS NOT NULL
        AND ce_beneficio IS NOT NULL
        AND status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
      GROUP BY ce_beneficio, ce_edicao) u
JOIN tbl_beneficio b ON b.cp_id_beneficio = u.ce_beneficio
LEFT JOIN (SELECT i2.ce_beneficio,
                  COUNT(*) AS nr_uso_periodo
           FROM tbl_inscricao i2
           JOIN tbl_beneficio b2 ON b2.cp_id_beneficio = i2.ce_beneficio
           WHERE i2.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
             AND CAST(i2.dt_uso_beneficio AS date) BETWEEN b2.dt_inicio_vigencia AND b2.dt_fim_vigencia
           GROUP BY i2.ce_beneficio) pe ON pe.ce_beneficio = b.cp_id_beneficio
JOIN tbl_instituicao ins ON ins.cp_id_instituicao = b.ce_instituicao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = u.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ind_acima_limite DESC, ins.sg_instituicao, b.cp_id_beneficio, ev.sg_evento, ed.ano_edicao;
