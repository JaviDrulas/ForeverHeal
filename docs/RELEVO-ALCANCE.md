# Relevo — bug: compañero lejísimos sale en verde y la cura cae en Javi (2026-12-01)

## Qué pasa (Javi, en el juego, con la 0.9.0-beta)
- Abre la rueda de curas sobre el marco de un compañero que está **lejísimos**: todos los iconos
  salen normales (ningún tinte rojo de "lejos").
- Al soltar, **el hechizo le cae a Javi**, no al compañero.

## Sospechas (sin comprobar)
1. **Verde**: `UpdateIconState` (`ForeverHeal/Wheel.lua` ~484) solo tiñe si `C_Spell.IsSpellInRange`
   devuelve `false` o un valor secreto. Con la unidad muy lejos (fuera de la distancia de visión) es
   probable que devuelva `nil` → no se tiñe. Arreglo posible: si da `nil` y la unidad existe, mirar
   `UnitIsVisible(unit)` / `UnitInRange(unit)` / `CheckInteractDistance` y tratar "no visible" como lejos.
   Comprobar con una sonda (`tools/read-probe.mjs`, ver `docs/API-FOREVER.md`) qué devuelve cada una.
2. **Cae en Javi**: el juego, con el autolanzamiento sobre uno mismo activo (cvar `autoSelfCast`,
   Opciones > Combate), lanza el hechizo amistoso sobre ti cuando el objetivo no es válido / está
   fuera de alcance. Opciones: no lanzar si está fuera de alcance (aviso "demasiado lejos") o lanzar
   con el objetivo explícito de forma que el cliente no lo redirija. Ojo: ya hubo un caso parecido
   con la tecla de autolanzamiento en Alt (ver "Resuelto (2026-11-29)" en `docs/RELEVO.md`).
   Comprobar primero el registro con `/fh wheel debug` (fila "down" = unidad que lleva la capa).

## Cómo seguir
- Leer `docs/RELEVO.md` (contexto de la rueda) y `docs/API-FOREVER.md` (qué funciones del cliente son legibles).
- Plan corto a Javi, pedirle la prueba que haga falta (con un compañero lejos), arreglar, gate
  (`powershell -NoProfile -File tools\validate.ps1`), commit y push. Si el arreglo vale, sacar 0.9.1-beta
  (pasos en `docs/PUBLICAR.md`, sección "Cada versión"; CurseForge se sube a mano, tipo Beta, versión 1.60.1).

## Estado del proyecto
- 0.9.0-beta en GitHub Releases y subida a CurseForge como "ForeverHeal Wheel" (pendiente de aprobación).
- Vídeo del moguri encargado a VideosCanal (sesión 20c6c2f8; encargo en `VideosCanal/_ideas/foreverheal-moguri.md`).
- Javi tenía el modo depuración encendido; se apagó con `/fh wheel debug`.
