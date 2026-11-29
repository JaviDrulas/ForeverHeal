local _, ns = ...

if GetLocale() ~= "esES" and GetLocale() ~= "esMX" then return end

local L = ns.L
L.LOADED = "ForeverHeal cargado: pulsa y arrastra sobre un marco de grupo para la rueda (Shift = CDs, Alt = bufos). /fh para ayuda."
L.HELP = {
    "/fh list - muestra tus asignaciones de clic",
    "/fh bind <tecla> <hechizo> - p. ej. /fh bind shift-1 Renovar  (1=izq., 2=der., 3=central; alt/ctrl/shift)",
    "/fh unbind <tecla> - quita una asignación (vuelve el clic normal de Blizzard)",
    "/fh reset - vuelve a las asignaciones por defecto de tu clase",
    "/fh frames - qué marcos de Blizzard se han encontrado (diagnóstico)",
    "/fh probe - guarda qué datos del juego son secretos ahora mismo",
    "/fh auras [off] - prueba de auras: guarda qué se puede leer y abre una tira de iconos (off la cierra)",
    "/fh wheel [on|off|debug] - enciende o apaga la rueda (apagada = clic normal de M1; debug = qué decide, en el chat)",
    "/fh spells - comprueba la tabla de rangos de tu clase (diagnóstico)",
    "/fh skin [on|off] - marco redondo encima de los marcos de Blizzard (off = aspecto original)",
    "/fh selfcast - quita la tecla de autolanzamiento del juego (manda a ti los bufos de Alt)",
}
L.QUEUED = "En combate: cambio guardado, se aplica al salir de combate."
L.PROBE_SAVED = "Sonda '%s' guardada (%d pruebas, %d secretas, %d inexistentes). /reload para escribirla en disco."
L.AURA_PROBE_SAVED = "Sonda de auras '%s' guardada (%d unidades). Tira abierta (arriba: lo que lee el addon; abajo, «Blizz»: copia de los marcos de Blizzard). Al entrar en combate se hace otra foto sola. /reload para guardarlo en disco."
L.AURA_MIRROR_ROW = "Blizz"
L.AURA_EVENT_ROW = "Evento"
L.AURA_TEST_TITLE = "ForeverHeal: prueba de auras (bufos | perjuicios)"
L.NO_BINDINGS = "No hay asignaciones. /fh reset recupera las de por defecto."
L.BINDING_LINE = "%s -> %s (ID %d)%s"
L.NOT_KNOWN = " [aún no aprendido]"
L.BAD_KEY = "No entiendo la tecla. Ejemplos: 1, shift-1, ctrl-2, alt-shift-3."
L.BAD_SPELL = "Hechizo desconocido: %s (usa el ID o el nombre exacto de un hechizo que conozcas)."
L.BOUND = "%s -> %s (ID %d)."
L.UNBOUND = "%s quitado."
L.RESET = "Asignaciones restauradas a las de tu clase."
L.WHEEL_SLICE = "%s (R%d)"
L.SPELLS_SAVED = "Hechizos comprobados: %d de la tabla (%d IDs no existen), %d en el libro. /reload para guardarlo en disco."
L.FRAMES_SUMMARY = "%d marcos de Blizzard registrados (gancho para marcos nuevos: %s; click-casting del juego: %s). Visibles:"
L.WHEEL_STATUS = "Rueda: %s (%d marcos; %d rangos por hechizo; clic der. pasa al marco de Blizzard: %s)."
L.WHEEL_QUICK = "Suelta aquí: cura normal"
L.WHEEL_CANCEL = "Suelta aquí: cancelar"
L.WHEEL_BLOCKED = "El juego bloqueó una acción del addon (%s). Avísame: /reload y lo miro."
L.WHEEL_DEBUG = "Depuración de la rueda en el chat: %s."
L.SELFCAST_WARN = "Tu tecla de autolanzamiento es Alt: los bufos de la rueda con Alt te caerán a ti, no al marco que elijas. Escribe /fh selfcast para quitarla (o cámbiala en Opciones > Combate)."
L.SELFCAST_DONE = "Tecla de autolanzamiento en Ninguna: los bufos con Alt ya van al marco que elijas."
L.SELFCAST_POPUP = "ForeverHeal\n\nTu tecla de autolanzamiento es Alt: los bufos de la rueda con Alt te caerán a ti, no al marco que elijas.\n\n¿Quitar la tecla de autolanzamiento?"
L.SELFCAST_FIX = "Quitarla"
L.SELFCAST_LATER = "Ahora no"
L.SELFCAST_NEVER = "No avisar más"
L.SELFCAST_IGNORED = "Vale, no te lo vuelvo a preguntar. /fh selfcast la quita cuando quieras."
L.SELFCAST_OK = "Tu tecla de autolanzamiento no es Alt: no hay nada que cambiar."
L.SKIN_STATUS = "Marco redondo: %s (%d marcos vestidos; %d piezas del aviso de disipar en redondo)."
L.SKIN_TIP_CLASSIC = "Usas los marcos de grupo clásicos: los círculos solo salen en los de estilo banda. Actívalo en Modo edición > Marcos de grupo (estilo banda). Queda mejor en horizontal y sin borde."
L.ON = "encendida"
L.OFF = "apagada"
L.YES = "sí"
L.NO = "no"
