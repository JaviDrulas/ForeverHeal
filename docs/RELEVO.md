# Relevo — ForeverHeal (2026-11-28, M1 en código)

## Hecho
- M0 cerrado (resultados en `docs/API-FOREVER.md`).
- Decisión de M1 (PLAN §7b): click-casting sobre los marcos de Blizzard, sin marcos propios.
- M1 escrito: `Frames.lua` (descubre CompactPartyFrameMember1-5, CompactRaidFrame1-40,
  CompactRaidGroupXMemberY, PartyFrame.MemberFrame1-4; gancho a CompactUnitFrame_SetUpFrame
  que solo re-escanea por nombre), `ClickCast.lua` (asignaciones por clase → atributos
  `<mods>-type<N>`/`spell<N>`; al quitar, vuelve lo de Blizzard), comandos `/fh bind|unbind|
  list|reset|frames|probe`. Marco de prueba de M0 retirado. Gate en verde.

## Resultado de la prueba (Javi, 2026-11-28)
- **Party: funciona perfectamente.** Todas las asignaciones lanzan su hechizo sobre los marcos
  de Blizzard, sin errores.
- **Banda: probada por Javi, OK.** M1 cerrado.

## Falta
1. M1 cerrado. **Siguiente (decisión de Javi, 2026-11-28): el menú radial de habilidades**
   (idea de §8): mantener/pulsar sobre un marco de Blizzard abre una rueda de hechizos y se
   elige uno. Es lo principal del addon; M2 original (marcos propios) queda aparcado.
   - Presentar plan antes de programar. Restricción clave: en combate solo se pueden
     mostrar/ocultar/mover marcos seguros desde código "restringido" (SecureHandler*,
     `WrapScript`, atributos `_onclick`/`_onstate`); la rueda tiene que ser de botones
     seguros y la unidad tiene que pasarse en ese entorno. Hacer una sonda pequeña primero.
   - Hechizos de la rueda: por clase, en datos (como las asignaciones de M1).
   - **Diseño decidido (PLAN §10): anillos.** Sonda escrita (`/fh wheeltest`, commit c8f7002);
     espera la prueba de Javi (`docs/PRUEBA-RUEDA.md`), resultado con `node tools/read-probe.mjs`.
2. Para más adelante (Javi le da vueltas): marcos propios por grupo, quizá en formato circular.
2. Riesgos a vigilar: nombres de marcos distintos en Forever, choque con el click-casting
   del juego (`C_ClickBindings`), "acción bloqueada" por taint.
3. Después: M2 (ventana de opciones) o empezar a explorar §8 (qué lo hace diferente).

## Notas
- Remoto: GitHub privado JaviDrulas/ForeverHeal (push tras cada commit en verde).

## Rueda: resultado de las sondas (2026-11-28 noche) y decisión
- v1 y v2 de `/fh wheeltest` (WheelProbe.lua), probadas por Javi fuera de combate:
  - Pulsar (OnClick con down) llega siempre; `self:GetMousePosition()` y
    `wheel:GetMousePosition()` funcionan en el código restringido; la rueda se muestra y se coloca.
  - Soltar (OnClick con up) **solo llega si sueltas encima del mismo marco**. Al arrastrar fuera:
    nada. Clic quieto (pulsar+soltar en el sitio) → `return` (nil) en el up → **sí lanza** la cura
    normal, aunque ActionButtonUseKeyDown=1.
  - `SetHitRectInsets` **no existe** en el entorno restringido (log "can: no"); `SetFrameLevel` sí.
  - `WrapScript(frame, "OnMouseUp")` no da error pero **nunca se dispara** en los marcos de Blizzard.
  - Lanzar rango por ID con botón virtual (`type-fhup`/`spell-fhup`=2050) **sin probar** aún.
- **Decisión de Javi: rueda de DOS CLICS.** Pulsar sobre el marco abre la rueda en el cursor;
  luego clic en una porción lanza ese hechizo/rango. Clic rápido sin mover = cura de siempre.
  (Descartado por Javi: "mantener una tecla" estilo OPie.) Sigue valiendo el diseño de anillos
  (PLAN §10): interior = rangos de la cura de ese botón, exterior = los demás hechizos asignados.
- Idea técnica para dos clics: al pulsar, en el código restringido, pasar la unidad a las porciones
  (`slice:SetAttribute("unit", self:GetAttribute("unit"))`) — las porciones son botones seguros
  SecureActionButton con ratón; al soltar en el sitio (up "center") → cerrar rueda y lanzar normal;
  si no llega el up, la rueda queda abierta hasta el clic en una porción (cerrarla en el post del
  OnClick de la porción) o un clic fuera (pensar cómo: RegisterAutoHide o fondo clicable seguro).
  Ojo: la rueda ahora mismo queda abierta si no llega el up.
- **Sonda v3 escrita** (`/fh wheeltest`, WheelProbe.lua): la rueda tiene 4 porciones que son
  botones seguros propios (SecureActionButtonTemplate, "AnyDown") con hechizo por ID (2050 R1,
  2052 R2, 139, 17); al pulsar el marco se les pasa la unidad; soltar rápido y quieto = cura de
  siempre; mover >12 px o mantener >0,35 s = la rueda queda abierta; clic en porción la cierra
  (post del WrapScript); autoocultar a 1,5 s con el ratón fuera. Apunta además si hay `GetTime`
  y `RegisterAutoHide` en el código restringido, los hechizos lanzados de verdad
  (UNIT_SPELLCAST_SUCCEEDED) y bloqueos (ADDON_ACTION_BLOCKED).
- **Resultado v3 (Javi, fuera de combate): funciona.** Cada porción lanzó su ID exacto (2050, 2052,
  139, 17), también sobre party1; clic quieto = cura de siempre (2053, rango máx.). `GetTime` NO
  existe en el código restringido; `RegisterAutoHide` sí. Falta probarlo en combate.
  Javi: "funciona bastante bien", pero preferiría mantener-y-soltar.
- **Sonda v4 escrita** (gesto corto): soltar dentro del mismo marco tras moverse >6 px = porción de
  esa dirección por botón virtual `fh<dir>` (type/spell en el marco de Blizzard); salir del marco =
  la rueda queda abierta (dos clics de v3). Apunta también si OnEnter de las porciones llega con el
  botón pulsado (serviría para resaltar). Guía en `docs/PRUEBA-RUEDA.md`.
- **Resultado v4 (Javi, fuera de combate): funciona** (flick up/down/left/right lanzan 2050/2052/
  17/139), pero sus marcos son 92x44 y cuesta no salirse; depende de cómo tenga cada uno sus marcos.
  OnEnter de las porciones **sí llega con el botón pulsado**. Javi pregunta por marcos propios.
- **Sonda v5 escrita**: 2 marcos propios de prueba (player, party1; 70x18, debajo del personaje).
  El dibujo (StatusBar) va aparte del botón seguro invisible; al pulsar, el código restringido
  centra el botón en la rueda y lo agranda a 300x300 (SetPoint/SetWidth/SetHeight) para que el
  soltar llegue siempre; al ocultarse la rueda (WrapScript OnHide) vuelve a su sitio desde
  atributos fh-hx/fh-hy. La porción apuntada se ilumina con un OnUpdate normal (solo pinta).
- **Resultado v5 (Javi, 2026-11-28, fuera de combate): EL GESTO FUNCIONA con marcos propios.**
  Arrastres largos (hasta 135 px) sobre una barrita de 70x18 lanzan la porción correcta (2050,
  2052, 17, 139); clic quieto = rango alto (2053). El botón invisible vuelve a su sitio.
  **PERO salió un aviso de errores Lua del juego que ofrecía desactivar el addon.** Sin texto aún:
  no hay BugSack ni log con el error. El registro acaba en un `owndown` sin soltar (22:51:04):
  sospecha = soltar fuera de la rueda / autoocultar → OnHide restaurando el botón, o el OnUpdate
  (código normal) tocando texturas de la rueda protegida, o UpdateBar con vida secreta.
  Combate y party1 siguen sin probar.
- **Error de v5 resuelto (2026-11-28):** era `WheelProbe.lua:197: attempt to call a nil value`
  (Count 90): el OnUpdate del resaltado llamaba a `wheel:GetMousePosition()`, que solo existe en
  el código restringido. Ahora usa `GetCursorPosition()` / escala efectiva contra
  `wheel:GetCenter()`. Sin probar aún en el juego (que se vea el resaltado y no salga el aviso).
- **Siguiente:** que Javi repita `/fh wheeltest` (resaltado sin aviso; luego en combate y con
  party1). Luego: plan de marcos propios (cabecera de
  grupo segura, vida, nombre, rango…) con la rueda de verdad; presentarlo antes de programar.

## Tabla de rangos comprobada (2026-11-28, /fh spells, sacerdote nivel 35)
- `ForeverHeal/Ranks.lua`: los 19 hechizos y todos sus IDs EXISTEN en el cliente (ninguno falta);
  los conocidos cuadran con el libro. Libro leído con la API nueva (`C_SpellBook`).
- Hechizos propios de WoW Forever que no están en la tabla (IDs altos): Destello desconcertante
  1277455, Plan de contingencia 1277462/1277634, Palabra de las Sombras: muerte 1309595, ¡Eureka!
  (racial). Falta saber si alguno se lanza sobre aliados (preguntado a Javi).
- Ojo diseño: a nivel 60 la rueda de curas tendría 7 hechizos (máximo 6 direcciones) → elegir
  cuáles entran (configurable). Siguiente: boceto de la rueda de verdad antes de programar.

## Relevo (2026-11-28, tarde-noche): siguiente = RUEDA DE VERDAD
Hecho en esta sesión: error Lua de v5 arreglado (resaltado usaba GetMousePosition fuera del código
restringido → ahora GetCursorPosition/GetCenter); diseño nuevo en PLAN §10 (dirección = hechizo,
distancia = rango, lo más cerca = lo más fuerte; clic izq. = curas, Shift = CDs y limpiezas,
Alt = bufos; clic quieto configurable: izq. = cura principal, Shift/Alt = nada); `Ranks.lua`
(tabla del sacerdote, comprobada con `/fh spells`) + Plan de contingencia (1277462/1277634) en "cd".
Destello desconcertante y Palabra de las Sombras: muerte son contra enemigos → fuera.

Pendiente de Javi: prueba de la v5 EN COMBATE (`/fh wheeltest`, arrastres en combate, `/reload`).
Al empezar: `node tools/read-probe.mjs` → mirar filas con combate=true y ADDON_ACTION_BLOCKED.

Siguiente tarea: programar la rueda real (2-3 h). Javi aprobó el boceto (las posiciones y qué
entra en cada rueda serán editables en ajustes más adelante). Puntos:
- Una rueda por modificador (heal/cd/buff), con los hechizos de `ns.Ranks[clase]` filtrados por
  conocidos; máx. 6 direcciones fijas por rueda (dirección fija por hechizo, no se mueve al subir
  de nivel). A nivel 60 hay 7 curas: por defecto quitar Curación inferior al conocer Curar R2.
- Franjas por distancia: N rangos más altos (`ns.TopKnownRanks`, N=3 por defecto, configurable),
  el más fuerte pegado al centro; ~40 px por franja; hechizos de 1 rango = solo dirección.
- Sectores sin `math` en el código restringido (comparar pendientes con constantes, tan 30°/60°
  para 6 sectores). Modificador leído al pulsar (IsShiftKeyDown/IsAltKeyDown en restringido).
- Botones virtuales `fh<dir><franja>` con type/spell por ID en cada marco (Blizzard y propios);
  rehacerlos en SPELLS_CHANGED fuera de combate (cola RunOutOfCombat).
- Reutilizar lo probado en WheelProbe.lua v5 (botón invisible que crece en marcos propios,
  OnHide restaura, resaltado con GetCursorPosition). Presentar el plan de código antes de programar.

## Rueda de verdad escrita (2026-11-28, noche) — espera la prueba de Javi
- `ForeverHeal/Wheel.lua`: sustituye a la sonda (`WheelProbe.lua` y `/fh wheeltest` retirados; están
  en el historial de git). Guía de prueba: `docs/PRUEBA-RUEDA.md`. Interruptor: `/fh wheel on|off`.
- **Decisión técnica: capa invisible sobre cada marco de Blizzard** (botón seguro hijo del marco,
  mismo tamaño, `ForeverHealCatcherN`). Por qué: el soltar solo llega al mismo botón donde pulsaste y
  los marcos de Blizzard son pequeños (92x44); la capa crece a 2x la rueda al pulsar (como v5) y
  vuelve a cubrir su marco en el OnHide de la rueda. Unidad: `useparent-unit` + copia de
  `unit` del marco al pulsar. Clic der./central/laterales: `SetPassThroughButtons` (si el cliente no
  lo tiene, la capa hace de todo y el der. es `togglemenu`); ratón: `SetPropagateMouseMotion`.
- Al soltar: sector (6, pendientes con tan30) + franja (r² contra umbrales; 8 px zona muerta, 40 px
  por franja, cancelar a +24 px de la última) → botón virtual `fh<h|c|b><dir><franja>` con
  `*type`/`*spell` por ID (con `*` para que valga con Shift/Alt aún pulsados).
- Rueda segura invisible (`ForeverHealWheel`) + dibujo en marcos normales anclados a ella (iconos con
  "R<n>", resaltado amarillo, texto con el hechizo apuntado).
- Asignaciones de M1 con el botón izq. pasan también a la capa (ClickCast `SetBindings`). Defaults:
  fuera `shift-1`/`alt-1` (ahora son ruedas); en partidas ya guardadas siguen pero no hacen nada.
- Datos: `dir` fijo por hechizo y `replacedBy` en `Ranks.lua`. Franjas = `ns.db.wheel.bands` (3).
- Registro para probar: `ForeverHealDB.wheelLog` (pick/quick/cancel/cast/bloqueos), lo enseña
  `node tools/read-probe.mjs`.
- **Sin probar en el juego.** Riesgos: que la rueda salga desplazada si el marco tiene otra escala
  que UIParent; que `SetPassThroughButtons`/`SetPropagateMouseMotion` no existan en Forever (se
  pierde tooltip al pasar el ratón); combate.
- Siguiente: prueba de Javi (`docs/PRUEBA-RUEDA.md`) → arreglar lo que salga → ajustes (qué va en
  cada dirección, franjas, clic quieto) en una ventana de opciones.

## Relevo (2026-11-28, madrugada): la rueda no lanzaba nada — arreglo sin probar
- Javi: ve la rueda y las páginas (Ctrl/Shift/Alt), pero **no se lanza ninguna habilidad** (ni el
  clic quieto, se entiende). No había registro guardado (faltaba /reload).
- Sospecha y arreglo (commit siguiente a 0fd10b8): la capa era `SecureActionButtonTemplate`; con
  ActionButtonUseKeyDown=1 esa plantilla probablemente solo lanza al PULSAR y la rueda lanza al
  SOLTAR. Ahora es `SecureUnitButtonTemplate` (la de la sonda v5, que sí lanzó al soltar). Además
  los botones virtuales van con y sin `*` (`type-fhh11` y `*type-fhh11`).
- Nuevo: `/fh wheel debug` escribe en el chat lo que decide la rueda (down/pick/quick/cancel/cast);
  el registro también apunta cada pulsar ("down", rueda, unidad).
- **Siguiente:** que Javi haga /reload, `/fh wheel debug` y un par de gestos; con lo que salga en el
  chat (o `node tools/read-probe.mjs` tras /reload) se ve dónde se corta: si sale "pick" pero no
  "cast", el problema está en el lanzar (plantilla/atributos/unidad); si no sale "down", la capa no
  recibe el clic. Luego seguir `docs/PRUEBA-RUEDA.md`.

## Relevo (2026-11-29): la rueda YA lanza; falla el buff a un compañero
- Javi: con `ac714d0` funciona "perfectamente". El registro lo confirma: antes de las 23:53 había
  "pick" sin "cast" (plantilla vieja, solo lanzaba al pulsar); tras el /reload, cada pick lanza. No
  estaba "pillado": era el fallo de plantilla y el arreglo lo resolvió.
- **Fallo nuevo:** Alt (rueda de buffs) sobre el marco de un compañero le lanza el buff a Javi.
  En el registro todas las pruebas son sobre su propio marco ("down b player"), así que aún no se
  ve qué unidad lleva la capa al pulsar sobre el compañero.
- Sospechas, por orden: (1) el marco de grupo de Blizzard no tiene el atributo `unit` cuando lo
  copiamos (`host:GetAttribute("unit")`, línea ~44 de `Wheel.lua`) → la capa va sin unidad y el
  autolanzar sobre ti mismo lo manda a Javi; (2) `CastSpellByID(id, unit)` del cliente ignora la
  unidad (probar a pasar `*unit-fh...` explícito, o el hechizo por nombre con rango).
- **Siguiente:** que Javi pruebe con `/fh wheel debug` un buff y una cura sobre un compañero (¿la
  cura también le cae a él?), /reload, y leer `node tools/read-probe.mjs`: la fila "down" dice la
  unidad. Si sale `nil` o `player` → sospecha 1 (sacar la unidad de `frame.unit` / `displayedUnit`
  fuera de combate y guardarla como atributo de la capa). Si sale `party1` → sospecha 2.

## Resuelto (2026-11-29): el buff a un compañero caía en Javi por la tecla de autolanzamiento
- El registro daba `party1` al pulsar: la unidad llegaba bien. La causa era la **tecla de
  autolanzamiento** del juego (Opciones > Combate), en Alt por defecto: con Alt pulsado el cliente
  te lanza el hechizo a ti. Con la tecla en "Ninguna", el buff le llega al compañero (probado por Javi).
- Arreglo elegido por Javi: aviso al entrar si está en Alt + `/fh selfcast` (la pone en Ninguna y
  guarda). No se cambia sola: es un ajuste del jugador.
- Pendiente: probar en el juego el aviso y `/fh selfcast` (volver a ponerla en Alt antes, para ver el aviso).

## Hecho (2026-11-29): aviso en ventanita; la cura por rango, probada y quitada
- El aviso de autolanzamiento es una ventanita de Blizzard (Quitarla / Ahora no / No avisar más):
  probado por Javi, funciona.
- La cura media por rango en la etiqueta de la rueda ("Curar (R1) · ~366") se probó y se quitó:
  a Javi no le parece limpio. La etiqueta vuelve a ser nombre y rango.
- Los indicadores (debuffs, rango, aggro) se quedan en los marcos de Blizzard: Javi los quiere así.

## En curso (2026-11-29): la rueda como quesito (boceto de Javi)
- Porciones = habilidades conocidas de esa rueda (máx. 8, Javi); anillos = rangos (`wheel.bands`);
  un solo rango = porción entera. Centro = círculo con el nombre del compañero (color de clase);
  soltar dentro sigue siendo el clic quieto. `DEADZONE` pasa de 8 a 22 px.
- Dibujo: imágenes en `ForeverHeal/Media` (anillos, porción entera, centro, medio plano), generadas
  con `python tools/make-wheel-art.py`. Las porciones salen de recortar cada anillo con DOS máscaras
  de medio plano giradas (`CreateMaskTexture` + `SetRotation`): no hace falta una imagen por número
  de porciones. Color por rueda (curas verde, CDs naranja, bufos azul); la pieza bajo el ratón se ilumina.
- Código seguro: la porción sale de productos vectoriales con las fronteras precalculadas como
  atributos de la cabecera (`fh-b<n>-<i>x/y`) y `fh-ns-<letra>` = nº de porciones. Comprobado con un
  script que coincide con el dibujo (atan2) en 14.000 puntos al azar.
- Sin probar en el juego. Lo que más puede fallar: que las máscaras no giren (`SetRotation` en
  máscaras) o giren al revés (porciones dibujadas en espejo respecto a lo que se lanza). Si pasa,
  mirar `HalfMask` en `Wheel.lua`. Ficheros nuevos de imagen: hay que CERRAR el juego, no vale /reload.
- Después: Javi decide si vamos a marcos propios redondos (ojo: en combate el addon no lee auras).

## Relevo (2026-11-29, tarde): quesito OK; siguiente = marcos propios (investigar cómo trackean auras)
- **Quesito probado por Javi: funciona y le gusta** (máscaras giradas OK en Forever).
- Pega de Javi: los quesitos tapan al resto del grupo y el cuadrado del marco de Blizzard contra
  nuestro círculo queda feo. Quiere **marcos propios (custom)**, redondos, ocultando los de Blizzard,
  que se comporten igual (color de clase, vida, buffs y debuffs) y que el jugador coloque cada uno
  donde quiera. Banda: por grupos o similar (sin pensar aún).
- Javi pregunta cómo lo hace **HealBot** ("creo que ellos trakean todo sin problemas").
- Bloqueo conocido: en M0 `C_UnitAuras.GetAuraDataByIndex` en combate dio "Auras cannot be accessed
  when secret while tainted by 'ForeverHeal'" (docs/API-FOREVER.md). Los marcos de Blizzard sí pueden.
- **Siguiente (paso 1, 1-2 h):** averiguar cómo enseñan auras en combate HealBot/Cell en Forever:
  mirar si están instalados en `D:\Wow\World of Warcraft\_forever_\Interface\AddOns` y leer su
  código de auras (si no, docs/web: wowforeveraddons.com, warcraft.wiki.gg Secret_Values). Candidatas:
  `C_UnitAuras.GetUnitAuras` con valores secretos pasados tal cual a widgets (SetTexture, Cooldown),
  `GetAuraDataByAuraInstanceID`, `IsAuraFilteredOutByInstanceID`, eventos `UNIT_AURA` con updateInfo,
  plantillas de aura de Blizzard. Luego una sonda en el juego (en combate, en grupo).
- **Paso 2 si se puede:** prototipo de marco propio redondo (color de clase, vida pintada con
  StatusBar, buffs/debuffs), movible; la rueda se abre alrededor del propio marco. Plan antes de programar.
- Paso 3 si no se puede: decidir con Javi con los datos de la sonda.

## En curso (2026-11-29, noche): sonda de auras para los marcos propios
- HealBot/Cell no están instalados en Forever. HealBot tiene versión de Forever (de pago no; en
  CurseForge), pero no pude descargarla desde aquí (el permiso de descarga lo bloqueó). Cell no tiene.
- La web no dice cómo lo hacen. Pistas: en Forever valen las reglas de Midnight; la wiki dice que
  `C_UnitAuras.GetUnitAuras` admite filtros `HELPFUL|RAID`, `RAID_IN_COMBAT`, `RAID_PLAYER_DISPELLABLE`
  y que `auraInstanceID`, `isHelpful`, `isHarmful`, `isRaid`... nunca son secretos; el resto sí puede
  serlo. Cell (Midnight retail) enseña los auras "no secretos" con reloj y los secretos sin reloj.
- Hecho: `/fh auras` (`ForeverHeal/AuraProbe.lua`) guarda qué filtros y funciones por
  auraInstanceID van, y abre una tira de iconos que se repinta con UNIT_AURA (también en combate),
  contando OK/fallos de cada paso (SetTexture del icono, Cooldown con GetAuraDuration, cargas).
  `node tools/read-probe.mjs` lo imprime. Pasos para Javi: `docs/PRUEBA-AURAS.md`.
- **Siguiente:** Javi hace la prueba (cerrar el juego, hay fichero nuevo). Con el resultado:
  si la tira enseña iconos en combate → plan del marco propio redondo (paso 2). Si da error en
  combate → pedir a Javi que instale HealBot de Forever y leer su código de auras.
- **Resultado ronda 1 (Javi):** fuera de combate todo va (iconos, reloj con GetAuraDuration +
  SetCooldownFromDurationObject, cargas). En combate, `GetUnitAuras` da el mismo error que M0
  ("Auras cannot be accessed when secret while tainted"): el addon NO puede pedir auras en combate.
  Ojo: fuera de combate ningún campo de aura es secreto; `GetAuraDispelTypeColor` pide (aura, curva).
- **Ronda 2 (en prueba):** `AuraMirror.lua` copia los iconos que ya pintan los marcos de Blizzard
  (`frame.buffFrames/debuffFrames[i].icon:GetTexture()` → nuestro SetTexture), cada 0,25 s y tras
  `CompactUnitFrame_UpdateAuras`. Foto automática al entrar en combate. Si las filas «Blizz» siguen
  llenas en combate → marcos propios viables "a caballo" de los de Blizzard (ocultos con alpha 0).
  Si no → otra idea: mover (SetParent) los propios iconos de Blizzard a nuestro marco.

## Relevo (2026-11-29, noche): ronda 2 del espejo, vacía — siguiente = ronda 3
- **Resultado ronda 2 (Javi):** las filas «Blizz» nunca se llenaron. Causa (read-probe): en Forever
  el marco de grupo (`CompactPartyFrameMemberN`) **no tiene `buffFrames`/`debuffFrames`**: usa el
  sistema nuevo de auras. Claves que tiene: `AddPrivateAuraAnchor`, `SetPrivateAuraAnchorUnit`,
  `UpdatePrivateAuras`, `GetAuraOrganizationType`, `BigDefensiveBuff` (tabla), `DispelOverlay`,
  `maxBuffs`, `maxDebuffs`, `aurasDirty`, `buffAuraSize`... Los iconos son hijos sin clave "buff".
- En combate, hasta `GetAuraDataByIndex("player")` da el error de taint: tampoco tus propias auras.
- Fuera de combate ningún campo de aura es secreto; `GetUnitAuras` va con todos los filtros.
- **Siguiente (ronda 3), por orden:**
  1. Pedir a Javi que instale **HealBot de Forever** (CurseForge) y leer su código de auras en
     `D:\Wow\World of Warcraft\_forever_\Interface\AddOns\HealBot*` (el más decisivo; desde aquí
     no se puede descargar: el permiso lo bloqueó).
  2. En paralelo, sonda: recorrer `frame:GetChildren()`/`GetRegions()` del marco de Blizzard para
     encontrar sus iconos de aura (tipo, nombre, textura), y adaptar `AuraMirror.lua` a lo que salga.
  3. Mirar `C_UnitAuras.AddPrivateAuraAnchor` (Blizzard pinta el aura en un marco nuestro): ¿sirve
     solo para auras privadas o para todas?
  4. Si nada va: mudar (SetParent) el contenedor de auras de Blizzard a nuestro marco.

## En curso (2026-11-29, noche): ronda 3 de la sonda de auras
- HealBot sigue sin estar instalado en Forever (vía 1 del plan pendiente de Javi).
- Hecho (código, gate verde, a falta de prueba en el juego):
  - **Vía evento** (`ForeverHeal/AuraEvents.lua`, filas verdes «Evento»): foto completa con
    `GetUnitAuras` fuera de combate y, en combate, la lista se lleva con el 2º argumento de
    `UNIT_AURA` (`updateInfo.addedAuras` / `removedAuraInstanceIDs` / `updatedAuraInstanceIDs`),
    sin llamar a la API de lista. Mide si updateInfo llega en combate, qué campos llegan secretos,
    si SetTexture del icono va, y si `GetAuraDuration(unit, id)` y
    `GetAuraDataByAuraInstanceID` van en combate. Punto débil: un `isFullUpdate` en combate vacía la lista.
  - **Vía hijos** (`AuraMirror.lua`): si el marco no tiene buffFrames, busca iconos de aura en los
    hijos (hasta 3 niveles: textura en .icon/.Icon/.Texture + un Cooldown) y los copia a «Blizz».
    La foto guarda además el árbol de hijos/regiones del marco (`mirror.tree`) para read-probe.
  - `AddPrivateAuraAnchor` (punto 3 del plan): por lo que se sabe de Midnight, solo sirve para
    auras **privadas** (las que el juego esconde a todos los addons); no se prueba.
- Pasos para Javi: `docs/PRUEBA-AURAS.md`, sección «Ronda 3».
- **Siguiente:** con el resultado (`node tools/read-probe.mjs`, secciones «Vía evento» y «Árbol de hijos»):
  - si «Evento» se llena en combate → marcos propios viables con esa vía: plan del marco redondo (paso 2).
  - si solo «Blizz» → marcos propios "a caballo" de los de Blizzard (ocultos con alpha 0).
  - si nada → HealBot de Forever instalado por Javi y leer su código; o mudar (SetParent) los iconos de Blizzard.
- **Resultado ronda 3 (Javi: "no parece que haya cambios"):**
  - Vía evento: `updateInfo` llega en combate, pero `isFullUpdate` es un **booleano secreto** y el
    `if` de la sonda petaba (39 errores), así que nunca leyó `addedAuras`. Pintar iconos ya
    guardados en combate SÍ va (SetTexture 174 OK en combate). `GetAuraDuration(id)` en combate:
    error de taint → sin reloj en combate.
  - Vía hijos: el marco `CompactPartyFrameMemberN` no tiene NINGÚN icono de aura entre sus hijos
    (solo barras, rol, ready check, ping y nuestro catcher); `BigDefensiveBuff` tampoco cuelga de él.
- **Ronda 3b (en prueba, gate verde):** la vía evento mira `IsSecret(isFullUpdate)` y lee
  added/removed/updated por separado (anota qué partes llegan secretas); el reloj solo fuera de
  combate. La vía Blizz busca en TODO el juego (`EnumerateFrames`) iconos con reloj o con
  "aura/buff" en el nombre, y se queda los que cuelgan de un marco de grupo o están anclados a él;
  la foto mira el marco del propio jugador, lista lo encontrado y describe `BigDefensiveBuff`.
  Javi solo necesita `/reload` (sin ficheros nuevos). Pasos: `docs/PRUEBA-AURAS.md`, «Ronda 3b».

## Relevo (2026-11-29, madrugada): sonda de auras cerrada — ninguna vía da auras en combate
- **Resultado ronda 3b (Javi):** los marcos de Blizzard SÍ enseñan buffs/debuffs, pero:
  - **Vía evento, muerta:** en combate TODO `updateInfo` es secreto: `addedAuras`,
    `removedAuraInstanceIDs`, `updatedAuraInstanceIDs` son tablas secretas (`ipairs` → "table
    expected, got secret") e `isFullUpdate` booleano secreto. No se puede llevar la lista.
  - **Vía Blizz, muerta:** los iconos de aura del marco de grupo son **objetos prohibidos**
    (`BigDefensiveBuff:GetObjectType()` → "Attempt to access forbidden object from code tainted by
    an AddOn"); por eso no salen en `GetChildren` ni en `EnumerateFrames`. No se pueden copiar ni mover.
  - Lo único que va en combate: pintar con SetTexture iconos guardados FUERA de combate. El reloj
    (`GetAuraDuration`) en combate: bloqueado.
- **Conclusión:** un addon en Forever NO puede enseñar auras de grupo en combate por sí mismo.
- **Opciones para decidir con Javi (siguiente paso, presentarlas con recomendación):**
  1. **Marco híbrido (recomendada, 2-4 h de prototipo):** seguir usando los marcos de Blizzard (que
     pintan los auras ellos mismos) pero vestirlos: poner a alpha 0 sus partes cuadradas no
     prohibidas (Background, HealthBar, bordes...) y dibujar encima/debajo nuestro círculo con color
     de clase y vida (la vida secreta se pasa a una StatusBar). Pega: la posición la manda el
     contenedor de Blizzard (Modo edición), no se puede colocar cada marco donde se quiera, y no se
     controla dónde caen sus iconos de aura (sí su tamaño: `SetBuffAuraSize`... ¿accesible?).
  2. **Marcos propios sin auras en combate:** redondos y libres, auras solo fuera de combate (o
     congeladas al entrar). Pobre para un sanador.
  3. **Instalar HealBot de Forever** y leer su código, por si hay una vía que no hemos visto (poco
     probable tras esto, pero barato si Javi lo descarga: 15 min).
- La sonda (`AuraProbe.lua`, `AuraMirror.lua`, `AuraEvents.lua`, `/fh auras`) puede quedarse de
  momento; quitarla cuando se decida el camino.
- **Decisión de Javi (2026-11-29): marco híbrido.** Quiere ver cómo quedaría (prototipo). HealBot de
  Forever ya está instalado en `D:\Wow\World of Warcraft\_forever_\Interface\AddOns\HealBot*`, y
  Javi ha visto que **tampoco enseña los debuffs en combate** (confirma la conclusión: lo de los
  auras en combate es solo de retail). Echarle un ojo opcional a su código, por si hay alguna idea
  para vestir/colocar marcos. Siguiente: plan del marco híbrido (presentar antes de programar) y prototipo.

## En curso (2026-11-29, noche): prototipo del marco híbrido, a falta de prueba en el juego
- Hecho (gate verde): `ForeverHeal/Skin.lua`. Sobre cada marco `Compact*` de Blizzard (el party
  clásico no se toca): alfa 0 a todas sus regiones salvo `RoleIcon` y `StatusText`, y a los hijos
  `PowerBar` y `TempMaxHealthLoss`; la barra de vida se recorta con una máscara redonda
  (`Media/disc.tga`) y se llena en vertical si el marco es más ancho que alto (si no, en
  horizontal); debajo un disco oscuro, encima un aro (`Media/ring.tga`) con color de clase y el
  nombre (`UnitName`, pasado tal cual a SetText por si es secreto). Tamaño del círculo = lado corto.
- Taint: nada se escribe en tablas de Blizzard (todo en `skins[frame]`); lo que toca piezas suyas,
  solo fuera de combate (`RunOutOfCombat`); aro/nombre van en un marco normal hijo y se repintan
  en combate. Ganchos: `CompactUnitFrame_UpdateAll`/`UpdateName` (repintar y re-esconder),
  `DefaultCompactUnitFrameSetup` y `OnSizeChanged` (re-vestir).
- `/fh skin [on|off]` (`ns.db.skin`, por defecto encendido). Imágenes nuevas generadas por
  `tools/make-wheel-art.py` (hay que CERRAR el juego, no vale /reload).
- Pasos para Javi: `docs/PRUEBA-HIBRIDO.md`.
- Lo que más puede fallar: que Blizzard vuelva a enseñar alguna pieza en combate (no podemos
  re-esconderla hasta salir), que el relleno no respete la máscara, o un "acción bloqueada" al
  tocar alfas de piezas de un marco protegido (entonces mirar `HideBlizzardParts`).
- Ideas para después: resaltado de objetivo y aggro en el aro (ahora están escondidos), tamaño de
  los iconos de aura con `frame:SetBuffAuraSize`/`SetDebuffAuraSize` (existen como métodos),
  quitar la sonda de auras (`AuraProbe/AuraMirror/AuraEvents`, `/fh auras`).

## Relevo (2026-11-30): marco híbrido visto en el juego — funciona
- **Javi (pantallazos):** los círculos salen bien en party (aro de color de clase, nombre, vida).
  Pide que la **rueda salga siempre del centro del marco**, no de donde pulsa el ratón.
- Hecho (gate verde, sin probar): en `Wheel.lua` la rueda se centra en el marco; y soltar dentro
  del círculo del marco cuenta como clic quieto (`fh-dz2` en la cabecera = el mayor entre el radio
  del marco² y DEADZONE²; lo usan el código seguro y `Pick`), para que un clic quieto en el borde
  no lance una porción. La franja 1 empieza donde acaba esa zona (queda algo más estrecha).
- Visto en los pantallazos: el marco de Edkas tiene un **recuadro morado** detrás del círculo:
  casi seguro es el `DispelOverlay` de Blizzard (perjuicio disipable; morado = maldición). No lo
  escondemos (es información útil, quizá sea un objeto prohibido). Preguntar a Javi si le molesta.
- **Siguiente:** que Javi pruebe la rueda centrada (clic quieto en el borde = cura normal; gesto
  desde el centro) y siga con `docs/PRUEBA-HIBRIDO.md` (combate, banda). Luego: resaltado de
  objetivo/aggro en el aro, tamaño de iconos de aura, quitar la sonda de auras.

## Relevo (2026-11-30, tarde): orbes hechos; la vida del círculo no cuadra con la real
- Hecho y probado por Javi: rueda centrada, Modo edición sin borde, título «Grupo» oculto
  (`Skin.lua`, `SkinTitle`), aviso de marcos clásicos, rueda proporcional (`Wheel.lua`, `REFSIDE`
  60, `MINSCALE` 0.5; banda sin probar, sin prisa), aspecto de orbe (shadow/outline/ring/gloss,
  nombre con OUTLINE; `tools/make-wheel-art.py`). Javi: "no ha quedado mal".
- Aviso de disipar (`DispelOverlay`): el recorte en redondo NO funciona (sigue cuadrado). Javi lo
  acepta así; el código queda (`RoundPart`, inofensivo).
- Previsión de curas: `PREDICT_KEYS` ya no se esconden y se recortan. Como son texturas sueltas, la
  vida pasó a llenarse en HORIZONTAL. **Problema (pantallazos de Javi):** la barra de vida es un
  rectángulo ancho y el círculo enseña solo el centro → con 25 % de vida el círculo parece vacío y
  con 75 % lleno; la previsión igual. No cuadra con la barra real.
- **Siguiente (plan propuesto, falta el sí de Javi):** hacer la barra de vida de Blizzard CUADRADA
  (lado = lado corto del marco) y centrada: `bar:ClearAllPoints(); SetPoint("CENTER", frame);
  SetSize(d, d)` fuera de combate, guardar sus anclajes originales para `/fh skin off`, y
  re-aplicar en `DefaultCompactUnitFrameSetup`/`OnSizeChanged` (Blizzard la re-ancla). Con la barra
  cuadrada el círculo enseña la barra entera y la previsión cuadra. Prueba rápida que se le propuso
  a Javi: marcos cuadrados en Modo edición (ancho = alto) para confirmar la teoría.
- Plan B (lo sugiere Javi si los orbes no van): volver a los cuadrados reales de Blizzard con el
  mismo vestido (aro → borde, brillo, etc.).
- Pendientes: resaltado de objetivo/aggro en el aro; quitar la sonda de auras
  (`AuraProbe/AuraMirror/AuraEvents`, `/fh auras`); probar en banda.

## En curso (2026-11-29): barra de vida cuadrada, a falta de prueba en el juego
- Javi dijo sí al plan. Hecho en `Skin.lua` (gate verde, SIN probar): `SquareBar` deja la barra de
  vida de Blizzard cuadrada (lado = lado corto del marco − 2 px) y centrada en el marco; guarda sus
  anclajes en `s.points` (solo si no son ya los nuestros) y `UnsquareBar` los devuelve en
  `/fh skin off`. Se aplica en cada `Layout` (vestir, `OnSizeChanged`, `DefaultCompactUnitFrameSetup`).
  `s.front` cuelga ahora del marco entero, no de la barra.
- **Qué mirar en la prueba:** con 25 % de vida el círculo enseña un cuarto; la previsión de curas
  (verde) sale pegada a la vida y dentro del círculo; `/fh skin off` deja la barra como antes;
  cambiar el tamaño en Modo edición recoloca bien; sin errores de taint en combate.
- Si al mover la barra salen errores de taint (contaminación) en combate → plan B: cuadrados de
  Blizzard con el mismo aspecto.

## En curso (2026-11-29): rueda fantasma; la barra cuadrada NO arregló los orbes
- Javi: con la barra cuadrada los orbes "siguen saliendo regular y no enseñan la realidad"; juega
  con `/fh skin off` (marcos de Blizzard normales). Problema abierto: falta saber qué se ve mal
  exactamente (pedir pantallazo con skin on y la vida a ~25 %/75 %).
- Rueda: tapaba a los demás jugadores. Javi descarta órdenes distintos según el marco (se tira de
  memoria). Hecho en `Wheel.lua` (gate verde, sin probar): rueda "fantasma", misma forma y orden,
  sin disco oscuro ni nombre en el centro; porciones al 8 % y la elegida al 55 %
  (`PIECE_IDLE/PIECE_LIT`); iconos al 75 % y el elegido al 100 % (`ICON_IDLE`).
- Si aún tapa demasiado: siguiente paso sería franjas más estrechas (`BAND`, hay que regenerar el
  arte con `tools/make-wheel-art.py`) y que la franja 1 empiece en el borde del marco.
- Javi ve bien la rueda fantasma. Añadido (gate verde, sin probar): remarco dorado del compañero
  al que curas mientras la rueda está abierta (`ShowTarget` en `Wheel.lua`; aro si el marco va
  vestido, vía `ns.SkinDiameter`; borde de 2 px si es cuadrado). Y rangos: icono más pequeño en
  cada franja hacia fuera (`ICON_SHRINK`, mínimo `ICON_MIN`) y número de rango en la esquina
  superior derecha, como exponente (no en hechizos de una sola porción).
- Javi no vio el remarco, pero su pantallazo era igual al anterior (iconos sin encoger ni número)
  y el registro de la rueda acaba a las 14:11:25, antes de recargar (14:11:35): casi seguro probó
  con el código viejo. Pendiente de confirmar tras reiniciar el juego.
- Franjas de ancho variable, más anchas dentro: `BAND_W = {52, 42, 34, 28, 24}` en `Wheel.lua` y
  en `tools/make-wheel-art.py` (arte regenerado). `Edge(k)` = radio exterior de la franja k; lo
  usan el código seguro (BandCode), `Pick`, la posición de iconos y `outer`.

## Relevo (2026-11-29, tarde): remarco arreglado y degradado verde, a falta de prueba
- Javi (tras reiniciar el juego): ve los iconos más pequeños hacia fuera, pero NO el remarco.
  Causa: en el código seguro (`CLICK`) se hacía `wheel:Show()` ANTES de poner `fh-big` en la
  capa, y `OnWheelShow` busca la capa con `fh-big` para saber el marco → host nil → sin remarco
  (tampoco salía el nombre, que ya está oculto). Arreglado: `fh-lvl`/`fh-big` antes de `Show()`.
- Degradado pedido por Javi: franja de dentro verde fuerte y más transparente hacia fuera.
  `PIECE_IDLE` 0.32 × `PIECE_FADE` 0.55^(k-1); elegida `PIECE_LIT` 0.70; porción entera (un solo
  rango) = alfa de la franja 2 (`piece.fhK`).
- Gate verde, SIN probar. **Siguiente:** que Javi lo pruebe (`/reload` basta, no hay arte nuevo):
  remarco dorado en el marco que curas + degradado. Ajustar valores si hace falta.
- Pendientes: los orbes no enseñan la vida real ni con barra cuadrada (Javi juega con
  `/fh skin off`; pedir pantallazo con skin on y vida ~25 %); resaltado de objetivo/aggro en el
  aro; quitar la sonda de auras; probar en banda.

## Relevo (2026-11-29, noche): remarco OK; degradado rehecho con oscurecido
- Javi: remarco dorado "vistoso y funcionando". Degradado: "todo sigue con el mismo verde".
  Causa probable: la rueda cae sobre barras de vida verdes; variar solo el alfa de un verde sobre
  verde no se nota. Ahora cada franja hacia fuera también se oscurece (`PIECE_DARK` 0.70^(k-1)),
  alfa `PIECE_IDLE` 0.45 × `PIECE_FADE` 0.70^(k-1), y la elegida tira al blanco (`LIT_WHITEN`).
  Gate verde, SIN probar (`/reload`).
- Borde fino de los marcos: no es el addon (Javi juega con `/fh skin off`), es que en una sesión
  anterior se quitó el borde en el Modo edición. Se vuelve con Modo edición → Marcos de grupo →
  "Mostrar borde".

## Encargo (2026-11-29, tarde) para Fable 5.2 — Javi se ha ido, trabajar sin esperarle
- Javi probó y ve PERFECTO el remarco dorado y el degradado verde. Dice que "está quedando bastante fino".
- **Tarea 1 — pasada visual a la rueda (`Wheel.lua`, arte en `tools/make-wheel-art.py`):** Javi
  pide que Fable le dé una pasada visual al anillo y EJECUTE las propuestas que se le ocurran
  (sin preguntar). Respetar lo ya decidido: misma forma y orden en todos los marcos (memoria),
  rueda "fantasma" que no tape a los demás, franjas más anchas dentro (`BAND_W`), degradado verde
  dentro→fuera, iconos que encogen + número de rango, remarco dorado del objetivo.
- **Tarea 2 — cambio de controles (Javi):**
  - Clic izquierdo quieto (sin arrastrar) = **seleccionar objetivo**, como Blizzard por defecto
    (hoy lanza la cura principal "1"). Solo arrastrando se cura.
  - **Ctrl + arrastrar = bufos** (hoy es Alt). Ctrl + clic quieto: lo que tenga sentido (objetivo).
  - **Alt queda libre**: es la tecla de autolanzamiento por defecto del juego. Así no hace falta
    tocar ajustes del jugador: quitar el aviso/ventana de autolanzamiento (`ns.CheckSelfCast`,
    `ShowSelfCastPopup`, `/fh selfcast`) y sus textos en `Locales` (es + en).
  - Shift + arrastrar = CDs/limpiezas (sin cambios).
  - Actualizar cabecera de `Wheel.lua`, docs de prueba y textos visibles (localizados es + en).
- Gate: `powershell -File tools\validate.ps1`. Commit + push tras cada bloque en verde.
- Dejar al final de este fichero qué probar en el juego para cuando vuelva Javi.

## Hecho (2026-11-29, noche): controles nuevos + pasada visual — a falta de prueba en el juego
- **Controles (commit d3a703a):** clic izq. quieto = seleccionar objetivo (con o sin modificador;
  la capa lleva `*type1` = `target`); arrastrar = curas; Shift+arrastrar = CDs/limpiezas;
  **Ctrl+arrastrar = bufos**. Alt libre (autolanzamiento del juego: Alt+arrastrar te lanza a ti).
  Fuera el aviso de autolanzamiento, `/fh selfcast` y sus textos. Las asignaciones de M1 del botón
  izquierdo (`1`, `ctrl-1`) ya no van a la capa: solo valen con `/fh wheel off`.
- **Pasada visual (Fable, 5 cambios; antes/ahora en `docs/img/rueda-antes-despues.png`):**
  1. Anillos con relieve: cuerpo algo más transparente y filo fino en el borde (arte regenerado).
  2. Iconos redondos con borde oscuro (se leen sobre cualquier barra de vida).
  3. Selección: el icono elegido crece y su borde coge el color de la rueda; las otras franjas
     del mismo hechizo se aclaran un poco (ves la "columna" de rangos).
  4. Apuntar fuera (cancelar) apaga la rueda entera; el texto va con contorno, en el color de la
     rueda, más cerca y al lado contrario del ratón (la mano no lo tapa).
  5. Aparición suave de 0,08 s.
  Constantes al principio de `Wheel.lua` (`ICON_BORDER`, `ICON_LIT`, `COLUMN_LIFT`, `PAGE_OUT`,
  `LABEL_GAP`, `FADE_IN`) y relieve en `tools/make-wheel-art.py` (`BODY_IN/OUT`, `RIM_*`).
- **Herramienta nueva:** `python tools/preview-wheel.py [salida.png] [--wheel h|c|b] [--old]` pinta
  la rueda fuera del juego (con iconos de mentira) para ajustar el aspecto a ojo. Copia las
  constantes de `Wheel.lua` a mano: si cambian allí, cambiarlas también en el script.
- Gate verde. **Sin probar en el juego.**

### Qué probar en el juego (Javi, unos 10 min) — CERRAR el juego antes: hay imágenes nuevas
1. Al entrar ya NO sale la ventanita de autolanzamiento (aunque la tecla siga en Alt).
2. Clic izq. quieto sobre un compañero → lo selecciona como objetivo, no lanza nada. Igual con
   Shift y con Ctrl pulsados. Probarlo también en combate.
3. Arrastrar → cura al compañero. Shift+arrastrar → CDs. **Ctrl+arrastrar → bufo al compañero**
   (no a ti). Alt+arrastrar → la cura te cae a ti (es el autolanzamiento del juego; es lo esperado).
4. Clic derecho → sigue el menú de Blizzard.
5. Aspecto: iconos redondos con borde, el elegido crece, la rueda se apaga al apuntar fuera, el
   texto no queda bajo la mano. ¿Algo sobra o molesta? Cada cosa se quita con su constante.
- Si algo falla: `/fh wheel debug`, repetir, `/reload` y `node tools/read-probe.mjs` (sección "Rueda").
- Riesgos: que Ctrl+clic tenga otro uso en el cliente que se coma el clic; que la máscara redonda
  no se aplique a los iconos (saldrían cuadrados con un disco negro detrás); que la animación de
  aparición no exista (entonces sale de golpe, sin error).

## Encargo (2026-11-30) — rueda que se despliega desde el marco + mini espera
- **Javi probó los controles nuevos y la pasada visual: "bastante nice".** Controles y aspecto, OK.
- **Orbes DESCARTADOS (Javi, 2026-11-30):** no seguir con el marco redondo. Quitar de pendientes lo
  de "los orbes no enseñan la vida real". Limpieza posible (preguntar antes de borrar): `Skin.lua`,
  `/fh skin`, sus textos e imágenes (`disc.tga` SÍ se usa: máscara de los iconos de la rueda; `ring.tga`
  también: remarco redondo en `ShowTarget`).
- OJO: `Wheel.lua` cambió en disco después del commit c57b65d (mirar `git status`/`git diff` antes
  de tocar: puede ser un ajuste de Javi; no revertirlo).
- **Tarea 1 — mini espera antes de enseñar la rueda:** hoy un clic normal (seleccionar en la
  party) hace parpadear la rueda. Javi quiere que un clic rápido NO la enseñe.
  Idea: la espera es SOLO del dibujo. La rueda segura (`wheel`) tiene que seguir abriéndose al
  pulsar (el gesto depende de ella y en el código restringido no hay `GetTime`). En `OnWheelShow`
  no hacer `deco:Show()` ni `ShowTarget` al momento: guardar `GetTime()` y la posición del cursor,
  y que un marco aparte siempre visible (el OnUpdate de `deco` no corre si está oculto) lo enseñe
  cuando pasen ~0,12 s (`SHOW_DELAY`) O el ratón se haya movido más de ~6 px (`SHOW_MOVE`), lo que
  ocurra antes: así un gesto rápido de verdad no pierde la rueda. En `OnHide` de `wheel`, cancelar.
- **Tarea 2 — que la rueda "se extienda" desde el marco, rápido:** sustituir (o acompañar) la
  aparición de alfa (`deco.fade`, `FADE_IN` 0,08 s) por una animación de escala desde el centro:
  en el mismo AnimationGroup, `CreateAnimation("Scale")` con `SetScaleFrom(0.3, 0.3)`,
  `SetScaleTo(1, 1)`, `SetOrigin("CENTER", 0, 0)`, ~0,10-0,12 s, suavizado `OUT`
  (`SetSmoothing`). Es solo dibujo: no toca dónde mide el código seguro ni `UpdateHighlight` (que
  usa la escala de `wheel`, no la de `deco`). Mantener el `pcall` por si el cliente no la tiene.
- Gate `powershell -File tools\validate.ps1`, commit + push, y dejar aquí qué probar (basta `/reload`).

## Hecho (2026-11-30): mini espera + rueda que se despliega — a falta de prueba en el juego
- **Mini espera:** la rueda segura se sigue abriendo al pulsar (el gesto no cambia), pero el dibujo
  y el remarco dorado esperan `SHOW_DELAY` 0,12 s o a que el ratón se mueva `SHOW_MOVE` 6 px, lo
  que pase antes. Lo vigila un marco aparte (`waiter`, `RevealTick`); al cerrarse la rueda se cancela.
- **Despliegue:** en la misma animación del fundido, una de escala desde el centro (`GROW_FROM` 0,3
  → 1 en `GROW_TIME` 0,11 s, frenando al final). Con `pcall`: si el cliente no la tiene, queda el fundido.
- Constantes al principio de `Wheel.lua`. Gate verde. **Sin probar en el juego.**

### Qué probar en el juego (Javi, unos 5 min) — basta `/reload`
1. Clic rápido sobre un compañero → lo selecciona y la rueda NO parpadea (ni el remarco dorado).
2. Pulsar y quedarse quieto → la rueda sale tras un instante (~0,1 s).
3. Pulsar y arrastrar ya → la rueda sale al momento y la cura funciona igual que antes.
4. Al salir, la rueda crece desde el marco. ¿Muy lenta/rápida? `GROW_TIME`; ¿desde muy pequeña? `GROW_FROM`.
- Riesgos: si la rueda sale descolocada durante la animación (escala alrededor de otra esquina),
  quitar el bloque `Scale`; si un clic quieto aún la enseña, subir `SHOW_DELAY`.

## Hecho (2026-11-30): limpieza + ventana de opciones (M2) — a falta de prueba en el juego
- **Limpieza (be0fbdb):** fuera el marco redondo (`Skin.lua`, `/fh skin`), la sonda de auras
  (`AuraProbe/AuraMirror/AuraEvents.lua`, `/fh auras`), sus textos, imágenes y pruebas. El remarco
  del objetivo ya solo es el borde dorado cuadrado. `disc.tga` se queda (máscara de los iconos).
- **Ventana de opciones (`Options.lua`):** `/fh` a secas la abre (`/fh help` = comandos); también
  hay entrada en Opciones > AddOns con un botón que la abre. Pestañas:
  - General: usar la rueda sí/no, rangos por hechizo (1-5, se aplica al recargar, con botón
    "Recargar ahora"), restablecer las ruedas de la clase.
  - Curas / CDs / Bufos: cada hechizo con icono (descripción al pasar el ratón), casilla
    mostrar/ocultar, posición en la rueda (#1 arriba; "aún no", "oculto", "no cabe"), ▲▼ para el
    orden y botones para mandarlo a otra rueda.
- **Datos:** la disposición se guarda POR CLASE en `ns.db.layout[CLASE]` (`Ranks.lua`:
  `ns.WheelLayout`, `ns.SaveLayout`, `ns.ResetLayout`). Los hechizos que comparten rueda y `dir`
  en `Ranks` van juntos como un "grupo" (Curación inferior/Curar). Sin nada guardado sale la de siempre.
- Gate verde. **Sin probar en el juego.**

### Qué probar en el juego (Javi, unos 10 min) — CERRAR el juego antes (hay fichero nuevo)
1. `/fh` abre la ventana; se mueve arrastrando y Esc la cierra. Opciones > AddOns > ForeverHeal
   tiene un botón que también la abre.
2. Pestaña Curas: subir/bajar un hechizo con ▲▼ y abrir la rueda → el orden cambia (#1 arriba).
3. Quitar la casilla de uno → desaparece de la rueda. Mandar uno "a Bufos" → sale con Ctrl.
4. General: cambiar los rangos a 4 → "Recargar ahora" → la rueda sale con 4 franjas.
5. "Restablecer las ruedas de mi clase" → todo como antes.
- Riesgos: que alguna plantilla de Blizzard no exista en Forever (la ventana saldría sin marco o
  con flechas de texto; no debería dar error); que la entrada del menú no aparezca (queda `/fh`).

## Hecho (2026-11-30): druida, chamán y paladín — IDs SIN comprobar en Forever
- `Ranks.lua`: ruedas de druida (curas: Rejuvenecimiento, Toque de sanación, Recrecimiento,
  Alivio presto; CDs: maldición, veneno, Estimular, Renacer; bufos: Marca/Don de lo Salvaje,
  Espinas), chamán (3 olas/cadena; venenos/enfermedad, Espíritu ancestral; respirar/caminar sobre
  el agua) y paladín (Luz Sagrada, Destello, Choque Sagrado, Imposición; Purificar/Limpiar,
  Protección, Libertad, Sacrificio, Intervención, Redención; 6 bendiciones; sin las mayores).
- `Config.lua`: asignaciones por defecto del botón derecho para esas clases (como el sacerdote).
- IDs de memoria del clásico 1.12. Forever ya tuvo hechizos propios (Contingencia del sacerdote).
- **Qué probar (Javi, unos 5 min por personaje):** con un druida/chamán/paladín, `/fh spells`,
  `/reload` y `node tools/read-probe.mjs` → si sale "❌NO EXISTE" en algún rango, ese ID está mal
  (pegar la sección "Hechizos" y lo arreglo). Abrir la rueda en un compañero (arrastrar, Shift,
  Ctrl). Si un personaje ya había entrado antes con el addon, `/fh reset` para las asignaciones.

## Hecho (2026-11-30): teclas sobre el marco (M4) + zip — a falta de prueba en el juego
- **Zip (c558381):** `powershell -File tools\package.ps1` → pasa el gate y crea
  `dist\ForeverHeal-0.2.0.zip` (dentro, la carpeta `ForeverHeal\` lista para `AddOns`). README con
  cómo instalarlo. Publicar en CurseForge/Wago: sin decidir (es público, preguntar a Javi).
- **Teclas (decisión de Javi: tecla = hechizo fijo, como Clique):** pestaña «Teclas» en `/fh`:
  "Añadir tecla" → pulsas la tecla (con Shift/Ctrl/Alt si quieres) → con < > eliges el hechizo de tu
  tabla. Con el ratón sobre un compañero, la tecla le lanza ese hechizo en tu rango más alto.
  Se guarda por clase en `ns.db.keys[CLASE]` (`Ranks.lua`: `ns.KeyBindings`, `ns.KeySpell`).
- Cómo: al entrar el ratón en la capa de la rueda, código seguro (`KEYS_ON` en `Wheel.lua`) ata
  cada tecla a un clic de la capa con el botón virtual `fhkN` (`SetBindingClick` con prioridad); al
  salir o esconderse, `ClearBindings`. La capa ahora se registra para `AnyDown/AnyUp` (los botones
  que pasan al marco de Blizzard no le llegan). Lanza al pulsar; si el cliente solo manda el
  soltar, al soltar (atributo `fh-kd` para no lanzar dos veces).
- Limitación: solo con la rueda encendida (la capa es la que recoge las teclas).

### Qué probar (Javi, unos 10 min) — basta `/reload`
1. `/fh` → Teclas → Añadir tecla → pulsa Q → con > elige Renovar. Con el ratón sobre un compañero,
   Q → le cae Renovar. Fuera de un marco, Q hace lo de siempre. Probarlo también en combate.
2. Una tecla con modificador (p. ej. Shift+E) y otra numérica (2).
3. Que el clic izquierdo, la rueda, el clic derecho (menú) y seleccionar sigan igual que antes
   (la capa cambió cómo se registra para clics).
- Si falla: `/fh wheel debug`, `/reload`, `node tools/read-probe.mjs` (sección "Rueda"). Riesgo
  principal: que el cliente no acepte el nombre del marco en `SetBindingClick` (la tecla no hace
  nada) o que la capa con `AnyDown` se coma algún clic que antes pasaba.

## Hecho (2026-12-01): compañero lejísimos
- Iconos en rojo: con el compañero fuera de la distancia de visión, `C_Spell.IsSpellInRange` da `nil`;
  ahora se mira `UnitIsVisible` (no visible = lejos) y, si se ve, `UnitInRange` (commit 9e9c19f).
  Sin probar en el juego.
- La cura que cae en uno mismo (autolanzamiento del juego con objetivo no visible): Javi decide
  dejarlo así; de cerca pero fuera de alcance los iconos ya avisan.
