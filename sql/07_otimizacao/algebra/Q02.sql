-- Q02 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q02.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: a inscrição é filtrada e reduzida às colunas usadas antes da junção por intervalo
-- com o vínculo. O COUNT(DISTINCT) vira duas agregações por chave inteira (inscrição distinta por
-- edição e instituição, depois contagem), e instituição, edição e evento entram só nas ~80 linhas finais.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       ins.cp_id_instituicao,
       ins.sg_instituicao,
       x.nr_inscritos
FROM (SELECT d.ce_edicao,
             d.ce_instituicao,
             COUNT(*) AS nr_inscritos
      FROM (SELECT i.ce_edicao,
                   v.ce_instituicao,
                   i.cp_id_inscricao
            FROM (SELECT cp_id_inscricao,
                         ce_pessoa,
                         ce_edicao,
                         CAST(dt_inscricao AS date) AS dt_inscricao
                  FROM tbl_inscricao
                  WHERE status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) i
            JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                            AND v.dt_inicio_vinculo <= i.dt_inscricao
                                            AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= i.dt_inscricao)
            GROUP BY i.ce_edicao, v.ce_instituicao, i.cp_id_inscricao) d
      GROUP BY d.ce_edicao, d.ce_instituicao) x
JOIN tbl_instituicao ins ON ins.cp_id_instituicao = x.ce_instituicao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.nr_inscritos DESC, ins.cp_id_instituicao;
