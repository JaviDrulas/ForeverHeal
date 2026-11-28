# Prueba de la rueda (sonda v2) — unos 10 min

v1 (2026-11-28): el soltar fuera del marco no llegaba. v2 agranda la zona sensible del marco
mientras la rueda está abierta. Repite los mismos pasos.

Es una rueda de prueba, fea a propósito: 4 porciones de texto. Sirve para saber si el juego nos
deja hacer la rueda de verdad. Dura hasta el próximo `/reload`.

1. `/reload` y, **fuera de combate**, escribe `/fh wheeltest`. Debe decir
   "Prueba de rueda en N marcos…" (apunta el número que salga).
2. Sobre **tu propio marco de grupo** (estilo banda), haz cada cosa una vez:
   - **Clic izquierdo normal** (sin mover). ¿Lanza Curación inferior?
   - **Pulsa izq., arrastra hacia ARRIBA y suelta.** Debe salir un cuadro oscuro al pulsar.
     ¿Lanza Curación inferior de **rango 1** (cura poquito)?
   - **Pulsa izq., arrastra a la DERECHA y suelta.** ¿Lanza Renovar?
   - **Arrastra ABAJO o IZQUIERDA y suelta.** No debe lanzar nada.
   - Repite arriba y derecha arrastrando **lejos**, soltando **fuera** del marco.
3. Lo mismo **en combate** (pégale a un bicho), 2-3 veces.
4. **Clic derecho** normal: ¿sale el menú de siempre?
5. `/reload` y avísame. Leo el resultado con `node tools/read-probe.mjs`.

Apunta: errores Lua en pantalla, "acción bloqueada" (*action blocked*) y qué lanzó cada gesto.
En el chat irán saliendo líneas "rueda: …"; si puedes, haz captura.
