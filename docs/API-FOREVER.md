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

## Resultados

_(pendiente de la prueba de Javi)_

| Dato | Fuera de combate | En combate | Notas |
|---|---|---|---|
| Vida (`UnitHealth` / `UnitHealthMax`) | | | |
| Porcentaje (`UnitHealthPercent`) | | | |
| Muerto / desconectado | | | |
| Curas entrantes (`UnitGetIncomingHeals`) | | | |
| Auras (`C_UnitAuras.GetAuraDataByIndex`) | | | |
| Aggro (`UnitThreatSituation`) | | | |
| Rango (`UnitInRange`, `C_Spell.IsSpellInRange`) | | | |
| Click-cast con marco seguro | | | |
| IDs de hechizo de sacerdote | | | |
| CVars para forzar secretos | | | |
