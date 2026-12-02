-- =============================================================================
-- 06_views.sql  (opcional)
-- Views prontas para consulta/BI.
--   psql -h localhost -U comprasnet_app -d comprasnet -f sistema/06_views.sql
-- =============================================================================
\set ON_ERROR_STOP on
SET search_path TO comprasnet;

-- Contratos em vigor, com as colunas mais usadas -----------------------------------
CREATE OR REPLACE VIEW vw_contratos_ativos AS
SELECT c.id, c.numero, c.orgao_codigo, c.orgao_nome, c.unidade_codigo, c.unidade_nome_resumido,
       c.fornecedor_cnpj_cpf, c.fornecedor_nome, c.tipo, c.categoria, c.modalidade, c.objeto,
       c.data_assinatura, c.vigencia_inicio, c.vigencia_fim,
       c.valor_inicial, c.valor_global, c.valor_acumulado
  FROM contratos c
 WHERE c.situacao = 'Ativo';

-- Resumo por orgao ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_resumo_por_orgao AS
SELECT orgao_codigo, orgao_nome,
       count(*)                                        AS qtd_contratos,
       count(*) FILTER (WHERE situacao = 'Ativo')      AS qtd_ativos,
       sum(valor_global)                               AS valor_global_total,
       sum(valor_global) FILTER (WHERE situacao = 'Ativo') AS valor_global_ativos
  FROM contratos
 GROUP BY orgao_codigo, orgao_nome;

-- Resumo por fornecedor ----------------------------------------------------------------
CREATE OR REPLACE VIEW vw_resumo_por_fornecedor AS
SELECT fornecedor_cnpj_cpf, max(fornecedor_nome) AS fornecedor_nome,
       count(*)                                    AS qtd_contratos,
       count(DISTINCT orgao_codigo)                AS qtd_orgaos,
       sum(valor_global)                           AS valor_global_total
  FROM contratos
 GROUP BY fornecedor_cnpj_cpf;

-- Contratos com vigencia terminando nos proximos 90 dias -------------------------------
CREATE OR REPLACE VIEW vw_contratos_a_vencer_90d AS
SELECT id, numero, orgao_nome, unidade_nome_resumido, fornecedor_nome, objeto, vigencia_fim,
       (vigencia_fim - CURRENT_DATE) AS dias_restantes, valor_global
  FROM contratos
 WHERE situacao = 'Ativo'
   AND vigencia_fim BETWEEN CURRENT_DATE AND CURRENT_DATE + 90
 ORDER BY vigencia_fim;

-- Total faturado por contrato ------------------------------------------------------------
CREATE OR REPLACE VIEW vw_faturamento_por_contrato AS
SELECT f.contrato_id, count(*) AS qtd_faturas,
       sum(f.valor) AS valor_faturado, sum(f.glosa) AS glosa_total, sum(f.valorliquido) AS valor_liquido
  FROM faturas f
 WHERE f.nota_cancelada IS DISTINCT FROM 'Sim'
 GROUP BY f.contrato_id;

-- Empenhos de todas as fontes numa so view ----------------------------------------------
-- ATENCAO: cada fonte cobre um periodo diferente:
--   empenhos        = exercicio 2026 (corrente)
--   empenhos_dwtg   = 2024 (e o que casa com a maioria de contratos_empenhos)
--   restos_a_pagar  = empenhos inscritos em RP
-- Por isso use esta view (coluna 'origem') ao ligar contratos_empenhos com os valores do empenho.
CREATE OR REPLACE VIEW vw_empenhos_unificados AS
SELECT 'empenhos'::text AS origem, id_documento_empenho, data_emissao, cpf_cnpj_credor, credor,
       valor_empenhado, valor_liquidado, valor_pago
  FROM empenhos
UNION ALL
SELECT 'restos_a_pagar', id_documento_empenho, data_emissao, cpf_cnpj_credor, credor,
       valor_empenhado, valor_liquidado, valor_pago
  FROM restos_a_pagar
UNION ALL
SELECT 'empenhos_dwtg', id_documento_empenho, data_emissao_empenho, cpf_cnpj_credor, nome_credor,
       valor_empenhado, valor_liquidado, valor_pago
  FROM empenhos_dwtg;

GRANT SELECT ON ALL TABLES IN SCHEMA comprasnet TO comprasnet_leitura;
\echo '--- OK: views criadas ---'
