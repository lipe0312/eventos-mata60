-- P3 · Otimização · Plano 2 (indexação) · criação dos índices
--
-- Cada índice abaixo foi conferido com EXPLAIN: ele aparece no plano de pelo menos uma das 20
-- consultas originais (sql/06_consultas) quando existe. Os comentários dizem qual consulta ele
-- atende e o que muda no plano em relação ao baseline (sem estes índices).
--
-- O arquivo tem duas partes. A primeira atende as consultas com acesso seletivo (subconsultas
-- correlacionadas e filtros que descartam a maior parte da tabela), onde o índice muda o plano de
-- forma grande. A segunda atende as dez consultas que agregam tabelas inteiras (Q02, Q05, Q09, Q16,
-- Q17, Q20, Q24, Q28, Q31, Q50): ali o índice só pode trocar a varredura sequencial de uma tabela
-- larga por uma varredura só de índice (Index Only Scan) mais estreita, ou entregar as linhas na
-- ordem da edição. O ganho é pequeno porque o tempo dessas consultas está na ordenação do GROUP BY.
-- Os candidatos que o otimizador não escolheu ficaram fora e estão registrados em indices/README.md.
--
-- Índices só de índice (INCLUDE) dependem do mapa de visibilidade da tabela; o 02_executar.sql roda
-- VACUUM ANALYZE uma vez, antes de medir. O arquivo não roda ANALYZE: todos os índices são sobre
-- colunas simples (nenhum sobre expressão), e as estatísticas que o otimizador usa são as das colunas
-- da tabela, que não mudam com a criação ou a remoção de um índice. Assim BASELINE, ALGEBRA e INDICE
-- são planejados com as mesmas estatísticas.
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
-- no período, executadas 40 vezes cada com varredura sequencial da inscrição, viram Index Scan por
-- ce_beneficio (a situação da inscrição, que exclui canceladas e expiradas, é lida na tabela para as
-- poucas linhas de cada benefício).
CREATE INDEX ix_inscricao_beneficio
    ON tbl_inscricao (ce_beneficio, dt_uso_beneficio)
    WHERE dt_uso_beneficio IS NOT NULL;

-- Q44. A auditoria lê cada pagamento estornado: 117 dos 8.723. No baseline é varredura sequencial
-- das 205 páginas do pagamento com filtro; com o índice parcial, que guarda só os estornados, a
-- seleção vira Bitmap Index Scan. A inscrição continua lida por varredura sequencial na junção por
-- hash, então o ganho fica limitado à leitura do pagamento (a consulta inteira leva cerca de 1 ms).
CREATE INDEX ix_pagamento_estornado
    ON tbl_pagamento (ce_inscricao)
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

-- Q32, Q05 (e Q48). Mesmo caso para o valor pago: as subconsultas de pagamento confirmado rodam
-- 7.451 + 342 vezes e passam de Index Scan na chave única de pagamento a Index Only Scan. Na Q05 o
-- tp_pagamento incluído deixa a receita por forma de pagamento sair só do índice: a varredura
-- sequencial dos 8.723 pagamentos (205 páginas) que descartava 1.379 linhas vira Index Only Scan das
-- 7.344 confirmadas (41 páginas). Na Q48 a tabela derivada de confirmados também passa a ler o índice.
CREATE INDEX ix_pagamento_confirmado
    ON tbl_pagamento (ce_inscricao)
    INCLUDE (vl_pagamento, tp_pagamento)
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

-- Consultas de agregação sobre tabelas inteiras. A tbl_inscricao tem 338 páginas para 9.000
-- linhas, porque guarda muitas colunas; estas consultas leem dela só duas a cinco colunas.

-- Q02, Q09, Q20 e Q28. As quatro filtram a inscrição ativa (status fora de CANCELADA e EXPIRADA,
-- 8.110 das 9.000) e usam só pessoa, edição, categoria, id e data. No baseline a inscrição é lida
-- por varredura sequencial das 338 páginas com filtro. O índice parcial guarda só as ativas com
-- essas colunas (60 páginas) e vira Index Only Scan. A chave começa por (ce_edicao, nr_categoria),
-- a ordem do GROUP BY: na Q09 o otimizador passa a buscar as inscrições de cada categoria por essa
-- chave, e nas outras as linhas chegam agrupadas por edição, o que barateia a ordenação seguinte.
-- Com a chave começando por ce_pessoa o índice também era usado, mas a Q02 ficou mais lenta (ver
-- indices/README.md).
CREATE INDEX ix_inscricao_ativa_edicao
    ON tbl_inscricao (ce_edicao, nr_categoria, ce_pessoa)
    INCLUDE (cp_id_inscricao, dt_inscricao)
    WHERE status_inscricao NOT IN ('CANCELADA', 'EXPIRADA');

-- Q16, Q17, Q24 e Q31. Estas juntam a inscrição só para obter a edição de cada item, pagamento ou
-- resposta. No baseline o lado da inscrição na junção por hash é a varredura sequencial das 338
-- páginas; com a chave da inscrição e a edição no índice (47 páginas), vira Index Only Scan.
CREATE INDEX ix_inscricao_edicao_chave
    ON tbl_inscricao (cp_id_inscricao)
    INCLUDE (ce_edicao, nr_categoria);

-- Q50 (e Q05). A inscrição referencia o preço por uma FK composta de 4 colunas (edição, categoria,
-- faixa, associação), e o PostgreSQL não cria índice para FK. No baseline a junção com tbl_preco é
-- por hash sobre a varredura sequencial da inscrição. Com o índice na ordem da FK, o otimizador
-- percorre os 960 preços e busca as inscrições de cada um por Index Only Scan. Na Q05 o mesmo
-- índice serve para achar as inscrições de cada categoria.
CREATE INDEX ix_inscricao_preco
    ON tbl_inscricao (ce_edicao, nr_categoria, nr_faixa, tp_associacao)
    INCLUDE (cp_id_inscricao);

-- Q50. A tabela derivada soma o item de tipo INSCRICAO e situação VALIDO por inscrição. No baseline
-- é varredura sequencial dos 12.268 itens, descartando 4.158. O índice parcial com o mesmo filtro e
-- o valor incluído (34 páginas) vira Index Only Scan das 8.110 linhas que interessam.
CREATE INDEX ix_item_financeiro_inscricao
    ON tbl_item_financeiro (ce_inscricao)
    INCLUDE (vl_item)
    WHERE tp_item = 'INSCRICAO' AND status_item = 'VALIDO';

-- Q31. A receita por inscrição usa os pagamentos CONFIRMADO e ESTORNADO (7.461 dos 8.723). No
-- baseline é varredura sequencial com filtro; o índice parcial com valor pago e valor reembolsado
-- (39 páginas) vira Index Only Scan.
CREATE INDEX ix_pagamento_receita
    ON tbl_pagamento (ce_inscricao)
    INCLUDE (vl_pagamento, vl_reembolso)
    WHERE status_pagamento IN ('CONFIRMADO', 'ESTORNADO');
