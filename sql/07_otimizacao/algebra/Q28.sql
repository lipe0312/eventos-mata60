-- Q28 · Intermediária · Plano 1 (álgebra relacional)
-- Original: sql/06_consultas/intermediarias/Q28.sql
-- Técnicas: seleção antecipada; projeção antecipada; agregação antecipada; reordenação de junções
-- Explicação: a idade é calculada uma vez por (evento, pessoa, idade) distintos, numa projeção com
-- eliminação de duplicatas que o otimizador não desfaz; a faixa etária sai dessa coluna pronta e o
-- COUNT(DISTINCT) vira COUNT(*) sobre (evento, país, faixa, pessoa). O evento entra por último.
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       y.pais_pessoa,
       y.faixa_etaria,
       COUNT(*) AS nr_participantes
FROM (SELECT x.ce_evento,
             x.pais_pessoa,
             CASE
                 WHEN x.nr_idade IS NULL THEN 'N/I'
                 WHEN x.nr_idade < 25 THEN '00-24'
                 WHEN x.nr_idade < 35 THEN '25-34'
                 WHEN x.nr_idade < 45 THEN '35-44'
                 WHEN x.nr_idade < 60 THEN '45-59'
                 ELSE '60+'
             END AS faixa_etaria,
             x.cp_id_pessoa
      FROM (SELECT ed.ce_evento,
                   p.cp_id_pessoa,
                   p.pais_pessoa,
                   EXTRACT(YEAR FROM ed.dt_inicio_evento) - EXTRACT(YEAR FROM p.dt_nascimento)
                     - CASE WHEN EXTRACT(MONTH FROM ed.dt_inicio_evento) * 100 + EXTRACT(DAY FROM ed.dt_inicio_evento)
                               < EXTRACT(MONTH FROM p.dt_nascimento) * 100 + EXTRACT(DAY FROM p.dt_nascimento)
                            THEN 1 ELSE 0 END AS nr_idade
            FROM tbl_inscricao i
            JOIN tbl_pessoa p ON p.cp_id_pessoa = i.ce_pessoa
            JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
            WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
            GROUP BY ed.ce_evento, p.cp_id_pessoa, p.pais_pessoa, ed.dt_inicio_evento, p.dt_nascimento) x
      GROUP BY x.ce_evento,
               x.pais_pessoa,
               CASE
                   WHEN x.nr_idade IS NULL THEN 'N/I'
                   WHEN x.nr_idade < 25 THEN '00-24'
                   WHEN x.nr_idade < 35 THEN '25-34'
                   WHEN x.nr_idade < 45 THEN '35-44'
                   WHEN x.nr_idade < 60 THEN '45-59'
                   ELSE '60+'
               END,
               x.cp_id_pessoa) y
JOIN tbl_evento ev ON ev.cp_id_evento = y.ce_evento
GROUP BY ev.sg_evento, y.pais_pessoa, y.faixa_etaria
ORDER BY ev.sg_evento, y.pais_pessoa, y.faixa_etaria;
