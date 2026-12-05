-- Q12 · Intermediária
-- Requisito(s): RF7
-- Pergunta: Qual a adesão a cada modalidade (avulsa, associado, COMBO nova, COMBO renovação) dentro de cada categoria?
-- Justificativa: o RF7 prevê modalidades de inscrição com associação embutida (COMBO); a consulta mede a adesão a cada uma dentro da categoria.
-- Tabelas: tbl_inscricao, tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       i.tp_associacao,
       COUNT(*) AS nr_inscricoes,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY c.ce_edicao, c.nr_categoria) AS numeric(5,2)) AS pc_na_categoria
FROM tbl_inscricao i
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, c.ce_edicao, c.nr_categoria, c.nm_categoria, i.tp_associacao
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, i.tp_associacao;
