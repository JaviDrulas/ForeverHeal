local _, ns = ...

if GetLocale() ~= "esES" and GetLocale() ~= "esMX" then return end

local L = ns.L
L.LOADED = "ForeverHeal cargado: click-casting sobre los marcos de grupo/banda de Blizzard. /fh para ayuda."
L.HELP = {
    "/fh list - muestra tus asignaciones de clic",
    "/fh bind <tecla> <hechizo> - p. ej. /fh bind shift-1 Renovar  (1=izq., 2=der., 3=central; alt/ctrl/shift)",
    "/fh unbind <tecla> - quita una asignación (vuelve el clic normal de Blizzard)",
    "/fh reset - vuelve a las asignaciones por defecto de tu clase",
    "/fh frames - qué marcos de Blizzard se han encontrado (diagnóstico)",
    "/fh probe - guarda qué datos del juego son secretos ahora mismo",
    "/fh wheeltest - prueba de la rueda sobre los marcos (hasta /reload)",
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
L.WHEEL_ON = "Prueba de rueda v4 en %d marcos (ActionButtonUseKeyDown=%s). Clic quieto = cura de siempre; gesto corto dentro del marco = esa porción; si sales del marco, la rueda se queda abierta y eliges con otro clic. /reload para terminar."
L.WHEEL_SLICE = "%s (R%d)"
L.WHEEL_COMBAT = "Empieza la prueba de la rueda fuera de combate."
L.WHEEL_ALREADY = "La prueba de la rueda ya está activa (/reload para quitarla)."
L.FRAMES_SUMMARY = "%d marcos de Blizzard registrados (gancho para marcos nuevos: %s; click-casting del juego: %s). Visibles:"
