# Monta o Papiro para Mac no Windows: insere as telas, assina (ad-hoc) e compacta.
param(
  [Parameter(Mandatory)][string]$Casca,   # pasta Papiro.app sem assinatura final
  [Parameter(Mandatory)][string]$Web,     # pasta com as telas (index.html na raiz)
  [Parameter(Mandatory)][string]$Saida    # pasta de saida (deve estar vazia ou nao existir)
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$versao = '0.29.0'
$sha = '54bb500e2da7a8de02fcae0f331d1cac6e6d7173b4281042ff9c528ba3159aaa'

if (-not (Test-Path (Join-Path $Casca 'Contents/MacOS/Papiro'))) { throw "Casca invalida: $Casca" }
if (-not (Test-Path (Join-Path $Web 'index.html'))) { throw "Pasta de telas sem index.html: $Web" }
if ((Test-Path $Saida) -and (Get-ChildItem $Saida -Force)) { throw "A pasta de saida nao esta vazia: $Saida" }
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Node.js nao encontrado.' }

$cache = Join-Path $env:LOCALAPPDATA "Papiro\rcodesign-$versao"
$exe = Join-Path $cache "apple-codesign-$versao-x86_64-pc-windows-msvc\rcodesign.exe"
if (-not (Test-Path $exe)) {
  New-Item -ItemType Directory -Force $cache | Out-Null
  $zip = Join-Path $cache 'rcodesign.zip'
  Invoke-WebRequest "https://github.com/indygreg/apple-platform-rs/releases/download/apple-codesign%2F$versao/apple-codesign-$versao-x86_64-pc-windows-msvc.zip" -OutFile $zip
  if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $sha) { Remove-Item $zip; throw 'O rcodesign baixado nao confere com o hash esperado.' }
  Expand-Archive $zip $cache -Force
}

New-Item -ItemType Directory -Force $Saida | Out-Null
$app = Join-Path $Saida 'Papiro.app'
Copy-Item $Casca $app -Recurse
$destino = Join-Path $app 'Contents/Resources/web'
if (Test-Path $destino) { throw 'A casca ja contem telas.' }
New-Item -ItemType Directory -Force (Split-Path $destino) | Out-Null
Copy-Item $Web $destino -Recurse

& $exe sign $app
if ($LASTEXITCODE -ne 0) { throw 'Falha na assinatura.' }
node (Join-Path $PSScriptRoot '../tools/zip-app.js') $app (Join-Path $Saida 'Papiro-mac.zip')
if ($LASTEXITCODE -ne 0) { throw 'Falha ao compactar.' }
