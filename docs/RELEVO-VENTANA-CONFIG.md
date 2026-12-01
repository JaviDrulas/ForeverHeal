# Relevo — ventana de configuración completa (2026-12-01)

## Hecho (sesiones anteriores)
- La rueda marca lo que no se puede lanzar (rojo = fuera de alcance, azul = sin maná, gris = no
  usable, reloj = reutilización). Javi lo probó en el juego: funciona perfecto (commit 345f115).
- `/fh spells`: todos los IDs de Ranks.lua existen (PRIEST 83, DRUID 68, SHAMAN 31, PALADIN 53).
- v0.3.0 empaquetada (`dist/ForeverHeal-0.3.0.zip`, commit 5519a05) para unos amigos con druida y
  chamán. El marco «solo» sale por defecto sin grupo (para practicar la rueda a solas).

## Lo que pide Javi ahora
"Hacer toda la ventana de configuración: cambios de habilidades, número de rangos a mostrar...
un poco todo."

## Punto de partida
- `ForeverHeal/Options.lua` (~510 líneas) ya tiene: pestañas General (DrawGeneral/BuildGeneral),
  ruedas (DrawWheel: ordenar con flechas, mover entre ruedas, ocultar) y teclas (DrawKeys, captura
  de teclas). `ns.OpenOptions()` = `/fh`.
- Número de rangos: `ns.db.wheel.bands` (1-5), hoy solo se lee al cargar (`/reload`); ver
  `ns.BuildWheel` en Wheel.lua (bands, outer y el código seguro dependen de él).
- Disposición de cada rueda: `ns.WheelLayout()` (orden por clase y `hidden`).

## Plan sugerido (presentar a Javi antes de programar)
1. Revisar con Javi qué falta exactamente en la ventana (abrirla con `/fh` y repasar).
2. Rangos a mostrar: control en General (1-5) con aviso de `/reload` o, mejor, reconstruir la
   rueda al salir de combate.
3. Cambiar habilidades: que se pueda elegir qué hechizo va en cada hueco, no solo ordenar/ocultar.
4. Otros ajustes candidatos: marco solo on/off y posición, rueda on/off, colores del estado.
5. Localizar todo string nuevo en Locales/esES.lua y enUS.lua, gate `tools\validate.ps1`, commit
   y push, y texto de prueba para Javi.

## Pendiente aparte
- Apuntar en docs/API-FOREVER.md lo que mida la sonda ampliada (usable, maná, reutilización).
- Feedback de los amigos con druida y chamán.
