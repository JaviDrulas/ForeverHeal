-- Tabla de rangos por clase: cada hechizo con los IDs de TODOS sus rangos, de menor a mayor.
-- La rueda saca de aquí los N rangos más altos que conozcas (IsKnown), así se adapta sola al subir
-- de nivel. Los nombres los pone el juego (ya traducidos); aquí solo van IDs.
-- `wheel` = en qué rueda va (diseño de Javi, PLAN §10): "heal" = arrastrar con el izq.; "cd" = Shift
-- (CDs gordos y limpiezas); "buff" = Ctrl. Solo hechizos que se lanzan sobre otro (los que son
-- solo para ti, como Fuego interior u Oración desesperada, no pintan nada en un marco de grupo).
-- `dir` = ORDEN en la rueda (quesito, 2026-11-29): la rueda se parte en tantas porciones como
-- habilidades conozcas de esa rueda (máx. 8), la 1 arriba y las demás en el sentido del reloj.
-- Si dos comparten `dir`, gana el primero de la lista que no esté `replacedBy` (sustituido cuando
-- conoces ese ID): así Curación inferior deja su sitio a Curar al aprender Curar R2.
-- IDs de memoria (clásico 1.12); /fh spells los comprueba contra el cliente de verdad.
local _, ns = ...

ns.Ranks = {
    PRIEST = {
        { key = "lesserHeal",   wheel = "heal", dir = 1, replacedBy = 2055, ids = { 2050, 2052, 2053 } },
        { key = "heal",         wheel = "heal", dir = 1, ids = { 2054, 2055, 6063, 6064 } },
        { key = "flashHeal",    wheel = "heal", dir = 2,
          ids = { 2061, 9472, 9473, 9474, 10915, 10916, 10917 } },
        { key = "renew",        wheel = "heal", dir = 3,
          ids = { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 } },
        { key = "prayerHeal",   wheel = "heal", dir = 4, ids = { 596, 996, 10960, 10961, 25316 } },
        { key = "shield",       wheel = "heal", dir = 5,
          ids = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 } },
        { key = "greaterHeal",  wheel = "heal", dir = 6, ids = { 2060, 10963, 10964, 10965, 25314 } },
        { key = "dispel",       wheel = "cd",   dir = 1, ids = { 527, 988 } },
        { key = "cureDisease",  wheel = "cd",   dir = 2, replacedBy = 552, ids = { 528 } },
        { key = "abolishDis",   wheel = "cd",   dir = 2, ids = { 552 } },
        { key = "powerInfusion", wheel = "cd",  dir = 3, ids = { 10060 } },
        { key = "fearWard",     wheel = "cd",   dir = 4, ids = { 6346 } },
        -- Propio de WoW Forever: CD gordo sobre un jugador (Javi). Destello desconcertante (aturdir) y
        -- Palabra de las Sombras: muerte son contra enemigos: fuera.
        { key = "contingency",  wheel = "cd",   dir = 5, ids = { 1277462, 1277634 } },
        { key = "resurrection", wheel = "cd",   dir = 6, ids = { 2006, 2010, 10880, 10881 } },
        { key = "fortitude",    wheel = "buff", dir = 1, ids = { 1243, 1244, 1245, 2791, 10937, 10938 } },
        { key = "prayerFort",   wheel = "buff", dir = 2, ids = { 21562, 21564 } },
        { key = "divineSpirit", wheel = "buff", dir = 3, ids = { 14752, 14818, 14819, 27841 } },
        { key = "prayerSpirit", wheel = "buff", dir = 4, ids = { 27681 } },
        { key = "shadowProt",   wheel = "buff", dir = 5, ids = { 976, 10957, 10958 } },
        { key = "prayerShadow", wheel = "buff", dir = 6, ids = { 27683 } },
    },
}

-- Los `count` rangos más altos que conoces de un hechizo, del más fuerte al más flojo (así el
-- primero va pegado al centro de la rueda: lo más cerca = lo más fuerte).
function ns.TopKnownRanks(def, count)
    local out = {}
    for i = #def.ids, 1, -1 do
        if ns.IsKnown(def.ids[i]) then
            out[#out + 1] = { id = def.ids[i], rank = i }
            if #out >= count then break end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Disposición de las ruedas (ventana de opciones, 2026-11-30): qué hechizos van en cada rueda,
-- en qué orden y cuáles están ocultos. Se guarda POR CLASE (Javi: tus sacerdotes comparten rueda)
-- en ns.db.layout[CLASE] = { heal = {lead...}, cd = {...}, buff = {...}, hidden = {[lead] = true} }.
-- Sin nada guardado sale la de Ranks (wheel + dir).
---------------------------------------------------------------------------
ns.WHEEL_KEYS = { "heal", "cd", "buff" }

-- Grupos: los hechizos que comparten rueda y `dir` en Ranks son "el mismo sitio" (Curación inferior
-- y Curar; Curar enfermedad y Suprimir enfermedad). La ventana y la disposición trabajan por grupo;
-- `lead` = clave del primero, que es la que se guarda.
function ns.SpellGroups(class)
    local groups, byLead, seen = {}, {}, {}
    for _, def in ipairs(ns.Ranks[class] or {}) do
        local id = def.wheel .. ":" .. tostring(def.dir)
        local g = seen[id]
        if not g then
            g = { lead = def.key, wheel = def.wheel, dir = def.dir or 99, defs = {} }
            seen[id] = g
            groups[#groups + 1] = g
            byLead[g.lead] = g
        end
        g.defs[#g.defs + 1] = def
    end
    return groups, byLead
end

-- El hechizo del grupo que toca enseñar: el primero no sustituido del que conozcas algún rango
-- (si no conoces ninguno, el primero no sustituido, para poner su nombre en la ventana).
function ns.ActiveDef(group)
    local fallback
    for _, def in ipairs(group.defs) do
        if not (def.replacedBy and ns.IsKnown(def.replacedBy)) then
            fallback = fallback or def
            for _, id in ipairs(def.ids) do
                if ns.IsKnown(id) then return def, true end
            end
        end
    end
    return fallback or group.defs[1], false
end

-- Disposición en uso: la guardada, completada con lo que falte (hechizos añadidos a Ranks después)
-- y sin lo que ya no exista. Devuelve { heal = {lead...}, cd = ..., buff = ..., hidden = {...} }.
function ns.WheelLayout(class)
    class = class or select(2, UnitClass("player"))
    local groups, byLead = ns.SpellGroups(class)
    local saved = ns.db and ns.db.layout and ns.db.layout[class]
    local out, placed = { hidden = {} }, {}
    for _, w in ipairs(ns.WHEEL_KEYS) do
        out[w] = {}
        for _, lead in ipairs(saved and saved[w] or {}) do
            if byLead[lead] and not placed[lead] then
                placed[lead] = true
                out[w][#out[w] + 1] = lead
            end
        end
    end
    -- Lo que no está guardado va a su rueda por defecto, por orden de `dir`.
    local rest = {}
    for _, g in ipairs(groups) do
        if not placed[g.lead] and out[g.wheel] then rest[#rest + 1] = g end
    end
    table.sort(rest, function(a, b) return a.dir < b.dir end)
    for _, g in ipairs(rest) do out[g.wheel][#out[g.wheel] + 1] = g.lead end
    for lead in pairs(saved and saved.hidden or {}) do
        if byLead[lead] then out.hidden[lead] = true end
    end
    return out, byLead
end

-- Guarda una disposición (la ventana la edita sobre una copia de WheelLayout).
function ns.SaveLayout(layout, class)
    class = class or select(2, UnitClass("player"))
    ns.db.layout = ns.db.layout or {}
    ns.db.layout[class] = layout
end

function ns.ResetLayout(class)
    class = class or select(2, UnitClass("player"))
    if ns.db.layout then ns.db.layout[class] = nil end
end
