-- Q36 · Avançada
-- Requisito(s): RF22, RE16
-- Pergunta: Quantos certificados válidos de cada edição e tipo não têm lastro (presença, autoria, credenciamento ou papel na organização)?
-- Justificativa: pelo RF22 o certificado só cabe a quem é elegível e o RE16 diz quais estão válidos; a consulta audita as emissões válidas com os mesmos critérios do trigger de emissão: participação exige inscrição quitada, credenciamento quando a edição o exige e a frequência mínima; atividade exige seleção CONFIRMADA com presença em inscrição quitada; autoria e organização exigem o vínculo na edição.
-- Tabelas: tbl_certificado, tbl_inscricao_atividade, tbl_inscricao, tbl_autoria, tbl_organizacao_edicao, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       ce.tp_certificado,
       COUNT(*) AS nr_validos,
       SUM(CASE
               WHEN ce.tp_certificado = 'ATIVIDADE' AND NOT EXISTS (
                        SELECT 1
                        FROM tbl_inscricao_atividade ia
                        JOIN tbl_inscricao i ON i.cp_id_inscricao = ia.ce_inscricao
                        WHERE i.ce_pessoa = ce.ce_pessoa
                          AND i.status_inscricao IN ('PAGA', 'CONCLUIDA')
                          AND ia.ce_edicao_atividade = ce.ce_edicao
                          AND ia.nr_atividade = ce.nr_atividade
                          AND ia.status_inscricao_atividade = 'CONFIRMADA'
                          AND ia.dt_presenca IS NOT NULL) THEN 1
               WHEN ce.tp_certificado = 'AUTORIA' AND NOT EXISTS (
                        SELECT 1
                        FROM tbl_autoria au
                        WHERE au.ce_pessoa = ce.ce_pessoa
                          AND au.ce_edicao = ce.ce_edicao) THEN 1
               WHEN ce.tp_certificado = 'PARTICIPACAO' AND NOT EXISTS (
                        SELECT 1
                        FROM tbl_inscricao i
                        WHERE i.ce_pessoa = ce.ce_pessoa
                          AND i.ce_edicao = ce.ce_edicao
                          AND i.status_inscricao IN ('PAGA', 'CONCLUIDA')
                          AND (NOT ed.ind_exige_credenciamento OR i.dt_credenciamento IS NOT NULL)
                          AND (ed.pc_frequencia_minima IS NULL
                               OR EXISTS (SELECT 1
                                          FROM tbl_inscricao_atividade fa
                                          WHERE fa.ce_inscricao = i.cp_id_inscricao
                                            AND fa.status_inscricao_atividade = 'CONFIRMADA'
                                          HAVING COUNT(*) > 0
                                             AND COUNT(fa.dt_presenca) * 100 >= ed.pc_frequencia_minima * COUNT(*)))) THEN 1
               WHEN ce.tp_certificado = 'ORGANIZACAO' AND NOT EXISTS (
                        SELECT 1
                        FROM tbl_organizacao_edicao o
                        WHERE o.ce_pessoa = ce.ce_pessoa
                          AND o.ce_edicao = ce.ce_edicao) THEN 1
               ELSE 0
           END) AS nr_sem_lastro
FROM tbl_certificado ce
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = ce.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
WHERE ce.status_certificado = 'VALIDO'
GROUP BY ev.sg_evento, ed.ano_edicao, ce.tp_certificado
ORDER BY ev.sg_evento, ed.ano_edicao, ce.tp_certificado;
