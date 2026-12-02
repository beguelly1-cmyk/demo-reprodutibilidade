<#
.SYNOPSIS
  Faz TUDO em sequencia: instala o PostgreSQL (se faltar), baixa os CSVs (se faltarem),
  cria usuario/banco/tabelas e carrega os dados.

.DESCRIPTION
  E o que o INSTALAR_TUDO.bat chama. Sao 3 etapas, e cada uma so faz o que ainda falta:
    1) PostgreSQL nao instalado?  -> instala (pede permissao de administrador e uma senha nova)
    2) CSVs faltando em "dados"?  -> baixa do site do governo
    3) cria o banco e carrega     -> chama instalar.ps1 (pede a senha do PostgreSQL se ainda nao foi informada)

.EXAMPLE
  .\tudo.ps1
.EXAMPLE
  .\tudo.ps1 -Porta 5433 -SenhaPostgres 'xxx'
#>
param(
    [int]   $Porta    = 5432,
    [string]$Servidor = 'localhost',
    [string]$PgBin,
    [string]$SenhaPostgres
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}

function AcharPgBin {
    $x = Get-ChildItem 'C:\Program Files\PostgreSQL' -Directory -ErrorAction SilentlyContinue |
         Where-Object { Test-Path (Join-Path $_.FullName 'bin\psql.exe') } |
         Sort-Object { [int]($_.Name -replace '\D','') } -Descending | Select-Object -First 1
    if ($x) { Join-Path $x.FullName 'bin' } else { $null }
}
function LerSenha([string]$pergunta) {
    $s = Read-Host $pergunta -AsSecureString
    [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))
}

Write-Host "`n=== Projeto Benites: instalacao completa ===" -ForegroundColor Cyan

# ---- Etapa 1: PostgreSQL ---------------------------------------------------------------
if (-not $PgBin) { $PgBin = AcharPgBin }
if ($PgBin -and (Test-Path (Join-Path $PgBin 'psql.exe'))) {
    Write-Host "[1/3] PostgreSQL ja instalado - pulando." -ForegroundColor Green
}
else {
    Write-Host "[1/3] PostgreSQL nao encontrado: vai ser instalado agora." -ForegroundColor Yellow
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $admin = (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $admin) {
        # Reabre este mesmo script como administrador (o Windows mostra "Permitir?"). Tudo continua la.
        Write-Host "Precisa de permissao de administrador. Clique em SIM na janela do Windows e continue na janela nova." -ForegroundColor Yellow
        Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$PSCommandPath`" -Porta $Porta -Servidor $Servidor"
        return
    }
    if (-not $SenhaPostgres) {
        Write-Host "Escolha uma senha para o PostgreSQL e GUARDE-A (anote num papel). Ao digitar nada aparece na tela - e normal." -ForegroundColor Yellow
        $p1 = LerSenha 'Nova senha do PostgreSQL'
        $p2 = LerSenha 'Repita a senha'
        if ($p1 -ne $p2) { throw "As senhas nao conferem. Rode de novo." }
        $SenhaPostgres = $p1
    }
    & (Join-Path $PSScriptRoot 'instalar_postgres.ps1') -Porta $Porta -SenhaPostgres $SenhaPostgres -Encadeado
    $PgBin = AcharPgBin
    if (-not $PgBin) { throw "O PostgreSQL foi instalado, mas nao achei o psql.exe em C:\Program Files\PostgreSQL." }
}

# ---- Etapas 2 e 3: CSVs (se faltarem) + banco + carga: o instalar.ps1 cuida dos dois ------------
Write-Host "[2/3] Dados e [3/3] banco: conferindo os arquivos e carregando..." -ForegroundColor Cyan
$args2 = @{ Porta = $Porta; Servidor = $Servidor; PgBin = $PgBin }
if ($SenhaPostgres) { $args2['SenhaPostgres'] = $SenhaPostgres }
& (Join-Path $PSScriptRoot 'instalar.ps1') @args2
