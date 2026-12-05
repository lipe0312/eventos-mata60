-- Q30 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q30.sql
-- Técnicas: seleção antecipada; agregação antecipada; reordenação de junções
-- Explicação: os itens SUBSTITUIDO são filtrados e agregados por inscrição, e a inscrição é agregada
-- por edição e categoria antes de encontrar a categoria; como cada inscrição aparece uma vez, os dois
-- COUNT(DISTINCT) viram COUNT. Edição e evento entram sobre as 80 categorias.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria AS nm_categoria_atual,
       COALESCE(x.nr_inscricoes, 0) AS nr_inscricoes,
       COALESCE(x.nr_inscricoes_com_substituicao, 0) AS nr_inscricoes_com_substituicao,
       COALESCE(x.nr_itens_substituidos, 0) AS nr_itens_substituidos,
       COALESCE(x.vl_historico, 0) AS vl_historico
FROM tbl_categoria_inscricao c
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
LEFT JOIN (SELECT i.ce_edicao,
                  i.nr_categoria,
                  COUNT(*) AS nr_inscricoes,
                  COUNT(it.ce_inscricao) AS nr_inscricoes_com_substituicao,
                  CAST(SUM(COALESCE(it.nr_itens, 0)) AS bigint) AS nr_itens_substituidos,
                  SUM(it.vl_historico) AS vl_historico
           FROM tbl_inscricao i
           LEFT JOIN (SELECT ce_inscricao,
                             COUNT(*) AS nr_itens,
                             SUM(vl_item) AS vl_historico
                      FROM tbl_item_financeiro
                      WHERE status_item = 'SUBSTITUIDO'
                      GROUP BY ce_inscricao) it ON it.ce_inscricao = i.cp_id_inscricao
           GROUP BY i.ce_edicao, i.nr_categoria) x ON x.ce_edicao = c.ce_edicao
                                                  AND x.nr_categoria = c.nr_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria;
