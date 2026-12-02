-- ============================================================
-- S1A_sorteio_amostra_setembro.sql  (executar depois do S0 e do S1)
-- Reconstroi o sorteio da amostra de setembro a partir do comando registrado no
-- historico do DuckDB (24/09/2026), usando a base congelada do S0.
-- Positivos: 25 por ano de origem. Negativos: 25 por ano de origem, restritos
-- no proprio sorteio a objetos com a expressao "mao de obra" ("negativos dificeis").
-- A funcao hash() do DuckDB pode mudar entre versoes.
-- ============================================================
CREATE OR REPLACE TABLE governance.sorteio_setembro_v24 AS
WITH positivos AS (
    SELECT id, source_year, ROW_NUMBER() OVER (PARTITION BY source_year ORDER BY HASH(CAST(id AS VARCHAR) || '|V24_POS_20260924')) AS rn
    FROM governance.base_artigo_v24_congelada
    WHERE demo_v24_final = TRUE AND objeto IS NOT NULL AND TRIM(objeto) <> ''
),
negativos_dificeis AS (
    SELECT id, source_year, ROW_NUMBER() OVER (PARTITION BY source_year ORDER BY HASH(CAST(id AS VARCHAR) || '|V24_NEG_20260924')) AS rn
    FROM governance.base_artigo_v24_congelada
    WHERE demo_v24_final = FALSE AND objeto IS NOT NULL AND TRIM(objeto) <> ''
      AND (LOWER(objeto) LIKE '%mão de obra%' OR LOWER(objeto) LIKE '%mao de obra%')
)
SELECT id, source_year, TRUE AS classe_no_sorteio FROM positivos WHERE rn <= 25
UNION ALL
SELECT id, source_year, FALSE FROM negativos_dificeis WHERE rn <= 25;

SELECT version() AS duckdb_version,
       (SELECT count(*) FROM governance.sorteio_setembro_v24) AS sorteados,
       (SELECT count(*) FROM governance.sorteio_setembro_v24 s JOIN governance.verificacao_setembro_v24_final v ON CAST(s.id AS VARCHAR) = CAST(v.id AS VARCHAR)) AS coincidem_com_a_amostra;
