# ForeverHeal

**A healing wheel for WoW Forever.** Press on a party member's frame, drag towards a spell and
release: that spell is cast on them, at the rank you picked. No macros, no action bars full of ranks.

![The three wheels: heals, cooldowns (Shift) and buffs (Ctrl)](docs/img/wheels.png)

> Beta (0.9). Works on the game's own party and raid frames and on other addons' frames (EllesmereUI, ElvUI, Grid2...). Found a bug? Open an issue here on
> GitHub or leave a comment on CurseForge.

*[Español más abajo](#español)*

## Features

- **Three wheels**: drag = heals, **Shift** + drag = cooldowns and dispels, **Ctrl** + drag = buffs.
  A still click selects the target as usual.
- **Ranks at a glance**: each spell shows your highest ranks; the closer to the centre, the
  stronger. Save mana by picking just the rank you need.
- **Warnings on the icons**: red = out of range, blue = no mana, grey = unusable, clock = on cooldown.
- **Options window** (`/fh` or the minimap button): which spells go on each wheel, their order,
  how many ranks, wheel size and colour, and hover keys (cast with the mouse over a frame).
- **Your own frame when solo**, to practise without a group.
- Ready for **priest, druid, shaman and paladin**. English and Spanish.

<p align="center"><img src="docs/img/options-general.png" width="520" alt="Options window (/fh)"></p>

## Install

- **CurseForge**: search for *ForeverHeal Wheel* in the CurseForge app.
- **Manually**: download the zip from [Releases](../../releases) and unzip it into
  `<game>\_forever_\Interface\AddOns` (you should end up with `AddOns\ForeverHeal\ForeverHeal.toc`).

`/fh` opens the options; `/fh help` lists the commands.

---

## Español

**Rueda de curas para WoW Forever.** Pulsa sobre el marco de un compañero, arrastra hacia un
hechizo y suelta: se lanza ese hechizo, con el rango que elijas, sobre ese compañero. Sin macros
ni barras llenas de rangos.

- **Tres ruedas**: arrastrar = curas, **Shift** = CDs y limpiezas, **Ctrl** = bufos. Un clic quieto selecciona.
- **Rangos a la vista**: cuanto más cerca del centro, más fuerte.
- **Avisos en los iconos**: rojo = fuera de alcance, azul = sin maná, gris = no usable, reloj = en reutilización.
- **Ventana de opciones** (`/fh` o el botón del minimapa): hechizos, orden, rangos, aspecto y teclas.
- Sacerdote, druida, chamán y paladín. En castellano e inglés (sale en el idioma de tu juego).

Instalar: con la app de CurseForge (busca *ForeverHeal Wheel*), o descomprimiendo el zip de Releases en `<juego>\_forever_\Interface\AddOns`.

---

## Development

- `tools\validate.ps1`: gate (`.toc`, BOM, Lua 5.1 syntax, unknown globals). Run after every change.
- `tools\package.ps1`: runs the gate and builds `dist\ForeverHeal-<version>.zip` (version from the `.toc`).
- `tools\link-addon.ps1`: links `ForeverHeal\` into the game's `Interface\AddOns`.
- Releasing: [`docs/PUBLICAR.md`](docs/PUBLICAR.md) (Spanish). Plan and history: [`docs/PLAN.md`](docs/PLAN.md).

MIT licence.
