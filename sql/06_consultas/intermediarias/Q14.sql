-- Q14 · Intermediária
-- Requisito(s): RF10, RE17
-- Pergunta: Quais atividades são restritas, a quantas categorias, e quantas seleções confirmadas têm?
-- Justificativa: o RE17 restringe atividades a algumas categorias e o RF10 trata da seleção de atividades; a consulta lista as restrições e o uso de cada atividade restrita.
-- Tabelas: tbl_atividade, tbl_restricao_atividade, tbl_categoria_inscricao, tbl_inscricao_atividade
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT a.ce_edicao,
       a.nr_atividade,
       a.nm_atividade,
       a.tp_atividade,
       COUNT(DISTINCT c.nr_categoria) AS nr_categorias_permitidas,
       COUNT(DISTINCT ia.ce_inscricao) AS nr_selecoes_confirmadas
FROM tbl_atividade a
JOIN tbl_restricao_atividade r ON r.ce_edicao = a.ce_edicao
                              AND r.nr_atividade = a.nr_atividade
JOIN tbl_categoria_inscricao c ON c.ce_edicao = r.ce_edicao
                              AND c.nr_categoria = r.nr_categoria
LEFT JOIN tbl_inscricao_atividade ia ON ia.ce_edicao_atividade = a.ce_edicao
                                    AND ia.nr_atividade = a.nr_atividade
                                    AND ia.status_inscricao_atividade = 'CONFIRMADA'
GROUP BY a.ce_edicao, a.nr_atividade, a.nm_atividade, a.tp_atividade
ORDER BY a.ce_edicao, a.nr_atividade;
