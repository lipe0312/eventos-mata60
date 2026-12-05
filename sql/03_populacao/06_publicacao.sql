SET SCHEMA 'eventos';

BEGIN;

INSERT INTO tbl_trabalho (ce_edicao, nr_trabalho, cd_trabalho_externo, titulo_trabalho, tp_trabalho, status_trabalho)
WITH RECURSIVE seq (t) AS (
    SELECT 1 UNION ALL SELECT t + 1 FROM seq WHERE t < 15
)
SELECT ed.cp_id_edicao,
       s.t,
       'SUB-' || ev.sg_evento || '-' || CAST(ed.ano_edicao AS varchar(4)) || '-' || CAST(s.t AS varchar(2)),
       'Trabalho ' || CAST(s.t AS varchar(2)) || ' do ' || ev.sg_evento || ' ' || CAST(ed.ano_edicao AS varchar(4)),
       CASE MOD(s.t, 3) WHEN 0 THEN 'POSTER' WHEN 1 THEN 'ARTIGO_COMPLETO' ELSE 'ARTIGO_CURTO' END,
       'ACEITO'
  FROM tbl_edicao_evento ed
  JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
 CROSS JOIN seq s
 ORDER BY ed.cp_id_edicao, s.t;

CREATE LOCAL TEMPORARY TABLE tmp_autoria AS
WITH autor AS (
    SELECT i.cp_id_inscricao, i.ce_pessoa, i.ce_edicao,
           ROW_NUMBER() OVER (PARTITION BY i.ce_edicao ORDER BY i.cp_id_inscricao) AS r
      FROM tbl_inscricao i
      JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao AND c.nr_categoria = i.nr_categoria
     WHERE c.ind_categoria_autor
       AND i.status_inscricao = 'AGUARDANDO_PAGAMENTO'
)
SELECT tr.ce_edicao, tr.nr_trabalho,
       a1.cp_id_inscricao AS ce_inscricao,
       a1.ce_pessoa AS ce_autor,
       a2.ce_pessoa AS ce_coautor
  FROM tbl_trabalho tr
  JOIN autor a1 ON a1.ce_edicao = tr.ce_edicao AND a1.r = (tr.nr_trabalho - 1) / 3 + 1
  LEFT JOIN autor a2 ON a2.ce_edicao = tr.ce_edicao AND a2.r = 10 + tr.nr_trabalho AND MOD(tr.nr_trabalho, 2) = 0;

INSERT INTO tbl_autoria (ce_edicao, nr_trabalho, ce_pessoa)
SELECT ce_edicao, nr_trabalho, ce_autor FROM tmp_autoria
UNION
SELECT ce_edicao, nr_trabalho, ce_coautor FROM tmp_autoria WHERE ce_coautor IS NOT NULL
UNION
SELECT ce_edicao, nr_trabalho, 5000 + ce_edicao * 15 + nr_trabalho FROM tmp_autoria WHERE MOD(nr_trabalho, 5) = 0
 ORDER BY 1, 2, 3;

-- A cobertura fica na autoria do próprio autor principal, com a inscrição dele na mesma edição.
-- Os trabalhos múltiplos de 5 ficam sem cobertura. Cada autor cobre até 3 trabalhos; o limite da
-- edição é 2, então o terceiro entra num segundo comando e só ele gera a sobretaxa.
CREATE LOCAL TEMPORARY TABLE tmp_cobertura AS
SELECT ce_edicao, nr_trabalho, ce_autor, ce_inscricao,
       ROW_NUMBER() OVER (PARTITION BY ce_inscricao ORDER BY nr_trabalho) AS k
  FROM tmp_autoria
 WHERE MOD(nr_trabalho, 5) <> 0;

UPDATE tbl_autoria
   SET ce_inscricao_cobertura = (
       SELECT c.ce_inscricao
         FROM tmp_cobertura c
        WHERE c.ce_edicao = tbl_autoria.ce_edicao
          AND c.nr_trabalho = tbl_autoria.nr_trabalho
          AND c.ce_autor = tbl_autoria.ce_pessoa
   )
 WHERE EXISTS (
       SELECT 1 FROM tmp_cobertura c
        WHERE c.ce_edicao = tbl_autoria.ce_edicao
          AND c.nr_trabalho = tbl_autoria.nr_trabalho
          AND c.ce_autor = tbl_autoria.ce_pessoa
          AND c.k <= 2
 );

UPDATE tbl_autoria
   SET ce_inscricao_cobertura = (
       SELECT c.ce_inscricao
         FROM tmp_cobertura c
        WHERE c.ce_edicao = tbl_autoria.ce_edicao
          AND c.nr_trabalho = tbl_autoria.nr_trabalho
          AND c.ce_autor = tbl_autoria.ce_pessoa
   )
 WHERE EXISTS (
       SELECT 1 FROM tmp_cobertura c
        WHERE c.ce_edicao = tbl_autoria.ce_edicao
          AND c.nr_trabalho = tbl_autoria.nr_trabalho
          AND c.ce_autor = tbl_autoria.ce_pessoa
          AND c.k > 2
 );

DROP TABLE tmp_cobertura;
DROP TABLE tmp_autoria;

COMMIT;
