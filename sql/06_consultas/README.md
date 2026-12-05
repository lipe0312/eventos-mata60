# Consultas do Marco 2

Cinquenta consultas sobre o esquema `eventos`: 30 intermediárias (`intermediarias/Q01.sql` a `Q30.sql`) e 20 avançadas (`avancadas/Q31.sql` a `Q50.sql`). Cada arquivo começa com um cabeçalho (categoria, requisitos, pergunta, justificativa, tabelas e recursos) e com `SET SCHEMA 'eventos';`. O SQL segue o padrão ISO: `JOIN ... ON`, `CAST`, `EXTRACT`, `CASE`, `COALESCE`, `FETCH FIRST n ROWS ONLY` e `SUM(CASE ...)` no lugar de `FILTER`.

Para executar: `psql -d <banco> -f intermediarias/Q01.sql`.

Recursos: J = JOIN, G = GROUP BY, W = WINDOW, C = COUNT, S = SUBCONSULTA. Linhas e tempo vêm da execução na base populada (9.000 inscrições), com o melhor de duas execuções.

| Q | Categoria | Requisitos | Pergunta | Tabelas | Recursos | Linhas | Tempo (ms) |
|---|---|---|---|---|---|---|---|
| Q01 | Intermediária | RF26, RF1, RF5 | Quantos inscritos ativos há por evento, edição e categoria? | 4 | J G C | 80 | 6.1 |
| Q02 | Intermediária | RF26, RF16 | Quantos inscritos ativos há por instituição (vínculo vigente na data da inscrição) em cada edição? | 5 | J G C | 80 | 11.0 |
| Q03 | Intermediária | RF26, RF6 | Como as inscrições se acumulam dia a dia no período de vendas de cada edição, e em que faixa de preço? | 4 | J G W C | 360 | 7.8 |
| Q04 | Intermediária | RF26, RF9 | Quantas e que percentual das inscrições de cada edição estão em cada situação? | 3 | J G W C | 54 | 3.0 |
| Q05 | Intermediária | RF26, RF14 | Qual a receita confirmada por categoria e forma de pagamento em cada edição? | 5 | J G C | 152 | 9.2 |
| Q06 | Intermediária | RF26, RF17 | Quantas inscrições usaram cada benefício, por instituição, tipo e edição? | 5 | J G C | 40 | 1.9 |
| Q07 | Intermediária | RF26, RF20 | Quantos participantes foram credenciados por dia em cada edição? | 3 | J G C | 10 | 4.4 |
| Q08 | Intermediária | RF26, RF21 | Quantas presenças cada atividade teve em relação às seleções confirmadas? | 4 | J G C | 75 | 4.0 |
| Q09 | Intermediária | RF26, RE13 | Quantos participantes distintos há por UF e categoria em cada edição? | 5 | J G C | 156 | 16.3 |
| Q10 | Intermediária | RF26, RF8 | Quantos documentos aguardam análise por edição e categoria, e desde quando? | 5 | J G C | 8 | 2.6 |
| Q11 | Intermediária | RF6, RE1 | Quanto o preço muda de uma faixa para a seguinte, por categoria e modalidade? | 5 | J W | 960 | 3.4 |
| Q12 | Intermediária | RF7 | Qual a adesão a cada modalidade (avulsa, associado, COMBO nova, COMBO renovação) dentro de cada categoria? | 4 | J G W C | 172 | 4.6 |
| Q13 | Intermediária | RF4 | Os períodos de associação de cada pessoa são contínuos ou têm lacunas, por evento em que o período nasceu? | 4 | S J G W C | 9 | 4.7 |
| Q14 | Intermediária | RF10, RE17 | Quais atividades são restritas, a quantas categorias, e quantas seleções confirmadas têm? | 4 | J G C | 20 | 2.3 |
| Q15 | Intermediária | RF11 | Qual o ranking de ocupação das atividades com capacidade limitada em cada edição? | 4 | J G W C | 80 | 2.4 |
| Q16 | Intermediária | RF12 | Como o valor devido se compõe por tipo de item em cada edição? | 4 | J G C | 90 | 15.5 |
| Q17 | Intermediária | RF13, RF14 | Quantas tentativas, confirmações e recusas há por forma de pagamento e edição? | 4 | J G C | 50 | 13.3 |
| Q18 | Intermediária | RF14 | Quantos boletos e empenhos pendentes já venceram em cada edição, e qual o maior atraso? | 4 | J G C | 10 | 2.1 |
| Q19 | Intermediária | RF15, RE15 | Quantos estornos e quanto foi reembolsado por edição, comparado ao percentual da política? | 4 | J G C | 2 | 2.4 |
| Q20 | Intermediária | RF16, RE14 | Quantos inscritos ativos há por tipo de vínculo vigente e categoria em cada edição? | 5 | J G C | 156 | 21.7 |
| Q21 | Intermediária | RF18 | Quantos trabalhos há por edição e tipo, e quantos autores por trabalho em média e no máximo? | 4 | S J G C | 60 | 1.7 |
| Q22 | Intermediária | RF19, RE9 | Quantos trabalhos são cobertos por inscrições de cada categoria, por edição e tipo de trabalho? | 6 | J G C | 163 | 1.9 |
| Q23 | Intermediária | RF22, RE16 | Quantos certificados há por edição, tipo e situação (válido ou revogado)? | 3 | J G C | 42 | 6.0 |
| Q24 | Intermediária | RF23 | Quantas respostas e qual a taxa de aceite por versão de termo e edição? | 5 | J G C | 40 | 7.8 |
| Q25 | Intermediária | RF24 | Quem compõe a equipe de cada edição, por papel, e em quantas atuações cada membro aparece no total? | 4 | J W C | 60 | 1.1 |
| Q26 | Intermediária | RF25, RF9 | Quantas operações auditadas sobre inscrições ocorreram por edição, operação e mês? | 4 | J G C | 40 | 87.8 |
| Q27 | Intermediária | RF2, RE3 | Para cada par edição agregadora e edição agregada, quantas atividades a agregada oferece e quantas seleções ativas vieram de inscritos da agregadora? | 5 | J G C | 2 | 2.7 |
| Q28 | Intermediária | RF3, RF26 | Como se distribuem os participantes por país e faixa etária em cada evento? | 4 | S J G C | 48 | 23.9 |
| Q29 | Intermediária | RF1, RF26 | Quantos inscritos ativos teve cada edição de cada evento e qual a variação sobre a edição anterior? | 3 | J G W C | 20 | 3.0 |
| Q30 | Intermediária | RE5, RF27 | Quantas inscrições de cada edição e categoria atual tiveram itens financeiros substituídos, de qualquer origem, e com que valor histórico? | 5 | J G C | 80 | 13.4 |
| Q31 | Avançada | RF26, RF13, RE15 | Qual a receita bruta e líquida de cada edição, frente ao valor devido, e sua participação na receita líquida do evento? | 5 | S J G W C | 20 | 12.4 |
| Q32 | Avançada | RF9, RF12, RF13 | Quantas inscrições têm situação incoerente com o saldo (quitada sem pagar, ou aguardando pagamento já pago), por edição e situação? | 5 | S J G C | 30 | 16.7 |
| Q33 | Avançada | RF26, RF11, RF29 | Quem está inscrito em atividades com vagas limitadas, em que ordem de chegada, e alguém ficou além da capacidade? | 4 | S J W C | 2204 | 5.3 |
| Q34 | Avançada | RF26, RF19, RE9 | Quais trabalhos ainda não têm inscrição elegível para publicação? | 6 | S J G C | 92 | 2.0 |
| Q35 | Avançada | RF26, RF20, RF21, RF22 | Quantos participantes quitados estão aptos e não aptos a certificado em cada edição, e por qual motivo? | 4 | S J G C | 29 | 6.4 |
| Q36 | Avançada | RF22, RE16 | Quantos certificados válidos de cada edição e tipo não têm lastro (presença, autoria, credenciamento ou papel na organização)? | 7 | S J G C | 34 | 5.3 |
| Q37 | Avançada | RE16, RF27 | Quantos certificados foram revogados e reemitidos, e em quanto tempo, por edição e tipo? | 3 | S J G W C | 8 | 2.0 |
| Q38 | Avançada | RF17, RE6 | Algum benefício passou do limite de uso por edição ou do limite do período de vigência? | 5 | S J G C | 40 | 24.6 |
| Q39 | Avançada | RF8, RE12, RF24 | Como cada analista de documentos se sai (tempo médio, taxa de rejeição, motivo mais comum) e qual sua posição na edição? | 4 | S J G W C | 20 | 7.6 |
| Q40 | Avançada | RF25, RF9 | Quais as cinco inscrições mais alteradas de cada edição segundo a auditoria? | 5 | S J G W C | 100 | 14.2 |
| Q41 | Avançada | RF25, RF13 | Quais pagamentos foram alterados mais de uma vez, e como isso se distribui por forma de pagamento e edição? | 5 | S J G W C | 2 | 8.8 |
| Q42 | Avançada | RE2, RE11 | Qual a taxa de expiração por faixa, e quantas inscrições expiradas têm uma inscrição posterior da mesma pessoa na mesma edição? | 4 | S J G C | 60 | 65.5 |
| Q43 | Avançada | RE4, RF11 | Quantas reservas de vaga expiraram por atividade, e quantas dessas reservas expiradas têm seleção posterior ativa na mesma atividade? | 4 | S J G C | 39 | 29.2 |
| Q44 | Avançada | RF15, RE15 | Os reembolsos respeitam o percentual e o prazo da política de reembolso da edição? | 4 | S J G C | 2 | 25.4 |
| Q45 | Avançada | RF19, RF12 | Os trabalhos que excedem o limite por inscrição têm a taxa de publicação lançada como item? | 5 | S J G C | 20 | 2.1 |
| Q46 | Avançada | RF10, RE17, RF2, RF28 | Há seleções em atividade de edição que não é a da inscrição nem agregada a ela, e quantas seleções estão fora da restrição de categoria vigente da atividade, contando as feitas antes da restrição? | 6 | S J G C | 14 | 4.9 |
| Q47 | Avançada | RF4, RF7 | Há inscrições como associado sem associação vigente, ou COMBO quitado sem período de associação gerado? | 4 | S J G C | 24 | 5.1 |
| Q48 | Avançada | RF30, RE8 | Quanto histórico financeiro há por edição, separando as pessoas anonimizadas das demais, e alguma anonimizada guarda dado pessoal residual? | 6 | S J G C | 20 | 20.4 |
| Q49 | Avançada | RF1, RF3 | Quantos participantes de cada edição tinham participado da edição anterior do mesmo evento? | 3 | S J G W C | 10 | 6.4 |
| Q50 | Avançada | RE1, RF27, RF6 | Quantas inscrições têm o valor congelado do item de inscrição (somado por inscrição) diferente do preço da combinação, por edição e faixa? | 6 | S J G C | 60 | 11.0 |
