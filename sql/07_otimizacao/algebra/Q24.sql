-- Q24 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q24.sql
-- Técnicas: projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: as 18.000 respostas juntam só com a inscrição (para obter a edição) e são agregadas
-- por edição e termo; termo, edição e evento entram depois, sobre ~40 grupos.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       t.nm_termo,
       t.nr_versao,
       x.nr_respostas,
       x.nr_aceites,
       CAST(100.0 * x.nr_aceites / x.nr_respostas AS numeric(5,2)) AS pc_aceite
FROM (SELECT i.ce_edicao,
             rt.ce_termo,
             COUNT(*) AS nr_respostas,
             SUM(CASE WHEN rt.ind_aceite THEN 1 ELSE 0 END) AS nr_aceites
      FROM tbl_resposta_termo rt
      JOIN tbl_inscricao i ON i.cp_id_inscricao = rt.ce_inscricao
      GROUP BY i.ce_edicao, rt.ce_termo) x
JOIN tbl_termo t ON t.cp_id_termo = x.ce_termo
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, t.nm_termo, t.nr_versao;
