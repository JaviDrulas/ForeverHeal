-- Espejo de auras (sonda): en combate GetUnitAuras da "Auras cannot be accessed when secret
-- while tainted by 'ForeverHeal'", pero los marcos de grupo de Blizzard SÍ enseñan los
-- auras (su código no está "contaminado"). Idea: no preguntar al juego por los auras, sino
-- copiar lo que Blizzard ya ha pintado en sus iconos (buffFrames/debuffFrames de cada marco):
-- el icono (aunque venga secreto, se puede pasar a SetTexture) y si se ve o no.
-- Se pinta debajo de la tira de /fh auras, una fila "Blizz" por unidad.
-- Ronda 3: en Forever el marco de grupo NO tiene buffFrames/debuffFrames (sistema nuevo de
-- auras), así que los iconos se buscan recorriendo sus hijos: un "icono de aura" es un hijo
-- (hasta 3 niveles) con una textura en .icon/.Icon y un Cooldown dentro, o lo que haya en
-- listas con nombre de aura. Además se guarda el árbol de hijos para leerlo con read-probe.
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

local function IsObj(v, kind)
    return type(v) == "table" and type(v.IsObjectType) == "function" and v:IsObjectType(kind)
end

-- Clave con la que el padre guarda a un hijo (parentKey), si la hay.
-- pcall: si algún valor del padre fuera secreto, compararlo daría error.
local function KeyIn(parent, child)
    local ok, key = pcall(function()
        for k, v in pairs(parent) do
            if type(v) == "table" and v == child and type(k) == "string" then return k end
        end
    end)
    return ok and key or nil
end

-- ¿Parece un icono de aura? Textura en .icon/.Icon/.Texture y algún Cooldown dentro.
local function AuraIconOf(f)
    local tex = f.icon or f.Icon or f.Texture
    if not IsObj(tex, "Texture") then return end
    local cd = f.cooldown or f.Cooldown
    if IsObj(cd, "Cooldown") then return tex end
    for _, c in ipairs({ f:GetChildren() }) do
        if IsObj(c, "Cooldown") then return tex end
    end
end

-- Recorre los hijos (hasta 3 niveles) y devuelve { {frame, icon}... } en orden de aparición.
local function FindAuraIcons(frame)
    local found = {}
    local function walk(f, depth)
        if depth > 3 then return end
        for _, c in ipairs({ f:GetChildren() }) do
            local tex = AuraIconOf(c)
            if tex then found[#found + 1] = { frame = c, icon = tex, key = KeyIn(f, c) }
            else walk(c, depth + 1) end
        end
    end
    walk(frame, 1)
    return found
end

-- Copia los iconos encontrados en los hijos a una fila nuestra (buffs y debuffs juntos).
local function CopyFound(found, mine)
    for _, b in ipairs(mine) do b:Hide() end
    if live then live.mirrorFound = math.max(live.mirrorFound or 0, #found) end
    local i = 0
    for _, it in ipairs(found) do
        local okS, shown = pcall(it.frame.IsShown, it.frame)
        Count("hijo: IsShown", okS, shown)
        local secretShown = okS and IsSecret(shown)
        if okS and (secretShown or shown) then
            i = i + 1
            local b = mine[i]
            if not b then break end
            local okG, tex = pcall(it.icon.GetTexture, it.icon)
            Count("hijo: icon:GetTexture", okG, tex)
            if okG then
                if IsSecret(tex) then Count("hijo: textura secreta (se pasa igual)", true) end
                local okT, errT = pcall(b.tex.SetTexture, b.tex, tex)
                Count("hijo: SetTexture(copia)", okT, errT)
                if secretShown then
                    local okV, errV = pcall(b.SetShown, b, shown)
                    Count("hijo: SetShown(secreto)", okV, errV)
                else
                    b:Show()
                end
            end
        end
    end
    if InCombatLockdown() and i > 0 then live.mirrorCombatCopies = (live.mirrorCombatCopies or 0) + 1 end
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
            if type(frame.buffFrames) == "table" then
                CopyIcons(frame.buffFrames, row.buffs, "buff")
                CopyIcons(frame.debuffFrames, row.debuffs, "debuff")
            else
                local all = {}
                for _, b in ipairs(row.buffs) do all[#all + 1] = b end
                for _, b in ipairs(row.debuffs) do all[#all + 1] = b end
                CopyFound(FindAuraIcons(frame), all)
            end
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
            out.tree = ns.DumpTree(frame)
            out.found = {}
            for _, it in ipairs(FindAuraIcons(frame)) do
                out.found[#out.found + 1] = (it.frame:GetName() or it.key or "?") .. " (" .. it.frame:GetObjectType() .. ")"
            end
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

-- Árbol de hijos y regiones de un marco (3 niveles), una línea por objeto:
-- "nivel tipo nombre|clave visible? tamaño [textura: tipo/secreta] [atlas]".
function ns.DumpTree(root)
    local lines = {}
    local function describeTexture(t)
        local ok, tex = pcall(t.GetTexture, t)
        local txt = not ok and "err" or (IsSecret(tex) and "secreta") or tostring(tex)
        local okA, atlas = pcall(t.GetAtlas, t)
        if okA and atlas and not IsSecret(atlas) then txt = txt .. " atlas=" .. tostring(atlas) end
        return txt
    end
    local function line(depth, obj, parent)
        local okS, shown = pcall(obj.IsShown, obj)
        local vis = not okS and "?" or (IsSecret(shown) and "secreto") or tostring(shown)
        local okW, w, h = pcall(function() return obj:GetSize() end)
        local size = (okW and not IsSecret(w) and not IsSecret(h)) and string.format("%dx%d", w or 0, h or 0) or "?"
        local name = obj:GetName() or KeyIn(parent, obj) or "-"
        local s = string.rep(">", depth) .. " " .. obj:GetObjectType() .. " " .. name .. " vis=" .. vis .. " " .. size
        if obj:IsObjectType("Texture") then s = s .. " tex=" .. describeTexture(obj) end
        lines[#lines + 1] = s
    end
    local function walk(f, depth)
        if depth > 3 or #lines > 250 then return end
        for _, r in ipairs({ f:GetRegions() }) do line(depth, r, f) end
        for _, c in ipairs({ f:GetChildren() }) do
            line(depth, c, f)
            walk(c, depth + 1)
        end
    end
    walk(root, 1)
    return lines
end
