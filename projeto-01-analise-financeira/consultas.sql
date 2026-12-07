-- Projeto de estudo: Análise Financeira | Comercial Horizonte
-- Banco: SQLite
-- Dados: fictícios
-- Data de corte usada nas análises de atraso: 2026-10-31.
-- Para atualizar a análise, substitua a data de corte nos CTEs indicados.
-- Observação: valores em aberto são calculados como valor original menos valor
-- recebido/pago, considerando apenas títulos sem data de recebimento/pagamento.

/* ============================================================================
   1. CONTAGEM DE REGISTROS POR TABELA
   ============================================================================ */
SELECT 'clientes' AS tabela, COUNT(*) AS total_registros FROM clientes
UNION ALL
SELECT 'fornecedores', COUNT(*) FROM fornecedores
UNION ALL
SELECT 'categorias', COUNT(*) FROM categorias
UNION ALL
SELECT 'contas_a_receber', COUNT(*) FROM contas_a_receber
UNION ALL
SELECT 'contas_a_pagar', COUNT(*) FROM contas_a_pagar;

/* ============================================================================
   2. QUALIDADE DOS DADOS — CAMPOS DE RECEBIMENTO
   Verifica campos nulos ou vazios em contas a receber.
   ============================================================================ */
SELECT
    COUNT(*) AS total_registros,
    SUM(CASE WHEN data_recebimento IS NULL THEN 1 ELSE 0 END) AS recebimento_nulo,
    SUM(CASE WHEN TRIM(COALESCE(data_recebimento, '')) = '' THEN 1 ELSE 0 END)
        AS recebimento_nulo_ou_vazio
FROM contas_a_receber;

/* ============================================================================
   3. CONTAS A RECEBER EM ABERTO POR CLIENTE
   ============================================================================ */
SELECT
    c.cliente_id,
    c.nome_cliente AS cliente,
    COUNT(*) AS quantidade_titulos_em_aberto,
    ROUND(SUM(
        CAST(r.valor_original AS REAL)
        - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
    ), 2) AS saldo_em_aberto
FROM contas_a_receber AS r
INNER JOIN clientes AS c
    ON r.cliente_id = c.cliente_id
WHERE TRIM(COALESCE(r.data_recebimento, '')) = ''
GROUP BY c.cliente_id, c.nome_cliente
ORDER BY saldo_em_aberto DESC;

/* ============================================================================
   4. INDICADORES DE CONTAS A RECEBER NA DATA DE CORTE
   O vencido é subconjunto do saldo em aberto.
   ============================================================================ */
WITH parametros AS (
    SELECT date('2026-10-31') AS data_corte
), titulos AS (
    SELECT
        r.*,
        CAST(r.valor_original AS REAL)
            - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
            AS saldo_em_aberto,
        p.data_corte
    FROM contas_a_receber AS r
    CROSS JOIN parametros AS p
    WHERE TRIM(COALESCE(r.data_recebimento, '')) = ''
)
SELECT
    COUNT(*) AS titulos_em_aberto,
    SUM(saldo_em_aberto) AS total_a_receber_em_aberto,
    SUM(CASE WHEN date(data_vencimento) < data_corte THEN 1 ELSE 0 END)
        AS titulos_vencidos,
    ROUND(SUM(CASE
        WHEN date(data_vencimento) < data_corte THEN saldo_em_aberto
        ELSE 0
    END), 2) AS total_vencido_a_receber,
    ROUND(SUM(CASE
        WHEN date(data_vencimento) >= data_corte THEN saldo_em_aberto
        ELSE 0
    END), 2) AS total_a_vencer
FROM titulos;

/* ============================================================================
   5. PERCENTUAL DE INADIMPLÊNCIA GERAL
   Definição deste projeto: saldo vencido e em aberto dividido pela soma do
   valor original de todos os títulos de contas a receber.
   ============================================================================ */
WITH parametros AS (
    SELECT date('2026-10-31') AS data_corte
)
SELECT ROUND(
    100.0 * SUM(CASE
        WHEN TRIM(COALESCE(r.data_recebimento, '')) = ''
         AND date(r.data_vencimento) < p.data_corte
        THEN CAST(r.valor_original AS REAL)
             - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
        ELSE 0
    END)
    / NULLIF(SUM(CAST(r.valor_original AS REAL)), 0),
    2
) AS percentual_inadimplencia
FROM contas_a_receber AS r
CROSS JOIN parametros AS p;

/* ============================================================================
   6. ATRASOS E INADIMPLÊNCIA POR CLIENTE
   O percentual por cliente usa como denominador o valor original total
   faturado para aquele cliente.
   ============================================================================ */
WITH parametros AS (
    SELECT date('2026-10-31') AS data_corte
)
SELECT
    c.cliente_id,
    c.nome_cliente AS cliente,
    COUNT(CASE
        WHEN TRIM(COALESCE(r.data_recebimento, '')) = ''
         AND date(r.data_vencimento) < p.data_corte
        THEN r.recebimento_id
    END) AS titulos_vencidos,
    ROUND(SUM(CASE
        WHEN TRIM(COALESCE(r.data_recebimento, '')) = ''
         AND date(r.data_vencimento) < p.data_corte
        THEN CAST(r.valor_original AS REAL)
             - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
        ELSE 0
    END), 2) AS valor_vencido,
    ROUND(MAX(CASE
        WHEN TRIM(COALESCE(r.data_recebimento, '')) = ''
         AND date(r.data_vencimento) < p.data_corte
        THEN julianday(p.data_corte) - julianday(r.data_vencimento)
        ELSE 0
    END), 0) AS maior_atraso_dias,
    ROUND(
        100.0 * SUM(CASE
            WHEN TRIM(COALESCE(r.data_recebimento, '')) = ''
             AND date(r.data_vencimento) < p.data_corte
            THEN CAST(r.valor_original AS REAL)
                 - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
            ELSE 0
        END)
        / NULLIF(SUM(CAST(r.valor_original AS REAL)), 0),
        2
    ) AS percentual_inadimplencia
FROM clientes AS c
INNER JOIN contas_a_receber AS r
    ON c.cliente_id = r.cliente_id
CROSS JOIN parametros AS p
GROUP BY c.cliente_id, c.nome_cliente
ORDER BY valor_vencido DESC;

/* ============================================================================
   7. CONTAS A RECEBER VENCIDAS POR FAIXA DE ATRASO
   ============================================================================ */
WITH parametros AS (
    SELECT date('2026-10-31') AS data_corte
), titulos AS (
    SELECT
        CAST(julianday(p.data_corte) - julianday(r.data_vencimento) AS INTEGER)
            AS dias_atraso,
        CAST(r.valor_original AS REAL)
            - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
            AS saldo_em_aberto
    FROM contas_a_receber AS r
    CROSS JOIN parametros AS p
    WHERE TRIM(COALESCE(r.data_recebimento, '')) = ''
      AND date(r.data_vencimento) < p.data_corte
)
SELECT
    CASE
        WHEN dias_atraso <= 30 THEN 'Até 30 dias'
        WHEN dias_atraso <= 90 THEN 'De 31 a 90 dias'
        ELSE 'Acima de 90 dias'
    END AS faixa_atraso,
    COUNT(*) AS quantidade_titulos,
    ROUND(SUM(saldo_em_aberto), 2) AS valor_total
FROM titulos
GROUP BY faixa_atraso
ORDER BY MIN(dias_atraso);

/* ============================================================================
   8. INDICADORES DE CONTAS A PAGAR NA DATA DE CORTE
   ============================================================================ */
WITH parametros AS (
    SELECT date('2026-10-31') AS data_corte
), titulos AS (
    SELECT
        pgt.*,
        CAST(pgt.valor_original AS REAL)
            - COALESCE(CAST(NULLIF(TRIM(pgt.valor_pago), '') AS REAL), 0)
            AS saldo_em_aberto,
        p.data_corte
    FROM contas_a_pagar AS pgt
    CROSS JOIN parametros AS p
    WHERE TRIM(COALESCE(pgt.data_pagamento, '')) = ''
)
SELECT
    COUNT(*) AS titulos_em_aberto,
    ROUND(SUM(saldo_em_aberto), 2) AS total_a_pagar_em_aberto,
    SUM(CASE WHEN date(data_vencimento) < data_corte THEN 1 ELSE 0 END)
        AS titulos_vencidos,
    ROUND(SUM(CASE
        WHEN date(data_vencimento) < data_corte THEN saldo_em_aberto
        ELSE 0
    END), 2) AS total_vencido_a_pagar,
    ROUND(SUM(CASE
        WHEN date(data_vencimento) >= data_corte THEN saldo_em_aberto
        ELSE 0
    END), 2) AS total_a_vencer
FROM titulos;

/* ============================================================================
   9. CONTAS A PAGAR VENCIDAS POR FORNECEDOR
   ============================================================================ */
WITH parametros AS (
    SELECT date('2026-10-31') AS data_corte
)
SELECT
    f.fornecedor_id,
    f.nome_fornecedor AS fornecedor,
    COUNT(pgt.pagamento_id) AS contas_vencidas,
    ROUND(SUM(
        CAST(pgt.valor_original AS REAL)
        - COALESCE(CAST(NULLIF(TRIM(pgt.valor_pago), '') AS REAL), 0)
    ), 2) AS valor_vencido,
    ROUND(MAX(julianday(p.data_corte) - julianday(pgt.data_vencimento)), 0)
        AS maior_atraso_dias
FROM contas_a_pagar AS pgt
INNER JOIN fornecedores AS f
    ON pgt.fornecedor_id = f.fornecedor_id
CROSS JOIN parametros AS p
WHERE TRIM(COALESCE(pgt.data_pagamento, '')) = ''
  AND date(pgt.data_vencimento) < p.data_corte
GROUP BY f.fornecedor_id, f.nome_fornecedor
ORDER BY valor_vencido DESC;

/* ============================================================================
   10. COMPARAÇÃO DE VALORES VENCIDOS A RECEBER E A PAGAR
   ============================================================================ */
WITH parametros AS (
    SELECT date('2026-10-31') AS data_corte
)
SELECT
    'A RECEBER' AS tipo,
    ROUND(SUM(
        CAST(r.valor_original AS REAL)
        - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
    ), 2) AS valor_vencido
FROM contas_a_receber AS r
CROSS JOIN parametros AS p
WHERE TRIM(COALESCE(r.data_recebimento, '')) = ''
  AND date(r.data_vencimento) < p.data_corte
UNION ALL
SELECT
    'A PAGAR' AS tipo,
    ROUND(SUM(
        CAST(pgt.valor_original AS REAL)
        - COALESCE(CAST(NULLIF(TRIM(pgt.valor_pago), '') AS REAL), 0)
    ), 2) AS valor_vencido
FROM contas_a_pagar AS pgt
CROSS JOIN parametros AS p
WHERE TRIM(COALESCE(pgt.data_pagamento, '')) = ''
  AND date(pgt.data_vencimento) < p.data_corte;

/* ============================================================================
   11. FLUXO MENSAL DE RECEBIMENTOS E PAGAMENTOS REALIZADOS
   ============================================================================ */
WITH movimentos AS (
    SELECT
        strftime('%Y-%m', date(data_recebimento)) AS mes,
        'ENTRADA' AS tipo,
        CAST(valor_recebido AS REAL) AS valor
    FROM contas_a_receber
    WHERE TRIM(COALESCE(data_recebimento, '')) <> ''
      AND CAST(NULLIF(TRIM(valor_recebido), '') AS REAL) IS NOT NULL
    UNION ALL
    SELECT
        strftime('%Y-%m', date(data_pagamento)) AS mes,
        'SAÍDA' AS tipo,
        CAST(valor_pago AS REAL) AS valor
    FROM contas_a_pagar
    WHERE TRIM(COALESCE(data_pagamento, '')) <> ''
      AND CAST(NULLIF(TRIM(valor_pago), '') AS REAL) IS NOT NULL
)
SELECT
    mes,
    ROUND(SUM(CASE WHEN tipo = 'ENTRADA' THEN valor ELSE 0 END), 2)
        AS total_recebido,
    ROUND(SUM(CASE WHEN tipo = 'SAÍDA' THEN valor ELSE 0 END), 2)
        AS total_pago,
    ROUND(SUM(CASE WHEN tipo = 'ENTRADA' THEN valor ELSE -valor END), 2)
        AS saldo_do_mes
FROM movimentos
GROUP BY mes
ORDER BY mes;

/* ============================================================================
   12. PARTICIPAÇÃO DOS CLIENTES NO TOTAL RECEBIDO
   ============================================================================ */
SELECT
    c.cliente_id,
    c.nome_cliente AS cliente,
    COUNT(r.recebimento_id) AS quantidade_recebimentos,
    ROUND(SUM(CAST(r.valor_recebido AS REAL)), 2) AS total_recebido,
    ROUND(
        100.0 * SUM(CAST(r.valor_recebido AS REAL))
        / NULLIF((
            SELECT SUM(CAST(valor_recebido AS REAL))
            FROM contas_a_receber
            WHERE TRIM(COALESCE(data_recebimento, '')) <> ''
        ), 0),
        2
    ) AS percentual_do_total_recebido
FROM contas_a_receber AS r
INNER JOIN clientes AS c
    ON r.cliente_id = c.cliente_id
WHERE TRIM(COALESCE(r.data_recebimento, '')) <> ''
GROUP BY c.cliente_id, c.nome_cliente
ORDER BY total_recebido DESC;

/* ============================================================================
   13. CLASSIFICAÇÃO DE RISCO DOS CLIENTES
   Regras definidas para este projeto:
   - 1 ponto se o valor vencido for maior que R$ 10.000;
   - 1 ponto se o percentual de inadimplência for maior que 20%;
   - 1 ponto se o maior atraso for superior a 90 dias.
   Classificação: 0 pontos = baixo; 1 ponto = médio; 2 ou 3 pontos = alto.
   ============================================================================ */
WITH parametros AS (
    SELECT date('2026-10-31') AS data_corte
), indicadores AS (
    SELECT
        c.cliente_id,
        c.nome_cliente AS cliente,
        ROUND(SUM(CASE
            WHEN TRIM(COALESCE(r.data_recebimento, '')) = ''
             AND date(r.data_vencimento) < p.data_corte
            THEN CAST(r.valor_original AS REAL)
                 - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
            ELSE 0
        END), 2) AS valor_vencido,
        ROUND(
            100.0 * SUM(CASE
                WHEN TRIM(COALESCE(r.data_recebimento, '')) = ''
                 AND date(r.data_vencimento) < p.data_corte
                THEN CAST(r.valor_original AS REAL)
                     - COALESCE(CAST(NULLIF(TRIM(r.valor_recebido), '') AS REAL), 0)
                ELSE 0
            END)
            / NULLIF(SUM(CAST(r.valor_original AS REAL)), 0),
            2
        ) AS percentual_inadimplencia,
        ROUND(MAX(CASE
            WHEN TRIM(COALESCE(r.data_recebimento, '')) = ''
             AND date(r.data_vencimento) < p.data_corte
            THEN julianday(p.data_corte) - julianday(r.data_vencimento)
            ELSE 0
        END), 0) AS maior_atraso_dias
    FROM clientes AS c
    INNER JOIN contas_a_receber AS r
        ON c.cliente_id = r.cliente_id
    CROSS JOIN parametros AS p
    GROUP BY c.cliente_id, c.nome_cliente
), pontuacao AS (
    SELECT
        *,
        CASE WHEN valor_vencido > 10000 THEN 1 ELSE 0 END
        + CASE WHEN percentual_inadimplencia > 20 THEN 1 ELSE 0 END
        + CASE WHEN maior_atraso_dias > 90 THEN 1 ELSE 0 END
            AS pontos_risco
    FROM indicadores
)
SELECT
    cliente_id,
    cliente,
    valor_vencido,
    percentual_inadimplencia,
    maior_atraso_dias,
    pontos_risco,
    CASE
        WHEN pontos_risco >= 2 THEN 'ALTO'
        WHEN pontos_risco = 1 THEN 'MÉDIO'
        ELSE 'BAIXO'
    END AS classificacao_risco
FROM pontuacao
ORDER BY pontos_risco DESC, valor_vencido DESC;
