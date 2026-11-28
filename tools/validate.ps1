# Gate de ForeverHeal: comprueba el addon antes de dar nada por hecho.
#  1. El .toc solo lista ficheros que existen.
#  2. Ningun .lua/.toc lleva BOM (el juego no lo necesita y ensucia diffs).
#  3. Revisor propio (tools/lint.mjs): sintaxis Lua 5.1 + globales desconocidas.
#  4. luacheck, solo si esta instalado (en PATH o en tools\bin\luacheck.exe).
# Uso: powershell -File tools\validate.ps1   (sale con codigo 1 si algo falla)
$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
$addon = Join-Path $repo "ForeverHeal"
$fail = 0

# 1. Ficheros del .toc
$toc = Join-Path $addon "ForeverHeal.toc"
foreach ($line in Get-Content $toc) {
    $l = $line.Trim()
    if ($l -eq "" -or $l.StartsWith("#")) { continue }
    if (-not (Test-Path (Join-Path $addon $l))) {
        Write-Host "toc: no existe $l"; $fail = 1
    }
}

# 2. BOM
Get-ChildItem $addon -Recurse -Include *.lua, *.toc | ForEach-Object {
    $b = [System.IO.File]::ReadAllBytes($_.FullName)
    if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {
        Write-Host "BOM: $($_.FullName)"; $fail = 1
    }
}

# 3. Revisor propio
$nodeDir = Join-Path $PSScriptRoot "node"
if (-not (Test-Path (Join-Path $nodeDir "node_modules\luaparse"))) {
    Push-Location $nodeDir; npm ci --silent; Pop-Location
}
node (Join-Path $PSScriptRoot "lint.mjs") $addon
if ($LASTEXITCODE -ne 0) { $fail = 1 }

# 4. luacheck opcional
$lc = Get-Command luacheck -ErrorAction SilentlyContinue
$lcPath = if ($lc) { $lc.Source } else { Join-Path $PSScriptRoot "bin\luacheck.exe" }
if (Test-Path $lcPath) {
    & $lcPath $addon --config (Join-Path $repo ".luacheckrc")
    if ($LASTEXITCODE -ne 0) { $fail = 1 }
} else {
    Write-Host "luacheck no instalado: se omite (opcional)."
}

if ($fail) { Write-Host "GATE: ROJO"; exit 1 }
Write-Host "GATE: VERDE"
