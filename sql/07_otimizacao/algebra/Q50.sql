-- Q50 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q50.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: o item de inscrição válido é agregado e comparado com o preço pela FK composta de 4
-- colunas, e a contagem é feita por edição e faixa (chaves inteiras) antes de juntar faixa, edição e
-- evento, que passam a receber 60 linhas em vez de ~8.100.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       x.nr_inscricoes,
       x.nr_inscricoes_divergentes,
       x.vl_diferenca_total
FROM (SELECT i.ce_edicao,
             i.nr_faixa,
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
      GROUP BY i.ce_edicao, i.nr_faixa) x
JOIN tbl_faixa_inscricao f ON f.ce_edicao = x.ce_edicao
                          AND f.nr_faixa = x.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = f.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa;
