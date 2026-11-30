# Prueba — rangos altos y otras clases (2026-12-01)

Para un sacerdote de nivel 35: comprobar que los IDs de rangos altos y de otras clases existen,
y ver la rueda "de nivel 60" o la de otra clase sin tener el personaje. Unos 10 min.

## 1. ¿Existen los IDs? (unos 2 min)
1. En el juego: `/reload` (carga la versión nueva).
2. `/fh spells`. Salen 4 líneas, una por clase: `PRIEST: existen N de N IDs. Todo bien.`
   Si alguna dice `NO EXISTEN: ...`, esos IDs están mal en la tabla.
3. `/reload` (para que se guarde en disco) y pásame la salida de `node tools/read-probe.mjs`
   o dime qué IDs salieron en "NO EXISTEN".

## 2. Modo prueba (unos 5-8 min)
- `/fh test all`: tu clase como si fueras nivel 60 (todos los rangos).
- `/fh test druida` (o `chaman`, `paladin`, `sacerdote`): ruedas de otra clase.
- `/fh test off` o `/reload`: vuelves a lo normal. **Nunca se queda puesto tras un /reload.**

Qué mirar:
- Encima de la rueda pone **PRUEBA: <clase> (todos los rangos)** en naranja; el marco solo dice
  **PRUEBA** abajo a la derecha (y se pinta del color de la clase fingida).
- Las tres ruedas (arrastrar, Shift, Ctrl) salen con todos sus hechizos y los rangos más altos.
- Al soltar en una porción, el chat dice: `Prueba: habría lanzado <hechizo> (rango N, ID ...)`.
  El juego dará un error (no conoces ese hechizo): **es lo esperado**.
- `/fh` (opciones) enseña también los hechizos de la clase fingida.
  Ojo: lo que cambies ahí en modo prueba se guarda para ESA clase.

Si algo no cuadra: `/reload` y `node tools/read-probe.mjs` (el registro de la rueda trae una fila
`spell` con lo que habría lanzado cada vez).
