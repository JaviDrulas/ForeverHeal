# ForeverHeal

Addon de curación por mouseover / click-casting para **WoW Forever**, al estilo de HealBot:
marcos de grupo/banda donde pasas el ratón por encima (o clicas) y lanzas la cura que tengas asignada.

Estado (v0.3.0): **rueda de rangos** sobre los marcos de grupo/banda de Blizzard (arrastrar =
curas, Shift = CDs y limpiezas, Ctrl = bufos; clic quieto = seleccionar objetivo), que marca lo que
no puedes lanzar (rojo fuera de alcance, azul sin maná, gris no usable, reloj en reutilización),
**ventana de opciones** (`/fh`) para elegir y ordenar los hechizos de cada rueda, y tablas para
sacerdote, druida, chamán y paladín (todos los IDs comprobados en el juego el 2026-12-01). Ver [`docs/PLAN.md`](docs/PLAN.md) y [`docs/RELEVO.md`](docs/RELEVO.md).

## Instalar (otra persona)

Descomprimir `ForeverHeal-<versión>.zip` dentro de `<juego>\_forever_\Interface\AddOns`
(queda `AddOns\ForeverHeal\ForeverHeal.toc`) y entrar al juego. `/fh` abre las opciones.

## Herramientas

- `tools\validate.ps1` — gate: `.toc`, BOM, sintaxis Lua 5.1 y globales desconocidas
  (`tools/lint.mjs`; luacheck solo si está instalado). Correr tras cada cambio.
- `tools\package.ps1` — pasa el gate y crea `dist\ForeverHeal-<versión>.zip` (versión del `.toc`).
- `tools\link-addon.ps1` — enlaza `ForeverHeal\` dentro de `Interface\AddOns` del juego.
- `node tools/read-probe.mjs` — imprime lo que guardó `/fh probe`.
