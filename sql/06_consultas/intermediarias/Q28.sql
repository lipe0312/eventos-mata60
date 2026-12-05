-- Q28 · Intermediária
-- Requisito(s): RF3, RF26
-- Pergunta: Como se distribuem os participantes por país e faixa etária em cada evento?
-- Justificativa: o RF3 mantém o cadastro único de participantes; a consulta descreve o público de cada evento por país e idade, variante do relatório xi do RF26.
-- Tabelas: tbl_pessoa, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT, SUBCONSULTA
SET SCHEMA 'eventos';

SELECT x.sg_evento,
       x.pais_pessoa,
       CASE
           WHEN x.nr_idade IS NULL THEN 'N/I'
           WHEN x.nr_idade < 25 THEN '00-24'
           WHEN x.nr_idade < 35 THEN '25-34'
           WHEN x.nr_idade < 45 THEN '35-44'
           WHEN x.nr_idade < 60 THEN '45-59'
           ELSE '60+'
       END AS faixa_etaria,
       COUNT(DISTINCT x.cp_id_pessoa) AS nr_participantes
FROM (SELECT ev.sg_evento,
             p.cp_id_pessoa,
             p.pais_pessoa,
             EXTRACT(YEAR FROM ed.dt_inicio_evento) - EXTRACT(YEAR FROM p.dt_nascimento)
               - CASE WHEN EXTRACT(MONTH FROM ed.dt_inicio_evento) * 100 + EXTRACT(DAY FROM ed.dt_inicio_evento)
                         < EXTRACT(MONTH FROM p.dt_nascimento) * 100 + EXTRACT(DAY FROM p.dt_nascimento)
                      THEN 1 ELSE 0 END AS nr_idade
      FROM tbl_pessoa p
      JOIN tbl_inscricao i ON i.ce_pessoa = p.cp_id_pessoa
      JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
      JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
      WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) x
GROUP BY x.sg_evento, x.pais_pessoa,
         CASE
             WHEN x.nr_idade IS NULL THEN 'N/I'
             WHEN x.nr_idade < 25 THEN '00-24'
             WHEN x.nr_idade < 35 THEN '25-34'
             WHEN x.nr_idade < 45 THEN '35-44'
             WHEN x.nr_idade < 60 THEN '45-59'
             ELSE '60+'
         END
ORDER BY x.sg_evento, x.pais_pessoa, faixa_etaria;
