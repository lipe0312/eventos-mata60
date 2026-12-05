-- Q30 · Intermediária
-- Requisito(s): RE5, RF27
-- Pergunta: Quantos itens foram substituídos por troca de categoria, e com que valor histórico, por edição e categoria atual?
-- Justificativa: o RE5 marca como SUBSTITUIDO os itens anteriores a uma troca de categoria e o RF27 exige que esses valores antigos continuem reproduzíveis.
-- Tabelas: tbl_item_financeiro, tbl_inscricao, tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria AS nm_categoria_atual,
       COUNT(DISTINCT it.ce_inscricao) AS nr_inscricoes,
       COUNT(*) AS nr_itens_substituidos,
       SUM(it.vl_item) AS vl_historico
FROM tbl_item_financeiro it
JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE it.status_item = 'SUBSTITUIDO'
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria;
