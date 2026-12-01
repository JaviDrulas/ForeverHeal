# Relevo — ventana de configuración completa (2026-12-01)

## Hecho
- Rangos sin `/reload`: la rueda se rehace al momento (en combate, al salir). Las franjas, el radio
  de cancelar y el tamaño viajan en atributos de la cabecera (`fh-nb`, `fh-e<i>`, `fh-out2`,
  `fh-bigsize`, `fh-uscale`); `ApplyGeometry` en Wheel.lua los pone en cada Refresh.
- Rangos por hechizo: botón «Rangos: auto/N» en cada fila (`layout.ranks[lead]`). La rueda usa tantas
  franjas como el mayor de los visibles (`WantedBands`).
- Hechizo del hueco: botón «Auto/Fijo» en huecos compartidos (`layout.pick[lead]`,
  `ns.ActiveDef(group, pick)`); si el fijado aún no se conoce, va el automático.
- General: tamaño (60-150 %), intensidad del color (50-200 %), avisos en los iconos sí/no, mover /
  fijar / recolocar el marco solo (`ns.ToggleSoloMove`, `ns.ResetSoloPosition`).
- Textos en esES y enUS. Gate en verde. SIN probar en el juego todavía.

## Falta
- Que Javi lo pruebe en el juego (texto de prueba abajo).
- Apuntar en docs/API-FOREVER.md lo que mida la sonda ampliada (usable, maná, reutilización).
- Feedback de los amigos con druida y chamán.

## Prueba en el juego (unos 10 min)
1. `/reload`, `/fh`. General: bajar/subir «Rangos por hechizo» → la rueda cambia sin recargar.
2. Tamaño a 150 % y a 60 %: la rueda crece/encoge; soltar en cada anillo lanza el rango que marca.
3. Intensidad a 200 % y 50 %; quitar «Avisos en los iconos» → sin rojo/azul/gris/reloj.
4. Pestaña Curas: «Rangos» de Renovar a 1 y de Destello a 5 → la rueda pasa a 5 anillos.
5. Sacerdote: en el hueco de Curación inferior/Curar, «Auto» → «Fijo» (Curación inferior).
6. Marco solo: «Mover el marco», arrastrar, «Fijar el marco»; «A su sitio de serie».
