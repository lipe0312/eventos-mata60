# Disputa pela última vaga (roteiro manual)

Reproduz, com duas sessões, a serialização da reserva de atividade sem `FOR UPDATE`. A reserva (`fn_inscricao_atividade_insert`) faz um UPDATE sem efeito na linha da atividade (`SET nr_capacidade = nr_capacidade`) antes de contar as vagas. A segunda sessão fica parada nesse UPDATE até a primeira terminar e, quando segue, conta a vaga já ocupada.

Pré-requisito: banco recém-carregado por `sql/main.sql`. No pgAdmin, abra duas abas do PSQL Tool no banco `eventos` (aba A e aba B).

Chaves da carga usadas no roteiro:

- atividade (11, 2), "Minicurso de introdução" do CTC 2026: capacidade 40, com 39 seleções RESERVADA ou CONFIRMADA;
- inscrições 71 e 231, da edição 11, em AGUARDANDO_PAGAMENTO e sem seleção nessa atividade.

## 1. Conferir a vaga livre (qualquer aba)

```sql
SET search_path = eventos;
SELECT a.nr_capacidade,
       (SELECT COUNT(*) FROM tbl_inscricao_atividade ia
         WHERE ia.ce_edicao_atividade = 11 AND ia.nr_atividade = 2
           AND ia.status_inscricao_atividade IN ('RESERVADA', 'CONFIRMADA')) AS nr_ocupadas
  FROM tbl_atividade a
 WHERE a.ce_edicao = 11 AND a.nr_atividade = 2;
```

Esperado: `nr_capacidade = 40` e `nr_ocupadas = 39`.

## 2. Aba A: reservar a última vaga sem confirmar a transação

```sql
SET search_path = eventos;
BEGIN;
INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
VALUES (71, 11, 2, LOCALTIMESTAMP, 'RESERVADA');
```

Esperado: `INSERT 0 1`. A transação fica aberta e a linha da atividade (11, 2) fica travada.

## 3. Aba B: tentar a mesma vaga

```sql
SET search_path = eventos;
BEGIN;
INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_edicao_atividade, nr_atividade, dt_inclusao, status_inscricao_atividade)
VALUES (231, 11, 2, LOCALTIMESTAMP, 'RESERVADA');
```

Esperado: o comando não retorna. A aba B espera a aba A liberar a linha da atividade.

## 4. Aba A: confirmar

```sql
COMMIT;
```

Esperado na aba B, logo em seguida:

```
ERROR:  fn_inscricao_atividade_insert: atividade (11, 2) sem vagas
```

Encerre a aba B com `ROLLBACK;`. A consulta do passo 1 passa a mostrar 40 ocupadas, nunca 41.

Se no passo 4 a aba A fizer `ROLLBACK` em vez de `COMMIT`, a aba B segue e fica com a vaga.

## Variante: redução de capacidade durante uma reserva

A mesma linha trava a redução de capacidade (`fn_atividade_capacidade`). Com a carga recém-feita, a atividade (11, 6) tem capacidade 100 e 93 ocupadas.

1. Aba A: `BEGIN;` e a reserva da inscrição 531 na atividade (11, 6), sem `COMMIT`.
2. Aba B: `UPDATE tbl_atividade SET nr_capacidade = 93 WHERE ce_edicao = 11 AND nr_atividade = 6;` (fica esperando).
3. Aba A: `COMMIT;`.

Esperado na aba B: `fn_atividade_capacidade: capacidade 93 menor que a ocupação atual (94) da atividade (11, 6)`.

Os passos alteram dados. Para repetir o roteiro, recarregue o banco com `sql/main.sql`.
