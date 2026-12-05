\encoding UTF8
\set ON_ERROR_STOP on
SET SCHEMA 'eventos';

-- Testes da readequação do Marco 2: os casos E13 da ficha de avaliação, traduzidos para as
-- chaves compostas, as regras D1, D2 e D3 e as correções R1 a R6 da revisão interna das
-- regras. Mesmo formato de 01_restricoes.sql.
-- Correspondência das chaves antigas da ficha: categoria 1 = (1, 1); preço 4 = (1, 1, 1,
-- NAO_ASSOCIADO); trabalho 1 = (1, 1); atividade 16 = (3, 4); atividade 1 = (1, 1).

BEGIN;

CREATE LOCAL TEMPORARY TABLE tmp_resultado (
    nr_caso   int GENERATED ALWAYS AS IDENTITY,
    ds_caso   varchar(200),
    ind_ok    boolean,
    ds_obtido varchar(1000)
);

CREATE FUNCTION pg_temp.fn_espera_erro(p_caso varchar, p_sql varchar, p_erro varchar) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
        INSERT INTO tmp_resultado (ds_caso, ind_ok, ds_obtido) VALUES (p_caso, FALSE, 'aceito sem erro');
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO tmp_resultado (ds_caso, ind_ok, ds_obtido)
        VALUES (p_caso, POSITION(p_erro IN SQLERRM) > 0, SQLERRM);
    END;
END;
$$;

CREATE FUNCTION pg_temp.fn_espera_sucesso(p_caso varchar, p_sql varchar) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
        INSERT INTO tmp_resultado (ds_caso, ind_ok, ds_obtido) VALUES (p_caso, TRUE, 'aceito');
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO tmp_resultado (ds_caso, ind_ok, ds_obtido) VALUES (p_caso, FALSE, SQLERRM);
    END;
END;
$$;

CREATE FUNCTION pg_temp.fn_espera_verdadeiro(p_caso varchar, p_sql varchar) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE
    v_resultado boolean;
BEGIN
    EXECUTE p_sql INTO v_resultado;
    INSERT INTO tmp_resultado (ds_caso, ind_ok, ds_obtido)
    VALUES (p_caso, COALESCE(v_resultado, FALSE), CAST(v_resultado AS varchar(10)));
END;
$$;

-- Referências escolhidas pelos dados, nunca por id de auditoria.
CREATE LOCAL TEMPORARY TABLE tmp_ref AS
WITH aberta AS (
    SELECT i.cp_id_inscricao, i.ce_pessoa, i.ce_edicao, i.nr_categoria, i.status_inscricao, c.ind_categoria_autor
      FROM tbl_inscricao i
      JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao AND c.nr_categoria = i.nr_categoria
     WHERE i.ce_edicao = 11
       AND i.status_inscricao IN ('INICIADA', 'AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO')
)
SELECT
    (SELECT MIN(a.cp_id_inscricao) FROM aberta a
      WHERE a.ind_categoria_autor AND a.status_inscricao = 'AGUARDANDO_PAGAMENTO'
        AND NOT EXISTS (SELECT 1 FROM tbl_autoria x WHERE x.ce_inscricao_cobertura = a.cp_id_inscricao)) AS insc_sobretaxa1,
    (SELECT MAX(a.cp_id_inscricao) FROM aberta a
      WHERE a.ind_categoria_autor AND a.status_inscricao = 'AGUARDANDO_PAGAMENTO'
        AND NOT EXISTS (SELECT 1 FROM tbl_autoria x WHERE x.ce_inscricao_cobertura = a.cp_id_inscricao)) AS insc_sobretaxa2,
    (SELECT MIN(a.cp_id_inscricao) FROM aberta a
      WHERE a.nr_categoria <> 1
        AND NOT EXISTS (SELECT 1 FROM tbl_inscricao_atividade x
                         WHERE x.ce_inscricao = a.cp_id_inscricao AND x.ce_edicao_atividade = 11 AND x.nr_atividade = 1)) AS insc_restrita,
    (SELECT MIN(a.cp_id_inscricao) FROM aberta a
      WHERE a.nr_categoria = 1
        AND NOT EXISTS (SELECT 1 FROM tbl_inscricao_atividade x
                         WHERE x.ce_inscricao = a.cp_id_inscricao AND x.ce_edicao_atividade = 11 AND x.nr_atividade = 1)) AS insc_permitida,
    (SELECT MIN(a.cp_id_inscricao) FROM aberta a
      WHERE NOT EXISTS (SELECT 1 FROM tbl_inscricao_atividade x
                         WHERE x.ce_inscricao = a.cp_id_inscricao AND x.ce_edicao_atividade = 11 AND x.nr_atividade = 2)) AS insc_vaga1,
    (SELECT MAX(a.cp_id_inscricao) FROM aberta a
      WHERE NOT EXISTS (SELECT 1 FROM tbl_inscricao_atividade x
                         WHERE x.ce_inscricao = a.cp_id_inscricao AND x.ce_edicao_atividade = 11 AND x.nr_atividade = 2)) AS insc_vaga2,
    (SELECT MIN(i.cp_id_inscricao) FROM tbl_inscricao i
      WHERE i.ce_edicao = 1 AND i.nr_categoria <> 1
        AND NOT EXISTS (SELECT 1 FROM tbl_inscricao_atividade x
                         WHERE x.ce_inscricao = i.cp_id_inscricao AND x.ce_edicao_atividade = 1 AND x.nr_atividade = 1)) AS insc_ed1_restrita,
    (SELECT COUNT(*) FROM tbl_inscricao_atividade
      WHERE ce_edicao_atividade = 1 AND nr_atividade = 1
        AND status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA')) AS nr_selecoes_ativ_1_1;

-- Referências dos casos R1 a R6 (revisão interna das regras).
CREATE LOCAL TEMPORARY TABLE tmp_ref_r AS
SELECT
    (SELECT MIN(i.cp_id_inscricao)
       FROM tbl_inscricao i
       JOIN vw_saldo_inscricao s ON s.cp_id_inscricao = i.cp_id_inscricao
      WHERE i.ce_edicao = 11 AND i.status_inscricao = 'AGUARDANDO_PAGAMENTO'
        AND i.nr_categoria IN (3, 4) AND s.vl_saldo > 0
        AND NOT EXISTS (SELECT 1 FROM tbl_pagamento p
                         WHERE p.ce_inscricao = i.cp_id_inscricao AND p.status_pagamento = 'PENDENTE')
        AND i.cp_id_inscricao NOT IN (SELECT insc_sobretaxa1 FROM tmp_ref UNION ALL SELECT insc_sobretaxa2 FROM tmp_ref
                                      UNION ALL SELECT insc_restrita FROM tmp_ref UNION ALL SELECT insc_permitida FROM tmp_ref
                                      UNION ALL SELECT insc_vaga1 FROM tmp_ref UNION ALL SELECT insc_vaga2 FROM tmp_ref)) AS insc_r1,
    (SELECT MIN(a.ce_edicao * 1000 + a.nr_trabalho)
       FROM tbl_autoria a
      WHERE NOT EXISTS (SELECT 1 FROM tbl_autoria b
                         WHERE b.ce_edicao = a.ce_edicao AND b.nr_trabalho = a.nr_trabalho AND b.ce_pessoa <> a.ce_pessoa)
        AND NOT EXISTS (SELECT 1 FROM tbl_item_financeiro f
                         WHERE f.ce_edicao_trabalho = a.ce_edicao AND f.nr_trabalho = a.nr_trabalho)) AS trab_autor_unico,
    (SELECT MIN(a.ce_edicao * 1000 + a.nr_trabalho)
       FROM tbl_autoria a
      WHERE a.ce_edicao = 12
        AND EXISTS (SELECT 1 FROM tbl_autoria b
                     WHERE b.ce_edicao = a.ce_edicao AND b.nr_trabalho = a.nr_trabalho AND b.ce_pessoa <> a.ce_pessoa)) AS trab_dois_autores;

-- R3: cardinalidade mínima conferida também quando o filho muda de pai por UPDATE da FK.
-- Fica no início porque SET CONSTRAINTS ALL IMMEDIATE dispara todos os eventos diferidos pendentes.

SELECT pg_temp.fn_espera_erro('R3 mover a única autoria de um trabalho para um trabalho novo deixa o antigo sem autor',
$q$INSERT INTO tbl_trabalho (ce_edicao, nr_trabalho, cd_trabalho_externo, titulo_trabalho, tp_trabalho, status_trabalho)
   SELECT trab_autor_unico / 1000, 201, 'TESTE-R3', 'Trabalho de teste R3', 'POSTER', 'ACEITO' FROM tmp_ref_r;
   UPDATE tbl_autoria SET nr_trabalho = 201
    WHERE ce_edicao = (SELECT trab_autor_unico / 1000 FROM tmp_ref_r)
      AND nr_trabalho = (SELECT MOD(trab_autor_unico, 1000) FROM tmp_ref_r);
   SET CONSTRAINTS ALL IMMEDIATE;
   SET CONSTRAINTS ALL DEFERRED$q$, 'fn_trabalho_autor_minimo');

SELECT pg_temp.fn_espera_sucesso('R3 mover um dos dois autores de um trabalho da edição 12 mantém o mínimo',
$q$INSERT INTO tbl_trabalho (ce_edicao, nr_trabalho, cd_trabalho_externo, titulo_trabalho, tp_trabalho, status_trabalho)
   VALUES (12, 201, 'TESTE-R3-OK', 'Trabalho de teste R3', 'POSTER', 'ACEITO');
   UPDATE tbl_autoria SET nr_trabalho = 201
    WHERE ce_edicao = 12
      AND nr_trabalho = (SELECT MOD(trab_dois_autores, 1000) FROM tmp_ref_r)
      AND ce_pessoa = (SELECT MIN(ce_pessoa) FROM tbl_autoria
                        WHERE ce_edicao = 12 AND nr_trabalho = (SELECT MOD(trab_dois_autores, 1000) FROM tmp_ref_r));
   SET CONSTRAINTS ALL IMMEDIATE;
   SET CONSTRAINTS ALL DEFERRED$q$);

SELECT pg_temp.fn_espera_erro('R3 mover os três organizadores da edição 11 para a edição 13 deixa a 11 sem organizador',
$q$UPDATE tbl_organizacao_edicao SET ce_edicao = 13 WHERE ce_edicao = 11;
   SET CONSTRAINTS ALL IMMEDIATE;
   SET CONSTRAINTS ALL DEFERRED$q$, 'edição 11 precisa de ao menos um organizador');

SELECT pg_temp.fn_espera_sucesso('R3 mover um dos três organizadores da edição 12 para a edição 13',
$q$UPDATE tbl_organizacao_edicao SET ce_edicao = 13 WHERE ce_edicao = 12 AND tp_papel = 'APOIO_ADMIN';
   SET CONSTRAINTS ALL IMMEDIATE;
   SET CONSTRAINTS ALL DEFERRED$q$);

-- Preço: categorias (11,9) e (11,10) e faixa (11,8) novas, cada uma com um só preço livre.
-- Os eventos de INSERT são conferidos aqui, para o caso medir só o UPDATE.
INSERT INTO tbl_categoria_inscricao (ce_edicao, nr_categoria, nm_categoria, ind_exige_comprovacao, ind_categoria_autor)
VALUES (11, 9, 'Categoria teste R3', FALSE, FALSE), (11, 10, 'Categoria teste R3 destino', FALSE, FALSE);
INSERT INTO tbl_faixa_inscricao (ce_edicao, nr_faixa, nm_faixa, dt_inicio_faixa, dt_fim_faixa)
VALUES (11, 8, 'Faixa teste R3', TIMESTAMP '2030-01-01 00:00:00', TIMESTAMP '2030-01-02 00:00:00');
INSERT INTO tbl_preco (ce_edicao, nr_categoria, nr_faixa, tp_associacao, vl_inscricao)
VALUES (11, 9, 8, 'NAO_ASSOCIADO', 10), (11, 10, 1, 'NAO_ASSOCIADO', 10);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

SELECT pg_temp.fn_espera_erro('R3 mover o único preço da categoria (11,9) para a categoria (11,10)',
$q$UPDATE tbl_preco SET nr_categoria = 10 WHERE (ce_edicao, nr_categoria, nr_faixa, tp_associacao) = (11, 9, 8, 'NAO_ASSOCIADO');
   SET CONSTRAINTS ALL IMMEDIATE;
   SET CONSTRAINTS ALL DEFERRED$q$, 'categoria (11, 9) precisa de ao menos um preço');

SELECT pg_temp.fn_espera_erro('R3 mover o único preço da faixa (11,8) para a faixa (11,1)',
$q$UPDATE tbl_preco SET nr_faixa = 1 WHERE (ce_edicao, nr_categoria, nr_faixa, tp_associacao) = (11, 9, 8, 'NAO_ASSOCIADO');
   SET CONSTRAINTS ALL IMMEDIATE;
   SET CONSTRAINTS ALL DEFERRED$q$, 'faixa (11, 8) precisa de ao menos um preço');

SELECT pg_temp.fn_espera_sucesso('R3 mover o preço da categoria (11,10) de faixa: a categoria e a faixa (11,1) seguem com preço',
$q$UPDATE tbl_preco SET nr_faixa = 8 WHERE (ce_edicao, nr_categoria, nr_faixa, tp_associacao) = (11, 10, 1, 'NAO_ASSOCIADO');
   SET CONSTRAINTS ALL IMMEDIATE;
   SET CONSTRAINTS ALL DEFERRED$q$);

-- E13: casos da ficha

SELECT pg_temp.fn_espera_erro('E13-U1 categoria (1,1) muda para a edição 4 (número livre 9): o preço da categoria impede',
$q$UPDATE tbl_categoria_inscricao SET ce_edicao = 4, nr_categoria = 9, nm_categoria = 'Categoria teste de coerencia'
    WHERE ce_edicao = 1 AND nr_categoria = 1$q$, 'fk_preco_categoria');

SELECT pg_temp.fn_espera_erro('E13-U1 tradução literal (SET ce_edicao=4 na categoria (1,1)): a chave (4,1) já existe',
$q$UPDATE tbl_categoria_inscricao SET ce_edicao = 4, nm_categoria = 'Categoria teste de coerencia'
    WHERE ce_edicao = 1 AND nr_categoria = 1$q$, 'pk_categoria_inscricao');

-- No esquema novo o U1 não acontece; para o I2, a categoria só da edição 4 é criada aqui.
INSERT INTO tbl_categoria_inscricao (ce_edicao, nr_categoria, nm_categoria, ind_exige_comprovacao, ind_categoria_autor)
VALUES (4, 5, 'Categoria teste de coerencia', FALSE, FALSE);

SELECT pg_temp.fn_espera_erro('E13-I2 inscrição com a categoria (4,5) e a faixa (1,1) do preço 4: não há preço que una as duas',
$q$INSERT INTO tbl_inscricao (ce_pessoa, ce_edicao, nr_categoria, nr_faixa, tp_associacao, dt_inscricao, status_inscricao)
   VALUES (2, 1, 5, 1, 'NAO_ASSOCIADO', TIMESTAMP '2025-03-10 10:00:00', 'INICIADA')$q$, 'fk_inscricao_preco');

SELECT pg_temp.fn_espera_verdadeiro('E13-I2 o preço 4 (1,1,1,NAO_ASSOCIADO) tem categoria e faixa da mesma edição',
$q$SELECT EXISTS (SELECT 1 FROM tbl_preco p
                   JOIN tbl_categoria_inscricao c ON c.ce_edicao = p.ce_edicao AND c.nr_categoria = p.nr_categoria
                   JOIN tbl_faixa_inscricao f ON f.ce_edicao = p.ce_edicao AND f.nr_faixa = p.nr_faixa
                  WHERE (p.ce_edicao, p.nr_categoria, p.nr_faixa, p.tp_associacao) = (1, 1, 1, 'NAO_ASSOCIADO')
                    AND c.nm_categoria <> 'Categoria teste de coerencia')$q$);

SELECT pg_temp.fn_espera_erro('E13-U2 trabalho (1,1) muda para a edição 4 (número livre 99): a autoria impede',
$q$UPDATE tbl_trabalho SET ce_edicao = 4, nr_trabalho = 99 WHERE ce_edicao = 1 AND nr_trabalho = 1$q$,
'fk_autoria_trabalho');

SELECT pg_temp.fn_espera_erro('E13-U2 tradução literal (SET ce_edicao=4 no trabalho (1,1)): a chave (4,1) já existe',
$q$UPDATE tbl_trabalho SET ce_edicao = 4 WHERE ce_edicao = 1 AND nr_trabalho = 1$q$, 'pk_trabalho');

SELECT pg_temp.fn_espera_erro('E13-U4 autoria (1,1,21) coberta pela inscrição 21 passa para a pessoa 6000',
$q$UPDATE tbl_autoria SET ce_pessoa = 6000 WHERE ce_edicao = 1 AND nr_trabalho = 1 AND ce_pessoa = 21$q$,
'fk_autoria_cobertura');

-- A atividade (3,4) é referenciada pelo certificado 2239 (fk_certificado_atividade) e por seleções;
-- a primeira FK verificada é a das seleções.
SELECT pg_temp.fn_espera_erro('E13-U3 atividade (3,4) muda para a edição 4 (número livre 9): as seleções e o certificado impedem',
$q$UPDATE tbl_atividade SET ce_edicao = 4, nr_atividade = 9, nm_atividade = 'Atividade teste de coerencia'
    WHERE ce_edicao = 3 AND nr_atividade = 4$q$, 'fk_inscricao_atividade_atividade');

SELECT pg_temp.fn_espera_erro('E13-U3 tradução literal (SET ce_edicao=4 na atividade (3,4)): a chave (4,4) já existe',
$q$UPDATE tbl_atividade SET ce_edicao = 4, nm_atividade = 'Atividade teste de coerencia'
    WHERE ce_edicao = 3 AND nr_atividade = 4$q$, 'pk_atividade');

SELECT pg_temp.fn_espera_verdadeiro('E13-U3 certificado 2239 segue VALIDO na edição 3, atividade 4',
$q$SELECT ce_pessoa = 3 AND ce_edicao = 3 AND nr_atividade = 4 AND status_certificado = 'VALIDO'
     FROM tbl_certificado WHERE cp_id_certificado = 2239$q$);

SELECT pg_temp.fn_espera_sucesso('E13-I1 restrição nova na atividade (1,1), que já tem seleções, para a categoria (1,1)',
$q$INSERT INTO tbl_restricao_atividade (ce_edicao, nr_atividade, nr_categoria) VALUES (1, 1, 1)$q$);

SELECT pg_temp.fn_espera_verdadeiro('E13-I1 as seleções já feitas na atividade (1,1) continuam ativas',
$q$SELECT COUNT(*) = (SELECT nr_selecoes_ativ_1_1 FROM tmp_ref) AND COUNT(*) > 0
     FROM tbl_inscricao_atividade
    WHERE ce_edicao_atividade = 1 AND nr_atividade = 1
      AND status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA')$q$);

SELECT pg_temp.fn_espera_erro('E13-I1 nova seleção da atividade (1,1) por categoria fora da restrição',
$q$INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
   VALUES ((SELECT insc_ed1_restrita FROM tmp_ref), 1, 1, LOCALTIMESTAMP, 'RESERVADA')$q$, 'não pode selecionar');

SELECT pg_temp.fn_espera_sucesso('E13-I1 restrição nova na atividade (11,1), edição aberta, para a categoria (11,1)',
$q$INSERT INTO tbl_restricao_atividade (ce_edicao, nr_atividade, nr_categoria) VALUES (11, 1, 1)$q$);

SELECT pg_temp.fn_espera_erro('E13-I1 nova seleção da atividade (11,1) por inscrição aberta de outra categoria',
$q$INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
   VALUES ((SELECT insc_restrita FROM tmp_ref), 11, 1, LOCALTIMESTAMP, 'RESERVADA')$q$, 'não pode selecionar');

SELECT pg_temp.fn_espera_sucesso('E13-I1 nova seleção da atividade (11,1) pela categoria permitida',
$q$INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
   VALUES ((SELECT insc_permitida FROM tmp_ref), 11, 1, LOCALTIMESTAMP, 'RESERVADA')$q$);

-- D2: agregadora congelada com as políticas depois da abertura das inscrições

SELECT pg_temp.fn_espera_erro('D2 retirar a agregadora da edição 2 (SSI 2025), já aberta',
$q$UPDATE tbl_edicao_evento SET ce_edicao_agregadora = NULL WHERE cp_id_edicao = 2$q$, 'fn_edicao_politica');

SELECT pg_temp.fn_espera_erro('D2 incluir agregadora na edição 12, já aberta',
$q$UPDATE tbl_edicao_evento SET ce_edicao_agregadora = 11 WHERE cp_id_edicao = 12$q$, 'fn_edicao_politica');

-- A edição futura tem datas relativas ao relógio: abre as inscrições daqui a 60 dias e o
-- evento acontece daqui a 300, para o resultado não mudar com a data da execução.
SELECT pg_temp.fn_espera_sucesso('D2 edição que ainda não abriu as inscrições aceita a agregadora',
$q$INSERT INTO tbl_edicao_evento (ce_evento, ano_edicao, dt_inicio_evento, dt_fim_evento, dt_inicio_inscricao,
       dt_fim_inscricao, modalidade_evento, cidade_evento, pais_evento, nr_dias_reserva, nr_dias_limite_reembolso,
       pc_reembolso, ind_exige_credenciamento)
   SELECT ce_evento, CAST(EXTRACT(YEAR FROM CURRENT_DATE + 300) AS smallint), CURRENT_DATE + 300, CURRENT_DATE + 302,
          CAST(CURRENT_DATE + 60 AS timestamp), CAST(CURRENT_DATE + 290 AS timestamp),
          modalidade_evento, cidade_evento, pais_evento, nr_dias_reserva,
          nr_dias_limite_reembolso, pc_reembolso, ind_exige_credenciamento
     FROM tbl_edicao_evento WHERE cp_id_edicao = 12;
   UPDATE tbl_edicao_evento SET ce_edicao_agregadora = 11
    WHERE ano_edicao = CAST(EXTRACT(YEAR FROM CURRENT_DATE + 300) AS smallint)
      AND ce_evento = (SELECT ce_evento FROM tbl_edicao_evento WHERE cp_id_edicao = 12)$q$);

-- R2: a abertura das inscrições entra na lista congelada depois de atingida.

SELECT pg_temp.fn_espera_erro('R2 adiar a abertura da edição 11, já aberta',
$q$UPDATE tbl_edicao_evento SET dt_inicio_inscricao = LOCALTIMESTAMP + INTERVAL '365' DAY
    WHERE cp_id_edicao = 11$q$, 'fn_edicao_politica');

SELECT pg_temp.fn_espera_erro('R2 adiar a abertura e mudar a reserva no mesmo comando',
$q$UPDATE tbl_edicao_evento SET dt_inicio_inscricao = LOCALTIMESTAMP + INTERVAL '365' DAY, nr_dias_reserva = nr_dias_reserva + 1
    WHERE cp_id_edicao = 11$q$, 'fn_edicao_politica');

SELECT pg_temp.fn_espera_sucesso('R2 edição futura (D2) adia a abertura e muda a reserva antes de abrir',
$q$UPDATE tbl_edicao_evento SET dt_inicio_inscricao = dt_inicio_inscricao + INTERVAL '10' DAY, nr_dias_reserva = nr_dias_reserva + 1
    WHERE ano_edicao = CAST(EXTRACT(YEAR FROM CURRENT_DATE + 300) AS smallint)
      AND ce_evento = (SELECT ce_evento FROM tbl_edicao_evento WHERE cp_id_edicao = 12)$q$);

-- D3: no máximo uma autoria coberta por trabalho

SELECT pg_temp.fn_espera_erro('D3 segunda autoria coberta no mesmo trabalho',
$q$UPDATE tbl_autoria a
      SET ce_inscricao_cobertura = (
          SELECT i.cp_id_inscricao FROM tbl_inscricao i
           WHERE i.ce_pessoa = a.ce_pessoa AND i.ce_edicao = a.ce_edicao)
    WHERE (a.ce_edicao, a.nr_trabalho, a.ce_pessoa) = (
          SELECT x.ce_edicao, x.nr_trabalho, x.ce_pessoa
            FROM tbl_autoria x
            JOIN tbl_inscricao i ON i.ce_pessoa = x.ce_pessoa AND i.ce_edicao = x.ce_edicao
            JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao AND c.nr_categoria = i.nr_categoria
           WHERE x.ce_edicao = 11 AND x.ce_inscricao_cobertura IS NULL AND c.ind_categoria_autor
             AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
             AND NOT EXISTS (SELECT 1 FROM tbl_autoria z WHERE z.ce_inscricao_cobertura = i.cp_id_inscricao)
             AND EXISTS (SELECT 1 FROM tbl_autoria y
                           JOIN tbl_inscricao j ON j.cp_id_inscricao = y.ce_inscricao_cobertura
                          WHERE y.ce_edicao = x.ce_edicao AND y.nr_trabalho = x.nr_trabalho
                            AND j.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA'))
           ORDER BY x.ce_edicao, x.nr_trabalho, x.ce_pessoa
           FETCH FIRST 1 ROW ONLY)$q$, 'fn_autoria_cobertura_unica');

SELECT pg_temp.fn_espera_verdadeiro('D3 o trabalho (4,3) tem cobertura histórica: inscrição expirada com sobretaxa cancelada',
$q$SELECT EXISTS (SELECT 1 FROM tbl_autoria a
                   JOIN tbl_inscricao i ON i.cp_id_inscricao = a.ce_inscricao_cobertura
                   JOIN tbl_item_financeiro f ON f.ce_inscricao = a.ce_inscricao_cobertura
                    AND f.ce_edicao_trabalho = a.ce_edicao AND f.nr_trabalho = a.nr_trabalho
                  WHERE a.ce_edicao = 4 AND a.nr_trabalho = 3
                    AND i.status_inscricao = 'EXPIRADA' AND f.tp_item = 'TAXA_PUBLICACAO')$q$);

SELECT pg_temp.fn_espera_erro('D3 cobertura que gerou sobretaxa não pode ser retirada',
$q$UPDATE tbl_autoria SET ce_inscricao_cobertura = NULL
    WHERE ce_edicao = 4 AND nr_trabalho = 3 AND ce_inscricao_cobertura IS NOT NULL$q$, 'fk_item_financeiro_autoria');

SELECT pg_temp.fn_espera_sucesso('D3 coautor cobre o trabalho (4,3); a cobertura histórica não conta',
$q$INSERT INTO tbl_autoria (ce_edicao, nr_trabalho, ce_pessoa, ce_inscricao_cobertura)
   SELECT i.ce_edicao, 3, i.ce_pessoa, i.cp_id_inscricao
     FROM tbl_inscricao i
     JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao AND c.nr_categoria = i.nr_categoria
    WHERE i.ce_edicao = 4 AND c.ind_categoria_autor
      AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
      AND NOT EXISTS (SELECT 1 FROM tbl_autoria x WHERE x.ce_inscricao_cobertura = i.cp_id_inscricao)
      AND NOT EXISTS (SELECT 1 FROM tbl_autoria x WHERE x.ce_edicao = 4 AND x.nr_trabalho = 3 AND x.ce_pessoa = i.ce_pessoa)
    ORDER BY i.cp_id_inscricao
    FETCH FIRST 1 ROW ONLY$q$);

SELECT pg_temp.fn_espera_verdadeiro('D3 o trabalho (4,3) tem duas coberturas gravadas e uma só ativa',
$q$SELECT COUNT(*) = 2 AND SUM(CASE WHEN i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA') THEN 1 ELSE 0 END) = 1
     FROM tbl_autoria a JOIN tbl_inscricao i ON i.cp_id_inscricao = a.ce_inscricao_cobertura
    WHERE a.ce_edicao = 4 AND a.nr_trabalho = 3$q$);

-- Sobretaxa: só os trabalhos acima do limite da edição (2) são cobrados, também num UPDATE de várias linhas.
-- Cada inscrição recebe quatro trabalhos próprios na edição 11.

INSERT INTO tbl_trabalho (ce_edicao, nr_trabalho, cd_trabalho_externo, titulo_trabalho, tp_trabalho, status_trabalho)
SELECT 11, n, 'TESTE-SOBRETAXA-' || CAST(n AS varchar(3)), 'Trabalho de teste ' || CAST(n AS varchar(3)), 'POSTER', 'ACEITO'
  FROM (VALUES (101), (102), (103), (104), (111), (112), (113), (114)) v (n);

INSERT INTO tbl_autoria (ce_edicao, nr_trabalho, ce_pessoa)
SELECT 11, v.n, i.ce_pessoa
  FROM (VALUES (101), (102), (103), (104)) v (n)
  JOIN tbl_inscricao i ON i.cp_id_inscricao = (SELECT insc_sobretaxa1 FROM tmp_ref)
UNION ALL
SELECT 11, v.n, i.ce_pessoa
  FROM (VALUES (111), (112), (113), (114)) v (n)
  JOIN tbl_inscricao i ON i.cp_id_inscricao = (SELECT insc_sobretaxa2 FROM tmp_ref);

SELECT pg_temp.fn_espera_sucesso('Sobretaxa: um UPDATE de várias linhas cobre 4 trabalhos da mesma inscrição (limite 2)',
$q$UPDATE tbl_autoria SET ce_inscricao_cobertura = (SELECT insc_sobretaxa1 FROM tmp_ref)
    WHERE ce_edicao = 11 AND nr_trabalho BETWEEN 101 AND 104$q$);

SELECT pg_temp.fn_espera_verdadeiro('Sobretaxa: o UPDATE de várias linhas gera exatamente 4 - 2 = 2 itens, nos trabalhos 103 e 104',
$q$SELECT COUNT(*) = 2 AND MIN(nr_trabalho) = 103 AND MAX(nr_trabalho) = 104
     FROM tbl_item_financeiro
    WHERE ce_inscricao = (SELECT insc_sobretaxa1 FROM tmp_ref)
      AND tp_item = 'TAXA_PUBLICACAO' AND status_item = 'VALIDO'$q$);

SELECT pg_temp.fn_espera_sucesso('Sobretaxa: quatro UPDATEs de uma linha, fora de ordem (114, 111, 113, 112)',
$q$UPDATE tbl_autoria SET ce_inscricao_cobertura = (SELECT insc_sobretaxa2 FROM tmp_ref) WHERE ce_edicao = 11 AND nr_trabalho = 114;
   UPDATE tbl_autoria SET ce_inscricao_cobertura = (SELECT insc_sobretaxa2 FROM tmp_ref) WHERE ce_edicao = 11 AND nr_trabalho = 111;
   UPDATE tbl_autoria SET ce_inscricao_cobertura = (SELECT insc_sobretaxa2 FROM tmp_ref) WHERE ce_edicao = 11 AND nr_trabalho = 113;
   UPDATE tbl_autoria SET ce_inscricao_cobertura = (SELECT insc_sobretaxa2 FROM tmp_ref) WHERE ce_edicao = 11 AND nr_trabalho = 112$q$);

SELECT pg_temp.fn_espera_verdadeiro('Sobretaxa: UPDATEs de uma linha cobram as mesmas posições que o UPDATE de várias linhas',
$q$SELECT NOT EXISTS (
          SELECT nr_trabalho - 100, vl_item FROM tbl_item_financeiro
           WHERE ce_inscricao = (SELECT insc_sobretaxa1 FROM tmp_ref) AND tp_item = 'TAXA_PUBLICACAO' AND status_item = 'VALIDO'
          EXCEPT
          SELECT nr_trabalho - 110, vl_item FROM tbl_item_financeiro
           WHERE ce_inscricao = (SELECT insc_sobretaxa2 FROM tmp_ref) AND tp_item = 'TAXA_PUBLICACAO' AND status_item = 'VALIDO')
      AND NOT EXISTS (
          SELECT nr_trabalho - 110, vl_item FROM tbl_item_financeiro
           WHERE ce_inscricao = (SELECT insc_sobretaxa2 FROM tmp_ref) AND tp_item = 'TAXA_PUBLICACAO' AND status_item = 'VALIDO'
          EXCEPT
          SELECT nr_trabalho - 100, vl_item FROM tbl_item_financeiro
           WHERE ce_inscricao = (SELECT insc_sobretaxa1 FROM tmp_ref) AND tp_item = 'TAXA_PUBLICACAO' AND status_item = 'VALIDO')$q$);

-- D1: validade do preço calculada na visão

SELECT pg_temp.fn_espera_verdadeiro('D1 dt_validade_preco não é mais coluna de tbl_inscricao',
$q$SELECT NOT EXISTS (SELECT 1 FROM information_schema.columns
                     WHERE table_schema = 'eventos' AND table_name = 'tbl_inscricao'
                       AND column_name = 'dt_validade_preco')$q$);

SELECT pg_temp.fn_espera_verdadeiro('D1 vw_inscricao_detalhe.dt_validade_preco = dt_inscricao + nr_dias_reserva da edição',
$q$SELECT COUNT(*) = (SELECT COUNT(*) FROM tbl_inscricao)
      AND SUM(CASE WHEN d.dt_validade_preco = i.dt_inscricao + e.nr_dias_reserva * INTERVAL '1' DAY THEN 1 ELSE 0 END) = COUNT(*)
     FROM vw_inscricao_detalhe d
     JOIN tbl_inscricao i ON i.cp_id_inscricao = d.cp_id_inscricao
     JOIN tbl_edicao_evento e ON e.cp_id_edicao = i.ce_edicao$q$);

-- Bloqueio sem FOR UPDATE: a reserva serializa por UPDATE sem efeito na linha da atividade.

UPDATE tbl_atividade a
   SET nr_capacidade = (SELECT COUNT(*) + 1 FROM tbl_inscricao_atividade ia
                         WHERE ia.ce_edicao_atividade = a.ce_edicao AND ia.nr_atividade = a.nr_atividade
                           AND ia.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA'))
 WHERE a.ce_edicao = 11 AND a.nr_atividade = 2;

SELECT pg_temp.fn_espera_sucesso('Bloqueio: reserva da última vaga da atividade (11,2)',
$q$INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
   VALUES ((SELECT insc_vaga1 FROM tmp_ref), 11, 2, LOCALTIMESTAMP, 'RESERVADA')$q$);

SELECT pg_temp.fn_espera_erro('Bloqueio: reserva depois da última vaga da atividade (11,2)',
$q$INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
   VALUES ((SELECT insc_vaga2 FROM tmp_ref), 11, 2, LOCALTIMESTAMP, 'RESERVADA')$q$, 'sem vagas');

SELECT pg_temp.fn_espera_verdadeiro('Bloqueio: nenhuma função ou procedimento do schema eventos usa FOR UPDATE ou FOR SHARE',
$q$SELECT COUNT(*) > 0
      AND SUM(CASE WHEN p.prosrc ~* '\mfor\s+(no\s+key\s+)?(update|share|key\s+share)\M' THEN 1 ELSE 0 END) = 0
     FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'eventos'$q$);

SELECT pg_temp.fn_espera_verdadeiro('FKs sem CASCADE: todas as FKs do schema eventos são NO ACTION na atualização e na exclusão',
$q$SELECT COUNT(*) > 0
      AND SUM(CASE WHEN update_rule = 'NO ACTION' AND delete_rule = 'NO ACTION' THEN 0 ELSE 1 END) = 0
     FROM information_schema.referential_constraints
    WHERE constraint_schema = 'eventos'$q$);

-- R1: troca de preço ou benefício e troca de situação não vão no mesmo comando. A inscrição
-- (categoria 3 ou 4, sem comprovação) tem o saldo quitado com os itens atuais.

INSERT INTO tbl_pagamento (ce_inscricao, dt_criacao, tp_pagamento, vl_pagamento, status_pagamento)
SELECT cp_id_inscricao, LOCALTIMESTAMP, 'CARTAO', vl_saldo, 'PENDENTE'
  FROM vw_saldo_inscricao WHERE cp_id_inscricao = (SELECT insc_r1 FROM tmp_ref_r);
UPDATE tbl_pagamento SET status_pagamento = 'CONFIRMADO'
 WHERE ce_inscricao = (SELECT insc_r1 FROM tmp_ref_r) AND status_pagamento = 'PENDENTE';

SELECT pg_temp.fn_espera_erro('R1 trocar para a categoria 2 (mais cara, exige comprovação) e passar a PAGA no mesmo comando',
$q$UPDATE tbl_inscricao SET nr_categoria = 2, status_inscricao = 'PAGA'
    WHERE cp_id_inscricao = (SELECT insc_r1 FROM tmp_ref_r)$q$, 'comandos separados');

SELECT pg_temp.fn_espera_erro('R1 trocar a categoria e cancelar no mesmo comando',
$q$UPDATE tbl_inscricao SET nr_categoria = 2, status_inscricao = 'CANCELADA'
    WHERE cp_id_inscricao = (SELECT insc_r1 FROM tmp_ref_r)$q$, 'comandos separados');

SELECT pg_temp.fn_espera_erro('R1 em comandos separados, a categoria 2 exige o documento aprovado',
$q$UPDATE tbl_inscricao SET nr_categoria = 2 WHERE cp_id_inscricao = (SELECT insc_r1 FROM tmp_ref_r)$q$,
'exige documento aprovado');

SELECT pg_temp.fn_espera_sucesso('R1 a mesma inscrição, sem troca de preço, passa a PAGA',
$q$UPDATE tbl_inscricao SET status_inscricao = 'PAGA' WHERE cp_id_inscricao = (SELECT insc_r1 FROM tmp_ref_r)$q$);

SELECT pg_temp.fn_espera_verdadeiro('R1 a inscrição paga manteve a categoria e os itens de origem',
$q$SELECT i.status_inscricao = 'PAGA' AND i.nr_categoria IN (3, 4)
          AND NOT EXISTS (SELECT 1 FROM tbl_item_financeiro f
                           WHERE f.ce_inscricao = i.cp_id_inscricao AND f.status_item = 'SUBSTITUIDO')
     FROM tbl_inscricao i WHERE i.cp_id_inscricao = (SELECT insc_r1 FROM tmp_ref_r)$q$);

-- R4: a capacidade não cai abaixo da ocupação (atividade (11,3): capacidade 40).

SELECT pg_temp.fn_espera_erro('R4 reduzir a capacidade da atividade (11,3) para uma vaga a menos que a ocupação',
$q$UPDATE tbl_atividade a
      SET nr_capacidade = (SELECT COUNT(*) - 1 FROM tbl_inscricao_atividade ia
                            WHERE ia.ce_edicao_atividade = a.ce_edicao AND ia.nr_atividade = a.nr_atividade
                              AND ia.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA'))
    WHERE a.ce_edicao = 11 AND a.nr_atividade = 3$q$, 'fn_atividade_capacidade');

SELECT pg_temp.fn_espera_erro('R4 limitar a atividade (11,4), sem limite, abaixo da ocupação',
$q$UPDATE tbl_atividade SET nr_capacidade = 1 WHERE ce_edicao = 11 AND nr_atividade = 4$q$, 'fn_atividade_capacidade');

SELECT pg_temp.fn_espera_sucesso('R4 reduzir a capacidade da atividade (11,3) até a ocupação exata',
$q$UPDATE tbl_atividade a
      SET nr_capacidade = (SELECT COUNT(*) FROM tbl_inscricao_atividade ia
                            WHERE ia.ce_edicao_atividade = a.ce_edicao AND ia.nr_atividade = a.nr_atividade
                              AND ia.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA'))
    WHERE a.ce_edicao = 11 AND a.nr_atividade = 3$q$);

SELECT pg_temp.fn_espera_erro('R4 com a capacidade igual à ocupação, a reserva seguinte não tem vaga',
$q$INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
   SELECT MIN(i.cp_id_inscricao), 11, 3, LOCALTIMESTAMP, 'RESERVADA'
     FROM tbl_inscricao i
    WHERE i.ce_edicao = 11 AND i.status_inscricao IN ('INICIADA', 'AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO')
      AND (NOT EXISTS (SELECT 1 FROM tbl_restricao_atividade r WHERE r.ce_edicao = 11 AND r.nr_atividade = 3)
           OR EXISTS (SELECT 1 FROM tbl_restricao_atividade r
                       WHERE r.ce_edicao = 11 AND r.nr_atividade = 3 AND r.nr_categoria = i.nr_categoria))
      AND NOT EXISTS (SELECT 1 FROM tbl_inscricao_atividade x
                       WHERE x.ce_inscricao = i.cp_id_inscricao AND x.ce_edicao_atividade = 11 AND x.nr_atividade = 3)$q$,
'sem vagas');

-- R5: faixa usada por inscrição não muda de datas; a sobreposição segue conferida.

SELECT pg_temp.fn_espera_erro('R5 encurtar a faixa (11,1), usada por inscrições',
$q$UPDATE tbl_faixa_inscricao SET dt_fim_faixa = TIMESTAMP '2026-04-01 00:00:00'
    WHERE ce_edicao = 11 AND nr_faixa = 1$q$, 'já usada por inscrição');

SELECT pg_temp.fn_espera_erro('R5 adiantar o início da faixa (11,3), usada por inscrições, sem sobrepor',
$q$UPDATE tbl_faixa_inscricao SET dt_inicio_faixa = TIMESTAMP '2026-07-02 00:00:00'
    WHERE ce_edicao = 11 AND nr_faixa = 3$q$, 'já usada por inscrição');

INSERT INTO tbl_faixa_inscricao (ce_edicao, nr_faixa, nm_faixa, dt_inicio_faixa, dt_fim_faixa)
VALUES (11, 4, 'Faixa teste R5', TIMESTAMP '2026-11-01 00:00:00', TIMESTAMP '2026-11-15 00:00:00');

SELECT pg_temp.fn_espera_sucesso('R5 faixa sem inscrição (11,4) muda de datas',
$q$UPDATE tbl_faixa_inscricao SET dt_fim_faixa = TIMESTAMP '2026-11-20 00:00:00'
    WHERE ce_edicao = 11 AND nr_faixa = 4$q$);

SELECT pg_temp.fn_espera_erro('R5 faixa sem inscrição (11,4) não pode sobrepor a faixa (11,3)',
$q$UPDATE tbl_faixa_inscricao SET dt_inicio_faixa = TIMESTAMP '2026-10-01 00:00:00'
    WHERE ce_edicao = 11 AND nr_faixa = 4$q$, 'fn_faixa_sobreposicao: faixa sobrepõe');

-- R6: a inscrição insc_sobretaxa1 cobre 101 a 104 com sobretaxa válida em 103 e 104 (seção Sobretaxa).

SELECT pg_temp.fn_espera_erro('R6 retirar a cobertura do trabalho (11,101), sem taxa, de inscrição com sobretaxa válida',
$q$UPDATE tbl_autoria SET ce_inscricao_cobertura = NULL WHERE ce_edicao = 11 AND nr_trabalho = 101$q$,
'sobretaxa de publicação válida');

SELECT pg_temp.fn_espera_erro('R6 excluir a autoria coberta do trabalho (11,102) de inscrição com sobretaxa válida',
$q$DELETE FROM tbl_autoria WHERE ce_edicao = 11 AND nr_trabalho = 102$q$, 'sobretaxa de publicação válida');

SELECT pg_temp.fn_espera_sucesso('R6 o cancelamento da inscrição continua liberando as coberturas',
$q$UPDATE tbl_inscricao SET status_inscricao = 'CANCELADA' WHERE cp_id_inscricao = (SELECT insc_sobretaxa1 FROM tmp_ref)$q$);

SELECT pg_temp.fn_espera_verdadeiro('R6 depois do cancelamento: 101 e 102 sem cobertura, 103 e 104 presas pela sobretaxa cancelada',
$q$SELECT SUM(CASE WHEN nr_trabalho IN (101, 102) AND ce_inscricao_cobertura IS NULL THEN 1 ELSE 0 END) = 2
      AND SUM(CASE WHEN nr_trabalho IN (103, 104) AND ce_inscricao_cobertura = (SELECT insc_sobretaxa1 FROM tmp_ref) THEN 1 ELSE 0 END) = 2
      AND NOT EXISTS (SELECT 1 FROM tbl_item_financeiro
                       WHERE ce_inscricao = (SELECT insc_sobretaxa1 FROM tmp_ref) AND status_item = 'VALIDO')
     FROM tbl_autoria WHERE ce_edicao = 11 AND nr_trabalho BETWEEN 101 AND 104$q$);

SELECT nr_caso, CASE WHEN ind_ok THEN 'OK' ELSE 'FALHA' END AS resultado, ds_caso, ds_obtido
  FROM tmp_resultado
 ORDER BY nr_caso;

SELECT COUNT(*) AS nr_casos,
       SUM(CASE WHEN ind_ok THEN 1 ELSE 0 END) AS nr_ok,
       SUM(CASE WHEN ind_ok THEN 0 ELSE 1 END) AS nr_falha
  FROM tmp_resultado;

ROLLBACK;
