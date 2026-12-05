-- Q41 · Avançada
-- Requisito(s): RF25, RF13
-- Pergunta: Quais pagamentos foram alterados mais de uma vez, e como isso se distribui por forma de pagamento e edição?
-- Justificativa: o RF25 audita os pagamentos e o RF13 admite tentativas e mudanças de situação; a consulta acha pagamentos reprocessados e compara as formas.
-- Tabelas: tbl_auditoria, tbl_pagamento, tbl_inscricao, tbl_edicao_evento, tbl_evento
-- Recursos: SUBCONSULTA, JOIN, GROUP BY, COUNT, WINDOW
SET SCHEMA 'eventos';

SELECT ev.sg_evento,
       ed.ano_edicao,
       pg.tp_pagamento,
       COUNT(*) AS nr_pagamentos_reprocessados,
       CAST(AVG(a.nr_alteracoes) AS numeric(6,2)) AS nr_alteracoes_media,
       MAX(a.nr_alteracoes) AS nr_alteracoes_maximo,
       RANK() OVER (PARTITION BY ed.cp_id_edicao ORDER BY COUNT(*) DESC) AS nr_posicao
FROM (SELECT cd_registro, COUNT(*) AS nr_alteracoes
      FROM tbl_auditoria
      WHERE nm_tabela = 'tbl_pagamento'
        AND tp_operacao = 'UPDATE'
      GROUP BY cd_registro
      HAVING COUNT(*) > 1) a
JOIN tbl_pagamento pg ON pg.cp_id_pagamento = a.cd_registro
JOIN tbl_inscricao i ON i.cp_id_inscricao = pg.ce_inscricao
JOIN tbl_edicao_evento ed ON ed.cp_id_edicao = i.ce_edicao
JOIN tbl_evento ev ON ev.cp_id_evento = ed.ce_evento
GROUP BY ev.sg_evento, ed.cp_id_edicao, ed.ano_edicao, pg.tp_pagamento
ORDER BY ev.sg_evento, ed.ano_edicao, nr_posicao, pg.tp_pagamento;
