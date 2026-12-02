<#
.SYNOPSIS
  Roda os scripts 01..06 na ordem (atalho para quem nao quer executar um por um).

.DESCRIPTION
  Pre-requisitos: PostgreSQL instalado (psql.exe). Se faltar algum CSV na pasta "dados", ele baixa sozinho
  (chama baixar_dados.ps1) antes de mexer no banco.
  Se preferir entender cada passo, rode os .sql manualmente seguindo a secao "PARA QUEM E DA TI" do LEIA-ME.txt.
  Pode ser chamado de qualquer pasta: ele usa a pasta pai de "sistema" como pasta de trabalho.

.EXAMPLE
  .\instalar.ps1                       # pergunta a senha do usuario postgres
.EXAMPLE
  .\instalar.ps1 -SenhaPostgres 'xxx' -Porta 5433 -SemCarga   # so cria usuario/banco/tabelas
#>
param(
    [string]$PgBin,   # se omitido, usa a versao mais nova em C:\Program Files\PostgreSQL
    [string]$Servidor       = 'localhost',
    [int]   $Porta          = 5432,
    [string]$SuperUsuario   = 'postgres',
    [string]$SenhaPostgres,
    [string]$SenhaApp       = 'comprasnet_app_dev',
    [string]$SenhaLeitura   = 'comprasnet_leitura_dev',
    [switch]$SemCarga,
    [switch]$SemViews
)

$ErrorActionPreference = 'Stop'
# Mostra acentos corretamente (o psql responde em UTF-8; sem isso o console exibe texto quebrado)
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$raiz = Split-Path $PSScriptRoot -Parent   # pasta do projeto (onde fica "dados"); os .sql ficam em "sistema"
Set-Location $raiz
if (-not $PgBin) {
    $achou = Get-ChildItem 'C:\Program Files\PostgreSQL' -Directory -ErrorAction SilentlyContinue |
             Where-Object { Test-Path (Join-Path $_.FullName 'bin\psql.exe') } |
             Sort-Object { [int]($_.Name -replace '\D','') } -Descending | Select-Object -First 1
    if ($achou) { $PgBin = Join-Path $achou.FullName 'bin' }
}
if (-not $PgBin -or -not (Test-Path (Join-Path $PgBin 'psql.exe'))) {
    throw "psql.exe nao encontrado. De duplo clique em INSTALAR_TUDO.bat (ele instala o PostgreSQL) ou informe a pasta bin com -PgBin."
}
$psql = Join-Path $PgBin 'psql.exe'
Write-Host "Usando psql em: $PgBin" -ForegroundColor DarkGray

# Confere os CSVs ANTES de mexer no banco (o passo 04 esvazia as tabelas; nao pode falhar no meio por falta de arquivo)
if (-not $SemCarga) {
    $nomes = 'contratos','contratos-empenhos','cronogramas','despesas_acessorias','empenhos','empenhos-dwtg',
             'faturas','garantias','historicos','itens','prepostos','responsaveis','rp','terceirizados'
    $faltam = { $nomes | Where-Object {
        $f = Join-Path $raiz "dados\comprasnet-contratos-anual-$_-latest.csv"
        -not (Test-Path $f) -or (Get-Item $f).Length -lt 100 } }
    $lista = @(& $faltam)
    if ($lista.Count -gt 0) {
        Write-Host "`nFaltam $($lista.Count) de $($nomes.Count) arquivos de dados na pasta 'dados'. Baixando do site do governo" -ForegroundColor Yellow
        Write-Host "(ate ~1,7 GB; precisa de internet; pode demorar; se a conexao cair, ele tenta de novo sozinho)..." -ForegroundColor Yellow
    }
    # Sempre chama o baixar_dados: ele pula o que ja esta completo (compara o tamanho com o servidor),
    # retoma arquivos pela metade e, sem internet, mantem o que ja existe.
    & (Join-Path $PSScriptRoot 'baixar_dados.ps1')
    $lista = @(& $faltam)
    if ($lista.Count -gt 0) { throw "Ainda faltam arquivos em 'dados': $($lista -join ', '). Verifique a internet e tente de novo." }
    Write-Host "Arquivos de dados: OK ($($nomes.Count) de $($nomes.Count))" -ForegroundColor DarkGray
}

if (-not $SenhaPostgres) {
    $sec = Read-Host "Senha do usuario '$SuperUsuario' do PostgreSQL" -AsSecureString
    $SenhaPostgres = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
}

function Rodar([string]$usuario, [string]$senha, [string]$banco, [string]$arquivo, [string[]]$extra = @()) {
    Write-Host "`n>>> $arquivo  (como $usuario)" -ForegroundColor Cyan
    $env:PGPASSWORD = $senha
    $env:PGCLIENTENCODING = 'UTF8'
    & $psql -h $Servidor -p $Porta -U $usuario -d $banco -v ON_ERROR_STOP=1 @extra -f (Join-Path $PSScriptRoot $arquivo)
    if ($LASTEXITCODE -ne 0) { throw "Falhou em $arquivo (psql saiu com $LASTEXITCODE)" }
}

try {
    Rodar $SuperUsuario $SenhaPostgres 'postgres' '01_criar_usuario_e_banco.sql' @('-v', "senha_app=$SenhaApp", '-v', "senha_leitura=$SenhaLeitura")
    Rodar 'comprasnet_app' $SenhaApp 'comprasnet' '02_criar_tabelas.sql'
    if (-not $SemCarga) {
        Rodar 'comprasnet_app' $SenhaApp 'comprasnet' '03_criar_staging.sql'
        Rodar 'comprasnet_app' $SenhaApp 'comprasnet' '04_carga_csv.sql'
        Rodar 'comprasnet_app' $SenhaApp 'comprasnet' '05_indices_e_chaves.sql'
        if (-not $SemViews) { Rodar 'comprasnet_app' $SenhaApp 'comprasnet' '06_views.sql' }
    }
    Write-Host "`nPronto! Conecte com:  psql -h $Servidor -p $Porta -U comprasnet_leitura -d comprasnet" -ForegroundColor Green
}
finally {
    Remove-Item Env:\PGPASSWORD -ErrorAction SilentlyContinue
    Remove-Item Env:\PGCLIENTENCODING -ErrorAction SilentlyContinue
}
