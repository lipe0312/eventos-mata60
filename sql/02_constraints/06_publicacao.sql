SET SCHEMA 'eventos';

-- A cobertura fica em tbl_autoria. A FK (ce_inscricao_cobertura, ce_pessoa, ce_edicao)
-- já garante que quem cobre é o autor, com inscrição na edição do trabalho.

CREATE FUNCTION fn_autoria_cobertura() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_status varchar(25);
    v_autor  boolean;
BEGIN
    -- Saída de uma cobertura (retirada, troca ou exclusão da autoria). Se a inscrição tem
    -- sobretaxa válida, a contagem de excedentes está congelada no item: tirar qualquer um dos
    -- trabalhos cobertos deixaria a sobretaxa sem excedente. A reorganização passa pelo
    -- cancelamento da inscrição, que cancela os itens antes de liberar as coberturas.
    IF TG_OP <> 'INSERT'
       AND OLD.ce_inscricao_cobertura IS NOT NULL
       AND (TG_OP = 'DELETE' OR NEW.ce_inscricao_cobertura IS DISTINCT FROM OLD.ce_inscricao_cobertura) THEN
        -- Bloqueio ISO: a mesma linha de pessoa travada na cobertura e no cancelamento.
        UPDATE tbl_pessoa SET ind_anonimizada = ind_anonimizada WHERE cp_id_pessoa = OLD.ce_pessoa;
        IF EXISTS (
            SELECT 1 FROM tbl_item_financeiro
             WHERE ce_inscricao = OLD.ce_inscricao_cobertura
               AND tp_item = 'TAXA_PUBLICACAO'
               AND status_item = 'VALIDO'
        ) THEN
            RAISE EXCEPTION 'fn_autoria_cobertura: a inscrição % tem sobretaxa de publicação válida; suas coberturas não podem ser retiradas nem trocadas',
                OLD.ce_inscricao_cobertura;
        END IF;
    END IF;
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;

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
BEFORE INSERT OR UPDATE OF ce_inscricao_cobertura OR DELETE ON tbl_autoria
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

-- Trocar ou retirar uma cobertura que já gerou sobretaxa é recusado pela FK do item, e as
-- demais coberturas de uma inscrição com sobretaxa válida são recusadas por fn_autoria_cobertura;
-- por isso não há item de cobertura anterior a cancelar aqui.
-- O trigger roda por linha, no fim do comando: num UPDATE de várias linhas, cada disparo já
-- vê todas as coberturas. Por isso o cálculo é sobre a inscrição, não sobre a linha: os
-- trabalhos cobertos que passam do limite e ainda não têm sobretaxa válida são cobrados,
-- a começar pelo último em (ce_edicao, nr_trabalho). Os disparos seguintes do mesmo comando
-- não acham mais nada a cobrar, e o resultado é o mesmo de vários UPDATEs de uma linha.
CREATE FUNCTION fn_autoria_sobretaxa() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = eventos AS $$
DECLARE
    v_edicao  tbl_edicao_evento%ROWTYPE;
    v_status  varchar(25);
    v_falta   bigint;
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
    -- Excedentes ainda sem cobrança: cobertos - limite - sobretaxas válidas da inscrição.
    -- A linha da pessoa já foi travada por fn_autoria_cobertura, o que serializa a contagem.
    SELECT COUNT(*) - v_edicao.nr_max_trabalhos_inscricao
           - (SELECT COUNT(*) FROM tbl_item_financeiro f
               WHERE f.ce_inscricao = NEW.ce_inscricao_cobertura
                 AND f.tp_item = 'TAXA_PUBLICACAO'
                 AND f.status_item = 'VALIDO')
      INTO v_falta
      FROM tbl_autoria
     WHERE ce_inscricao_cobertura = NEW.ce_inscricao_cobertura;
    IF v_falta <= 0 THEN
        RETURN NULL;
    END IF;

    SELECT status_inscricao INTO v_status FROM tbl_inscricao WHERE cp_id_inscricao = NEW.ce_inscricao_cobertura;
    IF v_edicao.vl_taxa_trabalho_extra IS NULL THEN
        RAISE EXCEPTION 'fn_autoria_sobretaxa: limite de trabalhos por inscrição atingido';
    END IF;
    IF v_status NOT IN ('INICIADA', 'AGUARDANDO_VALIDACAO', 'AGUARDANDO_PAGAMENTO') THEN
        RAISE EXCEPTION 'fn_autoria_sobretaxa: trabalho excedente exige inscrição ainda não paga';
    END IF;
    SELECT COALESCE(MAX(nr_item), 0) INTO v_nr
      FROM tbl_item_financeiro WHERE ce_inscricao = NEW.ce_inscricao_cobertura;
    INSERT INTO tbl_item_financeiro
        (ce_inscricao, nr_item, ce_edicao_trabalho, nr_trabalho, tp_item, vl_item, status_item, dt_criacao)
    SELECT NEW.ce_inscricao_cobertura,
           CAST(v_nr + ROW_NUMBER() OVER (ORDER BY x.ce_edicao, x.nr_trabalho) AS smallint),
           x.ce_edicao, x.nr_trabalho, 'TAXA_PUBLICACAO',
           v_edicao.vl_taxa_trabalho_extra, 'VALIDO', LOCALTIMESTAMP
      FROM (SELECT a.ce_edicao, a.nr_trabalho,
                   ROW_NUMBER() OVER (ORDER BY a.ce_edicao DESC, a.nr_trabalho DESC) AS k
              FROM tbl_autoria a
             WHERE a.ce_inscricao_cobertura = NEW.ce_inscricao_cobertura
               AND NOT EXISTS (
                   SELECT 1 FROM tbl_item_financeiro f
                    WHERE f.ce_inscricao = a.ce_inscricao_cobertura
                      AND f.ce_edicao_trabalho = a.ce_edicao
                      AND f.nr_trabalho = a.nr_trabalho
                      AND f.status_item = 'VALIDO')) x
     WHERE x.k <= v_falta;
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_autoria_sobretaxa
AFTER INSERT OR UPDATE OF ce_inscricao_cobertura ON tbl_autoria
FOR EACH ROW EXECUTE FUNCTION fn_autoria_sobretaxa();
