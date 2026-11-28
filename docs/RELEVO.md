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
- **Banda: probada por Javi, OK.** M1 cerrado.

## Falta
1. M1 cerrado. **Siguiente (decisión de Javi, 2026-11-28): el menú radial de habilidades**
   (idea de §8): mantener/pulsar sobre un marco de Blizzard abre una rueda de hechizos y se
   elige uno. Es lo principal del addon; M2 original (marcos propios) queda aparcado.
   - Presentar plan antes de programar. Restricción clave: en combate solo se pueden
     mostrar/ocultar/mover marcos seguros desde código "restringido" (SecureHandler*,
     `WrapScript`, atributos `_onclick`/`_onstate`); la rueda tiene que ser de botones
     seguros y la unidad tiene que pasarse en ese entorno. Hacer una sonda pequeña primero.
   - Hechizos de la rueda: por clase, en datos (como las asignaciones de M1).
   - **Diseño decidido (PLAN §10): anillos.** Sonda escrita (`/fh wheeltest`, commit c8f7002);
     espera la prueba de Javi (`docs/PRUEBA-RUEDA.md`), resultado con `node tools/read-probe.mjs`.
2. Para más adelante (Javi le da vueltas): marcos propios por grupo, quizá en formato circular.
2. Riesgos a vigilar: nombres de marcos distintos en Forever, choque con el click-casting
   del juego (`C_ClickBindings`), "acción bloqueada" por taint.
3. Después: M2 (ventana de opciones) o empezar a explorar §8 (qué lo hace diferente).

## Notas
- Remoto: GitHub privado JaviDrulas/ForeverHeal (push tras cada commit en verde).
