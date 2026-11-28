# Relevo — ForeverHeal (2026-11-28, M1 en código)

## Hecho
- M0 cerrado (resultados en `docs/API-FOREVER.md`).
- Decisión de M1 (PLAN §7b): click-casting sobre los marcos de Blizzard, sin marcos propios.
- M1 escrito: `Frames.lua` (descubre CompactPartyFrameMember1-5, CompactRaidFrame1-40,
  CompactRaidGroupXMemberY, PartyFrame.MemberFrame1-4; gancho a CompactUnitFrame_SetUpFrame
  que solo re-escanea por nombre), `ClickCast.lua` (asignaciones por clase → atributos
  `<mods>-type<N>`/`spell<N>`; al quitar, vuelve lo de Blizzard), comandos `/fh bind|unbind|
  list|reset|frames|probe`. Marco de prueba de M0 retirado. Gate en verde.

## Resultado de la prueba (Javi, 2026-11-28)
- **Party: funciona perfectamente.** Todas las asignaciones lanzan su hechizo sobre los marcos
  de Blizzard, sin errores.
- Sin probar: banda (raid) y `/fh frames` estando en grupo (no lo ejecutó en grupo).

## Falta
1. Cerrar M1 del todo: probar en banda y ejecutar `/fh frames` en grupo/banda (unos 10 min de Javi).
2. Riesgos a vigilar: nombres de marcos distintos en Forever, choque con el click-casting
   del juego (`C_ClickBindings`), "acción bloqueada" por taint.
3. Después: M2 (ventana de opciones) o empezar a explorar §8 (qué lo hace diferente).

## Notas
- Repo sin remoto: commits locales.
