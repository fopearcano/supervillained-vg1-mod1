/**
 * The data export (docs/godot-port/phases/03-assets-audio.md, step A; README.md, section 7): the game's data as the
 * booted TS game has it (this dump runs in the harness's page: the modules imported here are the game's own), written
 * as data files under godot/data/ (`_lib.ts`, `dataFile`; run.mjs checks them fresh), read in Godot with
 * `JsData.load("res://data/<path>.json")`. Every number through `encData` (safe integers plain, every other double as
 * its "d:" bits), keys in the TS's own order.
 * - `maps/<key>.json`: every stage of STORY_MAPS (the story's stages and each level's errand stages, 33) with every
 *   field the TS gives it (theme, base, rows as the game has them: after `structureStoryRows`, apron, buildings), then
 *   `width` and `height` (as parseAsciiMap counts them: the longest row, the rows) and `checksum` (FNV-1a, 32 bits,
 *   over the UTF-8 bytes of the rows joined with "\n"); `greenzone.json`: the Green Zone's map (LEVEL_1's rows, the
 *   base '.' parseAsciiMap takes by default and the theme its scene passes to paletteForChapter, 'greenzone').
 * - `themes.json`: THEMES (every theme's palette), APRON_BY_THEME and STORY_MAP_KEYS (STORY_MAPS's keys, in its order).
 * - `plans/city.json`, `plans/venice.json`: every export of cityPlan.ts and venicePlan.ts (buildings, places, spots,
 *   lines, says).
 * - `levels/level1.json`: GREEN_ZONE_ROAD, `buildGreenZoneRows()` and LEVEL_1.
 * - `manifest.json`: manifest.ts's tables (ANIMS, COMBAT_ANIMS, SHEET_DIRS, CAST_KEYS, CHARACTERS, SPRITES, the
 *   playable and costume tables, HEAD_FITS with KNIGHT_HEAD as `defaultHeadFit`, GEAR_FIT, the key lists,
 *   TILE_VARIANTS, RUN_ICON), build.ts's BOOT_CHARACTERS, the timing modules' tables (GOMONA_ANIMS, MENOMALE_ANIMS,
 *   GOMONA_CHARACTER, MENOMALE_CHARACTER, PROFESSOR_CHARACTER; animationTiming.ts holds functions only), nativeCast.ts
 *   (HUMAN_CAST_KEYS, HUMANS: each human's pack and box, HUMAN_CAST, DOGE_CHARACTER) and steedArt.ts's tables.
 * - `brief_art.json`: BRIEF_STRIPS. `green_zone_edition.json`: every data export of src/greenZoneEdition.ts.
 * - `edition/<bank>.json` (phase 06; the bank's folder with '_' for '-': `edition/environment_ink.json`), for each of
 *   EDITION_BANKS: `manifest`, the text of the bank's manifest cut down to
 *   the edition's zones exactly as vite.config.ts writes it into the edition's build (`JSON.stringify(editionBank(m)
 *   .manifest)`: EnvironmentArt reads it in the edition in place of the bank's own manifest.json), and `files`, the
 *   bank's files that cut manifest names (scripts/godot/edition_filter.py keeps them in the edition's export).
 * Each module's exports are checked against the lists below: a new data export fails the dump until it is exported.
 * Two tables the TS keeps private are read where they are written: HEAD_FITS's keys and build.ts's BOOT_CHARACTERS
 * expression come from the sources' text (Vite's `?raw`), so a change there fails the dump instead of going stale.
 */
import * as level1 from '../../../src/content/levels/level1';
import * as cityPlan from '../../../src/content/maps/cityPlan';
import * as errands from '../../../src/content/maps/errands';
import * as errandsLevel2 from '../../../src/content/maps/errands/level2';
import * as errandsLevel3 from '../../../src/content/maps/errands/level3';
import * as errandsLevel4 from '../../../src/content/maps/errands/level4';
import * as errandsLevel5 from '../../../src/content/maps/errands/level5';
import * as errandsLevel6 from '../../../src/content/maps/errands/level6';
import * as errandsLevel7 from '../../../src/content/maps/errands/level7';
import * as errandsLevel8 from '../../../src/content/maps/errands/level8';
import * as mapRows from '../../../src/content/maps/mapRows';
import * as storyMaps from '../../../src/content/maps/storyMaps';
import * as venicePlan from '../../../src/content/maps/venicePlan';
import * as briefArt from '../../../src/core/assets/briefArt';
import * as gomonaTiming from '../../../src/core/assets/gomonaAnimationTiming';
import * as gomonaCharacter from '../../../src/core/assets/gomonaCharacter';
import * as manifest from '../../../src/core/assets/manifest';
import * as menomaleTiming from '../../../src/core/assets/menomaleAnimationTiming';
import * as menomaleCharacter from '../../../src/core/assets/menomaleCharacter';
import * as nativeCast from '../../../src/core/assets/nativeCast';
import * as steedArt from '../../../src/core/assets/placeholders/steedArt';
import * as professorCharacter from '../../../src/core/assets/professorCharacter';
import * as edition from '../../../src/greenZoneEdition';
import { dataFile, fnv1a, type DataFile } from './_lib';

type Mod = Record<string, unknown>;

/**
 * The module's data exports named in `names`, in that order; fails when the module exports data (anything but a
 * function) the list does not name, or the list names something it does not export.
 */
function exportsOf(file: string, mod: Mod, names: readonly string[]): Record<string, unknown> {
  const data = Object.keys(mod).filter((k) => typeof mod[k] !== 'function');
  const extra = data.filter((k) => !names.includes(k));
  if (extra.length) throw new Error(`data dump: ${file} exports ${extra.join(', ')}, which no data file holds: export it`);
  const out: Record<string, unknown> = {};
  for (const k of names) {
    if (!(k in mod)) throw new Error(`data dump: ${file} has no export ${k}`);
    out[k] = mod[k];
  }
  return out;
}

/** A source file's text, as Vite serves it (`?raw`). */
async function sourceText(path: string): Promise<string> {
  return ((await import(/* @vite-ignore */ `/${path}?raw`)) as { default: string }).default;
}

/** FNV-1a over the UTF-8 bytes of the rows joined with "\n" (the maps' checksum; Godot computes the same). */
function rowsChecksum(rows: readonly string[]): number {
  return fnv1a(new TextEncoder().encode(rows.join('\n')));
}

/** A map's data file: its fields in the TS's order, then width, height and checksum. */
function mapFile(key: string, source: string, def: Mod): DataFile {
  const rows = def.rows as readonly string[];
  if (!Array.isArray(rows) || rows.some((r) => typeof r !== 'string')) throw new Error(`data dump: map ${key} has no rows`);
  for (const k of ['width', 'height', 'checksum']) if (k in def) throw new Error(`data dump: map ${key} has a field ${k} of its own`);
  return dataFile(`maps/${key}`, source, {
    ...def,
    width: Math.max(...rows.map((r) => r.length)),
    height: rows.length,
    checksum: rowsChecksum(rows),
  });
}

/** Each level's errand file, its one data export (checked: `exportsOf`) and its maps. */
function errandFile(level: number, mod: Mod): [string, Mod] {
  const file = `src/content/maps/errands/level${level}.ts`;
  const name = `LEVEL${level}_ERRAND_MAPS`;
  return [file, exportsOf(file, mod, [name])[name] as Mod];
}

const ERRAND_FILES: ReadonlyArray<[string, Mod]> = [
  errandFile(2, errandsLevel2 as Mod),
  errandFile(3, errandsLevel3 as Mod),
  errandFile(4, errandsLevel4 as Mod),
  errandFile(5, errandsLevel5 as Mod),
  errandFile(6, errandsLevel6 as Mod),
  errandFile(7, errandsLevel7 as Mod),
  errandFile(8, errandsLevel8 as Mod),
];

/** The plans' building lists, by identity: a map whose buildings are one of them names its plan as a source too. */
const PLAN_BUILDINGS: ReadonlyArray<[unknown, string]> = [
  [cityPlan.CITY_BUILDINGS, 'src/content/maps/cityPlan.ts'],
  [venicePlan.VENICE_BUILDINGS, 'src/content/maps/venicePlan.ts'],
  [venicePlan.ST_MARKS_BUILDINGS, 'src/content/maps/venicePlan.ts'],
  [venicePlan.LIDO_BUILDINGS, 'src/content/maps/venicePlan.ts'],
];

function mapFiles(): DataFile[] {
  const out: DataFile[] = [];
  const maps = storyMaps.STORY_MAPS as unknown as Record<string, Mod>;
  // Every errand stage is a stage of STORY_MAPS (errands/index.ts spreads them all into it): none is left out.
  const all = exportsOf('src/content/maps/errands/index.ts', errands as Mod, ['ERRAND_MAPS']).ERRAND_MAPS as Mod;
  for (const [file, m] of ERRAND_FILES) {
    for (const key of Object.keys(m)) {
      if (all[key] !== m[key] || maps[key] !== m[key]) throw new Error(`data dump: ${file}'s map ${key} is not STORY_MAPS's`);
    }
  }
  for (const [key, def] of Object.entries(maps)) {
    const errand = ERRAND_FILES.find(([, m]) => Object.prototype.hasOwnProperty.call(m, key));
    if (errand && errand[1][key] !== def) throw new Error(`data dump: map ${key} is not its errand file's`);
    const files = [errand ? errand[0] : 'src/content/maps/storyMaps.ts'];
    const plan = PLAN_BUILDINGS.find(([list]) => list === def.buildings);
    if (def.buildings !== undefined && !plan) throw new Error(`data dump: map ${key}'s buildings are in no plan`);
    if (plan) files.push(plan[1]);
    out.push(mapFile(key, files.join(', '), def));
  }
  // The Green Zone: LEVEL_1's rows as loadLevel parses them (base '.' by default), the theme its scene passes on.
  const L = level1.LEVEL_1;
  if (L.source.format !== 'ascii') throw new Error('data dump: LEVEL_1 is not ASCII');
  if (Object.prototype.hasOwnProperty.call(maps, 'greenzone')) throw new Error('data dump: a story map is called greenzone');
  out.push(mapFile('greenzone', 'src/content/levels/level1.ts', { level: L.id, theme: 'greenzone', base: '.', rows: L.source.rows }));
  return out;
}

function themesFile(): DataFile {
  const sm = exportsOf('src/content/maps/storyMaps.ts', storyMaps as Mod, ['THEMES', 'STORY_MAPS', 'APRON_BY_THEME']);
  const mr = exportsOf('src/content/maps/mapRows.ts', mapRows as Mod, ['APRON_BY_THEME']);
  if (sm.APRON_BY_THEME !== mr.APRON_BY_THEME) throw new Error('data dump: storyMaps.ts re-exports another APRON_BY_THEME');
  return dataFile('themes', 'src/content/maps/storyMaps.ts, src/content/maps/mapRows.ts', {
    THEMES: sm.THEMES,
    APRON_BY_THEME: mr.APRON_BY_THEME,
    // STORY_MAPS's keys in its order (each map is a file of its own, maps/<key>.json): the order the TS walks them in.
    STORY_MAP_KEYS: Object.keys(sm.STORY_MAPS as Mod),
  });
}

function planFiles(): DataFile[] {
  return [
    dataFile('plans/city', 'src/content/maps/cityPlan.ts', exportsOf('src/content/maps/cityPlan.ts', cityPlan as Mod, ['CITY_BUILDINGS', 'CITY_SPOTS'])),
    dataFile('plans/venice', 'src/content/maps/venicePlan.ts', exportsOf('src/content/maps/venicePlan.ts', venicePlan as Mod, [
      'VENICE_BUILDINGS', 'ST_MARKS_BUILDINGS', 'LIDO_BUILDINGS', 'VENICE_PLACES', 'ST_MARKS_PLACES', 'LIDO_PLACES',
      'LEVEL3_SPOTS', 'LEVEL3_LINES', 'LEVEL3_SAYS',
    ])),
  ];
}

function levelFile(): DataFile {
  const e = exportsOf('src/content/levels/level1.ts', level1 as Mod, ['GREEN_ZONE_ROAD', 'LEVEL_1']);
  const rows = level1.buildGreenZoneRows();
  const L = level1.LEVEL_1;
  if (L.source.format !== 'ascii' || JSON.stringify(L.source.rows) !== JSON.stringify(rows)) {
    throw new Error('data dump: LEVEL_1 does not hold buildGreenZoneRows()');
  }
  return dataFile('levels/level1', 'src/content/levels/level1.ts', { GREEN_ZONE_ROAD: e.GREEN_ZONE_ROAD, buildGreenZoneRows: rows, LEVEL_1: e.LEVEL_1 });
}

/** HEAD_FITS (manifest.ts keeps it private): its keys read from the source, each skin's `headFit`. */
async function headFits(): Promise<{ table: Record<string, unknown>; fallback: unknown }> {
  const text = await sourceText('src/core/assets/manifest.ts');
  const m = /\nconst HEAD_FITS: [^\n]*= \{\n([\s\S]*?)\n\};\n/.exec(text);
  if (!m) throw new Error('data dump: HEAD_FITS not found in manifest.ts');
  const keys = [...m[1]!.matchAll(/^ {2}(\w+):/gm)].map((x) => x[1]!);
  if (!keys.length) throw new Error('data dump: HEAD_FITS has no keys');
  const chars = manifest.CHARACTERS as Record<string, unknown>;
  const table: Record<string, unknown> = {};
  for (const k of keys) {
    if (!(k in chars)) throw new Error(`data dump: HEAD_FITS names ${k}, no character`);
    table[k] = manifest.headFit(k as manifest.CharacterKey);
  }
  // KNIGHT_HEAD, the fit of every other skin: what headFit gives a key the table lacks.
  const fallback = manifest.headFit('\u0000' as manifest.CharacterKey);
  for (const k of Object.keys(chars)) {
    if (!keys.includes(k) && manifest.headFit(k as manifest.CharacterKey) !== fallback) throw new Error(`data dump: headFit(${k}) is not the table's`);
  }
  return { table, fallback };
}

/** build.ts's BOOT_CHARACTERS (private): its expression, checked against the source, over the live CHARACTERS. */
async function bootCharacters(): Promise<string[]> {
  const text = await sourceText('src/core/assets/build.ts');
  const expr =
    "const BOOT_CHARACTERS = [\n  ...new Set(['zampano', 'bagnaskiz', 'cat', ...Object.values(CHARACTERS as Record<string, CharacterDef>).filter((d) => d.sheet || d.atlas).map((d) => d.key)]),\n];";
  if (!text.includes(expr)) throw new Error('data dump: build.ts BOOT_CHARACTERS changed: update data.dump.ts');
  const defs = Object.values(manifest.CHARACTERS as Record<string, manifest.CharacterDef>);
  return [...new Set(['zampano', 'bagnaskiz', 'cat', ...defs.filter((d) => d.sheet || d.atlas).map((d) => d.key)])];
}

async function manifestFile(): Promise<DataFile> {
  const m = exportsOf('src/core/assets/manifest.ts', manifest as Mod, [
    'ANIMS', 'COMBAT_ANIMS', 'SHEET_DIRS', 'CAST_KEYS', 'PLAYABLE_CHARACTER_KEYS', 'PLAY_AS', 'ARMOURED_SKINS',
    'DREAM_ARMOUR', 'RUN_ICON', 'CHARACTERS', 'SPRITES', 'GEAR_FIT', 'PLUNDER_KEYS', 'STORY_ITEM_KEYS',
    'BAND_STRIP_KEYS', 'TILE_VARIANTS',
  ]);
  const gt = exportsOf('src/core/assets/gomonaAnimationTiming.ts', gomonaTiming as Mod, ['GOMONA_ANIMS']);
  const gc = exportsOf('src/core/assets/gomonaCharacter.ts', gomonaCharacter as Mod, ['GOMONA_CHARACTER']);
  const mt = exportsOf('src/core/assets/menomaleAnimationTiming.ts', menomaleTiming as Mod, ['MENOMALE_ANIMS']);
  const mc = exportsOf('src/core/assets/menomaleCharacter.ts', menomaleCharacter as Mod, ['MENOMALE_CHARACTER']);
  const pc = exportsOf('src/core/assets/professorCharacter.ts', professorCharacter as Mod, ['PROFESSOR_CHARACTER']);
  const nc = exportsOf('src/core/assets/nativeCast.ts', nativeCast as Mod, ['HUMAN_CAST_KEYS', 'HUMAN_CAST', 'DOGE_CHARACTER']);
  const st = exportsOf('src/core/assets/placeholders/steedArt.ts', steedArt as Mod, [
    'STEED_FRAMES', 'STEED_SCHEMES', 'STEED_SCHEME_INDEX', 'STEED_W', 'STEED_H', 'STEED_ANCHOR', 'STEED_SADDLE',
  ]);
  // nativeCast.ts's HUMANS (private): each human's pack (humanPack) and box (HUMAN_CAST's body), in its order.
  const humans: Record<string, unknown> = {};
  for (const key of nativeCast.HUMAN_CAST_KEYS) {
    const def = nativeCast.HUMAN_CAST[key]!;
    humans[key] = { box: def.body!.box, pack: nativeCast.humanPack(key) };
  }
  const fits = await headFits();
  const skins = manifest.ARMOURED_SKINS as ReadonlySet<string>;
  return dataFile(
    'manifest',
    'src/core/assets/manifest.ts, src/core/assets/build.ts, src/core/assets/gomonaAnimationTiming.ts, src/core/assets/gomonaCharacter.ts, ' +
      'src/core/assets/menomaleAnimationTiming.ts, src/core/assets/menomaleCharacter.ts, src/core/assets/professorCharacter.ts, ' +
      'src/core/assets/nativeCast.ts, src/core/assets/placeholders/steedArt.ts',
    {
      ANIMS: m.ANIMS,
      COMBAT_ANIMS: m.COMBAT_ANIMS,
      SHEET_DIRS: m.SHEET_DIRS,
      CAST_KEYS: m.CAST_KEYS,
      CHARACTERS: m.CHARACTERS,
      SPRITES: m.SPRITES,
      PLAYABLE_CHARACTER_KEYS: m.PLAYABLE_CHARACTER_KEYS,
      PLAY_AS: m.PLAY_AS,
      ARMOURED_SKINS: [...skins],
      DREAM_ARMOUR: m.DREAM_ARMOUR,
      HEAD_FITS: fits.table,
      defaultHeadFit: fits.fallback,
      GEAR_FIT: m.GEAR_FIT,
      PLUNDER_KEYS: m.PLUNDER_KEYS,
      STORY_ITEM_KEYS: m.STORY_ITEM_KEYS,
      BAND_STRIP_KEYS: m.BAND_STRIP_KEYS,
      TILE_VARIANTS: m.TILE_VARIANTS,
      RUN_ICON: m.RUN_ICON,
      BOOT_CHARACTERS: await bootCharacters(),
      GOMONA_ANIMS: gt.GOMONA_ANIMS,
      GOMONA_CHARACTER: gc.GOMONA_CHARACTER,
      MENOMALE_ANIMS: mt.MENOMALE_ANIMS,
      MENOMALE_CHARACTER: mc.MENOMALE_CHARACTER,
      PROFESSOR_CHARACTER: pc.PROFESSOR_CHARACTER,
      HUMAN_CAST_KEYS: nc.HUMAN_CAST_KEYS,
      HUMANS: humans,
      HUMAN_CAST: nc.HUMAN_CAST,
      DOGE_CHARACTER: nc.DOGE_CHARACTER,
      STEED_FRAMES: st.STEED_FRAMES,
      STEED_SCHEMES: st.STEED_SCHEMES,
      STEED_SCHEME_INDEX: st.STEED_SCHEME_INDEX,
      STEED_W: st.STEED_W,
      STEED_H: st.STEED_H,
      STEED_ANCHOR: st.STEED_ANCHOR,
      STEED_SADDLE: st.STEED_SADDLE,
    },
  );
}

/** The edition's cut bank manifests (see the header): the bank's manifest as the dev server serves it from public/. */
async function editionBankFiles(): Promise<DataFile[]> {
  const out: DataFile[] = [];
  for (const bank of edition.EDITION_BANKS) {
    const res = await fetch(`/${bank}/manifest.json`);
    if (!res.ok) throw new Error(`data dump: public/${bank}/manifest.json: HTTP ${res.status}`);
    const cut = edition.editionBank((await res.json()) as edition.BankManifest);
    out.push(dataFile(`edition/${bank.replaceAll('-', '_')}`, `src/greenZoneEdition.ts, public/${bank}/manifest.json`, {
      manifest: JSON.stringify(cut.manifest),
      files: cut.files,
    }));
  }
  return out;
}

export async function dump(): Promise<DataFile[]> {
  return [
    ...mapFiles(),
    themesFile(),
    ...planFiles(),
    levelFile(),
    await manifestFile(),
    dataFile('brief_art', 'src/core/assets/briefArt.ts', exportsOf('src/core/assets/briefArt.ts', briefArt as Mod, ['BRIEF_STRIPS'])),
    dataFile('green_zone_edition', 'src/greenZoneEdition.ts', exportsOf('src/greenZoneEdition.ts', edition as Mod, [
      'EDITION_TAGS', 'WALK_CHARACTERS', 'EDITION_BOOT', 'EDITION_BANKS', 'EDITION_ZONES', 'EDITION_FILES',
    ])),
    ...(await editionBankFiles()),
  ];
}
