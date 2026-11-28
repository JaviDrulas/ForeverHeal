# Relevo — ForeverHeal (2026-11-28, M0 cerrado)

## Hecho
- M0 completo y probado por Javi en el juego: el addon carga, el clic sobre el marco seguro
  cura, la barra de vida (valor secreto) se pinta bien, sin errores Lua.
- Resultados de la sonda en `docs/API-FOREVER.md`. Lo clave:
  - Vida siempre secreta (incluso fuera de combate): solo pintar.
  - Aggro (`UnitThreatSituation`) y rango de hechizo (`C_Spell.IsSpellInRange`) legibles en combate.
  - Auras: en combate `GetAuraDataByIndex` da error por taint → M3 debe buscar otra vía.
  - Forever usa IDs de hechizo de Classic (2050, 2054, 2061, 2060, 139).

## Siguiente: M1 (marcos de grupo, 4-6 h)
Ver `docs/PLAN.md` §2-3: `SecureGroupHeaderTemplate` para 5, nombre + color de clase + barra,
muerto/desconectado, click-cast configurable (botón × Mayús/Ctrl/Alt) por `/fh`, guardado.
Separar `Display.lua` de `Frames.lua`/`ClickCast.lua`. El marco de prueba de M0 se retira.

## Notas
- Gate: `tools\validate.ps1` (revisor propio con luaparse; luacheck opcional, su descarga se bloqueó).
- Repo sin remoto: commits locales. Falta que Javi diga si quiere remoto en GitHub.
