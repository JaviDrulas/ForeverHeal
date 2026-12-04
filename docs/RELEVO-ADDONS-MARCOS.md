# Relevo: marcos de otros addons (EllesmereUI) y tirones de FPS — 2026-12-04

## Hecho
- La rueda funciona sobre marcos de grupo/banda de otros addons (Frames.lua): lee `ClickCastFrames`
  (solo lectura), recorre todos los marcos (`EnumerateFrames`) y acepta los hijos de cabeceras de
  grupo seguras, unidades partyN/raidN y el hueco propio suelto (`ERFPartySelfButton`).
- Probado por Javi en el juego con EllesmereUI: funciona.
- Versión 0.9.3-beta etiquetada (`v0.9.3-beta`) y release de GitHub creada. **NO subida a CurseForge.**
- Después Javi notó tirones de FPS. Causa probable (nuestra): la búsqueda completa se lanzaba en
  cada `CompactUnitFrame_SetUpFrame` (salta con cada placa de nombre) y en cada
  `SecureGroupHeader_Update`. Arreglado en `c4f11da`: búsqueda completa solo al entrar y con espera
  agrupada de 2 s; el gancho de cabeceras solo mira los huecos de esa cabecera. Copiado al juego.

## Ojo
- El juego NO tiene un enlace al repo: `D:\Wow\World of Warcraft\_forever_\Interface\AddOns\ForeverHeal`
  es una copia suelta. Tras cada cambio hay que copiar `ForeverHeal\*` encima (o usar
  `tools\link-addon.ps1` después de borrar la copia, si Javi quiere).

## Falta
1. Que Javi haga `/reload` y confirme si los tirones se han ido (con y sin grupo, en ciudad con
   muchas placas de nombre). Si siguen, desactivar addons para aislar (p. ej. probar sin ForeverHeal).
2. Si se han ido: sacar **0.9.4-beta** (la release de GitHub `v0.9.3-beta` lleva el código con
   tirones; no mover la etiqueta, mejor versión nueva) y subirla a CurseForge (pasos en
   `docs/PUBLICAR.md`). Changelog: marcos de otros addons (EllesmereUI, ElvUI, Grid2...) + quitar
   tirones de FPS.
3. Avisar al chico de EllesmereUI; que tenga apagado el HoverCast de EllesmereUI.

## Decisiones
- `ClickCastFrames` solo se lee (puede ser del juego; tocarla podría contaminarla).
- Banda en una esquina: la rueda se sale de pantalla; no se arregla de momento (basta con mover el marco).
