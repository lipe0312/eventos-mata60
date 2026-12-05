-- Q50 · Avançada
-- Requisito(s): RE1, RF27, RF6
-- Pergunta: Quantas inscrições têm o valor congelado do item de inscrição (somado por inscrição) diferente do preço da combinação, por edição e faixa?
-- Justificativa: o RE1 congela o valor cobrado e aponta para o preço de origem, o RF27 exige que ele continue reproduzível e o RF6 define o preço por faixa; a consulta soma os itens INSCRICAO válidos de cada inscrição e confere essa soma contra a linha de preço; a divergência é contada por inscrição, não por item.
-- Tabelas: tbl_item_financeiro, tbl_inscricao, tbl_preco, tbl_faixa_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN it.vl_item_inscricao <> pr.vl_inscricao THEN 1 ELSE 0 END) AS nr_inscricoes_divergentes,
       SUM(it.vl_item_inscricao - pr.vl_inscricao) AS vl_diferenca_total
FROM (SELECT ce_inscricao, SUM(vl_item) AS vl_item_inscricao
      FROM tbl_item_financeiro
      WHERE tp_item = 'INSCRICAO'
        AND status_item = 'VALIDO'
      GROUP BY ce_inscricao) it
JOIN tbl_inscricao i ON i.cp_id_inscricao = it.ce_inscricao
JOIN tbl_preco pr ON pr.ce_edicao = i.ce_edicao
                 AND pr.nr_categoria = i.nr_categoria
                 AND pr.nr_faixa = i.nr_faixa
                 AND pr.tp_associacao = i.tp_associacao
JOIN tbl_faixa_inscricao f ON f.ce_edicao = i.ce_edicao
                          AND f.nr_faixa = i.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, f.nr_faixa, f.nm_faixa
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa;
