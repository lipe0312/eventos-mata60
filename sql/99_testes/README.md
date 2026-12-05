# Testes

`01_restricoes.sql` exercita cada restrição e regra de negócio com casos que devem ser rejeitados e casos que devem ser aceitos. `02_readequacao.sql` cobre a readequação do Marco 2: os casos E13 da ficha de avaliação traduzidos para as chaves compostas, as regras D1, D2 e D3, a sobretaxa num UPDATE de várias linhas, a ausência de `FOR UPDATE` e as correções R1 a R6 da revisão interna das regras (preço e situação no mesmo comando, abertura das inscrições congelada, cardinalidade mínima no UPDATE da FK, capacidade abaixo da ocupação, datas de faixa usada e coberturas de inscrição com sobretaxa). Os dois seguem o mesmo formato: cada um roda dentro de uma transação desfeita ao final (`ROLLBACK`), sem alterar os dados, e termina com o resultado de cada caso e o total de acertos.

Os arquivos usam PL/pgSQL para capturar o erro esperado de cada caso, o que o SQL padrão não permite. Eles servem só para verificar as regras e não fazem parte do banco entregue.

Execução manual, depois da implantação:

```bash
psql -U postgres -d eventos -f sql/99_testes/01_restricoes.sql
psql -U postgres -d eventos -f sql/99_testes/02_readequacao.sql
```

`03_concorrencia.md` é um roteiro manual, com duas abas do PSQL Tool, para reproduzir a disputa pela última vaga de uma atividade.
