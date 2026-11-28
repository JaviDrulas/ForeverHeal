# Prueba de la rueda (sonda v5, marcos propios) — unos 10 min

v4 funcionó, pero con marcos pequeños cuesta no salirse. v5 trae **2 marcos propios de prueba**
(barritas verdes "player" y "party1", pequeñas a propósito, debajo de tu personaje). Al pulsar en
ellos, su zona de clic invisible crece hasta cubrir la rueda: puedes arrastrar lejos y soltar.
La porción a la que apuntas se ilumina en amarillo.

Porciones: **arriba** Curación inferior R1, **abajo** R2, **derecha** Renovar, **izquierda** Escudo.

1. `/reload` y, **fuera de combate**, `/fh wheeltest` ("Prueba de rueda v5…").
2. Sobre la barrita **player**:
   - **Clic quieto.** ¿Curación inferior (rango alto)?
   - **Pulsa, arrastra lejos hacia ARRIBA (encima de la porción) y suelta.** ¿R1? ¿Se iluminó?
     Repite con abajo, derecha e izquierda.
   - **Arrastra fuera de la rueda y suelta.** No debería lanzar nada; la rueda se cierra sola.
   - Después de cada gesto: ¿la barrita sigue funcionando con un clic normal? (el botón invisible
     tiene que haber vuelto a su sitio).
3. Sobre **party1** (si vas en grupo): un gesto; ¿la cura va a él?
4. **En combate** (aún sin probar): gestos arriba y derecha sobre player, 2-3 veces.
5. `/reload` y avísame. Leo el resultado con `node tools/read-probe.mjs`.

Apunta: errores Lua, "acción bloqueada" y si ahora el gesto es cómodo.
