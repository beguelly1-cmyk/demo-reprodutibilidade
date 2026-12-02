-- S1_verificacao_setembro_v24_REVISADO.sql
-- Correção metodológica:
-- amostra estratificada pela classe prevista do algoritmo.
-- Precisão (PPV) e NPV podem ser reportados por estrato.
-- Recall, especificidade e acurácia abaixo são apenas descritivos,
-- salvo ponderação explícita pelos estratos.

CREATE SCHEMA IF NOT EXISTS governance;

CREATE OR REPLACE TABLE governance.verificacao_setembro_v24_final AS
WITH humana AS (
    SELECT
        CAST(sample_id AS BIGINT) AS sample_id,
        CAST(id AS VARCHAR) AS id,
        CAST(source_year AS INTEGER) AS source_year,
        categoria,
        objeto,
        rotulo_final_validacao,
        observacao_validacao
    FROM read_csv_auto(
        'amostra_setembro_v24.csv',
        header = TRUE
    )
),
cruzada AS (
    SELECT
        h.*,
        b.demo_v24_final AS classe_algoritmo
    FROM humana h
    LEFT JOIN governance.base_artigo_v24_congelada b
      ON CAST(h.id AS VARCHAR) = CAST(b.id AS VARCHAR)
)
SELECT
    *,
    CASE
        WHEN classe_algoritmo IS NULL THEN 'SEM_CORRESPONDENCIA'
        WHEN rotulo_final_validacao = 'INCONCLUSIVO' THEN 'INCONCLUSIVO'
        WHEN classe_algoritmo = TRUE  AND rotulo_final_validacao = 'DEMO'      THEN 'TP'
        WHEN classe_algoritmo = TRUE  AND rotulo_final_validacao = 'NAO_DEMO' THEN 'FP'
        WHEN classe_algoritmo = FALSE AND rotulo_final_validacao = 'DEMO'      THEN 'FN'
        WHEN classe_algoritmo = FALSE AND rotulo_final_validacao = 'NAO_DEMO' THEN 'TN'
    END AS resultado
FROM cruzada;

CREATE OR REPLACE TABLE governance.matriz_confusao_verificacao_set_v24 AS
SELECT resultado, COUNT(*) AS n
FROM governance.verificacao_setembro_v24_final
GROUP BY resultado
ORDER BY resultado;

CREATE OR REPLACE TABLE governance.metricas_principais_verificacao_set_v24 AS
WITH m AS (
    SELECT
        COUNT(*) FILTER (WHERE resultado = 'TP')::DOUBLE AS tp,
        COUNT(*) FILTER (WHERE resultado = 'FP')::DOUBLE AS fp,
        COUNT(*) FILTER (WHERE resultado = 'FN')::DOUBLE AS fn,
        COUNT(*) FILTER (WHERE resultado = 'TN')::DOUBLE AS tn
    FROM governance.verificacao_setembro_v24_final
),
metricas AS (
    SELECT 'PRECISAO_PPV' AS metrica, tp AS sucesso, tp + fp AS total,
           'Estrato predito DEMO' AS escopo
    FROM m
    UNION ALL
    SELECT 'NPV', tn, tn + fn,
           'Estrato predito nao-DEMO amostrado' AS escopo
    FROM m
),
calc AS (
    SELECT *,
           sucesso / NULLIF(total, 0) AS p,
           1.959963984540054 AS z
    FROM metricas
)
SELECT
    metrica,
    escopo,
    CAST(sucesso AS BIGINT) AS sucesso,
    CAST(total AS BIGINT) AS total,
    ROUND(100.0 * p, 3) AS percentual,
    ROUND(
        100.0 * (
            (p + (z*z)/(2.0*total)) / (1.0 + (z*z)/total)
            -
            (z * SQRT((p*(1.0-p)/total) + (z*z)/(4.0*total*total)))
            / (1.0 + (z*z)/total)
        ), 3
    ) AS ic95_inferior,
    ROUND(
        100.0 * (
            (p + (z*z)/(2.0*total)) / (1.0 + (z*z)/total)
            +
            (z * SQRT((p*(1.0-p)/total) + (z*z)/(4.0*total*total)))
            / (1.0 + (z*z)/total)
        ), 3
    ) AS ic95_superior
FROM calc;

CREATE OR REPLACE TABLE governance.metricas_descritivas_verificacao_set_v24 AS
WITH m AS (
    SELECT
        COUNT(*) FILTER (WHERE resultado = 'TP')::DOUBLE AS tp,
        COUNT(*) FILTER (WHERE resultado = 'FP')::DOUBLE AS fp,
        COUNT(*) FILTER (WHERE resultado = 'FN')::DOUBLE AS fn,
        COUNT(*) FILTER (WHERE resultado = 'TN')::DOUBLE AS tn
    FROM governance.verificacao_setembro_v24_final
)
SELECT 'RECALL_SENSIBILIDADE_BRUTO' AS metrica,
       ROUND(100.0 * tp / NULLIF(tp + fn, 0), 3) AS percentual
FROM m
UNION ALL
SELECT 'ESPECIFICIDADE_BRUTA',
       ROUND(100.0 * tn / NULLIF(tn + fp, 0), 3)
FROM m
UNION ALL
SELECT 'ACURACIA_BRUTA',
       ROUND(100.0 * (tp + tn) / NULLIF(tp + fp + fn + tn, 0), 3)
FROM m;

SELECT
    COUNT(*) AS total_amostra,
    COUNT(*) FILTER (WHERE classe_algoritmo IS NULL) AS sem_correspondencia,
    COUNT(*) FILTER (WHERE resultado = 'INCONCLUSIVO') AS inconclusivos,
    COUNT(*) FILTER (WHERE resultado IN ('TP','FP','FN','TN')) AS avaliaveis
FROM governance.verificacao_setembro_v24_final;

SELECT * FROM governance.matriz_confusao_verificacao_set_v24 ORDER BY resultado;
SELECT * FROM governance.metricas_principais_verificacao_set_v24 ORDER BY metrica;
SELECT * FROM governance.metricas_descritivas_verificacao_set_v24 ORDER BY metrica;

-- Esperado:
-- TP=132; FP=16; FN=26; TN=119; INCONCLUSIVO=7.
-- Precisao=89,189% (IC95% Wilson 83,160-93,235).
-- NPV=82,069% (IC95% Wilson 75,023-87,459).
-- Recall bruto=83,544%; especificidade bruta=88,148%;
-- acuracia bruta=85,666%.

CHECKPOINT;
