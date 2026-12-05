-- Q16 · Intermediária
-- Requisito(s): RF12
-- Pergunta: Como o valor devido se compõe por tipo de item em cada edição?
-- Justificativa: o RF12 exige saber a origem de cada valor cobrado; a consulta decompõe o devido pelos tipos de item financeiro válidos.
-- Tabelas: tbl_item_financeiro, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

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
ORDER BY ev.sg_evento, ed.ano_edicao, it.tp_item;
