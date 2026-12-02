-- ============================================================
-- S2_series_anuais_financeiras_v24_REVISADO.sql
-- Base congelada: governance.base_artigo_v24_congelada
-- Classificação congelada: demo_v24_final = TRUE
--
-- Série temporal: data_assinatura, 2021-2026, até a data do snapshot.
-- Série financeira principal: valor_inicial, em R$ constantes de ago/2026 (IPCA).
-- Como o IPCA disponível termina em 2026-08, a série financeira encerra em 31/08/2026.
-- Robustez: mediana, concentração Top 10, valor_global em amostra comparável
-- e equivalente anual por vigência.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS governance;

-- ------------------------------------------------------------
-- 0. CHECAGENS PRÉVIAS
-- ------------------------------------------------------------
-- Esperado: 16.899 DEMO V24.
SELECT
    COUNT(*) AS total_demo_v24
FROM governance.base_artigo_v24_congelada
WHERE demo_v24_final = TRUE;

-- Esperado: existência de exatamente uma linha para agosto/2026.
SELECT
    COUNT(*) AS linhas_ipca_ago2026,
    MIN(indice_ipca) AS indice_ipca_ago2026_min,
    MAX(indice_ipca) AS indice_ipca_ago2026_max
FROM governance.ipca_mensal
WHERE mes = DATE '2026-08-01';

-- ------------------------------------------------------------
-- 1. PREPARAÇÃO: datas e valores numéricos
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW governance.demo_v24_financeiro_preparado AS
WITH base AS (
    SELECT
        *,
        TRY_CAST(data_assinatura AS TIMESTAMP)::DATE AS data_assinatura_date,
        TRY_CAST(vigencia_inicio AS TIMESTAMP)::DATE AS vigencia_inicio_date,
        TRY_CAST(vigencia_fim AS TIMESTAMP)::DATE AS vigencia_fim_date,
        TRY_CAST(valor_inicial AS DECIMAL(38,2)) AS valor_inicial_num,
        TRY_CAST(valor_global AS DECIMAL(38,2)) AS valor_global_num
    FROM governance.base_artigo_v24_congelada
    WHERE demo_v24_final = TRUE
),
ipca_base AS (
    SELECT
        mes AS mes_base,
        indice_ipca AS indice_base
    FROM governance.ipca_mensal
    WHERE mes = DATE '2026-08-01'
)
SELECT
    b.*,
    YEAR(b.data_assinatura_date) AS ano_assinatura,
    DATE_TRUNC('month', b.data_assinatura_date)::DATE AS mes_assinatura,
    i.indice_ipca AS indice_ipca_assinatura,
    ib.indice_base AS indice_ipca_base,
    ib.mes_base AS mes_ipca_base,
    CASE
        WHEN i.indice_ipca IS NOT NULL
         AND i.indice_ipca > 0
         AND ib.indice_base IS NOT NULL
        THEN ib.indice_base / i.indice_ipca
    END AS fator_correcao_ipca,
    CASE
        WHEN b.valor_inicial_num > 0
         AND i.indice_ipca IS NOT NULL
         AND i.indice_ipca > 0
         AND ib.indice_base IS NOT NULL
        THEN b.valor_inicial_num * (ib.indice_base / i.indice_ipca)
    END AS valor_inicial_real_ago2026,
    CASE
        WHEN b.valor_global_num > 0
         AND i.indice_ipca IS NOT NULL
         AND i.indice_ipca > 0
         AND ib.indice_base IS NOT NULL
        THEN b.valor_global_num * (ib.indice_base / i.indice_ipca)
    END AS valor_global_real_ago2026,
    CASE
        WHEN b.vigencia_inicio_date IS NOT NULL
         AND b.vigencia_fim_date IS NOT NULL
         AND b.vigencia_fim_date >= b.vigencia_inicio_date
        THEN DATE_DIFF('day', b.vigencia_inicio_date, b.vigencia_fim_date) + 1
    END AS duracao_dias
FROM base b
LEFT JOIN governance.ipca_mensal i
  ON i.mes = DATE_TRUNC('month', b.data_assinatura_date)::DATE
CROSS JOIN ipca_base ib;

-- ------------------------------------------------------------
-- 2. SÉRIE ANUAL DE CONTRATOS DEMO POR DATA DE ASSINATURA
-- Inclui 2026 até a data efetiva do snapshot.
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE governance.serie_anual_demo_v24 AS
SELECT
    ano_assinatura,
    COUNT(*) AS contratos_demo
FROM governance.demo_v24_financeiro_preparado
WHERE ano_assinatura BETWEEN 2021 AND 2026
GROUP BY ano_assinatura
ORDER BY ano_assinatura;

-- ------------------------------------------------------------
-- 3. FINANCEIRO PRINCIPAL: VALOR INICIAL, NOMINAL E REAL
-- Para manter consistência com a base de preços de ago/2026,
-- contratos assinados após 31/08/2026 não entram na série financeira.
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE governance.resumo_financeiro_demo_v24 AS
SELECT
    ano_assinatura,
    COUNT(*) AS contratos_demo_periodo_financeiro,
    COUNT(*) FILTER (WHERE valor_inicial_num > 0) AS com_valor_inicial,
    COUNT(*) FILTER (WHERE valor_inicial_real_ago2026 IS NOT NULL) AS com_valor_real_ipca,
    ROUND(
        SUM(valor_inicial_num) FILTER (WHERE valor_inicial_num > 0)
        / 1000000000.0,
        3
    ) AS valor_inicial_nominal_bi,
    ROUND(
        SUM(valor_inicial_real_ago2026) / 1000000000.0,
        3
    ) AS valor_inicial_real_ago2026_bi,
    ROUND(
        MEDIAN(valor_inicial_real_ago2026),
        2
    ) AS mediana_valor_inicial_real_ago2026
FROM governance.demo_v24_financeiro_preparado
WHERE ano_assinatura BETWEEN 2021 AND 2026
  AND data_assinatura_date <= DATE '2026-08-31'
GROUP BY ano_assinatura
ORDER BY ano_assinatura;

-- ------------------------------------------------------------
-- 4. ROBUSTEZ: CONCENTRAÇÃO DOS 10 MAIORES CONTRATOS POR ANO
-- Mesma janela da série financeira principal.
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE governance.robustez_top10_demo_v24 AS
WITH validos AS (
    SELECT
        ano_assinatura,
        id,
        valor_inicial_real_ago2026,
        ROW_NUMBER() OVER (
            PARTITION BY ano_assinatura
            ORDER BY valor_inicial_real_ago2026 DESC NULLS LAST, id
        ) AS rn
    FROM governance.demo_v24_financeiro_preparado
    WHERE ano_assinatura BETWEEN 2021 AND 2026
      AND data_assinatura_date <= DATE '2026-08-31'
      AND valor_inicial_real_ago2026 IS NOT NULL
      AND valor_inicial_real_ago2026 > 0
)
SELECT
    ano_assinatura,
    ROUND(SUM(valor_inicial_real_ago2026) / 1000000000.0, 3) AS total_real_bi,
    ROUND(
        SUM(valor_inicial_real_ago2026) FILTER (WHERE rn <= 10)
        / 1000000000.0,
        3
    ) AS top10_real_bi,
    ROUND(
        100.0 * SUM(valor_inicial_real_ago2026) FILTER (WHERE rn <= 10)
        / NULLIF(SUM(valor_inicial_real_ago2026), 0),
        1
    ) AS participacao_top10_pct
FROM validos
GROUP BY ano_assinatura
ORDER BY ano_assinatura;

-- ------------------------------------------------------------
-- 5. ROBUSTEZ: EQUIVALENTE ANUAL POR VIGÊNCIA
-- Todos os contratos com duração válida são convertidos para equivalente anual:
-- valor_real * 365,25 / duração_em_dias.
-- Uso apenas como teste de sensibilidade, não como série principal.
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE governance.robustez_anualizada_demo_v24 AS
SELECT
    ano_assinatura,
    COUNT(*) FILTER (
        WHERE valor_inicial_real_ago2026 > 0
          AND duracao_dias > 0
    ) AS contratos_anualizados,
    ROUND(
        SUM(
            valor_inicial_real_ago2026 * 365.25 / duracao_dias
        ) FILTER (
            WHERE valor_inicial_real_ago2026 > 0
              AND duracao_dias > 0
        ) / 1000000000.0,
        3
    ) AS valor_equivalente_anual_real_bi,
    ROUND(
        MEDIAN(
            valor_inicial_real_ago2026 * 365.25 / duracao_dias
        ) FILTER (
            WHERE valor_inicial_real_ago2026 > 0
              AND duracao_dias > 0
        ),
        2
    ) AS mediana_equivalente_anual_real,
    ROUND(
        MEDIAN(duracao_dias) FILTER (WHERE duracao_dias > 0),
        0
    ) AS mediana_duracao_dias,
    ROUND(
        QUANTILE_CONT(duracao_dias, 0.90) FILTER (WHERE duracao_dias > 0),
        0
    ) AS p90_duracao_dias
FROM governance.demo_v24_financeiro_preparado
WHERE ano_assinatura BETWEEN 2021 AND 2026
  AND data_assinatura_date <= DATE '2026-08-31'
GROUP BY ano_assinatura
ORDER BY ano_assinatura;

-- ------------------------------------------------------------
-- 6. ROBUSTEZ: VALOR GLOBAL VS. VALOR INICIAL
-- Apenas contratos comparáveis (ambos positivos), na mesma janela financeira.
-- valor_global é auxiliar: pode refletir reajustes, repactuações e aditivos.
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE governance.sensibilidade_valor_global_demo_v24 AS
SELECT
    ano_assinatura,
    COUNT(*) AS contratos_comparaveis,
    ROUND(SUM(valor_inicial_real_ago2026) / 1000000000.0, 3) AS inicial_real_bi,
    ROUND(SUM(valor_global_real_ago2026) / 1000000000.0, 3) AS global_real_bi,
    ROUND(
        100.0 * (
            SUM(valor_global_real_ago2026) - SUM(valor_inicial_real_ago2026)
        ) / NULLIF(SUM(valor_inicial_real_ago2026), 0),
        1
    ) AS diferenca_global_vs_inicial_pct
FROM governance.demo_v24_financeiro_preparado
WHERE ano_assinatura BETWEEN 2021 AND 2026
  AND data_assinatura_date <= DATE '2026-08-31'
  AND valor_inicial_real_ago2026 > 0
  AND valor_global_real_ago2026 > 0
GROUP BY ano_assinatura
ORDER BY ano_assinatura;

-- ------------------------------------------------------------
-- 7. DIAGNÓSTICOS DE COBERTURA
-- ------------------------------------------------------------
-- 7.1 Datas de assinatura e janela temporal.
SELECT
    COUNT(*) AS total_demo_v24,
    COUNT(*) FILTER (WHERE data_assinatura_date IS NULL) AS sem_data_assinatura,
    COUNT(*) FILTER (WHERE ano_assinatura BETWEEN 2021 AND 2026) AS fluxo_2021_2026,
    MIN(data_assinatura_date) FILTER (WHERE ano_assinatura BETWEEN 2021 AND 2026)
        AS primeira_assinatura_serie,
    MAX(data_assinatura_date) FILTER (WHERE ano_assinatura BETWEEN 2021 AND 2026)
        AS ultima_assinatura_serie
FROM governance.demo_v24_financeiro_preparado;

-- 7.2 Contratos posteriores à base de preços (não entram no financeiro principal).
SELECT
    COUNT(*) AS contratos_pos_ago2026,
    COUNT(*) FILTER (WHERE valor_inicial_num > 0) AS pos_ago2026_com_valor_inicial,
    ROUND(
        SUM(valor_inicial_num) FILTER (WHERE valor_inicial_num > 0)
        / 1000000.0,
        3
    ) AS valor_inicial_nominal_pos_ago2026_milhoes
FROM governance.demo_v24_financeiro_preparado
WHERE data_assinatura_date > DATE '2026-08-31'
  AND data_assinatura_date <= DATE '2026-12-31';

-- 7.3 Falhas de casamento com IPCA dentro da janela financeira.
-- Esperado: zero, caso todos os meses 2021-01 a 2026-08 estejam presentes.
SELECT
    COUNT(*) AS contratos_sem_ipca_na_janela_financeira
FROM governance.demo_v24_financeiro_preparado
WHERE data_assinatura_date BETWEEN DATE '2021-01-01' AND DATE '2026-08-31'
  AND indice_ipca_assinatura IS NULL;

-- 7.4 Cobertura do valor inicial dentro da janela financeira.
SELECT
    COUNT(*) AS contratos_janela_financeira,
    COUNT(*) FILTER (WHERE valor_inicial_num > 0) AS com_valor_inicial_positivo,
    COUNT(*) FILTER (WHERE valor_inicial_num IS NULL) AS valor_inicial_nulo_ou_nao_convertivel,
    COUNT(*) FILTER (WHERE valor_inicial_num = 0) AS valor_inicial_zero,
    COUNT(*) FILTER (WHERE valor_inicial_num < 0) AS valor_inicial_negativo
FROM governance.demo_v24_financeiro_preparado
WHERE data_assinatura_date BETWEEN DATE '2021-01-01' AND DATE '2026-08-31';

-- ------------------------------------------------------------
-- 8. SAÍDAS PRINCIPAIS
-- ------------------------------------------------------------
SELECT * FROM governance.serie_anual_demo_v24 ORDER BY ano_assinatura;
SELECT * FROM governance.resumo_financeiro_demo_v24 ORDER BY ano_assinatura;
SELECT * FROM governance.robustez_top10_demo_v24 ORDER BY ano_assinatura;
SELECT * FROM governance.robustez_anualizada_demo_v24 ORDER BY ano_assinatura;
SELECT * FROM governance.sensibilidade_valor_global_demo_v24 ORDER BY ano_assinatura;

CHECKPOINT;
