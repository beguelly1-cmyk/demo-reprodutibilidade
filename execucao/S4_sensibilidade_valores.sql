-- ============================================================
-- S4_sensibilidade_valores.sql  (executar depois do S2)
-- Sensibilidade das series financeiras a erros de registro no valor_inicial.
-- Categorias em revisao_valores_v24.csv (consulta a registros publicos em 28/11/2026;
-- revisao assistida por IA, a ser conferida pelos autores):
--   A = documento do contrato mostra outro valor
--   B = historico oficial permite derivar o valor (relacao aritmetica ou retificacao)
--   C = incompativel, valor correto nao determinado
--   D = revisado, sem correcao
-- Cenarios: S0 como registrado | S1 corrige A e B | S2 corrige A e B e exclui C
-- A triagem nao e exaustiva: ver README.
-- ============================================================
CREATE OR REPLACE TABLE governance.revisao_valores_v24 AS
SELECT id, categoria, TRY_CAST(valor_registrado AS DECIMAL(38,2)) AS valor_registrado,
       TRY_CAST(NULLIF(valor_documentado, '') AS DECIMAL(38,2)) AS valor_documentado
FROM read_csv('revisao_valores_v24.csv', header = true, all_varchar = true);

-- conferencia: toda linha deve casar com o snapshot (esperado: 0 divergencias)
SELECT count(*) AS linhas_revisao,
       count(*) FILTER (WHERE p.id IS NULL OR p.valor_inicial_num <> r.valor_registrado) AS divergencias
FROM governance.revisao_valores_v24 r
LEFT JOIN governance.demo_v24_financeiro_preparado p USING (id);

CREATE OR REPLACE TABLE governance.valores_cenarios_v24 AS
WITH b AS (
  SELECT p.id, p.ano_assinatura AS ano, p.duracao_dias, p.fator_correcao_ipca AS f,
         p.valor_inicial_num AS v0, r.categoria,
         CASE WHEN r.categoria IN ('A', 'B') THEN r.valor_documentado ELSE p.valor_inicial_num END AS v1
  FROM governance.demo_v24_financeiro_preparado p
  LEFT JOIN governance.revisao_valores_v24 r USING (id)
  WHERE p.ano_assinatura BETWEEN 2021 AND 2026 AND p.data_assinatura_date <= DATE '2026-08-31'
)
SELECT 'S0' AS cenario, id, ano, duracao_dias, v0 * f AS valor_real FROM b WHERE v0 > 0
UNION ALL SELECT 'S1', id, ano, duracao_dias, v1 * f FROM b WHERE v1 > 0
UNION ALL SELECT 'S2', id, ano, duracao_dias, v1 * f FROM b WHERE v1 > 0 AND categoria IS DISTINCT FROM 'C';

CREATE OR REPLACE TABLE governance.resumo_cenarios_v24 AS
WITH o AS (
  SELECT *, row_number() OVER (PARTITION BY cenario, ano ORDER BY valor_real DESC, id) AS rn
  FROM governance.valores_cenarios_v24
)
SELECT cenario, ano,
  count(*) AS contratos_com_valor,
  round(sum(valor_real) / 1e9, 3) AS total_real_bi,
  round(median(valor_real), 2) AS mediana_real,
  round(100.0 * sum(valor_real) FILTER (WHERE rn <= 10) / sum(valor_real), 1) AS top10_pct,
  round(sum(valor_real * 365.25 / duracao_dias) FILTER (WHERE duracao_dias > 0) / 1e9, 3) AS equivalente_anual_bi
FROM o GROUP BY cenario, ano ORDER BY cenario, ano;

SELECT * FROM governance.resumo_cenarios_v24 ORDER BY cenario, ano;
