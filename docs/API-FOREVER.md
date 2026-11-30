# API de WoW Forever — qué hay y qué es secreto

Se rellena con lo que mide la sonda de M0 (`/fh probe`). Hasta entonces, lo confirmado sin
entrar al juego (mirando addons que ya funcionan en Forever, instalados en
`D:\Wow\World of Warcraft\_forever_\Interface\AddOns`):

- `## Interface: 16001` carga en Forever (lo usa FiveSecondRule).
- Existen `issecretvalue`, `C_Spell.GetSpellInfo` (devuelve tabla), `C_SpellBook.IsSpellKnown`
  e `IsSpellKnownOrOverridesKnown` (los usan FiveSecondRule, DialogueUI, Baganator, BetterFishing).
- Tu cliente está en `esES` (`WTF\Config.wtf`): los nombres de hechizo salen en castellano;
  por eso el addon guarda IDs.

## Prueba en el juego (M0) — unos 10 min

1. Abre el juego. En la pantalla de personajes, botón **AddOns**: comprueba que
   **ForeverHeal** está marcado (si sale "desactualizado", marca "Cargar addons desactualizados").
2. Entra con el sacerdote (Cura-Melano / Cura-Melogete) y escribe:
   `/console scriptErrors 1` (para que los errores Lua salgan en pantalla).
3. Debe salir en el chat: *"ForeverHeal cargado…"* y *"Clic izquierdo sobre el marco lanza: …"*.
   Hay una cajita con tu nombre y una barra verde a la izquierda del centro de la pantalla.
   Si la barra sale **roja**, la vida no se pudo pintar: apúntalo.
4. **Clic izquierdo** en la cajita → debe lanzarte la cura. **Clic derecho** → te selecciona.
5. Fuera de combate: `/fh probe`. Sale *"Sonda 'manual_ooc' guardada…"*.
6. Selecciona un enemigo y pégale. Al entrar en combate se hace sola una sonda
   (`auto_combat`). Ya en combate, escribe también `/fh probe` (`manual_combat`).
   Si puedes, repítelo en grupo (así se mide también `party1`).
7. `/reload` (o sal del juego): es cuando el juego escribe lo guardado en disco.
8. Desde el repo: `node tools/read-probe.mjs` imprime las tablas; se pegan abajo.

Si algo falla, copia el error que salga en pantalla (o la captura) y pásalo a la sesión.

## Resultados (sondas del 2026-11-28, cliente 1.60.1 build 71139, sacerdote nivel bajo)

Tres sondas: `manual_ooc` (solo, fuera de combate), `auto_combat` (solo, contra un oso) y
`manual_combat` (en grupo con un brujo, `party1`). 🔒 = valor secreto (se puede pintar, no leer).

| Dato | Fuera de combate | En combate | Qué significa para el addon |
|---|---|---|---|
| Vida `UnitHealth` | 🔒 (¡también fuera!) | 🔒 | Solo pintar con `StatusBar:SetValue`. Nunca texto ni cuentas. |
| Vida máx. `UnitHealthMax` | propio: legible | propio: legible; grupo/enemigo: 🔒 | Pasarlo tal cual a `SetMinMaxValues`. |
| `UnitHealthPercent`, `UnitHealthMissing` | 🔒 | 🔒 | Existen; sirven para pintar (curvas de color), no para leer. |
| Muerto / desconectado | legible | legible | Se puede mostrar "Muerto" / "Desc." sin problema. |
| Curas entrantes `UnitGetIncomingHeals` | 🔒 | 🔒 (`nil` en enemigos) | Barra de predicción posible; existe `CreateUnitHealPredictionCalculator`. |
| Escudos `UnitGetTotalAbsorbs` | 🔒 | 🔒 | Igual que las curas entrantes: solo pintar. |
| Auras `C_UnitAuras.GetAuraDataByIndex` | legible (tabla sin campos secretos) | **error**: "Auras cannot be accessed when secret while tainted by 'ForeverHeal'" | En combate un addon no puede leer auras así. M3 tiene que probar otras vías (`GetUnitAuras`, `IsAuraFilteredOutByInstanceID`, `GetAuraDispelTypeColor`, plantillas de Blizzard). Riesgo alto. |
| Aggro `UnitThreatSituation` | legible (`nil` sin combate) | **legible** (0-3), propio y de grupo | Borde rojo por aggro: viable. |
| Rango `UnitInRange` | 🔒 | 🔒 | Solo para pintar (p. ej. `SetAlphaFromBoolean`, a confirmar). |
| Rango `C_Spell.IsSpellInRange` | **legible** | **legible** (`true`, o `nil` si no aplica) | Atenuar fuera de rango con el rango del hechizo: viable. |
| Nombre y clase (`UnitName`, `UnitClass`) | legible | legible | Nombre y color de clase sin problema. |
| CVars para forzar secretos | `C_Console.GetAllCommands` no existe | — | No se pueden listar así; se prueba de verdad en combate. |
| Click-cast con marco seguro | **funciona** (clic izq. lanza Curación inferior) | — | `SecureUnitButtonTemplate` + `type1/spell1` vale; la barra con vida secreta se pinta bien (verde, se mueve). Sin errores Lua. |

### Hechizos de sacerdote (IDs de Classic; nombres en esES)

| ID | Nombre en el cliente | ¿Lo conoce el personaje? |
|---|---|---|
| 2050 | Curación inferior | sí (es la que usa el clic) |
| 2054 | Curar | sí |
| 2061 | Destello curativo | sí |
| 2060 | Curación superior | no (existe, aún no aprendida) |
| 139 | Renovar | sí |

Conclusión: Forever usa los **IDs de Classic**, con nombres por rango. La lista de
candidatos de `Config.lua` vale tal cual.

### API presente

Existen: `issecretvalue`, `issecrettable`, `canaccessvalue`, `canaccesstable`,
`UnitHealthPercent`, `UnitHealthMissing`, `CreateUnitHealPredictionCalculator`,
`C_CurveUtil.CreateColorCurve`/`CreateCurve`, todo `C_UnitAuras` probado,
`UnitDetailedThreatSituation`, `ClickCastFrames` (tabla). No existe: `C_Console.GetAllCommands`.

### Pendiente de medir (sonda ampliada 2026-12-01)

`C_Spell.IsSpellUsable`, `C_Spell.GetSpellCooldown` (y las viejas `IsUsableSpell`,
`GetSpellCooldown`), `Texture:SetVertexColorFromBoolean` y `Cooldown:SetSwipeTexture`: ¿legibles o
secretos, en combate y fuera? La rueda ya los usa con cuidado (si llegan secretos intenta pintar sin
leer y, si no puede, lo salta y apunta `secret` en el registro). Rellenar aquí tras la prueba de
docs/PRUEBA-RUEDA.md («Hechizos que no puedes lanzar»).
