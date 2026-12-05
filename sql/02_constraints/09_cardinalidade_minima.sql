SET SCHEMA 'eventos';

-- Cardinalidade mínima no lado N. O pai é conferido quando nasce (INSERT) e sempre que um
-- filho sai dele: por DELETE ou por UPDATE da FK, caso em que a chave conferida é a antiga
-- (OLD). Todos são constraint triggers diferidos, verificados no fim da transação.

CREATE FUNCTION fn_evento_edicao_minima() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_evento bigint;
BEGIN
    IF TG_OP = 'INSERT' THEN
        v_evento := NEW.cp_id_evento;
    ELSE
        v_evento := OLD.ce_evento;
    END IF;
    IF EXISTS (SELECT 1 FROM tbl_evento WHERE cp_id_evento = v_evento)
       AND NOT EXISTS (SELECT 1 FROM tbl_edicao_evento WHERE ce_evento = v_evento) THEN
        RAISE EXCEPTION 'fn_evento_edicao_minima: evento % precisa de ao menos uma edição', v_evento;
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_evento_edicao_minima
AFTER INSERT ON tbl_evento DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_evento_edicao_minima();
CREATE CONSTRAINT TRIGGER tg_edicao_evento_minima_saida
AFTER UPDATE OF ce_evento OR DELETE ON tbl_edicao_evento DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_evento_edicao_minima();

CREATE FUNCTION fn_edicao_oferta_minima() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_edicao bigint;
BEGIN
    IF TG_OP = 'INSERT' THEN
        v_edicao := NEW.cp_id_edicao;
    ELSE
        v_edicao := OLD.ce_edicao;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tbl_edicao_evento WHERE cp_id_edicao = v_edicao) THEN
        RETURN NULL;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tbl_categoria_inscricao WHERE ce_edicao = v_edicao) THEN
        RAISE EXCEPTION 'fn_edicao_oferta_minima: edição % precisa de ao menos uma categoria', v_edicao;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tbl_faixa_inscricao WHERE ce_edicao = v_edicao) THEN
        RAISE EXCEPTION 'fn_edicao_oferta_minima: edição % precisa de ao menos uma faixa', v_edicao;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tbl_organizacao_edicao WHERE ce_edicao = v_edicao) THEN
        RAISE EXCEPTION 'fn_edicao_oferta_minima: edição % precisa de ao menos um organizador', v_edicao;
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_edicao_oferta_minima
AFTER INSERT ON tbl_edicao_evento DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_edicao_oferta_minima();
CREATE CONSTRAINT TRIGGER tg_categoria_minima_saida
AFTER UPDATE OF ce_edicao OR DELETE ON tbl_categoria_inscricao DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_edicao_oferta_minima();
CREATE CONSTRAINT TRIGGER tg_faixa_minima_saida
AFTER UPDATE OF ce_edicao OR DELETE ON tbl_faixa_inscricao DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_edicao_oferta_minima();
CREATE CONSTRAINT TRIGGER tg_organizacao_minima_saida
AFTER UPDATE OF ce_edicao OR DELETE ON tbl_organizacao_edicao DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_edicao_oferta_minima();

CREATE FUNCTION fn_categoria_preco_minimo() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_edicao    bigint;
    v_categoria smallint;
BEGIN
    IF TG_OP = 'INSERT' THEN
        v_edicao := NEW.ce_edicao;
        v_categoria := NEW.nr_categoria;
    ELSE
        v_edicao := OLD.ce_edicao;
        v_categoria := OLD.nr_categoria;
    END IF;
    IF EXISTS (SELECT 1 FROM tbl_categoria_inscricao WHERE ce_edicao = v_edicao AND nr_categoria = v_categoria)
       AND NOT EXISTS (SELECT 1 FROM tbl_preco WHERE ce_edicao = v_edicao AND nr_categoria = v_categoria) THEN
        RAISE EXCEPTION 'fn_categoria_preco_minimo: categoria (%, %) precisa de ao menos um preço', v_edicao, v_categoria;
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_categoria_preco_minimo
AFTER INSERT ON tbl_categoria_inscricao DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_categoria_preco_minimo();
CREATE CONSTRAINT TRIGGER tg_preco_categoria_saida
AFTER UPDATE OF ce_edicao, nr_categoria OR DELETE ON tbl_preco DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_categoria_preco_minimo();

CREATE FUNCTION fn_faixa_preco_minimo() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_edicao bigint;
    v_faixa  smallint;
BEGIN
    IF TG_OP = 'INSERT' THEN
        v_edicao := NEW.ce_edicao;
        v_faixa := NEW.nr_faixa;
    ELSE
        v_edicao := OLD.ce_edicao;
        v_faixa := OLD.nr_faixa;
    END IF;
    IF EXISTS (SELECT 1 FROM tbl_faixa_inscricao WHERE ce_edicao = v_edicao AND nr_faixa = v_faixa)
       AND NOT EXISTS (SELECT 1 FROM tbl_preco WHERE ce_edicao = v_edicao AND nr_faixa = v_faixa) THEN
        RAISE EXCEPTION 'fn_faixa_preco_minimo: faixa (%, %) precisa de ao menos um preço', v_edicao, v_faixa;
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_faixa_preco_minimo
AFTER INSERT ON tbl_faixa_inscricao DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_faixa_preco_minimo();
CREATE CONSTRAINT TRIGGER tg_preco_faixa_saida
AFTER UPDATE OF ce_edicao, nr_faixa OR DELETE ON tbl_preco DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_faixa_preco_minimo();

CREATE FUNCTION fn_trabalho_autor_minimo() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_edicao   bigint;
    v_trabalho smallint;
BEGIN
    IF TG_OP = 'INSERT' THEN
        v_edicao := NEW.ce_edicao;
        v_trabalho := NEW.nr_trabalho;
    ELSE
        v_edicao := OLD.ce_edicao;
        v_trabalho := OLD.nr_trabalho;
    END IF;
    IF EXISTS (SELECT 1 FROM tbl_trabalho WHERE ce_edicao = v_edicao AND nr_trabalho = v_trabalho)
       AND NOT EXISTS (SELECT 1 FROM tbl_autoria WHERE ce_edicao = v_edicao AND nr_trabalho = v_trabalho) THEN
        RAISE EXCEPTION 'fn_trabalho_autor_minimo: trabalho (%, %) precisa de ao menos um autor', v_edicao, v_trabalho;
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_trabalho_autor_minimo
AFTER INSERT ON tbl_trabalho DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_trabalho_autor_minimo();
CREATE CONSTRAINT TRIGGER tg_autoria_minima_saida
AFTER UPDATE OF ce_edicao, nr_trabalho OR DELETE ON tbl_autoria DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_trabalho_autor_minimo();
