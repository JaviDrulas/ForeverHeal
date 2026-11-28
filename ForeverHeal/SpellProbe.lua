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

function ns.RunSpellProbe()
    local _, class = UnitClass("player")
    local out = {
        time = date("%Y-%m-%d %H:%M:%S"), class = class, level = UnitLevel("player"),
        table = {},
    }
    local missing = 0
    for _, def in ipairs(ns.Ranks[class] or {}) do
        local row = { key = def.key, wheel = def.wheel, ranks = {} }
        for rank, id in ipairs(def.ids) do
            local name = ns.SpellName(id)
            if not name then missing = missing + 1 end
            row.ranks[rank] = { id = id, name = name, sub = Subtext(id), known = ns.IsKnown(id) }
        end
        out.table[#out.table + 1] = row
    end
    local ok, book = pcall(ScanBook, out)
    if ok then out.book = book else out.bookError = tostring(book) end
    ns.db.spellProbe = out
    ns.Print(L.SPELLS_SAVED, #out.table, missing, ok and #book or 0)
end
