local _, ns = ...

if GetLocale() ~= "esES" and GetLocale() ~= "esMX" then return end

local L = ns.L
L.LOADED = "ForeverHeal cargado. Escribe /fh para ver la ayuda."
L.HELP = "Comandos: /fh probe (guarda qué datos son secretos ahora), /fh spell (muestra el hechizo del clic)."
L.NO_SPELL = "Tu clase aún no tiene ninguna cura conocida; el clic izquierdo no hará nada."
L.SPELL_SET = "Clic izquierdo sobre el marco lanza: %s (ID %d)."
L.QUEUED = "En combate: cambio guardado, se aplica al salir de combate."
L.PROBE_SAVED = "Sonda '%s' guardada (%d pruebas, %d secretas, %d inexistentes). /reload para escribirla en disco."
L.PROBE_AUTO = "Empieza el combate: sonda automática en 1,5 s."
