-- Tabla de rangos por clase: cada hechizo con los IDs de TODOS sus rangos, de menor a mayor.
-- La rueda saca de aquí los N rangos más altos que conozcas (IsKnown), así se adapta sola al subir
-- de nivel. Los nombres los pone el juego (ya traducidos); aquí solo van IDs.
-- `wheel` = en qué rueda va (diseño de Javi, PLAN §10): "heal" = clic izq.; "cd" = Shift+izq.
-- (CDs gordos y limpiezas); "buff" = Alt+izq. Solo hechizos que se lanzan sobre otro (los que son
-- solo para ti, como Fuego interior u Oración desesperada, no pintan nada en un marco de grupo).
-- IDs de memoria (clásico 1.12); /fh spells los comprueba contra el cliente de verdad.
local _, ns = ...

ns.Ranks = {
    PRIEST = {
        { key = "lesserHeal",   wheel = "heal", ids = { 2050, 2052, 2053 } },
        { key = "heal",         wheel = "heal", ids = { 2054, 2055, 6063, 6064 } },
        { key = "greaterHeal",  wheel = "heal", ids = { 2060, 10963, 10964, 10965, 25314 } },
        { key = "flashHeal",    wheel = "heal", ids = { 2061, 9472, 9473, 9474, 10915, 10916, 10917 } },
        { key = "renew",        wheel = "heal",
          ids = { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 } },
        { key = "shield",       wheel = "heal",
          ids = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 } },
        { key = "prayerHeal",   wheel = "heal", ids = { 596, 996, 10960, 10961, 25316 } },
        { key = "dispel",       wheel = "cd",   ids = { 527, 988 } },
        { key = "cureDisease",  wheel = "cd",   ids = { 528 } },
        { key = "abolishDis",   wheel = "cd",   ids = { 552 } },
        { key = "powerInfusion", wheel = "cd",  ids = { 10060 } },
        { key = "fearWard",     wheel = "cd",   ids = { 6346 } },
        -- Propio de WoW Forever: CD gordo sobre un jugador (Javi). Destello desconcertante (aturdir) y
        -- Palabra de las Sombras: muerte son contra enemigos: fuera.
        { key = "contingency",  wheel = "cd",   ids = { 1277462, 1277634 } },
        { key = "resurrection", wheel = "cd",   ids = { 2006, 2010, 10880, 10881 } },
        { key = "fortitude",    wheel = "buff", ids = { 1243, 1244, 1245, 2791, 10937, 10938 } },
        { key = "prayerFort",   wheel = "buff", ids = { 21562, 21564 } },
        { key = "divineSpirit", wheel = "buff", ids = { 14752, 14818, 14819, 27841 } },
        { key = "prayerSpirit", wheel = "buff", ids = { 27681 } },
        { key = "shadowProt",   wheel = "buff", ids = { 976, 10957, 10958 } },
        { key = "prayerShadow", wheel = "buff", ids = { 27683 } },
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
