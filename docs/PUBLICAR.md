# Publicar ForeverHeal (CurseForge + GitHub)

Decidido con Javi (2026-12-01): **CurseForge + GitHub**, saliendo primero como **beta (0.9.0-beta)**
mientras se prueba en mazmorra y banda; cuando esté probado, 1.0 y el vídeo promocional del moguri.

## Una sola vez
1. **GitHub público**: hecho (2026-12-01), con la beta 0.9.0 en Releases.
2. **Cuenta de CurseForge** (authors.curseforge.com) → *Create Project* (hecho 2026-12-01, nombre **ForeverHeal Wheel**: «ForeverHeal» ya lo tenía otro proyecto) → juego World of Warcraft,
   categoría *Healers* (y *Unit Frames*). Licencia MIT, distribución a terceros permitida, invitación de Discord sin caducidad, enlace al GitHub.
   Descripción: la de abajo. La revisión de CurseForge tarda 1-3 días.
   **0.9.0-beta subida el 2026-12-01** (tipo Beta, publicación automática al aprobarse).
   - **Logo / avatar**: `docs/img/logo-400.png` (cuadrado, 400x400; se regenera con
     `python tools/make-logo.py --curseforge`, sin tocar el `logo.tga` de 64 px del juego).
   - **Imágenes de la ficha** (pestaña *Images*), en este orden: `wheels.png` (las tres ruedas;
     marcarla como destacada), `wheel-heal.png`, `wheel-cds.png`, `wheel-buffs.png`,
     `options-general.png`. Todas en `docs/img/`; salen de `python tools/make-screenshots.py`
     (recorta las capturas del 1/12 y difumina los nombres de personaje).
   - Las capturas tienen la interfaz en castellano; cuando haya tiempo, repetirlas con el juego en
     inglés para la ficha.
3. **Versión de juego en CurseForge: `1.60.1`** (sale tal cual en el desplegable; comprobado 2026-12-01).
   Si Forever sube de versión de cliente, elegir la nueva y subir `## Interface:` en el `.toc`.

## Cada versión
1. Subir `## Version:` en `ForeverHeal/ForeverHeal.toc` (p. ej. `0.9.1-beta`, `1.0.0`).
2. Gate en verde, commit y push.
3. Etiqueta: `git tag v0.9.1-beta && git push origin v0.9.1-beta`. La Action
   (`.github/workflows/release.yml`) pasa el gate, hace el zip y crea la release de GitHub
   (con `beta`/`alpha` en el nombre sale como prerelease).
4. CurseForge, de momento a mano: *Upload File* con el zip de la release, tipo *Beta* o *Release*,
   versión de juego la del paso 3, y el changelog. Cuando sepamos el nombre de Forever en
   CurseForge se puede automatizar en la misma Action (token `CF_API_TOKEN` + ID del proyecto).

## Email en los commits
Hecho (2026-12-01): historial reescrito con `11613036+JaviDrulas@users.noreply.github.com`
(copia del antiguo en `Documents\Backups\ForeverHeal-antes-email-2026-12-01.bundle`) y ese email
puesto en el `git config` de este repo. Repo público desde ese día.

## Descripción para CurseForge

Inglés primero (es lo que lee casi todo el mundo); el castellano debajo.

**EN**

**A healing wheel for WoW Forever.** Press on a party member's frame, drag towards a spell and
release: that spell is cast on them, at the rank you picked. No macros, no bars full of ranks.

- Three wheels: drag = heals, Shift = cooldowns and dispels, Ctrl = buffs. A still click selects.
- Your ranks at a glance: the closer to the centre, the stronger.
- Warnings on the icons: out of range, no mana, unusable, on cooldown.
- Options window (`/fh` or the minimap button) to pick spells, order, ranks and look.
- Works on the game's own party and raid frames and on other addons' frames (EllesmereUI, ElvUI, Grid2...). Priest, druid, shaman and paladin.
- Beta: if something breaks, tell us in the comments.

**ES**

**Rueda de curas para WoW Forever.** Pulsa sobre el marco de un compañero, arrastra hacia un hechizo
y suelta: se lanza ese hechizo, con el rango que elijas, sobre ese compañero. Sin macros ni barras
llenas de rangos.

- Tres ruedas: arrastrar = curas, Shift = CDs y limpiezas, Ctrl = bufos. Un clic quieto selecciona.
- Tus rangos a la vista: cuanto más cerca del centro, más fuerte.
- Avisos en los iconos: fuera de alcance, sin maná, no usable, en reutilización.
- Ventana de opciones (`/fh` o botón del minimapa) para elegir hechizos, orden, rangos y aspecto.
- Funciona sobre los marcos de grupo y banda del juego y sobre los de otros addons (EllesmereUI, ElvUI, Grid2...). Sacerdote, druida, chamán y paladín.
- Beta: si algo falla, déjalo en los comentarios.
