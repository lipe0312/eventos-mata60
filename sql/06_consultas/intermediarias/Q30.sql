-- Q30 · Intermediária
-- Requisito(s): RE5, RF27
-- Pergunta: Quantas inscrições de cada edição e categoria atual tiveram itens financeiros substituídos, de qualquer origem, e com que valor histórico?
-- Justificativa: pelo RE5 os itens anteriores a uma troca de categoria ficam SUBSTITUIDO, e o mesmo ocorre quando muda a faixa, a modalidade de associação ou o benefício; o RF27 exige que esses valores antigos continuem reproduzíveis, e a consulta conta as substituições de qualquer origem, sem separar a causa, e categorias sem substituição aparecem com zero. A carga sintética não tem itens substituídos, por isso essas colunas saem zero; a consulta já atende o caso quando ele ocorrer.
-- Tabelas: tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento, tbl_inscricao, tbl_item_financeiro
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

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
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria;
