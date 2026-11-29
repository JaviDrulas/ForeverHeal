# Empaqueta el addon en un zip instalable por otra persona: dist\ForeverHeal-<version>.zip
# Dentro va la carpeta ForeverHeal\ tal cual (se descomprime en Interface\AddOns).
# Pasa el gate antes; si esta en rojo, no empaqueta.
# Uso: powershell -File tools\package.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$addon = Join-Path $root "ForeverHeal"

& powershell -NoProfile -File (Join-Path $PSScriptRoot "validate.ps1")
if ($LASTEXITCODE -ne 0) { throw "Gate en rojo: no se empaqueta." }

$toc = Get-Content (Join-Path $addon "ForeverHeal.toc")
$line = $toc | Where-Object { $_ -match '^##\s*Version:\s*(\S+)' } | Select-Object -First 1
if (-not $line) { throw "El .toc no tiene '## Version:'" }
$version = [regex]::Match($line, '^##\s*Version:\s*(\S+)').Groups[1].Value

$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force $dist | Out-Null
$zip = Join-Path $dist "ForeverHeal-$version.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $addon -DestinationPath $zip
Write-Host "Zip listo: $zip"
Write-Host "Instalar: descomprimir dentro de <juego>\_forever_\Interface\AddOns (queda AddOns\ForeverHeal\ForeverHeal.toc)."
