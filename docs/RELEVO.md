# Relevo — ForeverHeal (2026-11-28, tras M0 en código)

## Hecho
- M0 escrito: `ForeverHeal/` (toc 16001, Core, Config, Probe, Locales es/en), enlazado al
  juego con junction (`tools/link-addon.ps1`, ya ejecutado).
- Marco seguro de prueba sobre `player`: clic izq. = primera cura conocida de la clase
  (candidatos por ID en `Config.lua`), clic der. = seleccionar. Barra de vida vía StatusBar
  dentro de pcall (roja si falla).
- `/fh probe` + sonda automática al entrar en combate (una por sesión) → `ForeverHealDB.probes`.
- Gate `tools/validate.ps1`: toc, BOM, `tools/lint.mjs` (luaparse: sintaxis 5.1 + globales
  desconocidas, lista en `tools/wow-globals.txt`) y luacheck solo si existe.
- `tools/read-probe.mjs` imprime las sondas en Markdown.

## Qué falta para cerrar M0
1. Javi hace la prueba en el juego (pasos en `docs/API-FOREVER.md`, unos 10 min).
2. Con `node tools/read-probe.mjs`, rellenar la tabla de resultados de `docs/API-FOREVER.md`
   y ajustar los IDs candidatos de `Config.lua` a los que existan.
3. Después: M1 (marcos de grupo con `SecureGroupHeaderTemplate`, click-cast configurable).

## Notas
- Descargar `luacheck.exe` lo bloqueó el clasificador de permisos; por eso el revisor propio.
- Repo sin remoto: commits locales. Falta que Javi diga si quiere remoto en GitHub.
