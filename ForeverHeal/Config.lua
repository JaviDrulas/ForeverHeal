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
    -- Druida, chamán y paladín (2026-11-30): mismo reparto que el sacerdote (con la rueda, solo
    -- cuentan las del botón derecho; las del izq. valen con /fh wheel off).
    DRUID = {
        defaults = {
            ["1"] = 5185,        -- Toque de sanación
            ["ctrl-1"] = 774,    -- Rejuvenecimiento
            ["shift-2"] = 8936,  -- Recrecimiento
            ["ctrl-2"] = 2782,   -- Eliminar maldición
            ["alt-2"] = 8946,    -- Curar veneno
        },
        probeSpells = { 5185, 774, 8936, 2782, 8946 },
    },
    SHAMAN = {
        defaults = {
            ["1"] = 331,         -- Ola de sanación
            ["ctrl-1"] = 8004,   -- Ola de sanación inferior
            ["shift-2"] = 1064,  -- Sanación en cadena
            ["ctrl-2"] = 526,    -- Curar veneno
            ["alt-2"] = 2870,    -- Curar enfermedad
        },
        probeSpells = { 331, 8004, 1064, 526, 2870 },
    },
    PALADIN = {
        defaults = {
            ["1"] = 635,         -- Luz Sagrada
            ["ctrl-1"] = 19750,  -- Destello de Luz
            ["shift-2"] = 633,   -- Imposición de manos
            ["ctrl-2"] = 1152,   -- Purificar
            ["alt-2"] = 4987,    -- Limpiar
        },
        probeSpells = { 635, 19750, 633, 1152, 4987 },
    },
}

ns.Defaults = {
    probes = {},
    bindings = {}, -- [classToken] = { [clave] = spellID }; si falta la clase, se copian los defaults
    solo = { enabled = true },  -- marco propio con tu personaje cuando no vas en grupo (Solo.lua)
    -- bands = rangos por hechizo de serie (1-5); scale = tamaño (0.6-1.5); tint = intensidad del color
    -- (0.5-2); states = avisos en los iconos. Los que falten en partidas viejas se leen con su valor de serie.
    wheel = { enabled = true, bands = 3 },
}
