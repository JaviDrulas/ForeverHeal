# ForeverHeal — plan

## Contexto

Queremos un addon de curación para **WoW Forever** al estilo HealBot: unos marcos (cajitas)
con la vida de cada miembro del grupo o banda; pasas el ratón por encima y con un clic o una
tecla lanzas la cura que tengas asignada. Este documento responde a "¿se puede?" y deja el
plan por hitos para que lo ejecute otra sesión.

Mini-glosario:
- **Addon**: carpeta con ficheros Lua (el lenguaje de scripts del juego) que el cliente carga.
- **`.toc`**: el "índice" del addon: nombre, versión del juego y qué ficheros cargar.
- **Click-casting**: lanzar un hechizo haciendo clic sobre el marco de un aliado, sin seleccionarlo antes.
- **Marco seguro** (*secure frame*): botón especial de Blizzard que sí puede lanzar hechizos al clicarlo. A cambio, **no se puede reconfigurar durante el combate**.
- **Valor secreto** (*secret value*): desde la expansión Midnight, en combate el juego da a los addons datos como la vida "en sobre cerrado": se pueden **pintar** (pasarlos a una barra) pero no **leer** (ni comparar ni hacer cuentas con ellos).
- **HoT**: cura en el tiempo. **Aggro**: a quién está pegando el enemigo.

## 1. ¿Se puede hacer? — Sí

La prueba más fuerte: **HealBot, VuhDo, Grid2 y Clique ya tienen versión para Forever**, y
todos se apoyan en las mismas piezas que usaríamos nosotros.

### Confirmado (con fuente)

- **Forever usa la API moderna (la de retail/Midnight, ~12.1.5), no la de Classic.** Los addons
  de Classic Era no cargan; hacen falta versiones propias. [1][2][3]
- **Las restricciones de combate de Midnight (valores secretos) están activas en Forever.** Lo
  dijo Blizzard en el Discord de autores de addons, recogido por Wowhead (dato de segunda mano). [2]
- **Datos para el `.toc`**: número de interfaz `16001`; el juego reconoce los sufijos
  `_Forever.toc` y `_Camelot.toc` ("Camelot" es el nombre interno); carpeta de instalación
  `_forever_`; versión del cliente 1.60.1. [1][4]
- **Ya hay addons de curación funcionando**: HealBot 26.11.20 (20 nov), VuhDo 3.221 (15 nov),
  Grid2 4.1.13, Clique 5.1.5. Cell no tiene versión. [5][6]
- **El juego trae click-casting y marcos de banda propios**, con los debuffs disipables
  marcados (visto en la beta). [7]
- **Lo que se pierde por los valores secretos**: VuhDo declara como "no funciona" el texto de
  sobrecura, el "modo emergencia" (elegir solo al más herido) y varias opciones de vida. O sea:
  **pintar la barra sí; hacer cuentas con la vida, no**. [5]
- **Cómo funcionan los valores secretos**: se pueden guardar y pasar a ciertas funciones de
  pintado (p. ej. `StatusBar:SetValue`, la que rellena una barra); compararlos o sumarlos da
  error. Hay funciones nuevas pensadas para esto (porcentaje de vida, curvas de color,
  predicción de curas). [8]

### Lo que suponemos (a comprobar en el hito 0)

- **El click-casting con marcos seguros funciona igual que siempre.** Muy probable (Clique y
  HealBot lo usan y funcionan), pero no lo hemos visto escrito para Forever.
- **Las macros `@mouseover` funcionan.** Es estándar en la API moderna; ninguna fuente lo confirma para Forever.
- **Qué datos exactos van "en sobre cerrado"** para compañeros de grupo: vida, debuffs, HoTs
  propios, aggro, rango. La lista concreta de Forever no está publicada [2]; hay que medirla dentro del juego.
- **Clases y hechizos** (¿sanadores tipo vanilla?): no lo hemos encontrado. Afecta solo a las asignaciones por defecto.
- Casi todas las fuentes son webs de fans; lo de Blizzard es de segunda mano.

### Qué significa para el diseño

- Marcos, click-casting y barra de vida: **sí**.
- Texto tipo "-1.234 de vida", ordenar por más herido, avisos calculados: **no** (y además está prohibido, ver §5).
- Debuffs, HoTs, aggro y rango: **probablemente sí con las funciones nuevas**, pero es lo más incierto → van después del MVP y cada uno se valida antes.

## 2. Plan por hitos

Cada hito acaba con: chequeo de sintaxis en verde + prueba manual en el juego + commit.

| Hito | Qué se hace | Se da por bueno cuando… | Tamaño |
|---|---|---|---|
| **M0 — Sonda** | Addon mínimo que carga en Forever, crea 1 marco seguro sobre ti mismo con un hechizo al clic, y vuelca a un fichero qué datos son secretos en combate (vida, auras, aggro, rango). | Carga sin errores, el clic lanza el hechizo, y tenemos la tabla "secreto / no secreto" apuntada en `docs/API-FOREVER.md`. | 1-2 h |
| **M1 — MVP** | Marcos de grupo (5 personas): nombre, color de clase, barra de vida, muerto/desconectado. Click-cast configurable: botón izq./der./central × Mayús/Ctrl/Alt → hechizo. Config por comandos `/fh` y guardada entre sesiones. | Curas una mazmorra entera solo con clics sobre los marcos, sin errores Lua. | 4-6 h |
| **M2 — Banda y ventana de opciones** | Marcos de banda (hasta 40, por grupos), mover/escalar, ventana de configuración con ratón, perfiles por personaje. | Funciona en banda y se configura sin escribir comandos. | 4-6 h |
| **M3 — Información de curación** | Uno a uno, según lo que diga M0: debuffs que puedes disipar (borde de color), tus HoTs (iconos), aggro (borde rojo), fuera de rango (marco atenuado), curas entrantes. | Cada indicador probado en combate real; el que la API no permita se descarta y se apunta. | 6-10 h |
| **M4 — Tecla sobre el marco y publicar** | Asignar teclas (no solo clics) con el ratón encima del marco; empaquetado en zip; opcional: subir a CurseForge/Wago. | Zip instalable por otra persona. | 3-5 h |

Regla transversal: **toda reconfiguración se aplica fuera de combate**. Si cambias algo en
combate, se guarda en cola y se aplica al terminar (es una limitación del juego, no nuestra).

## 3. Estructura del addon

```
ForeverHeal/                  ← raíz del repo
  docs/PLAN.md, docs/API-FOREVER.md
  ForeverHeal/                ← la carpeta que se instala en el juego
    ForeverHeal.toc           ← Interface: 16001, ficheros a cargar, SavedVariables
    Core.lua                  ← arranque, eventos, cola "aplicar al salir de combate"
    Config.lua                ← valores por defecto + lo guardado (SavedVariables)
    Frames.lua                ← cabecera de grupo/banda y botones seguros
    ClickCast.lua             ← traduce "Mayús+clic izq → Cura X" a atributos del botón
    Display.lua               ← barra de vida, nombre, colores (aquí viven los valores secretos)
    Indicators.lua            ← (M3) debuffs, HoTs, aggro, rango
    Options.lua               ← (M2) ventana de opciones
    Locales/esES.lua, enUS.lua← textos en castellano e inglés desde el primer día
  tools/validate.ps1          ← chequeo de sintaxis/lint
  tools/link-addon.ps1        ← enlaza la carpeta al juego para probar
  tools/package.ps1           ← (M4) genera el zip
```

Piezas de Blizzard que se reutilizan (no se inventa nada):
- **`SecureGroupHeaderTemplate`**: plantilla que crea y reparte sola un botón por miembro del
  grupo, también cuando alguien entra en mitad de un combate. Es lo que usan Grid2 y VuhDo.
- **`SecureUnitButtonTemplate`**: el botón que lanza el hechizo. Se configura con "atributos":
  `type1="spell"`, `spell1="Cura"`, `shift-type1=…`.
- **`ClickCastFrames`**: lista global donde apuntamos nuestros marcos para que el click-casting
  del propio juego y Clique también funcionen sobre ellos.
- **`StatusBar:SetValue`** y las funciones nuevas de porcentaje/curvas de color para la vida.

Librerías: **ninguna en el MVP** (Lua puro contra la API del juego; menos cosas que se rompan
con cada parche). Si en M2 la ventana de opciones se complica, valorar entonces Ace3 (el kit
de librerías habitual de addons).

Hechizos: se guardan por **ID numérico**, no por nombre, para que funcione en cualquier idioma del cliente.

## 4. Cómo probarlo y empaquetarlo

- **No hay tests automáticos dentro del juego**: un addon solo corre dentro del cliente. La
  prueba real la hace Javi jugando.
- **Chequeo automático (`tools/validate.ps1`)**: `luacheck` (un revisor de Lua; hay `.exe`
  suelto para Windows) con la lista de funciones de WoW declaradas. Caza erratas y variables
  mal escritas, no fallos de lógica.
- **Instalación de desarrollo**: enlace de carpeta (`mklink /J`) desde
  `World of Warcraft\_forever_\Interface\AddOns\ForeverHeal` al repo. Editas, escribes
  `/reload` en el juego y ves el cambio en unos 5 segundos.
- **Ver errores**: `/console scriptErrors 1`, o los addons BugSack + BugGrabber (guardan los
  errores Lua). Hay ajustes de consola para forzar los valores secretos fuera de combate y
  probar sin pelear; su nombre exacto se confirma en M0.
- **Lista de prueba manual por hito**: solo, en grupo, entrar/salir gente en combate, morir,
  `/reload` en combate, cambiar asignaciones en combate (deben esperar).
- **Empaquetado**: un zip con la carpeta `ForeverHeal/` dentro. Si se publica: fichero
  `.pkgmeta` + el empaquetador de BigWigs (el estándar para subir a CurseForge/Wago).

## 5. Riesgos y qué está prohibido

Prohibido / imposible (no negociable):
- **El addon no decide nada.** Tú eliges a quién y con qué; **una pulsación tuya = un hechizo**. Nada de "cura sola al más herido" ni cadenas automáticas.
- **Nada de hacer cuentas con datos de combate**: ni ordenar por vida, ni elegir hechizo según cuánta vida falta. El juego lo bloquea y Blizzard lo persigue.
- **Nada de saltarse los valores secretos** con trucos (leer píxeles, canales ocultos). Así es como Blizzard rompe addons… y cuentas.
- **Nada de cambiar asignaciones en combate.**
- Si se publica: gratis, código legible (sin ofuscar) y sin anuncios (política de addons de Blizzard).

Riesgos:
- **Blizzard cambia la API con cada parche** y el juego acaba de salir → addon pequeño, sin librerías, y `docs/API-FOREVER.md` al día.
- **Documentación de Forever casi inexistente** → M0 mide en vez de suponer; como referencia, leer el código de Grid2 y VuhDo (son abiertos; mirar su licencia antes de copiar nada).
- **Algún indicador de M3 puede no ser posible** → por eso van separados y después del MVP.
- **Solo se puede probar con el juego instalado y con grupo** → cada hito necesita un rato de Javi jugando.
- **Ya existe HealBot para Forever** → el valor de este proyecto es que sea simple y a medida, no competir en funciones.

## 6. Si algo no se pudiera

Plan B, de menos a más trabajo:
1. **Usar lo que trae el juego**: marcos de banda de Blizzard + su click-casting. Cero código.
2. **Grid2 + Clique**, **VuhDo** o **HealBot**, que ya funcionan.
3. **ForeverHeal reducido**: no dibujar marcos propios; solo un configurador de click-casting
   sobre los marcos de Blizzard.

## 7. Decisiones de Javi (2026-11-28)

1. **Para qué**: para aprender y para darle una vuelta al género: los addons de curación son
   todos casi iguales. Se busca **un sistema u opción diferente al típico HealBot**; aún no
   está claro cuál (ver §8).
2. **Clases**: se empieza con **sacerdote (priest)**; el objetivo es soportar todas. Por eso
   nada de hechizos escritos a fuego en el código: las asignaciones por clase van en datos.
3. **Publicar**: uso personal hasta M3; se decide en M4.
4. **Ruta del juego**: `D:\Wow\World of Warcraft\_forever_` (addons en `Interface\AddOns`).
5. **Tecla con el ratón sobre el marco**: más adelante (M4). El MVP, solo clics + Mayús/Ctrl/Alt.
6. **Marcos de Blizzard**: no se ocultan por defecto (vienen bien para comparar en pruebas).

## 7b. Decisión de M1 (2026-11-28): sobre los marcos de Blizzard

Javi prefiere aprovechar los marcos de grupo/banda de Forever (están bien hechos). M1 pasa a ser:
**ForeverHeal pone el click-casting sobre los marcos de Blizzard** (como hace Clique), sin dibujar
marcos propios. Por qué: Blizzard ya pinta vida, rango y altas/bajas, y sus marcos sí pueden
leer auras en combate (la sonda M0 demostró que un addon no). Los marcos propios y las "otras
formas de representar el grupo" (§8) quedan como capa opcional para después.

- `Frames.lua`: descubre los marcos de Blizzard (party estilo banda, party clásico, banda)
  y los que se crean más tarde; los registra para aplicar asignaciones.
- `ClickCast.lua`: asignaciones `modificador-botón → ID de hechizo` por clase, aplicadas como
  atributos fuera de combate; al quitar una, vuelve el comportamiento de Blizzard.
- Riesgo a medir: choque con el click-casting propio del juego, si está configurado.

## 8. Abierto: qué lo hace diferente

Sin decidir. Se explora después del MVP (M1), cuando ya haya algo que tocar. Para no cerrar
puertas, `Display.lua` (cómo se pinta) va separado de `Frames.lua`/`ClickCast.lua` (cómo se
lanza), de modo que cambiar el aspecto o la disposición no toque la parte segura.

Ideas de partida, todas compatibles con los valores secretos (ninguna decide por ti):
- **Menú radial**: mantener clic sobre un marco abre una rueda de hechizos, en vez de memorizar combinaciones Mayús/Ctrl/Alt.
- **Hechizo primero**: eliges la cura con una tecla y los marcos cambian para enseñar solo lo relevante para esa cura (quién está en rango, quién ya tiene ese HoT).
- **Disposición por papel**: tanques grandes y fijos, el resto pequeño, en vez de la rejilla uniforme de siempre.
- **Marcos junto al personaje**: un arco cerca del centro de la pantalla para no apartar la vista del combate.

## Fuentes

1. https://wowforeveraddons.com/articles/wow-forever-addon-api (2–20 nov 2026)
2. https://wowclassicforever.info/news/addons-api/ (23 sep 2026; cita a Blizzard vía Wowhead)
3. https://www.gamesradar.com/games/world-of-warcraft/world-of-warcraft-forever-takes-page-out-of-retails-book-as-blizzard-confirms-access-to-add-ons-will-be-restricted-in-the-throwback-mmo/
4. https://warcraft.wiki.gg/wiki/TOC_format
5. https://wowforeveraddons.com/articles/best-healer-addons-wow-forever (25 nov 2026)
6. https://wowforeveraddons.com/articles/click-casting-wow-forever y https://wowforeveraddons.com/addons/cell
7. https://theforeverguides.com/addons/raid-frames/ (datos de la beta, 29 oct 2026)
8. https://warcraft.wiki.gg/wiki/Secret_Values y https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes

## 9. Dirección elegida: rueda de rangos (2026-11-28)

Javi elige el **menú radial** como seña del addon, aplicado a los **rangos** (niveles de una
misma cura, que en Forever se usan para ajustar cuánto curas y cuánto maná gastas):

- **Clic normal** sobre un marco → lanza la cura asignada en su **rango más alto**.
- **Mantener y arrastrar** → se abre una rueda con los rangos de esa cura; sueltas sobre el
  que quieras y se lanza ese. Así el jugador no asigna rangos a combinaciones de teclas.
- Cada porción de la rueda enseña **cuánto cura aproximadamente** ese rango.

Qué es viable y qué no (a confirmar con una prueba corta, ver abajo):
- **La rueda en combate: probablemente sí.** Hay addons que lo hacen (OPie, un menú radial
  que funciona en combate): la porción se elige dentro del "entorno restringido" de Blizzard
  (un trocito de código seguro que sí puede leer la posición del ratón). Tú sigues haciendo
  una pulsación = un hechizo; el addon no decide nada.
- **Duda técnica principal**: si al soltar el botón del ratón *fuera* del marco el juego sigue
  contando el clic. Si no, hay truco (agrandar la zona sensible invisible del marco mientras
  la rueda está abierta) o se pasa a "mantener una tecla" como OPie.
- **Cuánto cura cada rango: sí**, como número (sale de la descripción del hechizo).
- **Cuánto le cura "a esa persona"**: no se puede calcular si un rango cubre la vida que le
  falta (la vida es un valor secreto). Sí se puede **dibujar**: un tramo sobre su barra de vida
  con el tamaño de la cura respecto a su vida máxima (la vida máxima de jugadores, según la
  documentación, no es secreta; comprobarlo con la sonda de M0).
- **Prohibido**: que el addon elija o preseleccione el rango "adecuado". Siempre elige el jugador.

Encaje en los hitos: **M1 no cambia** (clic = rango más alto). Se añade **M1b — Rueda de rangos**
(4-6 h) justo después, empezando por una prueba de 1 h de la duda técnica. Hace falta además
una tabla de datos "hechizo → lista de rangos (IDs)" por clase, empezando por sacerdote.

## 10. Diseño de la rueda decidido (Javi, 2026-11-28)

Sustituye al M2 original (marcos propios, aparcado). Concreta §9:

**Revisado por Javi (2026-11-28, tras las sondas v1-v5): dirección = hechizo, distancia = rango.**
Sustituye a los anillos de la primera versión de esta sección.

- **Todo con el clic izquierdo; el modificador elige la rueda:** izq. = curas; Shift+izq. = CDs
  gordos y limpiezas de debufos; Ctrl+izq. = bufos (cambiado el 2026-11-29: antes era Alt, pero
  Alt es la tecla de autolanzamiento del juego y te mandaba el bufo a ti). El derecho queda para
  el menú de Blizzard.
- **Dirección = hechizo** (máximo 6 por rueda: con más, los sectores son demasiado estrechos para
  acertar en combate). **Distancia = rango:** salen los 3-4 rangos más altos (cuántos,
  configurable). **Lo más cerca del centro = lo más fuerte**, lo más lejos = lo más bajo (Javi: si
  no, casi siempre estarías estirando hasta el final). Franjas de ~40 px por rango.
- Hechizos de un solo rango (limpiezas, casi todos los bufos): solo dirección, sin franjas.
- **Clic quieto (sin arrastrar) = seleccionar objetivo**, como Blizzard, con o sin modificador
  (Javi, 2026-11-29; antes lanzaba la cura principal). Solo se cura arrastrando.
- Por qué funciona: en combate el juego solo deja decidir al **soltar**, mirando dónde está el
  ratón (no sabe el camino); dirección y distancia salen solo de ese punto.
- Técnica (probada en sondas v3-v5): botones envueltos con `WrapScript` (código restringido) en
  OnClick con pulsar+soltar; al pulsar se abre la rueda en el cursor (los modificadores se leen
  ahí con IsShiftKeyDown/IsAltKeyDown); al soltar se elige sector+franja y se lanza con un botón
  virtual (`type-fhN`/`spell-fhN`, rango por ID). Sectores sin trigonometría (no hay `math`):
  comparando pendientes con constantes. En marcos propios el botón invisible crece a la rueda (v5).

Pasos: (1) sondas `/fh wheeltest` (hechas, v1-v5) → (2) tabla de rangos del
sacerdote (hecho) → (3) rueda real (escrita: `Wheel.lua`, capa invisible sobre cada marco de
Blizzard que crece al pulsar) → (4) prueba de Javi (15 min, `docs/PRUEBA-RUEDA.md`).

## Ideas aparcadas

- **Abrir la rueda con una tecla mantenida** (comentario de sergiosantanav, 2026-12-05): con el
  ratón sobre el marco, mantener una tecla abre la rueda; soltarla lanza lo apuntado. Viable: las
  teclas ya llegan a la capa con pulsar y soltar (ver `KEYS_ON` y `CLICK` en `Wheel.lua`); bastaría
  con que una tecla configurable haga lo del clic izquierdo. Riesgo: al sacar el ratón de la capa
  se sueltan las teclas y puede no llegar el soltar (la rueda se cierra sola a los 1,5 s). Unas
  2-3 h más prueba en el juego. **Solo se retoma si el usuario contesta que le interesa mucho.**
