-- Q40 · Avançada · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/avancadas/Q40.sql
-- Técnicas: seleção antecipada; projeção antecipada; reordenação de junções
-- Explicação: a posição na edição só depende da auditoria agregada e da inscrição, então a janela e o
-- filtro das cinco primeiras (seleção) são aplicados antes das junções com categoria, edição e evento,
-- que passam a receber 100 linhas em vez de ~8.900.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       r.nr_posicao,
       r.cp_id_inscricao,
       c.nm_categoria,
       r.status_inscricao,
       r.nr_alteracoes,
       r.dt_ultima_alteracao
FROM (SELECT i.ce_edicao,
             i.nr_categoria,
             i.cp_id_inscricao,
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
      JOIN tbl_inscricao i ON i.cp_id_inscricao = a.cd_registro) r
JOIN tbl_categoria_inscricao c ON c.ce_edicao = r.ce_edicao
                              AND c.nr_categoria = r.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = r.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE r.nr_posicao <= 5
ORDER BY ev.sg_evento, ed.ano_edicao, r.nr_posicao;
