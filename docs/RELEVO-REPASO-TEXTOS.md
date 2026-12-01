# Relevo — repaso grande de textos y aspecto de la ventana /fh (2026-12-01)

## Encargo de Javi
"Veo la ventana muy bien y bastante ajustable. Que se le pase un repaso grande, sobre todo a los
textos, para dejar mejor las explicaciones, e incluso que lo haga un poco más visual si se le ocurre
cómo. La funcionalidad está bastante top": NO cambiar lo que hace la ventana, solo cómo se explica
y cómo se ve.

## Estado
- Ventana completa en el commit dbfcff8 (ver docs/RELEVO-VENTANA-CONFIG.md): pestañas General,
  Curas, CDs, Bufos y Teclas.
- Javi ya la ha visto en el juego y le gusta cómo funciona.

## Dónde mirar
- `ForeverHeal/Options.lua`: toda la ventana (General: BuildGeneral/DrawGeneral; filas de rueda:
  NewRow/DrawWheel; Teclas: BuildKeys/DrawKeys; alto de la ventana en Redraw). Ancho = 620 px.
- Textos: `ForeverHeal/Locales/esES.lua` (L.OPT_*) y `ForeverHeal/Locales/enUS.lua` (tabla base).
  Todo texto nuevo o cambiado, en los dos.

## Ideas (a criterio de quien lo haga)
- Textos: más cortos y claros, en lenguaje de jugador; los detalles, en los tooltips (función `Tip`).
- Más visual: títulos de sección en General (Rueda / Aspecto / Marco solo), separadores, leyenda de
  colores de los avisos con muestras de color de verdad, mini esquema de los gestos (arrastrar /
  Shift / Ctrl), cabecera de columnas en las filas de rueda, etc.
- Solo marcos normales (sin plantillas raras); si una plantilla de Blizzard puede faltar, usar pcall
  como en `Arrow` y `BuildWindow`.

## Cierre
- Gate: `powershell -NoProfile -File tools\validate.ps1` en verde, y luego commit y push.
- Dejar a Javi un texto de prueba corto (qué mirar en /fh).
