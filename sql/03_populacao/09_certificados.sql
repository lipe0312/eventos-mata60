SET SCHEMA 'eventos';

INSERT INTO tbl_certificado (ce_pessoa, ce_edicao, nr_atividade, cd_validacao, tp_certificado, dt_emissao, status_certificado)
SELECT i.ce_pessoa,
       e.cp_id_edicao,
       NULL,
       'CERT-PART-' || CAST(i.cp_id_inscricao AS varchar(20)),
       'PARTICIPACAO',
       CAST(e.dt_fim_evento AS timestamp) + INTERVAL '2' DAY,
       'VALIDO'
  FROM tbl_inscricao i
  JOIN tbl_edicao_evento e ON e.cp_id_edicao = i.ce_edicao
 WHERE i.status_inscricao = 'CONCLUIDA'
   AND (NOT e.ind_exige_credenciamento OR i.dt_credenciamento IS NOT NULL)
   AND (
       e.pc_frequencia_minima IS NULL
       OR EXISTS (
           SELECT 1 FROM tbl_inscricao_atividade ia
            WHERE ia.ce_inscricao = i.cp_id_inscricao
              AND ia.status_inscricao_atividade = 'CONFIRMADA'
           HAVING COUNT(*) > 0
              AND COUNT(ia.dt_presenca) * 100 >= e.pc_frequencia_minima * COUNT(*)
       )
   )
 ORDER BY i.cp_id_inscricao;

INSERT INTO tbl_certificado (ce_pessoa, ce_edicao, nr_atividade, cd_validacao, tp_certificado, dt_emissao, status_certificado)
SELECT i.ce_pessoa,
       a.ce_edicao,
       a.nr_atividade,
       'CERT-ATIV-' || CAST(ia.ce_inscricao AS varchar(20)) || '-' || CAST(ia.ce_edicao_atividade AS varchar(20))
           || '-' || CAST(ia.nr_atividade AS varchar(5)),
       'ATIVIDADE',
       a.dt_fim + INTERVAL '2' DAY,
       'VALIDO'
  FROM tbl_inscricao_atividade ia
  JOIN tbl_inscricao i ON i.cp_id_inscricao = ia.ce_inscricao
  JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade AND a.nr_atividade = ia.nr_atividade
 WHERE i.status_inscricao = 'CONCLUIDA'
   AND ia.status_inscricao_atividade = 'CONFIRMADA'
   AND ia.dt_presenca IS NOT NULL
 ORDER BY ia.ce_inscricao, ia.ce_edicao_atividade, ia.nr_atividade;

INSERT INTO tbl_certificado (ce_pessoa, ce_edicao, nr_atividade, cd_validacao, tp_certificado, dt_emissao, status_certificado)
SELECT DISTINCT au.ce_pessoa,
       au.ce_edicao,
       CAST(NULL AS smallint),
       'CERT-AUT-' || CAST(au.ce_pessoa AS varchar(20)) || '-' || CAST(au.ce_edicao AS varchar(20)),
       'AUTORIA',
       CAST(e.dt_fim_evento AS timestamp) + INTERVAL '2' DAY,
       'VALIDO'
  FROM tbl_autoria au
  JOIN tbl_edicao_evento e ON e.cp_id_edicao = au.ce_edicao
 WHERE e.ano_edicao = 2025
 ORDER BY 2, 1;

INSERT INTO tbl_certificado (ce_pessoa, ce_edicao, nr_atividade, cd_validacao, tp_certificado, dt_emissao, status_certificado)
SELECT DISTINCT o.ce_pessoa,
       o.ce_edicao,
       CAST(NULL AS smallint),
       'CERT-ORG-' || CAST(o.ce_pessoa AS varchar(20)) || '-' || CAST(o.ce_edicao AS varchar(20)),
       'ORGANIZACAO',
       CAST(e.dt_fim_evento AS timestamp) + INTERVAL '2' DAY,
       'VALIDO'
  FROM tbl_organizacao_edicao o
  JOIN tbl_edicao_evento e ON e.cp_id_edicao = o.ce_edicao
 WHERE e.ano_edicao = 2025
 ORDER BY 2, 1;

UPDATE tbl_certificado
   SET status_certificado = 'REVOGADO'
 WHERE tp_certificado = 'PARTICIPACAO'
   AND MOD(cp_id_certificado, 100) = 0;

INSERT INTO tbl_certificado (ce_pessoa, ce_edicao, nr_atividade, cd_validacao, tp_certificado, dt_emissao, status_certificado)
SELECT ce_pessoa, ce_edicao, nr_atividade, cd_validacao || '-R', tp_certificado,
       dt_emissao + INTERVAL '30' DAY, 'VALIDO'
  FROM tbl_certificado
 WHERE status_certificado = 'REVOGADO'
 ORDER BY cp_id_certificado;
