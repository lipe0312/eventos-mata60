-- Q29 · Intermediária
-- Requisito(s): RF1, RF26
-- Pergunta: Quantos inscritos ativos teve cada edição de cada evento e qual a variação sobre a edição anterior?
-- Justificativa: o RF1 mantém as edições de cada evento; comparar cada edição com a anterior dá a visão temporal do relatório i do RF26.
-- Tabelas: tbl_evento, tbl_edicao_evento, tbl_inscricao
-- Recursos: JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       COUNT(i.cp_id_inscricao) AS nr_inscritos,
       COUNT(i.cp_id_inscricao)
         - LAG(COUNT(i.cp_id_inscricao)) OVER (PARTITION BY ev.cp_id_evento ORDER BY ed.ano_edicao) AS nr_variacao,
       CAST(100.0 * (COUNT(i.cp_id_inscricao)
                     - LAG(COUNT(i.cp_id_inscricao)) OVER (PARTITION BY ev.cp_id_evento ORDER BY ed.ano_edicao))
            / NULLIF(LAG(COUNT(i.cp_id_inscricao)) OVER (PARTITION BY ev.cp_id_evento ORDER BY ed.ano_edicao), 0)
            AS numeric(7,2)) AS pc_variacao
FROM tbl_evento ev
JOIN tbl_edicao_evento ed ON ed.ce_evento = ev.cp_id_evento
LEFT JOIN tbl_inscricao i ON i.ce_edicao = ed.cp_id_edicao
                         AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.cp_id_evento, ev.sg_evento, ed.cp_id_edicao, ed.ano_edicao
ORDER BY ev.sg_evento, ed.ano_edicao;
