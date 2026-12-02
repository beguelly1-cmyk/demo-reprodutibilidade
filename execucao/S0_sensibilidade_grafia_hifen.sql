-- VARIANTE DE SENSIBILIDADE: remove acentos, troca hifen por espaco e colapsa espacos antes das regras DEMO.
-- Executar em banco separado, depois do S00, no lugar do S0.
-- S0_pipeline_reprodutivel_v24_congelado.sql
-- Base congelada em 25/09/2026
-- Reproduz, a partir de raw.contratos já carregada:
-- 980.614 -> 712.582 -> 712.011 -> 16.899 DEMO V24

CREATE SCHEMA IF NOT EXISTS governance;

CREATE OR REPLACE TABLE governance.manifesto_fontes_v24 AS
SELECT
    source_year,
    source_file,
    source_url,
    COUNT(*) AS linhas_brutas,
    MIN(loaded_at) AS data_carga
FROM raw.contratos
WHERE source_year BETWEEN 2021 AND 2026
GROUP BY source_year, source_file, source_url
ORDER BY source_year, source_file;

CREATE OR REPLACE VIEW governance.contratos_deduplicados_deterministico AS
WITH preparados AS (
    SELECT
        *,
        (
            CASE WHEN NULLIF(TRIM(numero), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(processo), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(orgao_nome), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(unidade_codigo), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(fornecedor_nome), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(data_assinatura), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(valor_inicial), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(valor_global), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(valor_acumulado), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(situacao), '') IS NOT NULL THEN 1 ELSE 0 END +
            CASE WHEN NULLIF(TRIM(objeto), '') IS NOT NULL THEN 1 ELSE 0 END
        ) AS completude
    FROM raw.contratos
    WHERE NULLIF(TRIM(id), '') IS NOT NULL
),
ranqueados AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY id
            ORDER BY
                source_year DESC,
                loaded_at DESC,
                completude DESC,
                LENGTH(COALESCE(objeto, '')) DESC,
                MD5(
                    CONCAT_WS(
                        '|',
                        COALESCE(numero, ''),
                        COALESCE(processo, ''),
                        COALESCE(objeto, ''),
                        COALESCE(data_assinatura, ''),
                        COALESCE(valor_inicial, ''),
                        COALESCE(valor_global, ''),
                        COALESCE(situacao, '')
                    )
                )
        ) AS rn
    FROM preparados
)
SELECT * EXCLUDE (completude, rn)
FROM ranqueados
WHERE rn = 1;

CREATE OR REPLACE VIEW governance.base_qualidade_corrigida AS
WITH ultimo_objeto_valido AS (
    SELECT
        id,
        objeto AS objeto_recuperado
    FROM raw.contratos
    WHERE regexp_full_match(TRIM(id), '[0-9]+')
      AND NULLIF(TRIM(objeto), '') IS NOT NULL
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY id
        ORDER BY
            source_year DESC,
            loaded_at DESC,
            LENGTH(objeto) DESC,
            MD5(
                CONCAT_WS(
                    '|',
                    COALESCE(numero, ''),
                    COALESCE(processo, ''),
                    COALESCE(objeto, '')
                )
            )
    ) = 1
)
SELECT
    d.*,
    COALESCE(NULLIF(TRIM(d.objeto), ''), u.objeto_recuperado) AS objeto_analitico,
    CASE
        WHEN NULLIF(TRIM(d.objeto), '') IS NOT NULL THEN 'CANONICO'
        WHEN u.objeto_recuperado IS NOT NULL THEN 'SNAPSHOT_ANTERIOR'
    END AS origem_objeto
FROM governance.contratos_deduplicados_deterministico d
LEFT JOIN ultimo_objeto_valido u
  ON d.id = u.id
WHERE regexp_full_match(TRIM(d.id), '[0-9]+')
  AND COALESCE(
        NULLIF(TRIM(d.objeto), ''),
        NULLIF(TRIM(u.objeto_recuperado), '')
      ) IS NOT NULL;


-- ------------------------------------------------------------
-- CORREÇÃO DE QUALIDADE DOCUMENTADA
-- ------------------------------------------------------------
-- Estes 16 contratos foram classificados como DEMO na camada original
-- governance.classificacao_v24_qualidade_corrigida.
-- Teste de reprodutibilidade confirmou que essa camada possui exatamente
-- o mesmo conjunto de 16.899 DEMO da base congelada usada no artigo.
-- A correção abaixo torna explícita essa adjudicação/controle de qualidade.
CREATE OR REPLACE TABLE governance.correcoes_qualidade_v24 AS
SELECT *
FROM (VALUES
    ('123666', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('136309', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('144265', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('151694', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('153146', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('222305', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('24206', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('294417', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('294511', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('294518', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('30103', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('39919', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('57407', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('58162', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('6302', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA'),
    ('9443', 'CLASSIFICACAO_V24_QUALIDADE_CORRIGIDA')
) AS t(id, origem_correcao);

CREATE OR REPLACE TABLE governance.base_artigo_v24_congelada AS
WITH v22_base AS (
    SELECT
        b.*,
        regexp_replace(replace(LOWER(strip_accents(COALESCE(objeto_analitico, ''))), '-', ' '), '\s+', ' ', 'g') AS txt
    FROM governance.base_qualidade_corrigida b
),
v22 AS (
    SELECT
        *,
        CASE
            WHEN (
                   txt LIKE '%alocação e sem alocação de mão de obra%'
                OR txt LIKE '%alocacao e sem alocacao de mao de obra%'
            ) THEN TRUE
            WHEN (
                   txt LIKE '%sem dedicação exclusiva%'
                OR txt LIKE '%sem dedicacao exclusiva%'
                OR txt LIKE '%sem locação de mão de obra%'
                OR txt LIKE '%sem locacao de mao de obra%'
                OR txt LIKE '%sem alocação de mão de obra%'
                OR txt LIKE '%sem alocacao de mao de obra%'
                OR txt LIKE '%sem prestação de mão de obra exclusiva%'
                OR txt LIKE '%sem prestacao de mao de obra exclusiva%'
                OR txt LIKE '%sem mão de obra exclusiva%'
                OR txt LIKE '%sem mao de obra exclusiva%'
                OR txt LIKE '%fornecimento de mão de obra sem dedicação exclusiva%'
                OR txt LIKE '%fornecimento de mao de obra sem dedicacao exclusiva%'
            ) THEN FALSE
            WHEN (
                   txt LIKE '%dedicação exclusiva%'
                OR txt LIKE '%dedicacao exclusiva%'
            ) THEN TRUE
            WHEN (
                   txt LIKE '%alocação de mão de obra%'
                OR txt LIKE '%alocacao de mao de obra%'
                OR txt LIKE '%locação de mão de obra%'
                OR txt LIKE '%locacao de mao de obra%'
                OR txt LIKE '%disponibilização de mão de obra%'
                OR txt LIKE '%disponibilizacao de mao de obra%'
                OR txt LIKE '%fornecimento de mão de obra%'
                OR txt LIKE '%fornecimento de mao de obra%'
                OR txt LIKE '%emprego de mão de obra%'
                OR txt LIKE '%emprego de mao de obra%'
                OR txt LIKE '%mão de obra exclusiva%'
                OR txt LIKE '%mao de obra exclusiva%'
                OR txt LIKE '%mão de obra dedicada%'
                OR txt LIKE '%mao de obra dedicada%'
                OR txt LIKE '%toda mão de obra%'
                OR txt LIKE '%toda mao de obra%'
                OR txt LIKE '%mão de obra especializada%'
                OR txt LIKE '%mao de obra especializada%'
                OR txt LIKE '%mão de obra residente%'
                OR txt LIKE '%mao de obra residente%'
            ) THEN TRUE
            WHEN (
                   txt LIKE '%alocação de pessoal%'
                OR txt LIKE '%alocacao de pessoal%'
                OR txt LIKE '%disponibilização de pessoal%'
                OR txt LIKE '%disponibilizacao de pessoal%'
                OR txt LIKE '%fornecimento de pessoal%'
            ) THEN TRUE
            ELSE FALSE
        END AS demo_v22
    FROM v22_base
),
v23_norm AS (
    SELECT
        *,
        LOWER(strip_accents(COALESCE(txt, ''))) AS txt_norm
    FROM v22
),
v23 AS (
    SELECT
        *,
        CASE
            WHEN txt_norm LIKE '%sem fornecimento de mao de obra%' THEN FALSE
            WHEN txt_norm LIKE '%fornecimento de mao de obra sem exclusividade%' THEN FALSE
            WHEN txt_norm LIKE '%sem dedicacao de mao de obra exclusiva%' THEN FALSE
            WHEN txt_norm LIKE '%sem dedicacao exclusiva de mao de obra%' THEN FALSE
            WHEN txt_norm LIKE '%nao compreende locacao de mao de obra%' THEN FALSE
            WHEN txt_norm LIKE '%nao compreende a locacao de mao de obra%' THEN FALSE
            WHEN txt_norm LIKE '%sem locacao de mao de obra%' THEN FALSE
            WHEN txt_norm LIKE '%sem alocacao de mao de obra%' THEN FALSE
            ELSE demo_v22
        END AS demo_v23
    FROM v23_norm
),
v24 AS (
    SELECT
        *,
        CASE
            WHEN regexp_matches(txt_norm, 'sem[[:space:]]*(regime de )?dedicacao( e)? exclusiva')
              OR regexp_matches(txt_norm, 'sem[[:space:]]*dedicacao de mao de obra exclusiva')
              OR regexp_matches(txt_norm, 'sem[[:space:]]*disponibilizacao de mao de obra')
              OR txt_norm LIKE '%sem regime de mao de obra exclusiva%'
              OR regexp_matches(txt_norm, 'sem( o)? fornecimento de mao de obra exclusiva')
            THEN FALSE
            ELSE demo_v23
        END AS demo_v24
    FROM v23
),
v24_final_pre AS (
    SELECT
        *,
        CASE
            WHEN txt_norm LIKE '%sem disponibilizacao de mao de obra%'
             AND txt_norm LIKE '%disponibilizacao de mao de obra exclusiva%'
            THEN demo_v23
            WHEN txt_norm LIKE '%dedicacao nao exclusiva%'
            THEN demo_v23
            ELSE demo_v24
        END AS demo_v24_final_pre
    FROM v24
)
SELECT
    p.* EXCLUDE (demo_v22, demo_v23, demo_v24, demo_v24_final_pre),

    CASE
        WHEN q.id IS NOT NULL THEN TRUE
        ELSE p.demo_v22
    END AS demo_v22,

    CASE
        WHEN q.id IS NOT NULL THEN TRUE
        ELSE p.demo_v23
    END AS demo_v23,

    CASE
        WHEN q.id IS NOT NULL THEN TRUE
        ELSE p.demo_v24
    END AS demo_v24,

    CASE
        WHEN q.id IS NOT NULL THEN TRUE
        ELSE p.demo_v24_final_pre
    END AS demo_v24_final,

    CASE
        WHEN q.id IS NOT NULL THEN q.origem_correcao
        ELSE NULL
    END AS origem_correcao_classificacao

FROM v24_final_pre p
LEFT JOIN governance.correcoes_qualidade_v24 q
  ON CAST(p.id AS VARCHAR) = q.id;

CREATE OR REPLACE TABLE governance.indicadores_textuais_demo_v24_final AS
WITH base AS (
    SELECT
        *,
        LOWER(
            strip_accents(
                CONCAT_WS(
                    ' | ',
                    COALESCE(objeto_analitico, ''),
                    COALESCE(informacao_complementar, ''),
                    COALESCE(fundamento_legal, '')
                )
            )
        ) AS texto_analitico
    FROM governance.base_artigo_v24_congelada
    WHERE demo_v24_final = TRUE
)
SELECT
    *,
    (
        regexp_matches(
            texto_analitico,
            '(^|[^a-z0-9])(cfa|cra)([^a-z0-9]|$)'
        )
        OR texto_analitico LIKE '%conselho federal de administracao%'
        OR texto_analitico LIKE '%conselho regional de administracao%'
    ) AS mencao_cfa_cra,
    (
        regexp_matches(
            texto_analitico,
            '(reserva de vagas|vagas reservad[ao]s|percentual minimo|percentual minima|cota racial|cota social|acao afirmativa|acoes afirmativas).{0,150}(mulher|mulheres|pcd|pessoa com deficiencia|pessoas com deficiencia|preto|pretos|pardo|pardos|indigena|indigenas|quilombola|quilombolas)'
        )
        OR
        regexp_matches(
            texto_analitico,
            '(mulher|mulheres|pcd|pessoa com deficiencia|pessoas com deficiencia|preto|pretos|pardo|pardos|indigena|indigenas|quilombola|quilombolas).{0,150}(reserva de vagas|vagas reservad[ao]s|percentual minimo|percentual minima|cota racial|cota social|acao afirmativa|acoes afirmativas)'
        )
    ) AS candidato_acao_afirmativa
FROM base;

CREATE OR REPLACE TABLE governance.acoes_afirmativas_confirmadas_v24 AS
SELECT *
FROM governance.indicadores_textuais_demo_v24_final
WHERE CAST(id AS VARCHAR) IN ('237716', '482080', '904004', '926705');

CREATE OR REPLACE TABLE governance.log_pipeline_final_v24 AS
WITH c AS (
    SELECT
        (SELECT COUNT(*) FROM raw.contratos) AS linhas_brutas,
        (SELECT COUNT(*) FROM raw.contratos
         WHERE NULLIF(TRIM(id), '') IS NULL) AS registros_sem_id,
        (SELECT COUNT(*) FROM raw.contratos
         WHERE NULLIF(TRIM(id), '') IS NOT NULL) AS linhas_com_id,
        (SELECT COUNT(*) FROM governance.contratos_deduplicados_deterministico) AS deduplicados,
        (SELECT COUNT(*) FROM governance.contratos_deduplicados_deterministico
         WHERE NOT regexp_full_match(TRIM(id), '[0-9]+')) AS id_nao_numerico,
        (SELECT COUNT(*) FROM governance.base_qualidade_corrigida
         WHERE origem_objeto = 'SNAPSHOT_ANTERIOR') AS objetos_recuperados,
        (SELECT COUNT(*) FROM governance.base_artigo_v24_congelada) AS universo_final,
        (SELECT COUNT(*) FROM governance.base_artigo_v24_congelada
         WHERE demo_v24_final = TRUE) AS demo_final,
        (SELECT COUNT(*) FROM governance.base_artigo_v24_congelada
         WHERE demo_v24_final = FALSE) AS nao_demo_final,
        (SELECT COUNT(*) FROM governance.correcoes_qualidade_v24) AS correcoes_qualidade
)
SELECT * FROM (
    SELECT 1 AS ordem, 'LINHAS_BRUTAS' AS etapa, linhas_brutas::BIGINT AS n FROM c
    UNION ALL SELECT 2, 'REGISTROS_SEM_ID', registros_sem_id::BIGINT FROM c
    UNION ALL SELECT 3, 'LINHAS_COM_ID_VALIDO', linhas_com_id::BIGINT FROM c
    UNION ALL SELECT 4, 'OCORRENCIAS_REPETIDAS_REMOVIDAS', (linhas_com_id - deduplicados)::BIGINT FROM c
    UNION ALL SELECT 5, 'CONTRATOS_DEDUPLICADOS', deduplicados::BIGINT FROM c
    UNION ALL SELECT 6, 'EXCLUSOES_ID_NAO_NUMERICO', id_nao_numerico::BIGINT FROM c
    UNION ALL SELECT 7, 'EXCLUSOES_SEM_OBJETO_EM_NENHUM_SNAPSHOT',
           (deduplicados - id_nao_numerico - universo_final)::BIGINT FROM c
    UNION ALL SELECT 8, 'OBJETOS_RECUPERADOS_SNAPSHOT_ANTERIOR', objetos_recuperados::BIGINT FROM c
    UNION ALL SELECT 9, 'UNIVERSO_FINAL_CONGELADO', universo_final::BIGINT FROM c
    UNION ALL SELECT 10, 'CONTRATOS_DEMO_V24', demo_final::BIGINT FROM c
    UNION ALL SELECT 11, 'CONTRATOS_NAO_DEMO_V24', nao_demo_final::BIGINT FROM c
    UNION ALL SELECT 12, 'CORRECOES_QUALIDADE_V24', correcoes_qualidade::BIGINT FROM c
) x
ORDER BY ordem;

SELECT * FROM governance.log_pipeline_final_v24 ORDER BY ordem;

SELECT
    COUNT(*) AS contratos_demo_final,
    COUNT(*) FILTER (WHERE mencao_cfa_cra) AS mencao_cfa_cra,
    COUNT(*) FILTER (WHERE candidato_acao_afirmativa) AS candidatos_acao_afirmativa
FROM governance.indicadores_textuais_demo_v24_final;

SELECT
    COUNT(*) AS acoes_afirmativas_confirmadas,
    ROUND(
        100.0 * COUNT(*) /
        (SELECT COUNT(*) FROM governance.base_artigo_v24_congelada WHERE demo_v24_final = TRUE),
        3
    ) AS percentual_demo
FROM governance.acoes_afirmativas_confirmadas_v24;


-- Verificações esperadas após a correção:
-- CONTRATOS_DEMO_V24 = 16899
-- CONTRATOS_NAO_DEMO_V24 = 695112
-- CORRECOES_QUALIDADE_V24 = 16
SELECT
    COUNT(*) FILTER (WHERE demo_v24_final = TRUE) AS contratos_demo_v24,
    COUNT(*) FILTER (WHERE demo_v24_final = FALSE) AS contratos_nao_demo_v24,
    COUNT(*) FILTER (WHERE origem_correcao_classificacao IS NOT NULL) AS correcoes_qualidade_aplicadas
FROM governance.base_artigo_v24_congelada;

CHECKPOINT;
