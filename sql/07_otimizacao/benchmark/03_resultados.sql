-- P3 · Otimização · resultados do benchmark
--
-- Lê benchmark.tbl_medicao (preenchida por 02_executar.sql) e calcula, por consulta e por plano,
-- média, desvio padrão amostral, mínimo e máximo do tempo de execução, e o speedup de cada plano
-- em relação ao baseline.
--
-- Fórmulas (para a consulta q e o plano p, com n = 20 execuções):
--   speedup médio        S(q,p)  = média(t_BASELINE) / média(t_p)
--   speedup da execução  s_i     = t_BASELINE,i / t_p,i   (pareado pelo nr_execucao, i = 1..n)
--   média pareada        s_med   = (s_1 + ... + s_n) / n
--   desvio do speedup    d_s     = raiz( soma de (s_i - s_med)^2 / (n - 1) )   (STDDEV_SAMP)
-- S é o speedup médio pedido; s_med ± d_s mostra a dispersão execução a execução. S > 1 quer dizer
-- que o plano ficou mais rápido que o baseline; S < 1, mais lento.
-- No resumo geral, cada plano recebe a média e o desvio dos 20 speedups médios S(q,p).
--
-- Uso (gera resultados.csv no diretório corrente do psql):
--   cd sql/07_otimizacao/benchmark && psql -d <banco> -f 03_resultados.sql

SET search_path = benchmark;

CREATE OR REPLACE VIEW benchmark.vw_resultado AS
WITH estatistica AS (
    SELECT cd_consulta,
           tp_plano,
           COUNT(*) AS nr_execucoes,
           AVG(vl_tempo_ms) AS vl_media_ms,
           STDDEV_SAMP(vl_tempo_ms) AS vl_desvio_ms,
           MIN(vl_tempo_ms) AS vl_minimo_ms,
           MAX(vl_tempo_ms) AS vl_maximo_ms
    FROM benchmark.tbl_medicao
    GROUP BY cd_consulta, tp_plano
), pareado AS (
    SELECT p.cd_consulta,
           p.tp_plano,
           AVG(b.vl_tempo_ms / p.vl_tempo_ms) AS vl_speedup_pareado,
           STDDEV_SAMP(b.vl_tempo_ms / p.vl_tempo_ms) AS vl_speedup_desvio
    FROM benchmark.tbl_medicao p
    JOIN benchmark.tbl_medicao b ON b.cd_consulta = p.cd_consulta
                                AND b.nr_execucao = p.nr_execucao
                                AND b.tp_plano = 'BASELINE'
    WHERE p.tp_plano <> 'BASELINE'
    GROUP BY p.cd_consulta, p.tp_plano
)
SELECT e.cd_consulta,
       CASE WHEN e.cd_consulta <= 'Q30' THEN 'Intermediária' ELSE 'Avançada' END AS tp_categoria,
       e.tp_plano,
       e.nr_execucoes,
       CAST(e.vl_media_ms AS numeric(10,3)) AS vl_media_ms,
       CAST(e.vl_desvio_ms AS numeric(10,3)) AS vl_desvio_ms,
       CAST(e.vl_minimo_ms AS numeric(10,3)) AS vl_minimo_ms,
       CAST(e.vl_maximo_ms AS numeric(10,3)) AS vl_maximo_ms,
       CAST(b.vl_media_ms / e.vl_media_ms AS numeric(10,2)) AS vl_speedup,
       CAST(pa.vl_speedup_pareado AS numeric(10,2)) AS vl_speedup_pareado,
       CAST(pa.vl_speedup_desvio AS numeric(10,2)) AS vl_speedup_desvio
FROM estatistica e
JOIN estatistica b ON b.cd_consulta = e.cd_consulta
                  AND b.tp_plano = 'BASELINE'
LEFT JOIN pareado pa ON pa.cd_consulta = e.cd_consulta
                    AND pa.tp_plano = e.tp_plano;

-- 1. Estatística por consulta e plano (tempos em ms; speedup vazio no próprio baseline)
SELECT cd_consulta,
       tp_categoria,
       tp_plano,
       nr_execucoes,
       vl_media_ms,
       vl_desvio_ms,
       vl_minimo_ms,
       vl_maximo_ms,
       CASE WHEN tp_plano = 'BASELINE' THEN NULL ELSE vl_speedup END AS vl_speedup,
       vl_speedup_pareado,
       vl_speedup_desvio
FROM benchmark.vw_resultado
ORDER BY cd_consulta,
         CASE tp_plano WHEN 'BASELINE' THEN 1 WHEN 'ALGEBRA' THEN 2 ELSE 3 END;

-- 2. Comparação lado a lado: uma linha por consulta
SELECT b.cd_consulta,
       b.tp_categoria,
       b.vl_media_ms AS vl_baseline_ms,
       a.vl_media_ms AS vl_algebra_ms,
       a.vl_speedup AS vl_speedup_algebra,
       a.vl_speedup_desvio AS vl_desvio_algebra,
       i.vl_media_ms AS vl_indice_ms,
       i.vl_speedup AS vl_speedup_indice,
       i.vl_speedup_desvio AS vl_desvio_indice
FROM benchmark.vw_resultado b
JOIN benchmark.vw_resultado a ON a.cd_consulta = b.cd_consulta AND a.tp_plano = 'ALGEBRA'
JOIN benchmark.vw_resultado i ON i.cd_consulta = b.cd_consulta AND i.tp_plano = 'INDICE'
WHERE b.tp_plano = 'BASELINE'
ORDER BY b.cd_consulta;

-- 3. Resumo geral por plano: média e desvio dos 20 speedups médios, faixa e quantas pioraram
SELECT tp_plano,
       COUNT(*) AS nr_consultas,
       CAST(AVG(vl_speedup) AS numeric(10,2)) AS vl_speedup_media,
       CAST(STDDEV_SAMP(vl_speedup) AS numeric(10,2)) AS vl_speedup_desvio,
       MIN(vl_speedup) AS vl_speedup_minimo,
       MAX(vl_speedup) AS vl_speedup_maximo,
       SUM(CASE WHEN vl_speedup < 1 THEN 1 ELSE 0 END) AS nr_pioraram,
       SUM(CASE WHEN vl_speedup >= 1.10 THEN 1 ELSE 0 END) AS nr_ganho_10pc
FROM benchmark.vw_resultado
WHERE tp_plano <> 'BASELINE'
GROUP BY tp_plano
ORDER BY tp_plano;

-- 4. O mesmo resumo separado por categoria
SELECT tp_categoria,
       tp_plano,
       COUNT(*) AS nr_consultas,
       CAST(AVG(vl_speedup) AS numeric(10,2)) AS vl_speedup_media,
       CAST(STDDEV_SAMP(vl_speedup) AS numeric(10,2)) AS vl_speedup_desvio
FROM benchmark.vw_resultado
WHERE tp_plano <> 'BASELINE'
GROUP BY tp_categoria, tp_plano
ORDER BY tp_categoria DESC, tp_plano;

-- 5. Exportação (arquivo resultados.csv no diretório corrente do psql)
\copy (SELECT cd_consulta, tp_categoria, tp_plano, nr_execucoes, vl_media_ms, vl_desvio_ms, vl_minimo_ms, vl_maximo_ms, CASE WHEN tp_plano = 'BASELINE' THEN NULL ELSE vl_speedup END AS vl_speedup, vl_speedup_pareado, vl_speedup_desvio FROM benchmark.vw_resultado ORDER BY cd_consulta, CASE tp_plano WHEN 'BASELINE' THEN 1 WHEN 'ALGEBRA' THEN 2 ELSE 3 END) TO 'resultados.csv' WITH (FORMAT csv, HEADER)
