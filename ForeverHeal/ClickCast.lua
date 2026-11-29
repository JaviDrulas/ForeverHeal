-- Traduce las asignaciones "modificador-botón → hechizo" a atributos de los marcos seguros
-- de Blizzard. Solo fuera de combate (si no, se encola). Al quitar una asignación se borra
-- nuestro atributo y vuelve el comportamiento normal de Blizzard (seleccionar / menú).
local _, ns = ...
local L = ns.L

local applied = {}      -- [frame] = { nombreAtributo = true } que hemos puesto nosotros
local extraClicks = {}  -- [frame] = true si ya registramos botón central/laterales

local MOD_ORDER = { "alt", "ctrl", "shift" }
local MOD_ALIASES = { alt = "alt", ctrl = "ctrl", control = "ctrl", shift = "shift", mayus = "shift" }
local BUTTON_ALIASES = {
    ["1"] = 1, left = 1, izq = 1, izquierdo = 1,
    ["2"] = 2, right = 2, der = 2, derecho = 2,
    ["3"] = 3, middle = 3, central = 3, medio = 3,
    ["4"] = 4, ["5"] = 5,
}

-- "Ctrl+Shift+izq" / "shift-1" / "1" → "ctrl-shift-1". nil si no se entiende.
function ns.NormalizeKey(text)
    if type(text) ~= "string" then return nil end
    local mods, button = {}, nil
    for part in text:lower():gmatch("[^%-%+]+") do
        if MOD_ALIASES[part] then
            mods[MOD_ALIASES[part]] = true
        elseif BUTTON_ALIASES[part] and not button then
            button = BUTTON_ALIASES[part]
        else
            return nil
        end
    end
    if not button then return nil end
    local prefix = ""
    for _, m in ipairs(MOD_ORDER) do
        if mods[m] then prefix = prefix .. m .. "-" end
    end
    return prefix .. button
end

-- "shift-1" → "shift-", "1"
local function SplitKey(key)
    local prefix, button = key:match("^(.-)(%d+)$")
    return prefix, button
end

-- Hechizo por ID o por nombre (solo si el personaje lo conoce, que es lo que permite el
-- juego para buscar por nombre). Devuelve el ID o nil.
function ns.ResolveSpell(text)
    local id = tonumber(text)
    if id then return ns.SpellName(id) and id or nil end
    local info = C_Spell.GetSpellInfo(text)
    return info and info.spellID or nil
end

function ns.GetBindings()
    local _, classToken = UnitClass("player")
    local all = ns.db.bindings
    if not all[classToken] then
        all[classToken] = {}
        local data = ns.ClassSpells[classToken]
        for k, v in pairs(data and data.defaults or {}) do all[classToken][k] = v end
    end
    return all[classToken]
end

function ns.ResetBindings()
    local _, classToken = UnitClass("player")
    ns.db.bindings[classToken] = nil
    return ns.GetBindings()
end

-- Pone las asignaciones en un botón seguro. `wanted(botón)` filtra qué botones (nil = todos).
-- Devuelve true si hace falta registrar el central o los laterales.
local function SetBindings(frame, wanted)
    local mine = applied[frame] or {}
    for attr in pairs(mine) do frame:SetAttribute(attr, nil) end
    mine = {}
    local needsExtra = false
    for key, spellID in pairs(ns.GetBindings()) do
        local prefix, button = SplitKey(key)
        if prefix and ns.IsKnown(spellID) and (not wanted or wanted(tonumber(button))) then
            -- Por nombre: lanza el rango más alto que conozcas.
            frame:SetAttribute(prefix .. "type" .. button, "spell")
            frame:SetAttribute(prefix .. "spell" .. button, ns.SpellName(spellID) or spellID)
            mine[prefix .. "type" .. button] = true
            mine[prefix .. "spell" .. button] = true
            if tonumber(button) >= 3 then needsExtra = true end
        end
    end
    applied[frame] = mine
    return needsExtra
end

local function ApplyFrame(frame)
    local needsExtra = SetBindings(frame)
    -- Con la rueda, el clic izq. lo recoge nuestra capa (Wheel.lua) y ahí es rueda o seleccionar
    -- objetivo: las asignaciones del izq. no van a la capa (ns.OverlayWants).
    local overlay = ns.OverlayOf and ns.OverlayOf(frame)
    if overlay then SetBindings(overlay, ns.OverlayWants) end
    -- Blizzard solo escucha clic izq. (al pulsar) y der. (al soltar); el central y los
    -- laterales hay que activarlos a mano, manteniendo los dos de Blizzard tal cual.
    if needsExtra and not extraClicks[frame] then
        frame:RegisterForClicks("LeftButtonDown", "RightButtonUp", "MiddleButtonUp", "Button4Up", "Button5Up")
        extraClicks[frame] = true
    end
end

function ns.ApplyFrame(frame)
    ns.RunOutOfCombat(frame, function() ApplyFrame(frame) end)
end

-- Marco nuevo: capa de la rueda y asignaciones.
function ns.SetupFrame(frame)
    ns.RunOutOfCombat(frame, function()
        ns.AttachWheel(frame)
        ApplyFrame(frame)
        ns.SkinFrame(frame)
    end)
end

-- Devuelve false si se encoló por estar en combate.
function ns.ApplyAll()
    return ns.RunOutOfCombat("applyAll", function()
        for frame in pairs(ns.frames) do ApplyFrame(frame) end
    end)
end

function ns.ListBindings()
    local keys = {}
    for k in pairs(ns.GetBindings()) do keys[#keys + 1] = k end
    table.sort(keys)
    if #keys == 0 then ns.Print(L.NO_BINDINGS) return end
    for _, k in ipairs(keys) do
        local id = ns.GetBindings()[k]
        ns.Print(L.BINDING_LINE, k, ns.SpellName(id) or "?", id,
            ns.IsKnown(id) and "" or L.NOT_KNOWN)
    end
end
