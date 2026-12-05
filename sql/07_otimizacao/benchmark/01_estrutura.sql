-- P3 · Otimização · estrutura de medição
--
-- Cria o schema benchmark, a tabela tbl_medicao e a função fn_medir.
--
-- Por que um schema próprio: as medições não fazem parte do modelo de
-- eventos. Se a tabela ficasse no schema eventos, ela apareceria no
-- dicionário de dados e nas conferências de metadado do projeto, e os
-- papéis de acesso (papel_*) passariam a enxergá-la. Num schema separado,
-- o benchmark pode ser apagado inteiro (DROP SCHEMA benchmark CASCADE)
-- sem tocar no banco de eventos.
--
-- Como a função mede: executa a consulta uma vez para aquecer o cache
-- (resultado descartado) e depois N vezes com EXPLAIN (ANALYZE, FORMAT JSON),
-- gravando o campo "Execution Time" do plano, em milissegundos. Esse tempo
-- é medido pelo próprio servidor e não inclui rede nem exibição no cliente.
-- Tudo roda dentro do SGBD, em PL/pgSQL.
--
-- Uso: psql -d <banco> -f 01_estrutura.sql

SET client_min_messages = warning;

CREATE SCHEMA IF NOT EXISTS benchmark;

DROP TABLE IF EXISTS benchmark.tbl_medicao;

CREATE TABLE benchmark.tbl_medicao (
    cp_id_medicao  integer GENERATED ALWAYS AS IDENTITY,
    cd_consulta    varchar(3)    NOT NULL,
    tp_plano       varchar(8)    NOT NULL,
    nr_execucao    smallint      NOT NULL,
    vl_tempo_ms    numeric(12,3) NOT NULL,
    dt_medicao     timestamp     NOT NULL DEFAULT LOCALTIMESTAMP,
    CONSTRAINT pk_medicao PRIMARY KEY (cp_id_medicao),
    CONSTRAINT uk_medicao UNIQUE (cd_consulta, tp_plano, nr_execucao),
    CONSTRAINT ck_medicao_plano CHECK (tp_plano IN ('BASELINE', 'ALGEBRA', 'INDICE')),
    CONSTRAINT ck_medicao_execucao CHECK (nr_execucao >= 1),
    CONSTRAINT ck_medicao_tempo CHECK (vl_tempo_ms >= 0)
);

-- p_consulta: código da consulta (Q26)
-- p_plano:    BASELINE, ALGEBRA ou INDICE
-- p_sql:      texto da consulta, sem ponto e vírgula final
-- p_vezes:    número de execuções medidas (a rubrica pede pelo menos 20)
-- Uma nova chamada para o mesmo par (consulta, plano) substitui a anterior.
CREATE OR REPLACE FUNCTION benchmark.fn_medir(p_consulta varchar,
                                              p_plano varchar,
                                              p_sql varchar,
                                              p_vezes int)
RETURNS numeric
LANGUAGE plpgsql
SET search_path = eventos, public
AS $$
DECLARE
    v_plano jsonb;
    v_tempo numeric;
    v_soma  numeric := 0;
BEGIN
    IF p_vezes < 1 THEN
        RAISE EXCEPTION 'p_vezes deve ser positivo';
    END IF;

    DELETE FROM benchmark.tbl_medicao
    WHERE cd_consulta = p_consulta
      AND tp_plano = p_plano;

    -- aquecimento: traz as páginas para o cache e não é gravado
    EXECUTE 'EXPLAIN (ANALYZE, FORMAT JSON) ' || p_sql INTO v_plano;

    FOR i IN 1 .. p_vezes LOOP
        EXECUTE 'EXPLAIN (ANALYZE, FORMAT JSON) ' || p_sql INTO v_plano;
        v_tempo := CAST(v_plano -> 0 ->> 'Execution Time' AS numeric);
        INSERT INTO benchmark.tbl_medicao (cd_consulta, tp_plano, nr_execucao, vl_tempo_ms)
        VALUES (p_consulta, p_plano, i, v_tempo);
        v_soma := v_soma + v_tempo;
    END LOOP;

    RETURN CAST(v_soma / p_vezes AS numeric(12,3));
END;
$$;
