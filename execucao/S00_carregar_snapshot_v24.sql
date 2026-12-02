-- ============================================================
-- S00_carregar_snapshot_v24.sql
-- Carrega o snapshot bruto congelado em um banco DuckDB vazio.
-- Execute o DuckDB a partir da pasta que contém este arquivo e o Parquet.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS raw;

CREATE OR REPLACE TABLE raw.contratos AS
SELECT *
FROM read_parquet('snapshot_fontes_v24_publico.parquet');

SELECT version() AS duckdb_version;

-- Esperado: 980614
SELECT COUNT(*) AS linhas_brutas
FROM raw.contratos;

DESCRIBE raw.contratos;

CHECKPOINT;
