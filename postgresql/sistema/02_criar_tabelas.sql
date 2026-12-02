-- =============================================================================
-- 02_criar_tabelas.sql
-- Cria as tabelas finais (schema comprasnet), ja com tipos corretos.
-- Rode conectado ao banco 'comprasnet' como o usuario 'comprasnet_app':
--   psql -h localhost -U comprasnet_app -d comprasnet -f sistema/02_criar_tabelas.sql
-- E seguro rodar mais de uma vez (CREATE ... IF NOT EXISTS).
--
-- Os indices secundarios e as chaves estrangeiras so sao criados DEPOIS da
-- carga (05_indices_e_chaves.sql), porque carregar com indices e bem mais lento.
-- =============================================================================
\set ON_ERROR_STOP on
SET search_path TO comprasnet;


-- contratos (contratos) ------------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.contratos (
    id BIGINT,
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
    fornecedor_cnpj_cpf TEXT,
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
    data_assinatura DATE,
    data_publicacao DATE,
    vigencia_inicio DATE,
    vigencia_fim DATE,
    valor_inicial NUMERIC(20,2),
    valor_global NUMERIC(20,2),
    num_parcelas BIGINT,
    valor_parcela NUMERIC(20,2),
    valor_acumulado NUMERIC(20,2),
    situacao TEXT,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.contratos IS 'Contratos (e instrumentos equivalentes) do Comprasnet Contratos. Uma linha por contrato.';
COMMENT ON COLUMN comprasnet.contratos.fornecedor_cnpj_cpf IS 'No CSV de origem a coluna se chama fonecedor_cnpj_cpf_idgener (erro de digitacao na fonte)';

-- historicos (historicos) ----------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.historicos (
    id BIGINT,
    contrato_id BIGINT,
    receita_despesa TEXT,
    numero TEXT,
    observacao TEXT,
    ug TEXT,
    gestao TEXT,
    fornecedor_raw TEXT,
    fornecedor_tipo TEXT,
    fornecedor_cnpj_cpf TEXT,
    fornecedor_nome TEXT,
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
    data_assinatura DATE,
    data_publicacao DATE,
    data_proposta_comercial DATE,
    vigencia_inicio DATE,
    vigencia_fim DATE,
    valor_inicial NUMERIC(20,2),
    valor_global NUMERIC(20,2),
    num_parcelas BIGINT,
    valor_parcela NUMERIC(20,2),
    novo_valor_global NUMERIC(20,2),
    novo_num_parcelas BIGINT,
    novo_valor_parcela NUMERIC(20,2),
    data_inicio_novo_valor DATE,
    retroativo TEXT,
    retroativo_mesref_de SMALLINT,
    retroativo_anoref_de SMALLINT,
    retroativo_mesref_ate SMALLINT,
    retroativo_anoref_ate SMALLINT,
    retroativo_vencimento DATE,
    retroativo_valor NUMERIC(20,2),
    situacao_contrato TEXT,
    situacao_termo TEXT,
    criado_em TIMESTAMPTZ,
    alterado_em TIMESTAMPTZ,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.historicos IS 'Historico do contrato: cada termo aditivo, apostilamento, rescisao etc. Varias linhas por contrato.';
COMMENT ON COLUMN comprasnet.historicos.fornecedor_raw IS 'Texto original (dicionario Python) do fornecedor';

-- itens (itens) --------------------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.itens (
    id BIGINT,
    contrato_id BIGINT,
    tipo_id TEXT,
    tipo_material TEXT,
    grupo_id TEXT,
    catmatseritem_id TEXT,
    descricao_complementar TEXT,
    quantidade NUMERIC(24,6),
    valorunitario NUMERIC(24,6),
    valortotal NUMERIC(20,2),
    numero_item_compra TEXT,
    data_inicio_item TIMESTAMP,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.itens IS 'Itens (materiais/servicos CATMAT/CATSER) de cada contrato.';

-- cronogramas (cronogramas) --------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.cronogramas (
    id BIGINT,
    contrato_id BIGINT,
    tipo TEXT,
    numero TEXT,
    receita_despesa TEXT,
    observacao TEXT,
    mesref SMALLINT,
    anoref SMALLINT,
    vencimento DATE,
    retroativo TEXT,
    valor NUMERIC(20,2),
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.cronogramas IS 'Cronograma financeiro: parcelas previstas por mes/ano de referencia de cada contrato.';

-- faturas (faturas) ----------------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.faturas (
    id BIGINT,
    contrato_id BIGINT,
    tipolistafatura_id TEXT,
    justificativafatura_id TEXT,
    numero TEXT,
    numero_serie TEXT,
    fornecedor_contrato TEXT,
    fornecedor_ic TEXT,
    contratante TEXT,
    emissao DATE,
    prazo DATE,
    vencimento DATE,
    valor NUMERIC(20,2),
    juros NUMERIC(20,2),
    multa NUMERIC(20,2),
    glosa NUMERIC(20,2),
    valorliquido NUMERIC(20,2),
    base_calculo_inss NUMERIC(20,2),
    aliquota_inss NUMERIC(9,4),
    optante_cprb TEXT,
    optante_simples TEXT,
    valor_inss NUMERIC(20,2),
    data_liquidacao DATE,
    nota_cancelada TEXT,
    processo TEXT,
    protocolo DATE,
    ateste DATE,
    repactuacao TEXT,
    infcomplementar TEXT,
    mesref SMALLINT,
    anoref SMALLINT,
    situacao TEXT,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.faturas IS 'Faturas/notas fiscais apresentadas em cada contrato.';

-- garantias (garantias) ------------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.garantias (
    id BIGINT,
    contrato_id BIGINT,
    tipo TEXT,
    valor NUMERIC(20,2),
    vencimento DATE,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.garantias IS 'Garantias contratuais (seguro-garantia, caucao, fianca).';

-- responsaveis (responsaveis) ------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.responsaveis (
    id BIGINT,
    contrato_id BIGINT,
    funcao_id TEXT,
    instalacao_id TEXT,
    portaria TEXT,
    situacao TEXT,
    data_inicio DATE,
    data_fim DATE,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.responsaveis IS 'Gestores e fiscais designados para cada contrato.';

-- prepostos (prepostos) ------------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.prepostos (
    id BIGINT,
    contrato_id BIGINT,
    doc_formalizacao TEXT,
    informacao_complementar TEXT,
    data_inicio DATE,
    data_fim DATE,
    situacao TEXT,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.prepostos IS 'Prepostos (representantes da contratada) de cada contrato.';

-- terceirizados (terceirizados) ----------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.terceirizados (
    id BIGINT,
    contrato_id BIGINT,
    funcao_id TEXT,
    descricao_complementar TEXT,
    jornada NUMERIC(24,6),
    unidade TEXT,
    custo NUMERIC(20,2),
    escolaridade_id TEXT,
    data_inicio DATE,
    data_fim DATE,
    situacao TEXT,
    aux_transporte NUMERIC(20,2),
    vale_alimentacao NUMERIC(20,2),
    numero_contrato TEXT,
    unidade_gestora TEXT,
    unidade_gestora_nome TEXT,
    fornecedor_identificador TEXT,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.terceirizados IS 'Mao de obra terceirizada alocada em contratos de servicos continuados.';

-- despesas_acessorias (despesas_acessorias) ----------------------
CREATE TABLE IF NOT EXISTS comprasnet.despesas_acessorias (
    id BIGINT,
    contrato_id BIGINT,
    tipo_id TEXT,
    recorrencia_id TEXT,
    descricao_complementar TEXT,
    vencimento DATE,
    valor NUMERIC(20,2),
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.despesas_acessorias IS 'Despesas acessorias de contratos (IPTU, condominio, taxas...).';

-- empenhos (empenhos) --------------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.empenhos (
    id BIGINT,
    unidade TEXT,
    unidade_nome TEXT,
    gestao TEXT,
    numero_empenho TEXT,
    id_documento_empenho TEXT,
    data_emissao DATE,
    cpf_cnpj_credor TEXT,
    credor TEXT,
    fonte_recurso TEXT,
    ptres TEXT,
    modalidade_licitacao_siafi TEXT,
    naturezadespesa TEXT,
    naturezadespesa_descricao TEXT,
    planointerno TEXT,
    planointerno_descricao TEXT,
    valor_empenhado NUMERIC(20,2),
    valor_aliquidar NUMERIC(20,2),
    valor_liquidado NUMERIC(20,2),
    valor_pago NUMERIC(20,2),
    valor_rpinscrito NUMERIC(20,2),
    valor_rpaliquidar NUMERIC(20,2),
    valor_rpaliquidado NUMERIC(20,2),
    valor_rppago NUMERIC(20,2),
    informacao_complementar TEXT,
    sistema_origem TEXT,
    contrato_id BIGINT,
    id_cipi TEXT,
    created_at TIMESTAMP,
    updated_at TIMESTAMP,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.empenhos IS 'Notas de empenho (SIAFI) vinculadas ao Comprasnet Contratos, exercicio corrente.';
COMMENT ON COLUMN comprasnet.empenhos.id_documento_empenho IS 'Chave do empenho no SIAFI = unidade + gestao + numero_empenho (liga com contratos_empenhos)';

-- restos_a_pagar (rp) --------------------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.restos_a_pagar (
    id BIGINT,
    unidade TEXT,
    unidade_nome TEXT,
    gestao TEXT,
    numero_empenho TEXT,
    id_documento_empenho TEXT,
    data_emissao DATE,
    cpf_cnpj_credor TEXT,
    credor TEXT,
    fonte_recurso TEXT,
    ptres TEXT,
    modalidade_licitacao_siafi TEXT,
    naturezadespesa TEXT,
    naturezadespesa_descricao TEXT,
    planointerno TEXT,
    planointerno_descricao TEXT,
    valor_empenhado NUMERIC(20,2),
    valor_aliquidar NUMERIC(20,2),
    valor_liquidado NUMERIC(20,2),
    valor_pago NUMERIC(20,2),
    valor_rpinscrito NUMERIC(20,2),
    valor_rpaliquidar NUMERIC(20,2),
    valor_rpaliquidado NUMERIC(20,2),
    valor_rppago NUMERIC(20,2),
    informacao_complementar TEXT,
    sistema_origem TEXT,
    contrato_id BIGINT,
    id_cipi TEXT,
    created_at TIMESTAMP,
    updated_at TIMESTAMP,
    PRIMARY KEY (id)
);
COMMENT ON TABLE comprasnet.restos_a_pagar IS 'Empenhos inscritos em restos a pagar (arquivo rp do repositorio). Mesma estrutura de empenhos.';
COMMENT ON COLUMN comprasnet.restos_a_pagar.id_documento_empenho IS 'Chave do empenho no SIAFI = unidade + gestao + numero_empenho (liga com contratos_empenhos)';

-- contratos_empenhos (contratos-empenhos) ------------------------
CREATE TABLE IF NOT EXISTS comprasnet.contratos_empenhos (
    id_documento_empenho TEXT,
    contrato_id BIGINT,
    PRIMARY KEY (id_documento_empenho, contrato_id)
);
COMMENT ON TABLE comprasnet.contratos_empenhos IS 'Tabela de ligacao entre contratos e empenhos (muitos-para-muitos).';

-- empenhos_dwtg (empenhos-dwtg) ----------------------------------
CREATE TABLE IF NOT EXISTS comprasnet.empenhos_dwtg (
    seq BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo_unidade TEXT,
    nome_unidade TEXT,
    gestao TEXT,
    id_documento_empenho TEXT,
    data_emissao_empenho DATE,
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
    valor_empenhado NUMERIC(20,2),
    valor_aliquidar NUMERIC(20,2),
    valor_liquidado NUMERIC(20,2),
    valor_pago NUMERIC(20,2)
);
COMMENT ON TABLE comprasnet.empenhos_dwtg IS 'Empenhos extraidos do DW (arquivo dwtg, congelado em ago/2024). Fonte alternativa/legada de empenhos.';

COMMENT ON COLUMN comprasnet.responsaveis.funcao_id IS 'Apesar do sufixo _id, traz o NOME da funcao (Fiscal, Gestor...)';
COMMENT ON COLUMN comprasnet.itens.tipo_id IS 'Apesar do sufixo _id, traz o texto (Material/Servico)';
COMMENT ON COLUMN comprasnet.contratos.gestao IS 'Texto, pois pode ter zeros a esquerda (ex.: 00001)';

-- Permissao de leitura para o usuario somente-leitura (tabelas criadas acima)
GRANT SELECT ON ALL TABLES IN SCHEMA comprasnet TO comprasnet_leitura;
