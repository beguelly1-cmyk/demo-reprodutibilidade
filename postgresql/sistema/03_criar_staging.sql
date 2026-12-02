-- =============================================================================
-- 03_criar_staging.sql
-- Cria as funcoes auxiliares de conversao e as tabelas de "staging".
-- Staging = copia fiel do CSV, TODAS as colunas como TEXT. O \copy joga o CSV
-- aqui sem tentar converter nada; a conversao de tipos acontece depois, em SQL
-- (04_carga_csv.sql). Assim uma linha "estranha" nao derruba o COPY inteiro.
--   psql -h localhost -U comprasnet_app -d comprasnet -f sistema/03_criar_staging.sql
-- =============================================================================
\set ON_ERROR_STOP on
SET client_min_messages TO warning;   -- silencia avisos "table does not exist, skipping"

-- Funcoes de conversao (texto vazio vira NULL) ---------------------------------
CREATE OR REPLACE FUNCTION staging.f_txt(t text) RETURNS text
  LANGUAGE sql IMMUTABLE AS $$ SELECT NULLIF(btrim(t), '') $$;

CREATE OR REPLACE FUNCTION staging.f_num(t text) RETURNS numeric
  LANGUAGE sql IMMUTABLE AS $$ SELECT NULLIF(btrim(t), '')::numeric $$;

CREATE OR REPLACE FUNCTION staging.f_int(t text) RETURNS bigint   -- aceita '12.0' (arredonda)
  LANGUAGE sql IMMUTABLE AS $$ SELECT NULLIF(btrim(t), '')::numeric::bigint $$;

-- '2025-01-24 00:00:00.0000000' ou '2025-01-24' -> date
CREATE OR REPLACE FUNCTION staging.f_data(t text) RETURNS date
  LANGUAGE sql IMMUTABLE AS $$ SELECT NULLIF(btrim(t), '')::timestamp::date $$;

-- '06/02/2024' -> date
CREATE OR REPLACE FUNCTION staging.f_data_br(t text) RETURNS date
  LANGUAGE sql IMMUTABLE AS $$ SELECT to_date(NULLIF(btrim(t), ''), 'DD/MM/YYYY') $$;


-- "{'date': '2026-03-11 16:12:06.000000', 'timezone_type': 3, ...}" -> timestamp
CREATE OR REPLACE FUNCTION staging.f_ts_py(t text) RETURNS timestamp
  LANGUAGE sql IMMUTABLE AS
  $$ SELECT substring(t from '\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}(?:\.\d+)?')::timestamp $$;

-- '2024-03-26T12:48:00Z' -> timestamptz
CREATE OR REPLACE FUNCTION staging.f_tstz(t text) RETURNS timestamptz
  LANGUAGE sql IMMUTABLE AS $$ SELECT NULLIF(btrim(t), '')::timestamptz $$;

-- Tabelas de staging (recriadas a cada execucao) -------------------------------

DROP TABLE IF EXISTS staging.contratos;
CREATE TABLE staging.contratos (
    id TEXT,
    receita_despesa TEXT,
    numero TEXT,
    orgao_codigo TEXT,
    orgao_nome TEXT,
    unidade_codigo TEXT,
    esfera TEXT,
    poder TEXT,
    sisg TEXT,
    gestao TEXT,
    unidade_nome_resumido TEXT,
    unidade_nome TEXT,
    unidade_origem_codigo TEXT,
    unidade_origem_nome TEXT,
    fornecedor_tipo TEXT,
    fonecedor_cnpj_cpf_idgener TEXT,
    fornecedor_nome TEXT,
    codigo_tipo TEXT,
    tipo TEXT,
    categoria TEXT,
    processo TEXT,
    objeto TEXT,
    fundamento_legal TEXT,
    informacao_complementar TEXT,
    codigo_modalidade TEXT,
    modalidade TEXT,
    unidade_compra TEXT,
    licitacao_numero TEXT,
    data_assinatura TEXT,
    data_publicacao TEXT,
    vigencia_inicio TEXT,
    vigencia_fim TEXT,
    valor_inicial TEXT,
    valor_global TEXT,
    num_parcelas TEXT,
    valor_parcela TEXT,
    valor_acumulado TEXT,
    situacao TEXT
);

DROP TABLE IF EXISTS staging.historicos;
CREATE TABLE staging.historicos (
    id TEXT,
    contrato_id TEXT,
    receita_despesa TEXT,
    numero TEXT,
    observacao TEXT,
    ug TEXT,
    gestao TEXT,
    fornecedor TEXT,
    codigo_tipo TEXT,
    tipo TEXT,
    categoria TEXT,
    qualificacao_termo TEXT,
    processo TEXT,
    objeto TEXT,
    fundamento_legal_aditivo TEXT,
    informacao_complementar TEXT,
    modalidade TEXT,
    licitacao_numero TEXT,
    codigo_unidade_origem TEXT,
    nome_unidade_origem TEXT,
    data_assinatura TEXT,
    data_publicacao TEXT,
    data_proposta_comercial TEXT,
    vigencia_inicio TEXT,
    vigencia_fim TEXT,
    valor_inicial TEXT,
    valor_global TEXT,
    num_parcelas TEXT,
    valor_parcela TEXT,
    novo_valor_global TEXT,
    novo_num_parcelas TEXT,
    novo_valor_parcela TEXT,
    data_inicio_novo_valor TEXT,
    retroativo TEXT,
    retroativo_mesref_de TEXT,
    retroativo_anoref_de TEXT,
    retroativo_mesref_ate TEXT,
    retroativo_anoref_ate TEXT,
    retroativo_vencimento TEXT,
    retroativo_valor TEXT,
    situacao_contrato TEXT,
    situacao_termo TEXT,
    criado_em TEXT,
    alterado_em TEXT
);

DROP TABLE IF EXISTS staging.itens;
CREATE TABLE staging.itens (
    id TEXT,
    contrato_id TEXT,
    tipo_id TEXT,
    tipo_material TEXT,
    grupo_id TEXT,
    catmatseritem_id TEXT,
    descricao_complementar TEXT,
    quantidade TEXT,
    valorunitario TEXT,
    valortotal TEXT,
    numero_item_compra TEXT,
    data_inicio_item TEXT
);

DROP TABLE IF EXISTS staging.cronogramas;
CREATE TABLE staging.cronogramas (
    id TEXT,
    contrato_id TEXT,
    tipo TEXT,
    numero TEXT,
    receita_despesa TEXT,
    observacao TEXT,
    mesref TEXT,
    anoref TEXT,
    vencimento TEXT,
    retroativo TEXT,
    valor TEXT
);

DROP TABLE IF EXISTS staging.faturas;
CREATE TABLE staging.faturas (
    id TEXT,
    contrato_id TEXT,
    tipolistafatura_id TEXT,
    justificativafatura_id TEXT,
    numero TEXT,
    numero_serie TEXT,
    fornecedor_contrato TEXT,
    fornecedor_ic TEXT,
    contratante TEXT,
    emissao TEXT,
    prazo TEXT,
    vencimento TEXT,
    valor TEXT,
    juros TEXT,
    multa TEXT,
    glosa TEXT,
    valorliquido TEXT,
    base_calculo_inss TEXT,
    aliquota_inss TEXT,
    optante_cprb TEXT,
    optante_simples TEXT,
    valor_inss TEXT,
    data_liquidacao TEXT,
    nota_cancelada TEXT,
    processo TEXT,
    protocolo TEXT,
    ateste TEXT,
    repactuacao TEXT,
    infcomplementar TEXT,
    mesref TEXT,
    anoref TEXT,
    situacao TEXT
);

DROP TABLE IF EXISTS staging.garantias;
CREATE TABLE staging.garantias (
    id TEXT,
    contrato_id TEXT,
    tipo TEXT,
    valor TEXT,
    vencimento TEXT
);

DROP TABLE IF EXISTS staging.responsaveis;
CREATE TABLE staging.responsaveis (
    id TEXT,
    contrato_id TEXT,
    funcao_id TEXT,
    instalacao_id TEXT,
    portaria TEXT,
    situacao TEXT,
    data_inicio TEXT,
    data_fim TEXT
);

DROP TABLE IF EXISTS staging.prepostos;
CREATE TABLE staging.prepostos (
    id TEXT,
    contrato_id TEXT,
    doc_formalizacao TEXT,
    informacao_complementar TEXT,
    data_inicio TEXT,
    data_fim TEXT,
    situacao TEXT
);

DROP TABLE IF EXISTS staging.terceirizados;
CREATE TABLE staging.terceirizados (
    id TEXT,
    contrato_id TEXT,
    funcao_id TEXT,
    descricao_complementar TEXT,
    jornada TEXT,
    unidade TEXT,
    custo TEXT,
    escolaridade_id TEXT,
    data_inicio TEXT,
    data_fim TEXT,
    situacao TEXT,
    aux_transporte TEXT,
    vale_alimentacao TEXT,
    numero_contrato TEXT,
    unidade_gestora TEXT,
    unidade_gestora_nome TEXT,
    fornecedor_identificador TEXT
);

DROP TABLE IF EXISTS staging.despesas_acessorias;
CREATE TABLE staging.despesas_acessorias (
    id TEXT,
    contrato_id TEXT,
    tipo_id TEXT,
    recorrencia_id TEXT,
    descricao_complementar TEXT,
    vencimento TEXT,
    valor TEXT
);

DROP TABLE IF EXISTS staging.empenhos;
CREATE TABLE staging.empenhos (
    id TEXT,
    unidade TEXT,
    unidade_nome TEXT,
    gestao TEXT,
    numero_empenho TEXT,
    data_emissao TEXT,
    cpf_cnpj_credor TEXT,
    credor TEXT,
    fonte_recurso TEXT,
    ptres TEXT,
    modalidade_licitacao_siafi TEXT,
    naturezadespesa TEXT,
    naturezadespesa_descricao TEXT,
    planointerno TEXT,
    planointerno_descricao TEXT,
    valor_empenhado TEXT,
    valor_aliquidar TEXT,
    valor_liquidado TEXT,
    valor_pago TEXT,
    valor_rpinscrito TEXT,
    valor_rpaliquidar TEXT,
    valor_rpaliquidado TEXT,
    valor_rppago TEXT,
    informacao_complementar TEXT,
    sistema_origem TEXT,
    contrato_id TEXT,
    created_at TEXT,
    updated_at TEXT,
    id_cipi TEXT
);

DROP TABLE IF EXISTS staging.restos_a_pagar;
CREATE TABLE staging.restos_a_pagar (
    id TEXT,
    unidade TEXT,
    unidade_nome TEXT,
    gestao TEXT,
    numero_empenho TEXT,
    data_emissao TEXT,
    cpf_cnpj_credor TEXT,
    credor TEXT,
    fonte_recurso TEXT,
    ptres TEXT,
    modalidade_licitacao_siafi TEXT,
    naturezadespesa TEXT,
    naturezadespesa_descricao TEXT,
    planointerno TEXT,
    planointerno_descricao TEXT,
    valor_empenhado TEXT,
    valor_aliquidar TEXT,
    valor_liquidado TEXT,
    valor_pago TEXT,
    valor_rpinscrito TEXT,
    valor_rpaliquidar TEXT,
    valor_rpaliquidado TEXT,
    valor_rppago TEXT,
    informacao_complementar TEXT,
    sistema_origem TEXT,
    contrato_id TEXT,
    id_cipi TEXT,
    created_at TEXT,
    updated_at TEXT
);

DROP TABLE IF EXISTS staging.contratos_empenhos;
CREATE TABLE staging.contratos_empenhos (
    id_documento_empenho TEXT,
    contrato_id TEXT
);

DROP TABLE IF EXISTS staging.empenhos_dwtg;
CREATE TABLE staging.empenhos_dwtg (
    codigo_unidade TEXT,
    nome_unidade TEXT,
    gestao TEXT,
    id_documento_empenho TEXT,
    data_emissao_empenho TEXT,
    cpf_cnpj_credor TEXT,
    nome_credor TEXT,
    fonte_recurso TEXT,
    ptres TEXT,
    codigo_modalidade_licitacao_siafi TEXT,
    nome_modalidade_licitacao_siafi TEXT,
    codigo_natureza_despesa TEXT,
    nome_natureza_despesa TEXT,
    codigo_plano_interno TEXT,
    nome_plano_interno TEXT,
    informacao_complementar TEXT,
    sistema_origem TEXT,
    valor_empenhado TEXT,
    valor_aliquidar TEXT,
    valor_liquidado TEXT,
    valor_pago TEXT
);
