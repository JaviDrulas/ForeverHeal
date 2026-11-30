-- Sonda M0: mide qué datos devuelve el juego "en sobre cerrado" (valores secretos)
-- y los guarda en ForeverHealDB.probes para leerlos desde el repo
-- (WTF\Account\<cuenta>\SavedVariables\ForeverHeal.lua tras /reload o salir).
-- Solo mira tipos y si es secreto: nunca compara ni opera con un valor secreto.
local _, ns = ...
local L = ns.L

local function IsSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

-- Describe un valor sin tocarlo si es secreto.
local function Describe(v)
    if IsSecret(v) then return { secret = true, type = type(v) } end
    local t = type(v)
    if t == "table" then return { secret = false, type = "table" } end
    return { secret = false, type = t, value = tostring(v) }
end

-- Busca una función por ruta ("C_UnitAuras.GetAuraDataByIndex").
local function Resolve(path)
    local obj = _G
    for part in path:gmatch("[^%.]+") do
        if type(obj) ~= "table" then return nil end
        obj = obj[part]
    end
    return obj
end

local function Pack(...)
    return { n = select("#", ...), ... }
end

local function Check(results, label, path, ...)
    local fn = Resolve(path)
    local entry = { call = label }
    if type(fn) ~= "function" then
        entry.status = "missing"
    else
        -- select("#") y no "#": los retornos pueden traer nil en medio.
        local packed = Pack(pcall(fn, ...))
        if not packed[1] then
            entry.status = "error"
            entry.err = tostring(packed[2])
        else
            entry.status = "ok"
            entry.returns = {}
            for i = 2, packed.n do
                local d = Describe(packed[i])
                entry.returns[i - 1] = d
                if d.secret then entry.status = "secret" end
                -- Tablas (p. ej. datos de aura): mirar campo a campo. Con pcall por si
                -- el juego bloquea recorrer la tabla entera.
                if d.type == "table" and not d.secret then
                    d.fields = {}
                    local okIter, iterErr = pcall(function()
                        for k, fv in pairs(packed[i]) do
                            local fd = Describe(fv)
                            d.fields[tostring(k)] = fd
                            if fd.secret then entry.status = "secret" end
                        end
                    end)
                    if not okIter then d.iterError = tostring(iterErr) end
                end
            end
        end
    end
    results[#results + 1] = entry
    return entry
end

local API_NAMES = {
    "issecretvalue", "issecrettable", "canaccessvalue", "canaccesstable",
    "UnitHealthPercent", "UnitHealthMissing", "UnitGetIncomingHeals",
    "UnitGetTotalAbsorbs", "CreateUnitHealPredictionCalculator",
    "C_CurveUtil.CreateColorCurve", "C_CurveUtil.CreateCurve",
    "C_UnitAuras.GetAuraDataByIndex", "C_UnitAuras.GetUnitAuras",
    "C_UnitAuras.GetAuraDataByAuraInstanceID", "C_UnitAuras.IsAuraFilteredOutByInstanceID",
    "C_UnitAuras.GetAuraDispelTypeColor", "C_UnitAuras.GetAuraDuration",
    "C_Spell.IsSpellInRange", "C_Spell.GetSpellInfo", "C_SpellBook.IsSpellKnown",
    "C_Spell.IsSpellUsable", "C_Spell.GetSpellCooldown", "IsUsableSpell", "GetSpellCooldown",
    "CreateColor",
    "UnitInRange", "UnitThreatSituation", "UnitDetailedThreatSituation",
    "C_Console.GetAllCommands", "ClickCastFrames", "C_ClickBindings.GetProfileInfo",
    "CompactUnitFrame_SetUpFrame", "hooksecurefunc",
}

local function ProbeUnit(results, unit, spellID)
    local u = unit
    Check(results, "UnitExists(" .. u .. ")", "UnitExists", u)
    Check(results, "UnitName(" .. u .. ")", "UnitName", u)
    Check(results, "UnitClass(" .. u .. ")", "UnitClass", u)
    Check(results, "UnitHealth(" .. u .. ")", "UnitHealth", u)
    Check(results, "UnitHealthMax(" .. u .. ")", "UnitHealthMax", u)
    Check(results, "UnitHealthPercent(" .. u .. ")", "UnitHealthPercent", u)
    Check(results, "UnitHealthMissing(" .. u .. ")", "UnitHealthMissing", u)
    Check(results, "UnitIsDeadOrGhost(" .. u .. ")", "UnitIsDeadOrGhost", u)
    Check(results, "UnitIsConnected(" .. u .. ")", "UnitIsConnected", u)
    Check(results, "UnitGetIncomingHeals(" .. u .. ")", "UnitGetIncomingHeals", u)
    Check(results, "UnitGetTotalAbsorbs(" .. u .. ")", "UnitGetTotalAbsorbs", u)
    Check(results, "UnitThreatSituation(" .. u .. ")", "UnitThreatSituation", u)
    Check(results, "UnitInRange(" .. u .. ")", "UnitInRange", u)
    if spellID then
        Check(results, "C_Spell.IsSpellInRange(" .. spellID .. "," .. u .. ")", "C_Spell.IsSpellInRange", spellID, u)
    end
    Check(results, "Aura HELPFUL #1 (" .. u .. ")", "C_UnitAuras.GetAuraDataByIndex", u, 1, "HELPFUL")
    Check(results, "Aura HELPFUL|PLAYER #1 (" .. u .. ")", "C_UnitAuras.GetAuraDataByIndex", u, 1, "HELPFUL|PLAYER")
    Check(results, "Aura HARMFUL #1 (" .. u .. ")", "C_UnitAuras.GetAuraDataByIndex", u, 1, "HARMFUL")
    Check(results, "Aura HARMFUL|RAID #1 (" .. u .. ")", "C_UnitAuras.GetAuraDataByIndex", u, 1, "HARMFUL|RAID")
end

function ns.RunProbe(label)
    local results = {}
    local _, classToken = UnitClass("player")
    local version, build, _, interface = GetBuildInfo()

    local snapshot = {
        label = label,
        time = date("%Y-%m-%d %H:%M:%S"),
        inCombat = InCombatLockdown() and true or false,
        client = { version = version, build = build, interface = interface, locale = GetLocale() },
        class = classToken,
        api = {},
        spells = {},
        checks = results,
        secretCVars = {},
    }

    for _, name in ipairs(API_NAMES) do
        snapshot.api[name] = type(Resolve(name))
    end

    -- Qué hechizos candidatos existen en Forever y cuáles conoce el personaje.
    local data = ns.ClassSpells[classToken]
    for _, id in ipairs(data and data.probeSpells or {}) do
        snapshot.spells[#snapshot.spells + 1] = {
            id = id, name = ns.SpellName(id), known = ns.IsKnownReal(id),
        }
    end

    -- Ajustes de consola relacionados con secretos (para forzarlos fuera de combate).
    if C_Console and C_Console.GetAllCommands then
        local ok, all = pcall(C_Console.GetAllCommands)
        if ok and type(all) == "table" then
            for _, c in ipairs(all) do
                local cmd = c.command
                if type(cmd) == "string" and cmd:lower():find("secret") then
                    snapshot.secretCVars[#snapshot.secretCVars + 1] = cmd
                end
            end
        end
    end

    local spellID = ns.GetBindings()["1"]
    for _, unit in ipairs({ "player", "target", "party1" }) do
        if unit == "player" or UnitExists(unit) then
            ProbeUnit(results, unit, spellID)
        end
    end
    -- ¿Se puede lanzar? (para atenuar la rueda, 2026-12-01): usable / sin maná y reutilización.
    -- Mejor hacer la sonda en combate y con poco maná o algo en reutilización.
    if spellID then
        Check(results, "C_Spell.IsSpellUsable(" .. spellID .. ")", "C_Spell.IsSpellUsable", spellID)
        Check(results, "C_Spell.GetSpellCooldown(" .. spellID .. ")", "C_Spell.GetSpellCooldown", spellID)
        Check(results, "IsUsableSpell(" .. spellID .. ")", "IsUsableSpell", spellID)
        Check(results, "GetSpellCooldown(" .. spellID .. ")", "GetSpellCooldown", spellID)
    end
    -- Y de cada hechizo conocido de la lista (alguno tendrá reutilización larga).
    for _, s in ipairs(snapshot.spells) do
        if s.known and s.id ~= spellID then
            Check(results, "C_Spell.GetSpellCooldown(" .. s.id .. ")", "C_Spell.GetSpellCooldown", s.id)
        end
    end
    local tex = UIParent:CreateTexture()
    snapshot.api["Texture:SetVertexColorFromBoolean"] = type(tex.SetVertexColorFromBoolean)
    snapshot.api["Texture:SetAlphaFromBoolean"] = type(tex.SetAlphaFromBoolean)
    local okCd, cd = pcall(CreateFrame, "Cooldown", nil, UIParent, "CooldownFrameTemplate")
    snapshot.api["Cooldown:SetSwipeTexture"] = okCd and cd and type(cd.SetSwipeTexture) or "no Cooldown"
    if okCd and cd then cd:Hide() end
    -- Amenaza del jugador respecto a su objetivo (aggro).
    if UnitExists("target") then
        Check(results, "UnitThreatSituation(player,target)", "UnitThreatSituation", "player", "target")
    end

    local secret, missing = 0, 0
    for _, r in ipairs(results) do
        if r.status == "secret" then secret = secret + 1 end
        if r.status == "missing" then missing = missing + 1 end
    end

    ns.db.probes[label] = snapshot
    ns.Print(L.PROBE_SAVED, label, #results, secret, missing)
end

-- /fh frames: qué marcos de Blizzard se han encontrado y si hay click-casting del juego
-- configurado (podría chocar con el nuestro). Se guarda en ForeverHealDB.frameProbe.
function ns.RunFrameProbe()
    local out = {
        time = date("%Y-%m-%d %H:%M:%S"),
        hooked = ns.hooked and true or false,
        clickCastFramesAtLoad = ns.clickCastFramesAtLoad,
        frames = {},
    }
    ns.RunOutOfCombat("scan", ns.ScanFrames)
    for frame in pairs(ns.frames) do
        local unit = frame:GetAttribute("unit")
        out.frames[#out.frames + 1] = {
            name = frame:GetName() or "?",
            unit = type(unit) == "string" and unit or tostring(unit),
            -- IsVisible y no IsShown: los marcos de banda ocultos dentro de un padre oculto
            -- dan IsShown=true y salían en la lista como si se vieran.
            shown = frame:IsVisible() and true or false,
            type1 = tostring(frame:GetAttribute("type1")),
            spell1 = tostring(frame:GetAttribute("spell1")),
        }
    end
    table.sort(out.frames, function(a, b) return a.name < b.name end)

    if C_ClickBindings and C_ClickBindings.GetProfileInfo then
        local ok, info = pcall(C_ClickBindings.GetProfileInfo)
        out.blizzardBindings = ok and type(info) == "table" and #info or ("error: " .. tostring(info))
    else
        out.blizzardBindings = "missing"
    end

    ns.db.frameProbe = out
    ns.Print(L.FRAMES_SUMMARY, #out.frames, tostring(out.hooked), tostring(out.blizzardBindings))
    for _, f in ipairs(out.frames) do
        if f.shown then ns.Print("  %s (%s): %s", f.name, f.unit, f.spell1) end
    end
end
