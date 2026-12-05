-- P3 · Otimização · Plano 2 (indexação) · criação dos índices
--
-- Cada índice abaixo foi conferido com EXPLAIN: ele aparece no plano de pelo menos uma das 20
-- consultas originais (sql/06_consultas) quando existe. Os comentários dizem qual consulta ele
-- atende e o que muda no plano em relação ao baseline (sem estes índices).
--
-- As consultas que agregam tabelas inteiras (Q02, Q05, Q09, Q16, Q17, Q20, Q24, Q28, Q31, Q50) não
-- ganharam índice: o plano do baseline lê todas as linhas com varredura sequencial e junção por hash,
-- e o custo está na ordenação do GROUP BY e do COUNT(DISTINCT). Nenhum índice testado para elas foi
-- escolhido pelo otimizador, então nenhum ficou aqui.
--
-- Os índices parciais (WHERE ...) só são usados quando o filtro da consulta implica o predicado do
-- índice; por isso o predicado repete o filtro da consulta que ele atende.
--
-- Uso: psql -d <banco> -f 01_criar_indices.sql   (remoção: 02_remover_indices.sql)

SET search_path = eventos;

-- Q42. O EXISTS (mesma pessoa, mesma edição, inscrição posterior) roda como subplano para cada uma
-- das 660 inscrições expiradas. A única chave que contém pessoa e edição é a UNIQUE
-- uq_inscricao_pessoa_edicao (cp_id_inscricao, ce_pessoa, ce_edicao), que começa pelo id; no
-- baseline o subplano percorre esse índice inteiro a cada execução (skip scan do PostgreSQL 18,
-- ~60 mil páginas lidas no total) ou, conforme as estatísticas, varre as 9.000 inscrições. Com
-- (ce_pessoa, ce_edicao) como prefixo, o subplano vira Index Only Scan de uma ou duas entradas,
-- com a condição de data na própria chave.
CREATE INDEX ix_inscricao_pessoa_edicao
    ON tbl_inscricao (ce_pessoa, ce_edicao, dt_inscricao);

-- Q43. O EXISTS (outra seleção ativa na mesma atividade, incluída depois) roda como subplano para
-- cada uma das 262 seleções expiradas, e no baseline cada execução varre as 4.509 seleções. O índice
-- parcial guarda só as seleções RESERVADA e CONFIRMADA, na ordem (atividade, data de inclusão), e o
-- subplano vira Index Only Scan.
CREATE INDEX ix_inscricao_atividade_vaga
    ON tbl_inscricao_atividade (ce_edicao_atividade, nr_atividade, dt_inclusao)
    WHERE status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA');

-- Q38. Só 264 das 9.000 inscrições usaram benefício. O índice parcial cobre exatamente essas linhas:
-- a varredura principal (dt_uso_beneficio IS NOT NULL) vira Index Scan, e as duas subconsultas de uso
-- no período, executadas 40 vezes cada com varredura sequencial da inscrição, viram Index Only Scan
-- por ce_beneficio.
CREATE INDEX ix_inscricao_beneficio
    ON tbl_inscricao (ce_beneficio, dt_uso_beneficio)
    WHERE dt_uso_beneficio IS NOT NULL;

-- Q44. No baseline, o MAX correlacionado no WHERE faz o otimizador estimar 1 pagamento estornado e
-- escolher laço aninhado com varredura sequencial da inscrição para cada um dos 117 estornos
-- (~500 mil linhas descartadas pelo filtro de junção). Com o índice parcial dos estornados, a seleção
-- vira Bitmap Index Scan e o subplano do MAX lê o índice; a inscrição passa a ser acessada pela chave.
CREATE INDEX ix_pagamento_estornado
    ON tbl_pagamento (ce_inscricao, cp_id_pagamento)
    WHERE status_pagamento = 'ESTORNADO';

-- Q40 (e Q26). A auditoria tem 68.104 linhas com duas colunas de texto largas. O baseline faz
-- varredura sequencial e filtra nm_tabela e tp_operacao; com o índice, a leitura vira Index Only Scan
-- das 28.553 entradas (Q40) ou 37.553 (Q26), sem tocar a tabela. Na Q26 o tempo quase não muda,
-- porque o custo está na ordenação para o COUNT(DISTINCT); a justificativa do índice é a Q40.
CREATE INDEX ix_auditoria_tabela_operacao
    ON tbl_auditoria (nm_tabela, tp_operacao, cd_registro)
    INCLUDE (dt_operacao);

-- Q32. As subconsultas escalares de valor devido rodam 7.451 + 342 + 342 vezes. No baseline elas
-- usam a PK do item e vão à tabela para ler status, tipo e valor; com o índice parcial dos itens
-- VALIDO que inclui tipo e valor, viram Index Only Scan.
CREATE INDEX ix_item_financeiro_valido
    ON tbl_item_financeiro (ce_inscricao)
    INCLUDE (tp_item, vl_item)
    WHERE status_item = 'VALIDO';

-- Q32 (e Q48). Mesmo caso para o valor pago: as subconsultas de pagamento confirmado rodam 7.451 +
-- 342 vezes e passam de Index Scan na chave única de pagamento a Index Only Scan. Na Q48 a tabela
-- derivada de pagamentos confirmados troca a varredura sequencial por Index Only Scan.
CREATE INDEX ix_pagamento_confirmado
    ON tbl_pagamento (ce_inscricao)
    INCLUDE (vl_pagamento)
    WHERE status_pagamento = 'CONFIRMADO';

-- Q30. A junção externa com itens SUBSTITUIDO varre os 12.268 itens no baseline para não achar
-- nenhum (na carga atual não há troca de categoria). O índice parcial contém só os substituídos e
-- a leitura vira Index Scan num índice vazio.
CREATE INDEX ix_item_financeiro_substituido
    ON tbl_item_financeiro (ce_inscricao)
    WHERE status_item = 'SUBSTITUIDO';

-- Q35. A tabela derivada de frequência agrega as 3.607 seleções CONFIRMADA por inscrição. Com o
-- índice parcial que inclui dt_presenca, a varredura sequencial das 4.509 seleções vira Index Only
-- Scan só das confirmadas.
CREATE INDEX ix_inscricao_atividade_confirmada
    ON tbl_inscricao_atividade (ce_inscricao)
    INCLUDE (dt_presenca)
    WHERE status_inscricao_atividade = 'CONFIRMADA';

-- Estatísticas atualizadas para o otimizador considerar os índices novos.
ANALYZE tbl_inscricao;
ANALYZE tbl_inscricao_atividade;
ANALYZE tbl_pagamento;
ANALYZE tbl_auditoria;
ANALYZE tbl_item_financeiro;
