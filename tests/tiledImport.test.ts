import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { LEVEL_1 } from '../src/content/levels/level1';
import { buildExport, writePackage, MANIFEST_FILE, type ExportManifest } from '../scripts/tiled/export';
import { fixFloorEdges, planImport, spliceFloorDesigns } from '../scripts/tiled/import';
import { checkGrid, gridToRows, groundByName, propByKind, rowsToGrid, sameGrid } from '../scripts/tiled/maps';
import { decodePng, encodePng } from '../scripts/tiled/png';
import { findRows, literalRows, mapUsage } from '../scripts/tiled/source';
import { extractZip, readZip } from '../scripts/tiled/zip';

const ROOT = process.cwd();

interface TmjLayer {
  name: string;
  data: number[];
}
interface Tmj {
  width: number;
  height: number;
  layers: TmjLayer[];
  tilesets: { firstgid: number; source: string }[];
}
interface Tsj {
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

const layer = (m: Tmj, name: string) => m.layers.find((l) => l.name === name)!;
const file = (key: string) => (exported.manifest.maps[key] as ExportManifest['maps'][string]).file;
const STORY = 'src/content/maps/storyMaps.ts';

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
    const env = JSON.parse(readFileSync(join(ROOT, 'public/environment-ink/manifest.json'), 'utf8')) as { floorDesigns: Record<string, { tiles: Record<string, string> }> };
    for (const [key, design] of Object.entries(env.floorDesigns)) {
      if (key === '1:arcade') continue;
      const [c, map] = key.split(':');
      expect(exported.manifest.maps[map!]!.floor[c!]!.tiles, key).toEqual(design.tiles);
      const tmj = JSON.parse(new TextDecoder().decode(exported.files.get(file(map!))!)) as Tmj;
      expect(layer(tmj, `floor art (level ${c})`).data.filter(Boolean).length, key).toBe(Object.keys(design.tiles).length);
    }
  });

  it('finds the levels that stage each map in the chapter scripts', () => {
    const u = mapUsage(ROOT, new Set(Object.keys(STORY_MAPS)));
    expect([...u.get('neighborhood')!.chapters].sort()).toEqual([1, 8]);
    expect(u.has('desert')).toBe(false);
  });
});

describe('tiled import', () => {
  it('changes nothing when nothing was edited', () => {
    const r = planImport(ROOT, pkg());
    expect(r.ok).toBe(true);
    expect(r.writes.size).toBe(0);
    expect(r.maps.every((m) => m.status === 'unchanged')).toBe(true);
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
    const old = rowsToGrid(STORY_MAPS.study.rows, STORY_MAPS.study.base);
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
    expect([...r.writes.keys()]).toEqual([STORY]);
    const text = r.writes.get(STORY)!;
    const rows = literalRows(findRows(STORY, text, { container: 'STORY_MAPS', path: ['study'] }))!;
    const want = rowsToGrid(STORY_MAPS.study.rows, STORY_MAPS.study.base);
    want.cells[to] = { ...want.cells[to]!, marker: '7' };
    want.cells[from] = { ground: want.cells[from]!.ground };
    want.cells[propAt] = { ...want.cells[propAt]!, prop: 'desk' };
    want.cells[carpetAt] = { ground: groundByName('carpet')! };
    expect(rows).toEqual(gridToRows(want).rows);
    // The other maps stay as they were.
    expect(literalRows(findRows(STORY, text, { container: 'STORY_MAPS', path: ['jerusalem'] }))).toEqual([...STORY_MAPS.jerusalem.rows]);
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
    expect([...r.writes.keys()].sort()).toEqual(['public/environment-ink-vibrant/manifest.json', 'public/environment-ink/manifest.json']);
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
    for (const name of ['public/environment-ink/manifest.json', 'public/environment-ink-vibrant/manifest.json']) {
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

  it('writes a structured map out in full, leaving the other generated maps alone', () => {
    const dir = pkg();
    const f = file('lido');
    const m = readTmj(dir, f);
    const palm = gid(dir, f, m, (p) => p.prop === 'palm');
    const props = layer(m, 'props').data;
    const grid = rowsToGrid(STORY_MAPS.lido.rows, STORY_MAPS.lido.base);
    const at = grid.cells.findIndex((c, k) => k > m.width * 2 && !c.prop && !c.marker && c.ground === groundByName('sand'));
    props[at] = palm;
    writeTmj(dir, f, m);
    const r = planImport(ROOT, dir);
    expect(r.ok, r.report).toBe(true);
    const text = r.writes.get(STORY)!;
    const rows = literalRows(findRows(STORY, text, { container: 'STORY_MAPS', path: ['lido'] }))!;
    expect(rows[Math.floor(at / m.width)]![at % m.width]).toBe(propByKind('palm')!.symbol);
    expect(findRows(STORY, text, { container: 'STORY_MAPS', path: ['zara'] }).type).not.toBe('ArrayExpression');
  });

  it('writes an edited Green Zone as literal rows, with a warning', () => {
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
    const text = r.writes.get('src/content/levels/level1.ts')!;
    const rows = literalRows(findRows('level1.ts', text, { container: 'LEVEL_1', path: ['source'] }))!;
    expect(rows[Math.floor(at / m.width)]![at % m.width]).toBe('F');
    expect(r.report).toMatch(/the Green Zone \(1\.0\) changed/);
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
    expect(r.newMaps[0]!.rows).toEqual([...STORY_MAPS.study.rows]);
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
