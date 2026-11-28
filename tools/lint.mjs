// Revisor de Lua sin luacheck: sintaxis (Lua 5.1, la del juego) + globales desconocidas.
// Uso: node tools/lint.mjs <carpeta del addon>
// Las globales permitidas están en tools/wow-globals.txt (lectura) y WRITABLE (escritura).
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join, relative, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";

const here = dirname(fileURLToPath(import.meta.url));
const require = createRequire(join(here, "node", "package.json"));
const luaparse = require("luaparse");

// Globales que el addon puede crear o asignar.
const WRITABLE = new Set([
  "ForeverHealDB", "SLASH_FOREVERHEAL1", "SLASH_FOREVERHEAL2", "ClickCastFrames",
]);
const KNOWN = new Set(
  readFileSync(join(here, "wow-globals.txt"), "utf8")
    .split(/\r?\n/).map((l) => l.replace(/#.*/, "").trim()).filter(Boolean),
);
for (const w of WRITABLE) KNOWN.add(w);

const root = process.argv[2];
if (!root) { console.error("Falta la carpeta del addon"); process.exit(2); }

function luaFiles(dir) {
  return readdirSync(dir).flatMap((n) => {
    const p = join(dir, n);
    return statSync(p).isDirectory() ? luaFiles(p) : n.endsWith(".lua") ? [p] : [];
  });
}

// Claves del AST que contienen nombres que NO son variables (campos, claves de tabla).
const SKIP = new Set(["identifier", "key", "label", "loc", "range", "globals"]);

let problems = 0;
for (const file of luaFiles(root)) {
  const rel = relative(process.cwd(), file);
  let ast;
  try {
    ast = luaparse.parse(readFileSync(file, "utf8"), {
      luaVersion: "5.1", scope: true, locations: true, comments: false,
    });
  } catch (e) {
    console.log(`${rel}:${e.line}:${e.column}: sintaxis: ${e.message}`); problems++; continue;
  }
  const writes = new Set();
  // Marca identificadores globales que se asignan.
  (function markWrites(node) {
    if (!node || typeof node !== "object") return;
    if (Array.isArray(node)) return node.forEach(markWrites);
    if (node.type === "AssignmentStatement") {
      for (const v of node.variables) if (v.type === "Identifier" && !v.isLocal) writes.add(v);
    }
    if (node.type === "FunctionDeclaration" && node.identifier?.type === "Identifier" && !node.isLocal) {
      writes.add(node.identifier);
    }
    for (const k of Object.keys(node)) if (k !== "loc" && k !== "globals") markWrites(node[k]);
  })(ast);

  (function walk(node, key) {
    if (!node || typeof node !== "object") return;
    if (Array.isArray(node)) return node.forEach((n) => walk(n, key));
    if (node.type === "Identifier" && !node.isLocal) {
      const isWrite = writes.has(node);
      const ok = isWrite ? WRITABLE.has(node.name) : KNOWN.has(node.name);
      if (!ok) {
        console.log(`${rel}:${node.loc.start.line}:${node.loc.start.column + 1}: ` +
          `${isWrite ? "asigna" : "lee"} la global desconocida '${node.name}'`);
        problems++;
      }
      return;
    }
    for (const k of Object.keys(node)) {
      if (SKIP.has(k) && !(node.type === "FunctionDeclaration" && k === "identifier")) continue;
      // En MemberExpression, "identifier" es el nombre del campo (.Print): no es variable.
      walk(node[k], k);
    }
  })(ast);
}

console.log(problems ? `${problems} problema(s)` : "lint OK");
process.exit(problems ? 1 : 0);
