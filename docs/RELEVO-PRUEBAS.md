# Relevo — probar rangos altos y otras clases (2026-12-01)

## Estado
- v0.2.0 + marco solo (`Solo.lua`, `/fh solo`), probado por Javi en el juego: funciona.
- Javi juega sacerdote nivel 35: no puede lanzar rangos altos ni hechizos de otras clases.

## Encargo (Javi dijo "dale")
1. Ampliar `/fh spells` (SpellProbe.lua): que compruebe las tablas de rangos de las 4 clases
   (PRIEST, DRUID, SHAMAN, PALADIN en Ranks.lua), no solo la tuya. Por cada ID, ¿existe en el
   cliente (C_Spell.GetSpellInfo)? ¿nombre? Resumen en el chat + guardado para `tools/read-probe.mjs`.
2. Modo simulación `/fh test [all|<CLASE>|off]`: fingir todos los rangos conocidos o ser otra clase,
   para ver la rueda completa (nivel 60) y que el registro diga qué hechizo/rango habría lanzado.
   Lanzar dará error del juego (no se conoce): esperado. Que no se guarde activo tras /reload sin
   avisar, y que se vea claro que está activo (texto en el marco/rueda).
3. Plan breve antes de programar (norma de Javi). Gate `tools\validate.ps1`, textos es/en,
   commit + push. Guía de prueba corta para Javi en `docs/PRUEBA-RANGOS.md`.
4. Al acabar: decir a Javi en llano qué hacer (`/reload`, comandos) y qué mirar.

## Después (no ahora)
- Prueba real: personajes bajos de cada clase; un amigo sanador de nivel alto con el zip.
