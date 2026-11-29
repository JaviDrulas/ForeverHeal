# Prueba del marco híbrido (redondo) — unos 15 min

Los marcos de grupo siguen siendo los de Blizzard (son los únicos que enseñan buffs/debuffs en
combate), pero vestidos: se esconde lo cuadrado y se pinta un círculo con la vida, un aro del color
de la clase y el nombre en el centro. `/fh skin off` vuelve al aspecto original; `/fh skin on` lo pone.

**Antes de empezar: CIERRA el juego y ábrelo otra vez** (hay imágenes nuevas, `/reload` no basta).

1. Entra con el sacerdote en un grupo. Debe salir "ForeverHeal cargado…" sin errores Lua.
2. `/fh skin` → "Marco redondo: encendida (N marcos vestidos)". N debería ser los de tu grupo.
3. **Modo edición** (Esc > Modo edición) → marcos de grupo: pon **ancho y alto iguales** (o casi),
   p. ej. 72×72. El círculo usa el lado corto: con 91×44 (lo de serie) sale muy pequeño.
4. Mira cada marco:
   - ¿Círculo oscuro con la vida rellenándose de abajo arriba? ¿Aro con color de clase? ¿Nombre?
   - ¿Queda algún trozo cuadrado a la vista (fondo, borde, barra de maná, brillo)? Dime cuál.
   - ¿Dónde caen los iconos de buffs/debuffs? ¿Se pisan con el aro o el nombre?
5. Pégate con algo (**en combate**): ¿la vida baja/sube bien?, ¿salen los debuffs?, ¿algún
   "acción bloqueada" o error Lua?
6. La rueda y el click-casting deberían ir igual que antes: un par de gestos para comprobarlo.
7. `/fh skin off` y `/fh skin on` fuera de combate: ¿vuelve el cuadrado y luego el círculo?
8. Si puedes, en **banda**.

Apunta: errores Lua, piezas cuadradas que asomen, dónde quedan los auras, y si la vida se ve bien.
Si la vida se llena raro (de lado o "a trozos"), dime el tamaño del marco que pusiste.
Si algo va muy mal: `/fh skin off` y a jugar como siempre.

Qué NO se puede (lo manda Blizzard): colocar cada marco suelto (se mueven con el Modo edición) ni
elegir dónde caen los iconos de aura.
