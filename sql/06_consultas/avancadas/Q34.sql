-- Q34 · Avançada
-- Requisito(s): RF26, RF19, RE9
-- Pergunta: Quais trabalhos ainda não têm inscrição elegível para publicação?
-- Justificativa: é o relatório viii do RF26; pelo RF19 e pelo RE9 a cobertura só vale se vier de uma inscrição quitada de um autor em categoria de autor.
-- Tabelas: tbl_trabalho, tbl_autoria, tbl_inscricao, tbl_categoria_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       t.nr_trabalho,
       t.cd_trabalho_externo,
       t.titulo_trabalho,
       t.status_trabalho,
       COUNT(au.ce_pessoa) AS nr_autores,
       COUNT(au.ce_inscricao_cobertura) AS nr_coberturas_informadas
FROM tbl_trabalho t
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = t.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
JOIN tbl_autoria au ON au.ce_edicao = t.ce_edicao
                   AND au.nr_trabalho = t.nr_trabalho
WHERE NOT EXISTS (SELECT 1
                  FROM tbl_autoria a2
                  JOIN tbl_inscricao i ON i.cp_id_inscricao = a2.ce_inscricao_cobertura
                  JOIN tbl_categoria_inscricao c ON c.ce_edicao = i.ce_edicao
                                                AND c.nr_categoria = i.nr_categoria
                  WHERE a2.ce_edicao = t.ce_edicao
                    AND a2.nr_trabalho = t.nr_trabalho
                    AND i.status_inscricao IN ('PAGA', 'CONCLUIDA')
                    AND c.ind_categoria_autor)
GROUP BY ev.sg_evento, ed.ano_edicao, t.ce_edicao, t.nr_trabalho, t.cd_trabalho_externo, t.titulo_trabalho, t.status_trabalho
ORDER BY ev.sg_evento, ed.ano_edicao, t.nr_trabalho;
