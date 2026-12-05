SET SCHEMA 'eventos';

-- A igualdade de edição entre preço, categoria e faixa, entre restrição, atividade e
-- categoria, entre item e origem e entre certificado e atividade é garantida pelas FKs
-- compostas (01_ddl). Os triggers que a vigiavam saíram.

CREATE FUNCTION fn_edicao_da_inscricao(p_inscricao bigint) RETURNS bigint
LANGUAGE plpgsql STABLE SET search_path = eventos AS $$
DECLARE
    v_edicao bigint;
BEGIN
    SELECT ce_edicao INTO v_edicao FROM tbl_inscricao WHERE cp_id_inscricao = p_inscricao;
    RETURN v_edicao;
END;
$$;

-- Faixa usada por inscrição tem as datas e a edição congeladas: a faixa é parte da FK do preço
-- da inscrição, e a inscrição foi validada contra o período dela. A sobreposição é conferida
-- com a edição travada, para duas faixas concorrentes da mesma edição não passarem juntas.
CREATE FUNCTION fn_faixa_sobreposicao() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
BEGIN
    IF TG_OP = 'UPDATE'
       AND (NEW.ce_edicao <> OLD.ce_edicao
            OR NEW.dt_inicio_faixa <> OLD.dt_inicio_faixa
            OR NEW.dt_fim_faixa <> OLD.dt_fim_faixa)
       AND EXISTS (
           SELECT 1 FROM tbl_inscricao
            WHERE ce_edicao = OLD.ce_edicao AND nr_faixa = OLD.nr_faixa
       ) THEN
        RAISE EXCEPTION 'fn_faixa_sobreposicao: faixa (%, %) já usada por inscrição não muda de datas nem de edição',
            OLD.ce_edicao, OLD.nr_faixa;
    END IF;
    -- Bloqueio ISO: UPDATE sem efeito na edição serializa as faixas concorrentes antes da busca.
    -- cidade_evento não é política congelada (fn_edicao_politica) nem dispara outro trigger.
    UPDATE tbl_edicao_evento SET cidade_evento = cidade_evento WHERE cp_id_edicao = NEW.ce_edicao;
    IF EXISTS (
        SELECT 1 FROM tbl_faixa_inscricao f
         WHERE f.ce_edicao = NEW.ce_edicao
           AND f.nr_faixa <> NEW.nr_faixa
           AND NOT (TG_OP = 'UPDATE' AND f.ce_edicao = OLD.ce_edicao AND f.nr_faixa = OLD.nr_faixa)
           AND NEW.dt_inicio_faixa < f.dt_fim_faixa
           AND f.dt_inicio_faixa < NEW.dt_fim_faixa
    ) THEN
        RAISE EXCEPTION 'fn_faixa_sobreposicao: faixa sobrepõe outra faixa da edição %', NEW.ce_edicao;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_faixa_sobreposicao
BEFORE INSERT OR UPDATE OF ce_edicao, dt_inicio_faixa, dt_fim_faixa ON tbl_faixa_inscricao
FOR EACH ROW EXECUTE FUNCTION fn_faixa_sobreposicao();

CREATE FUNCTION fn_periodo_associacao() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM tbl_periodo_associacao p
         WHERE p.ce_pessoa = NEW.ce_pessoa
           AND p.cp_id_periodo_associacao <> NEW.cp_id_periodo_associacao
           AND NEW.dt_inicio_associacao <= p.dt_fim_associacao
           AND p.dt_inicio_associacao <= NEW.dt_fim_associacao
    ) THEN
        RAISE EXCEPTION 'fn_periodo_associacao: período sobrepõe outro período da pessoa %', NEW.ce_pessoa;
    END IF;
    IF NEW.ce_inscricao_origem IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM tbl_inscricao i
         WHERE i.cp_id_inscricao = NEW.ce_inscricao_origem
           AND i.ce_pessoa = NEW.ce_pessoa
    ) THEN
        RAISE EXCEPTION 'fn_periodo_associacao: inscrição de origem pertence a outra pessoa';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_periodo_associacao
BEFORE INSERT OR UPDATE ON tbl_periodo_associacao
FOR EACH ROW EXECUTE FUNCTION fn_periodo_associacao();

CREATE FUNCTION fn_edicao_agregacao() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
BEGIN
    IF NEW.ce_edicao_agregadora IS NOT NULL THEN
        IF EXISTS (
            SELECT 1 FROM tbl_edicao_evento
             WHERE cp_id_edicao = NEW.ce_edicao_agregadora
               AND ce_edicao_agregadora IS NOT NULL
        ) THEN
            RAISE EXCEPTION 'fn_edicao_agregacao: a edição agregadora já é agregada por outra';
        END IF;
        IF EXISTS (
            SELECT 1 FROM tbl_edicao_evento WHERE ce_edicao_agregadora = NEW.cp_id_edicao
        ) THEN
            RAISE EXCEPTION 'fn_edicao_agregacao: uma edição agregadora não pode ser agregada';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_edicao_agregacao
BEFORE INSERT OR UPDATE OF ce_edicao_agregadora ON tbl_edicao_evento
FOR EACH ROW EXECUTE FUNCTION fn_edicao_agregacao();
