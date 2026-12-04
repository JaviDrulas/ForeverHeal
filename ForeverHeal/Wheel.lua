-- La rueda de verdad (PLAN §10): pulsar sobre un marco de grupo abre una rueda en el cursor; al
-- soltar, la DIRECCIÓN elige el hechizo y la DISTANCIA el rango (lo más cerca = lo más fuerte).
-- Se dibuja como un quesito (boceto de Javi, 2026-11-29): una porción por habilidad, un anillo por
-- rango y el nombre del compañero en el centro.
-- Arrastrar con el izq. = curas; Shift+arrastrar = CDs y limpiezas; Ctrl+arrastrar = bufos.
-- Soltar quieto (sin arrastrar), con o sin modificador = seleccionar objetivo, como Blizzard
-- (Javi, 2026-11-29: solo se cura arrastrando). Alt queda libre: es la tecla de autolanzamiento
-- del juego, así que Alt+arrastrar te lanza a ti lo que elijas (lo hace el cliente, no nosotros).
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
-- Pasada visual (2026-11-29; se ajustó a ojo con tools/preview-wheel.py, que copia estos números):
local ICON_BORDER = 1.5     -- px de borde oscuro alrededor de cada icono (redondo, como el quesito)
local ICON_LIT = 1.22       -- el icono que soltarías crece
local COLUMN_LIFT = 1.45    -- las otras franjas del hechizo apuntado suben de alfa: ves su "columna"
local PAGE_OUT = 0.35       -- alfa de toda la rueda cuando apuntas fuera (soltar = cancelar)
local LABEL_GAP = 10        -- px entre la última franja y el texto de lo que vas a lanzar
local FADE_IN = 0.08        -- s de aparición (que no salte de golpe, sin retrasar el gesto)
-- Despliegue (Javi, 2026-11-30): la rueda "se extiende" desde el marco: crece desde el centro
-- (de GROW_FROM a tamaño completo en GROW_TIME s, frenando al final). Solo dibujo.
local GROW_FROM = 0.3
local GROW_TIME = 0.11
-- Mini espera (Javi, 2026-11-30): un clic normal (seleccionar) hacía parpadear la rueda. El dibujo
-- espera SHOW_DELAY s o a que el ratón se mueva SHOW_MOVE px, lo que pase antes: un clic rápido no
-- la enseña y un gesto rápido de verdad la ve al momento. La rueda segura se abre igual al pulsar.
local SHOW_DELAY = 0.12
local SHOW_MOVE = 6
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
ns.WHEEL_TINTS = TINTS      -- la ventana de opciones pinta con estos mismos colores
local PASS_BUTTONS = { "RightButton", "MiddleButton", "Button4", "Button5" }

-- Ruedas: letra que viaja en el botón virtual (fh<letra><dir><franja>).
local WHEELS = { { key = "heal", letter = "h" }, { key = "cd", letter = "c" }, { key = "buff", letter = "b" } }

local bands, outer           -- franjas (las fija Refresh: ver WantedBands) y radio de cancelar
local header, wheel, deco    -- cabecera segura, rueda segura (invisible) y dibujo (normal)
local waiter                 -- marco normal que enseña el dibujo tras la mini espera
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
    local isKey = button:sub(1, 3) == "fhk"
    if down or isKey then
        local host = owner:GetFrameRef("host" .. self:GetAttribute("fh-i"))
        if host then self:SetAttribute("unit", host:GetAttribute("unit")) end
    end
    -- Tecla sobre el marco (ver KEYS_ON): lanza al pulsar. Si este cliente solo manda el soltar,
    -- lanza al soltar; si manda los dos, el soltar no repite.
    if isKey then
        if down then
            self:SetAttribute("fh-kd", true)
            return
        end
        if self:GetAttribute("fh-kd") then
            self:SetAttribute("fh-kd", nil)
            return false
        end
        return
    end
    if button ~= "LeftButton" then
        if down then return false end
        return
    end
    local wheel = owner:GetFrameRef("wheel")
    if down then
        if wheel:IsShown() then wheel:Hide() end
        local w = "h"
        if IsControlKeyDown() then w = "b"
        elseif IsShiftKeyDown() then w = "c" end
        owner:SetAttribute("fh-w", w)
        owner:CallMethod("Log", "down", w, self:GetAttribute("unit"))
        if not owner:GetAttribute("fh-has-" .. w) then return false end
        local mx, my = self:GetMousePosition()
        local l, b, fw, fh = self:GetRect()
        if not mx or not l then return false end
        -- GetRect viene en las medidas del marco de Blizzard (la capa es hija suya), y si su escala
        -- no es la de UIParent (marcos de banda/grupo escalados por el juego o por otro addon) la
        -- rueda caía desplazada (comentario en CurseForge, 2026-12-04: "sale más abajo del ratón").
        -- Se pasa todo a las medidas de la cabecera, que es donde se ancla la rueda.
        local ratio = self:GetEffectiveScale() / owner:GetEffectiveScale()
        l, b, fw, fh = l * ratio, b * ratio, fw * ratio, fh * ratio
        wheel:ClearAllPoints()
        -- Siempre desde el centro del marco (Javi, 2026-11-30), pulses donde pulses. Soltar dentro
        -- del círculo inscrito en el marco cuenta como clic quieto, aunque sea más
        -- grande que el círculo central de la rueda: si no, un clic quieto en el borde lanzaría otra cosa.
        -- Tamaño proporcional al marco (Javi, 2026-11-30): en banda los marcos son pequeños y la
        -- rueda encoge con ellos. Todo lo que mide la rueda (franjas, cancelar) va en SUS medidas,
        -- así que escala solo; lo que viene en medidas de pantalla (centro, círculo) se divide.
        local side = fw < fh and fw or fh
        local sc = side / REFSIDE
        if sc < MINSCALE then sc = MINSCALE elseif sc > 1 then sc = 1 end
        -- Tamaño elegido en la ventana (1 = normal).
        sc = sc * (owner:GetAttribute("fh-uscale") or 1)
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
        -- fh-bigsize va en medidas de la cabecera; la capa mide en las de su marco.
        local big = (owner:GetAttribute("fh-bigsize") or 400) / ratio
        self:SetWidth(big)
        self:SetHeight(big)
        self:SetFrameLevel(TOPLEVEL)
        return false
    end
    local w = owner:GetAttribute("fh-w")
    owner:SetAttribute("fh-w", nil)
    if not w then return false end
    -- `return` a secas = dejar pasar el clic: la capa lleva "*type1" = "target" (seleccionar).
    if not owner:GetAttribute("fh-has-" .. w) then return end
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
        return
    end
    if r2 > (owner:GetAttribute("fh-out2") or 0) then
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
    -- Franja según la distancia (comparando cuadrados: no hay raíz). fh-e<i> = Edge(i)^2.
    local nb = owner:GetAttribute("fh-nb") or 1
    local k = nb
    for i = 1, nb - 1 do
        if r2 < (owner:GetAttribute("fh-e" .. i) or 0) then
            k = i
            break
        end
    end
    owner:CallMethod("Log", "pick", w, s, k)
    return "fh" .. w .. s .. k
]]

-- Al ocultarse la rueda (soltar, autoocultar, otro clic), la capa crecida vuelve a cubrir su marco.
-- Teclas sobre el marco (M4, 2026-11-30; la técnica de Clique): al entrar el ratón en la capa, cada
-- tecla configurada se ata a un clic de la capa con el botón virtual "fhkN" (prioridad: tapa lo que
-- haga esa tecla normalmente); al salir, se sueltan y la tecla vuelve a lo suyo.
local KEYS_ON = [[
    local n = owner:GetAttribute("fh-kn") or 0
    for i = 1, n do
        local key = owner:GetAttribute("fh-k" .. i)
        if key then self:SetBindingClick(true, key, self:GetName(), "fhk" .. i) end
    end
]]
local KEYS_OFF = [[
    self:ClearBindings()
]]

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
-- El orden y lo que se ve salen de la disposición de la clase (ns.WheelLayout, que edita la ventana
-- de opciones): tantas porciones como habilidades conocidas y no ocultas (máx. MAXDIR), la 1 arriba.
-- Rangos por hechizo (Javi, 2026-12-01): el general de la ventana, o el propio del hechizo si tiene.
local function DefaultBands()
    return math.max(1, math.min(5, tonumber(ns.db.wheel.bands) or 3))
end

local function SlotsFor(wheelKey, layout, byLead)
    local slots = {}
    for _, lead in ipairs(layout[wheelKey] or {}) do
        if #slots >= MAXDIR then break end
        if not layout.hidden[lead] then
            local def = ns.ActiveDef(byLead[lead], layout.pick[lead])
            local ranks = ns.TopKnownRanks(def, math.min(bands, layout.ranks[lead] or DefaultBands()))
            if #ranks > 0 then
                -- Un solo rango (o uno conocido): solo dirección, toda la porción es ese hechizo.
                slots[#slots + 1] = { def = def, ranks = ranks, single = #def.ids == 1 or #ranks == 1 }
            end
        end
    end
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
    -- Redondo (máscara disc.tga) y con un disco oscuro detrás que
    -- asoma como borde: se lee encima de cualquier barra de vida. El borde se tiñe al elegirlo.
    f.mask = f:CreateMaskTexture()
    f.mask:SetTexture(MEDIA .. "disc", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    f.mask:SetAllPoints(f.tex)
    f.tex:AddMaskTexture(f.mask)
    f.border = f:CreateTexture(nil, "BACKGROUND")
    f.border:SetTexture(MEDIA .. "disc")
    f.border:SetPoint("TOPLEFT", f, "TOPLEFT", -ICON_BORDER, ICON_BORDER)
    f.border:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", ICON_BORDER, -ICON_BORDER)
    f.border:SetVertexColor(0, 0, 0, 0.85)
    f:SetAlpha(ICON_IDLE)
    -- Barrido de reutilización, como en las barras de acción. Redondo si el cliente deja cambiar la
    -- textura del barrido; si no, cuadrado (se nota poco en iconos tan pequeños).
    local okCd, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
    if okCd and cd then
        cd:SetAllPoints(f.tex)
        pcall(cd.SetSwipeTexture, cd, MEDIA .. "disc")
        pcall(cd.SetDrawEdge, cd, false)
        pcall(cd.SetDrawBling, cd, false)
        pcall(cd.SetHideCountdownNumbers, cd, true)
        f.cd = cd
    end
    -- El número de rango, por encima del barrido.
    local top = CreateFrame("Frame", nil, f)
    top:SetAllPoints(f)
    top:SetFrameLevel(f:GetFrameLevel() + 3)
    f.rank = top:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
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

-- Color del tinte de la rueda aclarado hacia el blanco (w de 0 a 1).
local function Whiten(c, w)
    return c[1] + (1 - c[1]) * w, c[2] + (1 - c[2]) * w, c[3] + (1 - c[3]) * w
end

-- `lit` = true: la pieza que soltarías; "col": otra franja del mismo hechizo; nil/false: en reposo.
local function Paint(piece, page, lit)
    local c = TINTS[page.letter]
    -- Las porciones enteras (hechizo de un solo rango) van con el alfa de la franja del medio.
    local k = piece.fhK or 2
    if lit == true then
        local r, g, b = Whiten(c, LIT_WHITEN)
        piece:SetVertexColor(r, g, b, PIECE_LIT)
    else
        local d = PIECE_DARK ^ (k - 1)
        -- tint = intensidad elegida en la ventana (1 = normal).
        local a = PIECE_IDLE * PIECE_FADE ^ (k - 1) * (tonumber(ns.db.wheel.tint) or 1)
        if lit == "col" then a = a * COLUMN_LIFT end
        a = math.min(1, a)
        piece:SetVertexColor(c[1] * d, c[2] * d, c[3] * d, a)
    end
end

-- Icono elegido: más grande, opaco y con el borde del color de la rueda. En reposo, lo contrario.
local function LightIcon(icon, page, lit)
    local size = icon.fhSize or ICON
    if lit then
        icon:SetSize(size * ICON_LIT, size * ICON_LIT)
        icon:SetAlpha(1)
        local r, g, b = Whiten(TINTS[page.letter], 0.25)
        icon.border:SetVertexColor(r, g, b, 1)
    else
        icon:SetSize(size, size)
        icon:SetAlpha(ICON_IDLE)
        icon.border:SetVertexColor(0, 0, 0, 0.85)
    end
end

---------------------------------------------------------------------------
-- ¿Se puede lanzar? (Javi, 2026-12-01): al abrir la rueda, cada icono enseña si ahora mismo no
-- lo puedes lanzar, como las barras de acción de Blizzard:
--   fuera de alcance del compañero → rojo; sin maná → azul; no usable por otra cosa → gris;
--   en reutilización → barrido de reloj. Solo pinta: el gesto lanza igual (y el juego dirá por qué no).
-- Todo dato puede venir "en sobre cerrado" (secreto, ver docs/API-FOREVER.md). Nunca se compara un
-- valor secreto: si lo es, se intenta pintar sin leerlo (…FromBoolean) y, si no hay forma, se salta.
-- Lo que llegue secreto se apunta UNA vez en el registro de la rueda (evento "secret").
---------------------------------------------------------------------------
local STATE_EVERY = 0.2     -- s entre repasos mientras la rueda está abierta (cuesta poco: ~20 iconos)
local TINT_RANGE = { 1.00, 0.30, 0.30 }
local TINT_MANA = { 0.30, 0.30, 0.80 }
ns.STATE_TINTS = { range = TINT_RANGE, mana = TINT_MANA }   -- para la leyenda de la ventana
local GCD_MAX = 1.6         -- s: reutilizaciones así de cortas son la global; no se pintan (ruido)
local secretSeen = {}

local function IsSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function NoteSecret(what)
    if secretSeen[what] then return end
    secretSeen[what] = true
    if header and header.Log then header.Log(nil, "secret", what) end
end

-- Devuelve usable, sinManá (nil si no se sabe). Valores secretos se devuelven tal cual (y marcados).
local function SpellUsable(id)
    local fn = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
    if not fn then return nil, nil end
    local ok, usable, noMana = pcall(fn, id)
    if not ok then return nil, nil end
    return usable, noMana
end

-- Devuelve inicio, duración (o nil si no hay datos o es la global).
local function SpellCooldown(id)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, id)
        if not ok or type(info) ~= "table" then return nil end
        if not IsSecret(info.isOnGCD) and info.isOnGCD then return nil end
        return info.startTime, info.duration
    elseif GetSpellCooldown then
        local ok, start, duration = pcall(GetSpellCooldown, id)
        if ok then return start, duration end
    end
end

local function ClearCooldown(cd)
    if cd.Clear then cd:Clear() else cd:SetCooldown(0, 0) end
end

local function TintIcon(icon, c)
    icon.tex:SetDesaturated(false)
    if c then icon.tex:SetVertexColor(c[1], c[2], c[3]) else icon.tex:SetVertexColor(1, 1, 1) end
end

-- Pinta según un booleano secreto: color c si `flag` es verdadero, blanco si no. Sin lectura.
local function TintFromSecret(icon, flag, c, onTrue)
    local tex = icon.tex
    if not tex.SetVertexColorFromBoolean or not CreateColor then return false end
    local yes, no = CreateColor(c[1], c[2], c[3], 1), CreateColor(1, 1, 1, 1)
    if not onTrue then yes, no = no, yes end
    tex:SetDesaturated(false)
    return pcall(tex.SetVertexColorFromBoolean, tex, flag, yes, no)
end

local function UpdateIconState(icon, id, unit)
    -- 1) Alcance hasta el compañero tocado (legible según las sondas: true, false o nil).
    local inRange
    if unit and C_Spell and C_Spell.IsSpellInRange then
        local ok, v = pcall(C_Spell.IsSpellInRange, id, unit)
        if ok then inRange = v end
    end
    local tinted = false
    if IsSecret(inRange) then
        NoteSecret("IsSpellInRange")
        tinted = TintFromSecret(icon, inRange, TINT_RANGE, false)
    elseif inRange == false then
        TintIcon(icon, TINT_RANGE)
        tinted = true
    elseif inRange == nil and unit and not UnitIsUnit(unit, "player") then
        -- Compañero lejísimos (bug 2026-12-01): el juego ya no lo "ve" y IsSpellInRange da nil en vez
        -- de false. Entonces: no visible = lejos; si se ve, el alcance de grupo (~40 m) de UnitInRange.
        local okV, visible = pcall(UnitIsVisible, unit)
        if okV and not IsSecret(visible) and visible == false then
            TintIcon(icon, TINT_RANGE)
            tinted = true
        else
            local okR, near, checked = pcall(UnitInRange, unit)
            if okR and IsSecret(near) then
                NoteSecret("UnitInRange")
                tinted = TintFromSecret(icon, near, TINT_RANGE, false)
            elseif okR and near == false and (checked == nil or IsSecret(checked) or checked) then
                TintIcon(icon, TINT_RANGE)
                tinted = true
            end
        end
    end
    -- 2) Maná / usable. En modo prueba los hechizos son fingidos (el juego dice "no usable"): se
    -- salta para no ver toda la rueda en gris.
    if not tinted and not ns.test then
        local usable, noMana = SpellUsable(id)
        if IsSecret(noMana) then
            NoteSecret("IsSpellUsable")
            tinted = TintFromSecret(icon, noMana, TINT_MANA, true)
        elseif noMana then
            TintIcon(icon, TINT_MANA)
            tinted = true
        elseif IsSecret(usable) then
            NoteSecret("IsSpellUsable")
        elseif usable == false then
            icon.tex:SetVertexColor(1, 1, 1)
            icon.tex:SetDesaturated(true)
            tinted = true
        end
    end
    if not tinted then TintIcon(icon, nil) end
    -- 3) Reutilización: el marco Cooldown acepta los números sin que los leamos nosotros.
    if icon.cd then
        local start, duration = SpellCooldown(id)
        if IsSecret(start) or IsSecret(duration) then
            NoteSecret("GetSpellCooldown")
            if not pcall(icon.cd.SetCooldown, icon.cd, start, duration) then ClearCooldown(icon.cd) end
        elseif start and duration and duration > GCD_MAX and start > 0 then
            icon.cd:SetCooldown(start, duration)
        else
            ClearCooldown(icon.cd)
        end
    end
end

-- Repasa todos los iconos de la página abierta. Con pcall: un fallo aquí no debe tocar la rueda.
local function UpdateStates()
    local page = deco and deco.page
    if not page or not page.slots then return end
    -- Avisos apagados en la ventana: iconos limpios (por si se apagaron con la rueda ya pintada).
    local off = ns.db.wheel.states == false
    for _, slot in ipairs(page.slots) do
        for k, icon in ipairs(slot.icons or {}) do
            local r = slot.ranks[k]
            if off then
                TintIcon(icon, nil)
                if icon.cd then ClearCooldown(icon.cd) end
            elseif r then
                local ok, err = pcall(UpdateIconState, icon, r.id, deco.unit)
                if not ok then NoteSecret("error: " .. tostring(err)) end
            end
        end
    end
end

-- Quita el resaltado (pieza, columna e icono) que hubiera.
local function ClearLit()
    local page = deco.litPage
    if page then
        for _, piece in ipairs(deco.litSlot and deco.litSlot.pieces or {}) do Paint(piece, page, false) end
        if deco.litIcon then LightIcon(deco.litIcon, page, false) end
    end
    deco.lit, deco.litIcon, deco.litSlot, deco.litPage = nil, nil, nil, nil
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
            icon.fhSize = size
            LightIcon(icon, page, false)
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
    -- Estado de los hechizos (maná, reutilización, alcance), cada STATE_EVERY s mientras está abierta.
    local now = GetTime()
    if not deco.stateAt or now - deco.stateAt >= STATE_EVERY then
        deco.stateAt = now
        UpdateStates()
    end
    local cx, cy = GetCursorPosition()
    local wx, wy = wheel:GetCenter()
    if not cx or not wx then return end
    local scale = wheel:GetEffectiveScale()
    local s, k = Pick(cx / scale - wx, cy / scale - wy, #page.slots)
    local slot = type(s) == "number" and page.slots[s]
    local i = slot and (slot.single and 1 or math.min(k, #slot.ranks))
    local lit = slot and slot.pieces[i]
    if deco.lit ~= lit then
        ClearLit()
        if lit then
            for _, piece in ipairs(slot.pieces) do Paint(piece, page, piece == lit or "col") end
            LightIcon(slot.icons[i], page, true)
            deco.lit, deco.litIcon, deco.litSlot, deco.litPage = lit, slot.icons[i], slot, page
        end
    end
    -- Apuntando fuera (soltar = cancelar) la rueda entera se apaga: se ve que no vas a lanzar nada.
    page:SetAlpha(s == "out" and PAGE_OUT or 1)
    -- El texto va al lado contrario del ratón (abajo si apuntas arriba y al revés), para que la
    -- mano no lo tape; con un margen para que no baile al cruzar la horizontal.
    local dy = cy / scale - wy
    if dy < -DEADZONE and not deco.labelUp then
        deco.labelUp = true
        deco.label:ClearAllPoints()
        deco.label:SetPoint("BOTTOM", deco, "CENTER", 0, Edge(bands) + LABEL_GAP)
    elseif dy > DEADZONE and deco.labelUp then
        deco.labelUp = false
        deco.label:ClearAllPoints()
        deco.label:SetPoint("TOP", deco, "CENTER", 0, -(Edge(bands) + LABEL_GAP))
    end
    if not slot then
        if s == "out" then deco.label:SetTextColor(1, 0.55, 0.5) else deco.label:SetTextColor(1, 1, 1) end
        deco.label:SetText((s == "dead" and L.WHEEL_QUICK) or (s == "out" and L.WHEEL_CANCEL) or "")
        return
    end
    deco.label:SetTextColor(Whiten(TINTS[page.letter], 0.45))
    local r = slot.ranks[i]
    local name = ns.SpellName(r.id) or tostring(r.id)
    deco.label:SetText(slot.single and name or L.WHEEL_SLICE:format(name, r.rank))
end

-- Remarco del objetivo: borde dorado alrededor del marco.
-- Marcos nuestros anclados al de Blizzard: solo pintan, así que valen en combate.
local target
local function BuildTarget()
    target = CreateFrame("Frame", nil, UIParent)
    target:SetFrameStrata("DIALOG")
    target:EnableMouse(false)
    target:Hide()
    local c = TARGET_COLOR
    local function Edge(p1, p2, horizontal)
        local t = target:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(c[1], c[2], c[3], 1)
        t:SetPoint(p1)
        t:SetPoint(p2)
        if horizontal then t:SetHeight(TARGET_EDGE) else t:SetWidth(TARGET_EDGE) end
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
    target:SetPoint("TOPLEFT", host, "TOPLEFT", -TARGET_PAD, TARGET_PAD)
    target:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", TARGET_PAD, -TARGET_PAD)
    target:Show()
end

local function OnWheelShow()
    local w = header:GetAttribute("fh-w")
    deco.page = pages[w]
    -- El dibujo, a la misma escala que la rueda segura (la pone el código seguro al pulsar).
    deco:SetScale(wheel:GetScale())
    deco.letter = w
    for letter, page in pairs(pages) do
        page:SetShown(letter == w)
        page:SetAlpha(1)
    end
    ClearLit()
    deco.label:SetText("")
    deco.test:SetText(ns.TestLabel and ns.TestLabel() or "")
    -- Nombre del compañero en el centro (con su color de clase): la capa crecida lleva su unidad.
    local unit, host
    for _, o in ipairs(overlayList) do
        if o:GetAttribute("fh-big") then
            unit, host = o:GetAttribute("unit"), o:GetParent()
            break
        end
    end
    deco.unit = unit
    deco.stateAt = nil
    deco.name:SetText(unit and UnitName(unit) or "")
    local class = unit and select(2, UnitClass(unit))
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then deco.name:SetTextColor(color.r, color.g, color.b) else deco.name:SetTextColor(1, 1, 1) end
    -- No se enseña aún: lo hace RevealTick tras la mini espera (o en cuanto el ratón se mueve).
    deco:Hide()
    waiter.host = host
    waiter.since = GetTime()
    waiter.x, waiter.y = GetCursorPosition()
    waiter:Show()
end

-- Enseña el dibujo (y el remarco) si ya pasó la mini espera o el ratón se ha movido.
local function RevealTick(self)
    if not wheel:IsShown() then
        self:Hide()
        return
    end
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    local dx, dy = ((x or 0) - (self.x or 0)) / s, ((y or 0) - (self.y or 0)) / s
    if GetTime() - self.since < SHOW_DELAY and dx * dx + dy * dy < SHOW_MOVE * SHOW_MOVE then return end
    self:Hide()
    ShowTarget(self.host)
    UpdateStates()
    deco.stateAt = GetTime()
    deco:Show()
    if deco.fade then
        deco.fade:Stop()
        deco.fade:Play()
    end
end

---------------------------------------------------------------------------
-- Registro (para probar: lo lee tools/read-probe.mjs tras /reload)
---------------------------------------------------------------------------
local LOG_MAX = 300
-- Qué hechizo va en cada botón virtual ("fh" .. rueda .. dirección .. franja), para apuntar qué se
-- lanzó al soltar (lo rellena Refresh). Útil sobre todo en /fh test, donde el juego no lo lanza.
local castMap = {}

local function Log(_, event, a, b, c)
    local log = ns.db.wheelLog
    if not log then return end
    log[#log + 1] = {
        time = date("%H:%M:%S"), combat = InCombatLockdown() and true or false, event = event,
        a = a ~= nil and tostring(a) or nil, b = b ~= nil and tostring(b) or nil,
        c = c ~= nil and tostring(c) or nil,
    }
    if #log > LOG_MAX then table.remove(log, 1) end
    if ns.db.wheel.debug then ns.Print("wheel: %s %s %s %s", event, a or "", b or "", c or "") end
    if event == "pick" then
        local spell = castMap["fh" .. tostring(a) .. tostring(b) .. tostring(c)]
        if spell then
            local name = ns.SpellName(spell.id) or "?"
            Log(nil, "spell", spell.id, name, spell.rank)
            if ns.test then ns.Print(L.TEST_WOULD_CAST, name, spell.rank, spell.id) end
        end
    end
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
    bands = DefaultBands()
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
    -- Aviso del modo prueba (/fh test) encima de la rueda.
    deco.test = deco:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    deco.test:SetPoint("BOTTOM", deco, "CENTER", 0, Edge(bands) + LABEL_GAP)
    deco.test:SetTextColor(1, 0.5, 0.1)
    deco.label = deco:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    deco.label:SetPoint("TOP", deco, "CENTER", 0, -(Edge(bands) + LABEL_GAP))
    local font, fsize = deco.label:GetFont()
    if font then deco.label:SetFont(font, fsize, "OUTLINE") end
    -- Aparición rápida: crece desde el centro mientras se funde. Si el cliente no tuviera estas
    -- animaciones, la rueda sale de golpe como antes (y si solo falla la escala, se queda el fundido).
    pcall(function()
        local fade = deco:CreateAnimationGroup()
        local alpha = fade:CreateAnimation("Alpha")
        alpha:SetFromAlpha(0)
        alpha:SetToAlpha(1)
        alpha:SetDuration(FADE_IN)
        deco.fade = fade
    end)
    if deco.fade then
        pcall(function()
            local grow = deco.fade:CreateAnimation("Scale")
            grow:SetScaleFrom(GROW_FROM, GROW_FROM)
            grow:SetScaleTo(1, 1)
            grow:SetOrigin("CENTER", 0, 0)
            grow:SetDuration(GROW_TIME)
            grow:SetSmoothing("OUT")
        end)
    end
    -- Marco aparte para la mini espera: el OnUpdate de deco no corre mientras está oculto.
    waiter = CreateFrame("Frame", nil, UIParent)
    waiter:Hide()
    waiter:SetScript("OnUpdate", RevealTick)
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
        waiter:Hide()
        deco:Hide()
        target:Hide()
    end)

    local code = CLICK
        :gsub("REFSIDE", tostring(REFSIDE))
        :gsub("MINSCALE", tostring(MINSCALE))
        :gsub("DZ2", tostring(DEADZONE * DEADZONE))
        :gsub("AUTOHIDE", tostring(AUTOHIDE))
        :gsub("TOPLEVEL", "500")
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

-- Cuántas franjas tiene la rueda: el general o, si algún hechizo visible pide más, ese.
local function WantedBands(layout)
    local n = DefaultBands()
    for _, w in ipairs(WHEELS) do
        for _, lead in ipairs(layout[w.key] or {}) do
            local own = layout.ranks[lead]
            if own and own > n and not layout.hidden[lead] then n = own end
        end
    end
    return n
end

-- Tamaño de la rueda y franjas (Javi, 2026-12-01: sin /reload). La rueda segura solo se puede
-- cambiar fuera de combate; lo que decide el código seguro va en atributos de la cabecera.
local function ApplyGeometry(n)
    bands = n
    outer = Edge(bands) + MARGIN
    local size = outer * 2
    wheel:SetSize(size, size)
    header:SetAttribute("fh-nb", bands)
    for i = 1, 5 do header:SetAttribute("fh-e" .. i, Edge(i) * Edge(i)) end
    header:SetAttribute("fh-out2", outer * outer)
    local uscale = math.max(0.6, math.min(1.5, tonumber(ns.db.wheel.scale) or 1))
    header:SetAttribute("fh-uscale", uscale)
    -- La capa crecida tiene que tapar la rueda entera, también agrandada.
    header:SetAttribute("fh-bigsize", math.ceil(size * 2 * uscale))
    deco.test:ClearAllPoints()
    deco.test:SetPoint("BOTTOM", deco, "CENTER", 0, Edge(bands) + LABEL_GAP)
    deco.label:ClearAllPoints()
    deco.label:SetPoint("TOP", deco, "CENTER", 0, -(Edge(bands) + LABEL_GAP))
    deco.labelUp = false
end

-- Botones virtuales y dibujo según los hechizos que conoces. Fuera de combate.
local function Refresh()
    castMap = {}
    local layout, byLead = ns.WheelLayout()
    ApplyGeometry(WantedBands(layout))
    for _, def in ipairs(WHEELS) do
        local slots = SlotsFor(def.key, layout, byLead)
        local any = false
        for s = 1, MAXDIR do
            local slot = slots[s]
            if slot then any = true end
            -- Hasta 5 siempre: si bajan las franjas, las que sobran se borran.
            for k = 1, 5 do
                local id
                if slot and k <= bands then
                    local r = slot.ranks[slot.single and 1 or math.min(k, #slot.ranks)]
                    id = r.id
                    castMap["fh" .. def.letter .. s .. k] = r
                end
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
    -- Teclas: la N-ésima tecla lanza su hechizo (rango más alto que conozcas) con el botón "fhkN".
    local keys = ns.KeyBindings()
    for i = 1, math.max(#keys, header:GetAttribute("fh-kn") or 0) do
        local k = keys[i]
        local id = k and ns.KeySpell(k)
        header:SetAttribute("fh-k" .. i, (k and id) and k.key or nil)
        virtual["*type-fhk" .. i] = id and "spell" or false
        virtual["*spell-fhk" .. i] = id or false
        virtual["type-fhk" .. i] = id and "spell" or false
        virtual["spell-fhk" .. i] = id or false
    end
    header:SetAttribute("fh-kn", #keys)
    for _, o in ipairs(overlayList) do ApplyVirtual(o) end
end

function ns.RefreshWheel()
    if not header then return end
    ns.RunOutOfCombat("wheel", Refresh)
end

function ns.OverlayOf(frame)
    return overlays[frame]
end

-- Qué botones lleva la capa de las asignaciones de M1. El izquierdo, nunca: en la capa el clic
-- quieto es seleccionar objetivo ("*type1" = "target") y una asignación "type1" lo taparía. Los
-- demás, solo si el cliente no los deja pasar al marco de Blizzard (entonces el derecho, sin
-- asignación, abre el menú como hacía Blizzard). Con /fh wheel off las del izquierdo vuelven a valer.
function ns.OverlayWants(button)
    return button ~= 1 and not passThrough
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
    -- Clic quieto (el código seguro lo deja pasar) = seleccionar objetivo, con cualquier modificador.
    o:SetAttribute("*type1", "target")
    -- Que el ratón siga "pasando" por el marco de Blizzard (resaltado, mouseover, tooltip) y que el
    -- clic derecho siga abriendo su menú. Si el cliente no lo tiene, la capa hace de menú.
    local okPass = o.SetPassThroughButtons and pcall(o.SetPassThroughButtons, o, unpack(PASS_BUTTONS))
    if o.SetPropagateMouseMotion then pcall(o.SetPropagateMouseMotion, o, true) end
    if passThrough == nil then passThrough = okPass and true or false end
    if passThrough then
        -- "Any": las teclas llegan como clics con el botón virtual fhkN. Los botones que pasan al
        -- marco de Blizzard (derecho, central...) no llegan a la capa, así que no cambia nada más.
        o:RegisterForClicks("AnyDown", "AnyUp")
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
    header:WrapScript(o, "OnEnter", KEYS_ON)
    header:WrapScript(o, "OnLeave", KEYS_OFF)
    header:WrapScript(o, "OnHide", KEYS_OFF)
    ApplyVirtual(o)
    o:SetShown(ns.db.wheel.enabled and true or false)
    return o
end

-- Enciende o apaga la rueda (comando y ventana de opciones). En combate, al salir.
function ns.SetWheelEnabled(on)
    ns.db.wheel.enabled = on and true or false
    local done = ns.RunOutOfCombat("wheelToggle", function()
        for _, o in ipairs(overlayList) do o:SetShown(ns.db.wheel.enabled) end
    end)
    if not done then ns.Notice(L.QUEUED) end
end

-- Para la ventana de opciones: cuántas porciones caben.
ns.WHEEL_MAXDIR = MAXDIR

-- /fh wheel [on|off]
function ns.WheelCommand(arg)
    arg = (arg or ""):lower()
    if arg == "debug" then
        ns.db.wheel.debug = not ns.db.wheel.debug
        ns.Print(L.WHEEL_DEBUG, ns.db.wheel.debug and L.ON or L.OFF)
        return
    end
    if arg == "on" or arg == "off" then ns.SetWheelEnabled(arg == "on") end
    ns.Print(L.WHEEL_STATUS, ns.db.wheel.enabled and L.ON or L.OFF, #overlayList, bands or 0,
        passThrough and L.YES or L.NO)
end
