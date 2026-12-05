-- Q26 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q26.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: a auditoria é filtrada por tabela, reduzida a 4 colunas (saem as colunas largas) e
-- agregada por registro, operação e mês antes da junção com a inscrição; o COUNT(DISTINCT cd_registro)
-- vira COUNT(*) desses grupos. Edição e evento entram só nas ~40 linhas finais.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.tp_operacao,
       x.nr_ano,
       x.nr_mes,
       x.nr_operacoes,
       x.nr_inscricoes
FROM (SELECT i.ce_edicao,
             a.tp_operacao,
             a.nr_ano,
             a.nr_mes,
             CAST(SUM(a.nr_operacoes) AS bigint) AS nr_operacoes,
             COUNT(*) AS nr_inscricoes
      FROM (SELECT cd_registro,
                   tp_operacao,
                   EXTRACT(YEAR FROM dt_operacao) AS nr_ano,
                   EXTRACT(MONTH FROM dt_operacao) AS nr_mes,
                   COUNT(*) AS nr_operacoes
            FROM tbl_auditoria
            WHERE nm_tabela = 'tbl_inscricao'
            GROUP BY cd_registro, tp_operacao, EXTRACT(YEAR FROM dt_operacao), EXTRACT(MONTH FROM dt_operacao)) a
      JOIN tbl_inscricao i ON i.cp_id_inscricao = a.cd_registro
      GROUP BY i.ce_edicao, a.tp_operacao, a.nr_ano, a.nr_mes) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
ORDER BY ev.sg_evento, ed.ano_edicao, x.nr_ano, x.nr_mes, x.tp_operacao;
