-- Marco de prueba "solo" (Javi, 2026-11-30): yendo sin grupo, Blizzard no enseña marcos de grupo y
-- no hay dónde abrir la rueda. Este es un marco propio con tu personaje (unidad "player"), del tamaño
-- de uno de grupo, que solo se ve cuando NO estás en grupo. Se registra como un marco más (ns.frames),
-- así que lleva la misma capa de rueda, teclas y asignaciones de clic que los de Blizzard.
-- Mostrar/ocultar lo hace el propio juego con un "state driver" ([group] hide; show), que vale también
-- en combate. Moverlo: /fh solo mover (sale un asa para arrastrar; fuera de combate).
local _, ns = ...
local L = ns.L

local W, H = 90, 40
local frame, handle

local function Defaults()
    local s = ns.db.solo
    if type(s) ~= "table" then
        s = {}
        ns.db.solo = s
    end
    if s.enabled == nil then s.enabled = true end
    return s
end

local function UpdateHealth()
    if not frame then return end
    -- Sin cuentas con la vida: puede venir "secreta" y la barra la acepta tal cual.
    pcall(function()
        frame.bar:SetMinMaxValues(0, UnitHealthMax("player"))
        frame.bar:SetValue(UnitHealth("player"))
    end)
end

local function UpdateLook()
    if not frame then return end
    frame.name:SetText(UnitName("player") or "")
    local class = ns.PlayerClass()
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then frame.bar:SetStatusBarColor(c.r, c.g, c.b) else frame.bar:SetStatusBarColor(0.2, 0.8, 0.3) end
    -- Con /fh test la etiqueta avisa (marco normal: se puede cambiar también en combate).
    frame.tag:SetText(ns.test and L.TEST_TAG or L.SOLO_TAG)
    if ns.test then frame.tag:SetTextColor(1, 0.5, 0.1) else frame.tag:SetTextColor(0.5, 0.5, 0.5) end
    UpdateHealth()
end

ns.UpdateSoloLook = UpdateLook

local function SavePosition()
    local point, _, rel, x, y = frame:GetPoint(1)
    ns.db.solo.pos = { point, rel, x, y }
end

local function Place()
    frame:ClearAllPoints()
    local p = ns.db.solo.pos
    if type(p) == "table" and p[1] then
        frame:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
    else
        -- Más o menos donde salen los marcos de grupo de Blizzard (izquierda, algo por encima del centro).
        frame:SetPoint("LEFT", UIParent, "LEFT", 30, 120)
    end
end

-- Asa para moverlo (marco normal, encima del de prueba). Solo con /fh solo mover.
local function BuildHandle()
    handle = CreateFrame("Frame", nil, UIParent)
    handle:SetSize(W, 16)
    handle:SetPoint("BOTTOM", frame, "TOP", 0, 2)
    handle:SetFrameStrata("HIGH")
    handle:EnableMouse(true)
    handle.bg = handle:CreateTexture(nil, "BACKGROUND")
    handle.bg:SetAllPoints()
    handle.bg:SetColorTexture(1, 0.82, 0, 0.8)
    handle.text = handle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    handle.text:SetPoint("CENTER")
    handle.text:SetTextColor(0, 0, 0)
    handle.text:SetText(L.SOLO_DRAG)
    handle:SetScript("OnMouseDown", function()
        if InCombatLockdown() then return end
        frame:StartMoving()
    end)
    handle:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        if not InCombatLockdown() then SavePosition() end
    end)
    handle:Hide()
end

-- Crea el marco (una vez, fuera de combate: lo llama PLAYER_LOGIN).
function ns.BuildSoloFrame()
    if frame then return frame end
    Defaults()
    frame = CreateFrame("Button", "ForeverHealSoloFrame", UIParent, "SecureUnitButtonTemplate")
    frame:SetSize(W, H)
    frame:SetFrameStrata("MEDIUM")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:SetAttribute("unit", "player")
    -- Lo mismo que hace el de Blizzard: izq. = seleccionarte, der. = tu menú (si llega hasta aquí).
    frame:SetAttribute("*type1", "target")
    frame:SetAttribute("*type2", "togglemenu")
    frame:RegisterForClicks("LeftButtonDown", "RightButtonUp")

    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetAllPoints()
    frame.bg:SetColorTexture(0, 0, 0, 0.7)
    frame.bar = CreateFrame("StatusBar", nil, frame)
    frame.bar:SetPoint("TOPLEFT", 1, -1)
    frame.bar:SetPoint("BOTTOMRIGHT", -1, 1)
    frame.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    frame.name = frame.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.name:SetPoint("CENTER")
    frame.name:SetWidth(W - 6)
    frame.name:SetWordWrap(false)
    frame.tag = frame.bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.tag:SetPoint("BOTTOMRIGHT", -2, 2)

    Place()
    BuildHandle()

    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_HEALTH", "player")
    ev:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" then UpdateLook() else UpdateHealth() end
    end)

    ns.SetSoloEnabled(ns.db.solo.enabled, true)
    UpdateLook()
    return frame
end

function ns.SoloFrame()
    return frame
end

-- Enciende o apaga el marco de prueba. En combate, se aplica al salir.
function ns.SetSoloEnabled(on, quiet)
    ns.db.solo.enabled = on and true or false
    local done = ns.RunOutOfCombat("solo", function()
        if not frame then return end
        if ns.db.solo.enabled then
            RegisterStateDriver(frame, "visibility", "[group] hide; show")
        else
            UnregisterStateDriver(frame, "visibility")
            frame:Hide()
            if handle then handle:Hide() end
        end
    end)
    if not done and not quiet then ns.Notice(L.QUEUED) end
end

-- Saca o guarda el asa para moverlo (comando y ventana de opciones). Fuera de combate.
-- Solo contesta en el chat al comando; desde la ventana ya lo dice el texto del botón.
function ns.ToggleSoloMove(fromCommand)
    if not handle then return end
    if not ns.db.solo.enabled then ns.SetSoloEnabled(true) end
    if InCombatLockdown() then ns.Notice(L.QUEUED) return end
    handle:SetShown(not handle:IsShown())
    if fromCommand then ns.Print(handle:IsShown() and L.SOLO_MOVE_ON or L.SOLO_MOVE_OFF) end
end

function ns.SoloMoving()
    return handle and handle:IsShown() or false
end

-- Vuelve a su sitio de serie.
function ns.ResetSoloPosition()
    ns.db.solo.pos = nil
    if frame then ns.RunOutOfCombat("soloPlace", Place) end
end

-- /fh solo [on|off|mover|reset]
function ns.SoloCommand(arg)
    arg = (arg or ""):lower()
    if arg == "on" or arg == "off" then
        ns.SetSoloEnabled(arg == "on")
    elseif arg == "mover" or arg == "move" then
        ns.ToggleSoloMove(true)
        return
    elseif arg == "reset" then
        ns.ResetSoloPosition()
    end
    ns.Print(L.SOLO_STATUS, ns.db.solo.enabled and L.ON or L.OFF)
end
