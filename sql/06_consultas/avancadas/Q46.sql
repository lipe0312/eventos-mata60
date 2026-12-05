-- Q46 · Avançada
-- Requisito(s): RF10, RE17, RF2, RF28
-- Pergunta: Há seleções em atividade de edição que não é a da inscrição nem agregada a ela, e quantas seleções estão fora da restrição de categoria vigente da atividade, contando as feitas antes da restrição?
-- Justificativa: o RF10 e o RE17 restringem atividades a categorias e o RF2 só permite atividades da própria edição ou de uma agregada; são regras entre linhas (RF28) que a consulta confere nos dados. A categoria é comparada pela chave completa (edição, número), como no trigger da seleção, e frente à restrição vigente hoje. A coluna nr_fora_restricao_vigente não mede violação: inclui as seleções feitas antes de a restrição existir, que continuam válidas pela regra adotada no E13-I1 (restrição nova vale só para seleções futuras); uma seleção nova fora da restrição é recusada pelo trigger.
-- Tabelas: tbl_inscricao_atividade, tbl_inscricao, tbl_atividade, tbl_restricao_atividade, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ea.ano_edicao,
       COUNT(*) AS nr_selecoes,
       SUM(CASE WHEN a.ce_edicao <> i.ce_edicao
                 AND ea.ce_edicao_agregadora IS DISTINCT FROM i.ce_edicao
                THEN 1 ELSE 0 END) AS nr_edicao_nao_permitida,
       SUM(CASE WHEN EXISTS (SELECT 1
                             FROM tbl_restricao_atividade r
                             WHERE r.ce_edicao = a.ce_edicao
                               AND r.nr_atividade = a.nr_atividade)
                 AND NOT EXISTS (SELECT 1
                                 FROM tbl_restricao_atividade r
                                 WHERE r.ce_edicao = a.ce_edicao
                                   AND r.nr_atividade = a.nr_atividade
                                   AND r.ce_edicao = i.ce_edicao
                                   AND r.nr_categoria = i.nr_categoria)
                THEN 1 ELSE 0 END) AS nr_fora_restricao_vigente
FROM tbl_inscricao_atividade ia
JOIN tbl_inscricao i ON i.cp_id_inscricao = ia.ce_inscricao
JOIN tbl_atividade a ON a.ce_edicao = ia.ce_edicao_atividade
                    AND a.nr_atividade = ia.nr_atividade
JOIN tbl_edicao_evento ea ON ea.cp_id_edicao = a.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ea.ce_evento
GROUP BY ev.sg_evento, ea.cp_id_edicao, ea.ano_edicao
ORDER BY ev.sg_evento, ea.ano_edicao;
