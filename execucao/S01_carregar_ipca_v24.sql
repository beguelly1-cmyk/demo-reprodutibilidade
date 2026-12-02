-- ============================================================
-- S01_carregar_ipca_v24.sql
-- Carrega a série mensal de IPCA usada no S2.
-- Execute a partir da pasta que contém ipca_mensal_2021_2026.csv.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS governance;

CREATE OR REPLACE TABLE governance.ipca_mensal AS
SELECT
    TRY_CAST(mes AS DATE) AS mes,
    TRY_CAST(indice_ipca AS DOUBLE) AS indice_ipca
FROM read_csv_auto(
    'ipca_mensal_2021_2026.csv',
    header = TRUE
);

-- Esperado: 68 meses, 2021-01-01 a 2026-08-01
SELECT
    COUNT(*) AS meses,
    MIN(mes) AS primeiro_mes,
    MAX(mes) AS ultimo_mes
FROM governance.ipca_mensal;

CHECKPOINT;
