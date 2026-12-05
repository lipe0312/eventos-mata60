-- P3 · Otimização · Plano 2 (indexação) · remoção dos índices
--
-- Volta o banco ao estado do baseline. Pode ser executado mais de uma vez.
--
-- Uso: psql -d <banco> -f 02_remover_indices.sql

SET search_path = eventos;
SET client_min_messages = warning;

DROP INDEX IF EXISTS ix_inscricao_pessoa_edicao;
DROP INDEX IF EXISTS ix_inscricao_atividade_vaga;
DROP INDEX IF EXISTS ix_inscricao_beneficio;
DROP INDEX IF EXISTS ix_pagamento_estornado;
DROP INDEX IF EXISTS ix_auditoria_tabela_operacao;
DROP INDEX IF EXISTS ix_item_financeiro_valido;
DROP INDEX IF EXISTS ix_pagamento_confirmado;
DROP INDEX IF EXISTS ix_item_financeiro_substituido;
DROP INDEX IF EXISTS ix_inscricao_atividade_confirmada;
DROP INDEX IF EXISTS ix_inscricao_ativa_edicao;
DROP INDEX IF EXISTS ix_inscricao_edicao_chave;
DROP INDEX IF EXISTS ix_inscricao_preco;
DROP INDEX IF EXISTS ix_item_financeiro_inscricao;
DROP INDEX IF EXISTS ix_pagamento_receita;

ANALYZE tbl_inscricao;
ANALYZE tbl_inscricao_atividade;
ANALYZE tbl_pagamento;
ANALYZE tbl_auditoria;
ANALYZE tbl_item_financeiro;
