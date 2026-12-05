-- Q39 · Avançada
-- Requisito(s): RF8, RE12, RF24
-- Pergunta: Como cada analista de documentos se sai (tempo médio, taxa de rejeição, motivo mais comum) e qual sua posição na edição?
-- Justificativa: o RF8 exige análise dos documentos, o RE12 registra o motivo da rejeição e o RF24 define a equipe da edição; a consulta avalia cada analista na edição em que atua.
-- Tabelas: tbl_documento_comprovacao, tbl_inscricao, tbl_pessoa, tbl_organizacao_edicao
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT i.ce_edicao,
       p.cp_id_pessoa AS cp_id_analista,
       p.nm_pessoa AS nm_analista,
       COALESCE(o.tp_papel, '(fora da equipe)') AS tp_papel,
       COUNT(*) AS nr_analisados,
       AVG(d.dt_analise - d.dt_envio) AS tempo_medio_analise,
       CAST(100.0 * SUM(CASE WHEN d.status_documento = 'REJEITADO' THEN 1 ELSE 0 END) / COUNT(*) AS numeric(5,2)) AS pc_rejeicao,
       (SELECT d2.ds_motivo_rejeicao
        FROM tbl_documento_comprovacao d2
        JOIN tbl_inscricao i2 ON i2.cp_id_inscricao = d2.ce_inscricao
        WHERE d2.ce_pessoa_analise = p.cp_id_pessoa
          AND i2.ce_edicao = i.ce_edicao
          AND d2.status_documento = 'REJEITADO'
        GROUP BY d2.ds_motivo_rejeicao
        ORDER BY COUNT(*) DESC, d2.ds_motivo_rejeicao
        FETCH FIRST 1 ROWS ONLY) AS ds_motivo_mais_comum,
       RANK() OVER (PARTITION BY i.ce_edicao ORDER BY AVG(d.dt_analise - d.dt_envio)) AS nr_posicao_tempo
FROM tbl_documento_comprovacao d
JOIN tbl_inscricao i ON i.cp_id_inscricao = d.ce_inscricao
JOIN tbl_pessoa p ON p.cp_id_pessoa = d.ce_pessoa_analise
LEFT JOIN tbl_organizacao_edicao o ON o.ce_pessoa = d.ce_pessoa_analise
                                  AND o.ce_edicao = i.ce_edicao
WHERE d.status_documento <> 'PENDENTE'
GROUP BY i.ce_edicao, p.cp_id_pessoa, p.nm_pessoa, o.tp_papel
ORDER BY i.ce_edicao, nr_posicao_tempo, p.cp_id_pessoa, tp_papel;
