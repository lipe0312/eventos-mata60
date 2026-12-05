# EventOS · MATA60 Bancos de Dados (UFBA, 2026.2)

Banco de dados do EventOS, sistema de gestão de eventos científicos da SBTC (Caso 1), em PostgreSQL.

## Para a correção do Marco 2 (OCRA)

| O quê | Onde |
|-------|------|
| **Relatório do Marco 2 (PDF)** | [`relatorio/marco2/final/relatorio-marco2.pdf`](relatorio/marco2/final/relatorio-marco2.pdf) · fonte LaTeX em [`relatorio/marco2/raw/`](relatorio/marco2/raw/) |
| MER conceitual do Marco 2 | [PDF](modelagem/conceitual/mer-conceitual-marco2.pdf) · [brModelo (público)](https://app.brmodeloweb.com/publicview/6b1390a8f1d90721f9e0c60e) |
| Modelo lógico do Marco 2 | [PDF](modelagem/logico/modelo-logico-marco2.pdf) · [brModelo (público)](https://app.brmodeloweb.com/publicview/6b1390c8f1d90721f9e0c615) |
| Banco readequado (DDL, regras, carga) | [`sql/`](sql/) · [`sql/main.sql`](sql/main.sql) executa tudo na ordem |
| Testes da readequação (casos E13 da ficha e regras novas) | [`sql/99_testes/02_readequacao.sql`](sql/99_testes/02_readequacao.sql) · concorrência à mão em [`sql/99_testes/03_concorrencia.md`](sql/99_testes/03_concorrencia.md) |
| 50 consultas (30 intermediárias e 20 avançadas), com requisito | [`sql/06_consultas/`](sql/06_consultas/) · tabela em [`sql/06_consultas/README.md`](sql/06_consultas/README.md) |
| Otimização das 20 consultas (álgebra relacional e índices) e benchmark | [`sql/07_otimizacao/`](sql/07_otimizacao/) · ordem de execução em [`sql/07_otimizacao/README.md`](sql/07_otimizacao/README.md) |
| Resultados medidos (20 execuções por plano) | [`sql/07_otimizacao/benchmark/resultados.csv`](sql/07_otimizacao/benchmark/resultados.csv) |
| Tutorial de reprodução | seção [Como executar](#como-executar) abaixo e [`docs/reproducao.md`](docs/reproducao.md) |

Roteiro curto, só com PostgreSQL e pgAdmin (PSQL Tool):

1. Criar o banco `eventos` (UTF8, template `template0`) e executar `\i sql/main.sql`.
2. Executar `\i sql/99_testes/01_restricoes.sql` e `\i sql/99_testes/02_readequacao.sql`. A última linha de cada um mostra `casos | OK | falhas`, com 0 falhas (73 e 61 casos).
3. Executar qualquer consulta de `sql/06_consultas/`.
4. Para o benchmark, seguir [`sql/07_otimizacao/README.md`](sql/07_otimizacao/README.md). Os tempos do relatório foram medidos no PostgreSQL 18.6; em outra versão os planos de execução e os speedups mudam.

O relatório do Marco 1 continua em [`relatorio/marco1/final/relatorio-marco1.pdf`](relatorio/marco1/final/relatorio-marco1.pdf).

## Estrutura

| Pasta | Conteúdo |
|-------|----------|
| `modelagem/` | MER conceitual (Peter Chen, brModelo), legenda de cores e modelo lógico, por versão |
| `sql/` | Banco do Marco 2: `sql/main.sql` executa tudo na ordem; consultas em `sql/06_consultas`, otimização e medição em `sql/07_otimizacao` |
| `relatorio/` | Relatórios do Marco 1 e do Marco 2 no [modelo de Capítulo de Livro da SBC](https://www.sbc.org.br/wp-content/uploads/2024/07/modeloparapublicaodecaptulosdelivros.zip): PDF e fonte LaTeX para o Overleaf |
| `docs/` | Tutorial de reprodução detalhado |
| `docker/` | Ponto de entrada opcional para subir PostgreSQL e pgAdmin em containers |

## O que está no banco (Marco 2)

| Etapa | Arquivo(s) | Resultado |
|-------|------------|-----------|
| Schema | `sql/00_init.sql` | cria o schema `eventos` (cada script começa com `SET SCHEMA 'eventos'`) |
| Tabelas | `sql/01_ddl/` | 24 tabelas: entidades do MER (fracas e associativas com chaves compostas) e relacionamentos N:N |
| Regras de negócio | `sql/02_constraints/` | CHECKs, triggers (ciclo da inscrição, pagamentos, vagas, benefícios, publicação, certificados, histórico, cardinalidades mínimas, auditoria) e 2 procedimentos |
| População | `sql/03_populacao/` | dados sintéticos, 7 tabelas com mais de 5.000 linhas |
| Visões e acesso | `sql/04_views/` | 12 relatórios do RF26, atributos derivados, visão mascarada e 5 papéis |
| Metadados | `sql/05_metadados/` | exploração do `information_schema` (execução manual) |
| Testes | `sql/99_testes/` | `01_restricoes.sql` (73 casos) e `02_readequacao.sql` (casos da readequação do Marco 2), sem alterar dados |

## Como executar

Requisitos: **PostgreSQL 14 ou superior** (o Marco 2 foi executado e medido no PostgreSQL 18.6; para reproduzir os tempos do benchmark, use o 18, porque os planos de execução mudam entre versões) e `psql` (ou o *PSQL Tool* do pgAdmin). Não usa nenhuma extensão: só o PL/pgSQL, que já vem instalado em todo PostgreSQL. O usuário precisa poder criar banco e papéis, e o superusuário `postgres` atende.

### Opção 1 · PostgreSQL nativo (linha de comando)

Na raiz do repositório:

```bash
createdb -U postgres -E UTF8 -T template0 eventos
psql -U postgres -d eventos -f sql/main.sql
```

Leva alguns segundos. Para conferir:

```bash
psql -U postgres -d eventos -f sql/99_testes/01_restricoes.sql
psql -U postgres -d eventos -f sql/99_testes/02_readequacao.sql
psql -U postgres -d eventos -f sql/05_metadados/01_metadados.sql
```

A última linha de cada teste mostra `casos | OK | falhas`, com 0 falhas.

Para consultar no psql ou no pgAdmin, comece com `SET SCHEMA 'eventos';`.

Para recriar do zero, apague o banco e os papéis e repita os passos:

```bash
dropdb -U postgres eventos
psql -U postgres -c "DROP ROLE papel_admin, papel_financeiro, papel_credenciamento, papel_organizacao, papel_relatorio"
```

No Windows, os mesmos comandos funcionam no *SQL Shell (psql)* ou no Prompt, trocando `/` por `\` nos caminhos.

### Opção 2 · apenas pgAdmin

1. Criar o banco `eventos` (aba *Definition*: Encoding `UTF8`, Template `template0`).
2. Clicar com o botão direito no banco e abrir o **PSQL Tool**. O *Query Tool* não executa os comandos `\ir` do script principal.
3. Executar `\i '/caminho/para/eventos-mata60/sql/main.sql'`.
4. Executar os testes da mesma forma: `\i '/caminho/para/eventos-mata60/sql/99_testes/01_restricoes.sql'` e `\i '/caminho/para/eventos-mata60/sql/99_testes/02_readequacao.sql'`.

### Opção 3 · Docker (opcional)

```bash
docker compose up -d
```

Sobe PostgreSQL 18 e pgAdmin (http://localhost:5050) e executa `sql/main.sql` na primeira inicialização. Detalhes em [`docs/reproducao.md`](docs/reproducao.md).

## Situação

| Marco | Entrega | Status |
|-------|---------|--------|
| 1 · MIBD | DDL, regras, população, visões, metadados e testes | concluído |
| 1 · MIBD | MER conceitual, modelo lógico e relatório SBC (PDF e fonte) | concluído |
| 2 · OCRA | Readequação e normalização: novo MER e lógico, DDL com chaves compostas, carga e testes (73 + 61 casos) | concluído |
| 2 · OCRA | 50 consultas (30 intermediárias e 20 avançadas), dois planos de otimização em 20 consultas e análise de desempenho | concluído |
| 2 · OCRA | Relatório SBC em `relatorio/marco2/` (PDF e fonte) | concluído |

## Regras atendidas

- SQL ISO/IEC 9075 na DDL, na população, nas visões, nos procedimentos e nos papéis. Fora do padrão ficam o corpo das funções de trigger, em PL/pgSQL (o PostgreSQL não aceita trigger em SQL puro), e, no Marco 2, os índices do plano de indexação (`CREATE INDEX`) e a infraestrutura de medição em `sql/07_otimizacao` (função PL/pgSQL que lê o `EXPLAIN ANALYZE`, `VACUUM`).
- Reprodução apenas com PostgreSQL e pgAdmin. O Docker é opcional.
- Nenhuma linguagem de propósito geral acessa o banco. A medição do Marco 2 é feita em SQL e PL/pgSQL, dentro do PostgreSQL.
- Nenhum `SELECT ... FOR UPDATE`: o bloqueio de linha usa `UPDATE`, que é do padrão.
