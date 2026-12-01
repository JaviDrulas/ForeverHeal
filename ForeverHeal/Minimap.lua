-- Botón redondo en el minimapa (2026-12-01): clic = abrir o cerrar la ventana de opciones
-- (ns.OpenOptions ya alterna).
-- Propio, sin librerías (LibDBIcon): se arrastra alrededor del minimapa y guarda el ángulo en
-- ForeverHealDB.minimap. La casilla de General > Aspecto lo esconde. Es un marco normal.
local _, ns = ...
local L = ns.L

local LOGO = "Interface\\AddOns\\ForeverHeal\\Media\\logo"
local DEFAULT_ANGLE = 200       -- grados (0 = derecha, sentido contrario al reloj): abajo a la izquierda
local SIZE = 31                 -- px, el tamaño de los botones de minimapa de Blizzard

local button

local function Cfg()
    ns.db.minimap = ns.db.minimap or {}
    return ns.db.minimap
end

-- Pega el botón al borde del minimapa en el ángulo guardado. Un poco por fuera del borde (+10 px)
-- para que no tape el mapa, como hacen los demás addons.
local function Place()
    local a = math.rad(tonumber(Cfg().angle) or DEFAULT_ANGLE)
    local r = Minimap:GetWidth() / 2 + 10
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

-- Mientras se arrastra: el ángulo sale de dónde está el ratón respecto al centro del minimapa.
local function OnDragUpdate()
    local mx, my = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    cx, cy = cx / scale, cy / scale
    Cfg().angle = math.deg(math.atan2(cy - my, cx - mx)) % 360
    Place()
end

function ns.BuildMinimapButton()
    if button or not Minimap then return end
    button = CreateFrame("Button", "ForeverHealMinimapButton", Minimap)
    button:SetSize(SIZE, SIZE)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexture(LOGO)
    button.icon = icon
    -- El aro dorado de los botones de minimapa de Blizzard.
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    button:SetScript("OnClick", function() ns.OpenOptions() end)
    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", OnDragUpdate)
        GameTooltip:Hide()
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("ForeverHeal", 1, 1, 1)
        GameTooltip:AddLine(L.MINIMAP_TIP_CLICK, 1, 0.82, 0)
        GameTooltip:AddLine(L.MINIMAP_TIP_DRAG, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    Place()
    ns.SetMinimapShown(not Cfg().hide)
end

-- Enseña o esconde el botón (casilla de la ventana de opciones).
function ns.SetMinimapShown(on)
    Cfg().hide = not on
    if button then button:SetShown(on and true or false) end
end
