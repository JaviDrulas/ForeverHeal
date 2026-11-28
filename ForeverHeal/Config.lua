-- Datos por clase: nada de hechizos escritos a fuego en la lógica (decisión de Javi).
-- Se guardan por ID para que funcione en cualquier idioma del cliente.
-- En M0 son "candidatos": no sabemos aún qué IDs usa Forever, así que se elige el
-- primero que el personaje conozca y la sonda apunta cuáles existen.
local _, ns = ...

ns.ClassSpells = {
    PRIEST = {
        -- IDs de Classic (con rangos) y de retail, por si Forever usa unos u otros.
        clickCandidates = { 2050, 2054, 2061, 2060, 139 },
    },
}

ns.Defaults = {
    probes = {},
}
