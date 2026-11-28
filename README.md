# ForeverHeal

Addon de curación por mouseover / click-casting para **WoW Forever**, al estilo de HealBot:
marcos de grupo/banda donde pasas el ratón por encima (o clicas) y lanzas la cura que tengas asignada.

Estado: **M1 funciona en party** (click-casting sobre los marcos de Blizzard); falta probar en banda: [`docs/PRUEBA-M1.md`](docs/PRUEBA-M1.md). Ver [`docs/PLAN.md`](docs/PLAN.md)
y los pasos de prueba en [`docs/API-FOREVER.md`](docs/API-FOREVER.md).

## Herramientas

- `tools\validate.ps1` — gate: `.toc`, BOM, sintaxis Lua 5.1 y globales desconocidas
  (`tools/lint.mjs`; luacheck solo si está instalado). Correr tras cada cambio.
- `tools\link-addon.ps1` — enlaza `ForeverHeal\` dentro de `Interface\AddOns` del juego.
- `node tools/read-probe.mjs` — imprime lo que guardó `/fh probe`.
