-- Arranque, eventos, comandos /fh y la cola "aplicar al salir de combate".
local addonName, ns = ...
local L = ns.L

-- Antes de que nadie lo cree: ¿el juego (o Clique) trae su lista de click-casting?
ns.clickCastFramesAtLoad = type(ClickCastFrames)

local PREFIX = "|cff66ccffForeverHeal|r: "
function ns.Print(fmt, ...)
    print(PREFIX .. (select("#", ...) > 0 and fmt:format(...) or fmt))
end

-- Aviso que no va al chat (Javi, 2026-12-01: el chat solo para lo que contesta a un /fh tecleado):
-- sale en amarillo arriba de la pantalla, donde el juego pone "fuera de alcance", y se borra solo.
function ns.Notice(fmt, ...)
    local msg = select("#", ...) > 0 and fmt:format(...) or fmt
    if UIErrorsFrame then UIErrorsFrame:AddMessage(msg, 1, 0.82, 0) end
end

---------------------------------------------------------------------------
-- Cola de combate: los marcos seguros no se pueden tocar en combate, así que
-- cualquier reconfiguración pedida en combate se guarda y se aplica al salir.
---------------------------------------------------------------------------
local pending, pendingOrder = {}, {}

function ns.RunOutOfCombat(key, fn)
    if InCombatLockdown() then
        if not pending[key] then pendingOrder[#pendingOrder + 1] = key end
        pending[key] = fn
        return false
    end
    fn()
    return true
end

local function FlushPending()
    local order = pendingOrder
    pendingOrder = {}
    for _, key in ipairs(order) do
        local fn = pending[key]
        pending[key] = nil
        if fn then fn() end
    end
end

---------------------------------------------------------------------------
-- Hechizos
---------------------------------------------------------------------------
-- Lo que el juego dice de verdad (las sondas usan esta; el resto, ns.IsKnown).
function ns.IsKnownReal(spellID)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        return C_SpellBook.IsSpellKnown(spellID) and true or false
    end
    return IsPlayerSpell and IsPlayerSpell(spellID) or false
end

-- Con el modo prueba (/fh test, Test.lua) se finge conocer todos los IDs de la tabla de rangos.
function ns.IsKnown(spellID)
    if ns.test and ns.test.ids[spellID] then return true end
    return ns.IsKnownReal(spellID)
end

-- Clase con la que se montan ruedas, teclas y ventana: la tuya, o la fingida con /fh test.
function ns.PlayerClass()
    return ns.test and ns.test.class or select(2, UnitClass("player"))
end

function ns.SpellName(spellID)
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spellID)
    return info and info.name or nil
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_ENTERING_WORLD")

events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        ForeverHealDB = ForeverHealDB or {}
        for k, v in pairs(ns.Defaults) do
            if ForeverHealDB[k] == nil then ForeverHealDB[k] = v end
        end
        -- Restos de lo que se quitó (marco redondo y sonda de auras, 2026-11-30).
        for _, k in ipairs({ "skin", "auraProbe", "auraLive" }) do ForeverHealDB[k] = nil end
        ns.db = ForeverHealDB
    elseif event == "PLAYER_LOGIN" then
        ns.hooked = ns.HookFrameCreation()
        ns.BuildWheel()
        ns.SetOnNewFrame(ns.SetupFrame)
        ns.BuildSoloFrame()
        ns.ScanFramesFull()
        ns.RefreshWheel()
        ns.BuildOptionsPanel()
        ns.BuildMinimapButton()
        ns.ready = true
    elseif not ns.ready then
        return
    elseif event == "GROUP_ROSTER_UPDATE" then
        ns.RunOutOfCombat("scan", ns.ScanFrames)
        ns.ScanFramesSoon()  -- otra pasada para los marcos de otros addons, que llegan después
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.ScanFramesSoon()
    elseif event == "SPELLS_CHANGED" then
        -- Al aprender un hechizo (subir de nivel) puede activarse una asignación o un rango nuevo.
        ns.ApplyAll()
        ns.RefreshWheel()
    elseif event == "PLAYER_REGEN_ENABLED" then
        FlushPending()
    end
end)

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
local function Applied()
    if not ns.ApplyAll() then ns.Print(L.QUEUED) end
end

local commands = {}

function commands.bind(rest)
    local keyText, spellText = rest:match("^(%S+)%s+(.+)$")
    local key = ns.NormalizeKey(keyText)
    if not key then ns.Print(L.BAD_KEY) return end
    local id = ns.ResolveSpell(spellText)
    if not id then ns.Print(L.BAD_SPELL, spellText) return end
    ns.GetBindings()[key] = id
    ns.Print(L.BOUND, key, ns.SpellName(id) or "?", id)
    Applied()
end

function commands.unbind(rest)
    local key = ns.NormalizeKey(rest:match("^(%S+)"))
    if not key then ns.Print(L.BAD_KEY) return end
    ns.GetBindings()[key] = nil
    ns.Print(L.UNBOUND, key)
    Applied()
end

function commands.list()
    ns.ListBindings()
end

function commands.reset()
    ns.ResetBindings()
    ns.Print(L.RESET)
    Applied()
end

function commands.probe()
    ns.RunProbe(InCombatLockdown() and "manual_combat" or "manual_ooc")
end

function commands.wheel(rest)
    ns.WheelCommand(rest)
end

function commands.solo(rest)
    ns.SoloCommand(rest)
end

function commands.spells()
    ns.RunSpellProbe()
end

function commands.find(rest)
    ns.FindCommand(rest)
end

function commands.test(rest)
    ns.TestCommand(rest)
end

function commands.frames()
    ns.RunFrameProbe()
end

SLASH_FOREVERHEAL1 = "/fh"
SLASH_FOREVERHEAL2 = "/foreverheal"
SlashCmdList.FOREVERHEAL = function(msg)
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    local fn = commands[cmd]
    if fn then
        fn(rest)
    elseif cmd == "" or cmd == "config" or cmd == "options" or cmd == "opciones" then
        -- /fh a secas abre la ventana de opciones (M2); la lista de comandos, con /fh help.
        ns.OpenOptions()
    else
        for _, line in ipairs(L.HELP) do ns.Print(line) end
    end
end
