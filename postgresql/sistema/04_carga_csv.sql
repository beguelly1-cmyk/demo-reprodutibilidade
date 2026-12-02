-- =============================================================================
-- 04_carga_csv.sql
-- 1) \copy: le cada CSV da pasta dados/ para o schema staging (tudo TEXT)
-- 2) INSERT ... SELECT: converte tipos e grava nas tabelas finais (schema comprasnet)
--
-- IMPORTANTE: rode a partir da PASTA DO PROJETO (a que contem "dados/" e "sistema/"):
--   psql -h localhost -U comprasnet_app -d comprasnet -f sistema/04_carga_csv.sql
-- Pode ser executado de novo: remove as chaves estrangeiras e esvazia as tabelas finais
-- (TRUNCATE) antes de recarregar. Depois da recarga, rode o 05 para recriar as chaves.
-- =============================================================================
\set ON_ERROR_STOP on
\timing on

-- 0) Prepara para recarga --------------------------------------------------------
-- Se o 05 ja foi executado antes, as chaves estrangeiras (mesmo NOT VALID) continuam
-- barrando linhas "orfas" novas e a recarga falharia. Por isso removemos todas aqui;
-- o 05_indices_e_chaves.sql as recria no final.
DO $$
DECLARE c record;
BEGIN
  FOR c IN SELECT conrelid::regclass AS tabela, conname
             FROM pg_constraint
            WHERE contype = 'f' AND connamespace = 'comprasnet'::regnamespace
  LOOP
    EXECUTE format('ALTER TABLE %s DROP CONSTRAINT %I', c.tabela, c.conname);
  END LOOP;
END $$;

-- Limpa tudo para permitir recarga
TRUNCATE comprasnet.contratos, comprasnet.historicos, comprasnet.itens, comprasnet.cronogramas,
         comprasnet.faturas, comprasnet.garantias, comprasnet.responsaveis, comprasnet.prepostos,
         comprasnet.terceirizados, comprasnet.despesas_acessorias, comprasnet.empenhos,
         comprasnet.restos_a_pagar, comprasnet.contratos_empenhos, comprasnet.empenhos_dwtg
         RESTART IDENTITY;

-- 1) CSV -> staging ---------------------------------------------------------
\copy staging.contratos FROM 'dados/comprasnet-contratos-anual-contratos-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.historicos FROM 'dados/comprasnet-contratos-anual-historicos-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.itens FROM 'dados/comprasnet-contratos-anual-itens-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.cronogramas FROM 'dados/comprasnet-contratos-anual-cronogramas-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.faturas FROM 'dados/comprasnet-contratos-anual-faturas-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.garantias FROM 'dados/comprasnet-contratos-anual-garantias-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.responsaveis FROM 'dados/comprasnet-contratos-anual-responsaveis-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.prepostos FROM 'dados/comprasnet-contratos-anual-prepostos-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.terceirizados FROM 'dados/comprasnet-contratos-anual-terceirizados-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.despesas_acessorias FROM 'dados/comprasnet-contratos-anual-despesas_acessorias-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.empenhos FROM 'dados/comprasnet-contratos-anual-empenhos-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.restos_a_pagar FROM 'dados/comprasnet-contratos-anual-rp-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.contratos_empenhos FROM 'dados/comprasnet-contratos-anual-contratos-empenhos-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.empenhos_dwtg FROM 'dados/comprasnet-contratos-anual-empenhos-dwtg-latest.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- 2) staging -> tabelas finais (com conversao de tipos) ---------------------

-- contratos
INSERT INTO comprasnet.contratos (
    id,
    receita_despesa,
    numero,
    orgao_codigo,
    orgao_nome,
    unidade_codigo,
    esfera,
    poder,
    sisg,
    gestao,
    unidade_nome_resumido,
    unidade_nome,
    unidade_origem_codigo,
    unidade_origem_nome,
    fornecedor_tipo,
    fornecedor_cnpj_cpf,
    fornecedor_nome,
    codigo_tipo,
    tipo,
    categoria,
    processo,
    objeto,
    fundamento_legal,
    informacao_complementar,
    codigo_modalidade,
    modalidade,
    unidade_compra,
    licitacao_numero,
    data_assinatura,
    data_publicacao,
    vigencia_inicio,
    vigencia_fim,
    valor_inicial,
    valor_global,
    num_parcelas,
    valor_parcela,
    valor_acumulado,
    situacao
) SELECT
    staging.f_int(id),
    staging.f_txt(receita_despesa),
    staging.f_txt(numero),
    staging.f_txt(orgao_codigo),
    staging.f_txt(orgao_nome),
    staging.f_txt(unidade_codigo),
    staging.f_txt(esfera),
    staging.f_txt(poder),
    staging.f_txt(sisg),
    staging.f_txt(gestao),
    staging.f_txt(unidade_nome_resumido),
    staging.f_txt(unidade_nome),
    staging.f_txt(unidade_origem_codigo),
    staging.f_txt(unidade_origem_nome),
    staging.f_txt(fornecedor_tipo),
    staging.f_txt(fonecedor_cnpj_cpf_idgener),
    staging.f_txt(fornecedor_nome),
    staging.f_txt(codigo_tipo),
    staging.f_txt(tipo),
    staging.f_txt(categoria),
    staging.f_txt(processo),
    staging.f_txt(objeto),
    staging.f_txt(fundamento_legal),
    staging.f_txt(informacao_complementar),
    staging.f_txt(codigo_modalidade),
    staging.f_txt(modalidade),
    staging.f_txt(unidade_compra),
    staging.f_txt(licitacao_numero),
    staging.f_data(data_assinatura),
    staging.f_data(data_publicacao),
    staging.f_data(vigencia_inicio),
    staging.f_data(vigencia_fim),
    staging.f_num(valor_inicial),
    staging.f_num(valor_global),
    staging.f_int(num_parcelas),
    staging.f_num(valor_parcela),
    staging.f_num(valor_acumulado),
    staging.f_txt(situacao)
FROM staging.contratos
ON CONFLICT (id) DO NOTHING;

-- historicos
INSERT INTO comprasnet.historicos (
    id,
    contrato_id,
    receita_despesa,
    numero,
    observacao,
    ug,
    gestao,
    fornecedor_raw,
    fornecedor_tipo,
    fornecedor_cnpj_cpf,
    fornecedor_nome,
    codigo_tipo,
    tipo,
    categoria,
    qualificacao_termo,
    processo,
    objeto,
    fundamento_legal_aditivo,
    informacao_complementar,
    modalidade,
    licitacao_numero,
    codigo_unidade_origem,
    nome_unidade_origem,
    data_assinatura,
    data_publicacao,
    data_proposta_comercial,
    vigencia_inicio,
    vigencia_fim,
    valor_inicial,
    valor_global,
    num_parcelas,
    valor_parcela,
    novo_valor_global,
    novo_num_parcelas,
    novo_valor_parcela,
    data_inicio_novo_valor,
    retroativo,
    retroativo_mesref_de,
    retroativo_anoref_de,
    retroativo_mesref_ate,
    retroativo_anoref_ate,
    retroativo_vencimento,
    retroativo_valor,
    situacao_contrato,
    situacao_termo,
    criado_em,
    alterado_em
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(receita_despesa),
    staging.f_txt(numero),
    staging.f_txt(observacao),
    staging.f_txt(ug),
    staging.f_txt(gestao),
    staging.f_txt(fornecedor),
    (regexp_match(fornecedor, '''tipo'': ''([^'']*)'''))[1],
    (regexp_match(fornecedor, '''cnpj_cpf_idgener'': ''([^'']*)'''))[1],
    (regexp_match(fornecedor, '''nome'': [''"](.*)[''"]\s*}\s*$'))[1],
    staging.f_txt(codigo_tipo),
    staging.f_txt(tipo),
    staging.f_txt(categoria),
    staging.f_txt(qualificacao_termo),
    staging.f_txt(processo),
    staging.f_txt(objeto),
    staging.f_txt(fundamento_legal_aditivo),
    staging.f_txt(informacao_complementar),
    staging.f_txt(modalidade),
    staging.f_txt(licitacao_numero),
    staging.f_txt(codigo_unidade_origem),
    staging.f_txt(nome_unidade_origem),
    staging.f_data(data_assinatura),
    staging.f_data(data_publicacao),
    staging.f_data(data_proposta_comercial),
    staging.f_data(vigencia_inicio),
    staging.f_data(vigencia_fim),
    staging.f_num(valor_inicial),
    staging.f_num(valor_global),
    staging.f_int(num_parcelas),
    staging.f_num(valor_parcela),
    staging.f_num(novo_valor_global),
    staging.f_int(novo_num_parcelas),
    staging.f_num(novo_valor_parcela),
    staging.f_data(data_inicio_novo_valor),
    staging.f_txt(retroativo),
    staging.f_int(retroativo_mesref_de),
    staging.f_int(retroativo_anoref_de),
    staging.f_int(retroativo_mesref_ate),
    staging.f_int(retroativo_anoref_ate),
    staging.f_data(retroativo_vencimento),
    staging.f_num(retroativo_valor),
    staging.f_txt(situacao_contrato),
    staging.f_txt(situacao_termo),
    staging.f_tstz(criado_em),
    staging.f_tstz(alterado_em)
FROM staging.historicos
ON CONFLICT (id) DO NOTHING;

-- itens
INSERT INTO comprasnet.itens (
    id,
    contrato_id,
    tipo_id,
    tipo_material,
    grupo_id,
    catmatseritem_id,
    descricao_complementar,
    quantidade,
    valorunitario,
    valortotal,
    numero_item_compra,
    data_inicio_item
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(tipo_id),
    staging.f_txt(tipo_material),
    staging.f_txt(grupo_id),
    staging.f_txt(catmatseritem_id),
    staging.f_txt(descricao_complementar),
    staging.f_num(quantidade),
    staging.f_num(valorunitario),
    staging.f_num(valortotal),
    staging.f_txt(numero_item_compra),
    staging.f_ts_py(data_inicio_item)
FROM staging.itens
ON CONFLICT (id) DO NOTHING;

-- cronogramas
INSERT INTO comprasnet.cronogramas (
    id,
    contrato_id,
    tipo,
    numero,
    receita_despesa,
    observacao,
    mesref,
    anoref,
    vencimento,
    retroativo,
    valor
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(tipo),
    staging.f_txt(numero),
    staging.f_txt(receita_despesa),
    staging.f_txt(observacao),
    staging.f_int(mesref),
    staging.f_int(anoref),
    staging.f_data(vencimento),
    staging.f_txt(retroativo),
    staging.f_num(valor)
FROM staging.cronogramas
ON CONFLICT (id) DO NOTHING;

-- faturas
INSERT INTO comprasnet.faturas (
    id,
    contrato_id,
    tipolistafatura_id,
    justificativafatura_id,
    numero,
    numero_serie,
    fornecedor_contrato,
    fornecedor_ic,
    contratante,
    emissao,
    prazo,
    vencimento,
    valor,
    juros,
    multa,
    glosa,
    valorliquido,
    base_calculo_inss,
    aliquota_inss,
    optante_cprb,
    optante_simples,
    valor_inss,
    data_liquidacao,
    nota_cancelada,
    processo,
    protocolo,
    ateste,
    repactuacao,
    infcomplementar,
    mesref,
    anoref,
    situacao
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(tipolistafatura_id),
    staging.f_txt(justificativafatura_id),
    staging.f_txt(numero),
    staging.f_txt(numero_serie),
    staging.f_txt(fornecedor_contrato),
    staging.f_txt(fornecedor_ic),
    staging.f_txt(contratante),
    staging.f_data(emissao),
    staging.f_data(prazo),
    staging.f_data(vencimento),
    staging.f_num(valor),
    staging.f_num(juros),
    staging.f_num(multa),
    staging.f_num(glosa),
    staging.f_num(valorliquido),
    staging.f_num(base_calculo_inss),
    staging.f_num(aliquota_inss),
    staging.f_txt(optante_cprb),
    staging.f_txt(optante_simples),
    staging.f_num(valor_inss),
    staging.f_data(data_liquidacao),
    staging.f_txt(nota_cancelada),
    staging.f_txt(processo),
    staging.f_data(protocolo),
    staging.f_data(ateste),
    staging.f_txt(repactuacao),
    staging.f_txt(infcomplementar),
    staging.f_int(mesref),
    staging.f_int(anoref),
    staging.f_txt(situacao)
FROM staging.faturas
ON CONFLICT (id) DO NOTHING;

-- garantias
INSERT INTO comprasnet.garantias (
    id,
    contrato_id,
    tipo,
    valor,
    vencimento
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(tipo),
    staging.f_num(valor),
    staging.f_data(vencimento)
FROM staging.garantias
ON CONFLICT (id) DO NOTHING;

-- responsaveis
INSERT INTO comprasnet.responsaveis (
    id,
    contrato_id,
    funcao_id,
    instalacao_id,
    portaria,
    situacao,
    data_inicio,
    data_fim
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(funcao_id),
    staging.f_txt(instalacao_id),
    staging.f_txt(portaria),
    staging.f_txt(situacao),
    staging.f_data(data_inicio),
    staging.f_data(data_fim)
FROM staging.responsaveis
ON CONFLICT (id) DO NOTHING;

-- prepostos
INSERT INTO comprasnet.prepostos (
    id,
    contrato_id,
    doc_formalizacao,
    informacao_complementar,
    data_inicio,
    data_fim,
    situacao
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(doc_formalizacao),
    staging.f_txt(informacao_complementar),
    staging.f_data(data_inicio),
    staging.f_data(data_fim),
    staging.f_txt(situacao)
FROM staging.prepostos
ON CONFLICT (id) DO NOTHING;

-- terceirizados
INSERT INTO comprasnet.terceirizados (
    id,
    contrato_id,
    funcao_id,
    descricao_complementar,
    jornada,
    unidade,
    custo,
    escolaridade_id,
    data_inicio,
    data_fim,
    situacao,
    aux_transporte,
    vale_alimentacao,
    numero_contrato,
    unidade_gestora,
    unidade_gestora_nome,
    fornecedor_identificador
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(funcao_id),
    staging.f_txt(descricao_complementar),
    staging.f_num(jornada),
    staging.f_txt(unidade),
    staging.f_num(custo),
    staging.f_txt(escolaridade_id),
    staging.f_data(data_inicio),
    staging.f_data(data_fim),
    staging.f_txt(situacao),
    staging.f_num(aux_transporte),
    staging.f_num(vale_alimentacao),
    staging.f_txt(numero_contrato),
    staging.f_txt(unidade_gestora),
    staging.f_txt(unidade_gestora_nome),
    staging.f_txt(fornecedor_identificador)
FROM staging.terceirizados
ON CONFLICT (id) DO NOTHING;

-- despesas_acessorias
INSERT INTO comprasnet.despesas_acessorias (
    id,
    contrato_id,
    tipo_id,
    recorrencia_id,
    descricao_complementar,
    vencimento,
    valor
) SELECT
    staging.f_int(id),
    staging.f_int(contrato_id),
    staging.f_txt(tipo_id),
    staging.f_txt(recorrencia_id),
    staging.f_txt(descricao_complementar),
    staging.f_data(vencimento),
    staging.f_num(valor)
FROM staging.despesas_acessorias
ON CONFLICT (id) DO NOTHING;

-- empenhos
INSERT INTO comprasnet.empenhos (
    id,
    unidade,
    unidade_nome,
    gestao,
    numero_empenho,
    id_documento_empenho,
    data_emissao,
    cpf_cnpj_credor,
    credor,
    fonte_recurso,
    ptres,
    modalidade_licitacao_siafi,
    naturezadespesa,
    naturezadespesa_descricao,
    planointerno,
    planointerno_descricao,
    valor_empenhado,
    valor_aliquidar,
    valor_liquidado,
    valor_pago,
    valor_rpinscrito,
    valor_rpaliquidar,
    valor_rpaliquidado,
    valor_rppago,
    informacao_complementar,
    sistema_origem,
    contrato_id,
    id_cipi,
    created_at,
    updated_at
) SELECT
    staging.f_int(id),
    staging.f_txt(unidade),
    staging.f_txt(unidade_nome),
    staging.f_txt(gestao),
    staging.f_txt(numero_empenho),
    staging.f_txt(unidade) || staging.f_txt(gestao) || staging.f_txt(numero_empenho),
    staging.f_data(data_emissao),
    staging.f_txt(cpf_cnpj_credor),
    staging.f_txt(credor),
    staging.f_txt(fonte_recurso),
    staging.f_txt(ptres),
    staging.f_txt(modalidade_licitacao_siafi),
    staging.f_txt(naturezadespesa),
    staging.f_txt(naturezadespesa_descricao),
    staging.f_txt(planointerno),
    staging.f_txt(planointerno_descricao),
    staging.f_num(valor_empenhado),
    staging.f_num(valor_aliquidar),
    staging.f_num(valor_liquidado),
    staging.f_num(valor_pago),
    staging.f_num(valor_rpinscrito),
    staging.f_num(valor_rpaliquidar),
    staging.f_num(valor_rpaliquidado),
    staging.f_num(valor_rppago),
    staging.f_txt(informacao_complementar),
    staging.f_txt(sistema_origem),
    staging.f_int(contrato_id),
    staging.f_txt(id_cipi),
    staging.f_ts_py(created_at),
    staging.f_ts_py(updated_at)
FROM staging.empenhos
ON CONFLICT (id) DO NOTHING;

-- restos_a_pagar
INSERT INTO comprasnet.restos_a_pagar (
    id,
    unidade,
    unidade_nome,
    gestao,
    numero_empenho,
    id_documento_empenho,
    data_emissao,
    cpf_cnpj_credor,
    credor,
    fonte_recurso,
    ptres,
    modalidade_licitacao_siafi,
    naturezadespesa,
    naturezadespesa_descricao,
    planointerno,
    planointerno_descricao,
    valor_empenhado,
    valor_aliquidar,
    valor_liquidado,
    valor_pago,
    valor_rpinscrito,
    valor_rpaliquidar,
    valor_rpaliquidado,
    valor_rppago,
    informacao_complementar,
    sistema_origem,
    contrato_id,
    id_cipi,
    created_at,
    updated_at
) SELECT
    staging.f_int(id),
    staging.f_txt(unidade),
    staging.f_txt(unidade_nome),
    staging.f_txt(gestao),
    staging.f_txt(numero_empenho),
    staging.f_txt(unidade) || staging.f_txt(gestao) || staging.f_txt(numero_empenho),
    staging.f_data(data_emissao),
    staging.f_txt(cpf_cnpj_credor),
    staging.f_txt(credor),
    staging.f_txt(fonte_recurso),
    staging.f_txt(ptres),
    staging.f_txt(modalidade_licitacao_siafi),
    staging.f_txt(naturezadespesa),
    staging.f_txt(naturezadespesa_descricao),
    staging.f_txt(planointerno),
    staging.f_txt(planointerno_descricao),
    staging.f_num(valor_empenhado),
    staging.f_num(valor_aliquidar),
    staging.f_num(valor_liquidado),
    staging.f_num(valor_pago),
    staging.f_num(valor_rpinscrito),
    staging.f_num(valor_rpaliquidar),
    staging.f_num(valor_rpaliquidado),
    staging.f_num(valor_rppago),
    staging.f_txt(informacao_complementar),
    staging.f_txt(sistema_origem),
    staging.f_int(contrato_id),
    staging.f_txt(id_cipi),
    staging.f_ts_py(created_at),
    staging.f_ts_py(updated_at)
FROM staging.restos_a_pagar
ON CONFLICT (id) DO NOTHING;

-- contratos_empenhos
INSERT INTO comprasnet.contratos_empenhos (
    id_documento_empenho,
    contrato_id
) SELECT
    staging.f_txt(id_documento_empenho),
    staging.f_int(contrato_id)
FROM staging.contratos_empenhos
ON CONFLICT (id_documento_empenho, contrato_id) DO NOTHING;

-- empenhos_dwtg
INSERT INTO comprasnet.empenhos_dwtg (
    codigo_unidade,
    nome_unidade,
    gestao,
    id_documento_empenho,
    data_emissao_empenho,
    cpf_cnpj_credor,
    nome_credor,
    fonte_recurso,
    ptres,
    codigo_modalidade_licitacao_siafi,
    nome_modalidade_licitacao_siafi,
    codigo_natureza_despesa,
    nome_natureza_despesa,
    codigo_plano_interno,
    nome_plano_interno,
    informacao_complementar,
    sistema_origem,
    valor_empenhado,
    valor_aliquidar,
    valor_liquidado,
    valor_pago
) SELECT
    staging.f_txt(codigo_unidade),
    staging.f_txt(nome_unidade),
    staging.f_txt(gestao),
    staging.f_txt(id_documento_empenho),
    staging.f_data_br(data_emissao_empenho),
    staging.f_txt(cpf_cnpj_credor),
    staging.f_txt(nome_credor),
    staging.f_txt(fonte_recurso),
    staging.f_txt(ptres),
    staging.f_txt(codigo_modalidade_licitacao_siafi),
    staging.f_txt(nome_modalidade_licitacao_siafi),
    staging.f_txt(codigo_natureza_despesa),
    staging.f_txt(nome_natureza_despesa),
    staging.f_txt(codigo_plano_interno),
    staging.f_txt(nome_plano_interno),
    staging.f_txt(informacao_complementar),
    staging.f_txt(sistema_origem),
    staging.f_num(valor_empenhado),
    staging.f_num(valor_aliquidar),
    staging.f_num(valor_liquidado),
    staging.f_num(valor_pago)
FROM staging.empenhos_dwtg
;

-- 3) Estatisticas para o otimizador ---------------------------------------------

ANALYZE comprasnet.contratos;
ANALYZE comprasnet.historicos;
ANALYZE comprasnet.itens;
ANALYZE comprasnet.cronogramas;
ANALYZE comprasnet.faturas;
ANALYZE comprasnet.garantias;
ANALYZE comprasnet.responsaveis;
ANALYZE comprasnet.prepostos;
ANALYZE comprasnet.terceirizados;
ANALYZE comprasnet.despesas_acessorias;
ANALYZE comprasnet.empenhos;
ANALYZE comprasnet.restos_a_pagar;
ANALYZE comprasnet.contratos_empenhos;
ANALYZE comprasnet.empenhos_dwtg;


-- 4) Conferencia rapida: linhas no CSV (staging) x linhas na tabela final -------
SELECT 'contratos' AS tabela, (SELECT count(*) FROM staging.contratos) AS csv, (SELECT count(*) FROM comprasnet.contratos) AS final
UNION ALL SELECT 'historicos', (SELECT count(*) FROM staging.historicos), (SELECT count(*) FROM comprasnet.historicos)
UNION ALL SELECT 'itens', (SELECT count(*) FROM staging.itens), (SELECT count(*) FROM comprasnet.itens)
UNION ALL SELECT 'cronogramas', (SELECT count(*) FROM staging.cronogramas), (SELECT count(*) FROM comprasnet.cronogramas)
UNION ALL SELECT 'faturas', (SELECT count(*) FROM staging.faturas), (SELECT count(*) FROM comprasnet.faturas)
UNION ALL SELECT 'garantias', (SELECT count(*) FROM staging.garantias), (SELECT count(*) FROM comprasnet.garantias)
UNION ALL SELECT 'responsaveis', (SELECT count(*) FROM staging.responsaveis), (SELECT count(*) FROM comprasnet.responsaveis)
UNION ALL SELECT 'prepostos', (SELECT count(*) FROM staging.prepostos), (SELECT count(*) FROM comprasnet.prepostos)
UNION ALL SELECT 'terceirizados', (SELECT count(*) FROM staging.terceirizados), (SELECT count(*) FROM comprasnet.terceirizados)
UNION ALL SELECT 'despesas_acessorias', (SELECT count(*) FROM staging.despesas_acessorias), (SELECT count(*) FROM comprasnet.despesas_acessorias)
UNION ALL SELECT 'empenhos', (SELECT count(*) FROM staging.empenhos), (SELECT count(*) FROM comprasnet.empenhos)
UNION ALL SELECT 'restos_a_pagar', (SELECT count(*) FROM staging.restos_a_pagar), (SELECT count(*) FROM comprasnet.restos_a_pagar)
UNION ALL SELECT 'contratos_empenhos', (SELECT count(*) FROM staging.contratos_empenhos), (SELECT count(*) FROM comprasnet.contratos_empenhos)
UNION ALL SELECT 'empenhos_dwtg', (SELECT count(*) FROM staging.empenhos_dwtg), (SELECT count(*) FROM comprasnet.empenhos_dwtg)
ORDER BY 1;

-- Se 'csv' > 'final' em alguma tabela, havia ids repetidos no CSV (o primeiro foi mantido).
-- Depois de conferir, voce pode apagar o staging para liberar espaco:
--   DROP SCHEMA staging CASCADE;   (e recrie com 01/03 se for recarregar)
