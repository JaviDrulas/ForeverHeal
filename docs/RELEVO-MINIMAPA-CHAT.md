# Relevo — botón del minimapa y limpiar el chat (2026-12-01)

## Encargo de Javi (literal)
"Está perfecto. Retoques finales, añadiría un circulito en el minimapa (con el logo del addon) y ya
quitaría todo lo del chat, que saca todos los detalles."

## Estado
- Repaso de textos y aspecto de la ventana `/fh` HECHO y aprobado por Javi ("está perfecto"):
  commits 907f8aa y 8f1f547, gate en verde, subido. Ver docs/RELEVO-REPASO-TEXTOS.md para el contexto.
- Árbol de git limpio.

## Qué falta
### 1. Botón redondo en el minimapa
- Clic = abrir/cerrar la ventana (`ns.OpenOptions()` en `ForeverHeal/Options.lua`).
- Sin librerías (no hay LibDBIcon en el addon): botón propio, arrastrable alrededor del minimapa,
  con la posición guardada en `ForeverHealDB`. Tooltip con el nombre y "clic: opciones".
- **Logo: no existe ninguno.** En `ForeverHeal/Media/` solo están las piezas de la rueda
  (ring1-5, full1-5, center, half, disc .tga) y el .toc no tiene IconTexture. Hay que decidir uno:
  lo natural es un mini dibujo de la rueda hecho con esas piezas (disc/ring con el verde de curas,
  `ns.WHEEL_TINTS`), o generar un .tga nuevo. Ponerlo también como IconTexture en el .toc para que
  salga en la lista de addons.
- Una casilla en General (sección Aspecto) para esconder el botón, con su texto en es + en.

### 2. Quitar lo del chat
- Hay 45 `ns.Print(` repartidos en 9 ficheros (Core, Wheel, Options, Solo, Test, Find, Probe,
  SpellProbe, ClickCast).
- Lectura del encargo (mía, sin confirmar con Javi): callar lo que sale SOLO, sin que nadie lo pida
  — el mensaje largo de carga (`L.LOADED`), avisos de la ventana (cambio en cola, ruedas
  restablecidas…), etc. Lo que responde a un comando que Javi teclea (`/fh help`, `/fh list`,
  `/fh find`, `/fh test`…) tiene que seguir contestando, o el comando parecería roto.
- Mirar primero qué sale de verdad en el chat en uso normal (carga, abrir rueda, cambiar opciones,
  modo debug apagado) antes de borrar. Si no queda claro qué quiere callar Javi, preguntarle con
  una lista corta de lo que sale hoy.
- `L.WHEEL_BLOCKED` (el juego bloqueó una acción) es un aviso de fallo real: mejor dejarlo.
- Borrar de los dos locales (`Locales/esES.lua`, `Locales/enUS.lua`) las claves que queden sin uso.

## Normas
- Plan primero. Textos nuevos en es + en. Solo marcos normales; plantillas de Blizzard con pcall.
- Si se añaden globales nuevas del juego (Minimap, GetCursorPosition…), apuntarlas en
  `tools/wow-globals.txt` o el gate las marca.
- Gate: `powershell -NoProfile -File tools\validate.ps1` en verde, luego commit y push.
- Dejar a Javi un texto de prueba corto (qué mirar en el juego).
