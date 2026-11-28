# Relevo — ForeverHeal (2026-11-28)

## Hecho
- `docs/PLAN.md`: viabilidad (sí se puede), hitos M0–M4, estructura, pruebas, riesgos,
  prohibiciones y decisiones de Javi (§7). Léelo entero antes de empezar.
- Aún no hay ni una línea de código del addon.

## Qué toca ahora: hito M0 (sonda), 1-2 h
1. Crear `ForeverHeal/ForeverHeal.toc` (Interface `16001`) y un `Core.lua` mínimo.
2. Un marco seguro (`SecureUnitButtonTemplate`) sobre `player` que lance una cura de
   sacerdote al clic. Confirmar el ID/nombre del hechizo en el cliente, no suponerlo.
3. Sonda: comando `/fh probe` que, dentro y fuera de combate, pruebe con `issecretvalue`
   qué devuelven `UnitHealth`, `UnitHealthMax`, `UnitHealthPercent`, auras
   (`C_UnitAuras`), `UnitThreatSituation`, `UnitInRange`, `C_Spell.IsSpellInRange`,
   `UnitGetIncomingHeals`, y lo guarde en SavedVariables para leerlo desde el repo.
4. `tools/link-addon.ps1`: junction desde
   `D:\Wow\World of Warcraft\_forever_\Interface\AddOns\ForeverHeal` a la carpeta
   `ForeverHeal\` del repo (la ruta existe y está confirmada por Javi).
5. `tools/validate.ps1` con luacheck (`.exe` suelto para Windows) como gate.
6. Javi prueba en el juego (`/reload`, `/console scriptErrors 1`, `/fh probe` solo y en
   combate) y con el resultado se rellena `docs/API-FOREVER.md`.

## Decisiones vigentes
- Sin librerías en el MVP; Lua puro.
- Clase inicial: sacerdote; asignaciones por clase en datos, no a fuego.
- MVP solo clics + modificadores; tecla sobre el marco en M4.
- No ocultar los marcos de Blizzard.
- Textos visibles en es + en desde el primer día.
- El "qué lo hace diferente" (§8 del plan) sigue abierto; no decidirlo en M0.

## Estado de la máquina
- Repo local sin remoto: commits locales, sin push. Preguntar a Javi si quiere crear el remoto.
- Nada instalado todavía (ni luacheck ni el junction).
- La parte de prueba dentro del juego solo puede hacerla Javi: dejarle los pasos exactos.
