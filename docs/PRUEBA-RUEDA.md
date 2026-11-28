# Prueba de la rueda (sonda v3, dos clics) — unos 10 min

v1/v2: soltar fuera del marco no llega nunca, así que la rueda es de **dos clics** (decisión de
Javi). v3 prueba eso: la rueda se queda abierta y eliges porción con un segundo clic.

Rueda de prueba con 4 porciones de sacerdote: **arriba** Curación inferior R1, **abajo** Curación
inferior R2, **derecha** Renovar, **izquierda** Palabra de poder: escudo. Dura hasta `/reload`.

1. `/reload` y, **fuera de combate**, `/fh wheeltest`. Debe decir "Prueba de rueda v3 en N marcos…".
2. Sobre **tu propio marco de grupo**:
   - **Clic izquierdo rápido, sin mover.** La rueda parpadea y se cierra; ¿lanza tu cura de siempre?
   - **Pulsa, mueve un pelín el ratón y suelta** (encima del marco). ¿Se queda la rueda abierta?
     Haz clic en **arriba**: ¿lanza Curación inferior **rango 1** y se cierra la rueda?
   - Repite y prueba **abajo** (rango 2), **derecha** y **izquierda**.
   - **Pulsa y mantén quieto** medio segundo y suelta. ¿Se queda abierta?
   - Abre la rueda y **aleja el ratón** sin hacer clic. ¿Se cierra sola a los ~1,5 s?
3. Lo mismo sobre el marco de **otro jugador** (si hay): ¿la cura va a él y no a ti?
4. **En combate** (pégale a un bicho): abrir la rueda y lanzar arriba y derecha, 2-3 veces.
5. `/reload` y avísame. Leo el resultado con `node tools/read-probe.mjs`.

Apunta: errores Lua, "acción bloqueada" (*action blocked*) y qué lanzó cada gesto.
En el chat salen líneas "rueda: …" (down, quick, stayopen, slice, cast…).
