-- Sonda de hechizos: /fh spells comprueba la tabla de rangos (Ranks.lua) contra el cliente y, por si
-- falta algo, vuelca también el libro de hechizos. Se guarda en ForeverHealDB.spellProbe (lo lee
-- tools/read-probe.mjs tras un /reload).
local _, ns = ...
local L = ns.L

local function Subtext(id)
    local fn = C_Spell and C_Spell.GetSpellSubtext
    if not fn then return nil end
    local ok, text = pcall(fn, id)
    return ok and text or nil
end

-- Libro de hechizos: prueba la API nueva (C_SpellBook) y, si no está, la vieja. Apunta cuál sirvió.
local function ScanBook(out)
    local book = {}
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookItemInfo then
        out.bookApi = "C_SpellBook"
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
            local first = info and info.itemIndexOffset or 0
            for i = first + 1, first + (info and info.numSpellBookItems or 0) do
                local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
                if item and item.spellID then
                    book[#book + 1] = { tab = info.name, id = item.spellID, name = item.name,
                                        sub = item.subName or Subtext(item.spellID) }
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo then
        out.bookApi = "GetSpellTabInfo"
        for tab = 1, GetNumSpellTabs() do
            local tabName, _, offset, count = GetSpellTabInfo(tab)
            for i = offset + 1, offset + count do
                local _, id = GetSpellBookItemInfo(i, "spell")
                local name, sub = GetSpellBookItemName(i, "spell")
                if id then book[#book + 1] = { tab = tabName, id = id, name = name, sub = sub } end
            end
        end
    else
        out.bookApi = "ninguna"
    end
    return book
end

-- Orden fijo para el resumen (pairs no lo garantiza).
local CLASSES = { "PRIEST", "DRUID", "SHAMAN", "PALADIN" }

-- Comprueba la tabla de rangos de UNA clase: por cada ID, si existe en el cliente, su nombre y si
-- lo conoces de verdad (nunca el del modo prueba). Devuelve filas, IDs que faltan y total.
local function CheckClass(class)
    local rows, missing, total = {}, {}, 0
    for _, def in ipairs(ns.Ranks[class] or {}) do
        local row = { class = class, key = def.key, wheel = def.wheel, ranks = {} }
        for rank, id in ipairs(def.ids) do
            total = total + 1
            local name = ns.SpellName(id)
            if not name then missing[#missing + 1] = id end
            row.ranks[rank] = { id = id, name = name, sub = Subtext(id), known = ns.IsKnownReal(id) }
        end
        rows[#rows + 1] = row
    end
    return rows, missing, total
end

-- /fh spells: las tablas de las 4 clases (Javi, 2026-12-01: así un sacerdote 35 comprueba también
-- los IDs de rangos altos y de otras clases, que existen en el cliente aunque no los conozcas).
function ns.RunSpellProbe()
    local _, class = UnitClass("player")
    local out = {
        time = date("%Y-%m-%d %H:%M:%S"), class = class, level = UnitLevel("player"),
        table = {}, summary = {},
    }
    local list, seen = {}, {}
    for _, c in ipairs(CLASSES) do
        list[#list + 1] = c
        seen[c] = true
    end
    for c in pairs(ns.Ranks) do
        if not seen[c] then list[#list + 1] = c end
    end
    for _, c in ipairs(list) do
        local rows, missing, total = CheckClass(c)
        for _, row in ipairs(rows) do out.table[#out.table + 1] = row end
        out.summary[#out.summary + 1] = { class = c, total = total, missing = missing }
        ns.Print(L.SPELLS_CLASS, c, total - #missing, total,
            #missing == 0 and L.SPELLS_ALL_OK or L.SPELLS_MISSING:format(table.concat(missing, ", ", 1,
                math.min(#missing, 12)) .. (#missing > 12 and " ..." or "")))
    end
    local ok, book = pcall(ScanBook, out)
    if ok then out.book = book else out.bookError = tostring(book) end
    ns.db.spellProbe = out
    ns.Print(L.SPELLS_SAVED, ok and #book or 0)
end
