<#
.SYNOPSIS
  Baixa os CSVs "latest" do repositorio Comprasnet Contratos para a pasta "dados" (ao lado de "sistema").

.DESCRIPTION
  Fonte: https://repositorio.dados.gov.br/seges/comprasnet_contratos/anual/
  Sao ~1,7 GB no total (o maior e cronogramas, ~630 MB).

  - Arquivo ja completo (mesmo tamanho do servidor): e pulado.
  - Download em andamento fica com a extensao .part e so vira .csv quando termina
    COMPLETO e com o tamanho certo. Assim nunca sobra um .csv pela metade.
  - Se a conexao cair ("Connection was reset"), tenta de novo sozinho, retomando de onde parou
    (ate 30 tentativas por arquivo).
  - Sem internet: arquivos que ja existem sao mantidos como estao.

.EXAMPLE
  .\baixar_dados.ps1
.EXAMPLE
  .\baixar_dados.ps1 -Somente contratos,faturas      # so alguns (a carga 04 precisa de TODOS)
#>
param(
    [string[]]$Somente,
    [string]  $UrlBase = 'https://repositorio.dados.gov.br/seges/comprasnet_contratos/anual',  # so muda em testes
    [int]     $MaxTentativas = 30,
    [int]     $EsperaSegundos = 5
)

$ErrorActionPreference = 'Stop'
$dest = Join-Path (Split-Path $PSScriptRoot -Parent) 'dados'   # pasta "dados" ao lado de "sistema"
New-Item -ItemType Directory -Force -Path $dest | Out-Null

$arquivos = @('contratos','contratos-empenhos','cronogramas','despesas_acessorias','empenhos','empenhos-dwtg',
              'faturas','garantias','historicos','itens','prepostos','responsaveis','rp','terceirizados')
if ($Somente) { $arquivos = $arquivos | Where-Object { $Somente -contains $_ } }

$semRede = $false   # vira $true na primeira falha de consulta; evita esperar timeout em cada arquivo
foreach ($nome in $arquivos) {
    $arq  = "comprasnet-contratos-anual-$nome-latest.csv"
    $url  = "$UrlBase/$arq"
    $out  = Join-Path $dest $arq
    $part = "$out.part"

    # tamanho no servidor (HEAD)
    $remoto = $null
    if (-not $semRede) {
        try { $remoto = [int64](Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing -TimeoutSec 20).Headers['Content-Length'] }
        catch { $semRede = $true; Write-Host "[aviso] nao consegui consultar o servidor ($($_.Exception.Message))" -ForegroundColor DarkYellow }
    }

    if (Test-Path $out) {
        $local = (Get-Item $out).Length
        if (-not $remoto) { Write-Host "[mantido]  $arq (sem como conferir o tamanho agora)" -ForegroundColor DarkGray; continue }
        if ($local -eq $remoto) { Write-Host "[ok]       $arq ja baixado" -ForegroundColor DarkGray; continue }
        if ($local -lt $remoto) {
            Write-Host "[incompleto] $arq ($([math]::Round($local/1MB,1)) de $([math]::Round($remoto/1MB,1)) MB) - retomando" -ForegroundColor Yellow
            Move-Item $out $part -Force      # .csv pela metade (versao antiga do script): continua de onde parou
        } else {
            Write-Host "[diferente] $arq - baixando de novo" -ForegroundColor Yellow
            Remove-Item $out -Force
        }
    }

    $mb = if ($remoto) { "$([math]::Round($remoto/1MB,1)) MB" } else { "tamanho desconhecido" }
    Write-Host "[baixando] $arq  ($mb)" -ForegroundColor Cyan
    $tentativa = 0
    while ($true) {
        # curl.exe vem com o Windows 10/11; -C - retoma o que ja esta no .part
        & curl.exe -L --fail -C - -o $part $url
        if ($LASTEXITCODE -eq 0) { break }
        $tentativa++
        if ($tentativa -ge $MaxTentativas) {
            throw "Nao consegui baixar $arq depois de $MaxTentativas tentativas (curl $LASTEXITCODE). Verifique a internet e rode de novo: o download continua de onde parou."
        }
        Write-Host "Conexao falhou (curl $LASTEXITCODE). Tentativa $($tentativa+1) de $MaxTentativas em $EsperaSegundos s - retomando de onde parou..." -ForegroundColor Yellow
        Start-Sleep -Seconds $EsperaSegundos
    }
    if ($remoto -and (Get-Item $part).Length -ne $remoto) {
        throw "$arq veio com tamanho diferente do servidor ($((Get-Item $part).Length) x $remoto). Rode de novo."
    }
    Move-Item $part $out -Force    # so agora o arquivo ganha o nome .csv (esta completo)
}
Write-Host "`nConcluido. Arquivos em: $dest" -ForegroundColor Green
