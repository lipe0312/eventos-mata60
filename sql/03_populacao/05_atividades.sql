SET SCHEMA 'eventos';

INSERT INTO tbl_inscricao_atividade
    (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
WITH candidata AS (
    SELECT i.cp_id_inscricao, i.dt_inscricao, i.ce_edicao, i.nr_categoria,
           MOD(i.cp_id_inscricao, 6) + 1 AS ordem, 30 AS minutos
      FROM tbl_inscricao i
     WHERE i.status_inscricao IN ('INICIADA', 'AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO')
       AND MOD(i.cp_id_inscricao, 10) < 6
    UNION ALL
    SELECT i.cp_id_inscricao, i.dt_inscricao, i.ce_edicao, i.nr_categoria,
           MOD(i.cp_id_inscricao + 3, 6) + 1, 40
      FROM tbl_inscricao i
     WHERE i.status_inscricao IN ('INICIADA', 'AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO')
       AND MOD(i.cp_id_inscricao, 10) = 0
),
elegivel AS (
    SELECT ca.cp_id_inscricao, ca.dt_inscricao, ca.minutos, a.ce_edicao, a.nr_atividade, a.nr_capacidade,
           ROW_NUMBER() OVER (PARTITION BY a.ce_edicao, a.nr_atividade ORDER BY ca.cp_id_inscricao) AS posicao
      FROM candidata ca
      JOIN tbl_atividade a ON a.ce_edicao = ca.ce_edicao AND a.nr_atividade = ca.ordem
     WHERE NOT EXISTS (
           SELECT 1 FROM tbl_restricao_atividade r
            WHERE r.ce_edicao = a.ce_edicao AND r.nr_atividade = a.nr_atividade
       )
        OR EXISTS (
           SELECT 1 FROM tbl_restricao_atividade r
            WHERE r.ce_edicao = a.ce_edicao AND r.nr_atividade = a.nr_atividade
              AND r.nr_categoria = ca.nr_categoria
        )
)
SELECT cp_id_inscricao, ce_edicao, nr_atividade, dt_inscricao + minutos * INTERVAL '1' MINUTE, 'RESERVADA'
  FROM elegivel
 WHERE nr_capacidade IS NULL OR posicao <= nr_capacidade
 ORDER BY cp_id_inscricao, ce_edicao, nr_atividade;
