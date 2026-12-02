<#
.SYNOPSIS
  Instala o PostgreSQL no Windows (silencioso), via winget.

.DESCRIPTION
  - Precisa de permissao de ADMINISTRADOR: se voce nao abriu como administrador, o proprio script reabre
    pedindo a permissao (clique em SIM).
  - Instala o pacote oficial PostgreSQL.PostgreSQL.<versao> do winget (instalador da EDB), com servidor,
    ferramentas de linha de comando (psql) e pgAdmin, como servico do Windows na porta escolhida.
  - Se o PostgreSQL ja estiver instalado, nao faz nada.
  - Depois de instalar, rode .\instalar.ps1 (cria o banco e carrega os dados).

  Se o winget nao existir na sua maquina, baixe o instalador em
  https://www.postgresql.org/download/windows/ , instale normalmente e anote a senha do usuario postgres.

.EXAMPLE
  .\instalar_postgres.ps1                          # pergunta a senha que voce quer para o usuario postgres
.EXAMPLE
  .\instalar_postgres.ps1 -SenhaPostgres 'Senha123' -Versao 17 -Porta 5432
#>
param(
    [int]   $Versao = 17,
    [int]   $Porta  = 5432,
    [string]$SenhaPostgres,
    [switch]$Encadeado    # usado pelo tudo.ps1: nao mostra o "proximo passo" no final
)

$ErrorActionPreference = 'Stop'

# 1) Administrador? ------------------------------------------------------------------
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    # Reabre este mesmo script numa janela de administrador (o Windows mostra a pergunta "Permitir?").
    Write-Host "Pedindo permissao de administrador ao Windows... clique em SIM na janela que vai aparecer." -ForegroundColor Yellow
    $reabrir = "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$PSCommandPath`" -Versao $Versao -Porta $Porta"
    Start-Process powershell -Verb RunAs -ArgumentList $reabrir
    return
}

# 2) Ja instalado? ----------------------------------------------------------------------
$jaTem = Get-ChildItem 'C:\Program Files\PostgreSQL' -Directory -ErrorAction SilentlyContinue |
         Where-Object { Test-Path (Join-Path $_.FullName 'bin\psql.exe') } | Sort-Object { [int]($_.Name -replace '\D','') } -Descending
if ($jaTem) {
    Write-Host "PostgreSQL ja instalado em: $($jaTem[0].FullName)" -ForegroundColor Yellow
    Write-Host "Nada a fazer. Proximo passo: .\instalar.ps1" -ForegroundColor Green
    return
}

# 3) winget disponivel? -------------------------------------------------------------------
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget nao encontrado. Baixe o instalador em https://www.postgresql.org/download/windows/ e instale manualmente."
}

# 4) Senha do superusuario ------------------------------------------------------------------
if (-not $SenhaPostgres) {
    $s1 = Read-Host "Escolha a senha do usuario 'postgres' (guarde-a!)" -AsSecureString
    $s2 = Read-Host "Repita a senha" -AsSecureString
    $p1 = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s1))
    $p2 = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s2))
    if ($p1 -ne $p2) { throw "As senhas nao conferem." }
    $SenhaPostgres = $p1
}
if ($SenhaPostgres.Length -lt 4)  { throw "Senha muito curta." }
if ($SenhaPostgres -match '["`]') { throw "Nao use aspas duplas nem crase na senha (atrapalham a instalacao silenciosa)." }

# 5) Instala ----------------------------------------------------------------------------------
Write-Host "`nInstalando PostgreSQL $Versao (pode levar alguns minutos)..." -ForegroundColor Cyan
$override = "--mode unattended --unattendedmodeui none --superpassword `"$SenhaPostgres`" --serverport $Porta"
winget install -e --id "PostgreSQL.PostgreSQL.$Versao" --accept-package-agreements --accept-source-agreements --override $override
if ($LASTEXITCODE -ne 0) { throw "winget terminou com erro ($LASTEXITCODE)." }

# 6) Verifica ---------------------------------------------------------------------------------------
$bin = "C:\Program Files\PostgreSQL\$Versao\bin"
$psql = Join-Path $bin 'psql.exe'
if (-not (Test-Path $psql)) { throw "Instalou, mas nao achei $psql. Confira a pasta C:\Program Files\PostgreSQL." }

$env:PGPASSWORD = $SenhaPostgres
try {
    $ok = $false
    for ($i = 0; $i -lt 15 -and -not $ok; $i++) {
        $v = & $psql -h localhost -p $Porta -U postgres -d postgres -Atc 'select version()' 2>$null
        if ($LASTEXITCODE -eq 0) { $ok = $true; Write-Host "`n$v" -ForegroundColor Green } else { Start-Sleep -Seconds 2 }
    }
    if (-not $ok) { throw "PostgreSQL instalado, mas nao respondeu na porta $Porta. Verifique o servico 'postgresql-x64-$Versao' em services.msc." }
}
finally { Remove-Item Env:\PGPASSWORD -ErrorAction SilentlyContinue }

# 7) psql no PATH do usuario (opcional, conveniencia) ------------------------------------------------
$pathUser = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($pathUser -notlike "*$bin*") {
    [Environment]::SetEnvironmentVariable('Path', ($pathUser.TrimEnd(';') + ";$bin"), 'User')
    Write-Host "Pasta bin adicionada ao PATH do usuario (vale para novas janelas do PowerShell)." -ForegroundColor DarkGray
}

Write-Host "`nPostgreSQL $Versao pronto (porta $Porta)." -ForegroundColor Green
if (-not $Encadeado) {
    Write-Host "Proximo passo: de duplo clique em INSTALAR_TUDO.bat (informe a mesma senha do postgres)."
    if ($Porta -ne 5432) { Write-Host "Atencao: a porta nao e a padrao; rode sistema\instalar.ps1 -Porta $Porta" }
}
