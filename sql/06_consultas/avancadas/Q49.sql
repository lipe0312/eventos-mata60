-- Q49 · Avançada
-- Requisito(s): RF1, RF3
-- Pergunta: Quantos participantes de cada edição tinham participado da edição anterior do mesmo evento?
-- Justificativa: o RF1 organiza as edições de um evento e o RF3 identifica a mesma pessoa em todas elas; a consulta mede a fidelização de uma edição para a seguinte.
-- Tabelas: tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       e.ano_edicao,
       COUNT(DISTINCT i.ce_pessoa) AS nr_participantes,
       COUNT(DISTINCT CASE WHEN EXISTS (SELECT 1
                                        FROM tbl_inscricao i2
                                        WHERE i2.ce_pessoa = i.ce_pessoa
                                          AND i2.ce_edicao = e.ce_edicao_anterior
                                          AND i2.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA'))
                           THEN i.ce_pessoa END) AS nr_retornantes
FROM (SELECT cp_id_edicao,
             ce_evento,
             ano_edicao,
             LAG(cp_id_edicao) OVER (PARTITION BY ce_evento ORDER BY ano_edicao) AS ce_edicao_anterior
      FROM tbl_edicao_evento) e
JOIN tbl_evento ev ON ev.cp_id_evento = e.ce_evento
JOIN tbl_inscricao i ON i.ce_edicao = e.cp_id_edicao
                    AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
WHERE e.ce_edicao_anterior IS NOT NULL
GROUP BY ev.sg_evento, e.cp_id_edicao, e.ano_edicao
ORDER BY ev.sg_evento, e.ano_edicao;
