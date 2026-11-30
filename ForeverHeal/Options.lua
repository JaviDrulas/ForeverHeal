-- Ventana de opciones (M2, 2026-11-30): /fh la abre; también hay entrada en Opciones > AddOns.
-- Pestañas: General (rueda sí/no, rangos por hechizo) y una por rueda (Curas / CDs / Bufos) con
-- sus hechizos: mostrar u ocultar, orden (la 1 va arriba y sigue el reloj) y pasar a otra rueda.
-- La disposición se guarda POR CLASE (Ranks.lua: ns.WheelLayout / ns.SaveLayout). Todo esto son
-- marcos normales; lo seguro (la rueda) se actualiza con ns.RefreshWheel, que en combate espera.
local _, ns = ...
local L = ns.L

local WIDTH = 470
local ROW_H = 26
local TOP = 64              -- px desde arriba hasta el contenido (título + pestañas)
local WHEEL_NAMES = { heal = "OPT_TAB_HEAL", cd = "OPT_TAB_CD", buff = "OPT_TAB_BUFF" }

local win, tabs, general, list, keysPanel
local current = "general"
local layout, byLead        -- copia de trabajo de la disposición de la clase
local pendingBands          -- rangos elegidos en la ventana (se aplican al recargar)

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

local function Changed()
    ns.SaveLayout(layout)
    ns.RefreshWheel()
    if InCombatLockdown() then ns.Print(L.QUEUED) end
end

local function Reload()
    layout, byLead = ns.WheelLayout()
end

---------------------------------------------------------------------------
-- Pestaña de una rueda: lista de hechizos
---------------------------------------------------------------------------
local rows = {}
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
    r.show = Check(r)
    r.show:SetPoint("LEFT", 0, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", r.show, "RIGHT", 4, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = Text(r, "GameFontHighlight", 170)
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetWordWrap(false)
    r.pos = Text(r, "GameFontNormalSmall", 54)
    r.pos:SetPoint("LEFT", r.name, "RIGHT", 4, 0)
    r.up = Arrow(r, true)
    r.up:SetPoint("LEFT", r.pos, "RIGHT", 2, 0)
    r.down = Arrow(r, false)
    r.down:SetPoint("LEFT", r.up, "RIGHT", 2, 0)
    r.to1 = Button(r, "", 64)
    r.to1:SetPoint("LEFT", r.down, "RIGHT", 6, 0)
    r.to2 = Button(r, "", 64)
    r.to2:SetPoint("LEFT", r.to1, "RIGHT", 2, 0)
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
        local def, known = ns.ActiveDef(byLead[lead])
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
        elseif not known then
            r.pos:SetText(L.OPT_UNKNOWN)
        else
            slot = slot + 1
            r.pos:SetText(slot <= ns.WHEEL_MAXDIR and ("#" .. slot) or L.OPT_NO_ROOM)
        end
        r.show:SetChecked(not hidden)
        r.show:SetScript("OnClick", function(self)
            layout.hidden[lead] = (not self:GetChecked()) or nil
            Changed()
            Redraw()
        end)
        r.up:SetEnabled(i > 1)
        r.down:SetEnabled(i < #leads)
        r.up:SetScript("OnClick", function() Move(lead, wheelKey, -1) end)
        r.down:SetScript("OnClick", function() Move(lead, wheelKey, 1) end)
        r.to1:SetText(L.OPT_MOVE_TO:format(L[WHEEL_NAMES[others[1]]]))
        r.to2:SetText(L.OPT_MOVE_TO:format(L[WHEEL_NAMES[others[2]]]))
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
local function BuildGeneral()
    general = CreateFrame("Frame", nil, win)
    general:SetPoint("TOPLEFT", 16, -TOP)
    general:SetPoint("BOTTOMRIGHT", -16, 16)

    general.enabled = Check(general, L.OPT_ENABLED)
    general.enabled:SetPoint("TOPLEFT", 0, 0)
    general.enabled:SetScript("OnClick", function(self) ns.SetWheelEnabled(self:GetChecked()) end)

    general.controls = Text(general, "GameFontNormalSmall", WIDTH - 40)
    general.controls:SetPoint("TOPLEFT", general.enabled, "BOTTOMLEFT", 4, -4)
    general.controls:SetText(L.OPT_CONTROLS)

    general.bandsLabel = Text(general)
    general.bandsLabel:SetPoint("TOPLEFT", general.controls, "BOTTOMLEFT", 0, -18)
    general.minus = Button(general, "-", 26)
    general.minus:SetPoint("LEFT", general.bandsLabel, "RIGHT", 10, 0)
    general.plus = Button(general, "+", 26)
    general.plus:SetPoint("LEFT", general.minus, "RIGHT", 2, 0)
    local function Bands(delta)
        pendingBands = math.max(1, math.min(5, pendingBands + delta))
        ns.db.wheel.bands = pendingBands
        Redraw()
    end
    general.minus:SetScript("OnClick", function() Bands(-1) end)
    general.plus:SetScript("OnClick", function() Bands(1) end)
    general.bandsHelp = Text(general, "GameFontNormalSmall", WIDTH - 40)
    general.bandsHelp:SetPoint("TOPLEFT", general.bandsLabel, "BOTTOMLEFT", 0, -6)
    general.bandsHelp:SetText(L.OPT_BANDS_HELP)
    general.reload = Button(general, L.OPT_RELOAD, 150)
    general.reload:SetPoint("TOPLEFT", general.bandsHelp, "BOTTOMLEFT", 0, -8)
    general.reload:SetScript("OnClick", function() ReloadUI() end)
    general.reloadNote = Text(general, "GameFontNormalSmall", WIDTH - 210)
    general.reloadNote:SetPoint("LEFT", general.reload, "RIGHT", 8, 0)
    general.reloadNote:SetText(L.OPT_RELOAD_NOTE)
    general.reloadNote:SetTextColor(1, 0.82, 0)

    general.reset = Button(general, L.OPT_RESET, 220)
    general.reset:SetPoint("TOPLEFT", general.reload, "BOTTOMLEFT", 0, -26)
    general.reset:SetScript("OnClick", function()
        ns.ResetLayout()
        Reload()
        ns.RefreshWheel()
        if InCombatLockdown() then ns.Print(L.QUEUED) end
        ns.Print(L.OPT_RESET_DONE)
        Redraw()
    end)
    general.resetHelp = Text(general, "GameFontNormalSmall", WIDTH - 40)
    general.resetHelp:SetPoint("TOPLEFT", general.reset, "BOTTOMLEFT", 0, -6)
    general.resetHelp:SetText(L.OPT_RESET_HELP)

    general.solo = Check(general, L.OPT_SOLO)
    general.solo:SetPoint("TOPLEFT", general.resetHelp, "BOTTOMLEFT", -4, -18)
    general.solo:SetScript("OnClick", function(self) ns.SetSoloEnabled(self:GetChecked()) end)
    general.soloHelp = Text(general, "GameFontNormalSmall", WIDTH - 40)
    general.soloHelp:SetPoint("TOPLEFT", general.solo, "BOTTOMLEFT", 4, -4)
    general.soloHelp:SetText(L.OPT_SOLO_HELP)
end

local function DrawGeneral()
    general.enabled:SetChecked(ns.db.wheel.enabled and true or false)
    general.solo:SetChecked(ns.db.solo and ns.db.solo.enabled and true or false)
    general.bandsLabel:SetText(L.OPT_BANDS:format(pendingBands))
    general.minus:SetEnabled(pendingBands > 1)
    general.plus:SetEnabled(pendingBands < 5)
    local needReload = ns.WheelBands() and pendingBands ~= ns.WheelBands()
    general.reload:SetShown(needReload and true or false)
    general.reloadNote:SetShown(needReload and true or false)
end

---------------------------------------------------------------------------
-- Pestaña Teclas (M4): tecla con el ratón sobre el marco = hechizo
---------------------------------------------------------------------------
local keyRows = {}
local capturing             -- fila que espera una tecla
local MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true }

local function KeysChanged()
    ns.RefreshWheel()
    if InCombatLockdown() then ns.Print(L.QUEUED) end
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
    if InCombatLockdown() then ns.Print(L.OPT_KEYS_COMBAT) return end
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
    r.keyBtn = Button(r, "", 110)
    r.keyBtn:SetPoint("LEFT", 0, 0)
    r.prev = Button(r, "<", 24)
    r.prev:SetPoint("LEFT", r.keyBtn, "RIGHT", 8, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", r.prev, "RIGHT", 4, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = Text(r, "GameFontHighlight", 150)
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetWordWrap(false)
    r.next = Button(r, ">", 24)
    r.next:SetPoint("LEFT", r.name, "RIGHT", 4, 0)
    r.del = Button(r, L.OPT_KEY_REMOVE, 70)
    r.del:SetPoint("LEFT", r.next, "RIGHT", 6, 0)
    keyRows[i] = r
    return r
end

local function DrawKeys()
    local groups, byLead = ns.SpellGroups(select(2, UnitClass("player")))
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
        local def, known = group and ns.ActiveDef(group)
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
    keysPanel.help = Text(keysPanel, "GameFontNormalSmall", WIDTH - 32)
    keysPanel.help:SetPoint("TOPLEFT", 0, 0)
    keysPanel.help:SetText(L.OPT_KEYS_HELP)
    keysPanel.rows = CreateFrame("Frame", nil, keysPanel)
    keysPanel.rows:SetPoint("TOPLEFT", keysPanel.help, "BOTTOMLEFT", 0, -10)
    keysPanel.rows:SetSize(WIDTH - 32, 10)
    keysPanel.add = Button(keysPanel, L.OPT_KEY_ADD, 160)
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
    local height = 430   -- General (con la casilla del marco solo)
    if current == "general" then
        DrawGeneral()
    elseif current == "keys" then
        height = TOP + 80 + DrawKeys() * ROW_H + 40
    else
        list.help:SetText(L.OPT_WHEEL_HELP:format(ns.WHEEL_MAXDIR))
        local n = DrawWheel(current)
        height = TOP + 40 + math.max(n, 2) * ROW_H + 20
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
        tabs[key] = b
        prev = b
    end

    BuildGeneral()
    BuildKeys()
    list = CreateFrame("Frame", nil, f)
    list:SetPoint("TOPLEFT", 16, -(TOP + 34))
    list:SetSize(WIDTH - 24, 10)
    list.help = Text(f, "GameFontNormalSmall", WIDTH - 32)
    list.help:SetPoint("TOPLEFT", 16, -TOP)
    list.empty = Text(list, "GameFontDisable", WIDTH - 40)
    list.empty:SetPoint("TOPLEFT", 4, -4)
    list:SetScript("OnShow", function() list.help:Show() end)
    list:SetScript("OnHide", function() list.help:Hide() end)
    f:SetScript("OnShow", function()
        Reload()
        Redraw()
    end)
end

function ns.OpenOptions()
    if not win then BuildWindow() end
    pendingBands = pendingBands or math.max(1, math.min(5, tonumber(ns.db.wheel.bands) or 3))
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
