# Enlaza la carpeta ForeverHeal\ del repo dentro de los AddOns del juego (junction),
# para editar aqui y ver el cambio en el juego con /reload.
# Uso: powershell -File tools\link-addon.ps1 [-GameDir "D:\Wow\World of Warcraft\_forever_"]
param([string]$GameDir = "D:\Wow\World of Warcraft\_forever_")
$ErrorActionPreference = "Stop"
$src = Join-Path (Split-Path -Parent $PSScriptRoot) "ForeverHeal"
$addons = Join-Path $GameDir "Interface\AddOns"
$dst = Join-Path $addons "ForeverHeal"

if (-not (Test-Path $addons)) { throw "No existe $addons" }
if (Test-Path $dst) {
    $item = Get-Item $dst -Force
    if ($item.LinkType -eq "Junction") {
        Write-Host "Ya enlazado: $dst -> $($item.Target)"; exit 0
    }
    throw "$dst ya existe y NO es un enlace. Muevelo o borralo a mano antes."
}
cmd /c mklink /J "$dst" "$src" | Out-Null
Write-Host "Enlazado: $dst -> $src"
