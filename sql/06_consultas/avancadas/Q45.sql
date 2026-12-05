-- Q45 · Avançada
-- Requisito(s): RF19, RF12
-- Pergunta: Os trabalhos que excedem o limite por inscrição têm a taxa de publicação lançada como item?
-- Justificativa: o RF19 cobra taxa por trabalho além do limite da edição e o RF12 exige que essa taxa apareça como item; a consulta concilia excedentes e itens TAXA_PUBLICACAO válidos. Só entram coberturas de inscrição não cancelada nem expirada: nessas inscrições os itens já foram cancelados e a cobertura ficou só como histórico.
-- Tabelas: tbl_autoria, tbl_inscricao, tbl_edicao_evento, tbl_item_financeiro, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT x.sg_evento,
       x.ano_edicao,
       x.nr_max_trabalhos_inscricao,
       CASE
           WHEN x.nr_excedentes = x.nr_taxas THEN 'CONFORME'
           WHEN x.nr_taxas < x.nr_excedentes THEN 'TAXA_FALTANDO'
           ELSE 'TAXA_A_MAIS'
       END AS situacao,
       COUNT(*) AS nr_inscricoes,
       SUM(x.nr_cobertos) AS nr_trabalhos_cobertos,
       SUM(x.nr_excedentes) AS nr_excedentes,
       SUM(x.nr_taxas) AS nr_taxas_lancadas
FROM (SELECT ev.sg_evento,
             ed.ano_edicao,
             ed.nr_max_trabalhos_inscricao,
             c.nr_cobertos,
             CASE WHEN c.nr_cobertos > ed.nr_max_trabalhos_inscricao
                  THEN c.nr_cobertos - ed.nr_max_trabalhos_inscricao ELSE 0 END AS nr_excedentes,
             COALESCE(tx.nr_taxas, 0) AS nr_taxas
      FROM (SELECT ce_inscricao_cobertura, COUNT(*) AS nr_cobertos
            FROM tbl_autoria
            WHERE ce_inscricao_cobertura IS NOT NULL
            GROUP BY ce_inscricao_cobertura) c
      JOIN tbl_inscricao i ON i.cp_id_inscricao = c.ce_inscricao_cobertura
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      LEFT JOIN (SELECT ce_inscricao, COUNT(*) AS nr_taxas
                 FROM tbl_item_financeiro
                 WHERE tp_item = 'TAXA_PUBLICACAO'
                   AND status_item = 'VALIDO'
                 GROUP BY ce_inscricao) tx ON tx.ce_inscricao = i.cp_id_inscricao
      WHERE ed.nr_max_trabalhos_inscricao IS NOT NULL
        AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) x
GROUP BY x.sg_evento, x.ano_edicao, x.nr_max_trabalhos_inscricao,
         CASE
             WHEN x.nr_excedentes = x.nr_taxas THEN 'CONFORME'
             WHEN x.nr_taxas < x.nr_excedentes THEN 'TAXA_FALTANDO'
             ELSE 'TAXA_A_MAIS'
         END
ORDER BY x.sg_evento, x.ano_edicao, situacao;
