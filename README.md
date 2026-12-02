# Reprodutibilidade — base DEMO/Comprasnet (v24)

Scripts SQL (DuckDB), dados auxiliares e documentação do estudo sobre cláusulas de ações afirmativas em contratos federais. **Este repositório não contém o snapshot dos dados do Comprasnet**: contém o método para refazê-lo e conferi-lo.

## O que há aqui

| Pasta | Conteúdo |
|---|---|
| `execucao/` | scripts `S00` a `S5`, IPCA mensal, revisão de valores e amostra de setembro. **Rode os scripts a partir desta pasta**: eles leem os CSVs pelo caminho relativo. |
| `documentacao/` | dicionário de dados e resultados esperados. |
| `resultados/` | tabelas derivadas, sem texto livre nem dados de fornecedores: identificadores dos 16.899 contratos DEMO, valores por cenário (A, B, C), séries anuais, resumos, métricas da verificação de setembro, 21 registros de medidas de inclusão, log do pipeline e linhas por arquivo anual. Permitem conferir os números do artigo sem refazer a base. |
| `postgresql/` | scripts da base relacional complementar (PostgreSQL 17). |

## Como reproduzir

1. **Obter os dados brutos** (arquivos anuais da fonte) — ver "Coleta" abaixo.
2. Instalar o DuckDB (testado com 2.0.1 e com a ferramenta de linha de comando 1.5.5; `TimeZone='UTC'`).
3. Salvar o arquivo coletado como `execucao/snapshot_fontes_v24_publico.parquet` (o `S00` lê esse nome).
4. Em um banco DuckDB vazio, na pasta `execucao/`, executar na ordem:

```text
.read S00_carregar_snapshot_v24.sql
.read S0_pipeline_reprodutivel_v24_congelado_REVISADO.sql
.read S1_verificacao_setembro_v24.sql
.read S1C_sobreposicao_desenvolvimento.sql
.read S1A_sorteio_amostra_setembro.sql
.read S01_carregar_ipca_v24.sql
.read S2_series_anuais_financeiras_v24_REVISADO.sql
.read S3_medidas_inclusao.sql
.read S4_sensibilidade_valores.sql
.read S4B_cenarios_ABC.sql
.read S5_numeros_do_texto.sql
```

Sensibilidade à deduplicação, em **outro** banco vazio: `S00`, `S0_sensibilidade_dedup_ASC`, `S01`, `S2`, `S4B`. Sensibilidade à grafia, em **outro** banco vazio: `S00` e `S0_sensibilidade_grafia_hifen`.

5. Comparar a saída com `documentacao/RESULTADOS_ESPERADOS_V24.md` (por exemplo: 980.614 linhas brutas, 712.582 contratos deduplicados, 712.011 na base final, 16.899 contratos DEMO).

## Coleta

- **Fonte:** Repositório de Dados Abertos do Governo Federal, SEGES, ComprasNet Contratos, séries anuais: https://repositorio.dados.gov.br/seges/comprasnet_contratos/anual/
- **Snapshot de referência (DuckDB):** reúne os seis arquivos anuais de contratos, um por ano de 2021 a 2026, no formato `https://repositorio.dados.gov.br/seges/comprasnet_contratos/anual/AAAA/comprasnet-contratos-anual-contratos-AAAA.csv`. Foi carregado em 22/09/2026 e congelado nessa data. Cada linha traz quatro colunas de procedência: `source_year`, `source_file`, `source_url` e `loaded_at`; as demais colunas são as do arquivo original (ver `documentacao/DICIONARIO_DADOS_V24.csv`).
- **Linhas por arquivo anual no snapshot** (conferência após refazer): 2021: 107.720; 2022: 94.536; 2023: 120.468; 2024: 170.171; 2025: 280.026; 2026: 207.693; total 980.614.
- **Para refazer:** baixar os seis arquivos, acrescentar as quatro colunas de procedência, empilhar as linhas e salvar como `execucao/snapshot_fontes_v24_publico.parquet`. O script de carga original não foi preservado; o procedimento acima resulta dos metadados do próprio snapshot.
- **Base relacional complementar (PostgreSQL 17, pgAdmin 4):** a pasta `postgresql/` traz os scripts que baixam os arquivos `*-latest.csv` da mesma fonte e criam o banco `comprasnet` (14 tabelas e views). Ver `postgresql/LEIA-ME.txt`. Os arquivos de dados não foram incluídos. Essa base foi carregada com a versão de julho de 2026 dos arquivos e é independente dos números do snapshot.
## Limites da reprodução

- O snapshot de referência foi congelado em 22/09/2026. Fontes administrativas são atualizadas: **uma nova coleta pode não gerar arquivos idênticos e, portanto, nem os mesmos números**. A reprodução é do método; a conferência exata exige o arquivo original.
- O snapshot não é distribuído porque os arquivos de origem contêm dados pessoais em campos de texto livre (nomes, matrículas e telefones de agentes públicos). Os dados são os mesmos do portal de dados abertos, de onde podem ser obtidos; o snapshot é mantido pelos autores.
- O classificador DEMO v24 não passou por validação humana independente documentada. Ver as limitações no artigo.
- `execucao/amostra_setembro_v24.csv` traz o texto de objetos de contratos públicos; segundo os autores, não contém dados pessoais.





