-- La rueda de verdad (PLAN §10): pulsar sobre un marco de grupo abre una rueda en el cursor; al
-- soltar, la DIRECCIÓN elige el hechizo y la DISTANCIA el rango (lo más cerca = lo más fuerte).
-- Se dibuja como un quesito (boceto de Javi, 2026-11-29): una porción por habilidad, un anillo por
-- rango y el nombre del compañero en el centro.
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

local DEADZONE = 22     -- px: radio del círculo central (soltar dentro = clic quieto)
-- px de ancho de cada franja de rango, de dentro afuera. Más ancha dentro (Javi, 2026-11-29):
-- "más grande = más curación" se ve en la rueda. Los mismos números en tools/make-wheel-art.py.
local BAND_W = { 52, 42, 34, 28, 24 }
-- Radio exterior de la franja k (Edge(0) = DEADZONE, el círculo central).
local function Edge(k)
    local r = DEADZONE
    for i = 1, k do r = r + BAND_W[i] end
    return r
end
local MARGIN = 24       -- px tras la última franja; más lejos = cancelar
local AUTOHIDE = 1.5    -- s con el ratón fuera de la rueda para que se cierre sola (si no llegó el soltar)
local ICON = 24
local REFSIDE = 60      -- px: lado corto de un marco de grupo "grande"; con él la rueda va a tamaño completo
local MINSCALE = 0.5    -- la rueda no encoge más que esto (marcos de banda muy pequeños)
local MAXDIR = 8        -- habilidades como máximo por rueda (Javi: con más, porciones muy estrechas)
-- Quesito: piezas en ForeverHeal/Media (las genera tools/make-wheel-art.py con los MISMOS
-- DEADZONE y BAND_W; ART_RADIUS = Edge(5) = radio que cubre cada imagen).
local ART_RADIUS = Edge(5)
local GAP = 3           -- px de separación entre porciones (los anillos ya la traen en la imagen)
-- Rueda "fantasma" (Javi, 2026-11-29): la rueda tapaba a los demás jugadores del grupo. Misma rueda
-- y mismo orden en todos los marcos (se tira de memoria), pero sin disco de fondo: las porciones
-- casi transparentes y solo se ilumina la que soltarías. Los iconos, algo apagados salvo el elegido.
-- Degradado (Javi, 2026-11-29): la franja de dentro (rango alto) en verde fuerte y cada una hacia
-- fuera más transparente. Alfa de la franja k = PIECE_IDLE * PIECE_FADE^(k-1).
-- Solo con alfa no se notaba (Javi: "todo sigue con el mismo verde"): la rueda cae encima de barras
-- de vida verdes y un verde más o menos transparente sobre verde se ve igual. Por eso cada franja
-- hacia fuera también se oscurece (color × PIECE_DARK^(k-1)), y la elegida tira hacia el blanco.
local PIECE_IDLE = 0.45
local PIECE_FADE = 0.70
local PIECE_DARK = 0.70
local PIECE_LIT = 0.80
local LIT_WHITEN = 0.35
local ICON_IDLE = 0.75
-- Los rangos bajos van hacia fuera: cada franja, el icono un poco más pequeño (y su rango en la
-- esquina, como un exponente), para que se lea "más lejos = más flojo" (Javi, 2026-11-29).
local ICON_SHRINK = 0.13
local ICON_MIN = 0.6
-- Remarco del compañero al que vas a curar (Javi, 2026-11-29: con prisa se confundía de marco).
local TARGET_COLOR = { 1.00, 0.85, 0.25 }
local TARGET_EDGE = 2   -- px de grosor del borde (marcos cuadrados)
local TARGET_PAD = 3    -- px que sobresale del marco
local MEDIA = "Interface\\AddOns\\ForeverHeal\\Media\\"
local TINTS = { h = { 0.30, 0.85, 0.40 }, c = { 1.00, 0.60, 0.20 }, b = { 0.35, 0.65, 1.00 } }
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
        -- Siempre desde el centro del marco (Javi, 2026-11-30), pulses donde pulses. Soltar dentro
        -- del círculo del marco (marco redondo, Skin.lua) cuenta como clic quieto, aunque sea más
        -- grande que el círculo central de la rueda: si no, un clic quieto en el borde lanzaría otra cosa.
        -- Tamaño proporcional al marco (Javi, 2026-11-30): en banda los marcos son pequeños y la
        -- rueda encoge con ellos. Todo lo que mide la rueda (franjas, cancelar) va en SUS medidas,
        -- así que escala solo; lo que viene en medidas de pantalla (centro, círculo) se divide.
        local side = fw < fh and fw or fh
        local sc = side / REFSIDE
        if sc < MINSCALE then sc = MINSCALE elseif sc > 1 then sc = 1 end
        wheel:SetScale(sc)
        owner:CallMethod("Log", "scale", sc)
        wheel:SetPoint("CENTER", owner, "BOTTOMLEFT", (l + fw / 2) / sc, (b + fh / 2) / sc)
        local rr = side / 2 / sc
        owner:SetAttribute("fh-dz2", rr * rr > DZ2 and rr * rr or DZ2)
        -- Marcar la capa ANTES de enseñar la rueda: el OnShow del dibujo la busca para saber a
        -- quién remarcar (si va después, el remarco no sale).
        self:SetAttribute("fh-lvl", self:GetFrameLevel())
        self:SetAttribute("fh-big", 1)
        wheel:Show()
        wheel:RegisterAutoHide(AUTOHIDE)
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
    if r2 < (owner:GetAttribute("fh-dz2") or DZ2) then
        owner:CallMethod("Log", "quick", w)
        if w == "h" then return end
        return false
    end
    if r2 > OUT2 then
        owner:CallMethod("Log", "cancel", w)
        return false
    end
    -- Porción: n = cuántas habilidades tiene esta rueda. La porción i va de la frontera i a la i+1
    -- en el sentido del reloj (producto vectorial; no hay atan). La 1 está centrada arriba.
    local n = owner:GetAttribute("fh-ns-" .. w) or 0
    local s
    if n == 1 then s = 1
    elseif n >= 2 then
        for i = 1, n do
            local j = i < n and i + 1 or 1
            local ax, ay = owner:GetAttribute("fh-b" .. n .. "-" .. i .. "x"), owner:GetAttribute("fh-b" .. n .. "-" .. i .. "y")
            local bx, by = owner:GetAttribute("fh-b" .. n .. "-" .. j .. "x"), owner:GetAttribute("fh-b" .. n .. "-" .. j .. "y")
            if ax * dy - ay * dx <= 0 and bx * dy - by * dx > 0 then
                s = i
                break
            end
        end
        if not s then s = n end
    end
    if not s then return false end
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

-- Franja según la distancia (comparando cuadrados: no hay raíz). Franja k si r < Edge(k).
local function BandCode(n)
    if n <= 1 then return "k = 1" end
    local parts = {}
    for k = 1, n - 1 do
        local r = Edge(k)
        parts[#parts + 1] = ("%s r2 < %d then k = %d"):format(k == 1 and "if" or "elseif", r * r, k)
    end
    parts[#parts + 1] = ("else k = %d end"):format(n)
    return table.concat(parts, " ")
end

---------------------------------------------------------------------------
-- Geometría compartida con el dibujo (misma cuenta que el código restringido)
---------------------------------------------------------------------------
-- Ángulo (radianes, 0 = arriba, sentido del reloj) del centro de la porción s de n.
local function SlotAngle(s, n)
    return (s - 1) * 2 * math.pi / n
end

local function Polar(a, radius)
    return math.sin(a) * radius, math.cos(a) * radius
end

-- Frontera i de n porciones (entre la i-1 y la i), como vector unitario.
local function Boundary(i, n)
    local a = SlotAngle(i, n) - math.pi / n
    return math.sin(a), math.cos(a)
end

-- Devuelve sector y franja, o "dead" (soltar quieto) / "out" (cancelar).
local function Pick(dx, dy, n)
    local r2 = dx * dx + dy * dy
    -- Misma zona de clic quieto que el código seguro (la pone al pulsar, según el tamaño del marco).
    if r2 < (header and header:GetAttribute("fh-dz2") or DEADZONE * DEADZONE) then return "dead" end
    if r2 > outer * outer then return "out" end
    if n < 1 then return "out" end
    local a = math.atan2(dx, dy)          -- 0 = arriba, sentido del reloj
    local step = 2 * math.pi / n
    local s = math.floor((a + step / 2) / step) % n + 1
    local r = math.sqrt(r2)
    local k = bands
    for i = 1, bands - 1 do
        if r < Edge(i) then k = i break end
    end
    return s, k
end

---------------------------------------------------------------------------
-- Datos: qué hechizo y rangos van en cada dirección de cada rueda
---------------------------------------------------------------------------
local function SlotsFor(wheelKey)
    local _, class = UnitClass("player")
    local byDir = {}
    for _, def in ipairs(ns.Ranks[class] or {}) do
        if def.wheel == wheelKey and def.dir and not byDir[def.dir]
            and not (def.replacedBy and ns.IsKnown(def.replacedBy)) then
            local ranks = ns.TopKnownRanks(def, bands)
            if #ranks > 0 then
                -- Un solo rango (o uno conocido): solo dirección, toda la porción es ese hechizo.
                byDir[def.dir] = { def = def, ranks = ranks, single = #def.ids == 1 or #ranks == 1 }
            end
        end
    end
    -- `dir` ya solo es el orden: tantas porciones como habilidades conocidas (máx. MAXDIR).
    local dirs = {}
    for d in pairs(byDir) do dirs[#dirs + 1] = d end
    table.sort(dirs)
    local slots = {}
    for i = 1, math.min(#dirs, MAXDIR) do slots[i] = byDir[dirs[i]] end
    return slots
end

local function SpellIcon(id)
    local tex = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
    return tex or "Interface\\Icons\\INV_Misc_QuestionMark"
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
local function NewIcon(page)
    local f = CreateFrame("Frame", nil, page)
    f:SetSize(ICON, ICON)
    f:SetFrameLevel(page:GetFrameLevel() + 2)
    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetAllPoints()
    f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f:SetAlpha(ICON_IDLE)
    f.rank = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    f.rank:SetPoint("CENTER", f, "TOPRIGHT", -1, -1)
    local font, size = f.rank:GetFont()
    if font then f.rank:SetFont(font, size, "OUTLINE") end
    return f
end

-- Máscara de medio plano: deja ver lo que queda a la DERECHA de la recta por el centro que apunta
-- en el ángulo `a` (radianes, desde arriba en el sentido del reloj), apartada GAP/2 hacia dentro.
local function HalfMask(page, a)
    local m = page:CreateMaskTexture()
    m:SetTexture(MEDIA .. "half", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetSize(ART_RADIUS * 2 + GAP * 4, ART_RADIUS * 2 + GAP * 4)
    local dx, dy = math.sin(a), math.cos(a)
    m:SetPoint("CENTER", page, "CENTER", dy * GAP / 2, -dx * GAP / 2)
    m:SetRotation(-a)       -- SetRotation gira al revés del reloj
    return m
end

local function NewPiece(page)
    local t = page:CreateTexture(nil, "BACKGROUND")
    t:SetSize(ART_RADIUS * 2, ART_RADIUS * 2)
    t:SetPoint("CENTER", page, "CENTER", 0, 0)
    return t
end

local function Paint(piece, page, lit)
    local c = TINTS[page.letter]
    -- Las porciones enteras (hechizo de un solo rango) van con el alfa de la franja del medio.
    local k = piece.fhK or 2
    if lit then
        local w = LIT_WHITEN
        piece:SetVertexColor(c[1] + (1 - c[1]) * w, c[2] + (1 - c[2]) * w, c[3] + (1 - c[3]) * w, PIECE_LIT)
    else
        local d = PIECE_DARK ^ (k - 1)
        piece:SetVertexColor(c[1] * d, c[2] * d, c[3] * d, PIECE_IDLE * PIECE_FADE ^ (k - 1))
    end
end

-- Una porción por habilidad y, dentro, un anillo por rango (el de dentro = el más fuerte). Las
-- habilidades de un solo rango ocupan la porción entera. Fuera de combate (se llama desde Refresh).
local function DrawPage(page, slots)
    page.slots = slots
    page.pool = page.pool or {}
    page.pieces = page.pieces or {}
    page.masks = page.masks or {}
    for _, icon in ipairs(page.pool) do icon:Hide() end
    for _, t in ipairs(page.pieces) do
        for _, m in ipairs(t.fhMasks or {}) do t:RemoveMaskTexture(m) end
        t.fhMasks = nil
        t:Hide()
    end
    -- Las máscaras se crean nuevas en cada redibujo (solo pasa al aprender hechizos); las viejas
    -- se ocultan y se sueltan.
    for _, m in ipairs(page.masks) do m:Hide() end
    page.masks = {}
    local n = #slots
    local usedIcon, usedPiece = 0, 0
    for s = 1, n do
        local slot = slots[s]
        local masks = {}
        if n >= 2 then
            local a1 = SlotAngle(s, n) - math.pi / n
            local a2 = SlotAngle(s, n) + math.pi / n
            masks = { HalfMask(page, a1), HalfMask(page, a2 + math.pi) }
            page.masks[#page.masks + 1] = masks[1]
            page.masks[#page.masks + 1] = masks[2]
        end
        slot.pieces = {}
        slot.icons = {}
        local count = slot.single and 1 or #slot.ranks
        for k = 1, count do
            usedPiece = usedPiece + 1
            local piece = page.pieces[usedPiece] or NewPiece(page)
            page.pieces[usedPiece] = piece
            piece:SetTexture(MEDIA .. (slot.single and ("full" .. bands) or ("ring" .. k)))
            for _, m in ipairs(masks) do piece:AddMaskTexture(m) end
            piece.fhMasks = masks
            piece.fhK = not slot.single and k or nil
            Paint(piece, page, false)
            piece:Show()
            slot.pieces[k] = piece

            usedIcon = usedIcon + 1
            local icon = page.pool[usedIcon] or NewIcon(page)
            page.pool[usedIcon] = icon
            local radius = slot.single and ((DEADZONE + Edge(bands)) / 2) or ((Edge(k - 1) + Edge(k)) / 2)
            local x, y = Polar(SlotAngle(s, n), radius)
            icon:ClearAllPoints()
            icon:SetPoint("CENTER", page, "CENTER", x, y)
            icon.tex:SetTexture(SpellIcon(slot.ranks[k].id))
            local size = slot.single and ICON or ICON * math.max(ICON_MIN, 1 - ICON_SHRINK * (k - 1))
            icon:SetSize(size, size)
            icon.rank:SetText(slot.single and "" or tostring(slot.ranks[k].rank))
            icon:Show()
            slot.icons[k] = icon
        end
    end
end

-- Ilumina la pieza que se lanzaría si sueltas ahora (solo pinta; quien decide es el código seguro).
local function UpdateHighlight()
    local page = deco.page
    if not page then return end
    local cx, cy = GetCursorPosition()
    local wx, wy = wheel:GetCenter()
    if not cx or not wx then return end
    local scale = wheel:GetEffectiveScale()
    local s, k = Pick(cx / scale - wx, cy / scale - wy, #page.slots)
    local slot = type(s) == "number" and page.slots[s]
    local i = slot and (slot.single and 1 or math.min(k, #slot.ranks))
    local lit = slot and slot.pieces[i]
    if deco.lit ~= lit then
        if deco.lit then Paint(deco.lit, page, false) end
        if lit then Paint(lit, page, true) end
        deco.lit = lit
    end
    local litIcon = slot and slot.icons[i]
    if deco.litIcon ~= litIcon then
        if deco.litIcon then deco.litIcon:SetAlpha(ICON_IDLE) end
        if litIcon then litIcon:SetAlpha(1) end
        deco.litIcon = litIcon
    end
    if not slot then
        local quick = s == "dead" and deco.letter == "h"
        deco.label:SetText((quick and L.WHEEL_QUICK) or (s == "out" and L.WHEEL_CANCEL) or "")
        return
    end
    local r = slot.ranks[i]
    local name = ns.SpellName(r.id) or tostring(r.id)
    deco.label:SetText(slot.single and name or L.WHEEL_SLICE:format(name, r.rank))
end

-- Remarco del objetivo: aro dorado si el marco va vestido de círculo, borde dorado si es cuadrado.
-- Marcos nuestros anclados al de Blizzard: solo pintan, así que valen en combate.
local target
local function BuildTarget()
    target = CreateFrame("Frame", nil, UIParent)
    target:SetFrameStrata("DIALOG")
    target:EnableMouse(false)
    target:Hide()
    local c = TARGET_COLOR
    target.round = target:CreateTexture(nil, "OVERLAY")
    target.round:SetTexture(MEDIA .. "ring")
    target.round:SetVertexColor(c[1], c[2], c[3], 1)
    target.round:SetPoint("CENTER")
    target.edges = {}
    local function Edge(p1, p2, horizontal)
        local t = target:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(c[1], c[2], c[3], 1)
        t:SetPoint(p1)
        t:SetPoint(p2)
        if horizontal then t:SetHeight(TARGET_EDGE) else t:SetWidth(TARGET_EDGE) end
        target.edges[#target.edges + 1] = t
    end
    Edge("TOPLEFT", "TOPRIGHT", true)
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", true)
    Edge("TOPLEFT", "BOTTOMLEFT", false)
    Edge("TOPRIGHT", "BOTTOMRIGHT", false)
end

local function ShowTarget(host)
    if not target then return end
    target:Hide()
    if not host then return end
    target:ClearAllPoints()
    local d = ns.SkinDiameter and ns.SkinDiameter(host)
    if d then
        target:SetPoint("CENTER", host, "CENTER")
        target:SetSize(d + 2 * TARGET_PAD, d + 2 * TARGET_PAD)
        target.round:SetSize(d + 2 * TARGET_PAD, d + 2 * TARGET_PAD)
    else
        target:SetPoint("TOPLEFT", host, "TOPLEFT", -TARGET_PAD, TARGET_PAD)
        target:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", TARGET_PAD, -TARGET_PAD)
    end
    target.round:SetShown(d ~= nil)
    for _, t in ipairs(target.edges) do t:SetShown(d == nil) end
    target:Show()
end

local function OnWheelShow()
    local w = header:GetAttribute("fh-w")
    deco.page = pages[w]
    -- El dibujo, a la misma escala que la rueda segura (la pone el código seguro al pulsar).
    deco:SetScale(wheel:GetScale())
    deco.letter = w
    for letter, page in pairs(pages) do page:SetShown(letter == w) end
    if deco.lit and deco.page then Paint(deco.lit, deco.page, false) end
    deco.lit = nil
    if deco.litIcon then deco.litIcon:SetAlpha(ICON_IDLE) end
    deco.litIcon = nil
    -- Nombre del compañero en el centro (con su color de clase): la capa crecida lleva su unidad.
    local unit, host
    for _, o in ipairs(overlayList) do
        if o:GetAttribute("fh-big") then
            unit, host = o:GetAttribute("unit"), o:GetParent()
            break
        end
    end
    ShowTarget(host)
    deco.name:SetText(unit and UnitName(unit) or "")
    local class = unit and select(2, UnitClass(unit))
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then deco.name:SetTextColor(color.r, color.g, color.b) else deco.name:SetTextColor(1, 1, 1) end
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
    outer = Edge(bands) + MARGIN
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
    -- Sin disco oscuro de fondo ni nombre en el centro (rueda fantasma): el marco ya enseña el nombre.
    deco.name = deco:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    deco.name:SetPoint("CENTER")
    deco.name:SetWidth(DEADZONE * 2 + 16)
    deco.name:SetWordWrap(false)
    deco.name:Hide()
    deco.label = deco:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    deco.label:SetPoint("TOP", deco, "CENTER", 0, -(outer + 4))
    for _, def in ipairs(WHEELS) do
        local page = CreateFrame("Frame", nil, deco)
        page:SetAllPoints(deco)
        page.letter = def.letter
        page:Hide()
        pages[def.letter] = page
    end
    deco:SetScript("OnUpdate", UpdateHighlight)
    wheel:HookScript("OnShow", OnWheelShow)
    BuildTarget()
    wheel:HookScript("OnHide", function()
        deco:Hide()
        target:Hide()
    end)

    local code = CLICK
        :gsub("BANDCODE", BandCode(bands))
        :gsub("REFSIDE", tostring(REFSIDE))
        :gsub("MINSCALE", tostring(MINSCALE))
        :gsub("DZ2", tostring(DEADZONE * DEADZONE))
        :gsub("OUT2", tostring(outer * outer))
        :gsub("AUTOHIDE", tostring(AUTOHIDE))
        :gsub("TOPLEVEL", "500")
        :gsub("BIG", tostring(size * 2))
    header.clickCode = code
    for n = 2, MAXDIR do
        for i = 1, n do
            local x, y = Boundary(i, n)
            header:SetAttribute("fh-b" .. n .. "-" .. i .. "x", x)
            header:SetAttribute("fh-b" .. n .. "-" .. i .. "y", y)
        end
    end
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
        for s = 1, MAXDIR do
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
        header:SetAttribute("fh-ns-" .. def.letter, #slots)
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
