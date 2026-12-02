-- ============================================================
-- S4B_cenarios_ABC.sql  (executar depois do S2; usa revisao_valores_v24.csv)
-- Sensibilidade aos 16 valores corrigidos:
--   A = valores originais, sem correcoes
--   B = somente as 9 correcoes com trecho em documento (categoria A do CSV)
--   C = as 16 correcoes adotadas no artigo (categorias A e B do CSV)
-- Pode ser executado no banco principal ou no banco da variante de deduplicacao
-- (S0_sensibilidade_dedup_ASC), para testar as conclusoes nas duas regras.
-- ============================================================
CREATE OR REPLACE TABLE governance.correcoes_abc_v24 AS
SELECT id, categoria AS nivel,
       TRY_CAST(valor_registrado AS DECIMAL(38,2)) AS valor_registrado,
       TRY_CAST(valor_documentado AS DECIMAL(38,2)) AS valor_documentado
FROM read_csv('revisao_valores_v24.csv', header = true, all_varchar = true)
WHERE categoria IN ('A', 'B');

-- esperado: 9 correcoes documentais, 16 no total
SELECT count(*) FILTER (WHERE r.nivel = 'A') AS documentais, count(*) AS total,
       count(*) FILTER (WHERE p.valor_inicial_num <> r.valor_registrado) AS valor_difere_do_registrado_nesta_base
FROM governance.correcoes_abc_v24 r LEFT JOIN governance.demo_v24_financeiro_preparado p USING (id);

CREATE OR REPLACE TABLE governance.valores_abc_v24 AS
WITH b AS (
  SELECT p.id, p.ano_assinatura AS ano, p.duracao_dias, p.fator_correcao_ipca AS f,
         p.valor_inicial_num AS v0, r.nivel, r.valor_documentado AS vd
  FROM governance.demo_v24_financeiro_preparado p
  LEFT JOIN governance.correcoes_abc_v24 r USING (id)
  WHERE p.ano_assinatura BETWEEN 2021 AND 2026 AND p.data_assinatura_date <= DATE '2026-08-31'
)
SELECT 'A' AS cenario, id, ano, duracao_dias, v0 * f AS valor_real FROM b WHERE v0 > 0
UNION ALL SELECT 'B', id, ano, duracao_dias, CASE WHEN nivel = 'A' THEN vd ELSE v0 END * f FROM b WHERE v0 > 0
UNION ALL SELECT 'C', id, ano, duracao_dias, COALESCE(vd, v0) * f FROM b WHERE v0 > 0;

CREATE OR REPLACE TABLE governance.resumo_abc_v24 AS
WITH o AS (
  SELECT *, row_number() OVER (PARTITION BY cenario, ano ORDER BY valor_real DESC, id) AS rn
  FROM governance.valores_abc_v24
)
SELECT cenario, ano, count(*) AS contratos_com_valor,
  round(sum(valor_real) / 1e9, 3) AS total_real_bi,
  round(median(valor_real), 2) AS mediana_real,
  round(100.0 * sum(valor_real) FILTER (WHERE rn <= 10) / sum(valor_real), 1) AS top10_pct,
  round(sum(valor_real * 365.25 / duracao_dias) FILTER (WHERE duracao_dias > 0) / 1e9, 3) AS equivalente_anual_bi
FROM o GROUP BY cenario, ano ORDER BY cenario, ano;

CREATE OR REPLACE TABLE governance.acumulado_abc_v24 AS
WITH t AS (SELECT cenario, ano, sum(valor_real) AS v, sum(valor_real * 365.25 / duracao_dias) FILTER (WHERE duracao_dias > 0) AS e
           FROM governance.valores_abc_v24 GROUP BY cenario, ano)
SELECT cenario,
  round(sum(v) / 1e9, 3) AS acumulado_2021_2026_bi,
  round(sum(v) FILTER (WHERE ano <= 2025) / 1e9, 3) AS acumulado_2021_2025_bi,
  round(100 * (max(v) FILTER (WHERE ano = 2024) / max(v) FILTER (WHERE ano = 2021) - 1), 1) AS variacao_2021_2024_pct,
  round(100 * (max(v) FILTER (WHERE ano = 2025) / max(v) FILTER (WHERE ano = 2024) - 1), 1) AS variacao_2024_2025_pct,
  arg_max(ano, v) AS ano_maior_total,
  arg_max(ano, e) AS ano_maior_equivalente_anual,
  (max(v) FILTER (WHERE ano = 2022) > max(v) FILTER (WHERE ano = 2021)
   AND max(v) FILTER (WHERE ano = 2023) > max(v) FILTER (WHERE ano = 2022)
   AND max(v) FILTER (WHERE ano = 2024) > max(v) FILTER (WHERE ano = 2023)) AS alta_continua_2021_2024
FROM t GROUP BY cenario ORDER BY cenario;

SELECT * FROM governance.resumo_abc_v24 ORDER BY cenario, ano;
SELECT * FROM governance.acumulado_abc_v24 ORDER BY cenario;
SELECT cenario, arg_max(ano, top10_pct) AS ano_maior_top10, min(top10_pct) AS top10_min, max(top10_pct) AS top10_max
FROM governance.resumo_abc_v24 GROUP BY cenario ORDER BY cenario;
