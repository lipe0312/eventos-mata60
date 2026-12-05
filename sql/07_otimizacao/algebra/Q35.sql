-- Q35 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q35.sql
-- Técnicas: agregação antecipada; reordenação de junções
-- Explicação: a contagem por edição e motivo é feita antes de juntar o evento, que só fornece a sigla;
-- assim o agrupamento usa a chave da edição e não ordena ~7.500 linhas por texto. A edição continua
-- na junção interna porque o motivo depende das regras dela (credenciamento e frequência mínima).
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       x.ano_edicao,
       x.ds_motivo,
       x.nr_participantes
FROM (SELECT ed.ce_evento,
             ed.cp_id_edicao,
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
      LEFT JOIN (SELECT ce_inscricao,
                        COUNT(*) AS nr_confirmadas,
                        COUNT(dt_presenca) AS nr_presencas
                 FROM tbl_inscricao_atividade
                 WHERE status_inscricao_atividade = 'CONFIRMADA'
                 GROUP BY ce_inscricao) fr ON fr.ce_inscricao = i.cp_id_inscricao
      WHERE i.status_inscricao IN ('PAGA', 'CONCLUIDA')
      GROUP BY ed.ce_evento,
               ed.cp_id_edicao,
               ed.ano_edicao,
               CASE
                   WHEN ed.ind_exige_credenciamento AND i.dt_credenciamento IS NULL THEN 'NAO_APTO: SEM CREDENCIAMENTO'
                   WHEN ed.pc_frequencia_minima IS NOT NULL AND COALESCE(fr.nr_confirmadas, 0) = 0 THEN 'NAO_APTO: SEM ATIVIDADE CONFIRMADA'
                   WHEN ed.pc_frequencia_minima IS NOT NULL
                        AND fr.nr_presencas * 100 < ed.pc_frequencia_minima * fr.nr_confirmadas THEN 'NAO_APTO: FREQUENCIA BAIXA'
                   ELSE 'APTO'
               END) x
JOIN tbl_evento ev ON ev.cp_id_evento = x.ce_evento
ORDER BY ev.sg_evento, x.ano_edicao, x.ds_motivo;
