-- Sonda de auras (paso 1 de los marcos propios): ¿puede un addon ENSEÑAR los buffs/debuffs
-- de los compañeros en combate? En M0 GetAuraDataByIndex daba error en combate ("Auras cannot
-- be accessed when secret while tainted"). Aquí se prueban las otras vías:
--   * C_UnitAuras.GetUnitAuras con varios filtros (HELPFUL|RAID, RAID_IN_COMBAT...).
--   * Con el auraInstanceID (según la wiki, nunca secreto): GetAuraDataByAuraInstanceID,
--     GetAuraDuration, IsAuraFilteredOutByInstanceID, GetAuraDispelTypeColor...
--   * Pintar: pasar el icono (secreto o no) a SetTexture y la duración a un Cooldown.
-- /fh auras guarda una foto en ForeverHealDB.auraProbe y abre una tira de iconos de prueba
-- que se repinta con UNIT_AURA (también en combate). /fh auras off la cierra.
-- Nunca compara ni opera con un valor secreto: solo mira tipos y lo pasa a widgets.
local _, ns = ...
local L = ns.L

local function IsSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function IsSecretTable(v)
    return type(issecrettable) == "function" and issecrettable(v) and true or false
end

local function Describe(v)
    if IsSecret(v) then return { secret = true, type = type(v) } end
    local t = type(v)
    if t == "table" then return { secret = false, type = "table", secretTable = IsSecretTable(v) } end
    return { secret = false, type = t, value = tostring(v) }
end

-- Campos de un aura: tipo y si es secreto (pcall: recorrer la tabla puede estar bloqueado).
local function DescribeFields(aura)
    local out = {}
    local ok, err = pcall(function()
        for k, v in pairs(aura) do out[tostring(k)] = Describe(v) end
    end)
    if not ok then out._iterError = tostring(err) end
    return out
end

-- Llama sin romper nada y devuelve { status, err | returns }.
local function Try(fn, ...)
    if type(fn) ~= "function" then return { status = "missing" } end
    local res = { pcall(fn, ...) }
    if not res[1] then return { status = "error", err = tostring(res[2]) } end
    local out = { status = "ok", returns = {} }
    for i = 2, table.maxn(res) do
        local d = Describe(res[i])
        out.returns[i - 1] = d
        if d.secret then out.status = "secret" end
    end
    return out, res[2]
end

local FILTERS = {
    "HELPFUL", "HARMFUL", "HELPFUL|RAID", "HARMFUL|RAID", "HELPFUL|PLAYER",
    "HELPFUL|PLAYER|RAID_IN_COMBAT", "HARMFUL|RAID_PLAYER_DISPELLABLE",
}

local function ProbeUnit(unit)
    local U = C_UnitAuras or {}
    local r = { unit = unit, filters = {} }
    for _, filter in ipairs(FILTERS) do
        local f = { filter = filter }
        local res, list = Try(U.GetUnitAuras, unit, filter)
        f.call = res
        if res.status ~= "error" and res.status ~= "missing" and type(list) == "table" then
            local okN, n = pcall(function() return #list end)
            f.count = okN and (IsSecret(n) and "secret" or n) or ("error: " .. tostring(n))
            local okA, first = pcall(function() return list[1] end)
            if okA and type(first) == "table" then
                f.first = DescribeFields(first)
                -- Con el auraInstanceID se prueban las funciones "por instancia".
                local okId, id = pcall(function() return first.auraInstanceID end)
                if okId and id ~= nil and not IsSecret(id) then
                    f.byId = {
                        data = Try(U.GetAuraDataByAuraInstanceID, unit, id),
                        duration = Try(U.GetAuraDuration, unit, id),
                        filteredOutRaid = Try(U.IsAuraFilteredOutByInstanceID, unit, id, "HELPFUL|RAID"),
                        dispelColor = Try(U.GetAuraDispelTypeColor, unit, id),
                        stacks = Try(U.GetAuraApplicationDisplayCount, unit, id),
                    }
                    local _, data = pcall(U.GetAuraDataByAuraInstanceID, unit, id)
                    if type(data) == "table" then f.byId.dataFields = DescribeFields(data) end
                elseif okId then
                    f.idState = id == nil and "nil" or "secret"
                else
                    f.idState = "error: " .. tostring(id)
                end
            elseif not okA then
                f.firstError = tostring(first)
            end
        end
        r.filters[#r.filters + 1] = f
    end
    -- Vía vieja, para comparar con M0.
    r.byIndex = Try(U.GetAuraDataByIndex, unit, 1, "HELPFUL")
    return r
end

-- ---------------------------------------------------------------------------
-- Tira de iconos de prueba: una fila por unidad (tú y party1-4), hasta 8 buffs y 4 debuffs.
-- Lo que se vea aquí en combate es lo que podrán enseñar los marcos propios.
local UNITS = { "player", "party1", "party2", "party3", "party4" }
local ICON, PER_ROW_BUFFS, PER_ROW_DEBUFFS = 22, 8, 4
local test, live

local function NewIcon(parent, i, isDebuff)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(ICON, ICON)
    local x = 70 + (i - 1) * (ICON + 2) + (isDebuff and (PER_ROW_BUFFS * (ICON + 2) + 10) or 0)
    b:SetPoint("LEFT", parent, "LEFT", x, 0)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints()
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    b.count:SetPoint("BOTTOMRIGHT", 1, -1)
    if isDebuff then
        b.border = b:CreateTexture(nil, "OVERLAY")
        b.border:SetPoint("TOPLEFT", -1, 1)
        b.border:SetPoint("BOTTOMRIGHT", 1, -1)
        b.border:SetColorTexture(1, 0, 0, 0.35)
    end
    b:Hide()
    return b
end

-- Apunta cuántas veces funciona o falla cada paso (en combate se ve si algo deja de ir).
local function Count(step, ok, err)
    local s = live.steps[step] or { ok = 0, fail = 0 }
    live.steps[step] = s
    if ok then s.ok = s.ok + 1 else
        s.fail = s.fail + 1
        s.lastError = tostring(err)
        s.lastErrorInCombat = InCombatLockdown() and true or false
    end
end

local function PaintIcon(b, unit, aura)
    local okT, errT = pcall(b.tex.SetTexture, b.tex, aura.icon)
    Count("SetTexture(icon)", okT, errT)
    local id = aura.auraInstanceID
    local U = C_UnitAuras
    if U.GetAuraDuration and b.cd.SetCooldownFromDurationObject then
        local okD, dur = pcall(U.GetAuraDuration, unit, id)
        Count("GetAuraDuration", okD, dur)
        if okD and dur then
            local okC, errC = pcall(b.cd.SetCooldownFromDurationObject, b.cd, dur)
            Count("Cooldown:SetCooldownFromDurationObject", okC, errC)
        end
    else
        -- Sin objetos de duración: probar con expirationTime/duration tal cual.
        local okC, errC = pcall(b.cd.SetCooldownFromExpirationTime, b.cd, aura.expirationTime, aura.duration)
        Count("Cooldown:SetCooldownFromExpirationTime", okC, errC)
    end
    if U.GetAuraApplicationDisplayCount then
        local okS, txt = pcall(U.GetAuraApplicationDisplayCount, unit, id)
        Count("GetAuraApplicationDisplayCount", okS, txt)
        if okS then
            local okF, errF = pcall(b.count.SetText, b.count, txt)
            Count("FontString:SetText(stacks)", okF, errF)
        end
    end
    b:Show()
end

local function PaintRow(row, unit, filter, icons, max)
    for _, b in ipairs(icons) do b:Hide() end
    if not UnitExists(unit) then return end
    local ok, list = pcall(C_UnitAuras.GetUnitAuras, unit, filter, max)
    Count("GetUnitAuras(" .. filter .. ")", ok, list)
    if not ok or type(list) ~= "table" then return end
    local okLoop, errLoop = pcall(function()
        for i, aura in ipairs(list) do
            if i > max then break end
            PaintIcon(icons[i], unit, aura)
        end
    end)
    Count("recorrer lista", okLoop, errLoop)
    if InCombatLockdown() then live.combatPaints = live.combatPaints + 1 end
end

local function Refresh(rowIndex)
    local row = test.rows[rowIndex]
    PaintRow(row, row.unit, "HELPFUL", row.buffs, PER_ROW_BUFFS)
    PaintRow(row, row.unit, "HARMFUL", row.debuffs, PER_ROW_DEBUFFS)
    row.label:SetText(UnitExists(row.unit) and (UnitName(row.unit) or row.unit) or ("(" .. row.unit .. ")"))
end

local function BuildTest()
    test = CreateFrame("Frame", "ForeverHealAuraTest", UIParent, "BackdropTemplate")
    test:SetSize(70 + (PER_ROW_BUFFS + PER_ROW_DEBUFFS) * (ICON + 2) + 20, #UNITS * (ICON + 4) + 26)
    test:SetPoint("TOP", UIParent, "TOP", 0, -120)
    test:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    test:SetBackdropColor(0, 0, 0, 0.6)
    test:SetMovable(true)
    test:EnableMouse(true)
    test:RegisterForDrag("LeftButton")
    test:SetScript("OnDragStart", test.StartMoving)
    test:SetScript("OnDragStop", test.StopMovingOrSizing)
    local title = test:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("TOPLEFT", 6, -4)
    title:SetText(L.AURA_TEST_TITLE)
    test.rows = {}
    for i, unit in ipairs(UNITS) do
        local row = CreateFrame("Frame", nil, test)
        row:SetSize(test:GetWidth(), ICON)
        row:SetPoint("TOPLEFT", 0, -20 - (i - 1) * (ICON + 4))
        row.unit = unit
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", 6, 0)
        row.label:SetWidth(62)
        row.label:SetJustifyH("LEFT")
        row.buffs, row.debuffs = {}, {}
        for j = 1, PER_ROW_BUFFS do row.buffs[j] = NewIcon(row, j, false) end
        for j = 1, PER_ROW_DEBUFFS do row.debuffs[j] = NewIcon(row, j, true) end
        test.rows[i] = row
    end
    test:SetScript("OnEvent", function(_, event, unit, info)
        if event == "UNIT_AURA" then
            ns.OnAuraEvent(unit, info)
            live.events = live.events + 1
            if InCombatLockdown() then live.combatEvents = live.combatEvents + 1 end
            for i, u in ipairs(UNITS) do
                if u == unit then Refresh(i) end
            end
        elseif event == "PLAYER_REGEN_DISABLED" then
            for i in ipairs(UNITS) do Refresh(i) end
            -- Foto en combate sin tener que escribir nada (1 s para que el combate "asiente").
            C_Timer.After(1, function() ns.AuraSnapshot() end)
        else
            for i in ipairs(UNITS) do Refresh(i) end
            ns.StartAuraEvents(live)
        end
    end)
    ns.BuildMirror(test)
    ns.BuildEventRows(test)
end

local function ShowTest()
    if not test then BuildTest() end
    -- Contadores en vivo: se guardan en la DB, así salen en read-probe tras /reload.
    ns.db.auraLive = { since = date("%Y-%m-%d %H:%M:%S"), events = 0, combatEvents = 0, combatPaints = 0, steps = {} }
    live = ns.db.auraLive
    test:RegisterEvent("UNIT_AURA")
    test:RegisterEvent("GROUP_ROSTER_UPDATE")
    test:RegisterEvent("PLAYER_REGEN_DISABLED")
    test:Show()
    for i in ipairs(UNITS) do Refresh(i) end
end

function ns.AuraSnapshot()
    local label = InCombatLockdown() and "combat" or "ooc"
    local snap = { time = date("%Y-%m-%d %H:%M:%S"), inCombat = InCombatLockdown() and true or false, units = {} }
    for _, unit in ipairs(UNITS) do
        if UnitExists(unit) then snap.units[#snap.units + 1] = ProbeUnit(unit) end
    end
    ns.db.auraProbe = ns.db.auraProbe or {}
    ns.db.auraProbe[label] = snap
    snap.mirror = ns.MirrorStructure()
    ns.Print(L.AURA_PROBE_SAVED, label, #snap.units)
end

function ns.AuraCommand(rest)
    if rest == "off" then
        if test then test:UnregisterAllEvents() test:Hide() end
        ns.StopMirror()
        return
    end
    ShowTest()
    ns.AuraSnapshot()
    ns.StartMirror(live)
    ns.StartAuraEvents(live)
end
