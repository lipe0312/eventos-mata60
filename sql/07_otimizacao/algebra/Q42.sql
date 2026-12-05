-- Q42 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q42.sql
-- Técnicas: subconsulta correlacionada por semijunção; seleção antecipada; agregação antecipada; reordenação de junções
-- Explicação: o EXISTS dentro do CASE era executado como subplano para cada inscrição expirada,
-- varrendo a inscrição inteira. Ele passa para o WHERE de uma tabela derivada só com as expiradas,
-- onde vira semijunção por hash; as contagens são feitas por edição e faixa antes de juntar faixa,
-- edição e evento.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       n.nr_inscricoes,
       n.nr_expiradas,
       CAST(100.0 * n.nr_expiradas / n.nr_inscricoes AS numeric(5,2)) AS pc_expiracao,
       COALESCE(r.nr_expiradas_reinscritas, 0) AS nr_expiradas_reinscritas
FROM (SELECT ce_edicao,
             nr_faixa,
             COUNT(*) AS nr_inscricoes,
             SUM(CASE WHEN status_inscricao = 'EXPIRADA' THEN 1 ELSE 0 END) AS nr_expiradas
      FROM tbl_inscricao
      GROUP BY ce_edicao, nr_faixa) n
LEFT JOIN (SELECT e.ce_edicao,
                  e.nr_faixa,
                  COUNT(*) AS nr_expiradas_reinscritas
           FROM tbl_inscricao e
           WHERE e.status_inscricao = 'EXPIRADA'
             AND EXISTS (SELECT 1
                         FROM tbl_inscricao i2
                         WHERE i2.ce_pessoa = e.ce_pessoa
                           AND i2.ce_edicao = e.ce_edicao
                           AND i2.dt_inscricao > e.dt_inscricao)
           GROUP BY e.ce_edicao, e.nr_faixa) r ON r.ce_edicao = n.ce_edicao
                                              AND r.nr_faixa = n.nr_faixa
JOIN tbl_faixa_inscricao f ON f.ce_edicao = n.ce_edicao
                          AND f.nr_faixa = n.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = f.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa;
