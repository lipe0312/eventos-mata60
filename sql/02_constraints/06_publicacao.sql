SET SCHEMA 'eventos';

-- A cobertura fica em tbl_autoria. A FK (ce_inscricao_cobertura, ce_pessoa, ce_edicao)
-- já garante que quem cobre é o autor, com inscrição na edição do trabalho.

CREATE FUNCTION fn_autoria_cobertura() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_status varchar(25);
    v_autor  boolean;
BEGIN
    IF NEW.ce_inscricao_cobertura IS NULL
       OR (TG_OP = 'UPDATE' AND NEW.ce_inscricao_cobertura IS NOT DISTINCT FROM OLD.ce_inscricao_cobertura) THEN
        RETURN NEW;
    END IF;
    -- Bloqueio ISO: UPDATE sem efeito na pessoa (dona da inscrição) serializa as coberturas da mesma inscrição.
    UPDATE tbl_pessoa SET ind_anonimizada = ind_anonimizada WHERE cp_id_pessoa = NEW.ce_pessoa;

    SELECT i.status_inscricao, c.ind_categoria_autor
      INTO v_status, v_autor
      FROM tbl_inscricao i
      JOIN tbl_categoria_inscricao c
        ON c.ce_edicao = i.ce_edicao
       AND c.nr_categoria = i.nr_categoria
     WHERE i.cp_id_inscricao = NEW.ce_inscricao_cobertura;

    IF v_status IN ('CANCELADA', 'EXPIRADA') THEN
        RAISE EXCEPTION 'fn_autoria_cobertura: inscrição de cobertura cancelada ou expirada';
    END IF;
    IF NOT v_autor THEN
        RAISE EXCEPTION 'fn_autoria_cobertura: a categoria da inscrição não cobre publicação';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_autoria_cobertura
BEFORE INSERT OR UPDATE OF ce_inscricao_cobertura ON tbl_autoria
FOR EACH ROW EXECUTE FUNCTION fn_autoria_cobertura();

-- No máximo uma autoria com cobertura por trabalho. A cobertura de inscrição cancelada ou
-- expirada que ficou presa pela FK da sobretaxa é só histórico e não conta.
CREATE FUNCTION fn_autoria_cobertura_unica() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
BEGIN
    IF NEW.ce_inscricao_cobertura IS NULL THEN
        RETURN NULL;
    END IF;
    -- Bloqueio ISO: UPDATE sem efeito no trabalho serializa as coberturas concorrentes antes da contagem.
    UPDATE tbl_trabalho SET status_trabalho = status_trabalho
     WHERE ce_edicao = NEW.ce_edicao AND nr_trabalho = NEW.nr_trabalho;
    IF (SELECT COUNT(*)
          FROM tbl_autoria a
          JOIN tbl_inscricao i ON i.cp_id_inscricao = a.ce_inscricao_cobertura
         WHERE a.ce_edicao = NEW.ce_edicao
           AND a.nr_trabalho = NEW.nr_trabalho
           AND i.status_inscricao NOT IN ('CANCELADA', 'EXPIRADA')) > 1 THEN
        RAISE EXCEPTION 'fn_autoria_cobertura_unica: o trabalho (%, %) já tem inscrição de cobertura',
            NEW.ce_edicao, NEW.nr_trabalho;
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_autoria_cobertura_unica
AFTER INSERT OR UPDATE OF ce_edicao, nr_trabalho, ce_inscricao_cobertura ON tbl_autoria
FOR EACH ROW EXECUTE FUNCTION fn_autoria_cobertura_unica();

-- Trocar ou retirar uma cobertura que já gerou sobretaxa é recusado pela FK do item,
-- por isso não há item de cobertura anterior a cancelar aqui.
CREATE FUNCTION fn_autoria_sobretaxa() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_edicao  tbl_edicao_evento%ROWTYPE;
    v_status  varchar(25);
    v_qtd     bigint;
    v_nr      smallint;
BEGIN
    IF NEW.ce_inscricao_cobertura IS NULL
       OR (TG_OP = 'UPDATE' AND NEW.ce_inscricao_cobertura IS NOT DISTINCT FROM OLD.ce_inscricao_cobertura) THEN
        RETURN NULL;
    END IF;

    SELECT * INTO v_edicao FROM tbl_edicao_evento WHERE cp_id_edicao = NEW.ce_edicao;
    IF v_edicao.nr_max_trabalhos_inscricao IS NULL THEN
        RETURN NULL;
    END IF;
    SELECT COUNT(*) INTO v_qtd FROM tbl_autoria WHERE ce_inscricao_cobertura = NEW.ce_inscricao_cobertura;
    IF v_qtd <= v_edicao.nr_max_trabalhos_inscricao THEN
        RETURN NULL;
    END IF;

    SELECT status_inscricao INTO v_status FROM tbl_inscricao WHERE cp_id_inscricao = NEW.ce_inscricao_cobertura;
    IF v_edicao.vl_taxa_trabalho_extra IS NULL THEN
        RAISE EXCEPTION 'fn_autoria_sobretaxa: limite de trabalhos por inscrição atingido';
    END IF;
    IF v_status NOT IN ('INICIADA', 'AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO') THEN
        RAISE EXCEPTION 'fn_autoria_sobretaxa: trabalho excedente exige inscrição ainda não paga';
    END IF;
    SELECT COALESCE(MAX(nr_item), 0) + 1 INTO v_nr
      FROM tbl_item_financeiro WHERE ce_inscricao = NEW.ce_inscricao_cobertura;
    INSERT INTO tbl_item_financeiro
        (ce_inscricao, nr_item, ce_edicao_trabalho, nr_trabalho, tp_item, vl_item, status_item, dt_criacao)
    VALUES
        (NEW.ce_inscricao_cobertura, v_nr, NEW.ce_edicao, NEW.nr_trabalho, 'TAXA_PUBLICACAO',
         v_edicao.vl_taxa_trabalho_extra, 'VALIDO', LOCALTIMESTAMP);
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_autoria_sobretaxa
AFTER INSERT OR UPDATE OF ce_inscricao_cobertura ON tbl_autoria
FOR EACH ROW EXECUTE FUNCTION fn_autoria_sobretaxa();
