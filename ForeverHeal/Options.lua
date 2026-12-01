-- Ventana de opciones (M2, 2026-11-30): /fh la abre; también hay entrada en Opciones > AddOns.
-- Pestañas: General (rueda sí/no, rangos por hechizo) y una por rueda (Curas / CDs / Bufos) con
-- sus hechizos: mostrar u ocultar, orden (la 1 va arriba y sigue el reloj) y pasar a otra rueda.
-- La disposición se guarda POR CLASE (Ranks.lua: ns.WheelLayout / ns.SaveLayout). Todo esto son
-- marcos normales; lo seguro (la rueda) se actualiza con ns.RefreshWheel, que en combate espera.
local _, ns = ...
local L = ns.L

-- Ventana completa (2026-12-01): rangos sin /reload (general y por hechizo), fijar el hechizo de un
-- hueco compartido, tamaño e intensidad de la rueda, avisos sí/no y mover el marco solo.
local WIDTH = 620
local ROW_H = 26
local TOP = 64              -- px desde arriba hasta el contenido (título + pestañas)
local WHEEL_NAMES = { heal = "OPT_TAB_HEAL", cd = "OPT_TAB_CD", buff = "OPT_TAB_BUFF" }

local win, tabs, general, list, keysPanel
local current = "general"
local layout, byLead        -- copia de trabajo de la disposición de la clase

local function Text(parent, template, size)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
    if size then fs:SetWidth(size) end
    fs:SetJustifyH("LEFT")
    return fs
end

local function Button(parent, label, width)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width or 100, 22)
    b:SetText(label)
    return b
end

local function Check(parent, label)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    if label then
        c.label = Text(parent)
        c.label:SetPoint("LEFT", c, "RIGHT", 4, 0)
        c.label:SetText(label)
    end
    return c
end

-- Flechas de orden: las del scroll de Blizzard; si la plantilla no existe, botones con texto.
local function Arrow(parent, up)
    local ok, b = pcall(CreateFrame, "Button", nil, parent,
        up and "UIPanelScrollUpButtonTemplate" or "UIPanelScrollDownButtonTemplate")
    if not ok or not b then b = Button(parent, up and "^" or "v", 22) end
    b:SetSize(20, 18)
    return b
end

-- Texto de ayuda al pasar el ratón (por función: algunos cambian según el estado).
local function Tip(widget, text)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(type(text) == "function" and text() or text, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Zona invisible sobre un texto para que también tenga ayuda al pasar el ratón.
local function HoverTip(parent, region, text)
    local h = CreateFrame("Frame", nil, parent)
    h:SetAllPoints(region)
    h:EnableMouse(true)
    Tip(h, text)
    return h
end

-- Repaso visual (2026-12-01): todo son texturas de color liso y textos, sin plantillas nuevas.
local function Fill(parent, layer, r, g, b, a)
    local t = parent:CreateTexture(nil, layer)
    t:SetColorTexture(r, g, b, a or 1)
    return t
end

-- Cuadradito de color (leyendas: el mismo color que se ve en el juego).
local function Swatch(parent, r, g, b)
    local t = Fill(parent, "ARTWORK", r, g, b, 1)
    t:SetSize(12, 12)
    return t
end

-- Título de sección: dorado, con una línea fina debajo. `y` = px desde arriba del panel.
local function Section(parent, y, title)
    local s = Text(parent, "GameFontNormal")
    s:SetPoint("TOPLEFT", 0, y)
    s:SetText(title)
    local line = Fill(parent, "ARTWORK", 1, 0.82, 0, 0.3)
    line:SetSize(WIDTH - 32, 1)
    line:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -3)
    return s
end

-- Cabecera de columnas de una lista: { x, clave de texto }... y una línea debajo.
local function ColumnHeader(parent, y, columns)
    for _, col in ipairs(columns) do
        local h = Text(parent, "GameFontNormalSmall")
        h:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", col[1], y)
        h:SetText(L[col[2]])
    end
    local line = Fill(parent, "ARTWORK", 1, 0.82, 0, 0.3)
    line:SetSize(WIDTH - 32, 1)
    line:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", 0, y - 3)
end

-- Color de una rueda (el de Wheel.lua); blanco si aún no estuviera publicado.
local WHEEL_LETTER = { heal = "h", cd = "c", buff = "b" }
local WHEEL_GESTURE = { heal = "OPT_G_DRAG", cd = "OPT_G_SHIFT", buff = "OPT_G_CTRL" }
local function WheelColor(key)
    local c = ns.WHEEL_TINTS and ns.WHEEL_TINTS[WHEEL_LETTER[key]]
    if c then return c[1], c[2], c[3] end
    return 1, 1, 1
end

-- Siguiente valor de una lista que da la vuelta (nil cuenta como un valor más: "auto").
local function CycleValue(values, cur, delta)
    local at = 0
    for i, v in ipairs(values) do
        if v == cur then at = i end
    end
    local n = #values + 1
    at = (at + delta) % n
    return values[at]       -- values[0] = nil = auto
end

local function KnowsAny(def)
    for _, id in ipairs(def.ids) do
        if ns.IsKnown(id) then return true end
    end
    return false
end

local function Changed()
    ns.SaveLayout(layout)
    ns.RefreshWheel()
    if InCombatLockdown() then ns.Notice(L.QUEUED) end
end

local function Reload()
    layout, byLead = ns.WheelLayout()
end

---------------------------------------------------------------------------
-- Pestaña de una rueda: lista de hechizos
---------------------------------------------------------------------------
local rows = {}
local LIST_TOP = 44         -- px desde arriba del contenido hasta la primera fila (ayuda + cabecera)
local Redraw

local function Move(lead, wheelKey, delta)
    local t = layout[wheelKey]
    for i, l in ipairs(t) do
        if l == lead then
            local j = i + delta
            if j >= 1 and j <= #t then
                t[i], t[j] = t[j], t[i]
                Changed()
                Redraw()
            end
            return
        end
    end
end

local function SendTo(lead, from, to)
    for i, l in ipairs(layout[from]) do
        if l == lead then
            table.remove(layout[from], i)
            break
        end
    end
    table.insert(layout[to], lead)
    Changed()
    Redraw()
end

local function NewRow(i)
    local r = CreateFrame("Frame", nil, list)
    r:SetSize(WIDTH - 24, ROW_H)
    r:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * ROW_H)
    -- Filas alternas con fondo suave: se sigue mejor la fila hasta los botones de la derecha.
    if i % 2 == 0 then Fill(r, "BACKGROUND", 1, 1, 1, 0.05):SetAllPoints(r) end
    r.show = Check(r)
    r.show:SetPoint("LEFT", 0, 0)
    Tip(r.show, L.OPT_SHOW_TIP)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", r.show, "RIGHT", 4, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = Text(r, "GameFontHighlight", 150)
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetWordWrap(false)
    r.pos = Text(r, "GameFontNormalSmall", 54)
    r.pos:SetPoint("LEFT", r.name, "RIGHT", 4, 0)
    HoverTip(r, r.pos, function() return r.posTip or "" end)
    r.up = Arrow(r, true)
    r.up:SetPoint("LEFT", r.pos, "RIGHT", 2, 0)
    Tip(r.up, L.OPT_UP_TIP)
    r.down = Arrow(r, false)
    r.down:SetPoint("LEFT", r.up, "RIGHT", 2, 0)
    Tip(r.down, L.OPT_DOWN_TIP)
    -- Rangos de este hechizo (clic = más, clic derecho = menos; tras el 5 vuelve a "auto").
    r.ranks = Button(r, "", 88)
    r.ranks:SetPoint("LEFT", r.down, "RIGHT", 6, 0)
    r.ranks:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    Tip(r.ranks, L.OPT_RANKS_TIP)
    -- Hueco compartido (Curación inferior / Curar...): automático o fijar uno.
    r.pick = Button(r, "", 58)
    r.pick:SetPoint("LEFT", r.ranks, "RIGHT", 2, 0)
    r.pick:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.to1 = Button(r, "", 64)
    r.to1:SetPoint("LEFT", r.pick, "RIGHT", 6, 0)
    Tip(r.pick, function() return r.pickTip or "" end)
    r.to2 = Button(r, "", 64)
    r.to2:SetPoint("LEFT", r.to1, "RIGHT", 2, 0)
    Tip(r.to1, function() return r.to1Tip or "" end)
    Tip(r.to2, function() return r.to2Tip or "" end)
    -- Ratón sobre el icono o el nombre: descripción del hechizo (la del juego, ya traducida).
    r.hover = CreateFrame("Frame", nil, r)
    r.hover:SetPoint("TOPLEFT", r.icon, "TOPLEFT")
    r.hover:SetPoint("BOTTOMRIGHT", r.name, "BOTTOMRIGHT")
    r.hover:EnableMouse(true)
    r.hover:SetScript("OnEnter", function(self)
        if not r.spellID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetSpellByID, GameTooltip, r.spellID)
        GameTooltip:Show()
    end)
    r.hover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
end

local function DrawWheel(wheelKey)
    local leads = layout[wheelKey]
    local others = {}
    for _, w in ipairs(ns.WHEEL_KEYS) do
        if w ~= wheelKey then others[#others + 1] = w end
    end
    local slot = 0
    for i, lead in ipairs(leads) do
        local r = rows[i] or NewRow(i)
        local group = byLead[lead]
        local pick = layout.pick[lead]
        local def, known = ns.ActiveDef(group, pick)
        local onWheel = known     -- lo que hace la rueda (con el fijado sin aprender, va el automático)
        -- Con un hechizo fijado se enseña ese, aunque aún no lo conozcas (la rueda, mientras tanto,
        -- sigue con el automático).
        for _, d in ipairs(group.defs) do
            if d.key == pick then def, known = d, KnowsAny(d) end
        end
        local hidden = layout.hidden[lead]
        local id = def.ids[#def.ids]
        r.spellID = id
        r.icon:SetTexture(C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
            or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.icon:SetDesaturated(not known or hidden)
        r.name:SetText(ns.SpellName(id) or def.key)
        if known then r.name:SetTextColor(1, 1, 1) else r.name:SetTextColor(0.55, 0.55, 0.55) end
        -- Posición en la rueda: solo cuentan los que conoces y no están ocultos (como en la rueda).
        if hidden then
            r.pos:SetText(L.OPT_HIDDEN)
            r.posTip = L.OPT_HIDDEN_TIP
        elseif not onWheel then
            r.pos:SetText(L.OPT_UNKNOWN)
            r.posTip = L.OPT_UNKNOWN_TIP
        else
            slot = slot + 1
            local fits = slot <= ns.WHEEL_MAXDIR
            r.pos:SetText(fits and ("#" .. slot) or L.OPT_NO_ROOM)
            r.posTip = fits and L.OPT_POS_TIP:format(slot) or L.OPT_NO_ROOM_TIP:format(ns.WHEEL_MAXDIR)
        end
        r.show:SetChecked(not hidden)
        r.show:SetScript("OnClick", function(self)
            layout.hidden[lead] = (not self:GetChecked()) or nil
            Changed()
            Redraw()
        end)
        -- Rangos: solo si el hueco tiene algún hechizo con más de un rango.
        local multi = false
        for _, d in ipairs(group.defs) do
            if #d.ids > 1 then multi = true end
        end
        local own = layout.ranks[lead]
        r.ranks:SetShown(multi)
        r.ranks:SetText(own and L.OPT_RANKS_N:format(own) or L.OPT_RANKS_AUTO)
        r.ranks:SetScript("OnClick", function(_, button)
            layout.ranks[lead] = CycleValue({ 1, 2, 3, 4, 5 }, own, button == "RightButton" and -1 or 1)
            Changed()
            Redraw()
        end)
        -- Hechizo del hueco: solo si hay más de uno.
        r.pick:SetShown(#group.defs > 1)
        if #group.defs > 1 then
            local keys, names = {}, {}
            for _, d in ipairs(group.defs) do
                keys[#keys + 1] = d.key
                names[#names + 1] = ns.SpellName(d.ids[#d.ids]) or d.key
            end
            r.pick:SetText(pick and L.OPT_PICK_FIXED or L.OPT_PICK_AUTO)
            r.pickTip = L.OPT_PICK_TIP:format(table.concat(names, " / "))
            r.pick:SetScript("OnClick", function(_, button)
                layout.pick[lead] = CycleValue(keys, pick, button == "RightButton" and -1 or 1)
                Changed()
                Redraw()
            end)
        end
        r.up:SetEnabled(i > 1)
        r.down:SetEnabled(i < #leads)
        r.up:SetScript("OnClick", function() Move(lead, wheelKey, -1) end)
        r.down:SetScript("OnClick", function() Move(lead, wheelKey, 1) end)
        r.to1:SetText(L.OPT_MOVE_TO:format(L[WHEEL_NAMES[others[1]]]))
        r.to2:SetText(L.OPT_MOVE_TO:format(L[WHEEL_NAMES[others[2]]]))
        r.to1Tip = L.OPT_MOVE_TIP:format(L[WHEEL_NAMES[others[1]]])
        r.to2Tip = L.OPT_MOVE_TIP:format(L[WHEEL_NAMES[others[2]]])
        r.to1:SetScript("OnClick", function() SendTo(lead, wheelKey, others[1]) end)
        r.to2:SetScript("OnClick", function() SendTo(lead, wheelKey, others[2]) end)
        r:Show()
    end
    for i = #leads + 1, #rows do rows[i]:Hide() end
    list.empty:SetShown(#leads == 0)
    list.empty:SetText(next(byLead) and L.OPT_EMPTY_WHEEL or L.OPT_NO_CLASS)
    return #leads
end

---------------------------------------------------------------------------
-- Pestaña General
---------------------------------------------------------------------------
-- Una fila «etiqueta ... [-] valor [+]» (rangos, tamaño, intensidad). Los botones quedan en columna;
-- `tip` = el detalle, al pasar el ratón por la etiqueta o por los botones. `y` = px desde arriba.
local STEP_X = 250
local function Stepper(parent, y, label, tip, onDelta)
    local s = {}
    s.label = Text(parent, "GameFontHighlight", STEP_X - 16)
    s.label:SetPoint("TOPLEFT", 6, y - 5)
    s.label:SetText(label)
    s.minus = Button(parent, "-", 26)
    s.minus:SetPoint("TOPLEFT", STEP_X, y)
    s.value = Text(parent, "GameFontNormal", 54)
    s.value:SetJustifyH("CENTER")
    s.value:SetPoint("LEFT", s.minus, "RIGHT", 2, 0)
    s.plus = Button(parent, "+", 26)
    s.plus:SetPoint("LEFT", s.value, "RIGHT", 2, 0)
    s.minus:SetScript("OnClick", function() onDelta(-1) end)
    s.plus:SetScript("OnClick", function() onDelta(1) end)
    HoverTip(parent, s.label, tip)
    Tip(s.minus, tip)
    Tip(s.plus, tip)
    return s
end

-- Línea de ayuda corta, en gris claro (los títulos dorados mandan; el detalle va en los tooltips).
local function Help(parent, x, y, text)
    local h = Text(parent, "GameFontHighlightSmall", WIDTH - 40 - x)
    h:SetPoint("TOPLEFT", x, y)
    h:SetTextColor(0.75, 0.75, 0.75)
    h:SetText(text)
    return h
end

-- Una casilla del esquema de gestos: color de la rueda + gesto + lo que abre.
local function Gesture(parent, x, y, r, g, b, gesture, target)
    local sw = Swatch(parent, r, g, b)
    sw:SetPoint("TOPLEFT", x, y - 1)
    local t = Text(parent)
    t:SetPoint("LEFT", sw, "RIGHT", 6, 0)
    t:SetText(gesture .. ":")
    local to = Text(parent)
    to:SetPoint("LEFT", t, "RIGHT", 5, 0)
    to:SetText(target)
    to:SetTextColor(r, g, b)
end

-- Una entrada de la leyenda de avisos: muestra de color (o icono) + texto, una detrás de otra.
local function Legend(parent, prev, y, text, r, g, b, icon)
    local sw
    if icon then
        sw = parent:CreateTexture(nil, "ARTWORK")
        sw:SetTexture(icon)
        sw:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        sw:SetSize(14, 14)
    else
        sw = Swatch(parent, r, g, b)
    end
    if prev then sw:SetPoint("LEFT", prev, "RIGHT", 18, 0) else sw:SetPoint("TOPLEFT", 30, y) end
    local t = Text(parent, "GameFontHighlightSmall")
    t:SetPoint("LEFT", sw, "RIGHT", 5, 0)
    t:SetText(text)
    return t
end

-- Aplica un cambio de la rueda (en combate, al salir) y repinta la ventana.
local function WheelChanged()
    ns.RefreshWheel()
    if InCombatLockdown() then ns.Notice(L.QUEUED) end
    Redraw()
end

local SCALE_MIN, SCALE_MAX = 0.6, 1.5
local TINT_MIN, TINT_MAX = 0.5, 2.0
local GENERAL_H = 502       -- alto del contenido de General (todo va a `y` fija: ver BuildGeneral)

local function Pct(v)
    return math.floor(v * 100 + 0.5)
end

-- General va en cuatro secciones con título. Todo se coloca a una `y` fija desde arriba (las ayudas
-- son de una línea), así el alto de la ventana se sabe sin medir.
local function BuildGeneral()
    general = CreateFrame("Frame", nil, win)
    general:SetPoint("TOPLEFT", 16, -TOP)
    general:SetPoint("BOTTOMRIGHT", -16, 16)
    local cfg = ns.db.wheel

    -- 1) Rueda: encenderla, qué gesto abre cada una y cuántos rangos enseña.
    Section(general, 0, L.OPT_SEC_WHEEL)
    general.enabled = Check(general, L.OPT_ENABLED)
    general.enabled:SetPoint("TOPLEFT", 0, -22)
    general.enabled:SetScript("OnClick", function(self) ns.SetWheelEnabled(self:GetChecked()) end)
    Tip(general.enabled, L.OPT_ENABLED_TIP)
    for i, key in ipairs(ns.WHEEL_KEYS) do
        local r, g, b = WheelColor(key)
        Gesture(general, i == 2 and 300 or 30, i == 3 and -70 or -52, r, g, b,
            L[WHEEL_GESTURE[key]], L[WHEEL_NAMES[key]])
    end
    Gesture(general, 300, -70, 0.7, 0.7, 0.7, L.OPT_G_CLICK, L.OPT_G_SELECT)
    Help(general, 30, -90, L.OPT_G_ALT)

    -- Rangos por defecto: se aplican al momento (la rueda se rehace; en combate, al salir).
    general.bands = Stepper(general, -112, L.OPT_BANDS, L.OPT_BANDS_TIP, function(delta)
        cfg.bands = math.max(1, math.min(5, (tonumber(cfg.bands) or 3) + delta))
        WheelChanged()
    end)
    Help(general, 6, -138, L.OPT_BANDS_HELP)

    -- 2) Aspecto de la rueda.
    Section(general, -166, L.OPT_SEC_LOOK)
    general.scale = Stepper(general, -190, L.OPT_SCALE, L.OPT_SCALE_TIP, function(delta)
        local v = (tonumber(cfg.scale) or 1) + delta * 0.1
        cfg.scale = math.max(SCALE_MIN, math.min(SCALE_MAX, math.floor(v * 10 + 0.5) / 10))
        WheelChanged()
    end)
    general.tint = Stepper(general, -216, L.OPT_TINT, L.OPT_TINT_TIP, function(delta)
        local v = (tonumber(cfg.tint) or 1) + delta * 0.25
        cfg.tint = math.max(TINT_MIN, math.min(TINT_MAX, v))
        WheelChanged()
    end)
    general.states = Check(general, L.OPT_STATES)
    general.states:SetPoint("TOPLEFT", 0, -244)
    general.states:SetScript("OnClick", function(self)
        cfg.states = self:GetChecked() and true or false
    end)
    Tip(general.states, L.OPT_STATES_TIP)
    -- Leyenda con los colores de verdad (los de Wheel.lua).
    local tints = ns.STATE_TINTS or {}
    local range, mana = tints.range or { 1, 0.3, 0.3 }, tints.mana or { 0.3, 0.3, 0.8 }
    local last = Legend(general, nil, -274, L.OPT_ST_RANGE, range[1], range[2], range[3])
    last = Legend(general, last, nil, L.OPT_ST_MANA, mana[1], mana[2], mana[3])
    last = Legend(general, last, nil, L.OPT_ST_UNUSABLE, 0.45, 0.45, 0.45)
    Legend(general, last, nil, L.OPT_ST_CD, nil, nil, nil, "Interface\\Icons\\INV_Misc_PocketWatch_01")
    general.minimap = Check(general, L.OPT_MINIMAP)
    general.minimap:SetPoint("TOPLEFT", 0, -300)
    general.minimap:SetScript("OnClick", function(self) ns.SetMinimapShown(self:GetChecked()) end)

    -- 3) Marco solo.
    Section(general, -332, L.OPT_SEC_SOLO)
    general.solo = Check(general, L.OPT_SOLO)
    general.solo:SetPoint("TOPLEFT", 0, -354)
    general.solo:SetScript("OnClick", function(self)
        ns.SetSoloEnabled(self:GetChecked())
        Redraw()
    end)
    Help(general, 30, -380, L.OPT_SOLO_HELP)
    general.soloMove = Button(general, "", 150)
    general.soloMove:SetPoint("TOPLEFT", 30, -398)
    general.soloMove:SetScript("OnClick", function()
        ns.ToggleSoloMove()
        Redraw()
    end)
    Tip(general.soloMove, L.OPT_SOLO_MOVE_TIP)
    general.soloReset = Button(general, L.OPT_SOLO_RESET, 150)
    general.soloReset:SetPoint("LEFT", general.soloMove, "RIGHT", 6, 0)
    general.soloReset:SetScript("OnClick", function() ns.ResetSoloPosition() end)

    -- 4) Restablecer: hechizos, orden, rangos propios y hechizos fijados de la clase.
    Section(general, -436, L.OPT_SEC_RESET)
    general.reset = Button(general, L.OPT_RESET, 240)
    general.reset:SetPoint("TOPLEFT", 6, -460)
    general.reset:SetScript("OnClick", function()
        ns.ResetLayout()
        Reload()
        ns.RefreshWheel()
        if InCombatLockdown() then ns.Notice(L.QUEUED) end
        Redraw()
    end)
    Help(general, 6, -488, L.OPT_RESET_HELP)
end

local function SetStepper(s, text, value, min, max)
    s.value:SetText(text)
    s.minus:SetEnabled(value > min + 0.001)
    s.plus:SetEnabled(value < max - 0.001)
end

local function DrawGeneral()
    local cfg = ns.db.wheel
    general.enabled:SetChecked(cfg.enabled and true or false)
    local bands = math.max(1, math.min(5, tonumber(cfg.bands) or 3))
    SetStepper(general.bands, tostring(bands), bands, 1, 5)
    local scale = tonumber(cfg.scale) or 1
    SetStepper(general.scale, Pct(scale) .. "%", scale, SCALE_MIN, SCALE_MAX)
    local tint = tonumber(cfg.tint) or 1
    SetStepper(general.tint, Pct(tint) .. "%", tint, TINT_MIN, TINT_MAX)
    general.states:SetChecked(cfg.states ~= false)
    general.minimap:SetChecked(not (ns.db.minimap and ns.db.minimap.hide))
    local soloOn = ns.db.solo and ns.db.solo.enabled and true or false
    general.solo:SetChecked(soloOn)
    general.soloMove:SetText(ns.SoloMoving() and L.OPT_SOLO_LOCK or L.OPT_SOLO_MOVE)
    general.soloMove:SetEnabled(soloOn)
    general.soloReset:SetEnabled(soloOn)
end

---------------------------------------------------------------------------
-- Pestaña Teclas (M4): tecla con el ratón sobre el marco = hechizo
---------------------------------------------------------------------------
local keyRows = {}
local KEYS_TOP = 58         -- px desde arriba del panel hasta la primera fila (ayuda + cabecera)
local capturing             -- fila que espera una tecla
local MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true }

local function KeysChanged()
    ns.RefreshWheel()
    if InCombatLockdown() then ns.Notice(L.QUEUED) end
    Redraw()
end

local function StopCapture()
    if capturing then
        capturing.keyBtn:EnableKeyboard(false)
        capturing.keyBtn:SetScript("OnKeyDown", nil)
        capturing = nil
    end
end

-- Formato de WoW: modificadores en orden ALT, CTRL, SHIFT ("ALT-SHIFT-Q").
local function KeyName(key)
    local mods = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
        .. (IsShiftKeyDown() and "SHIFT-" or "")
    return mods .. key
end

local function StartCapture(row, entry)
    StopCapture()
    -- En combate el juego no deja que un addon se quede con el teclado.
    if InCombatLockdown() then ns.Notice(L.OPT_KEYS_COMBAT) return end
    capturing = row
    row.keyBtn:SetText(L.OPT_KEY_PRESS)
    row.keyBtn:EnableKeyboard(true)
    if row.keyBtn.SetPropagateKeyboardInput then row.keyBtn:SetPropagateKeyboardInput(false) end
    row.keyBtn:SetScript("OnKeyDown", function(_, key)
        if MODIFIER_KEYS[key] then return end
        StopCapture()
        if key ~= "ESCAPE" then
            local name = KeyName(key)
            -- Una tecla, un hechizo: si ya la tenía otra fila, se la quita.
            for _, other in ipairs(ns.KeyBindings()) do
                if other ~= entry and other.key == name then other.key = nil end
            end
            entry.key = name
        end
        KeysChanged()
    end)
end

local function NewKeyRow(i)
    local r = CreateFrame("Frame", nil, keysPanel)
    r:SetSize(WIDTH - 32, ROW_H)
    r:SetPoint("TOPLEFT", keysPanel.rows, "TOPLEFT", 0, -(i - 1) * ROW_H)
    if i % 2 == 0 then Fill(r, "BACKGROUND", 1, 1, 1, 0.05):SetAllPoints(r) end
    r.keyBtn = Button(r, "", 110)
    r.keyBtn:SetPoint("LEFT", 0, 0)
    Tip(r.keyBtn, L.OPT_KEY_TIP)
    r.prev = Button(r, "<", 24)
    r.prev:SetPoint("LEFT", r.keyBtn, "RIGHT", 8, 0)
    Tip(r.prev, L.OPT_KEY_SPELL_TIP)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", r.prev, "RIGHT", 4, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = Text(r, "GameFontHighlight", 150)
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetWordWrap(false)
    r.next = Button(r, ">", 24)
    r.next:SetPoint("LEFT", r.name, "RIGHT", 4, 0)
    Tip(r.next, L.OPT_KEY_SPELL_TIP)
    r.del = Button(r, L.OPT_KEY_REMOVE, 70)
    r.del:SetPoint("LEFT", r.next, "RIGHT", 6, 0)
    keyRows[i] = r
    return r
end

local function DrawKeys()
    local groups, byLead = ns.SpellGroups(ns.PlayerClass())
    local keys = ns.KeyBindings()
    local function Cycle(entry, delta)
        local at = 1
        for j, g in ipairs(groups) do
            if g.lead == entry.lead then at = j end
        end
        at = (at - 1 + delta) % #groups + 1
        entry.lead = groups[at].lead
        KeysChanged()
    end
    for i, entry in ipairs(keys) do
        local r = keyRows[i] or NewKeyRow(i)
        if capturing ~= r then r.keyBtn:SetText(entry.key or L.OPT_KEY_NONE) end
        r.keyBtn:SetScript("OnClick", function() StartCapture(r, entry) end)
        local group = byLead[entry.lead]
        local def, known = group and ns.ActiveDef(group, layout and layout.pick[entry.lead])
        local id = def and def.ids[#def.ids]
        r.icon:SetTexture(id and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
            or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.icon:SetDesaturated(not known)
        r.name:SetText(id and (ns.SpellName(id) or def.key) or "?")
        if known then r.name:SetTextColor(1, 1, 1) else r.name:SetTextColor(0.55, 0.55, 0.55) end
        r.prev:SetScript("OnClick", function() Cycle(entry, -1) end)
        r.next:SetScript("OnClick", function() Cycle(entry, 1) end)
        r.del:SetScript("OnClick", function()
            StopCapture()
            table.remove(keys, i)
            KeysChanged()
        end)
        r:Show()
    end
    for i = #keys + 1, #keyRows do keyRows[i]:Hide() end
    keysPanel.add:ClearAllPoints()
    keysPanel.add:SetPoint("TOPLEFT", keysPanel.rows, "TOPLEFT", 0, -#keys * ROW_H - 8)
    keysPanel.add:SetText(L.OPT_KEY_ADD:format(#keys, ns.MAX_KEYS))
    keysPanel.add:SetEnabled(#keys < ns.MAX_KEYS and #groups > 0)
    keysPanel.add:SetScript("OnClick", function()
        local entry = { lead = groups[1].lead }
        table.insert(keys, entry)
        Redraw()
        StartCapture(keyRows[#keys], entry)
    end)
    return #keys
end

local function BuildKeys()
    keysPanel = CreateFrame("Frame", nil, win)
    keysPanel:SetPoint("TOPLEFT", 16, -TOP)
    keysPanel:SetPoint("BOTTOMRIGHT", -16, 16)
    -- Dos líneas cortas: qué hace (en blanco) y lo que conviene saber (en gris).
    local what = Text(keysPanel, "GameFontHighlightSmall", WIDTH - 32)
    what:SetPoint("TOPLEFT", 0, 0)
    what:SetText(L.OPT_KEYS_HELP)
    Help(keysPanel, 0, -15, L.OPT_KEYS_HELP2)
    keysPanel.rows = CreateFrame("Frame", nil, keysPanel)
    keysPanel.rows:SetPoint("TOPLEFT", 0, -KEYS_TOP)
    keysPanel.rows:SetSize(WIDTH - 32, 10)
    ColumnHeader(keysPanel.rows, 6, { { 0, "OPT_COL_KEY" }, { 146, "OPT_COL_SPELL" } })
    keysPanel.add = Button(keysPanel, "", 160)
    keysPanel:SetScript("OnHide", StopCapture)
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
Redraw = function()
    -- La pestaña elegida, resaltada (gris parecería desactivada).
    for key, tab in pairs(tabs) do
        if key == current then tab:LockHighlight() else tab:UnlockHighlight() end
    end
    general:SetShown(current == "general")
    keysPanel:SetShown(current == "keys")
    list:SetShown(current ~= "general" and current ~= "keys")
    local height = TOP + GENERAL_H + 20
    if current == "general" then
        DrawGeneral()
    elseif current == "keys" then
        height = TOP + KEYS_TOP + DrawKeys() * ROW_H + 8 + 22 + 24   -- filas + botón de añadir
    else
        -- Una línea con el color y el gesto de esta rueda (los mismos que en General).
        list.swatch:SetColorTexture(WheelColor(current))
        list.help:SetText(L.OPT_WHEEL_HELP:format(L[WHEEL_GESTURE[current]], ns.WHEEL_MAXDIR))
        local n = DrawWheel(current)
        height = TOP + LIST_TOP + math.max(n, 2) * ROW_H + 24
    end
    win:SetHeight(math.max(240, height))
end

local function BuildWindow()
    -- Marco con plantilla de Blizzard; si no existe en este cliente, uno liso con fondo.
    local ok, f = pcall(CreateFrame, "Frame", "ForeverHealOptions", UIParent, "BasicFrameTemplateWithInset")
    if not ok or not f then
        f = CreateFrame("Frame", "ForeverHealOptions", UIParent, "BackdropTemplate")
        if f.SetBackdrop then
            f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
                edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                tile = true, tileSize = 32, edgeSize = 32, insets = { left = 8, right = 8, top = 8, bottom = 8 } })
        end
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
    end
    win = f
    f:SetSize(WIDTH, 300)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    -- Esc la cierra, como las ventanas de Blizzard.
    if UISpecialFrames then table.insert(UISpecialFrames, "ForeverHealOptions") end

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOP", 0, -6)
    title:SetText(L.OPT_TITLE)

    tabs = {}
    local prev
    for _, def in ipairs({ { "general", "OPT_TAB_GENERAL" }, { "heal", "OPT_TAB_HEAL" },
        { "cd", "OPT_TAB_CD" }, { "buff", "OPT_TAB_BUFF" }, { "keys", "OPT_TAB_KEYS" } }) do
        local key = def[1]
        local b = Button(f, L[def[2]], 84)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", 16, -30) end
        b:SetScript("OnClick", function()
            current = key
            Redraw()
        end)
        -- Curas, CDs y Bufos llevan debajo una rayita del color de su rueda.
        if WHEEL_LETTER[key] then
            local r, g, bl = WheelColor(key)
            local bar = Fill(b, "OVERLAY", r, g, bl, 0.9)
            bar:SetHeight(2)
            bar:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 6, -1)
            bar:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", -6, -1)
        end
        tabs[key] = b
        prev = b
    end

    BuildGeneral()
    BuildKeys()
    list = CreateFrame("Frame", nil, f)
    list:SetPoint("TOPLEFT", 16, -(TOP + LIST_TOP))
    list:SetSize(WIDTH - 24, 10)
    -- Encima de las filas: una línea de ayuda con el color de la rueda y la cabecera de columnas.
    list.swatch = Swatch(list, 1, 1, 1)
    list.swatch:SetPoint("TOPLEFT", 0, LIST_TOP)
    list.help = Text(list, "GameFontHighlightSmall", WIDTH - 54)
    list.help:SetPoint("LEFT", list.swatch, "RIGHT", 6, 0)
    HoverTip(list, list.help, L.OPT_WHEEL_TIP)
    -- Las x de cada columna son las de NewRow.
    ColumnHeader(list, 6, { { 0, "OPT_COL_SHOW" }, { 54, "OPT_COL_SPELL" }, { 208, "OPT_COL_POS" },
        { 264, "OPT_COL_ORDER" }, { 312, "OPT_COL_RANKS" }, { 402, "OPT_COL_SLOT" },
        { 466, "OPT_COL_MOVE" } })
    list.empty = Text(list, "GameFontDisable", WIDTH - 40)
    list.empty:SetPoint("TOPLEFT", 4, -4)
    f:SetScript("OnShow", function()
        Reload()
        Redraw()
    end)
end

function ns.OpenOptions()
    if not win then BuildWindow() end
    if win:IsShown() then
        win:Hide()
    else
        win:Show()
    end
end

-- Entrada en Opciones > AddOns del juego: una página con un botón que abre la ventana. Si el
-- cliente no tiene ninguno de los dos menús, no pasa nada: queda /fh.
function ns.BuildOptionsPanel()
    local panel = CreateFrame("Frame")
    panel.name = "ForeverHeal"
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("ForeverHeal")
    local desc = Text(panel, "GameFontHighlight", 520)
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetText(L.OPT_PANEL_DESC)
    local open = Button(panel, L.OPT_OPEN, 200)
    open:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -12)
    open:SetScript("OnClick", function()
        if not (win and win:IsShown()) then ns.OpenOptions() end
    end)
    pcall(function()
        if Settings and Settings.RegisterCanvasLayoutCategory then
            local category = Settings.RegisterCanvasLayoutCategory(panel, "ForeverHeal")
            Settings.RegisterAddOnCategory(category)
        elseif InterfaceOptions_AddCategory then
            InterfaceOptions_AddCategory(panel)
        end
    end)
end
