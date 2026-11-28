-- La rueda de verdad (PLAN §10): pulsar sobre un marco de grupo abre una rueda en el cursor; al
-- soltar, la DIRECCIÓN elige el hechizo y la DISTANCIA el rango (lo más cerca = lo más fuerte).
-- Clic izq. = curas; Shift+izq. = CDs y limpiezas; Alt+izq. = bufos. Ctrl+izq. = clic normal (M1).
-- Soltar quieto: izq. = la asignación "1" (cura principal); Shift/Alt quietos = nada.
--
-- Cómo (probado en las sondas v3-v5, WheelProbe.lua en el historial de git):
--   - El soltar solo llega si sueltas encima del MISMO botón donde pulsaste. Los marcos de Blizzard
--     son pequeños y no se pueden agrandar sin que se deforme su dibujo, así que encima de cada uno
--     ponemos una CAPA invisible nuestra (botón seguro hijo del marco, mismo tamaño). Al pulsar, la
--     capa se centra en la rueda y crece; al cerrarse la rueda vuelve a cubrir su marco.
--   - Todo lo que decide va en código restringido (WrapScript): solo hay lo que deja Blizzard
--     (sin math, sin GetTime). La unidad la saca el botón de su marco ("useparent-unit").
--   - El dibujo (iconos, resaltado) va en marcos normales anclados a la rueda: solo pintan.
local _, ns = ...
local L = ns.L

local DEADZONE = 8      -- px: soltar más cerca del punto de pulsar = clic quieto
local BAND = 40         -- px por franja de rango
local MARGIN = 24       -- px tras la última franja; más lejos = cancelar
local AUTOHIDE = 1.5    -- s con el ratón fuera de la rueda para que se cierre sola (si no llegó el soltar)
local ICON = 28
local TAN30 = 0.57735   -- tangente de 30 grados: frontera entre sectores (6 sectores de 60)
local NDIR = 6
local PASS_BUTTONS = { "RightButton", "MiddleButton", "Button4", "Button5" }

-- Ruedas: letra que viaja en el botón virtual (fh<letra><dir><franja>).
local WHEELS = { { key = "heal", letter = "h" }, { key = "cd", letter = "c" }, { key = "buff", letter = "b" } }

local bands, outer           -- franjas (configurable, se lee al cargar) y radio de cancelar
local header, wheel, deco    -- cabecera segura, rueda segura (invisible) y dibujo (normal)
local pages = {}             -- [letra] = página de dibujo
local overlays = {}          -- [marco de Blizzard] = capa
local overlayList = {}
local passThrough            -- el cliente deja pasar botones a lo de debajo (SetPassThroughButtons)
local virtual = {}           -- [atributo] = valor (o false = borrar): botones virtuales actuales

---------------------------------------------------------------------------
-- Código restringido
---------------------------------------------------------------------------
-- Sobre cada capa. `self` = capa, `owner` = cabecera. `down` = pulsar, si no = soltar.
local CLICK = [[
    if down then
        local host = owner:GetFrameRef("host" .. self:GetAttribute("fh-i"))
        if host then self:SetAttribute("unit", host:GetAttribute("unit")) end
    end
    if button ~= "LeftButton" then
        if down then return false end
        return
    end
    local wheel = owner:GetFrameRef("wheel")
    if down then
        if wheel:IsShown() then wheel:Hide() end
        local w = "h"
        if IsControlKeyDown() then w = "x"
        elseif IsShiftKeyDown() then w = "c"
        elseif IsAltKeyDown() then w = "b" end
        owner:SetAttribute("fh-w", w)
        owner:CallMethod("Log", "down", w, self:GetAttribute("unit"))
        if not owner:GetAttribute("fh-has-" .. w) then return false end
        local mx, my = self:GetMousePosition()
        local l, b, fw, fh = self:GetRect()
        if not mx or not l then return false end
        wheel:ClearAllPoints()
        wheel:SetPoint("CENTER", owner, "BOTTOMLEFT", l + mx * fw, b + my * fh)
        wheel:Show()
        wheel:RegisterAutoHide(AUTOHIDE)
        self:SetAttribute("fh-lvl", self:GetFrameLevel())
        self:SetAttribute("fh-big", 1)
        self:ClearAllPoints()
        self:SetPoint("CENTER", wheel, "CENTER", 0, 0)
        self:SetWidth(BIG)
        self:SetHeight(BIG)
        self:SetFrameLevel(TOPLEVEL)
        return false
    end
    local w = owner:GetAttribute("fh-w")
    owner:SetAttribute("fh-w", nil)
    if w == "x" then return end
    if not w then return false end
    if not owner:GetAttribute("fh-has-" .. w) then
        if w == "h" then return end
        return false
    end
    if not wheel:IsShown() then return false end
    local wx, wy = wheel:GetMousePosition()
    local dx, dy
    if wx then dx, dy = (wx - 0.5) * wheel:GetWidth(), (wy - 0.5) * wheel:GetHeight() end
    wheel:Hide()
    if not dx then
        owner:CallMethod("Log", "cancel", w)
        return false
    end
    local r2 = dx * dx + dy * dy
    if r2 < DZ2 then
        owner:CallMethod("Log", "quick", w)
        if w == "h" then return end
        return false
    end
    if r2 > OUT2 then
        owner:CallMethod("Log", "cancel", w)
        return false
    end
    local ax = dx < 0 and -dx or dx
    local s
    if ax < dy * TAN30 then s = 1
    elseif ax < -dy * TAN30 then s = 4
    elseif dx > 0 then
        if dy >= 0 then s = 2 else s = 3 end
    else
        if dy >= 0 then s = 6 else s = 5 end
    end
    local k
    BANDCODE
    owner:CallMethod("Log", "pick", w, s, k)
    return "fh" .. w .. s .. k
]]

-- Al ocultarse la rueda (soltar, autoocultar, otro clic), la capa crecida vuelve a cubrir su marco.
local HIDE = [[
    for i = 1, owner:GetAttribute("fh-n") or 0 do
        local b = owner:GetFrameRef("ov" .. i)
        if b and b:GetAttribute("fh-big") then
            local host = owner:GetFrameRef("host" .. i)
            b:SetAttribute("fh-big", nil)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
            b:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
            b:SetFrameLevel(b:GetAttribute("fh-lvl"))
        end
    end
]]

-- Franja según la distancia (comparando cuadrados: no hay raíz). Franja k si r < DEADZONE + k*BAND.
local function BandCode(n)
    if n <= 1 then return "k = 1" end
    local parts = {}
    for k = 1, n - 1 do
        local r = DEADZONE + k * BAND
        parts[#parts + 1] = ("%s r2 < %d then k = %d"):format(k == 1 and "if" or "elseif", r * r, k)
    end
    parts[#parts + 1] = ("else k = %d end"):format(n)
    return table.concat(parts, " ")
end

---------------------------------------------------------------------------
-- Geometría compartida con el dibujo (misma cuenta que el código restringido)
---------------------------------------------------------------------------
local function SlotOffset(s, radius)
    local a = (s - 1) * math.pi / 3     -- 0 = arriba, sentido del reloj
    return math.sin(a) * radius, math.cos(a) * radius
end

-- Devuelve sector y franja, o "dead" (soltar quieto) / "out" (cancelar).
local function Pick(dx, dy)
    local r2 = dx * dx + dy * dy
    if r2 < DEADZONE * DEADZONE then return "dead" end
    if r2 > outer * outer then return "out" end
    local ax = math.abs(dx)
    local s
    if ax < dy * TAN30 then s = 1
    elseif ax < -dy * TAN30 then s = 4
    elseif dx > 0 then s = dy >= 0 and 2 or 3
    else s = dy >= 0 and 6 or 5 end
    local k = math.min(bands, math.floor((math.sqrt(r2) - DEADZONE) / BAND) + 1)
    return s, k
end

---------------------------------------------------------------------------
-- Datos: qué hechizo y rangos van en cada dirección de cada rueda
---------------------------------------------------------------------------
local function SlotsFor(wheelKey)
    local _, class = UnitClass("player")
    local slots = {}
    for _, def in ipairs(ns.Ranks[class] or {}) do
        if def.wheel == wheelKey and def.dir and not slots[def.dir]
            and not (def.replacedBy and ns.IsKnown(def.replacedBy)) then
            local ranks = ns.TopKnownRanks(def, bands)
            if #ranks > 0 then
                -- Un solo rango (o uno conocido): solo dirección, toda la porción es ese hechizo.
                slots[def.dir] = { def = def, ranks = ranks, single = #def.ids == 1 or #ranks == 1 }
            end
        end
    end
    return slots
end

local function SpellIcon(id)
    local tex = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
    return tex or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Cuánto cura un rango, sacado de la descripción del hechizo ("Cura ... de 295 a 341 p." → 318;
-- "... 45 p. durante 15 s" → 45). Solo es un número para orientarse: nunca decide nada.
-- La descripción puede tardar en cargar: si sale vacía no se guarda y se reintenta al pasar.
local amounts = {}

local function Digits(txt)
    return tonumber((txt:gsub("[%.,]", "")))
end

local function HealAmount(id)
    if amounts[id] then return amounts[id] end
    local desc
    if C_Spell and C_Spell.GetSpellDescription then desc = C_Spell.GetSpellDescription(id)
    elseif GetSpellDescription then desc = GetSpellDescription(id) end
    if issecretvalue and issecretvalue(desc) then amounts[id] = false return nil end
    if type(desc) ~= "string" or desc == "" then return nil end
    -- Números con separador de miles (1.234 / 1,234) cuentan como uno.
    local lo, hi = desc:match("(%d[%d%.,]*)%s+%a+%s+(%d[%d%.,]*)")
    local amount
    if lo and hi and Digits(lo) and Digits(hi) and Digits(hi) >= Digits(lo) then
        amount = math.floor((Digits(lo) + Digits(hi)) / 2 + 0.5)
    else
        local n = desc:match("(%d[%d%.,]*)")
        amount = n and Digits(n)
    end
    amounts[id] = amount or false
    return amount
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
local function NewIcon(page)
    local f = CreateFrame("Frame", nil, page)
    f:SetSize(ICON, ICON)
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetPoint("TOPLEFT", -2, 2)
    f.bg:SetPoint("BOTTOMRIGHT", 2, -2)
    f.bg:SetColorTexture(0, 0, 0, 0.75)
    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetAllPoints()
    f.rank = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    f.rank:SetPoint("BOTTOMRIGHT", 2, -2)
    return f
end

local function DrawPage(page, slots)
    page.slots = slots
    page.pool = page.pool or {}
    for _, icon in ipairs(page.pool) do icon:Hide() end
    local used = 0
    for s = 1, NDIR do
        local slot = slots[s]
        if slot then
            slot.icons = {}
            local n = slot.single and 1 or #slot.ranks
            for k = 1, n do
                used = used + 1
                local icon = page.pool[used] or NewIcon(page)
                page.pool[used] = icon
                local radius = slot.single and (DEADZONE + bands * BAND / 2) or (DEADZONE + (k - 0.5) * BAND)
                local x, y = SlotOffset(s, radius)
                icon:ClearAllPoints()
                icon:SetPoint("CENTER", page, "CENTER", x, y)
                icon.tex:SetTexture(SpellIcon(slot.ranks[k].id))
                icon.rank:SetText(slot.single and "" or ("R" .. slot.ranks[k].rank))
                icon:Show()
                slot.icons[k] = icon
            end
        end
    end
end

-- Resalta lo que se lanzaría si sueltas ahora (solo pinta; quien decide es el código seguro).
local function UpdateHighlight()
    local page = deco.page
    if not page then return end
    local cx, cy = GetCursorPosition()
    local wx, wy = wheel:GetCenter()
    if not cx or not wx then return end
    local scale = wheel:GetEffectiveScale()
    local s, k = Pick(cx / scale - wx, cy / scale - wy)
    local slot = type(s) == "number" and page.slots[s]
    if not slot then
        deco.hl:Hide()
        local quick = s == "dead" and deco.letter == "h"
        deco.label:SetText((quick and L.WHEEL_QUICK) or (type(s) == "string" and L.WHEEL_CANCEL) or "")
        return
    end
    local i = slot.single and 1 or math.min(k, #slot.ranks)
    deco.hl:ClearAllPoints()
    deco.hl:SetPoint("TOPLEFT", slot.icons[i], "TOPLEFT", -4, 4)
    deco.hl:SetPoint("BOTTOMRIGHT", slot.icons[i], "BOTTOMRIGHT", 4, -4)
    deco.hl:Show()
    local r = slot.ranks[slot.single and 1 or i]
    local name = ns.SpellName(r.id) or tostring(r.id)
    local text = slot.single and name or L.WHEEL_SLICE:format(name, r.rank)
    local amount = deco.letter == "h" and HealAmount(r.id)
    if amount then text = L.WHEEL_AMOUNT:format(text, amount) end
    deco.label:SetText(text)
end

local function OnWheelShow()
    local w = header:GetAttribute("fh-w")
    deco.page = pages[w]
    deco.letter = w
    for letter, page in pairs(pages) do page:SetShown(letter == w) end
    deco.hl:Hide()
    deco:Show()
end

---------------------------------------------------------------------------
-- Registro (para probar: lo lee tools/read-probe.mjs tras /reload)
---------------------------------------------------------------------------
local LOG_MAX = 300

local function Log(_, event, a, b, c)
    local log = ns.db.wheelLog
    if not log then return end
    log[#log + 1] = {
        time = date("%H:%M:%S"), combat = InCombatLockdown() and true or false, event = event,
        a = a ~= nil and tostring(a) or nil, b = b ~= nil and tostring(b) or nil,
        c = c ~= nil and tostring(c) or nil,
    }
    if #log > LOG_MAX then table.remove(log, 1) end
    if ns.db.wheel.debug then ns.Print("rueda: %s %s %s %s", event, a or "", b or "", c or "") end
end

local function OnEvent(_, event, ...)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, _, spellID = ...
        if unit == "player" then Log(nil, "cast", spellID, ns.SpellName(spellID)) end
    else
        local addon, func = ...
        Log(nil, event, addon, func)
        if addon == "ForeverHeal" then ns.Print(L.WHEEL_BLOCKED, tostring(func)) end
    end
end

---------------------------------------------------------------------------
-- Montaje
---------------------------------------------------------------------------
function ns.BuildWheel()
    if header then return end
    local cfg = ns.db.wheel
    bands = math.max(1, math.min(5, tonumber(cfg.bands) or 3))
    outer = DEADZONE + bands * BAND + MARGIN
    local size = outer * 2
    ns.db.wheelLog = ns.db.wheelLog or {}

    header = CreateFrame("Frame", "ForeverHealWheelHeader", UIParent, "SecureHandlerBaseTemplate")
    header:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
    header:SetSize(1, 1)
    header.Log = Log
    header:SetAttribute("fh-n", 0)

    -- La rueda segura no dibuja ni coge el ratón: solo marca el centro y mide dónde sueltas.
    wheel = CreateFrame("Frame", "ForeverHealWheel", UIParent, "SecureHandlerBaseTemplate")
    wheel:SetSize(size, size)
    wheel:SetFrameStrata("DIALOG")
    wheel:EnableMouse(false)
    wheel:Hide()
    header:SetFrameRef("wheel", wheel)

    -- El dibujo: marco normal pegado a la rueda (se puede tocar en combate).
    deco = CreateFrame("Frame", "ForeverHealWheelArt", UIParent)
    deco:SetAllPoints(wheel)
    deco:SetFrameStrata("DIALOG")
    deco:EnableMouse(false)
    deco:Hide()
    local dot = deco:CreateTexture(nil, "ARTWORK")
    dot:SetSize(6, 6)
    dot:SetPoint("CENTER")
    dot:SetColorTexture(1, 1, 1, 0.8)
    deco.hl = deco:CreateTexture(nil, "BACKGROUND")
    deco.hl:SetColorTexture(1, 0.82, 0.2, 0.9)
    deco.hl:Hide()
    deco.label = deco:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    deco.label:SetPoint("TOP", deco, "CENTER", 0, -(outer + 4))
    for _, def in ipairs(WHEELS) do
        local page = CreateFrame("Frame", nil, deco)
        page:SetAllPoints(deco)
        page:Hide()
        pages[def.letter] = page
    end
    deco:SetScript("OnUpdate", UpdateHighlight)
    wheel:HookScript("OnShow", OnWheelShow)
    wheel:HookScript("OnHide", function() deco:Hide() end)

    local code = CLICK
        :gsub("BANDCODE", BandCode(bands))
        :gsub("DZ2", tostring(DEADZONE * DEADZONE))
        :gsub("OUT2", tostring(outer * outer))
        :gsub("TAN30", tostring(TAN30))
        :gsub("AUTOHIDE", tostring(AUTOHIDE))
        :gsub("TOPLEVEL", "500")
        :gsub("BIG", tostring(size * 2))
    header.clickCode = code
    header:WrapScript(wheel, "OnHide", HIDE)

    local events = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        events:RegisterEvent(e)
    end
    events:SetScript("OnEvent", OnEvent)
end

local function ApplyVirtual(o)
    for attr, value in pairs(virtual) do o:SetAttribute(attr, value or nil) end
end

-- Botones virtuales y dibujo según los hechizos que conoces. Fuera de combate.
local function Refresh()
    for _, def in ipairs(WHEELS) do
        local slots = SlotsFor(def.key)
        local any = false
        for s = 1, NDIR do
            local slot = slots[s]
            if slot then any = true end
            for k = 1, bands do
                local id
                if slot then id = slot.ranks[slot.single and 1 or math.min(k, #slot.ranks)].id end
                -- "*" = con cualquier modificador (al soltar puedes seguir con Shift pulsado).
                local suffix = "-fh" .. def.letter .. s .. k
                virtual["*type" .. suffix] = id and "spell" or false
                virtual["*spell" .. suffix] = id or false
                -- Sin modificador, igual que en la sonda v5 (lo probado), por si "*" no se mira.
                virtual["type" .. suffix] = id and "spell" or false
                virtual["spell" .. suffix] = id or false
            end
        end
        header:SetAttribute("fh-has-" .. def.letter, any or nil)
        DrawPage(pages[def.letter], slots)
    end
    for _, o in ipairs(overlayList) do ApplyVirtual(o) end
end

function ns.RefreshWheel()
    if not header then return end
    ns.RunOutOfCombat("wheel", Refresh)
end

function ns.OverlayOf(frame)
    return overlays[frame]
end

-- Qué botones lleva la capa de las asignaciones de M1: si el resto pasa al marco de Blizzard, solo
-- el izquierdo; si no, todos (y el derecho, sin asignación, abre el menú como hacía Blizzard).
function ns.OverlayWants(button)
    return button == 1 or not passThrough
end

-- Crea la capa de un marco de Blizzard. Fuera de combate (lo llama el registro de marcos).
function ns.AttachWheel(frame)
    if not header or overlays[frame] then return overlays[frame] end
    local i = #overlayList + 1
    -- Plantilla de UNIDAD, no de acción: la de acción, con "lanzar al pulsar" (ActionButtonUseKeyDown=1)
    -- solo lanza al pulsar y la rueda lanza al soltar; con esta lanzó al soltar en la sonda v5.
    local o = CreateFrame("Button", "ForeverHealCatcher" .. i, frame, "SecureUnitButtonTemplate")
    o:SetAllPoints(frame)
    o:SetFrameLevel(frame:GetFrameLevel() + 5)
    o:SetAttribute("useparent-unit", true)
    o:SetAttribute("fh-i", i)
    -- Que el ratón siga "pasando" por el marco de Blizzard (resaltado, mouseover, tooltip) y que el
    -- clic derecho siga abriendo su menú. Si el cliente no lo tiene, la capa hace de menú.
    local okPass = o.SetPassThroughButtons and pcall(o.SetPassThroughButtons, o, unpack(PASS_BUTTONS))
    if o.SetPropagateMouseMotion then pcall(o.SetPropagateMouseMotion, o, true) end
    if passThrough == nil then passThrough = okPass and true or false end
    if passThrough then
        o:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    else
        o:RegisterForClicks("AnyDown", "AnyUp")
        o:SetAttribute("*type2", "togglemenu")
    end
    overlays[frame] = o
    overlayList[i] = o
    header:SetFrameRef("ov" .. i, o)
    header:SetFrameRef("host" .. i, frame)
    header:SetAttribute("fh-n", i)
    header:WrapScript(o, "OnClick", header.clickCode)
    ApplyVirtual(o)
    o:SetShown(ns.db.wheel.enabled and true or false)
    return o
end

-- /fh wheel [on|off]
function ns.WheelCommand(arg)
    arg = (arg or ""):lower()
    if arg == "debug" then
        ns.db.wheel.debug = not ns.db.wheel.debug
        ns.Print(L.WHEEL_DEBUG, ns.db.wheel.debug and L.ON or L.OFF)
        return
    end
    if arg == "on" or arg == "off" then
        ns.db.wheel.enabled = arg == "on"
        local done = ns.RunOutOfCombat("wheelToggle", function()
            for _, o in ipairs(overlayList) do o:SetShown(ns.db.wheel.enabled) end
        end)
        if not done then ns.Print(L.QUEUED) end
    end
    ns.Print(L.WHEEL_STATUS, ns.db.wheel.enabled and L.ON or L.OFF, #overlayList, bands or 0,
        passThrough and L.YES or L.NO)
end

---------------------------------------------------------------------------
-- Tecla de autolanzamiento
---------------------------------------------------------------------------
-- El juego tiene una tecla de "autolanzamiento" (Opciones > Combate) que, si la mantienes al
-- lanzar, te tira el hechizo a ti aunque el botón apunte a otro. Viene en Alt, y la rueda de buffs
-- va con Alt: el buff a un compañero te caía a ti (probado 2026-11-29; en "Ninguna" va bien).
-- No la cambiamos solos (es un ajuste del jugador): avisamos y /fh selfcast la quita.
local function SelfCastOnAlt()
    if not GetModifiedClick then return false end
    local key = GetModifiedClick("SELFCAST")
    return type(key) == "string" and key:upper():find("ALT") ~= nil
end

-- Ventanita típica de Blizzard arriba en el centro: quitarla, ahora no, o no avisar más.
local function ShowSelfCastPopup()
    if not StaticPopupDialogs or not StaticPopup_Show then
        ns.Print(L.SELFCAST_WARN)
        return
    end
    StaticPopupDialogs.FOREVERHEAL_SELFCAST = StaticPopupDialogs.FOREVERHEAL_SELFCAST or {
        text = L.SELFCAST_POPUP,
        button1 = L.SELFCAST_FIX,
        button2 = L.SELFCAST_LATER,
        button3 = L.SELFCAST_NEVER,
        OnAccept = function() ns.SelfCastCommand() end,
        OnAlt = function()
            ns.db.wheel.selfcastIgnore = true
            ns.Print(L.SELFCAST_IGNORED)
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show("FOREVERHEAL_SELFCAST")
end

function ns.CheckSelfCast()
    if ns.db.wheel.enabled and not ns.db.wheel.selfcastIgnore and SelfCastOnAlt() then
        ShowSelfCastPopup()
    end
end

-- /fh selfcast: pone la tecla de autolanzamiento en "Ninguna" y lo guarda.
function ns.SelfCastCommand()
    if not SetModifiedClick then return end
    if not SelfCastOnAlt() then ns.Print(L.SELFCAST_OK) return end
    local done = ns.RunOutOfCombat("selfcast", function()
        SetModifiedClick("SELFCAST", "NONE")
        if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
        ns.Print(L.SELFCAST_DONE)
    end)
    if not done then ns.Print(L.QUEUED) end
end
