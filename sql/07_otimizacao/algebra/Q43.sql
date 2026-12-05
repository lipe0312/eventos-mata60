-- Q43 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q43.sql
-- Técnicas: subconsulta correlacionada por semijunção; seleção antecipada; agregação antecipada; reordenação de junções
-- Explicação: o EXISTS dentro do CASE era um subplano por seleção expirada, varrendo a tabela de
-- seleções a cada vez. Ele passa para o WHERE de uma tabela derivada só com as expiradas e vira
-- semijunção por hash na chave da atividade; as contagens por atividade são feitas antes de juntar
-- atividade, edição e evento.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       a.nr_atividade,
       a.nm_atividade,
       a.nr_capacidade,
       n.nr_expiradas,
       COALESCE(r.nr_expiradas_com_selecao_posterior, 0) AS nr_expiradas_com_selecao_posterior
FROM (SELECT ce_edicao_atividade,
             nr_atividade,
             COUNT(*) AS nr_expiradas
      FROM tbl_inscricao_atividade
      WHERE status_inscricao_atividade = 'EXPIRADA'
      GROUP BY ce_edicao_atividade, nr_atividade) n
LEFT JOIN (SELECT ia.ce_edicao_atividade,
                  ia.nr_atividade,
                  COUNT(*) AS nr_expiradas_com_selecao_posterior
           FROM tbl_inscricao_atividade ia
           WHERE ia.status_inscricao_atividade = 'EXPIRADA'
             AND EXISTS (SELECT 1
                         FROM tbl_inscricao_atividade ia2
                         WHERE ia2.ce_edicao_atividade = ia.ce_edicao_atividade
                           AND ia2.nr_atividade = ia.nr_atividade
                           AND ia2.dt_inclusao > COALESCE(ia.dt_expira_reserva, ia.dt_inclusao)
                           AND ia2.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA'))
           GROUP BY ia.ce_edicao_atividade, ia.nr_atividade) r ON r.ce_edicao_atividade = n.ce_edicao_atividade
                                                              AND r.nr_atividade = n.nr_atividade
JOIN tbl_atividade a ON a.ce_edicao = n.ce_edicao_atividade
                    AND a.nr_atividade = n.nr_atividade
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, a.nr_atividade;
