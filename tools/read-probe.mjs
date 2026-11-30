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
  // quick = soltar quieto; cancel = soltar fuera; spell = hechizo y rango de esa dirección
  // (sale aunque el juego no lo lance, p. ej. con /fh test); cast = hechizo que salió de verdad;
  // ADDON_ACTION_* = bloqueos.
  console.log(`\n## Rueda (registro, últimos ${list(wl).length} eventos)`);
  console.log("\n| Hora | Combate | Evento | a | b | c |\n|---|---|---|---|---|---|");
  for (const e of list(wl)) console.log(`| ${e.time} | ${e.combat} | ${e.event} | ${e.a ?? ""} | ${e.b ?? ""} | ${e.c ?? ""} |`);
}

const sp = db.ForeverHealDB?.spellProbe;
if (sp) {
  console.log(`\n## Hechizos (/fh spells) — ${sp.time} — ${sp.class} nivel ${sp.level}`);
  // Desde 2026-12-01 trae las 4 clases (r.class); las sondas viejas solo la tuya (sin r.class).
  for (const c of list(sp.summary)) {
    const miss = list(c.missing);
    console.log(`- ${c.class}: ${c.total - miss.length}/${c.total} IDs existen${miss.length ? ` — ❌NO EXISTEN: ${miss.join(", ")}` : ""}`);
  }
  let current;
  for (const r of list(sp.table)) {
    const cls = r.class ?? sp.class;
    if (cls !== current) {
      current = cls;
      console.log(`\n### ${cls}\n\n| Hechizo | Rueda | Rangos (ID nombre subtexto, ✓ = conocido) |\n|---|---|---|`);
    }
    const ranks = list(r.ranks).map((k) => `${k.id} ${k.name ?? "❌NO EXISTE"}${k.sub ? ` (${k.sub})` : ""}${k.known ? " ✓" : ""}`);
    console.log(`| ${r.key} | ${r.wheel} | ${ranks.join("; ")} |`);
  }
  console.log(`\nLibro de hechizos (API: ${sp.bookApi}${sp.bookError ? `; error: ${sp.bookError}` : ""}):`);
  for (const b of list(sp.book)) console.log(`- [${b.tab}] ${b.id} ${b.name}${b.sub ? ` (${b.sub})` : ""}`);
}


const sf = db.ForeverHealDB?.spellFind;
if (sf) {
  // /fh find: hechizos del cliente cuyo nombre lleva alguno de los textos buscados (agrupados por nombre).
  const hits = list(sf.hits);
  console.log(`\n## Búsqueda (/fh find) — ${sf.time} — ${hits.length} hechizos${sf.truncated ? " (CORTADA)" : ""}`);
  console.log(`Textos: ${list(sf.terms).join(", ")} (IDs 1-${sf.maxId})`);
  const byName = new Map();
  for (const h of hits) {
    if (!byName.has(h.name)) byName.set(h.name, []);
    byName.get(h.name).push(`${h.id}${h.sub ? ` (${h.sub})` : ""}${h.known ? " ✓" : ""}${h.icon ? ` [icono ${h.icon}]` : ""}`);
  }
  for (const [name, ids] of [...byName].sort((a, b) => a[0].localeCompare(b[0]))) console.log(`- **${name}**: ${ids.join("; ")}`);
}
