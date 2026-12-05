-- P3 · Otimização · execução do benchmark
--
-- Mede as 20 consultas escolhidas em três tratamentos, 20 execuções cada, mais uma de aquecimento
-- descartada no início de cada bloco (ver fn_medir em 01_estrutura.sql):
--   BASELINE  consulta original de sql/06_consultas, sem os índices do Plano 2;
--   ALGEBRA   consulta reescrita de algebra/Qnn.sql (Plano 1), sem os índices do Plano 2;
--   INDICE    consulta original, com os índices de indices/01_criar_indices.sql (Plano 2).
--
-- Ordem: para cada consulta, os três tratamentos rodam em sequência. BASELINE (20x), ALGEBRA (20x),
-- criação dos 14 índices do Plano 2, INDICE (20x) e remoção dos índices; só então passa à consulta
-- seguinte. Assim os três blocos de uma consulta ficam próximos no tempo, e o quociente pareado
-- pelo nr_execucao compara execuções feitas no mesmo momento da máquina.
--
-- Por que os 14 índices, e não só os da consulta: o Plano 2 é o conjunto inteiro, e o otimizador
-- pode escolher um índice justificado por outra consulta (a Q05 usa ix_inscricao_preco, criado para
-- a Q50). Medir com o conjunto completo reproduz o banco como ele fica com o Plano 2. Criar os 14
-- índices sobre a carga de 9.000 inscrições leva menos de um segundo.
--
-- Estatísticas: um único VACUUM ANALYZE no início, que também deixa o mapa de visibilidade em dia
-- para as varreduras só de índice. Os scripts de índice não rodam ANALYZE (os índices são sobre
-- colunas simples e não alteram as estatísticas da tabela), então os três tratamentos são planejados
-- com as mesmas estatísticas.
--
-- Os textos das consultas entre $q$ ... $q$ são cópia literal dos arquivos (sem o cabeçalho, o
-- SET SCHEMA e o ponto e vírgula final): sql/06_consultas/<categoria>/Qnn.sql para BASELINE e
-- INDICE, e algebra/Qnn.sql para ALGEBRA.
--
-- Pré-requisitos: banco criado por sql/main.sql e benchmark/01_estrutura.sql executado.
-- Uso (a partir de qualquer diretório; os \ir são relativos a este arquivo):
--   psql -d <banco> -f sql/07_otimizacao/benchmark/02_executar.sql
-- No pgAdmin: PSQL Tool conectado ao banco, \i <caminho>/02_executar.sql

\set ON_ERROR_STOP on
\set QUIET on
\pset footer off

SET search_path = eventos;

\echo '== Preparação: sem índices do Plano 2, estatísticas e mapa de visibilidade atualizados'
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;
VACUUM ANALYZE;

SELECT CAST(clock_timestamp() AS timestamp) AS dt_inicio_benchmark;

-- Q02
\echo '== Q02'
SELECT 'Q02' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q02', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       ins.cp_id_instituicao,
       ins.sg_instituicao,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscritos
FROM tbl_inscricao i
JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                AND v.dt_inicio_vinculo <= CAST(i.dt_inscricao AS date)
                                AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= CAST(i.dt_inscricao AS date))
JOIN tbl_instituicao ins ON ins.cp_id_instituicao = v.ce_instituicao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, ins.cp_id_instituicao, ins.sg_instituicao
ORDER BY ev.sg_evento, ed.ano_edicao, nr_inscritos DESC, ins.cp_id_instituicao
$q$, 20) AS vl_media_ms;

SELECT 'Q02' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q02', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       ins.cp_id_instituicao,
       ins.sg_instituicao,
       x.nr_inscritos
FROM (SELECT d.ce_edicao,
             d.ce_instituicao,
             COUNT(*) AS nr_inscritos
      FROM (SELECT i.ce_edicao,
                   v.ce_instituicao,
                   i.cp_id_inscricao
            FROM (SELECT cp_id_inscricao,
                         ce_pessoa,
                         ce_edicao,
                         CAST(dt_inscricao AS date) AS dt_inscricao
                  FROM tbl_inscricao
                  WHERE status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) i
            JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                            AND v.dt_inicio_vinculo <= i.dt_inscricao
                                            AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= i.dt_inscricao)
            GROUP BY i.ce_edicao, v.ce_instituicao, i.cp_id_inscricao) d
      GROUP BY d.ce_edicao, d.ce_instituicao) x
JOIN tbl_instituicao ins ON ins.cp_id_instituicao = x.ce_instituicao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.nr_inscritos DESC, ins.cp_id_instituicao
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q02' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q02', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       ins.cp_id_instituicao,
       ins.sg_instituicao,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscritos
FROM tbl_inscricao i
JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                AND v.dt_inicio_vinculo <= CAST(i.dt_inscricao AS date)
                                AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= CAST(i.dt_inscricao AS date))
JOIN tbl_instituicao ins ON ins.cp_id_instituicao = v.ce_instituicao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, ins.cp_id_instituicao, ins.sg_instituicao
ORDER BY ev.sg_evento, ed.ano_edicao, nr_inscritos DESC, ins.cp_id_instituicao
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q05
\echo '== Q05'
SELECT 'Q05' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q05', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       pg.tp_pagamento,
       COUNT(*) AS nr_pagamentos,
       SUM(pg.vl_pagamento) AS vl_receita
FROM tbl_pagamento pg
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE pg.status_pagamento = 'CONFIRMADO'
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria, pg.tp_pagamento
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, pg.tp_pagamento
$q$, 20) AS vl_media_ms;

SELECT 'Q05' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q05', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       x.tp_pagamento,
       x.nr_pagamentos,
       x.vl_receita
FROM (SELECT i.ce_edicao,
             i.nr_categoria,
             pg.tp_pagamento,
             COUNT(*) AS nr_pagamentos,
             SUM(pg.vl_pagamento) AS vl_receita
      FROM tbl_pagamento pg
      JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
      WHERE pg.status_pagamento = 'CONFIRMADO'
      GROUP BY i.ce_edicao, i.nr_categoria, pg.tp_pagamento) x
JOIN tbl_categoria_inscricao c ON c.ce_edicao = x.ce_edicao
                              AND c.nr_categoria = x.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, x.tp_pagamento
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q05' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q05', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       pg.tp_pagamento,
       COUNT(*) AS nr_pagamentos,
       SUM(pg.vl_pagamento) AS vl_receita
FROM tbl_pagamento pg
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE pg.status_pagamento = 'CONFIRMADO'
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria, pg.tp_pagamento
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, pg.tp_pagamento
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q09
\echo '== Q09'
SELECT 'Q09' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q09', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       COALESCE(p.uf_pessoa, '--') AS uf_pessoa,
       c.nm_categoria,
       COUNT(DISTINCT p.cp_id_pessoa) AS nr_participantes
FROM tbl_pessoa p
JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, COALESCE(p.uf_pessoa, '--'), c.nr_categoria, c.nm_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, uf_pessoa, c.nr_categoria
$q$, 20) AS vl_media_ms;

SELECT 'Q09' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q09', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.uf_pessoa,
       c.nm_categoria,
       x.nr_participantes
FROM (SELECT d.ce_edicao,
             d.nr_categoria,
             COALESCE(p.uf_pessoa, '--') AS uf_pessoa,
             COUNT(*) AS nr_participantes
      FROM (SELECT ce_edicao,
                   nr_categoria,
                   ce_pessoa
            FROM tbl_inscricao
            WHERE status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
            GROUP BY ce_edicao, nr_categoria, ce_pessoa) d
      JOIN tbl_pessoa p ON p.cp_id_pessoa = d.ce_pessoa
      GROUP BY d.ce_edicao, d.nr_categoria, COALESCE(p.uf_pessoa, '--')) x
JOIN tbl_categoria_inscricao c ON c.ce_edicao = x.ce_edicao
                              AND c.nr_categoria = x.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.uf_pessoa, c.nr_categoria
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q09' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q09', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       COALESCE(p.uf_pessoa, '--') AS uf_pessoa,
       c.nm_categoria,
       COUNT(DISTINCT p.cp_id_pessoa) AS nr_participantes
FROM tbl_pessoa p
JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, COALESCE(p.uf_pessoa, '--'), c.nr_categoria, c.nm_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, uf_pessoa, c.nr_categoria
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q16
\echo '== Q16'
SELECT 'Q16' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q16', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       it.tp_item,
       COUNT(*) AS nr_itens,
       COUNT(DISTINCT it.ce_inscricao) AS nr_inscricoes,
       SUM(CASE it.tp_item WHEN 'DESCONTO' THEN -it.vl_item ELSE it.vl_item END) AS vl_total
FROM tbl_item_financeiro it
JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE it.status_item = 'VALIDO'
GROUP BY ev.sg_evento, ed.ano_edicao, it.tp_item
ORDER BY ev.sg_evento, ed.ano_edicao, it.tp_item
$q$, 20) AS vl_media_ms;

SELECT 'Q16' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q16', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.tp_item,
       x.nr_itens,
       x.nr_inscricoes,
       x.vl_total
FROM (SELECT i.ce_edicao,
             it.tp_item,
             CAST(SUM(it.nr_itens) AS bigint) AS nr_itens,
             COUNT(*) AS nr_inscricoes,
             SUM(it.vl_total) AS vl_total
      FROM (SELECT ce_inscricao,
                   tp_item,
                   COUNT(*) AS nr_itens,
                   SUM(CASE tp_item WHEN 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_total
            FROM tbl_item_financeiro
            WHERE status_item = 'VALIDO'
            GROUP BY ce_inscricao, tp_item) it
      JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
      GROUP BY i.ce_edicao, it.tp_item) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.tp_item
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q16' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q16', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       it.tp_item,
       COUNT(*) AS nr_itens,
       COUNT(DISTINCT it.ce_inscricao) AS nr_inscricoes,
       SUM(CASE it.tp_item WHEN 'DESCONTO' THEN -it.vl_item ELSE it.vl_item END) AS vl_total
FROM tbl_item_financeiro it
JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE it.status_item = 'VALIDO'
GROUP BY ev.sg_evento, ed.ano_edicao, it.tp_item
ORDER BY ev.sg_evento, ed.ano_edicao, it.tp_item
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q17
\echo '== Q17'
SELECT 'Q17' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q17', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       pg.tp_pagamento,
       COUNT(*) AS nr_tentativas,
       SUM(CASE WHEN pg.status_pagamento = 'CONFIRMADO' THEN 1 ELSE 0 END) AS nr_confirmados,
       SUM(CASE WHEN pg.status_pagamento = 'RECUSADO' THEN 1 ELSE 0 END) AS nr_recusados,
       COUNT(DISTINCT pg.ce_inscricao) AS nr_inscricoes,
       CAST(1.0 * COUNT(*) / COUNT(DISTINCT pg.ce_inscricao) AS numeric(6,2)) AS nr_tentativas_por_inscricao
FROM tbl_pagamento pg
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, pg.tp_pagamento
ORDER BY ev.sg_evento, ed.ano_edicao, pg.tp_pagamento
$q$, 20) AS vl_media_ms;

SELECT 'Q17' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q17', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.tp_pagamento,
       x.nr_tentativas,
       x.nr_confirmados,
       x.nr_recusados,
       x.nr_inscricoes,
       CAST(1.0 * x.nr_tentativas / x.nr_inscricoes AS numeric(6,2)) AS nr_tentativas_por_inscricao
FROM (SELECT i.ce_edicao,
             pg.tp_pagamento,
             CAST(SUM(pg.nr_tentativas) AS bigint) AS nr_tentativas,
             CAST(SUM(pg.nr_confirmados) AS bigint) AS nr_confirmados,
             CAST(SUM(pg.nr_recusados) AS bigint) AS nr_recusados,
             COUNT(*) AS nr_inscricoes
      FROM (SELECT ce_inscricao,
                   tp_pagamento,
                   COUNT(*) AS nr_tentativas,
                   SUM(CASE WHEN status_pagamento = 'CONFIRMADO' THEN 1 ELSE 0 END) AS nr_confirmados,
                   SUM(CASE WHEN status_pagamento = 'RECUSADO' THEN 1 ELSE 0 END) AS nr_recusados
            FROM tbl_pagamento
            GROUP BY ce_inscricao, tp_pagamento) pg
      JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
      GROUP BY i.ce_edicao, pg.tp_pagamento) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.tp_pagamento
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q17' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q17', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       pg.tp_pagamento,
       COUNT(*) AS nr_tentativas,
       SUM(CASE WHEN pg.status_pagamento = 'CONFIRMADO' THEN 1 ELSE 0 END) AS nr_confirmados,
       SUM(CASE WHEN pg.status_pagamento = 'RECUSADO' THEN 1 ELSE 0 END) AS nr_recusados,
       COUNT(DISTINCT pg.ce_inscricao) AS nr_inscricoes,
       CAST(1.0 * COUNT(*) / COUNT(DISTINCT pg.ce_inscricao) AS numeric(6,2)) AS nr_tentativas_por_inscricao
FROM tbl_pagamento pg
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, pg.tp_pagamento
ORDER BY ev.sg_evento, ed.ano_edicao, pg.tp_pagamento
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q20
\echo '== Q20'
SELECT 'Q20' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q20', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       v.tp_vinculo,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscritos
FROM tbl_inscricao i
JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                AND v.dt_inicio_vinculo <= CAST(i.dt_inscricao AS date)
                                AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= CAST(i.dt_inscricao AS date))
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria, v.tp_vinculo
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, v.tp_vinculo
$q$, 20) AS vl_media_ms;

SELECT 'Q20' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q20', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       x.tp_vinculo,
       x.nr_inscritos
FROM (SELECT d.ce_edicao,
             d.nr_categoria,
             d.tp_vinculo,
             COUNT(*) AS nr_inscritos
      FROM (SELECT i.ce_edicao,
                   i.nr_categoria,
                   v.tp_vinculo,
                   i.cp_id_inscricao
            FROM (SELECT cp_id_inscricao,
                         ce_pessoa,
                         ce_edicao,
                         nr_categoria,
                         CAST(dt_inscricao AS date) AS dt_inscricao
                  FROM tbl_inscricao
                  WHERE status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) i
            JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                            AND v.dt_inicio_vinculo <= i.dt_inscricao
                                            AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= i.dt_inscricao)
            GROUP BY i.ce_edicao, i.nr_categoria, v.tp_vinculo, i.cp_id_inscricao) d
      GROUP BY d.ce_edicao, d.nr_categoria, d.tp_vinculo) x
JOIN tbl_categoria_inscricao c ON c.ce_edicao = x.ce_edicao
                              AND c.nr_categoria = x.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, x.tp_vinculo
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q20' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q20', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       v.tp_vinculo,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscritos
FROM tbl_inscricao i
JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                AND v.dt_inicio_vinculo <= CAST(i.dt_inscricao AS date)
                                AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= CAST(i.dt_inscricao AS date))
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria, v.tp_vinculo
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, v.tp_vinculo
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q24
\echo '== Q24'
SELECT 'Q24' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q24', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       t.nm_termo,
       t.nr_versao,
       COUNT(*) AS nr_respostas,
       SUM(CASE WHEN rt.ind_aceite THEN 1 ELSE 0 END) AS nr_aceites,
       CAST(100.0 * SUM(CASE WHEN rt.ind_aceite THEN 1 ELSE 0 END) / COUNT(*) AS numeric(5,2)) AS pc_aceite
FROM tbl_resposta_termo rt
JOIN tbl_termo t ON t.cp_id_termo = rt.ce_termo
JOIN tbl_inscricao i ON i.cp_id_inscricao = rt.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, t.cp_id_termo, t.nm_termo, t.nr_versao
ORDER BY ev.sg_evento, ed.ano_edicao, t.nm_termo, t.nr_versao
$q$, 20) AS vl_media_ms;

SELECT 'Q24' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q24', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       t.nm_termo,
       t.nr_versao,
       x.nr_respostas,
       x.nr_aceites,
       CAST(100.0 * x.nr_aceites / x.nr_respostas AS numeric(5,2)) AS pc_aceite
FROM (SELECT i.ce_edicao,
             rt.ce_termo,
             COUNT(*) AS nr_respostas,
             SUM(CASE WHEN rt.ind_aceite THEN 1 ELSE 0 END) AS nr_aceites
      FROM tbl_resposta_termo rt
      JOIN tbl_inscricao i ON i.cp_id_inscricao = rt.ce_inscricao
      GROUP BY i.ce_edicao, rt.ce_termo) x
JOIN tbl_termo t ON t.cp_id_termo = x.ce_termo
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, t.nm_termo, t.nr_versao
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q24' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q24', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       t.nm_termo,
       t.nr_versao,
       COUNT(*) AS nr_respostas,
       SUM(CASE WHEN rt.ind_aceite THEN 1 ELSE 0 END) AS nr_aceites,
       CAST(100.0 * SUM(CASE WHEN rt.ind_aceite THEN 1 ELSE 0 END) / COUNT(*) AS numeric(5,2)) AS pc_aceite
FROM tbl_resposta_termo rt
JOIN tbl_termo t ON t.cp_id_termo = rt.ce_termo
JOIN tbl_inscricao i ON i.cp_id_inscricao = rt.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, t.cp_id_termo, t.nm_termo, t.nr_versao
ORDER BY ev.sg_evento, ed.ano_edicao, t.nm_termo, t.nr_versao
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q26
\echo '== Q26'
SELECT 'Q26' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q26', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       au.tp_operacao,
       EXTRACT(YEAR FROM au.dt_operacao) AS nr_ano,
       EXTRACT(MONTH FROM au.dt_operacao) AS nr_mes,
       COUNT(*) AS nr_operacoes,
       COUNT(DISTINCT au.cd_registro) AS nr_inscricoes
FROM tbl_auditoria au
JOIN tbl_inscricao i ON i.cp_id_inscricao = au.cd_registro
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE au.nm_tabela = 'tbl_inscricao'
GROUP BY ev.sg_evento, ed.ano_edicao, au.tp_operacao, EXTRACT(YEAR FROM au.dt_operacao), EXTRACT(MONTH FROM au.dt_operacao)
ORDER BY ev.sg_evento, ed.ano_edicao, nr_ano, nr_mes, au.tp_operacao
$q$, 20) AS vl_media_ms;

SELECT 'Q26' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q26', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.tp_operacao,
       x.nr_ano,
       x.nr_mes,
       x.nr_operacoes,
       x.nr_inscricoes
FROM (SELECT i.ce_edicao,
             a.tp_operacao,
             a.nr_ano,
             a.nr_mes,
             CAST(SUM(a.nr_operacoes) AS bigint) AS nr_operacoes,
             COUNT(*) AS nr_inscricoes
      FROM (SELECT cd_registro,
                   tp_operacao,
                   EXTRACT(YEAR FROM dt_operacao) AS nr_ano,
                   EXTRACT(MONTH FROM dt_operacao) AS nr_mes,
                   COUNT(*) AS nr_operacoes
            FROM tbl_auditoria
            WHERE nm_tabela = 'tbl_inscricao'
            GROUP BY cd_registro, tp_operacao, EXTRACT(YEAR FROM dt_operacao), EXTRACT(MONTH FROM dt_operacao)) a
      JOIN tbl_inscricao i ON i.cp_id_inscricao = a.cd_registro
      GROUP BY i.ce_edicao, a.tp_operacao, a.nr_ano, a.nr_mes) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.nr_ano, x.nr_mes, x.tp_operacao
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q26' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q26', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       au.tp_operacao,
       EXTRACT(YEAR FROM au.dt_operacao) AS nr_ano,
       EXTRACT(MONTH FROM au.dt_operacao) AS nr_mes,
       COUNT(*) AS nr_operacoes,
       COUNT(DISTINCT au.cd_registro) AS nr_inscricoes
FROM tbl_auditoria au
JOIN tbl_inscricao i ON i.cp_id_inscricao = au.cd_registro
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE au.nm_tabela = 'tbl_inscricao'
GROUP BY ev.sg_evento, ed.ano_edicao, au.tp_operacao, EXTRACT(YEAR FROM au.dt_operacao), EXTRACT(MONTH FROM au.dt_operacao)
ORDER BY ev.sg_evento, ed.ano_edicao, nr_ano, nr_mes, au.tp_operacao
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q28
\echo '== Q28'
SELECT 'Q28' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q28', 'BASELINE', $q$

SELECT x.sg_evento,
       x.pais_pessoa,
       CASE
           WHEN x.nr_idade IS NULL THEN 'N/I'
           WHEN x.nr_idade < 25 THEN '00-24'
           WHEN x.nr_idade < 35 THEN '25-34'
           WHEN x.nr_idade < 45 THEN '35-44'
           WHEN x.nr_idade < 60 THEN '45-59'
           ELSE '60+'
       END AS faixa_etaria,
       COUNT(DISTINCT x.cp_id_pessoa) AS nr_participantes
FROM (SELECT ev.sg_evento,
             p.cp_id_pessoa,
             p.pais_pessoa,
             EXTRACT(YEAR FROM ed.dt_inicio_evento) - EXTRACT(YEAR FROM p.dt_nascimento)
               - CASE WHEN EXTRACT(MONTH FROM ed.dt_inicio_evento) * 100 + EXTRACT(DAY FROM ed.dt_inicio_evento)
                         < EXTRACT(MONTH FROM p.dt_nascimento) * 100 + EXTRACT(DAY FROM p.dt_nascimento)
                      THEN 1 ELSE 0 END AS nr_idade
      FROM tbl_pessoa p
      JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) x
GROUP BY x.sg_evento, x.pais_pessoa,
         CASE
             WHEN x.nr_idade IS NULL THEN 'N/I'
             WHEN x.nr_idade < 25 THEN '00-24'
             WHEN x.nr_idade < 35 THEN '25-34'
             WHEN x.nr_idade < 45 THEN '35-44'
             WHEN x.nr_idade < 60 THEN '45-59'
             ELSE '60+'
         END
ORDER BY x.sg_evento, x.pais_pessoa, faixa_etaria
$q$, 20) AS vl_media_ms;

SELECT 'Q28' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q28', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       y.pais_pessoa,
       y.faixa_etaria,
       COUNT(*) AS nr_participantes
FROM (SELECT x.ce_evento,
             x.pais_pessoa,
             CASE
                 WHEN x.nr_idade IS NULL THEN 'N/I'
                 WHEN x.nr_idade < 25 THEN '00-24'
                 WHEN x.nr_idade < 35 THEN '25-34'
                 WHEN x.nr_idade < 45 THEN '35-44'
                 WHEN x.nr_idade < 60 THEN '45-59'
                 ELSE '60+'
             END AS faixa_etaria,
             x.cp_id_pessoa
      FROM (SELECT ed.ce_evento,
                   p.cp_id_pessoa,
                   p.pais_pessoa,
                   EXTRACT(YEAR FROM ed.dt_inicio_evento) - EXTRACT(YEAR FROM p.dt_nascimento)
                     - CASE WHEN EXTRACT(MONTH FROM ed.dt_inicio_evento) * 100 + EXTRACT(DAY FROM ed.dt_inicio_evento)
                               < EXTRACT(MONTH FROM p.dt_nascimento) * 100 + EXTRACT(DAY FROM p.dt_nascimento)
                            THEN 1 ELSE 0 END AS nr_idade
            FROM tbl_inscricao i
            JOIN tbl_pessoa p ON p.cp_id_pessoa = i.ce_pessoa
            JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
            WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
            GROUP BY ed.ce_evento, p.cp_id_pessoa, p.pais_pessoa, ed.dt_inicio_evento, p.dt_nascimento) x
      GROUP BY x.ce_evento,
               x.pais_pessoa,
               CASE
                   WHEN x.nr_idade IS NULL THEN 'N/I'
                   WHEN x.nr_idade < 25 THEN '00-24'
                   WHEN x.nr_idade < 35 THEN '25-34'
                   WHEN x.nr_idade < 45 THEN '35-44'
                   WHEN x.nr_idade < 60 THEN '45-59'
                   ELSE '60+'
               END,
               x.cp_id_pessoa) y
JOIN tbl_evento ev ON ev.cp_id_evento = y.ce_evento
GROUP BY ev.sg_evento, y.pais_pessoa, y.faixa_etaria
ORDER BY ev.sg_evento, y.pais_pessoa, y.faixa_etaria
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q28' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q28', 'INDICE', $q$

SELECT x.sg_evento,
       x.pais_pessoa,
       CASE
           WHEN x.nr_idade IS NULL THEN 'N/I'
           WHEN x.nr_idade < 25 THEN '00-24'
           WHEN x.nr_idade < 35 THEN '25-34'
           WHEN x.nr_idade < 45 THEN '35-44'
           WHEN x.nr_idade < 60 THEN '45-59'
           ELSE '60+'
       END AS faixa_etaria,
       COUNT(DISTINCT x.cp_id_pessoa) AS nr_participantes
FROM (SELECT ev.sg_evento,
             p.cp_id_pessoa,
             p.pais_pessoa,
             EXTRACT(YEAR FROM ed.dt_inicio_evento) - EXTRACT(YEAR FROM p.dt_nascimento)
               - CASE WHEN EXTRACT(MONTH FROM ed.dt_inicio_evento) * 100 + EXTRACT(DAY FROM ed.dt_inicio_evento)
                         < EXTRACT(MONTH FROM p.dt_nascimento) * 100 + EXTRACT(DAY FROM p.dt_nascimento)
                      THEN 1 ELSE 0 END AS nr_idade
      FROM tbl_pessoa p
      JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) x
GROUP BY x.sg_evento, x.pais_pessoa,
         CASE
             WHEN x.nr_idade IS NULL THEN 'N/I'
             WHEN x.nr_idade < 25 THEN '00-24'
             WHEN x.nr_idade < 35 THEN '25-34'
             WHEN x.nr_idade < 45 THEN '35-44'
             WHEN x.nr_idade < 60 THEN '45-59'
             ELSE '60+'
         END
ORDER BY x.sg_evento, x.pais_pessoa, faixa_etaria
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q30
\echo '== Q30'
SELECT 'Q30' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q30', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria AS nm_categoria_atual,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscricoes,
       COUNT(DISTINCT it.ce_inscricao) AS nr_inscricoes_com_substituicao,
       COUNT(it.nr_item) AS nr_itens_substituidos,
       COALESCE(SUM(it.vl_item), 0) AS vl_historico
FROM tbl_categoria_inscricao c
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN tbl_inscricao i ON i.ce_edicao = c.ce_edicao
                         AND i.nr_categoria = c.nr_categoria
LEFT JOIN tbl_item_financeiro it ON it.ce_inscricao = i.cp_id_inscricao
                                AND it.status_item = 'SUBSTITUIDO'
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria
$q$, 20) AS vl_media_ms;

SELECT 'Q30' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q30', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria AS nm_categoria_atual,
       COALESCE(x.nr_inscricoes, 0) AS nr_inscricoes,
       COALESCE(x.nr_inscricoes_com_substituicao, 0) AS nr_inscricoes_com_substituicao,
       COALESCE(x.nr_itens_substituidos, 0) AS nr_itens_substituidos,
       COALESCE(x.vl_historico, 0) AS vl_historico
FROM tbl_categoria_inscricao c
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT i.ce_edicao,
                  i.nr_categoria,
                  COUNT(*) AS nr_inscricoes,
                  COUNT(it.ce_inscricao) AS nr_inscricoes_com_substituicao,
                  CAST(SUM(COALESCE(it.nr_itens, 0)) AS bigint) AS nr_itens_substituidos,
                  SUM(it.vl_historico) AS vl_historico
           FROM tbl_inscricao i
           LEFT JOIN (SELECT ce_inscricao,
                             COUNT(*) AS nr_itens,
                             SUM(vl_item) AS vl_historico
                      FROM tbl_item_financeiro
                      WHERE status_item = 'SUBSTITUIDO'
                      GROUP BY ce_inscricao) it ON it.ce_inscricao = i.cp_id_inscricao
           GROUP BY i.ce_edicao, i.nr_categoria) x ON x.ce_edicao = c.ce_edicao
                                                  AND x.nr_categoria = c.nr_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q30' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q30', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria AS nm_categoria_atual,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscricoes,
       COUNT(DISTINCT it.ce_inscricao) AS nr_inscricoes_com_substituicao,
       COUNT(it.nr_item) AS nr_itens_substituidos,
       COALESCE(SUM(it.vl_item), 0) AS vl_historico
FROM tbl_categoria_inscricao c
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN tbl_inscricao i ON i.ce_edicao = c.ce_edicao
                         AND i.nr_categoria = c.nr_categoria
LEFT JOIN tbl_item_financeiro it ON it.ce_inscricao = i.cp_id_inscricao
                                AND it.status_item = 'SUBSTITUIDO'
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q31
\echo '== Q31'
SELECT 'Q31' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q31', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       COUNT(i.cp_id_inscricao) AS nr_inscricoes,
       SUM(COALESCE(pg.nr_pagamentos, 0)) AS nr_pagamentos,
       SUM(COALESCE(dv.vl_devido, 0)) AS vl_devido,
       SUM(COALESCE(pg.vl_bruto, 0)) AS vl_receita_bruta,
       SUM(COALESCE(pg.vl_reembolso, 0)) AS vl_reembolsado,
       SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0)) AS vl_receita_liquida,
       CAST(100.0 * SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0))
            / NULLIF(SUM(SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0)))
                       OVER (PARTITION BY ev.cp_id_evento), 0) AS numeric(5,2)) AS pc_no_evento
FROM tbl_inscricao i
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT ce_inscricao,
                  COUNT(*) AS nr_pagamentos,
                  SUM(vl_pagamento) AS vl_bruto,
                  SUM(COALESCE(vl_reembolso, 0)) AS vl_reembolso
           FROM tbl_pagamento
           WHERE status_pagamento IN ('CONFIRMADO', 'ESTORNADO')
           GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
LEFT JOIN (SELECT ce_inscricao,
                  SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
           FROM tbl_item_financeiro
           WHERE status_item = 'VALIDO'
           GROUP BY ce_inscricao) dv ON dv.ce_inscricao = i.cp_id_inscricao
GROUP BY ev.cp_id_evento, ev.sg_evento, ed.cp_id_edicao, ed.ano_edicao
ORDER BY ev.sg_evento, ed.ano_edicao
$q$, 20) AS vl_media_ms;

SELECT 'Q31' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q31', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       n.nr_inscricoes,
       CAST(COALESCE(pg.nr_pagamentos, 0) AS numeric) AS nr_pagamentos,
       COALESCE(dv.vl_devido, 0) AS vl_devido,
       COALESCE(pg.vl_bruto, 0) AS vl_receita_bruta,
       COALESCE(pg.vl_reembolso, 0) AS vl_reembolsado,
       COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0) AS vl_receita_liquida,
       CAST(100.0 * (COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0))
            / NULLIF(SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0))
                       OVER (PARTITION BY ed.ce_evento), 0) AS numeric(5,2)) AS pc_no_evento
FROM (SELECT ce_edicao,
             COUNT(*) AS nr_inscricoes
      FROM tbl_inscricao
      GROUP BY ce_edicao) n
LEFT JOIN (SELECT i.ce_edicao,
                  COUNT(*) AS nr_pagamentos,
                  SUM(p.vl_pagamento) AS vl_bruto,
                  SUM(COALESCE(p.vl_reembolso, 0)) AS vl_reembolso
           FROM tbl_pagamento p
           JOIN tbl_inscricao i ON i.cp_id_inscricao = p.ce_inscricao
           WHERE p.status_pagamento IN ('CONFIRMADO', 'ESTORNADO')
           GROUP BY i.ce_edicao) pg ON pg.ce_edicao = n.ce_edicao
LEFT JOIN (SELECT i.ce_edicao,
                  SUM(CASE WHEN it.tp_item = 'DESCONTO' THEN -it.vl_item ELSE it.vl_item END) AS vl_devido
           FROM tbl_item_financeiro it
           JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
           WHERE it.status_item = 'VALIDO'
           GROUP BY i.ce_edicao) dv ON dv.ce_edicao = n.ce_edicao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = n.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q31' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q31', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       COUNT(i.cp_id_inscricao) AS nr_inscricoes,
       SUM(COALESCE(pg.nr_pagamentos, 0)) AS nr_pagamentos,
       SUM(COALESCE(dv.vl_devido, 0)) AS vl_devido,
       SUM(COALESCE(pg.vl_bruto, 0)) AS vl_receita_bruta,
       SUM(COALESCE(pg.vl_reembolso, 0)) AS vl_reembolsado,
       SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0)) AS vl_receita_liquida,
       CAST(100.0 * SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0))
            / NULLIF(SUM(SUM(COALESCE(pg.vl_bruto, 0) - COALESCE(pg.vl_reembolso, 0)))
                       OVER (PARTITION BY ev.cp_id_evento), 0) AS numeric(5,2)) AS pc_no_evento
FROM tbl_inscricao i
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT ce_inscricao,
                  COUNT(*) AS nr_pagamentos,
                  SUM(vl_pagamento) AS vl_bruto,
                  SUM(COALESCE(vl_reembolso, 0)) AS vl_reembolso
           FROM tbl_pagamento
           WHERE status_pagamento IN ('CONFIRMADO', 'ESTORNADO')
           GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
LEFT JOIN (SELECT ce_inscricao,
                  SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
           FROM tbl_item_financeiro
           WHERE status_item = 'VALIDO'
           GROUP BY ce_inscricao) dv ON dv.ce_inscricao = i.cp_id_inscricao
GROUP BY ev.cp_id_evento, ev.sg_evento, ed.cp_id_edicao, ed.ano_edicao
ORDER BY ev.sg_evento, ed.ano_edicao
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q32
\echo '== Q32'
SELECT 'Q32' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q32', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       s.status_inscricao,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN s.status_inscricao IN ('PAGA', 'CONCLUIDA')
                 AND s.vl_pago < s.vl_devido THEN 1 ELSE 0 END) AS nr_quitada_sem_pagamento,
       SUM(CASE WHEN s.status_inscricao = 'AGUARDANDO_PAGAMENTO'
                 AND s.vl_devido > 0 AND s.vl_pago >= s.vl_devido THEN 1 ELSE 0 END) AS nr_aguardando_ja_paga
FROM (SELECT i.cp_id_inscricao,
             i.ce_edicao,
             i.status_inscricao,
             COALESCE((SELECT SUM(CASE WHEN it.tp_item = 'DESCONTO' THEN -it.vl_item ELSE it.vl_item END)
                       FROM tbl_item_financeiro it
                       WHERE it.ce_inscricao = i.cp_id_inscricao
                         AND it.status_item = 'VALIDO'), 0) AS vl_devido,
             COALESCE((SELECT SUM(pg.vl_pagamento)
                       FROM tbl_pagamento pg
                       WHERE pg.ce_inscricao = i.cp_id_inscricao
                         AND pg.status_pagamento = 'CONFIRMADO'), 0) AS vl_pago
      FROM tbl_inscricao i
      WHERE i.status_inscricao IN ('PAGA', 'CONCLUIDA', 'AGUARDANDO_PAGAMENTO')) s
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = s.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, s.status_inscricao
ORDER BY ev.sg_evento, ed.ano_edicao, s.status_inscricao
$q$, 20) AS vl_media_ms;

SELECT 'Q32' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q32', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       s.status_inscricao,
       s.nr_inscricoes,
       s.nr_quitada_sem_pagamento,
       s.nr_aguardando_ja_paga
FROM (SELECT i.ce_edicao,
             i.status_inscricao,
             COUNT(*) AS nr_inscricoes,
             SUM(CASE WHEN i.status_inscricao IN ('PAGA', 'CONCLUIDA')
                       AND COALESCE(pg.vl_pago, 0) < COALESCE(dv.vl_devido, 0) THEN 1 ELSE 0 END) AS nr_quitada_sem_pagamento,
             SUM(CASE WHEN i.status_inscricao = 'AGUARDANDO_PAGAMENTO'
                       AND COALESCE(dv.vl_devido, 0) > 0
                       AND COALESCE(pg.vl_pago, 0) >= COALESCE(dv.vl_devido, 0) THEN 1 ELSE 0 END) AS nr_aguardando_ja_paga
      FROM tbl_inscricao i
      LEFT JOIN (SELECT ce_inscricao,
                        SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
                 FROM tbl_item_financeiro
                 WHERE status_item = 'VALIDO'
                 GROUP BY ce_inscricao) dv ON dv.ce_inscricao = i.cp_id_inscricao
      LEFT JOIN (SELECT ce_inscricao,
                        SUM(vl_pagamento) AS vl_pago
                 FROM tbl_pagamento
                 WHERE status_pagamento = 'CONFIRMADO'
                 GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
      WHERE i.status_inscricao IN ('PAGA', 'CONCLUIDA', 'AGUARDANDO_PAGAMENTO')
      GROUP BY i.ce_edicao, i.status_inscricao) s
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = s.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, s.status_inscricao
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q32' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q32', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       s.status_inscricao,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN s.status_inscricao IN ('PAGA', 'CONCLUIDA')
                 AND s.vl_pago < s.vl_devido THEN 1 ELSE 0 END) AS nr_quitada_sem_pagamento,
       SUM(CASE WHEN s.status_inscricao = 'AGUARDANDO_PAGAMENTO'
                 AND s.vl_devido > 0 AND s.vl_pago >= s.vl_devido THEN 1 ELSE 0 END) AS nr_aguardando_ja_paga
FROM (SELECT i.cp_id_inscricao,
             i.ce_edicao,
             i.status_inscricao,
             COALESCE((SELECT SUM(CASE WHEN it.tp_item = 'DESCONTO' THEN -it.vl_item ELSE it.vl_item END)
                       FROM tbl_item_financeiro it
                       WHERE it.ce_inscricao = i.cp_id_inscricao
                         AND it.status_item = 'VALIDO'), 0) AS vl_devido,
             COALESCE((SELECT SUM(pg.vl_pagamento)
                       FROM tbl_pagamento pg
                       WHERE pg.ce_inscricao = i.cp_id_inscricao
                         AND pg.status_pagamento = 'CONFIRMADO'), 0) AS vl_pago
      FROM tbl_inscricao i
      WHERE i.status_inscricao IN ('PAGA', 'CONCLUIDA', 'AGUARDANDO_PAGAMENTO')) s
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = s.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, s.status_inscricao
ORDER BY ev.sg_evento, ed.ano_edicao, s.status_inscricao
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q35
\echo '== Q35'
SELECT 'Q35' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q35', 'BASELINE', $q$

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
ORDER BY ev.sg_evento, ed.ano_edicao, ds_motivo
$q$, 20) AS vl_media_ms;

SELECT 'Q35' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q35', 'ALGEBRA', $q$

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
ORDER BY ev.sg_evento, x.ano_edicao, x.ds_motivo
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q35' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q35', 'INDICE', $q$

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
ORDER BY ev.sg_evento, ed.ano_edicao, ds_motivo
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q38
\echo '== Q38'
SELECT 'Q38' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q38', 'BASELINE', $q$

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
ORDER BY ind_acima_limite DESC, ins.sg_instituicao, b.cp_id_beneficio, ev.sg_evento, ed.ano_edicao
$q$, 20) AS vl_media_ms;

SELECT 'Q38' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q38', 'ALGEBRA', $q$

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
ORDER BY ind_acima_limite DESC, ins.sg_instituicao, b.cp_id_beneficio, ev.sg_evento, ed.ano_edicao
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q38' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q38', 'INDICE', $q$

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
ORDER BY ind_acima_limite DESC, ins.sg_instituicao, b.cp_id_beneficio, ev.sg_evento, ed.ano_edicao
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q40
\echo '== Q40'
SELECT 'Q40' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q40', 'BASELINE', $q$

SELECT r.sg_evento,
       r.ano_edicao,
       r.nr_posicao,
       r.cp_id_inscricao,
       r.nm_categoria,
       r.status_inscricao,
       r.nr_alteracoes,
       r.dt_ultima_alteracao
FROM (SELECT ev.sg_evento,
             ed.ano_edicao,
             i.cp_id_inscricao,
             c.nm_categoria,
             i.status_inscricao,
             a.nr_alteracoes,
             a.dt_ultima_alteracao,
             ROW_NUMBER() OVER (PARTITION BY i.ce_edicao
                                ORDER BY a.nr_alteracoes DESC, i.cp_id_inscricao) AS nr_posicao
      FROM (SELECT cd_registro,
                   COUNT(*) AS nr_alteracoes,
                   MAX(dt_operacao) AS dt_ultima_alteracao
            FROM tbl_auditoria
            WHERE nm_tabela = 'tbl_inscricao'
              AND tp_operacao = 'UPDATE'
            GROUP BY cd_registro) a
      JOIN tbl_inscricao i ON i.cp_id_inscricao = a.cd_registro
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                                    AND c.nr_categoria = i.nr_categoria) r
WHERE r.nr_posicao <= 5
ORDER BY r.sg_evento, r.ano_edicao, r.nr_posicao
$q$, 20) AS vl_media_ms;

SELECT 'Q40' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q40', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       r.nr_posicao,
       r.cp_id_inscricao,
       c.nm_categoria,
       r.status_inscricao,
       r.nr_alteracoes,
       r.dt_ultima_alteracao
FROM (SELECT i.ce_edicao,
             i.nr_categoria,
             i.cp_id_inscricao,
             i.status_inscricao,
             a.nr_alteracoes,
             a.dt_ultima_alteracao,
             ROW_NUMBER() OVER (PARTITION BY i.ce_edicao
                                ORDER BY a.nr_alteracoes DESC, i.cp_id_inscricao) AS nr_posicao
      FROM (SELECT cd_registro,
                   COUNT(*) AS nr_alteracoes,
                   MAX(dt_operacao) AS dt_ultima_alteracao
            FROM tbl_auditoria
            WHERE nm_tabela = 'tbl_inscricao'
              AND tp_operacao = 'UPDATE'
            GROUP BY cd_registro) a
      JOIN tbl_inscricao i ON i.cp_id_inscricao = a.cd_registro) r
JOIN tbl_categoria_inscricao c ON c.ce_edicao = r.ce_edicao
                              AND c.nr_categoria = r.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = r.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE r.nr_posicao <= 5
ORDER BY ev.sg_evento, ed.ano_edicao, r.nr_posicao
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q40' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q40', 'INDICE', $q$

SELECT r.sg_evento,
       r.ano_edicao,
       r.nr_posicao,
       r.cp_id_inscricao,
       r.nm_categoria,
       r.status_inscricao,
       r.nr_alteracoes,
       r.dt_ultima_alteracao
FROM (SELECT ev.sg_evento,
             ed.ano_edicao,
             i.cp_id_inscricao,
             c.nm_categoria,
             i.status_inscricao,
             a.nr_alteracoes,
             a.dt_ultima_alteracao,
             ROW_NUMBER() OVER (PARTITION BY i.ce_edicao
                                ORDER BY a.nr_alteracoes DESC, i.cp_id_inscricao) AS nr_posicao
      FROM (SELECT cd_registro,
                   COUNT(*) AS nr_alteracoes,
                   MAX(dt_operacao) AS dt_ultima_alteracao
            FROM tbl_auditoria
            WHERE nm_tabela = 'tbl_inscricao'
              AND tp_operacao = 'UPDATE'
            GROUP BY cd_registro) a
      JOIN tbl_inscricao i ON i.cp_id_inscricao = a.cd_registro
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                                    AND c.nr_categoria = i.nr_categoria) r
WHERE r.nr_posicao <= 5
ORDER BY r.sg_evento, r.ano_edicao, r.nr_posicao
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q42
\echo '== Q42'
SELECT 'Q42' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q42', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN i.status_inscricao = 'EXPIRADA' THEN 1 ELSE 0 END) AS nr_expiradas,
       CAST(100.0 * SUM(CASE WHEN i.status_inscricao = 'EXPIRADA' THEN 1 ELSE 0 END) / COUNT(*) AS numeric(5,2)) AS pc_expiracao,
       SUM(CASE WHEN i.status_inscricao = 'EXPIRADA'
                 AND EXISTS (SELECT 1
                             FROM tbl_inscricao i2
                             WHERE i2.ce_pessoa = i.ce_pessoa
                               AND i2.ce_edicao = i.ce_edicao
                               AND i2.dt_inscricao > i.dt_inscricao)
                THEN 1 ELSE 0 END) AS nr_expiradas_reinscritas
FROM tbl_inscricao i
JOIN tbl_faixa_inscricao f ON f.ce_edicao = i.ce_edicao
                          AND f.nr_faixa = i.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = f.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, f.nr_faixa, f.nm_faixa
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa
$q$, 20) AS vl_media_ms;

SELECT 'Q42' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q42', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       n.nr_inscricoes,
       n.nr_expiradas,
       CAST(100.0 * n.nr_expiradas / n.nr_inscricoes AS numeric(5,2)) AS pc_expiracao,
       COALESCE(r.nr_expiradas_reinscritas, 0) AS nr_expiradas_reinscritas
FROM (SELECT ce_edicao,
             nr_faixa,
             COUNT(*) AS nr_inscricoes,
             SUM(CASE WHEN status_inscricao = 'EXPIRADA' THEN 1 ELSE 0 END) AS nr_expiradas
      FROM tbl_inscricao
      GROUP BY ce_edicao, nr_faixa) n
LEFT JOIN (SELECT e.ce_edicao,
                  e.nr_faixa,
                  COUNT(*) AS nr_expiradas_reinscritas
           FROM tbl_inscricao e
           WHERE e.status_inscricao = 'EXPIRADA'
             AND EXISTS (SELECT 1
                         FROM tbl_inscricao i2
                         WHERE i2.ce_pessoa = e.ce_pessoa
                           AND i2.ce_edicao = e.ce_edicao
                           AND i2.dt_inscricao > e.dt_inscricao)
           GROUP BY e.ce_edicao, e.nr_faixa) r ON r.ce_edicao = n.ce_edicao
                                              AND r.nr_faixa = n.nr_faixa
JOIN tbl_faixa_inscricao f ON f.ce_edicao = n.ce_edicao
                          AND f.nr_faixa = n.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = f.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q42' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q42', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN i.status_inscricao = 'EXPIRADA' THEN 1 ELSE 0 END) AS nr_expiradas,
       CAST(100.0 * SUM(CASE WHEN i.status_inscricao = 'EXPIRADA' THEN 1 ELSE 0 END) / COUNT(*) AS numeric(5,2)) AS pc_expiracao,
       SUM(CASE WHEN i.status_inscricao = 'EXPIRADA'
                 AND EXISTS (SELECT 1
                             FROM tbl_inscricao i2
                             WHERE i2.ce_pessoa = i.ce_pessoa
                               AND i2.ce_edicao = i.ce_edicao
                               AND i2.dt_inscricao > i.dt_inscricao)
                THEN 1 ELSE 0 END) AS nr_expiradas_reinscritas
FROM tbl_inscricao i
JOIN tbl_faixa_inscricao f ON f.ce_edicao = i.ce_edicao
                          AND f.nr_faixa = i.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = f.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, f.nr_faixa, f.nm_faixa
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q43
\echo '== Q43'
SELECT 'Q43' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q43', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       a.nr_atividade,
       a.nm_atividade,
       a.nr_capacidade,
       COUNT(*) AS nr_expiradas,
       SUM(CASE WHEN EXISTS (SELECT 1
                             FROM tbl_inscricao_atividade ia2
                             WHERE ia2.ce_edicao_atividade = ia.ce_edicao_atividade
                               AND ia2.nr_atividade = ia.nr_atividade
                               AND ia2.dt_inclusao > COALESCE(ia.dt_expira_reserva, ia.dt_inclusao)
                               AND ia2.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA'))
                THEN 1 ELSE 0 END) AS nr_expiradas_com_selecao_posterior
FROM tbl_inscricao_atividade ia
JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade
                    AND a.nr_atividade = ia.nr_atividade
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE ia.status_inscricao_atividade = 'EXPIRADA'
GROUP BY ev.sg_evento, ed.ano_edicao, a.nr_atividade, a.nm_atividade, a.nr_capacidade
ORDER BY ev.sg_evento, ed.ano_edicao, a.nr_atividade
$q$, 20) AS vl_media_ms;

SELECT 'Q43' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q43', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       a.nr_atividade,
       a.nm_atividade,
       a.nr_capacidade,
       n.nr_expiradas,
       COALESCE(r.nr_expiradas_com_selecao_posterior, 0) AS nr_expiradas_com_selecao_posterior
FROM (SELECT ce_edicao_atividade,
             nr_atividade,
             COUNT(*) AS nr_expiradas
      FROM tbl_inscricao_atividade
      WHERE status_inscricao_atividade = 'EXPIRADA'
      GROUP BY ce_edicao_atividade, nr_atividade) n
LEFT JOIN (SELECT ia.ce_edicao_atividade,
                  ia.nr_atividade,
                  COUNT(*) AS nr_expiradas_com_selecao_posterior
           FROM tbl_inscricao_atividade ia
           WHERE ia.status_inscricao_atividade = 'EXPIRADA'
             AND EXISTS (SELECT 1
                         FROM tbl_inscricao_atividade ia2
                         WHERE ia2.ce_edicao_atividade = ia.ce_edicao_atividade
                           AND ia2.nr_atividade = ia.nr_atividade
                           AND ia2.dt_inclusao > COALESCE(ia.dt_expira_reserva, ia.dt_inclusao)
                           AND ia2.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA'))
           GROUP BY ia.ce_edicao_atividade, ia.nr_atividade) r ON r.ce_edicao_atividade = n.ce_edicao_atividade
                                                              AND r.nr_atividade = n.nr_atividade
JOIN tbl_atividade a ON a.ce_edicao = n.ce_edicao_atividade
                    AND a.nr_atividade = n.nr_atividade
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, a.nr_atividade
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q43' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q43', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       a.nr_atividade,
       a.nm_atividade,
       a.nr_capacidade,
       COUNT(*) AS nr_expiradas,
       SUM(CASE WHEN EXISTS (SELECT 1
                             FROM tbl_inscricao_atividade ia2
                             WHERE ia2.ce_edicao_atividade = ia.ce_edicao_atividade
                               AND ia2.nr_atividade = ia.nr_atividade
                               AND ia2.dt_inclusao > COALESCE(ia.dt_expira_reserva, ia.dt_inclusao)
                               AND ia2.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA'))
                THEN 1 ELSE 0 END) AS nr_expiradas_com_selecao_posterior
FROM tbl_inscricao_atividade ia
JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade
                    AND a.nr_atividade = ia.nr_atividade
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE ia.status_inscricao_atividade = 'EXPIRADA'
GROUP BY ev.sg_evento, ed.ano_edicao, a.nr_atividade, a.nm_atividade, a.nr_capacidade
ORDER BY ev.sg_evento, ed.ano_edicao, a.nr_atividade
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q44
\echo '== Q44'
SELECT 'Q44' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q44', 'BASELINE', $q$

SELECT x.sg_evento,
       x.ano_edicao,
       x.pc_reembolso,
       x.nr_dias_limite_reembolso,
       CASE
           WHEN x.vl_reembolso = x.vl_esperado THEN 'CONFORME'
           WHEN x.vl_reembolso > x.vl_esperado THEN 'ACIMA_DA_POLITICA'
           ELSE 'ABAIXO_DA_POLITICA'
       END AS situacao,
       COUNT(*) AS nr_estornos,
       SUM(x.vl_reembolso) AS vl_reembolsado,
       SUM(x.vl_esperado) AS vl_esperado,
       SUM(x.vl_reembolso - x.vl_esperado) AS vl_diferenca
FROM (SELECT ev.sg_evento,
             ed.ano_edicao,
             ed.pc_reembolso,
             ed.nr_dias_limite_reembolso,
             COALESCE(pg.vl_reembolso, 0) AS vl_reembolso,
             CASE
                 WHEN COALESCE(i.dt_cancelamento, pg.dt_reembolso)
                      <= ed.dt_inicio_evento - ed.nr_dias_limite_reembolso * INTERVAL '1' DAY
                 THEN CAST(pg.vl_pagamento * ed.pc_reembolso / 100 AS numeric(10,2))
                 ELSE 0
             END AS vl_esperado
      FROM tbl_pagamento pg
      JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      WHERE pg.status_pagamento = 'ESTORNADO') x
GROUP BY x.sg_evento, x.ano_edicao, x.pc_reembolso, x.nr_dias_limite_reembolso,
         CASE
             WHEN x.vl_reembolso = x.vl_esperado THEN 'CONFORME'
             WHEN x.vl_reembolso > x.vl_esperado THEN 'ACIMA_DA_POLITICA'
             ELSE 'ABAIXO_DA_POLITICA'
         END
ORDER BY x.sg_evento, x.ano_edicao, situacao
$q$, 20) AS vl_media_ms;

SELECT 'Q44' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q44', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       x.ano_edicao,
       x.pc_reembolso,
       x.nr_dias_limite_reembolso,
       x.situacao,
       x.nr_estornos,
       x.vl_reembolsado,
       x.vl_esperado,
       x.vl_diferenca
FROM (SELECT y.ce_evento,
             y.ano_edicao,
             y.pc_reembolso,
             y.nr_dias_limite_reembolso,
             CASE
                 WHEN y.vl_reembolso = y.vl_esperado THEN 'CONFORME'
                 WHEN y.vl_reembolso > y.vl_esperado THEN 'ACIMA_DA_POLITICA'
                 ELSE 'ABAIXO_DA_POLITICA'
             END AS situacao,
             COUNT(*) AS nr_estornos,
             SUM(y.vl_reembolso) AS vl_reembolsado,
             SUM(y.vl_esperado) AS vl_esperado,
             SUM(y.vl_reembolso - y.vl_esperado) AS vl_diferenca
      FROM (SELECT ed.ce_evento,
                   ed.ano_edicao,
                   ed.pc_reembolso,
                   ed.nr_dias_limite_reembolso,
                   COALESCE(pg.vl_reembolso, 0) AS vl_reembolso,
                   CASE
                       WHEN COALESCE(i.dt_cancelamento, pg.dt_reembolso)
                            <= ed.dt_inicio_evento - ed.nr_dias_limite_reembolso * INTERVAL '1' DAY
                       THEN CAST(pg.vl_pagamento * ed.pc_reembolso / 100 AS numeric(10,2))
                       ELSE 0
                   END AS vl_esperado
            FROM (SELECT ce_inscricao,
                         vl_pagamento,
                         vl_reembolso,
                         dt_reembolso
                  FROM tbl_pagamento
                  WHERE status_pagamento = 'ESTORNADO') pg
            JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
            JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao) y
      GROUP BY y.ce_evento,
               y.ano_edicao,
               y.pc_reembolso,
               y.nr_dias_limite_reembolso,
               CASE
                   WHEN y.vl_reembolso = y.vl_esperado THEN 'CONFORME'
                   WHEN y.vl_reembolso > y.vl_esperado THEN 'ACIMA_DA_POLITICA'
                   ELSE 'ABAIXO_DA_POLITICA'
               END) x
JOIN tbl_evento ev ON ev.cp_id_evento = x.ce_evento
ORDER BY ev.sg_evento, x.ano_edicao, x.situacao
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q44' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q44', 'INDICE', $q$

SELECT x.sg_evento,
       x.ano_edicao,
       x.pc_reembolso,
       x.nr_dias_limite_reembolso,
       CASE
           WHEN x.vl_reembolso = x.vl_esperado THEN 'CONFORME'
           WHEN x.vl_reembolso > x.vl_esperado THEN 'ACIMA_DA_POLITICA'
           ELSE 'ABAIXO_DA_POLITICA'
       END AS situacao,
       COUNT(*) AS nr_estornos,
       SUM(x.vl_reembolso) AS vl_reembolsado,
       SUM(x.vl_esperado) AS vl_esperado,
       SUM(x.vl_reembolso - x.vl_esperado) AS vl_diferenca
FROM (SELECT ev.sg_evento,
             ed.ano_edicao,
             ed.pc_reembolso,
             ed.nr_dias_limite_reembolso,
             COALESCE(pg.vl_reembolso, 0) AS vl_reembolso,
             CASE
                 WHEN COALESCE(i.dt_cancelamento, pg.dt_reembolso)
                      <= ed.dt_inicio_evento - ed.nr_dias_limite_reembolso * INTERVAL '1' DAY
                 THEN CAST(pg.vl_pagamento * ed.pc_reembolso / 100 AS numeric(10,2))
                 ELSE 0
             END AS vl_esperado
      FROM tbl_pagamento pg
      JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      WHERE pg.status_pagamento = 'ESTORNADO') x
GROUP BY x.sg_evento, x.ano_edicao, x.pc_reembolso, x.nr_dias_limite_reembolso,
         CASE
             WHEN x.vl_reembolso = x.vl_esperado THEN 'CONFORME'
             WHEN x.vl_reembolso > x.vl_esperado THEN 'ACIMA_DA_POLITICA'
             ELSE 'ABAIXO_DA_POLITICA'
         END
ORDER BY x.sg_evento, x.ano_edicao, situacao
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q48
\echo '== Q48'
SELECT 'Q48' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q48', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       p.ind_anonimizada,
       COUNT(DISTINCT p.cp_id_pessoa) AS nr_pessoas,
       COUNT(*) AS nr_inscricoes,
       SUM(COALESCE(pg.nr_pagamentos, 0)) AS nr_pagamentos_confirmados,
       SUM(COALESCE(pg.vl_pago, 0)) AS vl_pago,
       SUM(COALESCE(it.nr_itens, 0)) AS nr_itens_validos,
       SUM(COALESCE(it.vl_devido, 0)) AS vl_devido,
       COUNT(DISTINCT CASE WHEN p.ind_anonimizada
                            AND (p.dt_nascimento IS NOT NULL OR p.uf_pessoa IS NOT NULL)
                           THEN p.cp_id_pessoa END) AS nr_anonimizadas_com_residuo
FROM tbl_pessoa p
JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT ce_inscricao, COUNT(*) AS nr_pagamentos, SUM(vl_pagamento) AS vl_pago
           FROM tbl_pagamento
           WHERE status_pagamento = 'CONFIRMADO'
           GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
LEFT JOIN (SELECT ce_inscricao,
                  COUNT(*) AS nr_itens,
                  SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
           FROM tbl_item_financeiro
           WHERE status_item = 'VALIDO'
           GROUP BY ce_inscricao) it ON it.ce_inscricao = i.cp_id_inscricao
GROUP BY ev.sg_evento, ed.ano_edicao, p.ind_anonimizada
ORDER BY ev.sg_evento, ed.ano_edicao, p.ind_anonimizada
$q$, 20) AS vl_media_ms;

SELECT 'Q48' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q48', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.ind_anonimizada,
       x.nr_pessoas,
       x.nr_inscricoes,
       x.nr_pagamentos_confirmados,
       x.vl_pago,
       x.nr_itens_validos,
       x.vl_devido,
       x.nr_anonimizadas_com_residuo
FROM (SELECT d.ce_edicao,
             p.ind_anonimizada,
             COUNT(*) AS nr_pessoas,
             CAST(SUM(d.nr_inscricoes) AS bigint) AS nr_inscricoes,
             SUM(d.nr_pagamentos) AS nr_pagamentos_confirmados,
             SUM(d.vl_pago) AS vl_pago,
             SUM(d.nr_itens) AS nr_itens_validos,
             SUM(d.vl_devido) AS vl_devido,
             CAST(SUM(CASE WHEN p.ind_anonimizada
                            AND (p.dt_nascimento IS NOT NULL OR p.uf_pessoa IS NOT NULL)
                           THEN 1 ELSE 0 END) AS bigint) AS nr_anonimizadas_com_residuo
      FROM (SELECT i.ce_edicao,
                   i.ce_pessoa,
                   COUNT(*) AS nr_inscricoes,
                   SUM(COALESCE(pg.nr_pagamentos, 0)) AS nr_pagamentos,
                   SUM(COALESCE(pg.vl_pago, 0)) AS vl_pago,
                   SUM(COALESCE(it.nr_itens, 0)) AS nr_itens,
                   SUM(COALESCE(it.vl_devido, 0)) AS vl_devido
            FROM tbl_inscricao i
            LEFT JOIN (SELECT ce_inscricao, COUNT(*) AS nr_pagamentos, SUM(vl_pagamento) AS vl_pago
                       FROM tbl_pagamento
                       WHERE status_pagamento = 'CONFIRMADO'
                       GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
            LEFT JOIN (SELECT ce_inscricao,
                              COUNT(*) AS nr_itens,
                              SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
                       FROM tbl_item_financeiro
                       WHERE status_item = 'VALIDO'
                       GROUP BY ce_inscricao) it ON it.ce_inscricao = i.cp_id_inscricao
            GROUP BY i.ce_edicao, i.ce_pessoa) d
      JOIN tbl_pessoa p ON p.cp_id_pessoa = d.ce_pessoa
      GROUP BY d.ce_edicao, p.ind_anonimizada) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.ind_anonimizada
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q48' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q48', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       p.ind_anonimizada,
       COUNT(DISTINCT p.cp_id_pessoa) AS nr_pessoas,
       COUNT(*) AS nr_inscricoes,
       SUM(COALESCE(pg.nr_pagamentos, 0)) AS nr_pagamentos_confirmados,
       SUM(COALESCE(pg.vl_pago, 0)) AS vl_pago,
       SUM(COALESCE(it.nr_itens, 0)) AS nr_itens_validos,
       SUM(COALESCE(it.vl_devido, 0)) AS vl_devido,
       COUNT(DISTINCT CASE WHEN p.ind_anonimizada
                            AND (p.dt_nascimento IS NOT NULL OR p.uf_pessoa IS NOT NULL)
                           THEN p.cp_id_pessoa END) AS nr_anonimizadas_com_residuo
FROM tbl_pessoa p
JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT ce_inscricao, COUNT(*) AS nr_pagamentos, SUM(vl_pagamento) AS vl_pago
           FROM tbl_pagamento
           WHERE status_pagamento = 'CONFIRMADO'
           GROUP BY ce_inscricao) pg ON pg.ce_inscricao = i.cp_id_inscricao
LEFT JOIN (SELECT ce_inscricao,
                  COUNT(*) AS nr_itens,
                  SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END) AS vl_devido
           FROM tbl_item_financeiro
           WHERE status_item = 'VALIDO'
           GROUP BY ce_inscricao) it ON it.ce_inscricao = i.cp_id_inscricao
GROUP BY ev.sg_evento, ed.ano_edicao, p.ind_anonimizada
ORDER BY ev.sg_evento, ed.ano_edicao, p.ind_anonimizada
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

-- Q50
\echo '== Q50'
SELECT 'Q50' AS cd_consulta, 'BASELINE' AS tp_plano, benchmark.fn_medir('Q50', 'BASELINE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN it.vl_item_inscricao <> pr.vl_inscricao THEN 1 ELSE 0 END) AS nr_inscricoes_divergentes,
       SUM(it.vl_item_inscricao - pr.vl_inscricao) AS vl_diferenca_total
FROM (SELECT ce_inscricao, SUM(vl_item) AS vl_item_inscricao
      FROM tbl_item_financeiro
      WHERE tp_item = 'INSCRICAO'
        AND status_item = 'VALIDO'
      GROUP BY ce_inscricao) it
JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
JOIN tbl_preco pr ON pr.ce_edicao = i.ce_edicao
                 AND pr.nr_categoria = i.nr_categoria
                 AND pr.nr_faixa = i.nr_faixa
                 AND pr.tp_associacao = i.tp_associacao
JOIN tbl_faixa_inscricao f ON f.ce_edicao = i.ce_edicao
                          AND f.nr_faixa = i.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, f.nr_faixa, f.nm_faixa
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa
$q$, 20) AS vl_media_ms;

SELECT 'Q50' AS cd_consulta, 'ALGEBRA' AS tp_plano, benchmark.fn_medir('Q50', 'ALGEBRA', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       x.nr_inscricoes,
       x.nr_inscricoes_divergentes,
       x.vl_diferenca_total
FROM (SELECT i.ce_edicao,
             i.nr_faixa,
             COUNT(*) AS nr_inscricoes,
             SUM(CASE WHEN it.vl_item_inscricao <> pr.vl_inscricao THEN 1 ELSE 0 END) AS nr_inscricoes_divergentes,
             SUM(it.vl_item_inscricao - pr.vl_inscricao) AS vl_diferenca_total
      FROM (SELECT ce_inscricao, SUM(vl_item) AS vl_item_inscricao
            FROM tbl_item_financeiro
            WHERE tp_item = 'INSCRICAO'
              AND status_item = 'VALIDO'
            GROUP BY ce_inscricao) it
      JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
      JOIN tbl_preco pr ON pr.ce_edicao = i.ce_edicao
                       AND pr.nr_categoria = i.nr_categoria
                       AND pr.nr_faixa = i.nr_faixa
                       AND pr.tp_associacao = i.tp_associacao
      GROUP BY i.ce_edicao, i.nr_faixa) x
JOIN tbl_faixa_inscricao f ON f.ce_edicao = x.ce_edicao
                          AND f.nr_faixa = x.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = f.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa
$q$, 20) AS vl_media_ms;

\ir ../indices/01_criar_indices.sql
SELECT 'Q50' AS cd_consulta, 'INDICE' AS tp_plano, benchmark.fn_medir('Q50', 'INDICE', $q$

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN it.vl_item_inscricao <> pr.vl_inscricao THEN 1 ELSE 0 END) AS nr_inscricoes_divergentes,
       SUM(it.vl_item_inscricao - pr.vl_inscricao) AS vl_diferenca_total
FROM (SELECT ce_inscricao, SUM(vl_item) AS vl_item_inscricao
      FROM tbl_item_financeiro
      WHERE tp_item = 'INSCRICAO'
        AND status_item = 'VALIDO'
      GROUP BY ce_inscricao) it
JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
JOIN tbl_preco pr ON pr.ce_edicao = i.ce_edicao
                 AND pr.nr_categoria = i.nr_categoria
                 AND pr.nr_faixa = i.nr_faixa
                 AND pr.tp_associacao = i.tp_associacao
JOIN tbl_faixa_inscricao f ON f.ce_edicao = i.ce_edicao
                          AND f.nr_faixa = i.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, f.nr_faixa, f.nm_faixa
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa
$q$, 20) AS vl_media_ms;
\ir ../indices/02_remover_indices.sql
SET search_path = eventos;

SELECT CAST(clock_timestamp() AS timestamp) AS dt_fim_benchmark;

SELECT tp_plano,
       COUNT(DISTINCT cd_consulta) AS nr_consultas,
       COUNT(*) AS nr_execucoes,
       MIN(dt_medicao) AS dt_primeira,
       MAX(dt_medicao) AS dt_ultima
FROM benchmark.tbl_medicao
GROUP BY tp_plano
ORDER BY tp_plano;
