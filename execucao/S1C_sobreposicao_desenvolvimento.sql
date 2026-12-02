-- ============================================================
-- S1C_sobreposicao_desenvolvimento.sql  (executar depois do S1)
-- Identificadores da amostra de setembro que tambem integram amostras usadas no
-- desenvolvimento das regras DEMO (tabelas validacao_demo_*, validacao_v23_*,
-- validacao_v24_* e falsos_negativos_* do banco de trabalho, levantadas em 28/11/2026).
-- ============================================================
CREATE OR REPLACE TABLE governance.sobreposicao_desenvolvimento_v24 AS
SELECT * FROM (VALUES
 ('46206'), ('59058'), ('95535'), ('110861'), ('123791'), ('126175'), ('127250'),
 ('140934'), ('179619'), ('221434'), ('295119'), ('351177'), ('450070')
) AS t(id);

-- esperado: 13 identificadores, todos presentes na amostra
SELECT count(*) AS ids, count(v.id) AS presentes_na_amostra
FROM governance.sobreposicao_desenvolvimento_v24 s
LEFT JOIN governance.verificacao_setembro_v24_final v USING (id);

-- metricas sem esses casos; esperado: TP=126, FP=15, FN=26, TN=113
WITH m AS (
  SELECT count(*) FILTER (WHERE resultado = 'TP') AS tp, count(*) FILTER (WHERE resultado = 'FP') AS fp,
         count(*) FILTER (WHERE resultado = 'FN') AS fn, count(*) FILTER (WHERE resultado = 'TN') AS tn,
         count(*) FILTER (WHERE resultado = 'INCONCLUSIVO') AS inconclusivos
  FROM governance.verificacao_setembro_v24_final
  WHERE id NOT IN (SELECT id FROM governance.sobreposicao_desenvolvimento_v24)
)
SELECT *, round(100.0 * tp / (tp + fp), 3) AS precisao_pct, round(100.0 * tn / (tn + fn), 3) AS npv_pct FROM m;
