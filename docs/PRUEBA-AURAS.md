# Prueba de auras en combate (paso 1 de los marcos propios) — unos 10 min

Pregunta: ¿puede ForeverHeal ENSEÑAR los buffs y debuffs de los compañeros en combate? Sin eso,
los marcos propios no valen. HealBot (tiene versión para Forever) lo hace, pero no está instalado
y la web no explica cómo; así que lo medimos nosotros.

1. **Cierra el juego del todo** y vuelve a abrirlo (hay un fichero nuevo en el addon; /reload no basta).
2. Ponte en grupo con alguien y que alguno tenga algún buff (p. ej. Palabra de poder: entereza).
3. Fuera de combate: escribe `/fh auras`. Sale una tira negra arriba con una fila por persona
   (tú y party1-4) e iconos de bufos (izquierda) y perjuicios con borde rojo (derecha).
4. Entra en combate (pégale a un bicho). Ya no hace falta escribir nada: al entrar se hace la foto
   sola. Usa los **marcos de grupo de Blizzard** (estilo banda), porque la parte nueva los copia.
5. Durante el combate: lanza/quita algún buff o deja que te pongan un debuff y mira si la tira
   **cambia** (iconos nuevos, reloj del cooldown girando, cargas).
6. Sal de combate y haz `/reload`. Dime qué viste (¿iconos en combate? ¿se movían?).
   Yo leo el resto con `node tools/read-probe.mjs`.

**Ronda 2 (tras la 1ª prueba):** en combate el addon no puede leer las auras (los iconos de
arriba se quedan vacíos). La tira trae ahora unas filas **«Blizz»** debajo: copian los iconos que
ya pintan los marcos de Blizzard. Lo importante es si esas filas **siguen llenas en combate**.

`/fh auras off` cierra la tira. Se puede arrastrar con el ratón.

## Ronda 3 (unos 10 min): dos vías nuevas a la vez

La ronda 2 salió vacía porque en Forever los marcos de grupo guardan sus iconos de otra forma.
Ahora la tira trae **tres bloques** de filas:

- Arriba (blancas): lo que el addon lee preguntando al juego (ya sabemos que en combate se vacía).
- **«Blizz»** (grises): copia de los iconos de Blizzard, ahora buscándolos entre los hijos del marco.
- **«Evento»** (verdes, abajo del todo): lista que el addon lleva él solo con los avisos de
  "este aura entra / este aura sale", sin preguntar al juego. Es la vía con más pinta.

Pasos:
1. **Cierra el juego del todo** y ábrelo (hay un fichero nuevo; /reload no basta).
2. En grupo, usando los marcos de grupo de Blizzard, fuera de combate: `/fh auras`.
3. Entra en combate y, **ya dentro del combate**, pon y quita buffs (p. ej. Renovar a ti y a un
   compañero; Palabra de poder: escudo) y deja que te metan algún perjuicio.
4. Mira si las filas **«Blizz»** o **«Evento»** enseñan esos iconos nuevos en combate (y si el reloj gira en «Evento»).
5. Sal de combate, `/reload`, y dime qué viste. Yo leo el resto con `node tools/read-probe.mjs`.
