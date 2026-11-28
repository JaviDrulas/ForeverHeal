-- Textos base en inglés. esES.lua sobrescribe los que cambian.
local _, ns = ...

ns.L = {
    LOADED = "ForeverHeal loaded. Type /fh for help.",
    HELP = "Commands: /fh probe (save which data is secret now), /fh spell (show the click spell).",
    NO_SPELL = "No known healing spell for your class yet; left click will do nothing.",
    SPELL_SET = "Left click on the frame casts: %s (ID %d).",
    QUEUED = "In combat: change saved, it will apply when combat ends.",
    PROBE_SAVED = "Probe '%s' saved (%d checks, %d secret, %d missing). /reload to write it to disk.",
    PROBE_AUTO = "Combat started: taking an automatic probe in 1.5 s.",
}
