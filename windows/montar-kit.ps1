# Monta o Papiro para Mac a partir do casca.zip baixado do GitHub.
param([string]$Zip, [string]$Web)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot
if (-not $Web) { $Web = Join-Path $raiz 'telas' }
if (-not $Zip) {
  $achado = Get-ChildItem (Join-Path $env:USERPROFILE 'Downloads') -Filter 'casca*.zip' -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if (-not $achado) { throw 'Nao encontrei casca.zip na pasta Downloads.' }
  $Zip = $achado.FullName
}
$trabalho = Join-Path ([IO.Path]::GetTempPath()) ('papiro-' + [Guid]::NewGuid().ToString('N'))
Expand-Archive -LiteralPath $Zip -DestinationPath $trabalho
$saida = Join-Path $raiz ('saida-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
& (Join-Path $PSScriptRoot 'montar-mac.ps1') -Casca (Join-Path $trabalho 'Papiro.app') -Web $Web -Saida $saida
Write-Host ''
Write-Host "Pronto: $saida\Papiro-mac.zip"
