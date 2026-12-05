SET SCHEMA 'eventos';

CREATE FUNCTION fn_inscricao_atividade_insert() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_insc       tbl_inscricao%ROWTYPE;
    v_ativ       tbl_atividade%ROWTYPE;
    v_dias       smallint;
    v_ocupacao   bigint;
BEGIN
    SELECT * INTO v_insc FROM tbl_inscricao WHERE cp_id_inscricao = NEW.ce_inscricao;
    -- Bloqueio ISO: UPDATE sem efeito na atividade serializa as reservas concorrentes antes da contagem de vagas.
    UPDATE tbl_atividade SET nr_capacidade = nr_capacidade
     WHERE ce_edicao = NEW.ce_edicao_atividade AND nr_atividade = NEW.nr_atividade;
    SELECT * INTO v_ativ FROM tbl_atividade
     WHERE ce_edicao = NEW.ce_edicao_atividade AND nr_atividade = NEW.nr_atividade;

    IF NEW.ce_edicao_atividade <> v_insc.ce_edicao AND NOT EXISTS (
        SELECT 1 FROM tbl_edicao_evento
         WHERE cp_id_edicao = NEW.ce_edicao_atividade
           AND ce_edicao_agregadora = v_insc.ce_edicao
    ) THEN
        RAISE EXCEPTION 'fn_inscricao_atividade_insert: a atividade não pertence à edição da inscrição';
    END IF;
    -- A categoria é comparada pela chave completa (edição, número), nunca só pelo número.
    IF EXISTS (
           SELECT 1 FROM tbl_restricao_atividade
            WHERE ce_edicao = NEW.ce_edicao_atividade AND nr_atividade = NEW.nr_atividade
       )
       AND NOT EXISTS (
           SELECT 1 FROM tbl_restricao_atividade
            WHERE ce_edicao = NEW.ce_edicao_atividade AND nr_atividade = NEW.nr_atividade
              AND ce_edicao = v_insc.ce_edicao AND nr_categoria = v_insc.nr_categoria
       ) THEN
        RAISE EXCEPTION 'fn_inscricao_atividade_insert: a categoria da inscrição não pode selecionar esta atividade';
    END IF;

    IF NEW.status_inscricao_atividade = 'RESERVADA' THEN
        IF v_insc.status_inscricao NOT IN ('INICIADA', 'AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO') THEN
            RAISE EXCEPTION 'fn_inscricao_atividade_insert: reserva exige inscrição ainda não paga';
        END IF;
        SELECT nr_dias_reserva INTO v_dias FROM tbl_edicao_evento WHERE cp_id_edicao = v_insc.ce_edicao;
        NEW.dt_expira_reserva := COALESCE(NEW.dt_expira_reserva, v_insc.dt_inscricao + v_dias * INTERVAL '1' DAY);
    ELSIF NEW.status_inscricao_atividade = 'CONFIRMADA' THEN
        IF v_insc.status_inscricao <> 'PAGA' OR COALESCE(v_ativ.vl_atividade, 0) > 0 THEN
            RAISE EXCEPTION 'fn_inscricao_atividade_insert: só atividade gratuita é confirmada direto, em inscrição paga';
        END IF;
    ELSE
        RAISE EXCEPTION 'fn_inscricao_atividade_insert: toda inscrição em atividade começa RESERVADA ou CONFIRMADA';
    END IF;

    IF v_ativ.nr_capacidade IS NOT NULL THEN
        SELECT COUNT(*) INTO v_ocupacao
          FROM tbl_inscricao_atividade
         WHERE ce_edicao_atividade = NEW.ce_edicao_atividade
           AND nr_atividade = NEW.nr_atividade
           AND status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA');
        IF v_ocupacao >= v_ativ.nr_capacidade THEN
            RAISE EXCEPTION 'fn_inscricao_atividade_insert: atividade (%, %) sem vagas',
                NEW.ce_edicao_atividade, NEW.nr_atividade;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_inscricao_atividade_insert
BEFORE INSERT ON tbl_inscricao_atividade
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_atividade_insert();

CREATE FUNCTION fn_inscricao_atividade_tarifa() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_valor numeric(10,2);
    v_nr    smallint;
BEGIN
    SELECT vl_atividade INTO v_valor FROM tbl_atividade
     WHERE ce_edicao = NEW.ce_edicao_atividade AND nr_atividade = NEW.nr_atividade;
    IF COALESCE(v_valor, 0) > 0 THEN
        SELECT COALESCE(MAX(nr_item), 0) + 1 INTO v_nr
          FROM tbl_item_financeiro WHERE ce_inscricao = NEW.ce_inscricao;
        INSERT INTO tbl_item_financeiro
            (ce_inscricao, nr_item, ce_edicao_atividade, nr_atividade, tp_item, vl_item, status_item, dt_criacao)
        VALUES
            (NEW.ce_inscricao, v_nr, NEW.ce_edicao_atividade, NEW.nr_atividade, 'ATIVIDADE', v_valor, 'VALIDO', NEW.dt_inclusao);
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_inscricao_atividade_tarifa
AFTER INSERT ON tbl_inscricao_atividade
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_atividade_tarifa();

CREATE FUNCTION fn_inscricao_atividade_update() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
BEGIN
    IF NEW.ce_inscricao <> OLD.ce_inscricao
       OR NEW.ce_edicao_atividade <> OLD.ce_edicao_atividade
       OR NEW.nr_atividade <> OLD.nr_atividade
       OR NEW.dt_inclusao <> OLD.dt_inclusao THEN
        RAISE EXCEPTION 'fn_inscricao_atividade_update: inscrição, atividade e data de inclusão são imutáveis';
    END IF;
    IF NEW.status_inscricao_atividade <> OLD.status_inscricao_atividade THEN
        IF NOT (
               (OLD.status_inscricao_atividade = 'RESERVADA'
                    AND NEW.status_inscricao_atividade IN ('CONFIRMADA', 'CANCELADA', 'EXPIRADA'))
            OR (OLD.status_inscricao_atividade = 'CONFIRMADA' AND NEW.status_inscricao_atividade = 'CANCELADA')
        ) THEN
            RAISE EXCEPTION 'fn_inscricao_atividade_update: transição % -> % não permitida',
                OLD.status_inscricao_atividade, NEW.status_inscricao_atividade;
        END IF;
        IF NEW.status_inscricao_atividade = 'CANCELADA' THEN
            NEW.dt_cancelamento := COALESCE(NEW.dt_cancelamento, LOCALTIMESTAMP);
        END IF;
    ELSIF OLD.status_inscricao_atividade IN ('CANCELADA', 'EXPIRADA') THEN
        RAISE EXCEPTION 'fn_inscricao_atividade_update: inscrição em atividade finalizada não pode ser alterada';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_inscricao_atividade_update
BEFORE UPDATE ON tbl_inscricao_atividade
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_atividade_update();

CREATE FUNCTION fn_inscricao_atividade_cancela_item() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
BEGIN
    IF NEW.status_inscricao_atividade IN ('CANCELADA', 'EXPIRADA')
       AND OLD.status_inscricao_atividade NOT IN ('CANCELADA', 'EXPIRADA') THEN
        UPDATE tbl_item_financeiro
           SET status_item = 'CANCELADO'
         WHERE ce_inscricao = NEW.ce_inscricao
           AND ce_edicao_atividade = NEW.ce_edicao_atividade
           AND nr_atividade = NEW.nr_atividade
           AND status_item = 'VALIDO';
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_inscricao_atividade_cancela_item
AFTER UPDATE OF status_inscricao_atividade ON tbl_inscricao_atividade
FOR EACH ROW EXECUTE FUNCTION fn_inscricao_atividade_cancela_item();

-- A capacidade não cai abaixo da ocupação (seleções RESERVADA ou CONFIRMADA). O UPDATE já trava
-- a linha da atividade antes deste trigger, a mesma que a reserva trava por UPDATE sem efeito
-- (fn_inscricao_atividade_insert): reserva e redução se serializam. O WHEN deixa de fora esse
-- UPDATE sem efeito e qualquer aumento, por isso não há laço com a reserva.
CREATE FUNCTION fn_atividade_capacidade() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_ocupacao bigint;
BEGIN
    SELECT COUNT(*) INTO v_ocupacao
      FROM tbl_inscricao_atividade
     WHERE ce_edicao_atividade = OLD.ce_edicao
       AND nr_atividade = OLD.nr_atividade
       AND status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA');
    IF NEW.nr_capacidade < v_ocupacao THEN
        RAISE EXCEPTION 'fn_atividade_capacidade: capacidade % menor que a ocupação atual (%) da atividade (%, %)',
            NEW.nr_capacidade, v_ocupacao, OLD.ce_edicao, OLD.nr_atividade;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_atividade_capacidade
BEFORE UPDATE OF nr_capacidade ON tbl_atividade
FOR EACH ROW
WHEN (NEW.nr_capacidade IS NOT NULL
      AND (OLD.nr_capacidade IS NULL OR NEW.nr_capacidade < OLD.nr_capacidade))
EXECUTE FUNCTION fn_atividade_capacidade();
