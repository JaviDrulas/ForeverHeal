-- Sonda de la rueda v4: gesto corto + dos clics. Solo con /fh wheeltest, dura hasta /reload.
-- v3 (Javi, 2026-11-28): las porciones lanzan el rango por ID sobre la unidad del marco; no hay
-- GetTime en el código restringido; RegisterAutoHide sí. v4 añade el "mantener y soltar":
--   - Pulsar sobre un marco de Blizzard abre la rueda donde pulsaste.
--   - Soltar sin mover = cura de siempre.
--   - Mover unos píxeles SIN salir del marco y soltar = la porción de esa dirección (el soltar solo
--     llega si es encima del mismo marco, así que el gesto tiene que ser corto).
--   - Salir del marco antes de soltar = la rueda se queda abierta; clic en la porción (como v3).
-- Además apunta si OnEnter de las porciones llega con el botón pulsado (para resaltarlas).
-- Todo se apunta en ForeverHealDB.wheelProbe (lo lee tools/read-probe.mjs).
local _, ns = ...
local L = ns.L

local SIZE = 300        -- zona de la rueda; el autoocultar mira si el ratón sigue dentro de ella
local DEADZONE = 6      -- píxeles: soltar más cerca del sitio donde pulsaste = clic normal
local AUTOHIDE = 1.5    -- segundos con el ratón fuera de la rueda para que se cierre sola

-- Porciones de prueba (sacerdote): hechizo por ID, para probar rangos concretos.
local SLICES = {
    { key = "up",    spell = 2050, rank = 1, x = 0,    y = 80 },  -- Curación inferior R1
    { key = "down",  spell = 2052, rank = 2, x = 0,    y = -80 }, -- Curación inferior R2
    { key = "right", spell = 139,  rank = 1, x = 100,  y = 0 },   -- Renovar R1
    { key = "left",  spell = 17,   rank = 1, x = -100, y = 0 },   -- Palabra de poder: escudo R1
}

local header, wheel

-- Código restringido sobre el marco de Blizzard (seguro en combate). `self` = marco de Blizzard,
-- `owner` = nuestra cabecera. Solo hay lo que deja Blizzard: nada de math, print ni GetTime (v3).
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
    -- Soltar: solo llega si sueltas encima del mismo marco (sonda v1). El centro de la rueda es
    -- donde pulsaste, así que su posición dice cuánto y hacia dónde se movió el ratón.
    local wx, wy = wheel:GetMousePosition()
    if not wx or not wheel:IsShown() then return false end
    local dx, dy = (wx - 0.5) * wheel:GetWidth(), (wy - 0.5) * wheel:GetHeight()
    wheel:Hide()
    if dx * dx + dy * dy < DEADZONE * DEADZONE then
        owner:CallMethod("Log", "quick", button, dx, dy)
        return
    end
    -- v4: gesto corto dentro del marco = esa porción, sin segundo clic (botón virtual fh<dir>).
    local ax, ay = dx < 0 and -dx or dx, dy < 0 and -dy or dy
    local dir
    if ax > ay then dir = dx > 0 and "right" or "left" else dir = dy > 0 and "up" or "down" end
    owner:CallMethod("Log", "flick", button, dir, dx, dy)
    return "fh" .. dir
]]

-- Código restringido sobre cada porción: apunta y, tras lanzar, cierra la rueda.
local SLICE_PRE = [[
    owner:CallMethod("Log", "slice", button, self:GetAttribute("fh-key"), self:GetAttribute("unit"))
    return nil, "close"
]]
local SLICE_ENTER = [[
    owner:CallMethod("Log", "enter", "-", self:GetAttribute("fh-key"))
]]
local SLICE_POST = [[
    owner:GetFrameRef("wheel"):Hide()
]]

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

-- Lo que pasa después, visto desde fuera: qué hechizo salió de verdad y si el juego bloqueó algo.
local function OnEvent(_, event, ...)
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
    local fs = slice:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER")
    fs:SetText(L.WHEEL_SLICE:format(name, def.rank))
    header:SetFrameRef("slice" .. i, slice)
    header:WrapScript(slice, "OnClick", SLICE_PRE, SLICE_POST)
    header:WrapScript(slice, "OnEnter", SLICE_ENTER)
end

local function Build()
    header = CreateFrame("Frame", "ForeverHealWheelHeader", UIParent, "SecureHandlerBaseTemplate")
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
    header:SetFrameRef("wheel", wheel)
    for i, def in ipairs(SLICES) do BuildSlice(i, def) end

    local events = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED",
                         "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        events:RegisterEvent(e)
    end
    events:SetScript("OnEvent", OnEvent)
end

local FRAME_CODE = FRAME_CLICK
    :gsub("NSLICES", tostring(#SLICES))
    :gsub("DEADZONE", tostring(DEADZONE))
    :gsub("AUTOHIDE", tostring(AUTOHIDE))

local function Wrap(frame)
    -- Botones virtuales del gesto corto: mismos hechizos que las porciones, sobre la unidad del marco.
    for _, def in ipairs(SLICES) do
        frame:SetAttribute("type-fh" .. def.key, "spell")
        frame:SetAttribute("spell-fh" .. def.key, def.spell)
    end
    frame:RegisterForClicks("AnyDown", "AnyUp")
    header:WrapScript(frame, "OnClick", FRAME_CODE)
end

function ns.StartWheelProbe()
    if InCombatLockdown() then ns.Print(L.WHEEL_COMBAT) return end
    if header then ns.Print(L.WHEEL_ALREADY) return end
    ns.db.wheelProbe = {
        version = 4,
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
