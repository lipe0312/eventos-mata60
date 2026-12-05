-- Q37 · Avançada
-- Requisito(s): RE16, RF27
-- Pergunta: Quantos certificados foram revogados e reemitidos, e em quanto tempo, por edição e tipo?
-- Justificativa: o RE16 permite revogar e reemitir sem perder o histórico, e o RF27 exige histórico preservado; a consulta mede as reemissões e o intervalo até elas.
-- Tabelas: tbl_certificado, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       x.tp_certificado,
       COUNT(*) AS nr_revogados,
       COUNT(x.dt_reemissao) AS nr_reemitidos,
       AVG(x.dt_reemissao - x.dt_emissao) AS intervalo_medio_reemissao
FROM (SELECT ce.cp_id_certificado,
             ce.ce_edicao,
             ce.tp_certificado,
             ce.status_certificado,
             ce.dt_emissao,
             LEAD(ce.dt_emissao) OVER (PARTITION BY ce.ce_pessoa, ce.ce_edicao, ce.tp_certificado, ce.nr_atividade
                                       ORDER BY ce.dt_emissao, ce.cp_id_certificado) AS dt_reemissao
      FROM tbl_certificado ce) x
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = x.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE x.status_certificado = 'REVOGADO'
GROUP BY ev.sg_evento, ed.ano_edicao, x.tp_certificado
ORDER BY ev.sg_evento, ed.ano_edicao, x.tp_certificado;
