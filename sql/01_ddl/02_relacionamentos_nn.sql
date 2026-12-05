SET SCHEMA 'eventos';

-- ce_edicao e ce_pessoa compõem também a FK da cobertura: quem cobre é o próprio autor,
-- com inscrição na edição do trabalho. A UNIQUE com a cobertura é o alvo da FK da sobretaxa.
CREATE TABLE tbl_autoria (
    ce_edicao               bigint    NOT NULL,
    nr_trabalho             smallint  NOT NULL,
    ce_pessoa               bigint    NOT NULL,
    ce_inscricao_cobertura  bigint,
    CONSTRAINT pk_autoria PRIMARY KEY (ce_edicao, nr_trabalho, ce_pessoa),
    CONSTRAINT fk_autoria_pessoa FOREIGN KEY (ce_pessoa) REFERENCES tbl_pessoa (cp_id_pessoa)
        ON UPDATE NO ACTION ON DELETE NO ACTION,
    CONSTRAINT fk_autoria_trabalho FOREIGN KEY (ce_edicao, nr_trabalho)
        REFERENCES tbl_trabalho (ce_edicao, nr_trabalho)
        ON UPDATE NO ACTION ON DELETE NO ACTION,
    CONSTRAINT fk_autoria_cobertura FOREIGN KEY (ce_inscricao_cobertura, ce_pessoa, ce_edicao)
        REFERENCES tbl_inscricao (cp_id_inscricao, ce_pessoa, ce_edicao)
        ON UPDATE NO ACTION ON DELETE NO ACTION,
    CONSTRAINT uq_autoria_cobertura UNIQUE (ce_edicao, nr_trabalho, ce_inscricao_cobertura)
);

ALTER TABLE tbl_item_financeiro
    ADD CONSTRAINT fk_item_financeiro_autoria FOREIGN KEY (ce_edicao_trabalho, nr_trabalho, ce_inscricao)
        REFERENCES tbl_autoria (ce_edicao, nr_trabalho, ce_inscricao_cobertura)
        ON UPDATE NO ACTION ON DELETE NO ACTION;

CREATE TABLE tbl_resposta_termo (
    ce_inscricao  bigint     NOT NULL,
    ce_termo      bigint     NOT NULL,
    ind_aceite    boolean    NOT NULL,
    dt_resposta   timestamp  NOT NULL,
    CONSTRAINT pk_resposta_termo PRIMARY KEY (ce_inscricao, ce_termo),
    CONSTRAINT fk_resposta_termo_inscricao FOREIGN KEY (ce_inscricao) REFERENCES tbl_inscricao (cp_id_inscricao),
    CONSTRAINT fk_resposta_termo_termo FOREIGN KEY (ce_termo) REFERENCES tbl_termo (cp_id_termo)
);

CREATE TABLE tbl_organizacao_edicao (
    ce_pessoa  bigint       NOT NULL,
    ce_edicao  bigint       NOT NULL,
    tp_papel   varchar(20)  NOT NULL,
    CONSTRAINT pk_organizacao_edicao PRIMARY KEY (ce_pessoa, ce_edicao, tp_papel),
    CONSTRAINT fk_organizacao_edicao_pessoa FOREIGN KEY (ce_pessoa) REFERENCES tbl_pessoa (cp_id_pessoa),
    CONSTRAINT fk_organizacao_edicao_edicao FOREIGN KEY (ce_edicao) REFERENCES tbl_edicao_evento (cp_id_edicao),
    CONSTRAINT ck_organizacao_edicao_papel CHECK (tp_papel IN ('COORD_GERAL', 'COORD_FINANCEIRA', 'APOIO_ADMIN'))
);

-- ce_edicao compõe as duas FKs: atividade e categoria ficam na mesma edição.
CREATE TABLE tbl_restricao_atividade (
    ce_edicao     bigint    NOT NULL,
    nr_atividade  smallint  NOT NULL,
    nr_categoria  smallint  NOT NULL,
    CONSTRAINT pk_restricao_atividade PRIMARY KEY (ce_edicao, nr_atividade, nr_categoria),
    CONSTRAINT fk_restricao_atividade_atividade FOREIGN KEY (ce_edicao, nr_atividade)
        REFERENCES tbl_atividade (ce_edicao, nr_atividade)
        ON UPDATE NO ACTION ON DELETE NO ACTION,
    CONSTRAINT fk_restricao_atividade_categoria FOREIGN KEY (ce_edicao, nr_categoria)
        REFERENCES tbl_categoria_inscricao (ce_edicao, nr_categoria)
        ON UPDATE NO ACTION ON DELETE NO ACTION
);
