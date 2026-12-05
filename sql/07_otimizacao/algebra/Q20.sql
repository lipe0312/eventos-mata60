-- Q20 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q20.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: a inscrição ativa é filtrada e projetada antes da junção por intervalo com o vínculo;
-- o COUNT(DISTINCT) vira duas agregações por chave (inscrição distinta por edição, categoria e tipo
-- de vínculo, depois contagem). Categoria, edição e evento entram nas ~150 linhas finais.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       x.tp_vinculo,
       x.nr_inscritos
FROM (SELECT d.ce_edicao,
             d.nr_categoria,
             d.tp_vinculo,
             COUNT(*) AS nr_inscritos
      FROM (SELECT i.ce_edicao,
                   i.nr_categoria,
                   v.tp_vinculo,
                   i.cp_id_inscricao
            FROM (SELECT cp_id_inscricao,
                         ce_pessoa,
                         ce_edicao,
                         nr_categoria,
                         CAST(dt_inscricao AS date) AS dt_inscricao
                  FROM tbl_inscricao
                  WHERE status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) i
            JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                            AND v.dt_inicio_vinculo <= i.dt_inscricao
                                            AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= i.dt_inscricao)
            GROUP BY i.ce_edicao, i.nr_categoria, v.tp_vinculo, i.cp_id_inscricao) d
      GROUP BY d.ce_edicao, d.nr_categoria, d.tp_vinculo) x
JOIN tbl_categoria_inscricao c ON c.ce_edicao = x.ce_edicao
                              AND c.nr_categoria = x.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, x.tp_vinculo;
