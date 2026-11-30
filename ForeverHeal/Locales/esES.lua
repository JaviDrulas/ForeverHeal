local _, ns = ...

if GetLocale() ~= "esES" and GetLocale() ~= "esMX" then return end

local L = ns.L
L.LOADED = "ForeverHeal cargado: pulsa y arrastra sobre un marco de grupo para la rueda (Shift = CDs, Ctrl = bufos; clic sin arrastrar = seleccionar objetivo). /fh abre las opciones; /fh help, los comandos."
L.HELP = {
    "/fh - ventana de opciones (ruedas, hechizos y su orden)",
    "/fh list - muestra tus asignaciones de clic",
    "/fh bind <tecla> <hechizo> - p. ej. /fh bind shift-1 Renovar  (1=izq., 2=der., 3=central; alt/ctrl/shift)",
    "/fh unbind <tecla> - quita una asignación (vuelve el clic normal de Blizzard)",
    "/fh reset - vuelve a las asignaciones por defecto de tu clase",
    "/fh frames - qué marcos de Blizzard se han encontrado (diagnóstico)",
    "/fh probe - guarda qué datos del juego son secretos ahora mismo",
    "/fh wheel [on|off|debug] - enciende o apaga la rueda (apagada = clic normal de M1; debug = qué decide, en el chat)",
    "/fh solo [on|off|mover|reset] - tu propio marco cuando vas sin grupo, para probar la rueda",
    "/fh spells - comprueba en el juego las tablas de rangos de las 4 clases sanadoras (diagnóstico)",
    "/fh find [texto] - busca en el juego los IDs de los hechizos con ese texto en el nombre (sin texto: los nuevos de Forever); tarda unos segundos",
    "/fh test [all|<clase>|off] - finge que conoces todos los rangos (tuyos o de otra clase) para ver la rueda entera; se apaga con /reload",
}
L.QUEUED = "En combate: cambio guardado, se aplica al salir de combate."
L.PROBE_SAVED = "Sonda '%s' guardada (%d pruebas, %d secretas, %d inexistentes). /reload para escribirla en disco."
L.NO_BINDINGS = "No hay asignaciones. /fh reset recupera las de por defecto."
L.BINDING_LINE = "%s -> %s (ID %d)%s"
L.NOT_KNOWN = " [aún no aprendido]"
L.BAD_KEY = "No entiendo la tecla. Ejemplos: 1, shift-1, ctrl-2, alt-shift-3."
L.BAD_SPELL = "Hechizo desconocido: %s (usa el ID o el nombre exacto de un hechizo que conozcas)."
L.BOUND = "%s -> %s (ID %d)."
L.UNBOUND = "%s quitado."
L.RESET = "Asignaciones restauradas a las de tu clase."
L.WHEEL_SLICE = "%s (R%d)"
L.SPELLS_SAVED = "Libro de hechizos: %d entradas. /reload para guardarlo todo en disco (node tools/read-probe.mjs)."
L.SPELLS_CLASS = "%s: existen %d de %d IDs. %s"
L.SPELLS_ALL_OK = "Todo bien."
L.SPELLS_MISSING = "NO EXISTEN: %s"
L.FIND_START = "Buscando hechizos con: %s (IDs 1 a %d)..."
L.FIND_PROGRESS = "Búsqueda: %d%% (%d encontrados)."
L.FIND_DONE = "Búsqueda terminada: %d hechizos.%s /reload para guardarlo en disco (node tools/read-probe.mjs)."
L.FIND_TRUNCATED = " (Demasiados: se cortó; busca un texto más concreto.)"
L.FIND_BUSY = "Ya hay una búsqueda en marcha; espera a que acabe."
L.FIND_NO_API = "Este cliente no tiene C_Spell.GetSpellInfo: no puedo buscar."
L.TEST_TAG = "PRUEBA"
L.TEST_BADGE = "PRUEBA: %s (todos los rangos)"
L.TEST_ON = "Modo prueba ENCENDIDO: finjo ser %s y conocer los %d IDs de rangos. Lanzar fallará (no los conoces); el chat dice qué habría lanzado. /fh test off o /reload para salir."
L.TEST_OFF = "Modo prueba APAGADO: vuelven tus hechizos de verdad."
L.TEST_ALREADY_OFF = "El modo prueba ya estaba apagado."
L.TEST_STATUS_ON = "El modo prueba está ENCENDIDO (%s)."
L.TEST_USAGE = "/fh test all = tu clase con todos los rangos; /fh test sacerdote|druida|chaman|paladin = otra clase; /fh test off = salir. Nunca sobrevive a un /reload."
L.TEST_NO_TABLE = "Tu clase aún no tiene tabla de rangos: usa /fh test sacerdote|druida|chaman|paladin."
L.TEST_WOULD_CAST = "Prueba: habría lanzado %s (rango %d, ID %d)."
L.FRAMES_SUMMARY = "%d marcos de Blizzard registrados (gancho para marcos nuevos: %s; click-casting del juego: %s). Visibles:"
L.WHEEL_STATUS = "Rueda: %s (%d marcos; %d rangos por hechizo; clic der. pasa al marco de Blizzard: %s)."
L.WHEEL_QUICK = "Suelta aquí: seleccionar objetivo"
L.WHEEL_CANCEL = "Suelta aquí: cancelar"
L.WHEEL_BLOCKED = "El juego bloqueó una acción del addon (%s). Avísame: /reload y lo miro."
L.WHEEL_DEBUG = "Depuración de la rueda en el chat: %s."
L.SOLO_TAG = "solo"
L.SOLO_DRAG = "arrastrar"
L.SOLO_STATUS = "Marco solo (tu personaje cuando no vas en grupo): %s. /fh solo on|off|mover|reset"
L.SOLO_MOVE_ON = "Arrastra la barra amarilla de encima del marco. /fh solo mover otra vez para fijarlo."
L.SOLO_MOVE_OFF = "Marco solo fijado."
L.OPT_SOLO = "Enseñar mi marco cuando voy sin grupo"
L.OPT_SOLO_HELP = "Para probar la rueda yendo solo. En grupo se esconde. Se mueve con /fh solo mover."
L.ON = "encendida"
L.OFF = "apagada"
L.YES = "sí"
L.NO = "no"
L.OPT_TITLE = "ForeverHeal"
L.OPT_TAB_GENERAL = "General"
L.OPT_TAB_HEAL = "Curas"
L.OPT_TAB_CD = "CDs"
L.OPT_TAB_BUFF = "Bufos"
L.OPT_ENABLED = "Usar la rueda en los marcos de grupo"
L.OPT_CONTROLS = "Arrastrar = curas · Shift+arrastrar = CDs · Ctrl+arrastrar = bufos · clic sin arrastrar = seleccionar objetivo. Alt es la tecla de autolanzamiento del juego."
L.OPT_BANDS = "Rangos por hechizo: %d"
L.OPT_BANDS_HELP = "Cuántos de tus rangos más altos enseña cada hechizo (lo más cerca del centro = lo más fuerte)."
L.OPT_RELOAD = "Recargar ahora"
L.OPT_RELOAD_NOTE = "Se aplica al recargar (/reload)."
L.OPT_RESET = "Restablecer las ruedas de mi clase"
L.OPT_RESET_HELP = "Vuelve a poner los hechizos y el orden de serie en las tres ruedas (de tu clase)."
L.OPT_RESET_DONE = "Ruedas restablecidas a las de tu clase."
L.OPT_WHEEL_HELP = "Orden en la rueda: la n.º 1 arriba y las demás en el sentido del reloj. Caben %d. La casilla enseña u oculta el hechizo. Se guarda para toda tu clase."
L.OPT_MOVE_TO = "a %s"
L.OPT_HIDDEN = "oculto"
L.OPT_UNKNOWN = "aún no"
L.OPT_NO_ROOM = "no cabe"
L.OPT_EMPTY_WHEEL = "Esta rueda no tiene hechizos. Mándale uno desde otra pestaña."
L.OPT_NO_CLASS = "Tu clase aún no tiene tabla de hechizos (de momento: sacerdote, druida, chamán y paladín)."
L.OPT_PANEL_DESC = "Las ruedas, sus hechizos y su orden se configuran en la ventana de ForeverHeal (también con /fh)."
L.OPT_OPEN = "Abrir opciones de ForeverHeal"
L.OPT_TAB_KEYS = "Teclas"
L.OPT_KEYS_HELP = "Con el ratón sobre un compañero, la tecla le lanza ese hechizo (tu rango más alto). Mientras estás sobre el marco, la tecla deja de hacer lo suyo. Hace falta la rueda encendida. Se guarda para toda tu clase."
L.OPT_KEY_PRESS = "Pulsa una tecla..."
L.OPT_KEY_NONE = "(sin tecla)"
L.OPT_KEY_REMOVE = "Quitar"
L.OPT_KEY_ADD = "Añadir tecla"
L.OPT_KEYS_COMBAT = "En combate no se pueden poner teclas: prueba al acabar."
