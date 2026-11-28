-- Arranque, eventos, el marco seguro de prueba (M0) y la cola "aplicar al salir de combate".
local addonName, ns = ...
local L = ns.L

local PREFIX = "|cff66ccffForeverHeal|r: "
function ns.Print(fmt, ...)
    print(PREFIX .. (select("#", ...) > 0 and fmt:format(...) or fmt))
end

---------------------------------------------------------------------------
-- Cola de combate: los marcos seguros no se pueden tocar en combate, así que
-- cualquier reconfiguración pedida en combate se guarda y se aplica al salir.
---------------------------------------------------------------------------
local pending = {}

function ns.RunOutOfCombat(key, fn)
    if InCombatLockdown() then
        pending[key] = fn
        return false
    end
    fn()
    return true
end

local function FlushPending()
    for key, fn in pairs(pending) do
        pending[key] = nil
        fn()
    end
end

---------------------------------------------------------------------------
-- Hechizos: primer candidato de la clase que el personaje conozca.
---------------------------------------------------------------------------
function ns.IsKnown(spellID)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        return C_SpellBook.IsSpellKnown(spellID) and true or false
    end
    return IsPlayerSpell and IsPlayerSpell(spellID) or false
end

function ns.SpellName(spellID)
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spellID)
    return info and info.name or nil
end

local function PickClickSpell()
    local _, classToken = UnitClass("player")
    local data = ns.ClassSpells[classToken]
    if not data then return nil end
    for _, id in ipairs(data.clickCandidates) do
        if ns.IsKnown(id) then return id end
    end
end

---------------------------------------------------------------------------
-- Marco de prueba: un botón seguro sobre "player" con barra de vida.
---------------------------------------------------------------------------
local button

local function UpdateHealth()
    if not button then return end
    -- La vida puede llegar "en sobre cerrado" (valor secreto). No se compara ni se
    -- opera con ella: solo se pasa a la barra, que sí la acepta.
    local ok = pcall(function()
        button.bar:SetMinMaxValues(0, UnitHealthMax("player"))
        button.bar:SetValue(UnitHealth("player"))
    end)
    button.bar:SetStatusBarColor(ok and 0.1 or 0.6, ok and 0.8 or 0.1, 0.1)
end

local function ApplyClickSpell()
    local id = PickClickSpell()
    -- SPELLS_CHANGED salta a menudo: solo se reconfigura (y avisa) si cambia el hechizo.
    if ns.clickApplied and id == ns.clickSpellID then return end
    ns.clickApplied = true
    ns.clickSpellID = id
    if not id then
        button:SetAttribute("type1", nil)
        button:SetAttribute("spell1", nil)
        ns.Print(L.NO_SPELL)
        return
    end
    -- Por nombre (lanza el rango más alto si hay rangos); si no hay nombre, por ID.
    button:SetAttribute("type1", "spell")
    button:SetAttribute("spell1", ns.SpellName(id) or id)
    ns.Print(L.SPELL_SET, ns.SpellName(id) or "?", id)
end

local function CreateTestButton()
    button = CreateFrame("Button", "ForeverHealTestButton", UIParent, "SecureUnitButtonTemplate")
    button:SetSize(120, 36)
    button:SetPoint("CENTER", UIParent, "CENTER", -300, 0)
    button:RegisterForClicks("AnyUp")
    button:SetAttribute("unit", "player")
    button:SetAttribute("type2", "target")

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.6)

    local bar = CreateFrame("StatusBar", nil, button)
    bar:SetPoint("TOPLEFT", 2, -2)
    bar:SetPoint("BOTTOMRIGHT", -2, 2)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    button.bar = bar

    local name = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("CENTER")
    name:SetText(UnitName("player"))

    -- Para que el click-casting del juego y Clique también funcionen sobre el marco.
    ClickCastFrames = ClickCastFrames or {}
    ClickCastFrames[button] = true

    ApplyClickSpell()
    UpdateHealth()
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterUnitEvent("UNIT_HEALTH", "player")
events:RegisterUnitEvent("UNIT_MAXHEALTH", "player")

events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        ForeverHealDB = ForeverHealDB or {}
        for k, v in pairs(ns.Defaults) do
            if ForeverHealDB[k] == nil then ForeverHealDB[k] = v end
        end
        ns.db = ForeverHealDB
    elseif event == "PLAYER_LOGIN" then
        CreateTestButton()
        ns.Print(L.LOADED)
    elseif event == "SPELLS_CHANGED" then
        if button and not ns.RunOutOfCombat("clickSpell", ApplyClickSpell) then
            ns.Print(L.QUEUED)
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Una sola sonda automática por sesión (basta para la tabla y no ensucia el chat).
        if not ns.autoProbed then
            ns.autoProbed = true
            ns.Print(L.PROBE_AUTO)
            C_Timer.After(1.5, function() ns.RunProbe("auto_combat") end)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        FlushPending()
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        UpdateHealth()
    end
end)

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
SLASH_FOREVERHEAL1 = "/fh"
SLASH_FOREVERHEAL2 = "/foreverheal"
SlashCmdList.FOREVERHEAL = function(msg)
    local cmd = (msg or ""):lower():match("^%s*(%S*)")
    if cmd == "probe" then
        ns.RunProbe(InCombatLockdown() and "manual_combat" or "manual_ooc")
    elseif cmd == "spell" then
        if ns.clickSpellID then
            ns.Print(L.SPELL_SET, ns.SpellName(ns.clickSpellID) or "?", ns.clickSpellID)
        else
            ns.Print(L.NO_SPELL)
        end
    else
        ns.Print(L.HELP)
    end
end
