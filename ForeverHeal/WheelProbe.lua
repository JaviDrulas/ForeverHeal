-- Sonda de la rueda (PLAN §10, paso 1). Solo se activa con /fh wheeltest y dura hasta /reload.
-- Responde a: ¿llega el clic al pulsar Y al soltar?, ¿llega el soltar fuera del marco?,
-- ¿el código restringido sabe dónde está el ratón?, ¿lanza un hechizo al soltar?, ¿en combate?
-- Todo lo que pasa se apunta en ForeverHealDB.wheelProbe (lo lee tools/read-probe.mjs).
local _, ns = ...
local L = ns.L

local SIZE = 260        -- la rueda es grande: el ratón tiene que estar "dentro" para medirlo
local DEADZONE = 15     -- píxeles: soltar más cerca del centro = clic normal
local REACH = 150       -- píxeles que crece la zona sensible del marco con la rueda abierta

local header, wheel

-- Se ejecuta en el código restringido de Blizzard (seguro en combate). `self` es el marco de
-- Blizzard, `owner` nuestra cabecera. No hay math ni print aquí: solo lo que deja Blizzard.
local PRE_CLICK = [[
    local wheel = owner:GetFrameRef("wheel")
    if down then
        local x, y = self:GetMousePosition()
        owner:CallMethod("Log", "down", button, x, y)
        if x then
            wheel:ClearAllPoints()
            wheel:SetPoint("CENTER", self, "BOTTOMLEFT", x * self:GetWidth(), y * self:GetHeight())
            wheel:Show()
        end
        -- Prueba 1 (v2): el juego solo cuenta el soltar si es sobre el mismo marco. Mientras la
        -- rueda está abierta agrandamos la zona sensible invisible del marco (no cambia cómo se
        -- ve) y lo subimos por encima de sus vecinos, para que soltar en la rueda cuente.
        local hit = self.SetHitRectInsets and "yes" or "no"
        local lvl = self.SetFrameLevel and self.GetFrameLevel and "yes" or "no"
        owner:CallMethod("Log", "can", button, hit, lvl)
        if hit == "yes" then self:SetHitRectInsets(-REACH, -REACH, -REACH, -REACH) end
        if lvl == "yes" then
            self:SetAttribute("fh-level", self:GetFrameLevel())
            self:SetFrameLevel(self:GetFrameLevel() + 50)
        end
        return false
    end
    local wx, wy = wheel:GetMousePosition()
    local over = self:IsUnderMouse() and "over" or "outside"
    wheel:Hide()
    if self.SetHitRectInsets then self:SetHitRectInsets(0, 0, 0, 0) end
    local level = self:GetAttribute("fh-level")
    if level and self.SetFrameLevel then self:SetFrameLevel(level) end
    owner:CallMethod("Log", "up", button, wx, wy, over)
    if not wx then return false end
    local dx, dy = (wx - 0.5) * wheel:GetWidth(), (wy - 0.5) * wheel:GetHeight()
    if dx * dx + dy * dy < DEADZONE * DEADZONE then
        owner:CallMethod("Log", "center", button)
        return
    end
    local ax, ay = dx < 0 and -dx or dx, dy < 0 and -dy or dy
    local slice
    if ax > ay then slice = dx > 0 and "right" or "left" else slice = dy > 0 and "up" or "down" end
    owner:CallMethod("Log", "slice", button, slice)
    if slice == "up" or slice == "right" then return "fh" .. slice end
    return false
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

local function Label(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("CENTER", parent, "CENTER", x, y)
    fs:SetText(text)
end

local function Build()
    header = CreateFrame("Frame", "ForeverHealWheelHeader", UIParent, "SecureHandlerBaseTemplate")
    header.Log = Log
    wheel = CreateFrame("Frame", "ForeverHealWheel", UIParent, "SecureHandlerBaseTemplate")
    wheel:SetSize(SIZE, SIZE)
    wheel:SetFrameStrata("DIALOG")
    wheel:EnableMouse(false)
    local bg = wheel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.35)
    Label(wheel, L.WHEEL_UP, 0, 90)
    Label(wheel, L.WHEEL_RIGHT, 80, 0)
    Label(wheel, L.WHEEL_DOWN, 0, -90)
    Label(wheel, L.WHEEL_LEFT, -80, 0)
    Label(wheel, "·", 0, 0)
    wheel:Hide()
    header:SetFrameRef("wheel", wheel)
end

local function Wrap(frame)
    -- Botones virtuales: arriba = Curación inferior rango 1 (por ID), derecha = Renovar (por nombre).
    frame:SetAttribute("type-fhup", "spell")
    frame:SetAttribute("spell-fhup", 2050)
    frame:SetAttribute("type-fhright", "spell")
    frame:SetAttribute("spell-fhright", ns.SpellName(139) or 139)
    frame:RegisterForClicks("AnyDown", "AnyUp")
    header:WrapScript(frame, "OnClick", (PRE_CLICK:gsub("DEADZONE", tostring(DEADZONE)):gsub("REACH", tostring(REACH))))
    -- Prueba 2 (v2): ¿se puede envolver OnMouseUp? Llega aunque sueltes fuera del marco.
    local ok = pcall(header.WrapScript, header, frame, "OnMouseUp",
        [=[ owner:CallMethod("Log", "mouseup", button, self:IsUnderMouse() and "over" or "outside") ]=])
    ns.db.wheelProbe.mouseUpWrap = ok
end

function ns.StartWheelProbe()
    if InCombatLockdown() then ns.Print(L.WHEEL_COMBAT) return end
    if header then ns.Print(L.WHEEL_ALREADY) return end
    ns.db.wheelProbe = {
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
