# Prueba de M1 en el juego — unos 15 min

ForeverHeal ya no dibuja nada: pone las curas en el clic de los **marcos de grupo de Blizzard**.
La cajita de prueba de M0 ha desaparecido; es normal.

1. Entra con el sacerdote y haz `/reload`. Debe salir "ForeverHeal cargado: click-casting…".
2. **Activa los marcos estilo banda para el grupo**: Modo edición (Esc → Modo edición) →
   marco de grupo → "Usar marcos de estilo banda". Así sales tú también en el grupo.
3. Forma grupo con alguien (o banda) y escribe `/fh frames`. Debe listar marcos visibles
   (p. ej. `CompactPartyFrameMember1 (player): Curación inferior`).
4. Prueba los clics sobre tu marco y el de tu compañero:
   - clic izq. → Curación inferior · Mayús+izq. → Renovar · Ctrl+izq. → Destello curativo
   - Alt+izq. → Curar · Ctrl+der. → Disipar magia · Alt+der. → Curar enfermedad
   - clic der. **sin** modificador → el menú de siempre (no lo tocamos).
5. Cambia algo: `/fh bind 3 Renovar` (clic central → Renovar) y pruébalo. `/fh list` lo enseña.
6. En combate: `/fh unbind 3` → debe decir "cambio guardado, se aplica al salir de combate".
7. Que alguien entre o salga del grupo; comprueba que el marco nuevo también cura al clic.
8. Si puedes, en banda: `/fh frames` otra vez.
9. `/reload` y avísame: leo el resultado con `node tools/read-probe.mjs`.

Apunta: errores Lua en pantalla, cualquier mensaje de "acción bloqueada" (*action blocked*)
y si algún clic hace algo raro.
