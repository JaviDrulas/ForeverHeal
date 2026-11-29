-- Marco híbrido (decisión de Javi, 2026-11-29): los marcos de grupo siguen siendo los de Blizzard,
-- porque son los ÚNICOS que pueden pintar buffs/debuffs en combate (un addon no puede: ver
-- docs/RELEVO.md, sonda de auras). Aquí solo se les cambia la ropa:
--   - Se ponen invisibles (alfa 0) las partes cuadradas: fondo, resaltados, escudos, maná...
--   - La barra de vida de Blizzard se recorta con una máscara redonda (Media/disc) y se llena de
--     abajo arriba. Así la vida (valor secreto) la sigue moviendo Blizzard y no la tocamos.
--   - Debajo, un disco oscuro; encima, un aro con el color de clase y el nombre en el centro.
-- Los iconos de aura NO se tocan (son objetos prohibidos): caen donde Blizzard los pone.
--
-- Reglas para no "contaminar" (taint) los marcos de Blizzard:
--   - Nunca se escriben campos en sus tablas: todo lo nuestro va en `skins[frame]`.
--   - Lo que toca piezas de Blizzard (alfa, máscara, orientación) solo fuera de combate.
--   - Lo nuestro (aro, nombre) va en un marco normal hijo: eso sí se puede pintar en combate.
local _, ns = ...
local L = ns.L

local MEDIA = "Interface\\AddOns\\ForeverHeal\\Media\\"
local BG_COLOR = { 0, 0, 0, 0.65 }      -- disco de fondo (lo que se ve donde falta vida)
local RING_ALPHA = 0.95
local NAME_MARGIN = 6                     -- px a cada lado del nombre dentro del círculo
local OUTLINE_SCALE = 1.08                -- la línea oscura queda justo por fuera del aro
local OUTLINE_ALPHA = 0.85
local SHADOW_SCALE = 1.35
local SHADOW_ALPHA = 0.55
local GLOSS_ALPHA = 0.30

-- Piezas de Blizzard que se dejan visibles (sufijo del nombre global): icono de rol, texto de
-- estado ("Muerto", "Desconectado"), listo/no listo, icono central (resurrección...) y marca de ping.
local KEEP_REGIONS = { RoleIcon = true, StatusText = true }
-- Hijos (marcos) de Blizzard que se esconden. La barra de vida NO: es la que recortamos.
local HIDE_CHILDREN = { PowerBar = true, TempMaxHealthLoss = true }
-- Previsión de curas y escudos (la "simulación" de cuánto vas a curar): se dejan visibles y se
-- recortan en redondo. Clave en la tabla del marco y sufijo del nombre global (Blizzard usa ambos).
local PREDICT_KEYS = {
    myHealPrediction = "MyHealPrediction", otherHealPrediction = "OtherHealPrediction",
    totalAbsorb = "TotalAbsorb", totalAbsorbOverlay = "TotalAbsorbOverlay",
    myHealAbsorb = "MyHealAbsorb",
}

local skins = {}        -- [marco de Blizzard] = { front, ring, name, bg, mask, fill, hidden, orient, round, predict }

local function Enabled()
    return ns.db and ns.db.skin ~= false
end

local function Suffix(region, frameName)
    local n = region.GetName and region:GetName()
    if type(n) ~= "string" then return nil end
    if frameName and n:sub(1, #frameName) == frameName then return n:sub(#frameName + 1) end
    return n
end

local function HealthBarOf(frame)
    local name = frame:GetName()
    return frame.healthBar or (name and _G[name .. "HealthBar"])
end

-- Solo los marcos "compactos" (estilo banda) tienen la estructura que sabemos vestir. El party
-- clásico (PartyFrame.MemberFrameN) se deja como está.
local function CanSkin(frame)
    local name = frame.GetName and frame:GetName()
    return type(name) == "string" and name:find("^Compact") and HealthBarOf(frame) and true or false
end

---------------------------------------------------------------------------
-- Lo nuestro: color de clase y nombre (se puede llamar en combate)
---------------------------------------------------------------------------
local function UnitOf(frame)
    local u = frame.unit
    if type(u) ~= "string" then u = frame:GetAttribute("unit") end
    return type(u) == "string" and u or nil
end

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function Refresh(frame)
    local s = skins[frame]
    if not s or not s.on then return end
    local unit = UnitOf(frame)
    local r, g, b = 0.6, 0.6, 0.6
    if unit and UnitExists(unit) then
        local ok, _, token = pcall(UnitClass, unit)
        if ok and type(token) == "string" and not IsSecret(token) then
            local c = RAID_CLASS_COLORS[token]
            if c then r, g, b = c.r, c.g, c.b end
        end
        -- El nombre puede llegar secreto: SetText lo pinta igual (no lo leemos).
        local okN, name = pcall(UnitName, unit)
        if okN then pcall(s.name.SetText, s.name, name) end
    else
        s.name:SetText("")
    end
    s.ring:SetVertexColor(r, g, b, RING_ALPHA)
end

---------------------------------------------------------------------------
-- Vestir / desvestir (solo fuera de combate)
---------------------------------------------------------------------------
-- Piezas de previsión de curas que tiene este marco: [pieza] = true.
local function PredictionParts(frame)
    local parts = {}
    local name = frame:GetName()
    for key, suf in pairs(PREDICT_KEYS) do
        local p = frame[key] or (name and _G[name .. suf])
        if type(p) == "table" and p.SetAlpha and not (p.IsForbidden and p:IsForbidden()) then
            parts[p] = true
        end
    end
    return parts
end

local function HideBlizzardParts(frame, s)
    local frameName = frame:GetName()
    s.predict = PredictionParts(frame)
    -- Si alguna se escondió antes (versión anterior del addon), se vuelve a enseñar.
    for p in pairs(s.predict) do
        if s.hidden[p] ~= nil then
            p:SetAlpha(s.hidden[p])
            s.hidden[p] = nil
        end
    end
    for _, region in ipairs({ frame:GetRegions() }) do
        local suf = Suffix(region, frameName)
        if not (suf and KEEP_REGIONS[suf]) and not s.predict[region] and s.hidden[region] == nil then
            s.hidden[region] = region:GetAlpha()
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        local suf = Suffix(child, frameName)
        if suf and HIDE_CHILDREN[suf] and s.hidden[child] == nil then
            s.hidden[child] = child:GetAlpha()
        end
    end
    for region in pairs(s.hidden) do region:SetAlpha(0) end
end

-- Barra de vida CUADRADA y centrada (Javi, 2026-11-30): si la barra es un rectángulo ancho, el
-- círculo solo enseña su centro y con 25 % de vida parece vacío y con 75 % lleno. Cuadrada, el
-- círculo enseña la barra entera y la vida y la previsión de curas cuadran con las reales.
-- Se guardan los anclajes de Blizzard para devolverlos con /fh skin off. Blizzard la vuelve a
-- anclar al reconfigurar el marco (DefaultCompactUnitFrameSetup): entonces se capturan de nuevo.
local BAR_INSET = 1                       -- px que Blizzard deja entre el borde del marco y la barra

local function IsOurAnchor(bar, frame)
    if bar:GetNumPoints() ~= 1 then return false end
    local p, rel, rp = bar:GetPoint(1)
    return p == "CENTER" and rel == frame and rp == "CENTER"
end

local function SquareBar(frame, s)
    local bar = HealthBarOf(frame)
    local fw, fh = frame:GetWidth(), frame:GetHeight()
    if not fw or not fh or fw <= 0 or fh <= 0 then return nil end
    if not IsOurAnchor(bar, frame) then
        s.points = {}
        for i = 1, bar:GetNumPoints() do s.points[i] = { bar:GetPoint(i) } end
    end
    local d = math.max(math.min(fw, fh) - 2 * BAR_INSET, 4)
    bar:ClearAllPoints()
    bar:SetPoint("CENTER", frame, "CENTER")
    bar:SetSize(d, d)
    return d
end

local function UnsquareBar(frame, s)
    if not s.points then return end
    local bar = HealthBarOf(frame)
    bar:ClearAllPoints()
    for _, pt in ipairs(s.points) do bar:SetPoint(unpack(pt)) end
    s.points = nil
end

-- Tamaño y orientación: el círculo es tan grande como el lado corto del marco. La vida se llena de
-- abajo arriba si el marco es más ancho que alto; si hay previsión de curas como texturas sueltas,
-- de izquierda a derecha (Blizzard la pone a la derecha de la vida).
local function Layout(frame, s)
    local bar = HealthBarOf(frame)
    local d = SquareBar(frame, s)
    if not d then return end
    local w, h = frame:GetWidth(), frame:GetHeight()
    -- Blizzard coloca la previsión de curas en horizontal, a la derecha de la vida: si este marco
    -- la tiene como texturas sueltas, la vida se llena de izquierda a derecha para que cuadre.
    local predictTex = false
    for p in pairs(s.predict or {}) do
        if p:IsObjectType("Texture") then predictTex = true end
    end
    local vertical = h <= w and not predictTex
    bar:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
    for p in pairs(s.predict or {}) do
        if p:IsObjectType("StatusBar") then p:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL") end
    end
    s.mask:SetSize(d, d)
    s.bg:SetSize(d, d)
    s.ring:SetSize(d, d)
    s.outline:SetSize(d * OUTLINE_SCALE, d * OUTLINE_SCALE)
    s.gloss:SetSize(d, d)
    s.shadow:SetSize(d * SHADOW_SCALE, d * SHADOW_SCALE)
    s.name:SetWidth(math.max(d - 2 * NAME_MARGIN, 10))
    for _, m in pairs(s.round.masks) do m:SetSize(d, d) end
    s.d = d
end

-- Aviso de perjuicio disipable (`DispelOverlay`, el recuadro de color: azul = magia, morado =
-- maldición...). No se esconde (es información útil): se recorta en redondo con la misma forma
-- que la vida (Javi, 2026-11-30). Si es un objeto prohibido, se deja como está.
local function TexturesOf(f, out)
    if f.IsObjectType and f:IsObjectType("Texture") then
        out[#out + 1] = f
        return out
    end
    if not f.GetRegions then return out end
    for _, r in ipairs({ f:GetRegions() }) do
        if r:IsObjectType("Texture") then out[#out + 1] = r end
    end
    for _, child in ipairs({ f:GetChildren() }) do TexturesOf(child, out) end
    return out
end

-- Recorta en redondo todas las texturas de `part` (aviso de disipar, previsión de curas).
local function RoundPart(frame, s, part)
    if type(part) ~= "table" or (part.IsForbidden and part:IsForbidden()) then return end
    local bar = HealthBarOf(frame)
    for _, tex in ipairs(TexturesOf(part, {})) do
        if not s.round.masked[tex] and not (tex.IsForbidden and tex:IsForbidden()) then
            -- Una máscara por marco dueño de texturas (las máscaras se crean en el marco de la textura).
            local owner = tex:GetParent()
            local m = s.round.masks[owner]
            if not m then
                m = owner:CreateMaskTexture()
                m:SetTexture(MEDIA .. "disc", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m:SetPoint("CENTER", bar, "CENTER")
                if s.d then m:SetSize(s.d, s.d) end
                s.round.masks[owner] = m
            end
            if pcall(tex.AddMaskTexture, tex, m) then s.round.masked[tex] = m end
        end
    end
end

local function RoundExtras(frame, s)
    RoundPart(frame, s, frame.DispelOverlay)
    for p in pairs(s.predict or {}) do RoundPart(frame, s, p) end
end

local function UnroundExtras(s)
    for tex, m in pairs(s.round.masked) do pcall(tex.RemoveMaskTexture, tex, m) end
    s.round.masked = {}
end

local function AttachMask(frame, s)
    -- Blizzard puede cambiar la textura de relleno al reconfigurar el marco: si es otra, se
    -- vuelve a poner la máscara.
    local fill = HealthBarOf(frame):GetStatusBarTexture()
    if fill == s.fill then return end
    if s.fill then s.fill:RemoveMaskTexture(s.mask) end
    s.fill = fill
    if fill then fill:AddMaskTexture(s.mask) end
end

local function Build(frame)
    local bar = HealthBarOf(frame)
    local s = { hidden = {}, orient = bar:GetOrientation(), round = { masks = {}, masked = {} }, predict = {} }

    -- Máscara y fondo cuelgan de la barra de vida (para quedar justo debajo de su relleno).
    s.mask = bar:CreateMaskTexture()
    s.mask:SetTexture(MEDIA .. "disc", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    s.mask:SetPoint("CENTER", bar, "CENTER")
    s.bg = bar:CreateTexture(nil, "BACKGROUND")
    s.bg:SetTexture(MEDIA .. "disc")
    s.bg:SetVertexColor(BG_COLOR[1], BG_COLOR[2], BG_COLOR[3], BG_COLOR[4])
    s.bg:SetPoint("CENTER", bar, "CENTER")
    -- Sombra suave debajo de todo, un poco desplazada hacia abajo (despega el círculo del suelo).
    s.shadow = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
    s.shadow:SetTexture(MEDIA .. "shadow")
    s.shadow:SetVertexColor(0, 0, 0, SHADOW_ALPHA)
    s.shadow:SetPoint("CENTER", bar, "CENTER", 1, -2)

    -- Aro y nombre: marco normal (no seguro) por encima de la barra. Es hijo del de Blizzard para
    -- que aparezca, desaparezca y se atenúe (fuera de alcance) con él.
    s.front = CreateFrame("Frame", nil, frame)
    s.front:SetAllPoints(frame)
    s.front:SetFrameLevel(bar:GetFrameLevel() + 2)
    -- Aspecto de orbe (Javi, 2026-11-30): línea oscura por fuera del aro (se ve en suelo claro),
    -- aro con relieve (la imagen trae luz arriba y sombra abajo; el color de clase la tiñe) y un
    -- brillo de cristal arriba.
    s.outline = s.front:CreateTexture(nil, "ARTWORK", nil, 0)
    s.outline:SetTexture(MEDIA .. "outline")
    s.outline:SetVertexColor(0, 0, 0, OUTLINE_ALPHA)
    s.outline:SetPoint("CENTER", bar, "CENTER")
    s.ring = s.front:CreateTexture(nil, "ARTWORK", nil, 1)
    s.ring:SetTexture(MEDIA .. "ring")
    s.ring:SetPoint("CENTER", bar, "CENTER")
    s.gloss = s.front:CreateTexture(nil, "ARTWORK", nil, 2)
    s.gloss:SetTexture(MEDIA .. "gloss")
    s.gloss:SetVertexColor(1, 1, 1, GLOSS_ALPHA)
    s.gloss:SetPoint("CENTER", bar, "CENTER")
    s.name = s.front:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s.name:SetPoint("CENTER", bar, "CENTER")
    s.name:SetWordWrap(false)
    -- Contorno negro: se lee igual sobre la vida llena (blanca) que vacía.
    local font, size = s.name:GetFont()
    if font then s.name:SetFont(font, size, "OUTLINE") end
    s.name:SetShadowOffset(1, -1)
    return s
end

local function Dress(frame)
    if not CanSkin(frame) then return end
    local s = skins[frame]
    if not s then
        s = Build(frame)
        skins[frame] = s
        -- Si Javi cambia el tamaño en el Modo edición, se recoloca (fuera de combate).
        frame:HookScript("OnSizeChanged", function()
            if skins[frame] and skins[frame].on then
                ns.RunOutOfCombat("skin" .. tostring(frame), function() ns.SkinFrame(frame) end)
            end
        end)
    end
    s.on = true
    HideBlizzardParts(frame, s)
    AttachMask(frame, s)
    Layout(frame, s)
    RoundExtras(frame, s)
    s.bg:Show()
    s.shadow:Show()
    s.front:Show()
    Refresh(frame)
end

local function Undress(frame)
    local s = skins[frame]
    if not s or not s.on then return end
    s.on = false
    for region, alpha in pairs(s.hidden) do region:SetAlpha(alpha) end
    s.hidden = {}
    if s.fill then s.fill:RemoveMaskTexture(s.mask) end
    s.fill = nil
    UnroundExtras(s)
    UnsquareBar(frame, s)
    HealthBarOf(frame):SetOrientation(s.orient or "HORIZONTAL")
    s.bg:Hide()
    s.shadow:Hide()
    s.front:Hide()
end

-- Diámetro del círculo si el marco va vestido (la rueda lo usa para remarcar el objetivo en redondo).
function ns.SkinDiameter(frame)
    local s = skins[frame]
    return s and s.on and s.d or nil
end

function ns.SkinFrame(frame)
    ns.RunOutOfCombat("skin" .. tostring(frame), function()
        if Enabled() then Dress(frame) else Undress(frame) end
    end)
end

-- Título "Grupo" encima de los marcos de grupo: el Modo edición quita el borde y el fondo, pero
-- el título no (Javi, 2026-11-30). Se esconde con alfa 0 y vuelve con /fh skin off.
local titleAlpha
local function PartyTitle()
    local party = _G.CompactPartyFrame
    return (party and party.title) or _G.CompactPartyFrameTitle
end

local function SkinTitle()
    local title = PartyTitle()
    if not title or not title.SetAlpha then return end
    if Enabled() then
        if titleAlpha == nil then titleAlpha = title:GetAlpha() end
        title:SetAlpha(0)
    elseif titleAlpha ~= nil then
        title:SetAlpha(titleAlpha)
        titleAlpha = nil
    end
end

function ns.SkinAll()
    return ns.RunOutOfCombat("skinAll", function()
        for frame in pairs(ns.frames) do
            if Enabled() then Dress(frame) else Undress(frame) end
        end
        SkinTitle()
    end)
end

---------------------------------------------------------------------------
-- Ganchos: Blizzard redibuja sus marcos a menudo (cambio de unidad, de opciones...). hooksecurefunc
-- solo nos avisa después, sin contaminar su código.
---------------------------------------------------------------------------
local function OnBlizzardUpdate(frame)
    if not skins[frame] or not skins[frame].on then return end
    Refresh(frame)                       -- lo nuestro: vale también en combate
    if not InCombatLockdown() then
        -- Por si Blizzard ha vuelto a enseñar algo o ha cambiado la textura de la vida.
        HideBlizzardParts(frame, skins[frame])
        AttachMask(frame, skins[frame])
        RoundExtras(frame, skins[frame])
    end
end

for _, fn in ipairs({ "CompactUnitFrame_UpdateAll", "CompactUnitFrame_UpdateName" }) do
    if type(_G[fn]) == "function" then hooksecurefunc(fn, OnBlizzardUpdate) end
end
-- Reconfiguración completa del marco (opciones de Blizzard): se vuelve a vestir entero.
if type(_G.DefaultCompactUnitFrameSetup) == "function" then
    hooksecurefunc("DefaultCompactUnitFrameSetup", function(frame)
        if skins[frame] and skins[frame].on then ns.SkinFrame(frame) end
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("UNIT_NAME_UPDATE")
-- Aviso (una vez por sesión): con los marcos de grupo clásicos no hay círculos, solo se visten
-- los de estilo banda. Se lo decimos al jugador en vez de dejarle sin saber por qué no cambia nada.
local tipShown = false
local function CheckClassicParty()
    if tipShown or not Enabled() or InCombatLockdown() then return end
    if IsInGroup() and not IsInRaid() and _G.PartyFrame and _G.PartyFrame:IsShown() then
        tipShown = true
        ns.Print(L.SKIN_TIP_CLASSIC)
    end
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event)
    for frame in pairs(skins) do Refresh(frame) end
    if event ~= "UNIT_NAME_UPDATE" then
        C_Timer.After(2, CheckClassicParty)
        if not InCombatLockdown() then SkinTitle() end
    end
end)

---------------------------------------------------------------------------
-- /fh skin [on|off]
---------------------------------------------------------------------------
function ns.SkinCommand(rest)
    local arg = (rest or ""):lower()
    if arg == "on" or arg == "off" then
        ns.db.skin = (arg == "on")
        if not ns.SkinAll() then ns.Print(L.QUEUED) end
    end
    local n, round = 0, 0
    for _, s in pairs(skins) do
        if s.on then
            n = n + 1
            for _ in pairs(s.predict) do round = round + 1 end
        end
    end
    ns.Print(L.SKIN_STATUS, Enabled() and L.ON or L.OFF, n, round)
end
