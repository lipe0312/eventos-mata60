-- Q39 · Avançada
-- Requisito(s): RF8, RE12, RF24
-- Pergunta: Como cada analista de documentos se sai (tempo médio, taxa de rejeição, motivo mais comum) e qual sua posição na edição?
-- Justificativa: o RF8 exige análise dos documentos, o RE12 registra o motivo da rejeição e o RF24 define a equipe da edição; a consulta avalia cada analista na edição em que atua. As medidas e a posição são calculadas por analista e edição antes de juntar os papéis, que são agregados por pessoa e edição, para que quem tem dois papéis apareça uma vez só e não pese duas vezes no ranking.
-- Tabelas: tbl_documento_comprovacao, tbl_inscricao, tbl_pessoa, tbl_organizacao_edicao
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT a.ce_edicao,
       p.cp_id_pessoa AS cp_id_analista,
       p.nm_pessoa AS nm_analista,
       COALESCE(o.ds_papeis, '(fora da equipe)') AS ds_papeis,
       a.nr_analisados,
       a.tempo_medio_analise,
       a.pc_rejeicao,
       (SELECT d2.ds_motivo_rejeicao
        FROM tbl_documento_comprovacao d2
        JOIN tbl_inscricao i2 ON i2.cp_id_inscricao = d2.ce_inscricao
        WHERE d2.ce_pessoa_analise = a.ce_pessoa_analise
          AND i2.ce_edicao = a.ce_edicao
          AND d2.status_documento = 'REJEITADO'
        GROUP BY d2.ds_motivo_rejeicao
        ORDER BY COUNT(*) DESC, d2.ds_motivo_rejeicao
        FETCH FIRST 1 ROWS ONLY) AS ds_motivo_mais_comum,
       a.nr_posicao_tempo
FROM (SELECT i.ce_edicao,
             d.ce_pessoa_analise,
             COUNT(*) AS nr_analisados,
             AVG(d.dt_analise - d.dt_envio) AS tempo_medio_analise,
             CAST(100.0 * SUM(CASE WHEN d.status_documento = 'REJEITADO' THEN 1 ELSE 0 END) / COUNT(*) AS numeric(5,2)) AS pc_rejeicao,
             RANK() OVER (PARTITION BY i.ce_edicao ORDER BY AVG(d.dt_analise - d.dt_envio)) AS nr_posicao_tempo
      FROM tbl_documento_comprovacao d
      JOIN tbl_inscricao i ON i.cp_id_inscricao = d.ce_inscricao
      WHERE d.status_documento <> 'PENDENTE'
        AND d.ce_pessoa_analise IS NOT NULL
      GROUP BY i.ce_edicao, d.ce_pessoa_analise) a
JOIN tbl_pessoa p ON p.cp_id_pessoa = a.ce_pessoa_analise
LEFT JOIN (SELECT ce_pessoa,
                  ce_edicao,
                  TRIM(CASE WHEN SUM(CASE WHEN tp_papel = 'COORD_GERAL' THEN 1 ELSE 0 END) > 0 THEN 'COORD_GERAL ' ELSE '' END
                       || CASE WHEN SUM(CASE WHEN tp_papel = 'COORD_FINANCEIRA' THEN 1 ELSE 0 END) > 0 THEN 'COORD_FINANCEIRA ' ELSE '' END
                       || CASE WHEN SUM(CASE WHEN tp_papel = 'APOIO_ADMIN' THEN 1 ELSE 0 END) > 0 THEN 'APOIO_ADMIN' ELSE '' END) AS ds_papeis
           FROM tbl_organizacao_edicao
           GROUP BY ce_pessoa, ce_edicao) o ON o.ce_pessoa = a.ce_pessoa_analise
                                         AND o.ce_edicao = a.ce_edicao
ORDER BY a.ce_edicao, a.nr_posicao_tempo, p.cp_id_pessoa;
