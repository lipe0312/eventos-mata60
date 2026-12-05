-- Q40 · Avançada
-- Requisito(s): RF25, RF9
-- Pergunta: Quais as cinco inscrições mais alteradas de cada edição segundo a auditoria?
-- Justificativa: o RF25 mantém a trilha de operações e o RF9 registra nela as transições de situação; muitas alterações numa inscrição indicam retrabalho ou problema de processo.
-- Tabelas: tbl_auditoria, tbl_inscricao, tbl_edicao_evento, tbl_categoria_inscricao, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT r.sg_evento,
       r.ano_edicao,
       r.nr_posicao,
       r.cp_id_inscricao,
       r.nm_categoria,
       r.status_inscricao,
       r.nr_alteracoes,
       r.dt_ultima_alteracao
FROM (SELECT ev.sg_evento,
             ed.ano_edicao,
             i.cp_id_inscricao,
             c.nm_categoria,
             i.status_inscricao,
             a.nr_alteracoes,
             a.dt_ultima_alteracao,
             ROW_NUMBER() OVER (PARTITION BY i.ce_edicao
                                ORDER BY a.nr_alteracoes DESC, i.cp_id_inscricao) AS nr_posicao
      FROM (SELECT cd_registro,
                   COUNT(*) AS nr_alteracoes,
                   MAX(dt_operacao) AS dt_ultima_alteracao
            FROM tbl_auditoria
            WHERE nm_tabela = 'tbl_inscricao'
              AND tp_operacao = 'UPDATE'
            GROUP BY cd_registro) a
      JOIN tbl_inscricao i ON i.cp_id_inscricao = a.cd_registro
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                                    AND c.nr_categoria = i.nr_categoria) r
WHERE r.nr_posicao <= 5
ORDER BY r.sg_evento, r.ano_edicao, r.nr_posicao;
