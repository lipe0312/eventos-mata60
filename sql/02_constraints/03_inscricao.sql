SET SCHEMA 'eventos';

CREATE FUNCTION fn_saldo_inscricao(p_inscricao bigint) RETURNS numeric
LANGUAGE plpgsql STABLE SET search_path = eventos AS $$
DECLARE
    v_devido numeric(12,2);
    v_pago   numeric(12,2);
BEGIN
    SELECT COALESCE(SUM(CASE WHEN tp_item = 'DESCONTO' THEN -vl_item ELSE vl_item END), 0)
      INTO v_devido
      FROM tbl_item_financeiro
     WHERE ce_inscricao = p_inscricao AND status_item = 'VALIDO';
    SELECT COALESCE(SUM(vl_pagamento), 0)
      INTO v_pago
      FROM tbl_pagamento
     WHERE ce_inscricao = p_inscricao AND status_pagamento = 'CONFIRMADO';
    RETURN v_devido - v_pago;
END;
$$;

CREATE FUNCTION fn_validar_preco_inscricao(
    p_pessoa bigint, p_edicao bigint, p_faixa smallint, p_tp varchar(20), p_data timestamp
) RETURNS void
LANGUAGE plpgsql STABLE SET search_path = eventos AS $$
DECLARE
    v_tp       varchar(20) := p_tp;
    v_dia      date := CAST(p_data AS date);
    v_vigente  boolean;
    v_anterior boolean;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM tbl_faixa_inscricao
         WHERE ce_edicao = p_edicao
           AND nr_faixa = p_faixa
           AND dt_inicio_faixa <= p_data
           AND p_data < dt_fim_faixa
    ) THEN
        RAISE EXCEPTION 'fn_validar_preco_inscricao: a faixa do preço não está vigente na data da inscrição';
    END IF;
    v_vigente := EXISTS (
        SELECT 1 FROM tbl_periodo_associacao
         WHERE ce_pessoa = p_pessoa
           AND dt_inicio_associacao <= v_dia
           AND dt_fim_associacao >= v_dia
    );
    v_anterior := EXISTS (
        SELECT 1 FROM tbl_periodo_associacao
         WHERE ce_pessoa = p_pessoa
           AND dt_fim_associacao < v_dia
    );
    IF (v_tp = 'ASSOCIADO' AND NOT v_vigente)
       OR (v_tp IN ('NAO_ASSOCIADO', 'COMBO_NOVA', 'COMBO_RENOVACAO') AND v_vigente)
       OR (v_tp = 'COMBO_NOVA' AND v_anterior)
       OR (v_tp = 'COMBO_RENOVACAO' AND NOT v_anterior) THEN
        RAISE EXCEPTION 'fn_validar_preco_inscricao: % incompatível com a situação de associação da pessoa em %', v_tp, v_dia;
    END IF;
END;
$$;

CREATE FUNCTION fn_gerar_itens_inscricao(p_inscricao bigint, p_data timestamp) RETURNS void
LANGUAGE plpgsql SET search_path = eventos AS $$
DECLARE
    v_nr        smallint;
    v_insc      numeric(10,2);
    v_assoc     numeric(10,2);
    v_beneficio bigint;
    v_tp_benef  varchar(20);
    v_pc        numeric(5,2);
BEGIN
    SELECT p.vl_inscricao, p.vl_associacao, i.ce_beneficio
      INTO v_insc, v_assoc, v_beneficio
      FROM tbl_inscricao i
      JOIN tbl_preco p
        ON p.ce_edicao = i.ce_edicao
       AND p.nr_categoria = i.nr_categoria
       AND p.nr_faixa = i.nr_faixa
       AND p.tp_associacao = i.tp_associacao
     WHERE i.cp_id_inscricao = p_inscricao;
    SELECT COALESCE(MAX(nr_item), 0) INTO v_nr FROM tbl_item_financeiro WHERE ce_inscricao = p_inscricao;

    v_nr := v_nr + 1;
    INSERT INTO tbl_item_financeiro (ce_inscricao, nr_item, tp_item, vl_item, status_item, dt_criacao)
    VALUES (p_inscricao, v_nr, 'INSCRICAO', v_insc, 'VALIDO', p_data);

    IF v_assoc IS NOT NULL THEN
        v_nr := v_nr + 1;
        INSERT INTO tbl_item_financeiro (ce_inscricao, nr_item, tp_item, vl_item, status_item, dt_criacao)
        VALUES (p_inscricao, v_nr, 'ASSOCIACAO', v_assoc, 'VALIDO', p_data);
    END IF;

    IF v_beneficio IS NOT NULL THEN
        SELECT tp_beneficio, pc_desconto INTO v_tp_benef, v_pc FROM tbl_beneficio WHERE cp_id_beneficio = v_beneficio;
        v_nr := v_nr + 1;
        INSERT INTO tbl_item_financeiro (ce_inscricao, nr_item, tp_item, vl_item, status_item, dt_criacao)
        VALUES (
            p_inscricao, v_nr, 'DESCONTO',
            CASE WHEN v_tp_benef = 'GRATUIDADE' THEN v_insc ELSE ROUND(v_insc * v_pc / 100, 2) END,
            'VALIDO', p_data
        );
    END IF;
END;
$$;

CREATE FUNCTION fn_inscricao_insert() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
BEGIN
    IF NEW.status_inscricao <> 'INICIADA' THEN
        RAISE EXCEPTION 'fn_inscricao_insert: toda inscrição começa como INICIADA';
    END IF;
    PERFORM fn_validar_preco_inscricao(NEW.ce_pessoa, NEW.ce_edicao, NEW.nr_faixa, NEW.tp_associacao, NEW.dt_inscricao);
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_inscricao_insert
BEFORE INSERT ON tbl_inscricao
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_insert();

CREATE FUNCTION fn_inscricao_itens() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
BEGIN
    PERFORM fn_gerar_itens_inscricao(NEW.cp_id_inscricao, NEW.dt_inscricao);
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_inscricao_itens
AFTER INSERT ON tbl_inscricao
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_itens();

CREATE FUNCTION fn_inscricao_beneficio() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_b      tbl_beneficio%ROWTYPE;
    v_dia    date;
BEGIN
    IF NEW.ce_beneficio IS NULL THEN
        RETURN NEW;
    END IF;
    IF TG_OP = 'UPDATE'
       AND NEW.ce_beneficio IS NOT DISTINCT FROM OLD.ce_beneficio
       AND NEW.dt_uso_beneficio IS NOT DISTINCT FROM OLD.dt_uso_beneficio THEN
        RETURN NEW;
    END IF;

    -- Bloqueio ISO: UPDATE sem efeito no benefício serializa os usos concorrentes antes das contagens.
    UPDATE tbl_beneficio SET nr_limite_periodo = nr_limite_periodo WHERE cp_id_beneficio = NEW.ce_beneficio;
    SELECT * INTO v_b FROM tbl_beneficio WHERE cp_id_beneficio = NEW.ce_beneficio;
    v_dia := CAST(NEW.dt_uso_beneficio AS date);

    IF v_dia < v_b.dt_inicio_vigencia OR v_dia > v_b.dt_fim_vigencia THEN
        RAISE EXCEPTION 'fn_inscricao_beneficio: benefício fora da vigência';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM tbl_instituicao WHERE cp_id_instituicao = v_b.ce_instituicao AND ind_associada
    ) THEN
        RAISE EXCEPTION 'fn_inscricao_beneficio: a instituição do benefício não é associada';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM tbl_vinculo_institucional
         WHERE ce_pessoa = NEW.ce_pessoa
           AND ce_instituicao = v_b.ce_instituicao
           AND dt_inicio_vinculo <= v_dia
           AND (dt_fim_vinculo IS NULL OR dt_fim_vinculo >= v_dia)
    ) THEN
        RAISE EXCEPTION 'fn_inscricao_beneficio: a pessoa não tem vínculo vigente com a instituição';
    END IF;
    IF EXISTS (
        SELECT 1 FROM tbl_inscricao i
         WHERE i.ce_beneficio = NEW.ce_beneficio
           AND i.ce_pessoa = NEW.ce_pessoa
           AND i.ce_edicao = NEW.ce_edicao
           AND i.cp_id_inscricao <> NEW.cp_id_inscricao
           AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')
    ) THEN
        RAISE EXCEPTION 'fn_inscricao_beneficio: benefício já utilizado pela pessoa nesta edição';
    END IF;
    IF (SELECT COUNT(*) FROM tbl_inscricao
         WHERE ce_beneficio = NEW.ce_beneficio
           AND cp_id_inscricao <> NEW.cp_id_inscricao
           AND status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) >= v_b.nr_limite_periodo THEN
        RAISE EXCEPTION 'fn_inscricao_beneficio: limite do benefício no período atingido';
    END IF;
    IF (SELECT COUNT(*) FROM tbl_inscricao i
         WHERE i.ce_beneficio = NEW.ce_beneficio
           AND i.ce_edicao = NEW.ce_edicao
           AND i.cp_id_inscricao <> NEW.cp_id_inscricao
           AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) >= v_b.nr_limite_por_edicao THEN
        RAISE EXCEPTION 'fn_inscricao_beneficio: limite do benefício na edição atingido';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_inscricao_beneficio
BEFORE INSERT OR UPDATE OF ce_beneficio, dt_uso_beneficio ON tbl_inscricao
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_beneficio();

CREATE FUNCTION fn_inscricao_update() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_edicao      tbl_edicao_evento%ROWTYPE;
    v_exige       boolean;
    v_preco_mudou boolean;
BEGIN
    IF OLD.status_inscricao IN ('CANCELADA', 'EXPIRADA', 'CONCLUIDA') THEN
        RAISE EXCEPTION 'fn_inscricao_update: inscrição % finalizada não pode ser alterada', OLD.cp_id_inscricao;
    END IF;
    IF NEW.ce_pessoa <> OLD.ce_pessoa
       OR NEW.dt_inscricao <> OLD.dt_inscricao THEN
        RAISE EXCEPTION 'fn_inscricao_update: pessoa e data da inscrição são imutáveis';
    END IF;
    IF NEW.ce_edicao <> OLD.ce_edicao THEN
        RAISE EXCEPTION 'fn_inscricao_update: o novo preço pertence a outra edição';
    END IF;

    v_preco_mudou := NEW.nr_categoria <> OLD.nr_categoria
                  OR NEW.nr_faixa <> OLD.nr_faixa
                  OR NEW.tp_associacao <> OLD.tp_associacao;

    IF v_preco_mudou OR NEW.ce_beneficio IS DISTINCT FROM OLD.ce_beneficio THEN
        -- Os itens do preço novo só nascem no AFTER (fn_inscricao_pos_update). Mudar a situação
        -- no mesmo comando conferiria o saldo e a comprovação com os itens e a categoria antigos.
        IF NEW.status_inscricao <> OLD.status_inscricao THEN
            RAISE EXCEPTION 'fn_inscricao_update: troca de preço ou benefício e troca de situação exigem comandos separados';
        END IF;
        IF OLD.status_inscricao NOT IN ('INICIADA', 'AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO') THEN
            RAISE EXCEPTION 'fn_inscricao_update: preço e benefício só mudam antes do pagamento';
        END IF;
        IF v_preco_mudou THEN
            PERFORM fn_validar_preco_inscricao(NEW.ce_pessoa, NEW.ce_edicao, NEW.nr_faixa, NEW.tp_associacao, NEW.dt_inscricao);
        END IF;
    END IF;

    SELECT * INTO v_edicao FROM tbl_edicao_evento WHERE cp_id_edicao = NEW.ce_edicao;
    SELECT ind_exige_comprovacao INTO v_exige
      FROM tbl_categoria_inscricao
     WHERE ce_edicao = NEW.ce_edicao AND nr_categoria = NEW.nr_categoria;

    IF NEW.status_inscricao <> OLD.status_inscricao THEN
        IF NOT (
               (OLD.status_inscricao = 'INICIADA'
                    AND NEW.status_inscricao IN ('AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO', 'CANCELADA', 'EXPIRADA'))
            OR (OLD.status_inscricao = 'AGUARDANDO_VALIDACAO'
                    AND NEW.status_inscricao IN ('AGUARDANDO_PAGAMENTO', 'CANCELADA', 'EXPIRADA'))
            OR (OLD.status_inscricao = 'AGUARDANDO_PAGAMENTO'
                    AND NEW.status_inscricao IN ('PAGA', 'CANCELADA', 'EXPIRADA'))
            OR (OLD.status_inscricao = 'PAGA'
                    AND NEW.status_inscricao IN ('CONCLUIDA', 'CANCELADA'))
        ) THEN
            RAISE EXCEPTION 'fn_inscricao_update: transição % -> % não permitida',
                OLD.status_inscricao, NEW.status_inscricao;
        END IF;

        IF NEW.status_inscricao = 'AGUARDANDO_VALIDACAO' AND NOT v_exige THEN
            RAISE EXCEPTION 'fn_inscricao_update: a categoria não exige comprovação';
        ELSIF NEW.status_inscricao = 'PAGA' THEN
            IF fn_saldo_inscricao(NEW.cp_id_inscricao) > 0 THEN
                RAISE EXCEPTION 'fn_inscricao_update: pagamentos confirmados não quitam a inscrição';
            END IF;
            NEW.dt_confirmacao := COALESCE(NEW.dt_confirmacao, LOCALTIMESTAMP);
        ELSIF NEW.status_inscricao = 'CANCELADA' THEN
            NEW.dt_cancelamento := COALESCE(NEW.dt_cancelamento, LOCALTIMESTAMP);
        ELSIF NEW.status_inscricao = 'EXPIRADA'
              AND NEW.dt_inscricao + v_edicao.nr_dias_reserva * INTERVAL '1' DAY >= LOCALTIMESTAMP THEN
            RAISE EXCEPTION 'fn_inscricao_update: o prazo de reserva ainda não terminou';
        ELSIF NEW.status_inscricao = 'CONCLUIDA' AND v_edicao.dt_fim_evento >= CURRENT_DATE THEN
            RAISE EXCEPTION 'fn_inscricao_update: a edição ainda não terminou';
        END IF;
    END IF;

    IF NEW.status_inscricao = 'AGUARDANDO_PAGAMENTO'
       AND (NEW.status_inscricao <> OLD.status_inscricao OR v_preco_mudou)
       AND v_exige
       AND NOT EXISTS (
           SELECT 1 FROM tbl_documento_comprovacao
            WHERE ce_inscricao = NEW.cp_id_inscricao AND status_documento = 'APROVADO'
       ) THEN
        RAISE EXCEPTION 'fn_inscricao_update: a categoria exige documento aprovado antes do pagamento';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_inscricao_update
BEFORE UPDATE ON tbl_inscricao
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_update();

CREATE FUNCTION fn_inscricao_pos_update() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_edicao tbl_edicao_evento%ROWTYPE;
BEGIN
    IF NEW.nr_categoria <> OLD.nr_categoria
       OR NEW.nr_faixa <> OLD.nr_faixa
       OR NEW.tp_associacao <> OLD.tp_associacao
       OR NEW.ce_beneficio IS DISTINCT FROM OLD.ce_beneficio THEN
        UPDATE tbl_item_financeiro
           SET status_item = 'SUBSTITUIDO'
         WHERE ce_inscricao = NEW.cp_id_inscricao
           AND status_item = 'VALIDO'
           AND tp_item IN ('INSCRICAO', 'ASSOCIACAO', 'DESCONTO');
        PERFORM fn_gerar_itens_inscricao(NEW.cp_id_inscricao, LOCALTIMESTAMP);
    END IF;

    IF NEW.status_inscricao = OLD.status_inscricao THEN
        RETURN NULL;
    END IF;

    IF NEW.status_inscricao = 'PAGA' THEN
        UPDATE tbl_inscricao_atividade
           SET status_inscricao_atividade = 'CONFIRMADA'
         WHERE ce_inscricao = NEW.cp_id_inscricao
           AND status_inscricao_atividade = 'RESERVADA';
        IF NEW.tp_associacao IN ('COMBO_NOVA', 'COMBO_RENOVACAO') THEN
            INSERT INTO tbl_periodo_associacao (ce_pessoa, ce_inscricao_origem, dt_inicio_associacao, dt_fim_associacao)
            VALUES (
                NEW.ce_pessoa,
                NEW.cp_id_inscricao,
                CAST(NEW.dt_confirmacao AS date),
                CAST(NEW.dt_confirmacao + INTERVAL '1' YEAR - INTERVAL '1' DAY AS date)
            );
        END IF;

    ELSIF NEW.status_inscricao IN ('CANCELADA', 'EXPIRADA') THEN
        UPDATE tbl_inscricao_atividade
           SET status_inscricao_atividade = NEW.status_inscricao,
               dt_cancelamento = CASE WHEN NEW.status_inscricao = 'CANCELADA' THEN NEW.dt_cancelamento END
         WHERE ce_inscricao = NEW.cp_id_inscricao
           AND status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA');
        UPDATE tbl_item_financeiro
           SET status_item = 'CANCELADO'
         WHERE ce_inscricao = NEW.cp_id_inscricao
           AND status_item = 'VALIDO';
        -- Bloqueio ISO: mesma linha de pessoa travada por fn_autoria_cobertura; cobertura e cancelamento não se cruzam.
        UPDATE tbl_pessoa SET ind_anonimizada = ind_anonimizada WHERE cp_id_pessoa = NEW.ce_pessoa;
        -- Libera a cobertura dos trabalhos. A que gerou sobretaxa fica presa pela FK do item
        -- (histórico) e deixa de contar na regra de uma cobertura por trabalho (06_publicacao).
        UPDATE tbl_autoria
           SET ce_inscricao_cobertura = NULL
         WHERE ce_inscricao_cobertura = NEW.cp_id_inscricao
           AND NOT EXISTS (
               SELECT 1 FROM tbl_item_financeiro f
                WHERE f.ce_inscricao = tbl_autoria.ce_inscricao_cobertura
                  AND f.ce_edicao_trabalho = tbl_autoria.ce_edicao
                  AND f.nr_trabalho = tbl_autoria.nr_trabalho
           );
        UPDATE tbl_pagamento
           SET status_pagamento = CASE WHEN NEW.status_inscricao = 'CANCELADA' THEN 'CANCELADO' ELSE 'EXPIRADO' END
         WHERE ce_inscricao = NEW.cp_id_inscricao
           AND status_pagamento = 'PENDENTE';

        IF NEW.status_inscricao = 'CANCELADA' THEN
            SELECT * INTO v_edicao FROM tbl_edicao_evento WHERE cp_id_edicao = NEW.ce_edicao;
            IF v_edicao.pc_reembolso > 0
               AND NEW.dt_cancelamento <= v_edicao.dt_inicio_evento - v_edicao.nr_dias_limite_reembolso * INTERVAL '1' DAY THEN
                UPDATE tbl_pagamento
                   SET status_pagamento = 'ESTORNADO',
                       vl_reembolso = ROUND(vl_pagamento * v_edicao.pc_reembolso / 100, 2),
                       dt_reembolso = NEW.dt_cancelamento
                 WHERE ce_inscricao = NEW.cp_id_inscricao
                   AND status_pagamento = 'CONFIRMADO';
            END IF;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_inscricao_pos_update
AFTER UPDATE ON tbl_inscricao
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_pos_update();
