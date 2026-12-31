# Compacta Papiro.app preservando a permissao de execucao do macOS (sem programas extras).
param([Parameter(Mandatory)][string]$App, [Parameter(Mandatory)][string]$Zip)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression

$raiz = Get-Item -LiteralPath $App
$base = $raiz.Parent.FullName.TrimEnd('\').Length + 1
$destino = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Zip)
$itens = @($raiz) + @(Get-ChildItem -LiteralPath $raiz.FullName -Recurse -Force | Sort-Object FullName)

$fluxo = [IO.File]::Open($destino, [IO.FileMode]::CreateNew)
$arquivo = New-Object IO.Compression.ZipArchive($fluxo, [IO.Compression.ZipArchiveMode]::Create)
try {
  foreach ($item in $itens) {
    $nome = $item.FullName.Substring($base).Replace('\', '/')
    if ($item.PSIsContainer) {
      $entrada = $arquivo.CreateEntry($nome + '/')
      $entrada.ExternalAttributes = 0x41ED0000          # pasta 0755
    } else {
      $entrada = $arquivo.CreateEntry($nome, [IO.Compression.CompressionLevel]::Optimal)
      if ($nome -match '/Contents/MacOS/[^/]+$') { $entrada.ExternalAttributes = 0x81ED0000 }  # executavel 0755
      else { $entrada.ExternalAttributes = 0x81A40000 }  # arquivo 0644
      $saida = $entrada.Open()
      $dados = [IO.File]::ReadAllBytes($item.FullName)
      $saida.Write($dados, 0, $dados.Length)
      $saida.Dispose()
    }
  }
} finally { $arquivo.Dispose(); $fluxo.Dispose() }

# O macOS so respeita as permissoes se o ZIP se declarar criado em Unix.
$bytes = [IO.File]::ReadAllBytes($destino)
$fim = $bytes.Length - 22
if ([BitConverter]::ToUInt32($bytes, $fim) -ne 0x06054b50) { throw 'ZIP inesperado.' }
$total = [BitConverter]::ToUInt16($bytes, $fim + 10)
$pos = [int][BitConverter]::ToUInt32($bytes, $fim + 16)
for ($i = 0; $i -lt $total; $i++) {
  if ([BitConverter]::ToUInt32($bytes, $pos) -ne 0x02014b50) { throw 'ZIP inesperado.' }
  $bytes[$pos + 5] = 3
  $pos += 46 + [BitConverter]::ToUInt16($bytes, $pos + 28) + [BitConverter]::ToUInt16($bytes, $pos + 30) + [BitConverter]::ToUInt16($bytes, $pos + 32)
}
[IO.File]::WriteAllBytes($destino, $bytes)
Write-Host "OK $destino ($total entradas)"
