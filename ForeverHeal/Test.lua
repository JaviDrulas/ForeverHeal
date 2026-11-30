-- Modo prueba (/fh test, 2026-12-01): para ver la rueda de nivel 60 o la de otra clase sin tener el
-- personaje. Finge que conoces TODOS los IDs de la tabla de rangos (Ranks.lua) de una clase, así la
-- rueda, las teclas y la ventana se montan con todo. Lanzar dará error del juego (no conoces el
-- hechizo): es lo esperado; el chat y el registro de la rueda dicen qué habría lanzado.
-- Solo vive en memoria (ns.test), nunca en ForeverHealDB: con /reload se apaga solo.
local _, ns = ...
local L = ns.L

-- Nombres que se aceptan para cada clase (con y sin acento).
local ALIASES = {
    priest = "PRIEST", sacerdote = "PRIEST",
    druid = "DRUID", druida = "DRUID",
    shaman = "SHAMAN", chaman = "SHAMAN", ["chamán"] = "SHAMAN",
    paladin = "PALADIN", ["paladín"] = "PALADIN",
}

local function ClassName(class)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
end

-- Texto para el aviso en la rueda (nil = modo prueba apagado).
function ns.TestLabel()
    if not ns.test then return nil end
    return L.TEST_BADGE:format(ClassName(ns.test.class))
end

-- Rehace todo lo que depende de los hechizos que "conoces" (lo seguro, al salir de combate).
local function Rebuild()
    ns.ApplyAll()
    ns.RefreshWheel()
    if ns.UpdateSoloLook then ns.UpdateSoloLook() end
end

local function Start(class)
    local ids, count = {}, 0
    for _, def in ipairs(ns.Ranks[class]) do
        for _, id in ipairs(def.ids) do
            ids[id] = true
            count = count + 1
        end
    end
    ns.test = { class = class, ids = ids }
    Rebuild()
    ns.Print(L.TEST_ON, ClassName(class), count)
end

local function Stop()
    if not ns.test then
        ns.Print(L.TEST_ALREADY_OFF)
        return
    end
    ns.test = nil
    Rebuild()
    ns.Print(L.TEST_OFF)
end

-- /fh test [all|<clase>|off]
function ns.TestCommand(arg)
    arg = (arg or ""):lower()
    if arg == "off" then
        Stop()
    elseif arg == "all" or arg == "todo" then
        local _, own = UnitClass("player")
        if not ns.Ranks[own] then
            ns.Print(L.TEST_NO_TABLE)
            return
        end
        Start(own)
    elseif ALIASES[arg] then
        Start(ALIASES[arg])
    else
        if ns.test then ns.Print(L.TEST_STATUS_ON, ClassName(ns.test.class)) end
        ns.Print(L.TEST_USAGE)
    end
    if InCombatLockdown() then ns.Print(L.QUEUED) end
end
