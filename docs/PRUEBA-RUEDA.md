# Prueba de la rueda de verdad — unos 15 min

La rueda ya va sobre los marcos de grupo/banda de Blizzard (party y banda), sin `/fh wheeltest`.
Si algo va mal: `/fh wheel off` la apaga y vuelve el clic de siempre (M1).

**Cómo se usa:** pulsa con el botón izquierdo sobre un marco, arrastra y suelta.
- **Dirección = hechizo**, **distancia = rango**: lo más cerca del centro es el rango más alto.
- Arrastrar con el izq. = curas · **Shift**+arrastrar = CDs y limpiezas · **Ctrl**+arrastrar = bufos.
- Clic quieto (sin arrastrar) = seleccionar objetivo, como en los marcos de Blizzard.
- Alt es la tecla de autolanzamiento del juego: Alt+arrastrar te lanza a ti lo que elijas.
- Soltar lejos (fuera de la rueda) = cancelar. Bajo la rueda sale qué vas a lanzar.

Curas (sacerdote): ↑ Curación inferior (Curar desde Curar R2) · ↗ Destello · ↘ Renovar ·
↓ Rezo de curación · ↙ Escudo · ↖ Curación superior.

1. `/reload`. Debe decir "pulsa y arrastra sobre un marco…". `/fh wheel` → cuántos marcos y si el
   clic derecho pasa al marco de Blizzard ("sí" es lo bueno).
2. **Fuera de combate**, sobre tu marco en party:
   - Clic quieto → te selecciona como objetivo (no lanza nada).
   - Arrastra hacia ↗ cerca, a media distancia y lejos → Destello en 3 rangos distintos (mira el
     texto bajo la rueda y el resaltado amarillo).
   - Shift+arrastre y Ctrl+arrastre → salen las otras ruedas.
   - Clic derecho → ¿sigue el menú de Blizzard? ¿Sale el tooltip / resaltado al pasar el ratón?
3. Sobre **party1** (otro jugador): un gesto → ¿la cura va a él?
4. **En combate** (lo importante): 3-4 gestos y algún clic quieto. ¿Sale algún "acción bloqueada"
   o aviso de errores Lua?
5. Si puedes, en **banda** un par de gestos.
6. `/reload` y avísame. Leo el resultado con `node tools/read-probe.mjs` (sección "Rueda").

Apunta: errores Lua, bloqueos, si la rueda sale donde está el ratón y si el gesto es cómodo.
