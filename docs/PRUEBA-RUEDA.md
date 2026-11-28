# Prueba de la rueda (sonda v4, mantener y soltar) — unos 10 min

v3 funcionó (dos clics). v4 añade el gesto sin segundo clic: el soltar solo llega si es **dentro
del mismo marco**, así que el gesto es corto (la dirección cuenta, no la distancia).

Porciones: **arriba** Curación inferior R1, **abajo** R2, **derecha** Renovar, **izquierda** Escudo.

1. `/reload` y, **fuera de combate**, `/fh wheeltest` ("Prueba de rueda v4 en N marcos…").
2. Sobre un marco de grupo:
   - **Clic quieto.** ¿Cura de siempre?
   - **Pulsa, mueve unos píxeles hacia ARRIBA sin salir del marco y suelta.** ¿Curación inferior R1?
     Repite con abajo, derecha e izquierda. ¿Es cómodo o el marco se queda corto?
   - **Pulsa, arrastra FUERA del marco y suelta.** ¿Se queda la rueda abierta? Clic en una porción.
   - Con la rueda abierta y el botón **aún pulsado**, pasa por encima de una porción: ¿sale
     "rueda: enter …" en el chat?
3. **En combate** (esto aún no está probado): gesto corto arriba y derecha, y un dos-clics, 2-3 veces.
4. `/reload` y avísame. Leo el resultado con `node tools/read-probe.mjs`.

Apunta: errores Lua, "acción bloqueada" y si el gesto corto te resulta cómodo.
Truco si el marco es pequeño: en las opciones de marcos de banda de Blizzard se puede subir el alto.
