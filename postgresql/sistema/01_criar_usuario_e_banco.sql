-- =============================================================================
-- 01_criar_usuario_e_banco.sql
-- Cria os usuarios, o banco 'comprasnet' e os schemas.
--
-- Rode COMO SUPERUSUARIO (postgres), conectado ao banco 'postgres':
--   psql -h localhost -U postgres -d postgres -f sistema/01_criar_usuario_e_banco.sql
--
-- Senhas: os valores abaixo sao so para DESENVOLVIMENTO LOCAL. Para trocar sem
-- editar o arquivo:
--   psql -U postgres -d postgres -v senha_app=MinhaSenha -v senha_leitura=OutraSenha -f 01_...sql
--
-- Pode ser executado mais de uma vez: so cria o que ainda nao existe.
-- =============================================================================
\set ON_ERROR_STOP on

\if :{?senha_app} \else \set senha_app 'comprasnet_app_dev' \endif
\if :{?senha_leitura} \else \set senha_leitura 'comprasnet_leitura_dev' \endif

-- 1) Usuarios (roles) ------------------------------------------------------------
--  comprasnet_app     : dono do banco; cria tabelas e carrega dados
--  comprasnet_leitura : so le (SELECT) - use para BI, relatorios, APIs de consulta
SELECT format('CREATE ROLE comprasnet_app LOGIN PASSWORD %L', :'senha_app')
 WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'comprasnet_app')
\gexec

SELECT format('CREATE ROLE comprasnet_leitura LOGIN PASSWORD %L', :'senha_leitura')
 WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'comprasnet_leitura')
\gexec

-- 2) Banco de dados --------------------------------------------------------------
-- (CREATE DATABASE nao pode rodar dentro de bloco/transacao; por isso o \gexec)
SELECT 'CREATE DATABASE comprasnet OWNER comprasnet_app TEMPLATE template0 ENCODING ''UTF8'''
 WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'comprasnet')
\gexec

-- 3) Dentro do banco novo: schemas e permissoes ------------------------------------
\connect comprasnet

-- Ninguem alem do dono entra por padrao
REVOKE ALL ON DATABASE comprasnet FROM PUBLIC;
GRANT CONNECT ON DATABASE comprasnet TO comprasnet_app, comprasnet_leitura;

-- comprasnet = dados finais ; staging = area temporaria da carga dos CSVs
CREATE SCHEMA IF NOT EXISTS comprasnet AUTHORIZATION comprasnet_app;
CREATE SCHEMA IF NOT EXISTS staging    AUTHORIZATION comprasnet_app;

-- Leitura: usuario somente-leitura enxerga o schema comprasnet (e tudo que o app criar nele depois)
GRANT USAGE ON SCHEMA comprasnet TO comprasnet_leitura;
ALTER DEFAULT PRIVILEGES FOR ROLE comprasnet_app IN SCHEMA comprasnet
      GRANT SELECT ON TABLES TO comprasnet_leitura;

-- Conveniencia: quem logar como esses usuarios ja "enxerga" o schema sem digitar comprasnet.
ALTER ROLE comprasnet_app     SET search_path TO comprasnet, public;
ALTER ROLE comprasnet_leitura SET search_path TO comprasnet, public;

\echo '--- OK: usuarios, banco e schemas prontos. Proximo: 02_criar_tabelas.sql ---'
