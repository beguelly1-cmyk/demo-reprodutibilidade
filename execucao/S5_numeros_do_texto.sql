-- ============================================================
-- S5_numeros_do_texto.sql  (executar depois do S0, S1 e S2)
-- Numeros citados no artigo que nao saem diretamente dos scripts anteriores.
-- ============================================================
CREATE OR REPLACE TABLE governance.numeros_do_texto_v24 AS
WITH d AS (
  SELECT id FROM governance.base_artigo_v24_congelada WHERE demo_v24_final
),
sem_data AS (
  SELECT id FROM governance.demo_v24_financeiro_preparado WHERE data_assinatura_date IS NULL
),
serie AS (
  SELECT * FROM governance.demo_v24_financeiro_preparado
  WHERE ano_assinatura BETWEEN 2021 AND 2026 AND data_assinatura_date <= DATE '2026-08-31'
)
SELECT 'linhas_sem_id' AS item, count(*)::VARCHAR AS valor FROM raw.contratos WHERE NULLIF(TRIM(id), '') IS NULL
UNION ALL SELECT 'ids_distintos_antes_da_deduplicacao', count(DISTINCT id)::VARCHAR FROM raw.contratos WHERE NULLIF(TRIM(id), '') IS NOT NULL
UNION ALL SELECT 'registros_depois_da_deduplicacao', count(*)::VARCHAR FROM governance.contratos_deduplicados_deterministico
UNION ALL SELECT 'demo_sem_data', count(*)::VARCHAR FROM sem_data
UNION ALL SELECT 'demo_sem_data_com_data_valida_em_outro_arquivo', count(DISTINCT r.id)::VARCHAR
  FROM raw.contratos r JOIN sem_data s ON r.id = s.id WHERE TRY_CAST(r.data_assinatura AS TIMESTAMP) IS NOT NULL
UNION ALL SELECT 'demo_assinados_30032023_a_09072026', count(*)::VARCHAR FROM governance.demo_v24_financeiro_preparado
  WHERE data_assinatura_date BETWEEN DATE '2023-03-30' AND DATE '2026-07-09'
UNION ALL SELECT 'demo_assinados_18062025_a_09072026', count(*)::VARCHAR FROM governance.demo_v24_financeiro_preparado
  WHERE data_assinatura_date BETWEEN DATE '2025-06-18' AND DATE '2026-07-09'
UNION ALL SELECT 'triagem_valores_a_partir_de_10_milhoes', count(*)::VARCHAR FROM serie WHERE valor_inicial_real_ago2026 >= 10e6
UNION ALL SELECT 'triagem_valores_total_consultado', count(*)::VARCHAR FROM serie
  WHERE valor_inicial_real_ago2026 >= 10e6
     OR (valor_inicial_real_ago2026 >= 1e6 AND valor_global_num > 0 AND valor_inicial_num > 5 * valor_global_num)
UNION ALL SELECT 'valor_global_2022_dois_maiores_pct_do_total', round(100 * sum(v) FILTER (WHERE rn <= 2) / sum(v), 1)::VARCHAR
  FROM (SELECT valor_global_real_ago2026 AS v, row_number() OVER (ORDER BY valor_global_real_ago2026 DESC) AS rn FROM serie
        WHERE ano_assinatura = 2022 AND valor_inicial_real_ago2026 > 0 AND valor_global_real_ago2026 > 0);

SELECT * FROM governance.numeros_do_texto_v24 ORDER BY item;
