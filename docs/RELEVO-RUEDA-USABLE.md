# Relevo — rueda: atenuar hechizos que no se pueden lanzar (2026-12-01)

## Contexto
- Hechizos nuevos de Forever ya en Ranks.lua (commits 653b2f4, 8cd142c; ver RELEVO-HECHIZOS-FOREVER.md).
  Javi los está probando con /fh spells y /fh test <clase>; si /fh spells marca IDs que no existen
  (p. ej. Tranquilidad 740/8918/9862/9863, sin comprobar) o rangos de Plan de contingencia R3-R5 mal
  ordenados, corregirlos primero.
- Petición de Javi: al abrir la rueda, que los hechizos que no puedes lanzar se vean distintos.

## Plan (aprobado en idea por Javi; ~1-2 h)
1. Sonda primero: comprobar en combate y fuera si `C_Spell.IsSpellUsable(id)` (usable, noMana) y
   `C_Spell.GetSpellCooldown(id)` dan valores legibles o secretos (`issecretvalue`). Ampliar Probe.lua
   (/fh probe) y apuntar el resultado en docs/API-FOREVER.md. `C_Spell.IsSpellInRange` ya se sabe legible.
2. En Wheel.lua, al abrir/refrescar la rueda, por cada icono:
   - sin maná (noMana) → teñido azul (SetVertexColor 0.3,0.3,0.8), como las barras de Blizzard;
   - no usable por otra cosa → gris (SetDesaturated);
   - en reutilización → marco Cooldown (CooldownFrameTemplate) con el barrido;
   - fuera de alcance del compañero tocado → rojo o alpha baja.
   Si algún dato es secreto: usar las vías de "pintar sin leer" (SetAlphaFromBoolean, curvas, etc.).
3. Mientras la rueda está abierta, refrescar con eventos (SPELL_UPDATE_USABLE, SPELL_UPDATE_COOLDOWN,
   UNIT_POWER_FREQUENT player) o un OnUpdate barato.
4. Ojo con el modo prueba (/fh test): los hechizos fingidos no se conocen → no pintarlos todos en gris
   (tratar ns.test como "todo usable" o tintar solo por maná/alcance).
5. Gate tools\validate.ps1, commit + push, y que Javi lo pruebe (texto de prueba en el chat o docs).

## Estado (2026-12-01, sesión de relevo)
- Hecho: pasos 2-4 en Wheel.lua (rojo/azul/gris/barrido, repaso cada 0,2 s con la rueda abierta,
  modo prueba sin gris/azul) y la sonda ampliada (paso 1) en Probe.lua.
- Falta: que Javi lo pruebe en el juego (docs/PRUEBA-RUEDA.md, última sección) y apuntar en
  docs/API-FOREVER.md lo que mida la sonda.
