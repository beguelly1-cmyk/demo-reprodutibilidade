-- =============================================================================
-- 05_indices_e_chaves.sql
-- Rode DEPOIS da carga (04). Cria os indices de consulta e as chaves estrangeiras.
--   psql -h localhost -U comprasnet_app -d comprasnet -f sistema/05_indices_e_chaves.sql
-- Pode rodar de novo (IF NOT EXISTS / tratamento das FKs).
-- Em maquina modesta, a criacao dos indices dos arquivos grandes (cronogramas,
-- faturas, empenhos) leva alguns minutos - e normal.
-- =============================================================================
\set ON_ERROR_STOP on
\timing on
SET search_path TO comprasnet;
SET maintenance_work_mem = '512MB';

-- Indices -------------------------------------------------------------------------
-- contratos: filtros mais comuns (orgao, UASG, fornecedor, situacao, datas)
CREATE INDEX IF NOT EXISTS ix_contratos_orgao        ON contratos (orgao_codigo);
CREATE INDEX IF NOT EXISTS ix_contratos_unidade      ON contratos (unidade_codigo);
CREATE INDEX IF NOT EXISTS ix_contratos_fornecedor   ON contratos (fornecedor_cnpj_cpf);
CREATE INDEX IF NOT EXISTS ix_contratos_situacao     ON contratos (situacao);
CREATE INDEX IF NOT EXISTS ix_contratos_vigencia_fim ON contratos (vigencia_fim);
CREATE INDEX IF NOT EXISTS ix_contratos_assinatura   ON contratos (data_assinatura);
CREATE INDEX IF NOT EXISTS ix_contratos_numero       ON contratos (numero);

-- tabelas filhas: sempre buscadas por contrato_id
CREATE INDEX IF NOT EXISTS ix_historicos_contrato           ON historicos (contrato_id);
CREATE INDEX IF NOT EXISTS ix_itens_contrato                ON itens (contrato_id);
CREATE INDEX IF NOT EXISTS ix_cronogramas_contrato          ON cronogramas (contrato_id);
CREATE INDEX IF NOT EXISTS ix_faturas_contrato              ON faturas (contrato_id);
CREATE INDEX IF NOT EXISTS ix_garantias_contrato            ON garantias (contrato_id);
CREATE INDEX IF NOT EXISTS ix_responsaveis_contrato         ON responsaveis (contrato_id);
CREATE INDEX IF NOT EXISTS ix_prepostos_contrato            ON prepostos (contrato_id);
CREATE INDEX IF NOT EXISTS ix_terceirizados_contrato        ON terceirizados (contrato_id);
CREATE INDEX IF NOT EXISTS ix_despesas_acessorias_contrato  ON despesas_acessorias (contrato_id);
CREATE INDEX IF NOT EXISTS ix_contratos_empenhos_contrato   ON contratos_empenhos (contrato_id);

-- empenhos
CREATE INDEX IF NOT EXISTS ix_empenhos_documento   ON empenhos (id_documento_empenho);
CREATE INDEX IF NOT EXISTS ix_empenhos_credor      ON empenhos (cpf_cnpj_credor);
CREATE INDEX IF NOT EXISTS ix_empenhos_contrato    ON empenhos (contrato_id) WHERE contrato_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_rp_documento         ON restos_a_pagar (id_documento_empenho);
CREATE INDEX IF NOT EXISTS ix_rp_credor            ON restos_a_pagar (cpf_cnpj_credor);
CREATE INDEX IF NOT EXISTS ix_dwtg_documento       ON empenhos_dwtg (id_documento_empenho);
CREATE INDEX IF NOT EXISTS ix_dwtg_credor          ON empenhos_dwtg (cpf_cnpj_credor);

-- Chaves estrangeiras -----------------------------------------------------------------
-- Criadas como NOT VALID: passam a valer para novas linhas, mas NAO derrubam a carga se
-- o CSV tiver linhas "orfas" (filho apontando para um contrato que nao esta no arquivo de
-- contratos - comum, pois cada CSV e gerado separadamente). Para descobrir orfas:
--   SELECT count(*) FROM faturas f LEFT JOIN contratos c ON c.id = f.contrato_id WHERE c.id IS NULL;
-- Se der 0, pode validar:  ALTER TABLE faturas VALIDATE CONSTRAINT fk_faturas_contrato;
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['historicos','itens','cronogramas','faturas','garantias','responsaveis',
                           'prepostos','terceirizados','despesas_acessorias','contratos_empenhos','empenhos','restos_a_pagar']
  LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_' || t || '_contrato') THEN
      EXECUTE format('ALTER TABLE comprasnet.%I ADD CONSTRAINT %I FOREIGN KEY (contrato_id) REFERENCES comprasnet.contratos (id) NOT VALID',
                     t, 'fk_' || t || '_contrato');
    END IF;
  END LOOP;
END $$;

DO $$
DECLARE t record;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'comprasnet' LOOP
    EXECUTE format('ANALYZE comprasnet.%I', t.tablename);
  END LOOP;
END $$;
\echo '--- OK: indices e chaves criados. Proximo (opcional): 06_views.sql ---'
