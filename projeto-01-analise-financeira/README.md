# Análise Financeira — Comercial Horizonte

> Projeto de estudo realizado com dados fictícios.

## Contexto

A Comercial Horizonte é uma empresa fictícia criada para este projeto. A base contém informações de clientes, fornecedores, contas a pagar e contas a receber.

O objetivo foi praticar o uso de SQL e Power BI em uma análise relacionada a rotinas financeiras.

## Perguntas da análise

- Quais valores de contas a pagar e a receber estão em aberto?
- Quais títulos estão vencidos?
- Como os valores vencidos se distribuem entre os clientes?
- Como os clientes foram classificados por nível de risco?
- Quais valores estão concentrados em cada faixa de atraso?
- Como estão distribuídas as obrigações com fornecedores?

## Ferramentas

- SQL e DBeaver
- Excel
- Power Query
- Power BI
- DAX

## Etapas do projeto

1. Consultei e relacionei informações financeiras usando SQL.
2. Organizei os dados para análise.
3. Criei indicadores e visualizações no Power BI para acompanhar valores em aberto, vencimentos, inadimplência e obrigações com fornecedores.

## Dashboard

![Visão geral do dashboard financeiro](images/dashboard-visao-geral.png)

## Principais observações

- A empresa fictícia possui **R$ 87.694,12 em contas a receber em aberto** e **R$ 7.294,40 em contas a pagar em aberto**. Esses valores representam os saldos identificados como pendentes na base analisada.
- Do total a receber, **R$ 71.439,62 estão vencidos**, distribuídos em **19 títulos vencidos**. Esse montante merece atenção no acompanhamento de cobranças e na gestão do fluxo de caixa.
- Foram identificados **8 títulos vencidos a pagar**. O dashboard também apresenta **18,74% de inadimplência**, conforme a métrica definida no projeto.

## Metodologia de classificação de risco

Para priorizar o acompanhamento dos clientes, defini uma pontuação baseada em três critérios: valor vencido, percentual de inadimplência e tempo de atraso. Para cada critério atendido, o cliente recebia 1 ponto, totalizando uma pontuação de 0 a 3.

Com base na pontuação, classifiquei os clientes em três níveis de risco: baixo, médio e alto. Essa classificação permite destacar os clientes que podem exigir maior atenção nas ações de cobrança.

A classificação é uma regra criada para este projeto de estudo e utiliza dados fictícios.

## Arquivos

- `Dashboard-visao.pbix` — arquivo do relatório Power BI.
- `images/` — capturas de tela do dashboard, quando adicionadas.
- [`consultas.sql`](consultas.sql) — consultas SQL utilizadas no projeto.

## Observação

Este é um projeto de estudo com dados fictícios. Os resultados não representam uma empresa real.
