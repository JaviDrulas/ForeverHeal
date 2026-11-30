-- Buscador de hechizos: /fh find [texto] recorre los IDs 1..MAX_ID del cliente y apunta los que
-- tienen ese texto en el nombre (ya traducido al idioma del juego). Sirve para sacar los IDs de los
-- hechizos que Forever añade (Mareas vivas, Crecimiento salvaje...), que no están en las webs que se
-- dejan leer. Va por tandas en OnUpdate para no congelar el juego. Se guarda en
-- ForeverHealDB.spellFind (tras un /reload lo lee tools/read-probe.mjs).
local _, ns = ...
local L = ns.L

-- Los IDs propios de Forever van por 1.2-1.31 millones (Plan de contingencia = 1277462,
-- Palabra de las Sombras: muerte = 1309595); se deja margen.
local MAX_ID = 1500000
local PER_FRAME = 20000
local MAX_HITS = 3000

-- Sin texto: los hechizos nuevos de Forever que faltan en Ranks.lua (relevo 2026-12-01). En inglés y
-- trozos en castellano sin tildes (string.lower no baja letras acentuadas); mejor que sobre a que falte.
local DEFAULT_TERMS = {
    "riptide", "mareas", "wild growth", "crecimiento salvaje", "revive", "revivir",
    "penance", "penitencia", "prayer of mending", "alivio", "contingen",
    "oath of light", "juramento", "vigil", "vigilia", "divine grace", "gracia divina",
}

local scan
local driver = CreateFrame("Frame")

local function Subtext(id)
    local fn = C_Spell and C_Spell.GetSpellSubtext
    if not fn then return nil end
    local ok, text = pcall(fn, id)
    return ok and text or nil
end

local function Finish()
    driver:SetScript("OnUpdate", nil)
    local out = scan.out
    out.done = true
    ns.db.spellFind = out
    ns.Print(L.FIND_DONE, #out.hits, out.truncated and L.FIND_TRUNCATED or "")
    scan = nil
end

local function Step()
    local out = scan.out
    local getInfo = C_Spell.GetSpellInfo
    local last = math.min(scan.next + PER_FRAME - 1, MAX_ID)
    for id = scan.next, last do
        local info = getInfo(id)
        local name = info and info.name
        if name then
            local low = name:lower()
            for _, term in ipairs(scan.terms) do
                if low:find(term, 1, true) then
                    if #out.hits >= MAX_HITS then out.truncated = true break end
                    out.hits[#out.hits + 1] = { id = id, name = name, sub = Subtext(id),
                                                icon = info.iconID, known = ns.IsKnownReal(id) }
                    break
                end
            end
        end
    end
    scan.next = last + 1
    local pct = math.floor(last * 10 / MAX_ID)
    if pct > scan.pct then
        scan.pct = pct
        if pct < 10 then ns.Print(L.FIND_PROGRESS, pct * 10, #out.hits) end
    end
    if last >= MAX_ID or out.truncated then Finish() end
end

function ns.FindCommand(rest)
    if scan then ns.Print(L.FIND_BUSY) return end
    if not (C_Spell and C_Spell.GetSpellInfo) then ns.Print(L.FIND_NO_API) return end
    local terms = {}
    if rest and rest ~= "" then
        terms[1] = rest:lower()
    else
        for i, t in ipairs(DEFAULT_TERMS) do terms[i] = t end
    end
    scan = {
        terms = terms, next = 1, pct = 0,
        out = { time = date("%Y-%m-%d %H:%M:%S"), terms = terms, maxId = MAX_ID, hits = {} },
    }
    ns.Print(L.FIND_START, table.concat(terms, ", "), MAX_ID)
    driver:SetScript("OnUpdate", Step)
end
