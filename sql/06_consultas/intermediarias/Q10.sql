-- Q10 · Intermediária
-- Requisito(s): RF26, RF8
-- Pergunta: Quantos documentos aguardam análise por edição e categoria, e desde quando?
-- Justificativa: é o relatório xii do RF26, sobre os documentos de comprovação de categoria exigidos pelo RF8.
-- Tabelas: tbl_documento_comprovacao, tbl_inscricao, tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       c.nm_categoria,
       COUNT(*) AS nr_pendentes,
       MIN(d.dt_envio) AS dt_envio_mais_antigo,
       MAX(CURRENT_DATE - CAST(d.dt_envio AS date)) AS nr_dias_maior_espera
FROM tbl_documento_comprovacao d
JOIN tbl_inscricao i ON i.cp_id_inscricao = d.ce_inscricao
JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                              AND c.nr_categoria = i.nr_categoria
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = c.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE d.status_documento = 'PENDENTE'
GROUP BY ev.sg_evento, ed.ano_edicao, c.nr_categoria, c.nm_categoria
ORDER BY ev.sg_evento, ed.ano_edicao, c.nr_categoria;
