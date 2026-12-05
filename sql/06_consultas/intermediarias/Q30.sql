-- Q30 · Intermediária
-- Requisito(s): RE5, RF27
-- Pergunta: Quantas inscrições de cada edição e categoria atual tiveram itens substituídos por troca de categoria, e com que valor histórico?
-- Justificativa: o RE5 marca como SUBSTITUIDO os itens anteriores a uma troca de categoria e o RF27 exige que esses valores antigos continuem reproduzíveis; categorias sem troca aparecem com zero.
-- Tabelas: tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento, tbl_inscricao, tbl_item_financeiro
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria AS nm_categoria_atual,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscricoes,
       COUNT(DISTINCT it.ce_inscricao) AS nr_inscricoes_com_troca,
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
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria;
