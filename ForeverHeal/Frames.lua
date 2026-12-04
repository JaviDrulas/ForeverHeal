-- Descubre los marcos de grupo/banda sobre los que se aplica el click-casting: los de Blizzard
-- y los de otros addons de marcos (EllesmereUI, ElvUI, Grid2...). No dibuja nada propio en
-- ellos: solo les pone encima la capa de la rueda (decisión de M1, ver PLAN §7b).
local _, ns = ...

ns.frames = {}          -- [frame] = true: marcos registrados
local onNewFrame        -- callback que pone ClickCast
local HookGroupHeaders  -- definida abajo

-- Nombres conocidos (retail). Lo que no exista en Forever simplemente no se encuentra;
-- /fh frames dice cuáles aparecen de verdad.
local function CandidateNames()
    local names = {}
    for i = 1, 5 do names[#names + 1] = "CompactPartyFrameMember" .. i end
    for i = 1, 40 do names[#names + 1] = "CompactRaidFrame" .. i end
    for g = 1, 8 do
        for m = 1, 5 do names[#names + 1] = ("CompactRaidGroup%dMember%d"):format(g, m) end
    end
    return names
end
local NAMES = CandidateNames()

-- Solo sirven marcos seguros (protegidos) con unidad: son los que pueden lanzar hechizos.
local function IsUsable(frame)
    return type(frame) == "table" and frame.SetAttribute and frame.IsProtected
        and frame:IsProtected() and true or false
end

function ns.RegisterFrame(frame)
    if ns.frames[frame] or not IsUsable(frame) then return end
    ns.frames[frame] = true
    if onNewFrame then onNewFrame(frame) end
end

-- ¿Es un marco de grupo/banda de OTRO addon (EllesmereUI, ElvUI, Grid2...)? Dos pistas:
--  - su unidad es partyN o raidN;
--  - es hijo de una cabecera de grupo segura (SecureGroupHeader), que es como esos addons
--    pintan la lista del grupo. Así entra también el tuyo ("player") y los huecos aún vacíos.
-- Así se descartan el marco del jugador, el del objetivo, el de foco... aunque estén apuntados.
local function IsGroupUnit(unit)
    return type(unit) == "string" and (unit:match("^party%d$") or unit:match("^raid%d+$")) and true or false
end

local function IsInGroupHeader(frame)
    local parent = frame.GetParent and frame:GetParent()
    if not (parent and parent.GetAttribute) then return false end
    -- Atributos que solo lleva una cabecera de grupo (los pone el addon al configurarla).
    for _, attr in ipairs({ "showRaid", "showParty", "showPlayer", "showSolo", "groupFilter", "nameList" }) do
        if parent:GetAttribute(attr) ~= nil then return true end
    end
    return false
end

-- Tu propio hueco cuando el addon lo pinta aparte de la cabecera (EllesmereUI: ERFPartySelfButton,
-- unidad "player" colgando del mismo contenedor que la cabecera del grupo).
local function IsSelfNextToHeader(frame)
    if frame:GetAttribute("unit") ~= "player" then return false end
    local parent = frame:GetParent()
    if not (parent and parent.GetChildren) then return false end
    for _, child in ipairs({ parent:GetChildren() }) do
        if child ~= frame and child.GetAttribute and child:GetAttribute("showParty") ~= nil then return true end
    end
    return false
end

local function IsForeignGroupFrame(frame)
    if not IsUsable(frame) or not frame.GetAttribute then return false end
    if frame:GetAttribute("useparent-unit") then return false end  -- capas (también las nuestras)
    return IsGroupUnit(frame:GetAttribute("unit")) or IsInGroupHeader(frame) or IsSelfNextToHeader(frame)
end

-- ClickCastFrames: la lista estándar (de Clique) donde los addons de marcos apuntan los suyos
-- para que el click-casting se enganche. Solo se LEE: no le ponemos metatabla ni la
-- sustituimos, porque la tabla puede ser del propio juego y tocarla podría contaminarla (taint).
local function ScanClickCastFrames()
    local list = _G.ClickCastFrames
    if type(list) ~= "table" then return end
    for frame, on in pairs(list) do
        if on and type(frame) == "table" and IsForeignGroupFrame(frame) then ns.RegisterFrame(frame) end
    end
end

-- Red de seguridad para addons que no usan ClickCastFrames: recorre todos los marcos del juego.
-- Cuesta unos milisegundos, así que se hace solo al entrar y al cambiar el grupo, y como mucho
-- una vez cada pocos segundos (ns.ScanFramesSoon).
local function ScanAllFrames()
    local f = EnumerateFrames()
    while f do
        if not ns.frames[f] and IsForeignGroupFrame(f) then ns.RegisterFrame(f) end
        f = EnumerateFrames(f)
    end
end

function ns.ScanFrames()
    for _, name in ipairs(NAMES) do
        local f = _G[name]
        if f then ns.RegisterFrame(f) end
    end
    ScanClickCastFrames()
    -- Party "clásico" (sin estilo banda): PartyFrame.MemberFrame1..4
    local party = _G.PartyFrame
    if type(party) == "table" then
        for i = 1, 4 do
            local f = party["MemberFrame" .. i]
            if f then ns.RegisterFrame(f) end
        end
    end
    -- Marco propio para cuando vas solo (Solo.lua).
    local solo = ns.SoloFrame and ns.SoloFrame()
    if solo then ns.RegisterFrame(solo) end
end

-- Los addons de marcos crean los suyos al entrar o al cambiar el grupo, a menudo DESPUÉS de
-- que nos llegue el mismo evento: se escanea un poco más tarde y se agrupan las peticiones.
local scanQueued = false
function ns.ScanFramesSoon()
    if scanQueued then return end
    scanQueued = true
    C_Timer.After(2, function()
        scanQueued = false
        ns.RunOutOfCombat("scanFull", ns.ScanFramesFull)
    end)
end

-- La búsqueda completa (recorre todos los marcos del juego): solo con espera agrupada.
function ns.ScanFramesFull()
    ns.ScanFrames()
    ScanAllFrames()
end

function ns.SetOnNewFrame(fn)
    onNewFrame = fn
end

-- Las cabeceras de grupo seguras (las de los otros addons) crean los huecos al cambiar el grupo:
-- en cuanto se recolocan, buscamos (al salir de combate si hace falta).
HookGroupHeaders = function()
    if type(_G.SecureGroupHeader_Update) == "function" then
        -- OJO rendimiento: este aviso salta MUCHO (EllesmereUI recoloca sus cabeceras a menudo).
        -- Aquí solo se miran los huecos de ESA cabecera; recorrer todos los marcos del juego
        -- (ScanAllFrames) en cada aviso daba tirones de FPS (Javi, 2026-12-04).
        hooksecurefunc("SecureGroupHeader_Update", function(hdr)
            if InCombatLockdown() then ns.ScanFramesSoon() return end
            if not (hdr and hdr.GetChildren) then return end
            for _, child in ipairs({ hdr:GetChildren() }) do
                if not ns.frames[child] and IsForeignGroupFrame(child) then ns.RegisterFrame(child) end
            end
        end)
    end
end

-- Marcos de banda que Blizzard crea más tarde. hooksecurefunc no "contamina" (taint) el
-- código de Blizzard: solo nos avisa después de que se ejecute.
function ns.HookFrameCreation()
    if type(_G.CompactUnitFrame_SetUpFrame) == "function" then
        -- Solo se re-escanea por nombre: esta plantilla la usan también las placas de nombre
        -- y los marcos de arena, y ahí no queremos curas al clic.
        hooksecurefunc("CompactUnitFrame_SetUpFrame", function()
            ns.RunOutOfCombat("scan", ns.ScanFrames)
        end)
        HookGroupHeaders()
        return true
    end
    HookGroupHeaders()
    return false
end
