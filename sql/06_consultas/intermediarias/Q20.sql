-- Q20 · Intermediária
-- Requisito(s): RF16, RE14
-- Pergunta: Quantos inscritos ativos há por tipo de vínculo vigente e categoria em cada edição?
-- Justificativa: o RE14 registra o tipo de vínculo e o RF16 o vínculo com período; cruzar o tipo com a categoria permite conferir, por exemplo, estudantes inscritos como estudante.
-- Tabelas: tbl_inscricao, tbl_vinculo_institucional, tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       v.tp_vinculo,
       COUNT(DISTINCT i.cp_id_inscricao) AS nr_inscritos
FROM tbl_inscricao i
JOIN tbl_vinculo_institucional v ON v.ce_pessoa = i.ce_pessoa
                                AND v.dt_inicio_vinculo <= CAST(i.dt_inscricao AS date)
                                AND (v.dt_fim_vinculo IS NULL OR v.dt_fim_vinculo >= CAST(i.dt_inscricao AS date))
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria, v.tp_vinculo
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, v.tp_vinculo;
