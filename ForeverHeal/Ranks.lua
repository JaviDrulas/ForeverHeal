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
-- `firstRank` = número del primer rango de `ids` cuando faltan los de abajo (p. ej. Mareas vivas
-- sin R1 todavía): así la rueda pone "R2" y no "R1". Sin él, el primero es el R1.
-- Los hechizos propios de Forever: IDs sacados con /fh find y comprobados en wowhead.com/forever
-- (coste de maná y potencia para ordenar los rangos).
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
        -- De Forever (talentos). Penitencia: R1 nv30..R4 60; los demás IDs con ese nombre son los
        -- pulsos ocultos del canalizado. Rezo de alivio: R1 nv40, R2 50, R3 60. Con esto la rueda de
        -- curar del sacerdote queda llena (8).
        { key = "penance",      wheel = "heal", dir = 7, ids = { 402174, 1240720, 1240721, 1316995 } },
        { key = "prayerMending", wheel = "heal", dir = 8, ids = { 401859, 1240826, 1240827 } },
        { key = "dispel",       wheel = "cd",   dir = 1, ids = { 527, 988 } },
        { key = "cureDisease",  wheel = "cd",   dir = 2, replacedBy = 552, ids = { 528 } },
        { key = "abolishDis",   wheel = "cd",   dir = 2, ids = { 552 } },
        { key = "powerInfusion", wheel = "cd",  dir = 3, ids = { 10060 } },
        { key = "fearWard",     wheel = "cd",   dir = 4, ids = { 6346 } },
        -- Propio de WoW Forever: CD gordo sobre un jugador (Javi). Destello desconcertante (aturdir) y
        -- Palabra de las Sombras: muerte son contra enemigos: fuera.
        -- 5 rangos (nv 20-60). R1 y R2 los confirma el juego; R3-R5 por orden de ID (wowhead no los
        -- distingue): si /fh spells los nombra con otro rango, reordenar.
        { key = "contingency",  wheel = "cd",   dir = 5, ids = { 1277462, 1277634, 1277638, 1277639, 1277640 } },
        { key = "resurrection", wheel = "cd",   dir = 6, ids = { 2006, 2010, 10880, 10881 } },
        { key = "fortitude",    wheel = "buff", dir = 1, ids = { 1243, 1244, 1245, 2791, 10937, 10938 } },
        { key = "prayerFort",   wheel = "buff", dir = 2, ids = { 21562, 21564 } },
        { key = "divineSpirit", wheel = "buff", dir = 3, ids = { 14752, 14818, 14819, 27841 } },
        { key = "prayerSpirit", wheel = "buff", dir = 4, ids = { 27681 } },
        { key = "shadowProt",   wheel = "buff", dir = 5, ids = { 976, 10957, 10958 } },
        { key = "prayerShadow", wheel = "buff", dir = 6, ids = { 27683 } },
    },
    -- Druida, chamán y paladín (2026-11-30): IDs de memoria del clásico 1.12, SIN comprobar en
    -- Forever. Con cada personaje: /fh spells y node tools/read-probe.mjs ("❌NO EXISTE" = ID mal).
    DRUID = {
        { key = "rejuvenation", wheel = "heal", dir = 1,
          ids = { 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 } },
        { key = "healingTouch", wheel = "heal", dir = 2,
          ids = { 5185, 5186, 5187, 5188, 5189, 6778, 8903, 9758, 9888, 9889, 25297 } },
        { key = "regrowth",     wheel = "heal", dir = 3,
          ids = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 } },
        { key = "swiftmend",    wheel = "heal", dir = 4, ids = { 18562 } },
        -- Crecimiento salvaje (talento de Forever, R1 nv40, R2 50, R3 60). 409810 es un ayudante oculto.
        { key = "wildGrowth",   wheel = "heal", dir = 5, ids = { 408120, 1238214, 1238215 } },
        -- Tranquilidad: área alrededor de ti, pero va en la rueda como Rezo de curación del sacerdote
        -- (Javi, 2026-12-01: se tira como una curación más). IDs de 1.12 (R1 nv30..R4 60), sin comprobar.
        { key = "tranquility",  wheel = "heal", dir = 6, ids = { 740, 8918, 9862, 9863 } },
        { key = "removeCurse",  wheel = "cd",   dir = 1, ids = { 2782 } },
        { key = "curePoison",   wheel = "cd",   dir = 2, replacedBy = 2893, ids = { 8946 } },
        { key = "abolishPoison", wheel = "cd",  dir = 2, ids = { 2893 } },
        { key = "innervate",    wheel = "cd",   dir = 3, ids = { 29166 } },
        { key = "rebirth",      wheel = "cd",   dir = 4, ids = { 20484, 20739, 20742, 20747, 20748 } },
        -- Revivir (de Forever): resurrección fuera de combate, 5 rangos (nv 12, 24, 36, 48, 60).
        { key = "revive",       wheel = "cd",   dir = 5, ids = { 437138, 1237948, 1237949, 1237950, 1237951 } },
        { key = "markWild",     wheel = "buff", dir = 1, ids = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 } },
        { key = "giftWild",     wheel = "buff", dir = 2, ids = { 21849, 21850 } },
        { key = "thorns",       wheel = "buff", dir = 3, ids = { 467, 782, 1075, 8914, 9756, 9910 } },
    },
    SHAMAN = {
        { key = "healingWave",  wheel = "heal", dir = 1,
          ids = { 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357 } },
        { key = "lesserWave",   wheel = "heal", dir = 2, ids = { 8004, 8008, 8010, 10466, 10467, 10468 } },
        { key = "chainHeal",    wheel = "heal", dir = 3, ids = { 1064, 10622, 10623 } },
        -- Mareas vivas (talento de Forever, R1 nv40, R2 50, R3 60). El R1 reaprovecha el ID de la
        -- runa de Season of Discovery; 1239241 NO es (eso es "Cripple").
        { key = "riptide",      wheel = "heal", dir = 4, ids = { 408521, 1239242, 1239243 } },
        { key = "curePoison",   wheel = "cd",   dir = 1, ids = { 526 } },
        { key = "cureDisease",  wheel = "cd",   dir = 2, ids = { 2870 } },
        { key = "ancestralSpirit", wheel = "cd", dir = 3, ids = { 2008, 20609, 20610, 20776, 20777 } },
        { key = "waterBreathing", wheel = "buff", dir = 1, ids = { 131 } },
        { key = "waterWalking", wheel = "buff", dir = 2, ids = { 546 } },
    },
    -- Paladín: las bendiciones mayores (de clase entera) no van: no caben con las normales (máx. 8).
    -- Bendición de Salvación, de Luz y de Santuario NO existen en Forever (las quitó; /fh spells
    -- 2026-12-01 lo confirma: sus IDs no están en el cliente).
    PALADIN = {
        { key = "holyLight",    wheel = "heal", dir = 1,
          ids = { 635, 639, 647, 1026, 1042, 3472, 10328, 10329, 25292 } },
        { key = "flashLight",   wheel = "heal", dir = 2, ids = { 19750, 19939, 19940, 19941, 19942, 19943 } },
        { key = "holyShock",    wheel = "heal", dir = 3, ids = { 20473, 20929, 20930 } },
        { key = "layOnHands",   wheel = "heal", dir = 4, ids = { 633, 2800, 10310 } },
        { key = "purify",       wheel = "cd",   dir = 1, replacedBy = 4987, ids = { 1152 } },
        { key = "cleanse",      wheel = "cd",   dir = 1, ids = { 4987 } },
        { key = "protection",   wheel = "cd",   dir = 2, ids = { 1022, 5599, 10278 } },
        { key = "freedom",      wheel = "cd",   dir = 3, ids = { 1044 } },
        { key = "sacrifice",    wheel = "cd",   dir = 4, ids = { 6940, 20729 } },
        { key = "intervention", wheel = "cd",   dir = 5, ids = { 19752 } },
        { key = "redemption",   wheel = "cd",   dir = 6, ids = { 7328, 10322, 10324, 20772, 20773 } },
        -- Vigilia de la Luz (talento de Forever, R1 nv40, R2 50, R3 60). Los demás IDs con ese nombre
        -- son auras y pulsos ocultos (aunque el juego llame "Rango 2" a 1311594).
        { key = "lightsVigil",  wheel = "cd",   dir = 7, ids = { 1310911, 1311590, 1311595 } },
        { key = "might",        wheel = "buff", dir = 1, ids = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 } },
        { key = "wisdom",       wheel = "buff", dir = 2, ids = { 19742, 19850, 19852, 19853, 19854, 25290 } },
        { key = "kings",        wheel = "buff", dir = 3, ids = { 20217 } },
        -- Juramento de Luz (talento Sagrado de Forever, nv25): 1 h sobre un aliado, solo uno a la vez.
        { key = "oathLight",    wheel = "buff", dir = 4, ids = { 1328548 } },
    },
}

-- Los `count` rangos más altos que conoces de un hechizo, del más fuerte al más flojo (así el
-- primero va pegado al centro de la rueda: lo más cerca = lo más fuerte).
function ns.TopKnownRanks(def, count)
    local out = {}
    for i = #def.ids, 1, -1 do
        if ns.IsKnown(def.ids[i]) then
            out[#out + 1] = { id = def.ids[i], rank = i + (def.firstRank or 1) - 1 }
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

local function KnowsAny(def)
    for _, id in ipairs(def.ids) do
        if ns.IsKnown(id) then return true end
    end
    return false
end

-- El hechizo del grupo que toca enseñar: el primero no sustituido del que conozcas algún rango
-- (si no conoces ninguno, el primero no sustituido, para poner su nombre en la ventana).
-- `pick` = clave del hechizo fijado en la ventana (Javi, 2026-12-01: en un hueco compartido, elegir
-- cuál va); si aún no conoces ninguno de sus rangos, se sigue con la elección automática.
function ns.ActiveDef(group, pick)
    if pick then
        for _, def in ipairs(group.defs) do
            if def.key == pick and KnowsAny(def) then return def, true end
        end
    end
    local fallback
    for _, def in ipairs(group.defs) do
        if not (def.replacedBy and ns.IsKnown(def.replacedBy)) then
            fallback = fallback or def
            if KnowsAny(def) then return def, true end
        end
    end
    return fallback or group.defs[1], false
end

-- Disposición en uso: la guardada, completada con lo que falte (hechizos añadidos a Ranks después)
-- y sin lo que ya no exista. Devuelve { heal = {lead...}, cd = ..., buff = ..., hidden = {...},
-- ranks = {[lead] = rangos propios (1-5)}, pick = {[lead] = clave del hechizo fijado} }.
function ns.WheelLayout(class)
    class = class or ns.PlayerClass()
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
    out.ranks, out.pick = {}, {}
    for lead, n in pairs(saved and saved.ranks or {}) do
        n = tonumber(n)
        if byLead[lead] and n then out.ranks[lead] = math.max(1, math.min(5, math.floor(n))) end
    end
    for lead, key in pairs(saved and saved.pick or {}) do
        for _, def in ipairs(byLead[lead] and byLead[lead].defs or {}) do
            if def.key == key then out.pick[lead] = key end
        end
    end
    return out, byLead
end

-- Guarda una disposición (la ventana la edita sobre una copia de WheelLayout).
function ns.SaveLayout(layout, class)
    class = class or ns.PlayerClass()
    ns.db.layout = ns.db.layout or {}
    ns.db.layout[class] = layout
end

function ns.ResetLayout(class)
    class = class or ns.PlayerClass()
    if ns.db.layout then ns.db.layout[class] = nil end
end

---------------------------------------------------------------------------
-- Teclas sobre el marco (M4, 2026-11-30): con el ratón encima de un compañero, una tecla lanza un
-- hechizo de la tabla en su rango más alto. Por clase, en ns.db.keys[CLASE] = { {key, lead}... }
-- (key con el formato de WoW: "Q", "SHIFT-2", "ALT-CTRL-F"; lead = grupo de SpellGroups).
---------------------------------------------------------------------------
ns.MAX_KEYS = 12

function ns.KeyBindings(class)
    class = class or ns.PlayerClass()
    ns.db.keys = ns.db.keys or {}
    ns.db.keys[class] = ns.db.keys[class] or {}
    return ns.db.keys[class]
end

-- ID del rango más alto que conoces del hechizo de esa tecla (nil si aún no lo conoces).
function ns.KeySpell(k)
    local _, byLead = ns.SpellGroups(ns.PlayerClass())
    local group = byLead[k.lead]
    if not group then return nil end
    local layout = ns.WheelLayout()
    local top = ns.TopKnownRanks(ns.ActiveDef(group, layout.pick[k.lead]), 1)[1]
    return top and top.id
end
