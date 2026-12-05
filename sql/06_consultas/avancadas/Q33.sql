-- Q33 · Avançada
-- Requisito(s): RF26, RF11, RF29
-- Pergunta: Quem está inscrito em atividades com vagas limitadas, em que ordem de chegada, e alguém ficou além da capacidade?
-- Justificativa: é o relatório vii do RF26; comparar a ordem de chegada com a capacidade verifica o RF11 e o resultado do controle de concorrência do RF29 (nenhuma linha deveria exceder).
-- Tabelas: tbl_pessoa, tbl_inscricao, tbl_inscricao_atividade, tbl_atividade
-- Recursos: SUBCONSULTA, JOIN, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT x.ce_edicao,
       x.nr_atividade,
       x.nm_atividade,
       x.nr_capacidade,
       x.nr_ordem,
       x.cp_id_inscricao,
       x.nm_pessoa,
       x.dt_inclusao,
       x.status_inscricao_atividade,
       x.nr_ocupadas,
       CASE WHEN x.nr_ordem > x.nr_capacidade THEN 'S' ELSE 'N' END AS ind_excedente
FROM (SELECT a.ce_edicao,
             a.nr_atividade,
             a.nm_atividade,
             a.nr_capacidade,
             i.cp_id_inscricao,
             p.nm_pessoa,
             ia.dt_inclusao,
             ia.status_inscricao_atividade,
             ROW_NUMBER() OVER (PARTITION BY a.ce_edicao, a.nr_atividade
                                ORDER BY ia.dt_inclusao, i.cp_id_inscricao) AS nr_ordem,
             COUNT(*) OVER (PARTITION BY a.ce_edicao, a.nr_atividade) AS nr_ocupadas
      FROM tbl_pessoa p
      JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
      JOIN tbl_inscricao_atividade ia ON ia.ce_inscricao = i.cp_id_inscricao
      JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade
                          AND a.nr_atividade = ia.nr_atividade
      WHERE ia.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA')
        AND a.nr_capacidade IS NOT NULL) x
ORDER BY x.ce_edicao, x.nr_atividade, x.nr_ordem;
