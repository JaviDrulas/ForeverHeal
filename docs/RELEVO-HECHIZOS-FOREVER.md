# Relevo — hechizos nuevos de Forever que faltan en Ranks.lua (2026-12-01)

## Estado
- Hecho y probado por Javi: `/fh test [all|<clase>|off]` y `/fh spells` de las 4 clases (commit 46f2662).
- Javi: "me fallan algunas habilidades del chamán (Mareas vivas / Riptide)". Ranks.lua copia Classic 1.12;
  Forever añade y quita hechizos. Hay que poner los nuevos y quitar los eliminados.

## Avance 2026-12-01 (2.ª sesión)
- Chrome no conectado. wowhead.com/forever SÍ se deja leer (WebFetch): confirma Mareas vivas R2 = 1239242,
  R3 = 1239243; 1239241 es "Cripple" (NO es R1). La búsqueda y las listas de clase de wowhead no dan IDs.
- Hecho: `/fh find [texto]` (Find.lua): recorre IDs 1..1.500.000 y guarda en ForeverHealDB.spellFind los que
  llevan el texto en el nombre (sin texto: los nuevos de Forever, en inglés y castellano). read-probe.mjs lo
  imprime agrupado por nombre.
- Hecho en Ranks.lua: Mareas vivas con R2/R3 (`firstRank = 2`), quitadas Salvación/Luz/Santuario.
- HECHO (3.ª tanda): Javi hizo /fh find; IDs cruzados con wowhead.com/forever (coste/potencia) y metidos:
  Mareas vivas 408521/1239242/1239243; Crecimiento salvaje 408120/1238214/1238215; Revivir 437138,
  1237948-1237951; Penitencia 402174/1240720/1240721/1316995; Rezo de alivio 401859/1240826/1240827;
  Plan de contingencia 1277462/1277634/1277638/1277639/1277640 (R3-R5 por orden de ID, sin confirmar);
  Vigilia de la Luz 1310911/1311590/1311595 (cd); Juramento de Luz 1328548 (buff).
- Gracia divina (racial humana) NO se ha metido: opcional.
- Falta: que Javi lo mire con /fh spells y /fh test <clase>.

## Lo que falta (fuentes: talentsforever.com/<clase>/abilities, classicwowforever.com/class-changes/<clase>/,
## wow-forever-talent-calculator.com/<clase>/spells; build 1.60.1.70755-71037)
Solo hechizos que se lanzan sobre un aliado.
- CHAMÁN: Riptide/Mareas vivas (talento, R1 nv40, R2 50, R3 60; heal "heal"). IDs vistos en títulos de
  búsqueda: R2 = 1239242, R3 = 1239243 (wow-forever.gg/db). R1 probablemente 1239241 (SIN confirmar).
  Earth Shield NO existe. Water Shield = solo para ti (fuera).
- DRUIDA: Wild Growth/Crecimiento salvaje (talento, R1 40, R2 50, R3 60; "heal"). Revive/Revivir (resurrección
  fuera de combate, 5 rangos nv 12,24,36,48,60; "cd", junto a Renacer o en su propio sitio).
- SACERDOTE: Penance/Penitencia (talento Disc, R1 30, R2 40, R3 50, R4 60; "heal"). Prayer of Mending/Rezo de
  alivio (talento Holy, R1 40, R2 50, R3 60; "heal"). Binding Heal y Lightwell ELIMINADOS (no estaban).
  Contingency (1277462, 1277634) = racial de gnomo "Contingency Plan" (5 rangos 20-60): faltan 3 IDs.
  Divine Grace = racial humana sobre aliado <50% vida (7 rangos): opcional.
- PALADÍN: Oath of Light/Juramento de Luz (talento Holy nv25, 1 rango; "buff" o "cd"). Light's Vigil/Vigilia
  de la Luz (talento, R1 40, R2 50, R3 60; "cd"). ELIMINADOS en Forever: Bendición de Salvación (key
  salvation), de Luz (light), de Santuario (sanctuary) → quitarlas de Ranks.PALADIN.
- Nombres en castellano: sacarlos del juego (GetSpellInfo), no inventarlos.

## Cómo conseguir los IDs (el problema)
wow-forever.gg/db (único sitio con IDs) da 403 a WebFetch. Opciones, en este orden:
1. Claude in Chrome: abrir wow-forever.gg/db/spells/... en el Chrome de Javi y buscar cada hechizo
   (la URL lleva el ID: /db/spells/<ID>-<nombre>/).
2. Si falla: comando `/fh find <texto>` que recorra IDs 1..1.400.000 con C_Spell.GetSpellInfo por tandas
   (OnUpdate, ~50k por frame) y guarde coincidencias de nombre (+ subtexto de rango) en ForeverHealDB,
   para leerlas con read-probe.mjs. Funciona con nombres en castellano.

## Después
- Meter los IDs en Ranks.lua (comentario: "IDs de Forever, wow-forever.gg"), gate tools\validate.ps1,
  commit + push, y que Javi lo mire con `/fh spells` y `/fh test <clase>`.
- Ojo: con 8 sitios máximo por rueda, revisar que no se pase (paladín cd ya tiene 6).

## Añadido (búsqueda web, 2026-12-01) — IDs vistos en títulos de resultados de wow-forever.gg
- Riptide R2 1239242, R3 1239243 (R1 sin ver).
- Prayer of Mending R1 401859 (raro: quizá el ID del talento, comprobar), R2 1240826 (R3 sin ver).
- Oath of Light 1328548.
- Sin ID aún: Wild Growth (R1 40, R2 50, R3 60), Penance (R1-4), Light's Vigil (R1-3), Revive.
- Listados por clase con TODOS los hechizos (dan 403 a WebFetch; probar con Chrome de Javi):
  wow-forever.gg/db/spells/browse/class/<clase>/ y wow-forever.gg/classes/<clase>/spellbook/.
- Truco que funciona: WebSearch con allowed_domains ["wow-forever.gg"] y "<Hechizo> (Rank N)":
  los títulos de los resultados traen la URL /db/spells/<ID>-<nombre>/.
