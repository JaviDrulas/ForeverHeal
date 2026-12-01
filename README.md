# ForeverHeal

**Rueda de curas para WoW Forever.** Pulsa sobre el marco de un compañero, arrastra hacia un
hechizo y suelta: se lanza ese hechizo, con el rango que elijas, sobre ese compañero. Sin macros
ni barras llenas de rangos.

> Beta (0.9). Funciona sobre los marcos de grupo y banda del propio juego. Si algo falla, abre una
> *issue* en GitHub o deja un comentario en CurseForge.

## Qué hace

- **Tres ruedas**: arrastrar = curas, **Shift** + arrastrar = CDs y limpiezas, **Ctrl** + arrastrar = bufos.
  Un clic quieto selecciona al compañero, como siempre.
- **Rangos a la vista**: cada hechizo enseña tus rangos más altos; cuanto más cerca del centro,
  más fuerte. Ideal para ahorrar maná con el rango justo.
- **Avisos en los iconos**: rojo = fuera de alcance, azul = sin maná, gris = no se puede usar,
  reloj = en reutilización.
- **Ventana de opciones** (`/fh` o el botón del minimapa): qué hechizos salen en cada rueda, su
  orden, cuántos rangos, tamaño y color de la rueda, y teclas para lanzar con el ratón encima.
- **Marco propio yendo solo**, para practicar sin grupo.
- Clases con tablas listas: **sacerdote, druida, chamán y paladín**. En castellano e inglés.

## Instalar

- **CurseForge**: búscalo como *ForeverHeal* en la app de CurseForge.
- **A mano**: baja el zip de [Releases](../../releases) y descomprímelo en
  `<juego>\_forever_\Interface\AddOns` (tiene que quedar `AddOns\ForeverHeal\ForeverHeal.toc`).

`/fh` abre las opciones; `/fh help` lista los comandos.

---

## English

**A healing wheel for WoW Forever.** Press on a party member's frame, drag towards a spell and
release: that spell is cast on them, at the rank you picked. No macros, no bars full of ranks.

- **Three wheels**: drag = heals, **Shift** + drag = cooldowns and dispels, **Ctrl** + drag = buffs.
  A still click selects the target as usual.
- **Ranks at a glance**: the closer to the centre, the stronger the rank.
- **Warnings on the icons**: red = out of range, blue = no mana, grey = unusable, clock = on cooldown.
- **Options window** (`/fh` or the minimap button): spells per wheel, order, ranks, size, colour
  and hover keys.
- Ready for **priest, druid, shaman and paladin**. English and Spanish.

Install with the CurseForge app, or unzip the release into `<game>\_forever_\Interface\AddOns`.

---

## Para desarrollar

- `tools\validate.ps1`: gate (`.toc`, BOM, sintaxis Lua 5.1 y globales desconocidas). Correr tras cada cambio.
- `tools\package.ps1`: pasa el gate y crea `dist\ForeverHeal-<versión>.zip` (versión del `.toc`).
- `tools\link-addon.ps1`: enlaza `ForeverHeal\` dentro de `Interface\AddOns` del juego.
- Publicar una versión: [`docs/PUBLICAR.md`](docs/PUBLICAR.md). Plan e historia: [`docs/PLAN.md`](docs/PLAN.md).

Licencia MIT.
