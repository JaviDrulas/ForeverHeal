-- Config para luacheck (opcional; el gate usa tools/lint.mjs si no esta instalado).
std = "lua51"
max_line_length = 120
globals = { "ForeverHealDB", "SLASH_FOREVERHEAL1", "SLASH_FOREVERHEAL2", "ClickCastFrames" }
read_globals = {
    "C_Console", "C_Spell", "C_SpellBook", "C_Timer", "C_UnitAuras", "CreateFrame",
    "GetBuildInfo", "GetLocale", "InCombatLockdown", "IsPlayerSpell", "SlashCmdList",
    "UIParent", "UnitClass", "UnitExists", "UnitHealth", "UnitHealthMax", "UnitName",
    "issecretvalue", "date", "hooksecurefunc", "C_ClickBindings", "GetCursorPosition", "Enum",
    "GetNumSpellTabs", "GetSpellTabInfo", "GetSpellBookItemInfo", "GetSpellBookItemName", "UnitLevel",
    "RegisterStateDriver", "UnregisterStateDriver", "RAID_CLASS_COLORS",
}
