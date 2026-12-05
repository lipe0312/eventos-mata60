-- Q42 · Avançada
-- Requisito(s): RE2, RE11
-- Pergunta: Qual a taxa de expiração por faixa, e quantas inscrições expiradas têm uma inscrição posterior da mesma pessoa na mesma edição?
-- Justificativa: o RE2 reserva o preço por um prazo e o RE11 expira a inscrição não paga; a consulta mede a expiração por faixa e verifica a reinscrição na mesma edição. A unidade é a inscrição expirada, não a pessoa: duas tentativas expiradas da mesma pessoa contam duas vezes.
-- Tabelas: tbl_inscricao, tbl_faixa_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       f.nr_faixa,
       f.nm_faixa,
       COUNT(*) AS nr_inscricoes,
       SUM(CASE WHEN i.status_inscricao = 'EXPIRADA' THEN 1 ELSE 0 END) AS nr_expiradas,
       CAST(100.0 * SUM(CASE WHEN i.status_inscricao = 'EXPIRADA' THEN 1 ELSE 0 END) / COUNT(*) AS numeric(5,2)) AS pc_expiracao,
       SUM(CASE WHEN i.status_inscricao = 'EXPIRADA'
                 AND EXISTS (SELECT 1
                             FROM tbl_inscricao i2
                             WHERE i2.ce_pessoa = i.ce_pessoa
                               AND i2.ce_edicao = i.ce_edicao
                               AND i2.dt_inscricao > i.dt_inscricao)
                THEN 1 ELSE 0 END) AS nr_expiradas_reinscritas
FROM tbl_inscricao i
JOIN tbl_faixa_inscricao f ON f.ce_edicao = i.ce_edicao
                          AND f.nr_faixa = i.nr_faixa
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = f.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.ano_edicao, f.nr_faixa, f.nm_faixa
ORDER BY ev.sg_evento, ed.ano_edicao, f.nr_faixa;
