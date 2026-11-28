-- Sonda de la rueda v5: marcos PROPIOS con zona de clic que crece. Solo con /fh wheeltest, dura
-- hasta /reload. Todo se apunta en ForeverHealDB.wheelProbe (lo lee tools/read-probe.mjs).
--
-- Lo que ya sabemos (sondas v1-v4, Javi 2026-11-28):
--   - El soltar solo llega si sueltas encima del MISMO marco donde pulsaste.
--   - v3: las porciones (botones seguros propios) lanzan el rango por ID sobre la unidad del marco.
--   - v4: gesto corto dentro de un marco de Blizzard = porción de esa dirección; funciona, pero con
--     marcos pequeños es difícil no salirse. OnEnter de las porciones llega con el botón pulsado.
--   - No hay GetTime en el código restringido; RegisterAutoHide sí.
-- v5 prueba la salida con marcos propios: al pulsar, el botón invisible que recibe el clic se
-- agranda hasta cubrir la rueda (el dibujo del marco no se mueve). Así el soltar siempre cae
-- "encima del mismo marco", tenga el tamaño que tenga. Al cerrarse la rueda vuelve a su sitio.
-- Los marcos de Blizzard siguen con el comportamiento de v4, para comparar.
local _, ns = ...
local L = ns.L

local SIZE = 300        -- zona de la rueda; el autoocultar mira si el ratón sigue dentro de ella
local DEADZONE = 6      -- píxeles: soltar más cerca del sitio donde pulsaste = clic normal
local AUTOHIDE = 1.5    -- segundos con el ratón fuera de la rueda para que se cierre sola
local OWN_W, OWN_H = 70, 18   -- marcos propios de prueba: pequeños a propósito (como los de Javi)
local OWN_UNITS = { "player", "party1" }

-- Porciones de prueba (sacerdote): hechizo por ID, para probar rangos concretos.
local SLICES = {
    { key = "up",    spell = 2050, rank = 1, x = 0,    y = 80 },  -- Curación inferior R1
    { key = "down",  spell = 2052, rank = 2, x = 0,    y = -80 }, -- Curación inferior R2
    { key = "right", spell = 139,  rank = 1, x = 100,  y = 0 },   -- Renovar R1
    { key = "left",  spell = 17,   rank = 1, x = -100, y = 0 },   -- Palabra de poder: escudo R1
}

local header, wheel

-- Código restringido sobre el marco de Blizzard (seguro en combate). `self` = marco de Blizzard,
-- `owner` = nuestra cabecera. Solo hay lo que deja Blizzard: nada de math, print ni GetTime.
local FRAME_CLICK = [[
    local wheel = owner:GetFrameRef("wheel")
    if down then
        local x, y = self:GetMousePosition()
        local unit = self:GetAttribute("unit")
        owner:CallMethod("Log", "down", button, unit, self:GetWidth(), self:GetHeight())
        if not x or not unit then return false end
        for i = 1, NSLICES do
            owner:GetFrameRef("slice" .. i):SetAttribute("unit", unit)
        end
        wheel:ClearAllPoints()
        wheel:SetPoint("CENTER", self, "BOTTOMLEFT", x * self:GetWidth(), y * self:GetHeight())
        wheel:Show()
        wheel:RegisterAutoHide(AUTOHIDE)
        return false
    end
    -- Soltar: el centro de la rueda es donde pulsaste, así que su posición dice cuánto y hacia
    -- dónde se movió el ratón.
    local wx, wy = wheel:GetMousePosition()
    if not wx or not wheel:IsShown() then return false end
    local dx, dy = (wx - 0.5) * wheel:GetWidth(), (wy - 0.5) * wheel:GetHeight()
    wheel:Hide()
    if dx * dx + dy * dy < DEADZONE * DEADZONE then
        owner:CallMethod("Log", "quick", button, dx, dy)
        return
    end
    local ax, ay = dx < 0 and -dx or dx, dy < 0 and -dy or dy
    local dir
    if ax > ay then dir = dx > 0 and "right" or "left" else dir = dy > 0 and "up" or "down" end
    owner:CallMethod("Log", "flick", button, dir, dx, dy)
    return "fh" .. dir
]]

-- Código restringido sobre los marcos propios. Igual que el de Blizzard, pero al pulsar el botón
-- se centra en la rueda y crece hasta BIG x BIG; la rueda se ancla a la cabecera (esquina de la
-- pantalla) para no depender del botón que se mueve.
local OWN_CLICK = [[
    local wheel = owner:GetFrameRef("wheel")
    if down then
        local mx, my = self:GetMousePosition()
        local unit = self:GetAttribute("unit")
        local l, b, w, h = self:GetRect()
        owner:CallMethod("Log", "owndown", button, unit, w, h)
        if not mx or not l then return false end
        for i = 1, NSLICES do
            owner:GetFrameRef("slice" .. i):SetAttribute("unit", unit)
        end
        wheel:ClearAllPoints()
        wheel:SetPoint("CENTER", owner, "BOTTOMLEFT", l + mx * w, b + my * h)
        wheel:Show()
        wheel:RegisterAutoHide(AUTOHIDE)
        self:ClearAllPoints()
        self:SetPoint("CENTER", wheel, "CENTER", 0, 0)
        self:SetWidth(BIG)
        self:SetHeight(BIG)
        self:SetAttribute("fh-big", 1)
        return false
    end
    local wx, wy = wheel:GetMousePosition()
    if not wx or not wheel:IsShown() then
        wheel:Hide()
        owner:CallMethod("Log", "ownlost", button)
        return false
    end
    local dx, dy = (wx - 0.5) * wheel:GetWidth(), (wy - 0.5) * wheel:GetHeight()
    wheel:Hide()
    if dx * dx + dy * dy < DEADZONE * DEADZONE then
        owner:CallMethod("Log", "ownquick", button, dx, dy)
        return
    end
    local ax, ay = dx < 0 and -dx or dx, dy < 0 and -dy or dy
    local dir
    if ax > ay then dir = dx > 0 and "right" or "left" else dir = dy > 0 and "up" or "down" end
    owner:CallMethod("Log", "ownflick", button, dir, dx, dy)
    return "fh" .. dir
]]

-- Al ocultarse la rueda (soltar, autoocultar o clic en porción), los marcos propios vuelven a su
-- tamaño y sitio (guardados en atributos al crearlos).
local WHEEL_HIDE = [[
    for i = 1, NOWN do
        local b = owner:GetFrameRef("own" .. i)
        if b:GetAttribute("fh-big") then
            b:SetAttribute("fh-big", nil)
            b:ClearAllPoints()
            b:SetPoint("CENTER", owner, "BOTTOMLEFT", b:GetAttribute("fh-hx"), b:GetAttribute("fh-hy"))
            b:SetWidth(OWN_W)
            b:SetHeight(OWN_H)
        end
    end
]]

-- Código restringido sobre cada porción: apunta y, tras lanzar, cierra la rueda.
local SLICE_PRE = [[
    owner:CallMethod("Log", "slice", button, self:GetAttribute("fh-key"), self:GetAttribute("unit"))
    return nil, "close"
]]
local SLICE_POST = [[
    owner:GetFrameRef("wheel"):Hide()
]]

local FRAME_CODE = FRAME_CLICK
    :gsub("NSLICES", tostring(#SLICES))
    :gsub("DEADZONE", tostring(DEADZONE))
    :gsub("AUTOHIDE", tostring(AUTOHIDE))
local OWN_CODE = OWN_CLICK
    :gsub("NSLICES", tostring(#SLICES))
    :gsub("DEADZONE", tostring(DEADZONE))
    :gsub("AUTOHIDE", tostring(AUTOHIDE))
    :gsub("BIG", tostring(SIZE))
local HIDE_CODE = WHEEL_HIDE
    :gsub("NOWN", tostring(#OWN_UNITS))
    :gsub("OWN_W", tostring(OWN_W))
    :gsub("OWN_H", tostring(OWN_H))

local function Log(_, event, button, a, b, c)
    local entry = {
        time = date("%H:%M:%S"), combat = InCombatLockdown() and true or false,
        event = event, button = tostring(button),
        a = a ~= nil and tostring(a) or nil, b = b ~= nil and tostring(b) or nil,
        c = c ~= nil and tostring(c) or nil,
    }
    local log = ns.db.wheelProbe.log
    log[#log + 1] = entry
    ns.Print("rueda: %s %s %s %s %s", event, entry.button, entry.a or "", entry.b or "", entry.c or "")
end

-- Barras de vida de los marcos propios. La vida es secreta: solo se pasa a la barra (API-FOREVER).
local bars = {}
local function UpdateBar(unit)
    local bar = bars[unit]
    if not bar then return end
    if not UnitExists(unit) then bar:SetMinMaxValues(0, 1) bar:SetValue(0) return end
    bar:SetMinMaxValues(0, UnitHealthMax(unit))
    bar:SetValue(UnitHealth(unit))
end

-- Lo que pasa después, visto desde fuera: qué hechizo salió de verdad y si el juego bloqueó algo.
local function OnEvent(_, event, ...)
    if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then UpdateBar((...)) return end
    if event == "GROUP_ROSTER_UPDATE" then
        for unit in pairs(bars) do UpdateBar(unit) end
        return
    end
    if event == "UNIT_SPELLCAST_SUCCEEDED" or event == "UNIT_SPELLCAST_FAILED" then
        local unit, _, spellID = ...
        if unit ~= "player" then return end
        Log(nil, event == "UNIT_SPELLCAST_SUCCEEDED" and "cast" or "castfail", "-", spellID,
            ns.SpellName(spellID))
    else
        local addon, func = ...
        Log(nil, event, "-", addon, func)
    end
end

local function Fill(tex, r, g, b, a)
    tex:SetAllPoints()
    tex:SetColorTexture(r, g, b, a)
end

-- Dirección (up/down/left/right) del ratón respecto al centro de la rueda, o nil si está cerca.
-- Ojo: GetMousePosition solo existe en el código restringido (en código normal es nil y petaba en
-- cada fotograma, error de la v5); aquí se usa el cursor en píxeles de pantalla pasado a la escala
-- de la rueda, contra su centro.
local function PointedSlice()
    local cx, cy = GetCursorPosition()
    local wx, wy = wheel:GetCenter()
    if not cx or not wx then return nil end
    local scale = wheel:GetEffectiveScale()
    local dx, dy = cx / scale - wx, cy / scale - wy
    if dx * dx + dy * dy < DEADZONE * DEADZONE then return nil end
    local ax, ay = dx < 0 and -dx or dx, dy < 0 and -dy or dy
    if ax > ay then return dx > 0 and "right" or "left" end
    return dy > 0 and "up" or "down"
end

local function SetVirtualButtons(frame)
    for _, def in ipairs(SLICES) do
        frame:SetAttribute("type-fh" .. def.key, "spell")
        frame:SetAttribute("spell-fh" .. def.key, def.spell)
    end
end

local function BuildSlice(i, def)
    local name = ns.SpellName(def.spell) or tostring(def.spell)
    local slice = CreateFrame("Button", "ForeverHealWheelSlice" .. i, wheel, "SecureActionButtonTemplate")
    slice:SetSize(110, 34)
    slice:SetPoint("CENTER", wheel, "CENTER", def.x, def.y)
    slice:RegisterForClicks("AnyDown")
    slice:SetAttribute("type", "spell")
    slice:SetAttribute("spell", def.spell)
    slice:SetAttribute("fh-key", def.key)
    Fill(slice:CreateTexture(nil, "BACKGROUND"), 0.05, 0.1, 0.2, 0.85)
    local hl = slice:CreateTexture(nil, "HIGHLIGHT")
    Fill(hl, 0.3, 0.6, 1, 0.35)
    slice.sel = slice:CreateTexture(nil, "ARTWORK")
    Fill(slice.sel, 1, 0.8, 0.2, 0.5)
    slice.sel:Hide()
    local fs = slice:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER")
    fs:SetText(L.WHEEL_SLICE:format(name, def.rank))
    slice.key = def.key
    wheel.slices[#wheel.slices + 1] = slice
    header:SetFrameRef("slice" .. i, slice)
    header:WrapScript(slice, "OnClick", SLICE_PRE, SLICE_POST)
end

local function BuildOwn(i, unit)
    local hx = math.floor(UIParent:GetWidth() / 2)
    local hy = math.floor(UIParent:GetHeight() / 2) - 110 - (i - 1) * (OWN_H + 6)
    -- Dibujo: no cuelga del botón, así no se deforma cuando el botón crece.
    local bar = CreateFrame("StatusBar", nil, UIParent)
    bar:SetSize(OWN_W, OWN_H)
    bar:SetPoint("CENTER", header, "BOTTOMLEFT", hx, hy)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.1, 0.8, 0.2)
    Fill(bar:CreateTexture(nil, "BACKGROUND"), 0, 0, 0, 0.6)
    local fs = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER")
    fs:SetText(unit)
    bars[unit] = bar
    UpdateBar(unit)
    -- Botón invisible que recibe el clic, por encima de la rueda.
    local b = CreateFrame("Button", "ForeverHealTestUnit" .. i, UIParent, "SecureUnitButtonTemplate")
    b:SetFrameStrata("DIALOG")
    b:SetFrameLevel(wheel:GetFrameLevel() + 50)
    b:SetSize(OWN_W, OWN_H)
    b:SetPoint("CENTER", header, "BOTTOMLEFT", hx, hy)
    b:SetAttribute("fh-hx", hx)
    b:SetAttribute("fh-hy", hy)
    b:SetAttribute("unit", unit)
    b:SetAttribute("type1", "spell")
    b:SetAttribute("spell1", ns.SpellName(2050) or 2050)
    SetVirtualButtons(b)
    b:RegisterForClicks("AnyDown", "AnyUp")
    header:SetFrameRef("own" .. i, b)
    header:WrapScript(b, "OnClick", OWN_CODE)
end

local function Build()
    -- Cabecera = ancla fija en la esquina de la pantalla; el código restringido posiciona contra ella.
    header = CreateFrame("Frame", "ForeverHealWheelHeader", UIParent, "SecureHandlerBaseTemplate")
    header:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
    header:SetSize(1, 1)
    header.Log = Log
    -- La rueda en sí no coge el ratón: el centro queda libre para que el soltar llegue al marco.
    wheel = CreateFrame("Frame", "ForeverHealWheel", UIParent, "SecureHandlerBaseTemplate")
    wheel:SetSize(SIZE, SIZE)
    wheel:SetFrameStrata("DIALOG")
    wheel:EnableMouse(false)
    local dot = wheel:CreateTexture(nil, "ARTWORK")
    dot:SetSize(6, 6)
    dot:SetPoint("CENTER")
    dot:SetColorTexture(1, 1, 1, 0.8)
    wheel:Hide()
    wheel.slices = {}
    header:SetFrameRef("wheel", wheel)
    for i, def in ipairs(SLICES) do BuildSlice(i, def) end
    -- Resalta la porción hacia la que apunta el ratón (solo pinta; quien decide es el código seguro).
    wheel:SetScript("OnUpdate", function()
        local dir = PointedSlice()
        for _, slice in ipairs(wheel.slices) do slice.sel:SetShown(slice.key == dir) end
    end)

    for i, unit in ipairs(OWN_UNITS) do BuildOwn(i, unit) end
    header:WrapScript(wheel, "OnHide", HIDE_CODE)

    local events = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED",
                         "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
                         "UNIT_HEALTH", "UNIT_MAXHEALTH", "GROUP_ROSTER_UPDATE" }) do
        events:RegisterEvent(e)
    end
    events:SetScript("OnEvent", OnEvent)
end

local function Wrap(frame)
    -- Botones virtuales del gesto corto: mismos hechizos que las porciones, sobre la unidad del marco.
    SetVirtualButtons(frame)
    frame:RegisterForClicks("AnyDown", "AnyUp")
    header:WrapScript(frame, "OnClick", FRAME_CODE)
end

function ns.StartWheelProbe()
    if InCombatLockdown() then ns.Print(L.WHEEL_COMBAT) return end
    if header then ns.Print(L.WHEEL_ALREADY) return end
    ns.db.wheelProbe = {
        version = 5,
        started = date("%Y-%m-%d %H:%M:%S"),
        keyDownCVar = tostring(GetCVar and GetCVar("ActionButtonUseKeyDown")),
        log = {},
    }
    Build()
    local n = 0
    for frame in pairs(ns.frames) do
        local ok, err = pcall(Wrap, frame)
        if ok then n = n + 1 else ns.db.wheelProbe.wrapError = tostring(err) end
    end
    ns.db.wheelProbe.wrapped = n
    ns.Print(L.WHEEL_ON, n, ns.db.wheelProbe.keyDownCVar)
    if ns.db.wheelProbe.wrapError then ns.Print("error: %s", ns.db.wheelProbe.wrapError) end
end
