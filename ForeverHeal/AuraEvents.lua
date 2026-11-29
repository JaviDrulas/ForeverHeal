-- Ronda 3 de la sonda de auras: llevar la lista de auras SIN preguntar al juego en combate.
-- En combate GetUnitAuras/GetAuraDataByIndex dan "Auras cannot be accessed when secret while
-- tainted", pero el evento UNIT_AURA trae un segundo argumento (updateInfo) con los auras
-- NUEVOS ya dentro (addedAuras) y los IDs de los quitados (removedAuraInstanceIDs). Idea:
--   * fuera de combate: foto completa con GetUnitAuras (eso sí va);
--   * en combate: sumar los addedAuras y quitar los removed, sin llamar a la API de lista.
-- Se mide si updateInfo llega en combate, si sus campos son secretos, si el icono (secreto o no)
-- se puede pasar a SetTexture y si GetAuraDuration / GetAuraDataByAuraInstanceID (por ID)
-- funcionan en combate. Se pinta en unas filas «Evento» al final de la tira de /fh auras.
-- Nunca compara ni opera con un valor secreto.
local _, ns = ...
local L = ns.L

local UNITS = { "player", "party1", "party2", "party3", "party4" }
local ICON, MAX_ICONS = 22, 12
local rows, live = {}, nil
-- known[unit][auraInstanceID] = datos del aura (tabla tal cual, puede traer secretos)
local known = {}

local function IsSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function Count(step, ok, err)
    if not live then return end
    live.eventSteps = live.eventSteps or {}
    local s = live.eventSteps[step] or { ok = 0, fail = 0, okCombat = 0 }
    live.eventSteps[step] = s
    if ok then
        s.ok = s.ok + 1
        if InCombatLockdown() then s.okCombat = s.okCombat + 1 end
    else
        s.fail = s.fail + 1
        s.lastError = tostring(err)
        s.lastErrorInCombat = InCombatLockdown() and true or false
    end
end

-- Apunta (una vez por campo) si los campos de un aura del evento llegan secretos en combate.
local function NoteFields(aura)
    if not live or not InCombatLockdown() then return end
    live.eventFields = live.eventFields or {}
    for _, k in ipairs({ "auraInstanceID", "icon", "isHelpful", "isHarmful", "isRaid", "duration",
        "expirationTime", "applications", "dispelName", "spellId", "name" }) do
        local ok, v = pcall(function() return aura[k] end)
        local state = not ok and ("error: " .. tostring(v)) or (v == nil and "nil") or (IsSecret(v) and "secreto") or "visible"
        live.eventFields[k] = state
    end
end

local function NewIcon(parent, i)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(ICON, ICON)
    b:SetPoint("LEFT", parent, "LEFT", 70 + (i - 1) * (ICON + 2), 0)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints()
    b:Hide()
    return b
end

function ns.BuildEventRows(test)
    local base = test:GetHeight()
    test:SetHeight(base + #UNITS * (ICON + 4) + 6)
    for i, unit in ipairs(UNITS) do
        local row = CreateFrame("Frame", nil, test)
        row:SetSize(test:GetWidth(), ICON)
        row:SetPoint("TOPLEFT", 0, -(base + 2) - (i - 1) * (ICON + 4))
        row.unit = unit
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontGreenSmall")
        row.label:SetPoint("LEFT", 6, 0)
        row.label:SetWidth(62)
        row.label:SetJustifyH("LEFT")
        row.label:SetText(L.AURA_EVENT_ROW .. " " .. unit)
        row.icons = {}
        for j = 1, MAX_ICONS do row.icons[j] = NewIcon(row, j) end
        rows[i] = row
    end
end

local function Paint(rowIndex)
    local row = rows[rowIndex]
    if not row then return end
    for _, b in ipairs(row.icons) do b:Hide() end
    local list = known[row.unit]
    if not list then return end
    local i = 0
    for id, aura in pairs(list) do
        i = i + 1
        if i > MAX_ICONS then break end
        local b = row.icons[i]
        local okT, errT = pcall(b.tex.SetTexture, b.tex, aura.icon)
        Count("SetTexture(icono del evento)", okT, errT)
        -- El ID es la llave de la tabla: si fuera secreto no podría ser llave, así que aquí es visible.
        -- En combate GetAuraDuration está bloqueado (ronda 3): el reloj se pone fuera de combate.
        local okD, dur = false, nil
        if not InCombatLockdown() then
            okD, dur = pcall(C_UnitAuras.GetAuraDuration, row.unit, id)
            Count("GetAuraDuration(id)", okD, dur)
        end
        if okD and dur and b.cd.SetCooldownFromDurationObject then
            local okC, errC = pcall(b.cd.SetCooldownFromDurationObject, b.cd, dur)
            Count("Cooldown(duración)", okC, errC)
        end
        b:Show()
    end
    if InCombatLockdown() and live then live.eventCombatPaints = (live.eventCombatPaints or 0) + 1 end
end

local function RowIndex(unit)
    for i, u in ipairs(UNITS) do if u == unit then return i end end
end

-- Foto completa (solo va fuera de combate).
local function FullScan(unit)
    local list = {}
    known[unit] = list
    if not UnitExists(unit) then return end
    for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
        local ok, auras = pcall(C_UnitAuras.GetUnitAuras, unit, filter)
        Count("foto completa GetUnitAuras", ok, auras)
        if ok and type(auras) == "table" then
            for _, a in ipairs(auras) do
                if a.auraInstanceID and not IsSecret(a.auraInstanceID) then list[a.auraInstanceID] = a end
            end
        end
    end
end

-- Recibe el UNIT_AURA de la tira de /fh auras (unit, updateInfo).
function ns.OnAuraEvent(unit, info)
    local idx = RowIndex(unit)
    if not idx or not live then return end
    local combat = InCombatLockdown()
    live.eventInfo = live.eventInfo or { withInfo = 0, withoutInfo = 0, fullUpdates = 0, fullInCombat = 0,
        added = 0, addedInCombat = 0, removed = 0, updated = 0 }
    local e = live.eventInfo
    if type(info) ~= "table" then
        e.withoutInfo = e.withoutInfo + 1
        if not combat then FullScan(unit) end
        Paint(idx)
        return
    end
    e.withInfo = e.withInfo + 1
    -- Ronda 3b: en combate isFullUpdate llega SECRETO (un "if" sobre él da error), así que se
    -- mira antes con IsSecret y cada parte de updateInfo se lee por separado (si una falla, el
    -- resto sigue). Se apunta qué partes llegan secretas.
    local function Note(part, v)
        if not combat then return end
        live.eventParts = live.eventParts or {}
        live.eventParts[part] = v == nil and "nil" or (IsSecret(v) and "secreto") or type(v)
    end
    local okF, full = pcall(function() return info.isFullUpdate end)
    Note("isFullUpdate", full)
    if okF and not IsSecret(full) and full then
        e.fullUpdates = e.fullUpdates + 1
        if combat then
            -- En combate no se puede rehacer la foto: se sigue con la lista que haya.
            e.fullInCombat = e.fullInCombat + 1
        else
            FullScan(unit)
            Paint(idx)
            return
        end
    elseif okF and IsSecret(full) then
        e.fullSecret = (e.fullSecret or 0) + 1
    end
    known[unit] = known[unit] or {}
    local list = known[unit]
    local okA, errA = pcall(function()
        local added = info.addedAuras
        Note("addedAuras", added)
        if type(added) ~= "table" then return end
        for _, aura in ipairs(added) do
            e.added = e.added + 1
            if combat then e.addedInCombat = e.addedInCombat + 1 end
            NoteFields(aura)
            local id = aura.auraInstanceID
            if IsSecret(id) then Count("addedAuras: ID secreto", false, "secret")
            elseif id ~= nil then list[id] = aura end
        end
    end)
    Count("leer addedAuras", okA, errA)
    local okR, errR = pcall(function()
        local removed = info.removedAuraInstanceIDs
        Note("removedAuraInstanceIDs", removed)
        if type(removed) ~= "table" then return end
        for _, id in ipairs(removed) do
            e.removed = e.removed + 1
            if IsSecret(id) then Count("removed: ID secreto", false, "secret") else list[id] = nil end
        end
    end)
    Count("leer removedAuraInstanceIDs", okR, errR)
    local okU, errU = pcall(function()
        local updated = info.updatedAuraInstanceIDs
        Note("updatedAuraInstanceIDs", updated)
        if type(updated) ~= "table" then return end
        for _, id in ipairs(updated) do
            e.updated = e.updated + 1
            -- Refresco de un aura (p. ej. renovar): ¿se puede pedir por ID en combate?
            local okD, data = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, unit, id)
            Count("GetAuraDataByAuraInstanceID(updated)", okD, data)
            if okD and type(data) == "table" and not IsSecret(id) then list[id] = data end
        end
    end)
    Count("leer updatedAuraInstanceIDs", okU, errU)
    Paint(idx)
end

function ns.StartAuraEvents(liveTable)
    live = liveTable
    for i, unit in ipairs(UNITS) do
        if not InCombatLockdown() then FullScan(unit) end
        Paint(i)
    end
end
