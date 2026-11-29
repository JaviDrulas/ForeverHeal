-- Datos por clase: nada de hechizos escritos a fuego en la lógica (decisión de Javi).
-- Se guardan por ID para que funcione en cualquier idioma del cliente. Forever usa los
-- IDs de Classic (medido en M0); por nombre se lanza el rango más alto conocido.
local _, ns = ...

-- Claves de asignación: "<modificadores>-<botón>", con modificadores en orden alt, ctrl,
-- shift (el formato de los atributos de WoW). Botón 1 = izq., 2 = der., 3 = central.
ns.ClassSpells = {
    PRIEST = {
        defaults = {
            -- Con la rueda encendida el botón izq. es suyo (arrastrar = rueda, quieto = seleccionar
            -- objetivo): las asignaciones del izq. ("1", "ctrl-1") solo valen con /fh wheel off.
            ["1"] = 2050,        -- Curación inferior
            ["ctrl-1"] = 2061,   -- Destello curativo
            ["shift-2"] = 2060,  -- Curación superior (si aún no se conoce, no se aplica)
            ["ctrl-2"] = 527,    -- Disipar magia
            ["alt-2"] = 528,     -- Curar enfermedad
        },
        -- Para la sonda: qué IDs existen en Forever.
        probeSpells = { 2050, 2054, 2061, 2060, 139, 527, 528, 17 },
    },
}

ns.Defaults = {
    probes = {},
    bindings = {}, -- [classToken] = { [clave] = spellID }; si falta la clase, se copian los defaults
    wheel = { enabled = true, bands = 3 }, -- bands = cuántos rangos salen por hechizo (1-5, /reload)
    skin = true,   -- marco híbrido redondo sobre los marcos de Blizzard (Skin.lua; /fh skin on|off)
}
