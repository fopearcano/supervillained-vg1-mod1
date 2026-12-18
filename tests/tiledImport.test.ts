import { copyFileSync, cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { STORY_MAPS, LEVEL_1 } from '../scripts/shared/tables';
import { mapFileValue, readDataText, serializeData, encData } from '../scripts/shared/godotData';
import { buildExport, inventory, writePackage, MANIFEST_FILE, type ExportManifest } from '../scripts/tiled/export';
import { sheetColumns } from '../scripts/tiled/art';
import { CHAPTERS_DIR, lastScenes, mapUsage } from '../scripts/tiled/chapters';
import { fixFloorEdges, main, planImport, resizeShift, spliceFloorDesigns, writeRows } from '../scripts/tiled/import';
import { GENERATED_STAGES, checkGrid, gridToRows, groundByName, propByKind, rowsToGrid, sameGrid } from '../scripts/tiled/maps';
import { decodePng, encodePng } from '../scripts/tiled/png';
import { extractZip, readZip } from '../scripts/tiled/zip';

const ROOT = process.cwd();

interface TmjLayer {
  name: string;
  data: number[];
  width?: number;
  height?: number;
  offsetx?: number;
  offsety?: number;
  type?: string;
  visible?: boolean;
  locked?: boolean;
  properties?: { name: string; value: unknown }[];
  /** A group's layers. */
  layers?: TmjLayer[];
}
interface Tmj {
  width: number;
  height: number;
  layers: TmjLayer[];
  tilesets: { firstgid: number; source: string }[];
}
interface Tsj {
  tilecount: number;
  tiles: { id: number; properties: { name: string; value: unknown }[] }[];
}

let exported: ReturnType<typeof buildExport>;
const dirs: string[] = [];

/** A fresh copy of the exported package in a temporary folder. */
function pkg(): string {
  const dir = mkdtempSync(join(tmpdir(), 'sv-tiled-'));
  dirs.push(dir);
  writePackage(exported.files, dir);
  return dir;
}

const readTmj = (dir: string, file: string) => JSON.parse(readFileSync(join(dir, file), 'utf8')) as Tmj;
const writeTmj = (dir: string, file: string, m: Tmj) => writeFileSync(join(dir, file), JSON.stringify(m));

/** The gid of the first tile whose properties pass the test, in a map's tilesets. */
function gid(dir: string, file: string, m: Tmj, test: (p: Record<string, unknown>) => boolean, from?: string): number {
  for (const ts of m.tilesets) {
    if (from && !ts.source.includes(from)) continue;
    const tsj = JSON.parse(readFileSync(join(dir, dirname(file), ts.source), 'utf8')) as Tsj;
    for (const t of tsj.tiles) {
      const p = Object.fromEntries(t.properties.map((x) => [x.name, x.value]));
      if (test(p)) return ts.firstgid + t.id;
    }
  }
  throw new Error('no such tile');
}

/** Every layer, groups' layers included, depth first. */
const allLayers = (list: TmjLayer[]): TmjLayer[] => list.flatMap((l) => [l, ...(l.layers ? allLayers(l.layers) : [])]);
const layer = (m: Tmj, name: string) => allLayers(m.layers).find((l) => l.name === name)!;
const file = (key: string) => (exported.manifest.maps[key] as ExportManifest['maps'][string]).file;
const readTmjFrom = (key: string) => JSON.parse(new TextDecoder().decode(exported.files.get(file(key))!)) as Tmj;
/** A map's data file (what the import writes for it), and its value as a written text holds it. */
const MAP = (key: string) => `godot/data/maps/${key}.json`;
const LEVEL1 = 'godot/data/levels/level1.json';
const GREEN_ZONE_MAP = 'godot/data/maps/greenzone.json';
const valueOf = (text: string) => readDataText(text).value;
const rowsIn = (text: string) => valueOf(text).rows as string[];
/** The repository's text of a data file. */
const repoText = (file: string) => readFileSync(join(ROOT, file), 'utf8');

/** A root of its own holding what the Tiled tools read (the maps' data, the chapters, the banks' manifests): a copy. */
function scratchRoot(): string {
  const root = mkdtempSync(join(tmpdir(), 'sv-tiled-root-'));
  dirs.push(root);
  for (const rel of ['godot/data/themes.json', LEVEL1, 'godot/art/environment-ink/manifest.json', 'godot/art/environment-ink-vibrant/manifest.json']) {
    mkdirSync(dirname(join(root, rel)), { recursive: true });
    copyFileSync(join(ROOT, rel), join(root, rel));
  }
  cpSync(join(ROOT, 'godot/data/maps'), join(root, 'godot/data/maps'), { recursive: true });
  cpSync(join(ROOT, CHAPTERS_DIR), join(root, CHAPTERS_DIR), { recursive: true });
  return root;
}

/** Rewrites a data file of a root with the codec (a map file's width, height and checksum following its rows). */
function rewriteData(root: string, file: string, change: (v: Record<string, unknown>) => void, source?: string): void {
  const { source: was, value } = readDataText(readFileSync(join(root, file), 'utf8'));
  change(value);
  const out = file.startsWith('godot/data/maps/') ? mapFileValue(value) : value;
  writeFileSync(join(root, file), serializeData(source ?? was, encData(out) as Record<string, unknown>));
}

/** A row with the tile at column i set to `ch`. */
const withTile = (row: string, i: number, ch: string) => row.slice(0, i) + ch + row.slice(i + 1);

beforeAll(() => {
  exported = buildExport(ROOT);
}, 60_000);

afterAll(() => {
  for (const d of dirs) rmSync(d, { recursive: true, force: true });
});

describe('tiled export', () => {
  it('exports every map, the Green Zone included, with its levels and scenes', () => {
    const keys = Object.keys(exported.manifest.maps).sort();
    expect(keys).toEqual(['greenZone', ...Object.keys(STORY_MAPS)].sort());
    expect(exported.manifest.maps.study!.chapters).toEqual([1, 8]);
    expect(exported.manifest.maps.study!.scenes).toEqual(['1.2', '1.5', '8.2']);
    expect(exported.manifest.maps.plain!.scenes).toEqual(['7.3']);
    expect(exported.manifest.maps.lawn!.file).toBe('maps/unused/lawn.tmj');
    expect(exported.manifest.maps.greenZone!.rows).toEqual([...(LEVEL_1.source as { rows: readonly string[] }).rows]);
  });

  it('gives each delivered floor design its own layer, as delivered', () => {
    const env = JSON.parse(readFileSync(join(ROOT, 'godot/art/environment-ink/manifest.json'), 'utf8')) as { floorDesigns: Record<string, { tiles: Record<string, string> }> };
    for (const [key, design] of Object.entries(env.floorDesigns)) {
      if (key === '1:arcade') continue;
      const [c, map] = key.split(':');
      expect(exported.manifest.maps[map!]!.floor[c!]!.tiles, key).toEqual(design.tiles);
      const tmj = JSON.parse(new TextDecoder().decode(exported.files.get(file(map!))!)) as Tmj;
      expect(layer(tmj, `floor art (level ${c})`).data.filter(Boolean).length, key).toBe(Object.keys(design.tiles).length);
    }
  });

  it('finds the levels that stage each map in the chapter scripts', () => {
    // The Godot game's chapters (godot/src/content/campaign/chapters/chN.gd), since phase 16.
    const u = mapUsage(ROOT, new Set(Object.keys(STORY_MAPS)));
    expect([...u.get('neighborhood')!.chapters].sort()).toEqual([1, 8]);
    expect(u.has('desert')).toBe(false);
    expect([...lastScenes(ROOT)].map(([c, s]) => `${c}:${s}`)).toEqual(['1:1.5', '2:2.3', '3:3.4', '4:4.3', '5:5.5', '6:6.3', '7:7.9', '8:8.4']);
  });

  it('reads every form a Godot chapter stages a map in, and none in a comment or a string', () => {
    // A chapter of its own in a root of its own: the forms chN.gd uses (S.stage, ctx.set_stage, a "stage" entry, a call
    // over two lines, quotes of both kinds), a sub-level's script (its lambdas included), a static var and a helper
    // (the level's, no sub-level's), and stage calls that are no calls (a comment, text inside strings).
    const root = mkdtempSync(join(tmpdir(), 'sv-tiled-chapters-'));
    dirs.push(root);
    mkdirSync(join(root, CHAPTERS_DIR), { recursive: true });
    writeFileSync(join(root, CHAPTERS_DIR, 'chapters.gd'), 'static func all() -> void:\n\tS.stage("lawn")\n');
    writeFileSync(
      join(root, CHAPTERS_DIR, 'ch9.gd'),
      [
        '## Port of src/content/campaign/chapters/ch9.ts',
        'class_name Ch9',
        'extends RefCounted',
        '# S.stage("desert"): a comment stages nothing.',
        '',
        'static func _sub_9_1() -> CampaignTypes.SubLevelDef:',
        '\treturn CampaignTypes.SubLevelDef.new(',
        '\t\t"9.1",',
        '\t\t"A TITLE, WITH A COMMA (AND A BRACKET",',
        '\t\t"IT SAYS S.stage(\'lawn\') AND \'stage\': \'interior\' IN A STRING; HE\'S \\"STAGED\\" (stage(\\"desert\\")).",',
        '\t\t"ADAPTATION",',
        '\t\tCh9.script_9_1)',
        '',
        '',
        'static func script_9_1() -> Array[Step]:',
        '\treturn [',
        '\t\tS.stage(',
        '\t\t\t"fair", {"at": "S"}),',
        '\t\tS.call_fn(func(ctx: StoryScene) -> void:',
        "\t\t\tctx.set_stage('road')),",
        '\t\tS.walk({"stage": "study", "goal": "E"}),',
        '\t\tS.stage("nowhere"),',
        '\t]',
        '',
        '',
        'static func _sub_9_9() -> CampaignTypes.SubLevelDef:',
        '\treturn CampaignTypes.SubLevelDef.new("9.9", "T", "H", "S", Ch9.script_9_9)',
        '',
        '',
        'static func script_9_9() -> Array[Step]:',
        '\treturn [S.stage("fair")]',
        '',
        '',
        'static func _sub_9_10() -> CampaignTypes.SubLevelDef:',
        '\treturn CampaignTypes.SubLevelDef.new("9.10", "T", "H", "S", Ch9.script_9_10)',
        '',
        '',
        'static func script_9_10() -> Array[Step]:',
        '\treturn []',
        '',
        '',
        "static var SIDE: Array[Step] = [S.stage('ship')]",
        '',
        '',
        'static func _helper() -> Array[Step]:',
        '\treturn [S.stage("palace")]',
        '',
      ].join('\n'),
    );
    const keys = new Set(['desert', 'lawn', 'interior', 'fair', 'road', 'study', 'ship', 'palace']);
    const u = mapUsage(root, keys);
    const seen = [...u].sort(([a], [b]) => a.localeCompare(b)).map(([k, x]) => `${k}: ${[...x.chapters].join(',')} ${[...x.scenes].sort().join(',')}`.trim());
    expect(seen).toEqual(['fair: 9 9.1,9.9', 'palace: 9', 'road: 9 9.1', 'ship: 9', 'study: 9 9.1']);
    expect([...lastScenes(root)]).toEqual([[9, '9.10']]);
  });

  it('gives each map its kind: an errand for the stages the TS kept in its errand files, the story\'s for the others', () => {
    const kinds = Object.entries(exported.manifest.maps).map(([k, m]) => [k, m.kind] as const);
    expect(kinds.filter(([, kind]) => kind === 'errand').map(([k]) => k).sort()).toEqual(
      ['burnedQuarter', 'corfu', 'deckToDeck', 'dreamScraps', 'farms', 'lido', 'longWayRound', 'sailingQuays', 'tourney', 'wintercamp', 'zarastreets', 'zarawalls'],
    );
    expect(kinds.filter(([, kind]) => kind === 'greenzone').map(([k]) => k)).toEqual(['greenZone']);
    expect(kinds.filter(([, kind]) => kind !== 'errand' && kind !== 'greenzone').every(([, kind]) => kind === 'story')).toBe(true);
  });
});

describe('tiled import', () => {
  it('changes nothing when nothing was edited', () => {
    const r = planImport(ROOT, pkg());
    expect(r.ok).toBe(true);
    expect(r.writes.size).toBe(0);
    expect(r.maps.every((m) => m.status === 'unchanged')).toBe(true);
    // Nothing to say about a package as it was exported.
    expect([...r.general, ...r.maps.flatMap((m) => m.issues)]).toEqual([]);
  });

  it('reads a zipped package', () => {
    const zipDir = mkdtempSync(join(tmpdir(), 'sv-tiled-zip-'));
    dirs.push(zipDir);
    writePackage(exported.files, join(zipDir, 'unzipped'), join(zipDir, 'p.zip'));
    const out = join(zipDir, 'out');
    extractZip(readZip(readFileSync(join(zipDir, 'p.zip'))), out);
    expect(planImport(ROOT, out).ok).toBe(true);
  });

  it('writes moved markers, new props and new ground into the map rows', () => {
    const dir = pkg();
    const f = file('study');
    const m = readTmj(dir, f);
    const w = m.width;
    const old = rowsToGrid(STORY_MAPS.study!.rows, STORY_MAPS.study!.base);
    const markers = layer(m, 'markers').data;
    const from = old.cells.findIndex((c) => c.marker === '7');
    const to = old.cells.findIndex((c, k) => k > from + 1 && !c.marker && !c.prop && c.ground === groundByName('floor'));
    markers[to] = markers[from]!;
    markers[from] = 0;
    const desk = gid(dir, f, m, (p) => p.prop === 'desk');
    const propAt = old.cells.findIndex((c, k) => k !== to && k > w && !c.marker && !c.prop && c.ground === groundByName('floor'));
    layer(m, 'props').data[propAt] = desk;
    const carpet = gid(dir, f, m, (p) => p.ground === 'carpet');
    const carpetAt = old.cells.findIndex((c, k) => k !== to && k !== propAt && !c.marker && !c.prop && c.ground === groundByName('floor'));
    layer(m, 'ground').data[carpetAt] = carpet;
    writeTmj(dir, f, m);

    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    // Only the study's own data file is written: the other maps' files stay as they were.
    expect([...r.writes.keys()]).toEqual([MAP('study')]);
    const text = r.writes.get(MAP('study'))!;
    const rows = rowsIn(text);
    const want = rowsToGrid(STORY_MAPS.study!.rows, STORY_MAPS.study!.base);
    want.cells[to] = { ...want.cells[to]!, marker: '7' };
    want.cells[from] = { ground: want.cells[from]!.ground };
    want.cells[propAt] = { ...want.cells[propAt]!, prop: 'desk' };
    want.cells[carpetAt] = { ground: groundByName('carpet')! };
    expect(rows).toEqual(gridToRows(want).rows);
    // The rest of the file as it was, its size and checksum following the rows.
    const { source, value } = readDataText(repoText(MAP('study')));
    expect(text).toBe(serializeData(source, encData(mapFileValue({ ...value, rows })) as Record<string, unknown>));
    expect(r.maps.find((x) => x.key === 'study')!.lines.join('\n')).toMatch(/marker 7 moved/);
  });

  it('refuses a map whose start or a marker the scenes read was removed', () => {
    const dir = pkg();
    const f = file('venice');
    const m = readTmj(dir, f);
    const markers = layer(m, 'markers').data;
    const s = gid(dir, f, m, (p) => p.marker === 'S');
    const two = gid(dir, f, m, (p) => p.marker === '2');
    for (let k = 0; k < markers.length; k++) if (markers[k] === s || markers[k] === two) markers[k] = 0;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.writes.size).toBe(0);
    expect(r.report).toMatch(/no start/);
    expect(r.report).toMatch(/marker 2 removed/);
  });

  it('refuses a second copy of a marker', () => {
    const dir = pkg();
    const f = file('fair');
    const m = readTmj(dir, f);
    const markers = layer(m, 'markers').data;
    const one = gid(dir, f, m, (p) => p.marker === '1');
    const free = markers.findIndex((g, k) => !g && layer(m, 'props').data[k] === 0 && layer(m, 'ground').data[k] !== 0 && k > m.width * 3);
    markers[free] = one;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.report).toMatch(/marker 1 appears 2 times/);
  });

  it('writes a repainted floor design into both art banks', () => {
    const dir = pkg();
    const f = file('study');
    const m = readTmj(dir, f);
    const floor = layer(m, 'floor art (level 1)').data;
    const rug = gid(dir, f, m, (p) => p.frame === 'floorArt_rug_0_0', 'ch01_study/floor');
    const planks = gid(dir, f, m, (p) => typeof p.frame === 'string' && p.frame.startsWith('floorArt_planks_'), 'ch01_study/floor');
    // A planks tile (the study's floor) made rug.
    const at = floor.findIndex((g, k) => k > m.width * 2 && g !== 0 && g >= planks && g < planks + 64 && g !== rug);
    floor[at] = rug;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    expect([...r.writes.keys()].sort()).toEqual(['godot/art/environment-ink-vibrant/manifest.json', 'godot/art/environment-ink/manifest.json']);
    for (const [name, text] of r.writes) {
      const before = JSON.parse(readFileSync(join(ROOT, name), 'utf8')) as { floorDesigns: Record<string, { tiles: Record<string, string> }> };
      const after = JSON.parse(text) as typeof before;
      expect(after.floorDesigns['8:study']).toEqual(before.floorDesigns['8:study']);
      expect(after.floorDesigns['1:study']!.tiles[String(at)]).toMatch(/^floorArt_rug_/);
      // The unchanged entries keep their exact text.
      const raw = readFileSync(join(ROOT, name), 'utf8');
      const piece = raw.slice(raw.indexOf('"2:jerusalem"'), raw.indexOf('"2:fair"'));
      expect(text).toContain(piece);
    }
  });

  it('fits a floor design to a ground edit: no floor art left on water', () => {
    const dir = pkg();
    const f = file('neighborhood');
    const m = readTmj(dir, f);
    const water = gid(dir, f, m, (p) => p.ground === 'water');
    const floor = layer(m, 'floor art (level 1)').data;
    const at = floor.findIndex((g, k) => g !== 0 && k > m.width * 4 && layer(m, 'markers').data[k] === 0 && layer(m, 'props').data[k] === 0);
    layer(m, 'ground').data[at] = water;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    for (const name of ['godot/art/environment-ink/manifest.json', 'godot/art/environment-ink-vibrant/manifest.json']) {
      const after = JSON.parse(r.writes.get(name)!) as { floorDesigns: Record<string, { tiles: Record<string, string> }> };
      expect(after.floorDesigns['1:neighborhood']!.tiles[String(at)]).toBeUndefined();
      expect(after.floorDesigns['8:neighborhood']!.tiles[String(at)]).toBeUndefined();
    }
  });

  it('refuses floor art from another zone than the level draws the map with', () => {
    const dir = pkg();
    const f = file('study');
    const m = readTmj(dir, f);
    const floor = layer(m, 'floor art (level 1)').data;
    const other = gid(dir, f, m, (p) => typeof p.frame === 'string' && p.frame.startsWith('floorArt_'), 'ch08_study/floor');
    floor[floor.findIndex((g) => g !== 0)] = other;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.report).toMatch(/ch08_study/);
  });

  it('refuses an edit over a newer change in the repository, unless forced', () => {
    const dir = pkg();
    const f = file('fair');
    const m = readTmj(dir, f);
    const sand = gid(dir, f, m, (p) => p.ground === 'sand');
    layer(m, 'ground').data[m.width + 1] = sand;
    writeTmj(dir, f, m);
    const man = JSON.parse(readFileSync(join(dir, MANIFEST_FILE), 'utf8')) as ExportManifest;
    const rows = [...man.maps.fair!.rows];
    rows[2] = rows[2]!.slice(0, 2) + (rows[2]![2] === '.' ? ',' : '.') + rows[2]!.slice(3);
    man.maps.fair!.rows = rows;
    writeFileSync(join(dir, MANIFEST_FILE), JSON.stringify(man));
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.report).toMatch(/changed in the repository since the export/);
    expect(planImport(ROOT, dir, { force: true }).ok).toBe(true);
  });

  // Was "writes a structured map out in full, leaving the other generated maps alone": a TS map whose rows a
  // generator made (structureStoryRows) became a literal, the other generated ones stayed calls. In the data files every
  // map's rows are written out already: an edited one is written whole into its own file, and no other map's file is
  // touched (the desert's rows were made by structureStoryRows, zara's still are in the TS).
  it("writes an edited map whole into its own data file, leaving the other maps' files alone", () => {
    const dir = pkg();
    const f = file('desert');
    const m = readTmj(dir, f);
    const palm = gid(dir, f, m, (p) => p.prop === 'palm');
    const props = layer(m, 'props').data;
    const grid = rowsToGrid(STORY_MAPS.desert!.rows, STORY_MAPS.desert!.base);
    const at = grid.cells.findIndex((c, k) => k > m.width * 2 && !c.prop && !c.marker && c.ground === groundByName('sand'));
    props[at] = palm;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    expect([...r.writes.keys()]).toEqual([MAP('desert')]);
    const v = valueOf(r.writes.get(MAP('desert'))!);
    const rows = v.rows as string[];
    expect(rows[Math.floor(at / m.width)]![at % m.width]).toBe(propByKind('palm')!.symbol);
    expect(rows.filter((x, j) => x !== STORY_MAPS.desert!.rows[j]).length).toBe(1);
    expect([v.theme, v.base, v.width, v.height]).toEqual([STORY_MAPS.desert!.theme, STORY_MAPS.desert!.base, m.width, m.height]);
    expect(v.checksum).toBe(mapFileValue({ rows }).checksum);
    expect(v.checksum).not.toBe(valueOf(repoText(MAP('desert'))).checksum);
    expect(r.writes.has(MAP('zara'))).toBe(false);
  });

  // Was "writes an edited Green Zone as literal rows, with a warning": the TS's buildGreenZoneRows() call became a
  // literal. In the data the Green Zone's rows are LEVEL_1.source.rows of godot/data/levels/level1.json (what the walk
  // plays), the same file's buildGreenZoneRows and godot/data/maps/greenzone.json's rows, which the Godot tests keep
  // equal: the edit lands in all three. The warning still holds (GREEN_ZONE_ROAD and the walk's own checks).
  it('writes an edited Green Zone where the game reads it, with a warning', () => {
    const dir = pkg();
    const f = file('greenZone');
    const m = readTmj(dir, f);
    const fountain = gid(dir, f, m, (p) => p.prop === 'fountain');
    const grid = rowsToGrid((LEVEL_1.source as { rows: readonly string[] }).rows, '.');
    const at = grid.cells.findIndex((c, k) => k > m.width * 10 && !c.prop && !c.marker && c.ground === groundByName('grass'));
    layer(m, 'props').data[at] = fountain;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    expect([...r.writes.keys()].sort()).toEqual([LEVEL1, GREEN_ZONE_MAP].sort());
    const level = valueOf(r.writes.get(LEVEL1)!);
    const rows = (level.LEVEL_1 as { source: { rows: string[] } }).source.rows;
    expect(rows[Math.floor(at / m.width)]![at % m.width]).toBe('F');
    expect(level.buildGreenZoneRows).toEqual(rows);
    expect(level.GREEN_ZONE_ROAD).toEqual(valueOf(repoText(LEVEL1)).GREEN_ZONE_ROAD);
    const map = valueOf(r.writes.get(GREEN_ZONE_MAP)!);
    expect(map.rows).toEqual(rows);
    expect(map.checksum).toBe(mapFileValue({ rows }).checksum);
    expect(r.report).toMatch(/the Green Zone \(1\.0\) changed/);
  });

  it("writes a map's own rows back byte for byte, every data file the import may write (the Green Zone's three included)", () => {
    const entries = inventory(ROOT);
    const texts = writeRows(ROOT, new Map(), entries.map((e) => ({ source: e.source, rows: e.rows })));
    expect([...texts.keys()].sort()).toEqual([...Object.keys(STORY_MAPS).map(MAP), LEVEL1, GREEN_ZONE_MAP].sort());
    for (const [f, text] of texts) expect(text, f).toBe(repoText(f));
  });

  it('reads the maps of the root it is given, and writes into that root\'s data files', () => {
    // A root whose desert and Green Zone differ from the repository's by a tile, the desert's file with a source of its own.
    const root = scratchRoot();
    const desert = [...STORY_MAPS.desert!.rows];
    const dj = desert.findIndex((r, j) => j > 1 && r.includes('-'));
    desert[dj] = withTile(desert[dj]!, desert[dj]!.indexOf('-'), ':');
    rewriteData(root, MAP('desert'), (v) => (v.rows = [...desert]), 'a test root');
    const gz = [...(LEVEL_1.source as { rows: readonly string[] }).rows];
    const gj = gz.findIndex((r, j) => j > 20 && r.includes('.'));
    gz[gj] = withTile(gz[gj]!, gz[gj]!.indexOf('.'), ',');
    rewriteData(root, LEVEL1, (v) => {
      (v.LEVEL_1 as { source: { rows: string[] } }).source.rows = [...gz];
      v.buildGreenZoneRows = [...gz];
    });
    rewriteData(root, GREEN_ZONE_MAP, (v) => (v.rows = [...gz]));
    const inv = new Map(inventory(root).map((e) => [e.key, e]));
    expect(inv.get('desert')!.rows).toEqual(desert);
    expect(inv.get('greenZone')!.rows).toEqual(gz);
    expect(inv.get('fair')!.rows).toEqual([...STORY_MAPS.fair!.rows]);
    // The package (made from the repository) edits the desert: over the root's newer desert it is refused, then forced
    // into the root's own file (its source kept, every other file of the root as it is).
    const dir = pkg();
    const f = file('desert');
    const m = readTmj(dir, f);
    const at = rowsToGrid(STORY_MAPS.desert!.rows, STORY_MAPS.desert!.base).cells.findIndex((c, k) => k > m.width * (dj + 2) && !c.prop && !c.marker && c.ground === groundByName('sand'));
    layer(m, 'props').data[at] = gid(dir, f, m, (p) => p.prop === 'palm');
    writeTmj(dir, f, m);
    expect(planImport(ROOT, dir).ok).toBe(true);
    const refused = planImport(root, dir);
    expect(refused.ok).toBe(false);
    expect(refused.report).toMatch(/changed in the repository since the export/);
    const r = planImport(root, dir, { force: true });
    expect(r.ok, r.report).toBe(true);
    expect([...r.writes.keys()]).toEqual([MAP('desert')]);
    const back = readDataText(r.writes.get(MAP('desert'))!);
    expect(back.source).toBe('a test root');
    expect((back.value.rows as string[])[Math.floor(at / m.width)]![at % m.width]).toBe(propByKind('palm')!.symbol);
    // Green Zone rows that differ between the files that hold them: the export refuses the root.
    rewriteData(root, GREEN_ZONE_MAP, (v) => (v.rows = [...(LEVEL_1.source as { rows: readonly string[] }).rows]));
    expect(() => inventory(root)).toThrow(/the Green Zone's rows differ: godot\/data\/maps\/greenzone\.json \(rows\)/);
  });

  it('writes only rows, and only printable ones, into a data file', () => {
    const rows = (bad: string) => [{ source: { file: MAP('desert'), path: ['rows'] }, rows: [...STORY_MAPS.desert!.rows.slice(0, 2), bad] }];
    expect(() => writeRows(ROOT, new Map(), rows('S\tE'))).toThrow(/a row holds a character no map can hold/);
    expect(() => writeRows(ROOT, new Map(), rows('S\u00e9E'))).toThrow(/a row holds a character no map can hold/);
    expect(() => writeRows(ROOT, new Map(), [{ source: { file: MAP('desert'), path: ['theme'] }, rows: ['S.E'] }])).toThrow(/theme is not a map's rows/);
    expect(() => writeRows(ROOT, new Map(), [{ source: { file: 'src/content/maps/storyMaps.ts', path: ['rows'] }, rows: ['S.E'] }])).toThrow(/is not a data file of godot\/data\//);
  });

  it('finds repainted tiles and cuts them back to their frame', () => {
    const dir = pkg();
    const png = join(dir, 'tilesets/ch01_study/ground.png');
    const img = decodePng(readFileSync(png));
    const t = exported.manifest.tilesets.find((x) => x.file === 'tilesets/ch01_study/ground.tsj')!;
    // A pixel in the middle of tile 0's diamond.
    const p = (t.anchorY + 8) * img.width + t.anchorX;
    img.data.set([255, 0, 255, 255], p * 4);
    writeFileSync(png, encodePng(img));
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(true);
    expect(r.art.map((a) => `${a.bank} ${a.zone} ${a.frame}`)).toEqual(['current ch01_study grass_0']);
    expect(r.art[0]!.image.width).toBe(32);
    expect(r.art[0]!.spill).toBe(false);
  });

  it('reads a new map and reports it', () => {
    const dir = pkg();
    writeFileSync(join(dir, 'maps/level-1/copy.tmj'), readFileSync(join(dir, file('study'))));
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(true);
    expect(r.newMaps.map((n) => n.file)).toEqual(['maps/level-1/copy.tmj']);
    expect(r.newMaps[0]!.rows).toEqual([...STORY_MAPS.study!.rows]);
  });
});

describe('tiled helpers', () => {
  it('reads every map back to the same rows', () => {
    for (const [key, def] of Object.entries(STORY_MAPS)) {
      const g = rowsToGrid(def.rows, def.base);
      const back = gridToRows(g);
      expect(back.issues, key).toEqual([]);
      expect(sameGrid(rowsToGrid(back.rows, def.base), g), key).toBe(true);
    }
  });

  it('checks the start, the exit and the markers', () => {
    const old = rowsToGrid(['S..1', '...E'], '.');
    expect(checkGrid(rowsToGrid(['...1', '...E'], '.'), old).map((x) => x.message)).toEqual(['no start (S)']);
    expect(checkGrid(rowsToGrid(['S...', '...E'], '.'), old).map((x) => x.message)).toEqual(['marker 1 removed; the scripts read every marker the map had']);
    expect(checkGrid(rowsToGrid(['S#1.', '.#.E'], '.'), old).some((x) => /no longer be reached/.test(x.message))).toBe(true);
  });

  it('refuses an exit cut off from the start; a cut-off marker is a warning', () => {
    const issues = checkGrid(rowsToGrid(['S#1#E'], '.'), rowsToGrid(['S.1.E'], '.'));
    expect(issues.filter((x) => /no longer be reached/.test(x.message)).map((x) => `${x.level} ${x.message.slice(0, 8)}`)).toEqual(['warning marker 1', 'error marker E']);
  });

  it("refuses a map whose '%' footprints no longer match its buildings, naming the building", () => {
    const city = { ...STORY_MAPS.city!, buildings: STORY_MAPS.city!.buildings! };
    const old = rowsToGrid(city.rows, city.base);
    expect(checkGrid(old, old, { buildings: city.buildings }).filter((x) => x.level === 'error')).toEqual([]);
    // The Great Church's back corner paved over in Tiled.
    const church = city.buildings.find((b) => b.kind === 'hagiaSophia')!;
    const next = rowsToGrid(city.rows.map((r, j) => (j === church.j ? r.slice(0, church.i) + ':' + r.slice(church.i + 1) : r)), city.base);
    const errors = checkGrid(next, old, { buildings: city.buildings }).filter((x) => x.level === 'error');
    expect(errors.map((x) => x.message).join('\n')).toMatch(new RegExp(`building #\\d+ hagiaSophia at \\(${church.i}, ${church.j}\\): tile \\(${church.i}, ${church.j}\\) is ':', not '%'`));
  });

  it("refuses a Venice edited in Tiled where a ship's water became quay", () => {
    const dir = pkg();
    const f = file('venice');
    const m = readTmj(dir, f);
    const ship = STORY_MAPS.venice!.buildings!.find((b) => b.kind === 'vTransportI')!;
    layer(m, 'ground').data[ship.j * m.width + ship.i] = gid(dir, f, m, (p) => p.ground === 'stone');
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.writes.size).toBe(0);
    expect(r.report).toMatch(new RegExp(`building #\\d+ vTransportI at \\(${ship.i}, ${ship.j}\\): tile \\(${ship.i}, ${ship.j}\\) is ':', not '~'`));
  });

  it('refuses an edit of the rows of a stage a script writes (the city, Venice, Saint Mark\'s, the Lido)', () => {
    expect(Object.keys(GENERATED_STAGES).sort()).toEqual(['city', 'lido', 'stMarks', 'venice']);
    for (const key of Object.keys(GENERATED_STAGES)) expect(STORY_MAPS[key], key).toBeDefined();
    // A prop set on an open tile of the Lido: harmless anywhere else, refused here, nothing written.
    const dir = pkg();
    const f = file('lido');
    const m = readTmj(dir, f);
    const grid = rowsToGrid(STORY_MAPS.lido!.rows, STORY_MAPS.lido!.base);
    const at = grid.cells.findIndex((c, k) => k > m.width * 2 && !c.prop && !c.marker && c.ground === groundByName('sand'));
    layer(m, 'props').data[at] = gid(dir, f, m, (p) => p.prop === 'palm');
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.writes.size).toBe(0);
    expect(r.report).toMatch(/this stage's rows are written by scripts\/venice\/ \(plan\.py, write\.py; docs\/VENICE\.md\) from its plan/);
    // The same edit on a stage made by hand goes in (the desert's, in the test above).
    const issues = checkGrid(grid, grid, { buildings: STORY_MAPS.lido!.buildings });
    expect(issues.filter((x) => x.level === 'error')).toEqual([]);
  });

  it('finds the shift of a resize', () => {
    const before = rowsToGrid(['S.#', '.%E'], '.');
    const after = rowsToGrid(['    ', ' S.#', ' .%E'], '.');
    expect(resizeShift(before, after)).toEqual({ dx: 1, dy: 1 });
    expect(resizeShift(before, before)).toEqual({ dx: 0, dy: 0 });
  });

  it('lays tilesets out in full rows where it can', () => {
    expect(sheetColumns(65, 8)).toBe(5);
    expect(sheetColumns(64, 8)).toBe(8);
    expect(sheetColumns(5, 8)).toBe(5);
  });

  it('gives floor tiles the edges of their neighbours', () => {
    const frames = new Set(['floorArt_cobble_0_15', 'floorArt_cobble_0_13', 'floorArt_cobble_1_7', 'floorArt_mud_0_15']);
    const r = fixFloorEdges({ '0': 'floorArt_cobble_0_15', '1': 'floorArt_cobble_0_15', '2': 'floorArt_mud_0_15' }, 3, 1, frames);
    expect(r.tiles).toEqual({ '0': 'floorArt_cobble_0_13', '1': 'floorArt_cobble_1_7', '2': 'floorArt_mud_0_15' });
    expect(r.fixed).toBe(2);
  });

  it('splices floor designs into a manifest without touching the rest', () => {
    const text = '{\n  "version": 1,\n  "floorDesigns": {\n    "1:a": {\n      "environment": "z",\n      "width": 1,\n      "height": 1,\n      "tiles": {\n        "0": "floorArt_x_0_15"\n      }\n    }\n  },\n  "zones": {}\n}\n';
    const out = spliceFloorDesigns(text, new Map([['2:b', { environment: 'z', width: 2, height: 1, tiles: { '1': 'floorArt_y_0_15', '0': 'floorArt_y_0_15' } }]]));
    expect(out).toBe('{\n  "version": 1,\n  "floorDesigns": {\n    "1:a": {\n      "environment": "z",\n      "width": 1,\n      "height": 1,\n      "tiles": {\n        "0": "floorArt_x_0_15"\n      }\n    },\n    "2:b": {\n      "environment": "z",\n      "width": 2,\n      "height": 1,\n      "tiles": {\n        "0": "floorArt_y_0_15",\n        "1": "floorArt_y_0_15"\n      }\n    }\n  },\n  "zones": {}\n}\n');
    expect(JSON.parse(spliceFloorDesigns(out, new Map([['1:a', null]]))).floorDesigns).toEqual({ '2:b': { environment: 'z', width: 2, height: 1, tiles: { '0': 'floorArt_y_0_15', '1': 'floorArt_y_0_15' } } });
  });
});

describe('tiled import: what people do in Tiled', () => {
  const man = (dir: string) => JSON.parse(readFileSync(join(dir, MANIFEST_FILE), 'utf8')) as ExportManifest;
  const saveMan = (dir: string, m: ExportManifest) => writeFileSync(join(dir, MANIFEST_FILE), JSON.stringify(m));
  /** The first cell of a map whose cell passes the test. */
  const cellWhere = (key: string, test: (c: ReturnType<typeof rowsToGrid>['cells'][number]) => boolean) => {
    const m = exported.manifest.maps[key]!;
    const k = rowsToGrid(m.rows, m.base).cells.findIndex(test);
    expect(k).toBeGreaterThanOrEqual(0);
    return k;
  };

  it('declares every cell of a tileset: the ones after the frames are crossed-out padding', () => {
    for (const t of exported.manifest.tilesets) {
      const tsj = JSON.parse(new TextDecoder().decode(exported.files.get(t.file)!)) as Tsj;
      expect(tsj.tilecount, t.file).toBe(t.rows * t.columns);
      const padding = tsj.tiles.filter((x) => x.properties.some((p) => p.name === 'padding' && p.value === true));
      expect(padding.map((x) => x.id), t.file).toEqual(Array.from({ length: t.rows * t.columns - t.tiles.length }, (_, k) => t.tiles.length + k));
    }
    const ground = exported.manifest.tilesets.find((t) => t.file === 'tilesets/ch01_study/ground.tsj')!;
    expect([ground.columns, ground.rows, ground.tiles.length]).toEqual([5, 13, 65]);
  });

  it('names a crossed-out cell painted on the map', () => {
    const t = exported.manifest.tilesets.find((x) => x.kind === 'floor' && x.rows * x.columns > x.tiles.length && x.bank === 'current')!;
    const key = Object.keys(exported.manifest.maps).find((k) => Object.values(exported.manifest.maps[k]!.floor).some((f) => f.zone === t.zone))!;
    const level = Object.entries(exported.manifest.maps[key]!.floor).find(([, f]) => f.zone === t.zone)![0];
    const dir = pkg();
    const f = file(key);
    const m = readTmj(dir, f);
    layer(m, `floor art (level ${level})`).data[0] = gid(dir, f, m, (p) => p.padding === true, `${t.zone}/floor`);
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.report).toMatch(/a crossed-out cell of/);
  });

  it('shows study and the neighbourhood in level 8 art in a hidden group, its ground and props locked', () => {
    const groups = Object.keys(exported.manifest.maps).filter((k) => readTmjFrom(k).layers.some((l) => l.type === 'group'));
    expect(groups.sort()).toEqual(['neighborhood', 'study']);
    const m = readTmjFrom('study');
    const g = m.layers.find((l) => l.name === 'level 8 art (preview)')!;
    expect(g.visible).toBe(false);
    expect(g.layers!.map((l) => `${l.name}${l.locked ? ' (locked)' : ''}`)).toEqual(['ground (level 8 preview) (locked)', 'floor art (level 8)', 'props (level 8 preview) (locked)']);
    expect(m.tilesets.map((t) => t.source)).toContain('../../tilesets/ch08_study/ground.tsj');
    // The same cells as the ground layer, in ch08's tileset.
    const ground = layer(m, 'ground').data;
    const preview = layer(m, 'ground (level 8 preview)').data;
    expect(preview.map((x) => (x ? 1 : 0))).toEqual(ground.map((x) => (x ? 1 : 0)));
    expect(preview.find(Boolean)).not.toBe(ground.find(Boolean));
  });

  it('reads nothing from the art preview, and says so when it was edited', () => {
    const dir = pkg();
    const f = file('study');
    const m = readTmj(dir, f);
    const k = cellWhere('study', (c) => c.ground === groundByName('floor') && !c.prop && !c.marker);
    layer(m, 'ground (level 8 preview)').data[k] = gid(dir, f, m, (p) => p.ground === 'stone', 'ch08_study/ground');
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    expect(r.writes.size).toBe(0);
    expect(r.report).toMatch(/level 8 art preview .* was edited/);
  });

  it('reads each art bank as its own when the two tileset folders were swapped for the vibrant preview', () => {
    const dir = pkg();
    renameSync(join(dir, 'tilesets'), join(dir, 'tilesets-current'));
    renameSync(join(dir, 'tilesets-vibrant'), join(dir, 'tilesets'));
    expect(planImport(ROOT, dir).art).toEqual([]);
    // A repaint in the vibrant art (now in tilesets/) is the vibrant bank's.
    const t = exported.manifest.tilesets.find((x) => x.file === 'tilesets-vibrant/ch01_study/ground.tsj')!;
    const png = join(dir, 'tilesets/ch01_study/ground.png');
    const img = decodePng(readFileSync(png));
    img.data.set([255, 0, 255, 255], ((t.anchorY + 8) * img.width + t.anchorX) * 4);
    writeFileSync(png, encodePng(img));
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(true);
    expect(r.art.map((a) => `${a.bank} ${a.zone} ${a.frame}`)).toEqual(['vibrant ch01_study grass_0']);
    expect(r.report).toMatch(/not in their folder .* each was read as the art bank it says it holds/);
  });

  it('refuses floor art painted over a map that changed in the repository since the export', () => {
    const dir = pkg();
    const f = file('road');
    const m = readTmj(dir, f);
    const fl = layer(m, 'floor art (level 2)').data;
    const k = fl.findIndex(Boolean);
    fl[k] = 0;
    writeTmj(dir, f, m);
    const pm = man(dir);
    const rows = [...pm.maps.road!.rows];
    rows[0] = (rows[0]![0] === '%' ? '#' : '%') + rows[0]!.slice(1);
    pm.maps.road!.rows = rows;
    saveMan(dir, pm);
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.maps.find((x) => x.key === 'road')!.status).toBe('conflict');
    expect(planImport(ROOT, dir, { force: true }).floors.map((x) => x.key)).toEqual(['2:road']);
  });

  it("writes rows where the repository keeps the map, whatever the package's manifest says", () => {
    const dir = pkg();
    const f = file('study');
    const m = readTmj(dir, f);
    const k = cellWhere('study', (c) => c.ground === groundByName('floor') && !c.prop && !c.marker);
    layer(m, 'ground').data[k] = gid(dir, f, m, (p) => p.ground === 'carpet');
    writeTmj(dir, f, m);
    const pm = man(dir);
    // The package says the study's rows are outside the repository, in jerusalem's file.
    pm.maps.study!.source = { file: '../godot/data/maps/jerusalem.json', path: ['rows'] };
    saveMan(dir, pm);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    expect([...r.writes.keys()]).toEqual([MAP('study')]);
    const study = rowsToGrid(rowsIn(r.writes.get(MAP('study'))!), STORY_MAPS.study!.base);
    expect(study.cells[k]!.ground).toBe(groundByName('carpet'));
    expect(r.maps.find((x) => x.key === 'study')!.lines.join('\n')).toMatch(/its rows are now in godot\/data\/maps\/study\.json \(rows\)/);
  });

  it('skips a map the game no longer has, unless it was edited', () => {
    const dir = pkg();
    const unused = Object.keys(exported.manifest.maps).find((k) => exported.manifest.maps[k]!.chapters.length === 0)!;
    const pm = man(dir);
    pm.maps.ghost = { ...pm.maps[unused]!, file: 'maps/unused/ghost.tmj' };
    saveMan(dir, pm);
    copyFileSync(join(dir, file(unused)), join(dir, 'maps/unused/ghost.tmj'));
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    expect(r.report).toMatch(/ghost .* is no longer in the game .* skipped/);
    const m = readTmj(dir, 'maps/unused/ghost.tmj');
    const g = layer(m, 'ground');
    g.data[g.data.findIndex(Boolean)] = gid(dir, 'maps/unused/ghost.tmj', m, (p) => p.ground === 'sand');
    writeTmj(dir, 'maps/unused/ghost.tmj', m);
    const r2 = planImport(ROOT, dir);
    expect(r2.ok).toBe(false);
    expect(r2.maps.find((x) => x.key === 'ghost')!.status).toBe('error');
  });

  it('refuses tiles placed as objects, and notes other objects', () => {
    const dir = pkg();
    const f = file('fair');
    const m = readTmj(dir, f);
    const tree = gid(dir, f, m, (p) => p.prop === 'tree');
    const objects = (list: object[]) => ({ id: 90, name: 'Object Layer 1', type: 'objectgroup', draworder: 'topdown', opacity: 1, visible: true, x: 0, y: 0, objects: list }) as unknown as TmjLayer;
    m.layers.push(objects([{ id: 1, gid: tree, name: '', type: '', x: 32, y: 32, width: 32, height: 64, rotation: 0, visible: true }]));
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok).toBe(false);
    expect(r.report).toMatch(/1 tile object \(placed with Insert Tile\)/);
    m.layers[m.layers.length - 1] = objects([{ id: 1, name: 'a note', type: '', x: 32, y: 32, width: 10, height: 10, rotation: 0, visible: true }]);
    writeTmj(dir, f, m);
    const r2 = planImport(ROOT, dir);
    expect(r2.ok, r2.report).toBe(true);
    expect(r2.report).toMatch(/object layer "Object Layer 1" \(1 object\) is not read/);
  });

  it('reads the layer that is shown over a hidden copy, and a hidden layer when it is the only one', () => {
    const dir = pkg();
    const f = file('study');
    const m = readTmj(dir, f);
    const wall = cellWhere('study', (c) => c.ground === groundByName('wall') && !c.prop && !c.marker);
    const ground = layer(m, 'ground');
    ground.visible = false;
    const copy: TmjLayer & { id: number } = { ...ground, id: 999, name: 'ground copy', visible: true, data: [...ground.data] };
    copy.data[wall] = 0;
    m.layers.splice(1, 0, copy);
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    const rows = rowsIn(r.writes.get(MAP('study'))!);
    expect(rowsToGrid(rows, STORY_MAPS.study!.base).cells[wall]!.ground).toBe(0);
    expect(r.report).toMatch(/layer "ground" is hidden: its ground are not read/);

    const dir2 = pkg();
    const m2 = readTmj(dir2, f);
    layer(m2, 'props').visible = false;
    writeTmj(dir2, f, m2);
    const r2 = planImport(ROOT, dir2);
    expect(r2.ok, r2.report).toBe(true);
    expect(r2.writes.size).toBe(0);
    expect(r2.report).toMatch(/layer "props" is hidden but read/);
  });

  it('keeps a floor design whose layer was deleted', () => {
    const dir = pkg();
    const f = file('road');
    const m = readTmj(dir, f);
    m.layers = m.layers.filter((l) => l.name !== 'floor art (level 2)');
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    expect(r.writes.size).toBe(0);
    expect(r.report).toMatch(/"floor art \(level 2\)" is gone: the level 2 floor design is left as it was/);
  });

  it('counts the edits of a resized map at its shift', () => {
    const dir = pkg();
    const f = file('road');
    const m = readTmj(dir, f);
    const [w, h] = [m.width + 2, m.height + 2];
    for (const l of allLayers(m.layers)) {
      if (!l.data) continue;
      const d = new Array<number>(w * h).fill(0);
      for (let j = 0; j < m.height; j++) for (let i = 0; i < m.width; i++) d[(j + 1) * w + i + 1] = l.data[j * m.width + i]!;
      l.data = d;
      l.width = w;
      l.height = h;
    }
    m.width = w;
    m.height = h;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    const lines = r.maps.find((x) => x.key === 'road')!.lines;
    expect(lines[0]).toMatch(/the old map moved 1 right and 1 down/);
    expect(lines.join('\n')).not.toMatch(/of ground changed|props placed|marker . moved/);
    const floor = r.floors.find((x) => x.key === '2:road')!;
    expect(floor.lines[0]).toMatch(/^0 tiles differ/);
  });

  it('warns about shifted layers and wall blocks or forest trees off their ground', () => {
    const dir = pkg();
    const f = file('fair');
    const m = readTmj(dir, f);
    const props = layer(m, 'props');
    props.offsetx = 16;
    props.offsety = 8;
    const k = cellWhere('fair', (c) => c.ground === groundByName('grass') && !c.prop && !c.marker);
    props.data[k] = gid(dir, f, m, (p) => p.auto === true && p.decor === 'forestTree');
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    expect(r.writes.size).toBe(0);
    expect(r.report).toMatch(/layer "props" is shifted by 16, 8 px/);
    expect(r.report).toMatch(/1 wall block or forest tree \(tiles marked auto\) stand off a wall or forest/);
  });

  it('clears what an earlier run staged before writing its report', () => {
    const out = mkdtempSync(join(tmpdir(), 'sv-tiled-out-'));
    dirs.push(out);
    mkdirSync(join(out, 'art/current/z'), { recursive: true });
    writeFileSync(join(out, 'art/current/z/old.png'), 'x');
    writeFileSync(join(out, 'new-maps.json'), '[]');
    const log = console.log;
    console.log = () => {};
    try {
      expect(main([pkg(), '--dry-run', '--out', out])).toBe(0);
    } finally {
      console.log = log;
    }
    expect(existsSync(join(out, 'art/current/z/old.png'))).toBe(false);
    expect(existsSync(join(out, 'new-maps.json'))).toBe(false);
    expect(existsSync(join(out, 'REPORT.md'))).toBe(true);
  });
});
