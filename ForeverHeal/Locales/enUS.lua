-- Textos base en inglés. esES.lua sobrescribe los que cambian.
local _, ns = ...

ns.L = {
    LOADED = "ForeverHeal loaded: click-casting on Blizzard's party/raid frames. /fh for help.",
    HELP = {
        "/fh list - show your click assignments",
        "/fh bind <key> <spell> - e.g. /fh bind shift-1 Renew  (1=left, 2=right, 3=middle; alt/ctrl/shift)",
        "/fh unbind <key> - remove an assignment (Blizzard's default click comes back)",
        "/fh reset - restore your class defaults",
        "/fh frames - which Blizzard frames were found (diagnostics)",
        "/fh probe - save which game data is secret right now",
        "/fh wheeltest - wheel test on the frames (until /reload)",
        "/fh spells - checks your class rank table (diagnostics)",
    },
    QUEUED = "In combat: change saved, it will apply when combat ends.",
    PROBE_SAVED = "Probe '%s' saved (%d checks, %d secret, %d missing). /reload to write it to disk.",
    NO_BINDINGS = "No assignments. /fh reset restores the defaults.",
    BINDING_LINE = "%s -> %s (ID %d)%s",
    NOT_KNOWN = " [not learned yet]",
    BAD_KEY = "I don't understand the key. Examples: 1, shift-1, ctrl-2, alt-shift-3.",
    BAD_SPELL = "Unknown spell: %s (use the spell ID or the exact name of a spell you know).",
    BOUND = "%s -> %s (ID %d).",
    UNBOUND = "%s removed.",
    RESET = "Assignments restored to your class defaults.",
    WHEEL_ON = "Wheel test v5 on %d Blizzard frames (ActionButtonUseKeyDown=%s) + 2 own test frames below your character (player, party1). On our own: press, drag towards a slice and release. /reload to finish.",
    WHEEL_SLICE = "%s (R%d)",
    SPELLS_SAVED = "Spells checked: %d in the table (%d IDs do not exist), %d in the spellbook. /reload to save it to disk.",
    WHEEL_COMBAT = "Start the wheel test out of combat.",
    WHEEL_ALREADY = "The wheel test is already on (/reload to turn it off).",
    FRAMES_SUMMARY = "%d Blizzard frames registered (late-frame hook: %s; game click bindings: %s). Visible:",
}
