-- Descubre los marcos de grupo/banda de Blizzard sobre los que se aplica el click-casting.
-- No dibuja nada: los marcos son de Blizzard (decisión de M1, ver PLAN §7b).
local _, ns = ...

ns.frames = {}          -- [frame] = true: marcos registrados
local onNewFrame        -- callback que pone ClickCast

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

function ns.ScanFrames()
    for _, name in ipairs(NAMES) do
        local f = _G[name]
        if f then ns.RegisterFrame(f) end
    end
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

function ns.SetOnNewFrame(fn)
    onNewFrame = fn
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
        return true
    end
    return false
end
