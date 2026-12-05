# Modelagem

MER na notação de Peter Chen, feito no brModelo (Regra 1).

## Versões

| Arquivo | Versão | Situação |
|---------|--------|----------|
| `conceitual/mer-conceitual-v1.pdf` | V1, primeira tentativa (34 entidades) | Histórico. Substituída após o feedback de escopo do professor |
| `conceitual/mer-conceitual-final.pdf` | Marco 1: 20 entidades, 30 relacionamentos e todos os atributos | Histórico. Entregue no Marco 1 |
| `logico/modelo-logico-final.pdf` | Marco 1: modelo lógico, 24 tabelas e 37 chaves estrangeiras | Histórico. Entregue no Marco 1 |
| `conceitual/mer-conceitual-marco2.pdf` | Marco 2: 21 entidades (12 fortes, 5 fracas com identificador parcial, 4 associativas) e 30 relacionamentos | Atual. [Versão pública no brModelo](https://app.brmodeloweb.com/publicview/6b1390a8f1d90721f9e0c60e) |
| `logico/modelo-logico-marco2.pdf` | Marco 2: 24 tabelas com chaves compostas nas fracas e associativas | Atual. Conferido com a DDL da branch `marco2`. [Versão pública no brModelo](https://app.brmodeloweb.com/publicview/6b1390c8f1d90721f9e0c615) |

Da V1 para a versão final:
- o escopo caiu de 34 para 20 entidades: subtipos de pagamento, reembolso, políticas, regra de certificação, modalidade, sessão, credenciamento, histórico de status e usuário administrativo viraram atributos, relacionamentos ou foram absorvidos por Auditoria e Pessoa,
- as ligações, antes desenhadas como atributos `ce_*`, viraram relacionamentos (losangos) com cardinalidade, como exige a notação de Chen.

No Marco 2, as entidades fracas passaram a ser identificadas pela dona (identificador parcial `nr_*` e ligação marcada como *Fraco*), e Edição, Período de Associação, Benefício, Pagamento e Documento de Comprovação passaram a fortes com dependência de existência. Assina virou a entidade associativa Autoria. O relatório do Marco 2 descreve cada mudança.

## Legenda de cores do diagrama (Marco 2)

| Cor | Elemento | Itens |
|-----|----------|-------|
| Azul | Entidade forte | Pessoa, Evento, Edição, Instituição, Inscrição, Termo, Certificado, Auditoria, Período de Associação, Benefício, Pagamento, Documento de Comprovação |
| Amarelo | Entidade fraca | Categoria de Inscrição, Faixa de Inscrição, Atividade, Trabalho Científico, Item Financeiro |
| Rosa | Entidade associativa | Preço, Vínculo Institucional, Inscrição em Atividade, Autoria |
| Verde | Autorrelacionamento | Agrega (Edição agregadora × edições agregadas) |
| Branco | Relacionamento | Demais losangos |

A cor só facilita a leitura. O tipo de cada entidade também está marcado no brModelo: propriedade *Fraco*, opção *Entidade associativa* e *Auto relacionamento*.

## Leitura das cardinalidades

O par (mín, máx) anotado junto a uma entidade diz quantas instâncias dela se ligam a **uma** instância da entidade do outro lado do losango. Exemplo: em Evento (1,1) Realiza (1,n) Edição, cada edição pertence a exatamente um evento, e cada evento realiza uma ou mais edições.
