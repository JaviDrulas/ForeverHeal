# Publicar ForeverHeal (CurseForge + GitHub)

Decidido con Javi (2026-12-01): **CurseForge + GitHub**, saliendo primero como **beta (0.9.0-beta)**
mientras se prueba en mazmorra y banda; cuando esté probado, 1.0 y el vídeo promocional del moguri.

## Una sola vez
1. **GitHub público**: el repo `JaviDrulas/ForeverHeal` es privado. Ojo: los commits llevan el email
   personal como autor (ver «Email en los commits» abajo) antes de hacerlo público.
2. **Cuenta de CurseForge** (authors.curseforge.com) → *Create Project* → juego World of Warcraft,
   categoría *Healers* (y *Unit Frames*). Nombre `ForeverHeal`, licencia MIT, enlace al GitHub.
   Descripción: la de abajo. Imágenes: 2-3 capturas del juego (rueda abierta, ventana `/fh`).
   La revisión de CurseForge tarda 1-3 días.
3. Comprobar en el desplegable de versiones de juego de CurseForge **cómo se llama WoW Forever**
   (el `.toc` dice `## Interface: 16001`). Si no sale, elegir la más cercana y apuntarlo aquí.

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
Todos los commits van firmados con el email personal. Opciones antes de hacerlo público:
- Hacerlo público tal cual (el email queda visible en el historial).
- Repo público nuevo con un único commit inicial (sin historial) y seguir ahí; este queda privado.
- Reescribir el historial con un email `@users.noreply.github.com` (cambia todos los hashes; force push).
Y para los commits nuevos: `git config user.email <id>+JaviDrulas@users.noreply.github.com` en este repo.

## Descripción para CurseForge

**ES**

**Rueda de curas para WoW Forever.** Pulsa sobre el marco de un compañero, arrastra hacia un hechizo
y suelta: se lanza ese hechizo, con el rango que elijas, sobre ese compañero. Sin macros ni barras
llenas de rangos.

- Tres ruedas: arrastrar = curas, Shift = CDs y limpiezas, Ctrl = bufos. Un clic quieto selecciona.
- Tus rangos a la vista: cuanto más cerca del centro, más fuerte.
- Avisos en los iconos: fuera de alcance, sin maná, no usable, en reutilización.
- Ventana de opciones (`/fh` o botón del minimapa) para elegir hechizos, orden, rangos y aspecto.
- Funciona sobre los marcos de grupo y banda del juego. Sacerdote, druida, chamán y paladín.
- Beta: si algo falla, déjalo en los comentarios.

**EN**

**A healing wheel for WoW Forever.** Press on a party member's frame, drag towards a spell and
release: that spell is cast on them, at the rank you picked. No macros, no bars full of ranks.

- Three wheels: drag = heals, Shift = cooldowns and dispels, Ctrl = buffs. A still click selects.
- Your ranks at a glance: the closer to the centre, the stronger.
- Warnings on the icons: out of range, no mana, unusable, on cooldown.
- Options window (`/fh` or the minimap button) to pick spells, order, ranks and look.
- Works on the game's own party and raid frames. Priest, druid, shaman and paladin.
- Beta: if something breaks, tell us in the comments.
