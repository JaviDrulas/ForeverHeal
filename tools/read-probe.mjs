// Lee las sondas guardadas por /fh probe y las imprime como tabla Markdown.
// Uso: node tools/read-probe.mjs [ruta a ForeverHeal.lua de SavedVariables]
import { readFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";

const here = dirname(fileURLToPath(import.meta.url));
const luaparse = createRequire(join(here, "node", "package.json"))("luaparse");
const file = process.argv[2] ??
  "D:/Wow/World of Warcraft/_forever_/WTF/Account/JAVIERDRUET/SavedVariables/ForeverHeal.lua";

// Convierte el constructor de tabla Lua (solo literales) a JS.
function val(n) {
  switch (n.type) {
    case "StringLiteral": return n.raw.slice(1, -1).replace(/\\(.)/g, "$1");
    case "NumericLiteral": case "BooleanLiteral": return n.value;
    case "NilLiteral": return null;
    case "UnaryExpression": return -val(n.argument);
    case "TableConstructorExpression": {
      const o = {}; let i = 1;
      for (const f of n.fields) {
        if (f.type === "TableValue") o[i++] = val(f.value);
        else o[f.type === "TableKeyString" ? f.key.name : val(f.key)] = val(f.value);
      }
      return o;
    }
    default: return `<${n.type}>`;
  }
}
const ast = luaparse.parse(readFileSync(file, "utf8"), { luaVersion: "5.1" });
const db = {};
for (const st of ast.body) if (st.type === "AssignmentStatement") db[st.variables[0].name] = val(st.init[0]);
const probes = db.ForeverHealDB?.probes ?? {};
const list = (o) => Object.values(o ?? {});

for (const [label, p] of Object.entries(probes)) {
  console.log(`\n## ${label} — ${p.time} — combate: ${p.inCombat}`);
  console.log(`Cliente ${p.client?.version} (${p.client?.build}), interfaz ${p.client?.interface}, ${p.client?.locale}, clase ${p.class}`);
  console.log(`\nAPI presente: ${Object.entries(p.api ?? {}).map(([k, t]) => `${k}=${t}`).join(", ")}`);
  console.log(`\nHechizos: ${list(p.spells).map((s) => `${s.id} ${s.name ?? "(no existe)"}${s.known ? " ✓" : ""}`).join("; ")}`);
  console.log(`\nCVars con "secret": ${list(p.secretCVars).join(", ") || "(ninguna)"}`);
  console.log("\n| Llamada | Estado | Retornos |\n|---|---|---|");
  for (const c of list(p.checks)) {
    const rets = list(c.returns).map((r) => {
      const base = r.secret ? `🔒${r.type}` : `${r.type}${r.value !== undefined ? `=${r.value}` : ""}`;
      if (!r.fields) return base;
      const sec = Object.entries(r.fields).filter(([, f]) => f.secret).map(([k]) => k);
      return `${base} {secretos: ${sec.join(",") || "ninguno"}}`;
    }).join(", ");
    console.log(`| ${c.call} | ${c.status} | ${c.err ?? rets} |`);
  }
}

const fp = db.ForeverHealDB?.frameProbe;
if (fp) {
  console.log(`\n## Marcos de Blizzard (/fh frames) — ${fp.time}`);
  console.log(`Gancho marcos nuevos: ${fp.hooked}; ClickCastFrames al cargar: ${fp.clickCastFramesAtLoad}; click-casting del juego: ${fp.blizzardBindings}`);
  console.log("\n| Marco | Unidad | Visible | type1 | spell1 |\n|---|---|---|---|---|");
  for (const f of list(fp.frames)) console.log(`| ${f.name} | ${f.unit} | ${f.shown} | ${f.type1} | ${f.spell1} |`);
}

const wp = db.ForeverHealDB?.wheelProbe;
if (wp) {
  console.log(`\n## Sonda de la rueda v${wp.version ?? "1-2"} (/fh wheeltest) — ${wp.started}`);
  console.log(`Marcos envueltos: ${wp.wrapped}; ActionButtonUseKeyDown=${wp.keyDownCVar}; OnMouseUp envolvible: ${wp.mouseUpWrap}${wp.wrapError ? `; error: ${wp.wrapError}` : ""}`);
  console.log("\n| Hora | Combate | Evento | Botón | a | b | c |\n|---|---|---|---|---|---|---|");
  for (const e of list(wp.log)) console.log(`| ${e.time} | ${e.combat} | ${e.event} | ${e.button} | ${e.a ?? ""} | ${e.b ?? ""} | ${e.c ?? ""} |`);
}

const wl = db.ForeverHealDB?.wheelLog;
if (wl) {
  // Rueda de verdad (Wheel.lua): pick = dirección y franja elegidas (rueda h/c/b, sector 1-6, franja);
  // quick = soltar quieto; cancel = soltar fuera; cast = hechizo que salió; ADDON_ACTION_* = bloqueos.
  console.log(`\n## Rueda (registro, últimos ${list(wl).length} eventos)`);
  console.log("\n| Hora | Combate | Evento | a | b | c |\n|---|---|---|---|---|---|");
  for (const e of list(wl)) console.log(`| ${e.time} | ${e.combat} | ${e.event} | ${e.a ?? ""} | ${e.b ?? ""} | ${e.c ?? ""} |`);
}

const sp = db.ForeverHealDB?.spellProbe;
if (sp) {
  console.log(`\n## Hechizos (/fh spells) — ${sp.time} — ${sp.class} nivel ${sp.level}`);
  console.log("\n| Hechizo | Rueda | Rangos (ID nombre subtexto, ✓ = conocido) |\n|---|---|---|");
  for (const r of list(sp.table)) {
    const ranks = list(r.ranks).map((k) => `${k.id} ${k.name ?? "❌NO EXISTE"}${k.sub ? ` (${k.sub})` : ""}${k.known ? " ✓" : ""}`);
    console.log(`| ${r.key} | ${r.wheel} | ${ranks.join("; ")} |`);
  }
  console.log(`\nLibro de hechizos (API: ${sp.bookApi}${sp.bookError ? `; error: ${sp.bookError}` : ""}):`);
  for (const b of list(sp.book)) console.log(`- [${b.tab}] ${b.id} ${b.name}${b.sub ? ` (${b.sub})` : ""}`);
}

// Sonda de auras (/fh auras): qué filtros de GetUnitAuras funcionan, qué campos son secretos
// (🔒) y qué funciones por auraInstanceID van. auraLive = contadores de la tira de iconos.
const fmtCall = (c) => !c ? "" : c.status === "error" ? `error: ${c.err}` :
  `${c.status} (${list(c.returns).map((r) => r.secret ? `🔒${r.type}` : `${r.type}${r.value !== undefined ? `=${r.value}` : ""}`).join(", ")})`;
const fmtFields = (fs) => Object.entries(fs ?? {}).map(([k, f]) => `${f.secret ? "🔒" : ""}${k}`).join(" ");
for (const [label, ap] of Object.entries(db.ForeverHealDB?.auraProbe ?? {})) {
  console.log(`\n## Auras (/fh auras) '${label}' — ${ap.time} — combate: ${ap.inCombat}`);
  for (const u of list(ap.units)) {
    console.log(`\n### ${u.unit} — GetAuraDataByIndex: ${fmtCall(u.byIndex)}`);
    console.log("\n| Filtro | GetUnitAuras | Nº | Campos del 1º (🔒 = secreto) | Por auraInstanceID |\n|---|---|---|---|---|");
    for (const f of list(u.filters)) {
      const by = f.byId ? Object.entries(f.byId).filter(([k]) => k !== "dataFields").map(([k, c]) => `${k}: ${fmtCall(c)}`).join("<br>") : (f.idState ?? f.firstError ?? "");
      console.log(`| ${f.filter} | ${fmtCall(f.call)} | ${f.count ?? ""} | ${fmtFields(f.first)} | ${by} |`);
    }
  }
  const m = ap.mirror;
  if (m) console.log(`\nMarcos de Blizzard: ${m.frames}; mirado ${m.name ?? "(ninguno visible)"}: ${list(m.keys).join(", ")}; hijos de buffFrames[1]: ${list(m.buff1).join(", ")}`);
  if (m?.found) console.log(`\nIconos de aura encontrados en los hijos: ${list(m.found).join(", ") || "(ninguno)"}`);
  if (m?.global) console.log(`\nBúsqueda global (${m.globalTotal} iconos con reloj en todo el juego); de grupo o con nombre de aura:\n\n${list(m.global).map((l) => `    ${l}`).join("\n") || "    (ninguno)"}`);
  if (m?.bigDefensive) console.log(`\nBigDefensiveBuff: ${m.bigDefensive}`);
  if (m?.tree) console.log(`\nÁrbol de hijos de ${m.name}:\n\n${list(m.tree).map((l) => `    ${l}`).join("\n")}`);
}
const al = db.ForeverHealDB?.auraLive;
if (al) {
  console.log(`\n## Tira de iconos (desde ${al.since}): UNIT_AURA ${al.events} (en combate ${al.combatEvents}); repintados en combate: ${al.combatPaints}`);
  console.log("\n| Paso | OK | Fallos | Último error (¿en combate?) |\n|---|---|---|---|");
  for (const [k, s] of Object.entries(al.steps ?? {})) console.log(`| ${k} | ${s.ok} | ${s.fail} | ${s.lastError ?? ""}${s.lastError ? ` (${s.lastErrorInCombat})` : ""} |`);
  console.log(`\n### Espejo de Blizzard (gancho UpdateAuras: ${al.mirrorHook}; copias en combate: ${al.mirrorCombatCopies ?? 0})`);
  console.log("\n| Paso | OK | Fallos | Último error (¿en combate?) |\n|---|---|---|---|");
  for (const [k, s] of Object.entries(al.mirrorSteps ?? {})) console.log(`| ${k} | ${s.ok} | ${s.fail} | ${s.lastError ?? ""}${s.lastError ? ` (${s.lastErrorInCombat})` : ""} |`);
  console.log(`\nIconos encontrados en los hijos (máx. por marco): ${al.mirrorFound ?? 0}`);
  // Ronda 3: lista llevada con los eventos UNIT_AURA (updateInfo) en vez de preguntar al juego.
  const ei = al.eventInfo;
  if (ei) {
    console.log(`\n### Vía evento (UNIT_AURA con updateInfo; repintados en combate: ${al.eventCombatPaints ?? 0})`);
    console.log(`Con updateInfo: ${ei.withInfo}; sin: ${ei.withoutInfo}; isFullUpdate: ${ei.fullUpdates} (en combate ${ei.fullInCombat}); añadidos: ${ei.added} (en combate ${ei.addedInCombat}); quitados: ${ei.removed}; actualizados: ${ei.updated}`);
    console.log(`isFullUpdate secreto: ${ei.fullSecret ?? 0} veces; partes de updateInfo en combate: ${Object.entries(al.eventParts ?? {}).map(([k, v]) => `${k}=${v}`).join(", ") || "(ninguna)"}`);
    console.log(`\nCampos de addedAuras en combate: ${Object.entries(al.eventFields ?? {}).map(([k, v]) => `${k}=${v}`).join(", ") || "(no llegó ninguno en combate)"}`);
    console.log("\n| Paso | OK | OK en combate | Fallos | Último error (¿en combate?) |\n|---|---|---|---|---|");
    for (const [k, s] of Object.entries(al.eventSteps ?? {})) console.log(`| ${k} | ${s.ok} | ${s.okCombat} | ${s.fail} | ${s.lastError ?? ""}${s.lastError ? ` (${s.lastErrorInCombat})` : ""} |`);
  }
}
