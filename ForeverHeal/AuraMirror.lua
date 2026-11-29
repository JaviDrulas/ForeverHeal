-- Espejo de auras (sonda): en combate GetUnitAuras da "Auras cannot be accessed when secret
-- while tainted by 'ForeverHeal'", pero los marcos de grupo de Blizzard SÍ enseñan los
-- auras (su código no está "contaminado"). Idea: no preguntar al juego por los auras, sino
-- copiar lo que Blizzard ya ha pintado en sus iconos (buffFrames/debuffFrames de cada marco):
-- el icono (aunque venga secreto, se puede pasar a SetTexture) y si se ve o no.
-- Se pinta debajo de la tira de /fh auras, una fila "Blizz" por unidad.
local _, ns = ...
local L = ns.L

local UNITS = { "player", "party1", "party2", "party3", "party4" }
local ICON, MAX_BUFFS, MAX_DEBUFFS = 22, 8, 4
local rows, ticker, live, hooked = {}, nil, nil, false

local function IsSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function Count(step, ok, err)
    if not live then return end
    live.mirrorSteps = live.mirrorSteps or {}
    local s = live.mirrorSteps[step] or { ok = 0, fail = 0 }
    live.mirrorSteps[step] = s
    if ok then s.ok = s.ok + 1 else
        s.fail = s.fail + 1
        s.lastError = tostring(err)
        s.lastErrorInCombat = InCombatLockdown() and true or false
    end
end

-- Marco de Blizzard que enseña esa unidad ahora mismo.
local function BlizzardFrameFor(unit)
    for frame in pairs(ns.frames) do
        local u = frame.unit or frame:GetAttribute("unit")
        if u == unit and frame:IsVisible() then return frame end
    end
end

local function NewIcon(parent, i, isDebuff)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(ICON, ICON)
    local x = 70 + (i - 1) * (ICON + 2) + (isDebuff and (MAX_BUFFS * (ICON + 2) + 10) or 0)
    b:SetPoint("LEFT", parent, "LEFT", x, 0)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b:Hide()
    return b
end

function ns.BuildMirror(test)
    local base = test:GetHeight()
    test:SetHeight(base + #UNITS * (ICON + 4) + 6)
    for i, unit in ipairs(UNITS) do
        local row = CreateFrame("Frame", nil, test)
        row:SetSize(test:GetWidth(), ICON)
        row:SetPoint("TOPLEFT", 0, -(base + 2) - (i - 1) * (ICON + 4))
        row.unit = unit
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.label:SetPoint("LEFT", 6, 0)
        row.label:SetWidth(62)
        row.label:SetJustifyH("LEFT")
        row.label:SetText(L.AURA_MIRROR_ROW)
        row.buffs, row.debuffs = {}, {}
        for j = 1, MAX_BUFFS do row.buffs[j] = NewIcon(row, j, false) end
        for j = 1, MAX_DEBUFFS do row.debuffs[j] = NewIcon(row, j, true) end
        rows[i] = row
    end
end

-- Copia un grupo de iconos de Blizzard (frame.buffFrames, frame.debuffFrames) a los nuestros.
local function CopyIcons(source, mine, kind)
    for _, b in ipairs(mine) do b:Hide() end
    if type(source) ~= "table" then Count(kind .. ": no existe la lista", false, "nil") return end
    for j, b in ipairs(mine) do
        local src = source[j]
        if not src then break end
        local okS, shown = pcall(src.IsShown, src)
        Count(kind .. ": IsShown", okS, shown)
        if okS and IsSecret(shown) then Count(kind .. ": IsShown secreto", false, "secret") end
        local icon = src.icon or src.Icon
        local secretShown = okS and IsSecret(shown)
        -- Un "se ve" secreto no se puede comparar: se copia la textura y se pasa a SetShown.
        if okS and icon and (secretShown or shown) then
            local okG, tex = pcall(icon.GetTexture, icon)
            Count(kind .. ": icon:GetTexture", okG, tex)
            if okG then
                if IsSecret(tex) then Count(kind .. ": textura secreta (se pasa igual)", true) end
                local okT, errT = pcall(b.tex.SetTexture, b.tex, tex)
                Count(kind .. ": SetTexture(copia)", okT, errT)
                if okT then
                    if secretShown then
                        local okV, errV = pcall(b.SetShown, b, shown)
                        Count(kind .. ": SetShown(secreto)", okV, errV)
                    else
                        b:Show()
                    end
                end
            end
        end
    end
    if InCombatLockdown() then live.mirrorCombatCopies = (live.mirrorCombatCopies or 0) + 1 end
end

local function RefreshMirror()
    for _, row in ipairs(rows) do
        local frame = BlizzardFrameFor(row.unit)
        if frame then
            row.label:SetText(L.AURA_MIRROR_ROW .. " " .. row.unit)
            CopyIcons(frame.buffFrames, row.buffs, "buff")
            CopyIcons(frame.debuffFrames, row.debuffs, "debuff")
        else
            row.label:SetText(L.AURA_MIRROR_ROW)
            for _, b in ipairs(row.buffs) do b:Hide() end
            for _, b in ipairs(row.debuffs) do b:Hide() end
        end
    end
end

function ns.StartMirror(liveTable)
    live = liveTable
    -- Repintado cada 0,25 s y, si existe, justo después de que Blizzard actualice sus auras
    -- (hooksecurefunc solo avisa después: no contamina el código de Blizzard).
    if ticker then ticker:Cancel() end
    ticker = C_Timer.NewTicker(0.25, RefreshMirror)
    if not hooked and type(_G.CompactUnitFrame_UpdateAuras) == "function" then
        hooksecurefunc("CompactUnitFrame_UpdateAuras", function() if ticker then RefreshMirror() end end)
        hooked = true
    end
    live.mirrorHook = hooked
    RefreshMirror()
end

function ns.StopMirror()
    if ticker then ticker:Cancel() ticker = nil end
end

-- Qué hay dentro de un marco de Blizzard: claves que suenan a auras y cómo son sus iconos.
function ns.MirrorStructure()
    local out = { frames = 0 }
    for frame in pairs(ns.frames) do
        out.frames = out.frames + 1
        if not out.name and frame:IsVisible() then
            out.name = frame:GetName() or "?"
            out.keys = {}
            for k, v in pairs(frame) do
                local key = tostring(k):lower()
                if key:find("buff") or key:find("aura") or key:find("dispel") then
                    out.keys[#out.keys + 1] = tostring(k) .. "=" .. type(v)
                end
            end
            table.sort(out.keys)
            local b1 = type(frame.buffFrames) == "table" and frame.buffFrames[1]
            if b1 then
                out.buff1 = {}
                for k, v in pairs(b1) do
                    if type(v) == "table" then out.buff1[#out.buff1 + 1] = tostring(k) end
                end
                table.sort(out.buff1)
            end
        end
    end
    return out
end
