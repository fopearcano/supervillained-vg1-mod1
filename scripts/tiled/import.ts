/**
 * `npm run tiled:import -- <zip or folder>`: reads the maps edited in Tiled (a package made by
 * `npm run tiled:export`) and writes them back into the game: each changed map's rows into its source
 * file (src/content/maps/..., src/content/levels/level1.ts) and each changed floor design into both
 * art banks' manifests. Everything is checked first (one start, every marker the scenes read, known
 * tiles, the right floor art for the level, no edit over a newer change in the repository); with any
 * error nothing is written. Repainted tileset art is cut out and staged for delivery, not applied.
 * A report says what changed and which checks to run. docs/TILED.md has the workflow.
 */
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { STORY_MAPS } from '../../src/content/maps/storyMaps';
import { LEVEL_1 } from '../../src/content/levels/level1';
import { BANK_DIRS, readManifest, sheetCell, type Bank, type EnvManifest, type FloorDesignJson } from './art';
import { EXPORT_FORMAT, GREEN_ZONE_KEY, MANIFEST_FILE, type ExportManifest } from './export';
import { FLOOR_GROUNDS, GROUNDS, baseGround, checkGrid, groundByName, gridToRows, isMarker, markerCells, propByKind, rowsToGrid, sameGrid, type Cell, type Grid, type Issue } from './maps';
import { crop, decodePng, encodePng, imageHash, type Rgba } from './png';
import { lastScenes, replaceRows } from './source';
import { readTiledMap, resolveGid, walkLayers, type TiledMap, type TiledTileLayer } from './tiledRead';
import { extractZip, readZip } from './zip';

// ---------------------------------------------------------------- reading one edited map

/** A Tiled map read as the game's map: the cells, the floor-art layers by level, and what was off. */
export interface ReadMap {
  grid: Grid;
  floors: Map<number, { zone: string; tiles: Record<string, string> }>;
  issues: Issue[];
}

const where = (i: number, j: number) => `column ${i}, row ${j}`;

/**
 * Reads a Tiled map by its tiles' properties (ground, prop, marker, auto, floor art), whatever layer
 * they are on; the later layer wins where two give the same thing to a tile. Floor art goes to the
 * level its layer names (the layer's `chapter` property, or "level N" in its name).
 */
export function readEditedMap(map: TiledMap, base: string): ReadMap {
  const issues: Issue[] = [];
  if (map.orientation !== 'isometric') issues.push({ level: 'error', message: `the map is ${map.orientation}, not isometric` });
  if (map.tilewidth !== 32 || map.tileheight !== 16) issues.push({ level: 'error', message: `tiles are ${map.tilewidth} x ${map.tileheight}, not 32 x 16` });
  if (map.infinite) issues.push({ level: 'error', message: 'the map is infinite; make it a fixed size (Map > Map Properties > Infinite off)' });
  const width = map.width;
  const height = map.height;
  const n = width * height;
  const bg = baseGround(base);
  const ground = new Array<number | undefined>(n).fill(undefined);
  const prop = new Array<string | undefined>(n).fill(undefined);
  const marker = new Array<string | undefined>(n).fill(undefined);
  const floors = new Map<number, { zone: string; tiles: Record<string, string> }>();
  const seen = { flipped: 0, overwritten: new Set<string>() };

  walkLayers(map.layers, (layer, path) => {
    if (layer.type !== 'tilelayer') return;
    const tl = layer as TiledTileLayer;
    const name = [...path, tl.name].join('/');
    if (tl.width !== width || tl.height !== height || tl.x !== 0 || tl.y !== 0) {
      issues.push({ level: 'error', message: `layer "${name}" is ${tl.width} x ${tl.height} at ${tl.x}, ${tl.y}; every layer must cover the map exactly` });
      return;
    }
    const levelProp = tl.properties.chapter;
    const levelName = /level\s*(\d+)/i.exec(tl.name);
    const layerLevel = typeof levelProp === 'number' ? levelProp : levelName ? Number(levelName[1]) : undefined;
    for (let k = 0; k < n; k++) {
      const raw = tl.data[k]!;
      if (!raw) continue;
      const i = k % width;
      const j = (k - i) / width;
      let hit: ReturnType<typeof resolveGid>;
      try {
        hit = resolveGid(map, raw);
      } catch (e) {
        issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: ${String(e instanceof Error ? e.message : e)}` });
        continue;
      }
      if (!hit) continue;
      if (hit.flags) seen.flipped++;
      const props = hit.tileset.tiles.get(hit.localId)?.properties ?? {};
      const frame = typeof props.frame === 'string' ? props.frame : '';
      const put = <T>(arr: (T | undefined)[], value: T, what: string) => {
        if (arr[k] !== undefined && arr[k] !== value) seen.overwritten.add(`${what} at ${where(i, j)}`);
        arr[k] = value;
      };
      if (typeof props.ground === 'string') {
        const g = groundByName(props.ground);
        if (g === undefined) issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: unknown ground "${props.ground}"` });
        else put(ground, g, 'two grounds');
      } else if (typeof props.prop === 'string') {
        if (!propByKind(props.prop)) issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: unknown prop "${props.prop}"` });
        else put(prop, props.prop, 'two props');
      } else if (typeof props.marker === 'string') {
        if (!isMarker(props.marker)) issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: unknown marker "${props.marker}"` });
        else put(marker, props.marker, 'two markers');
      } else if (props.auto === true) {
        // The wall blocks and forest trees the game adds by itself: shown only.
      } else if (frame.startsWith('floorArt_')) {
        const zone = typeof hit.tileset.properties.environment === 'string' ? hit.tileset.properties.environment : '';
        if (layerLevel === undefined) {
          issues.push({ level: 'error', i, j, message: `layer "${name}" holds floor art but names no level (a "floor art (level N)" layer)` });
          continue;
        }
        const f = floors.get(layerLevel) ?? { zone, tiles: {} };
        if (f.zone !== zone) {
          issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: floor art of ${zone} next to floor art of ${f.zone} on one level` });
          continue;
        }
        f.tiles[String(k)] = frame;
        floors.set(layerLevel, f);
      } else {
        issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: a tile from "${hit.tileset.name}" the game does not know (no ground, prop, marker or floor-art property)` });
      }
    }
  });
  if (seen.flipped) issues.push({ level: 'warning', message: `${seen.flipped} flipped or rotated tiles: the game cannot flip them, they are read as they are` });
  for (const o of seen.overwritten) issues.push({ level: 'warning', message: `${o}: the upper layer's was kept` });

  const cells: Cell[] = [];
  for (let k = 0; k < n; k++) {
    const c: Cell = { ground: (ground[k] ?? 0) as Cell['ground'] };
    if (prop[k]) c.prop = prop[k] as Cell['prop'];
    if (marker[k]) c.marker = marker[k] as Cell['marker'];
    // A prop or marker on void stands on the ground its symbol implies (the rows say so).
    if (ground[k] === undefined && (c.prop || c.marker)) c.ground = bg;
    cells.push(c);
  }
  return { grid: { width, height, base, cells }, floors, issues };
}

// ---------------------------------------------------------------- floor designs

const FLOOR_NAME = /^floorArt_([a-z][A-Za-z0-9]*)_(\d+)_(\d+)$/;

/**
 * Gives each floor tile the edges its neighbours call for (the delivered designs' rule: an edge bit
 * where the neighbour on that side has another material, no floor art, or is outside the map; bits
 * 1 = (i, j-1), 2 = (i+1, j), 4 = (i, j+1), 8 = (i-1, j)), when the zone has that frame.
 */
export function fixFloorEdges(tiles: Record<string, string>, width: number, height: number, frames: ReadonlySet<string>): { tiles: Record<string, string>; fixed: number; missing: string[] } {
  const material = (i: number, j: number) => {
    if (i < 0 || j < 0 || i >= width || j >= height) return undefined;
    const f = tiles[String(j * width + i)];
    return f ? FLOOR_NAME.exec(f)?.[1] : undefined;
  };
  const out: Record<string, string> = {};
  let fixed = 0;
  const missing = new Set<string>();
  for (const [index, frame] of Object.entries(tiles)) {
    const m = FLOOR_NAME.exec(frame);
    if (!m) {
      out[index] = frame;
      continue;
    }
    const k = Number(index);
    const i = k % width;
    const j = (k - i) / width;
    const mat = m[1]!;
    const mask = (material(i, j - 1) !== mat ? 1 : 0) | (material(i + 1, j) !== mat ? 2 : 0) | (material(i, j + 1) !== mat ? 4 : 0) | (material(i - 1, j) !== mat ? 8 : 0);
    if (Number(m[3]) === mask) {
      out[index] = frame;
      continue;
    }
    const same = `floorArt_${mat}_${m[2]}_${mask}`;
    const other = [...frames].filter((f) => f.startsWith(`floorArt_${mat}_`) && f.endsWith(`_${mask}`) && FLOOR_NAME.exec(f)?.[3] === String(mask)).sort()[0];
    const pick = frames.has(same) ? same : other;
    if (pick) {
      out[index] = pick;
      fixed++;
    } else {
      out[index] = frame;
      missing.add(`${mat} with edges ${mask}`);
    }
  }
  return { tiles: out, fixed, missing: [...missing] };
}

const sameTiles = (a: Record<string, string>, b: Record<string, string>) => {
  const ka = Object.keys(a);
  return ka.length === Object.keys(b).length && ka.every((k) => a[k] === b[k]);
};

/** Tiles in numeric order of their index (the manifests' order). */
function sortedTiles(t: Record<string, string>): Record<string, string> {
  return Object.fromEntries(Object.entries(t).sort((x, y) => Number(x[0]) - Number(y[0])));
}

/** The text of a JSON value's extent starting at `start` (an object or array), strings respected. */
function jsonExtent(text: string, start: number): number {
  let depth = 0;
  for (let k = start; k < text.length; k++) {
    const ch = text[k]!;
    if (ch === '"') {
      for (k++; text[k] !== '"'; k++) if (text[k] === '\\') k++;
    } else if (ch === '{' || ch === '[') depth++;
    else if (ch === '}' || ch === ']') {
      depth--;
      if (depth === 0) return k + 1;
    }
  }
  throw new Error('unbalanced JSON');
}

/**
 * A manifest's text with its floorDesigns changed: entries kept as they are written unless replaced,
 * new ones at the end, removed ones dropped (null). The rest of the file is untouched; the result is
 * parsed back and compared.
 */
export function spliceFloorDesigns(text: string, changes: ReadonlyMap<string, FloorDesignJson | null>): string {
  const keyAt = text.indexOf('"floorDesigns"');
  if (keyAt < 0) throw new Error('no floorDesigns in the manifest');
  const open = text.indexOf('{', keyAt);
  const close = jsonExtent(text, open);
  const before = JSON.parse(text) as EnvManifest;
  // The existing entries as written.
  const raw = new Map<string, string>();
  const inner = text.slice(open + 1, close - 1);
  let k = 0;
  while (k < inner.length) {
    const q = inner.indexOf('"', k);
    if (q < 0) break;
    let e = q + 1;
    while (inner[e] !== '"') e += inner[e] === '\\' ? 2 : 1;
    const key = JSON.parse(inner.slice(q, e + 1)) as string;
    const v = inner.indexOf('{', e);
    const end = jsonExtent(inner, v);
    raw.set(key, inner.slice(v, end));
    k = end;
  }
  // Written the way the file is written: its line ends (one bank's manifest has CRLF), its
  // indentation and its entries' key order.
  const nl = text.includes('\r\n') ? '\r\n' : '\n';
  const indent = /\n([ \t]*)"/.exec(inner)?.[1] ?? '    ';
  const outer = indent.slice(0, Math.max(0, indent.length - 2));
  const first = raw.values().next().value;
  const order = first ? Object.keys(JSON.parse(first) as object) : [];
  const fields = order.length === 4 && ['environment', 'width', 'height', 'tiles'].every((f) => order.includes(f)) ? order : ['environment', 'width', 'height', 'tiles'];
  const write = (d: FloorDesignJson) => {
    const v: Record<string, unknown> = { environment: d.environment, width: d.width, height: d.height, tiles: sortedTiles(d.tiles) };
    return JSON.stringify(Object.fromEntries(fields.map((f) => [f, v[f]])), null, 2).split('\n').join(`${nl}${indent}`);
  };
  const entries: [string, string][] = [];
  for (const [key, body] of raw) {
    const c = changes.get(key);
    if (c === null) continue;
    entries.push([key, c ? write(c) : body]);
  }
  for (const [key, c] of changes) if (c && !raw.has(key)) entries.push([key, write(c)]);
  const block = entries.length ? `{${nl}${entries.map(([key, body]) => `${indent}${JSON.stringify(key)}: ${body}`).join(`,${nl}`)}${nl}${outer}}` : '{}';
  const out = text.slice(0, open) + block + text.slice(close);
  // Read back: the same manifest but for the changed designs.
  const after = JSON.parse(out) as EnvManifest;
  const expect: Record<string, unknown> = { ...before.floorDesigns };
  for (const [key, c] of changes) {
    if (c === null) delete expect[key];
    else expect[key] = c;
  }
  const norm = (o: Record<string, unknown>) => JSON.stringify(Object.keys(o).sort().map((key) => [key, o[key]]), (_k, v: unknown) => (v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.entries(v).sort(([a], [b]) => (a < b ? -1 : 1))) : v));
  const { floorDesigns: fa, ...restA } = after;
  const { floorDesigns: fb, ...restB } = before;
  void fb;
  if (norm(fa as Record<string, unknown>) !== norm(expect) || norm(restA as Record<string, unknown>) !== norm(restB as Record<string, unknown>)) throw new Error('the manifest did not read back as intended');
  return out;
}

// ---------------------------------------------------------------- art changes

export interface ArtChange {
  tileset: string;
  bank: Bank;
  zone: string;
  frame: string;
  /** The frame as it would be delivered, cut to its size at its anchor. */
  image: Rgba;
  spill: boolean;
}

function artChanges(pkg: string, manifest: ExportManifest, env: Record<Bank, EnvManifest>, issues: Issue[]): ArtChange[] {
  const out: ArtChange[] = [];
  for (const t of manifest.tilesets) {
    if (t.kind === 'markers') continue;
    const png = join(pkg, dirname(t.file), `${t.kind}.png`);
    if (!existsSync(png)) continue;
    const img = decodePng(readFileSync(png), png);
    const rows = Math.ceil(t.tiles.length / t.columns);
    const w = t.columns * t.cellW + (t.columns - 1) * t.spacing;
    const h = rows * t.cellH + (rows - 1) * t.spacing;
    if (img.width !== w || img.height !== h) {
      issues.push({ level: 'warning', message: `${t.file}: its image is ${img.width} x ${img.height}, it was ${w} x ${h}; tiles were moved, added or removed, so its art is not read (repaint tiles in place)` });
      continue;
    }
    for (const tile of t.tiles) {
      const cell = sheetCell(img, t, tile.id);
      if (imageHash(cell) === tile.hash) continue;
      const f = env[t.bank].zones[t.zone]!.frames[tile.frame]!;
      const x0 = t.anchorX - f.anchorX;
      const y0 = t.anchorY - f.anchorY;
      const image = crop(cell, x0, y0, f.w, f.h);
      let spill = false;
      for (let y = 0; y < cell.height && !spill; y++) {
        for (let x = 0; x < cell.width; x++) {
          if (x >= x0 && x < x0 + f.w && y >= y0 && y < y0 + f.h) continue;
          if (cell.data[(y * cell.width + x) * 4 + 3]) {
            spill = true;
            break;
          }
        }
      }
      out.push({ tileset: t.file, bank: t.bank, zone: t.zone, frame: tile.frame, image, spill });
    }
  }
  return out;
}

// ---------------------------------------------------------------- the import

export interface MapReport {
  key: string;
  file: string;
  status: 'unchanged' | 'changed' | 'missing' | 'conflict' | 'error';
  rows?: string[];
  issues: Issue[];
  lines: string[];
  scenes: string[];
  chapters: number[];
}

export interface ImportResult {
  ok: boolean;
  /** Repository-relative file -> new text (sources and manifests), written unless a dry run. */
  writes: Map<string, string>;
  maps: MapReport[];
  floors: { key: string; change: 'added' | 'changed' | 'removed'; lines: string[] }[];
  art: ArtChange[];
  newMaps: { file: string; rows: string[]; issues: Issue[] }[];
  general: Issue[];
  report: string;
}

/** The package's root: the folder holding the export manifest (the folder itself or one below). */
export function findPackage(dir: string): string {
  const look = (d: string, depth: number): string | undefined => {
    if (existsSync(join(d, MANIFEST_FILE))) return d;
    if (depth === 0) return undefined;
    for (const name of readdirSync(d).sort()) {
      if (name === '__MACOSX' || name.startsWith('.')) continue;
      const p = join(d, name);
      if (statSync(p).isDirectory()) {
        const r = look(p, depth - 1);
        if (r) return r;
      }
    }
    return undefined;
  };
  const found = look(dir, 3);
  if (!found) throw new Error(`no ${MANIFEST_FILE} in ${dir}: send the whole folder the export made, zipped as it is`);
  return found;
}

function currentRows(key: string): { rows: readonly string[]; base: string } {
  if (key === GREEN_ZONE_KEY) {
    if (LEVEL_1.source.format !== 'ascii') throw new Error('the Green Zone is not an ASCII map');
    return { rows: LEVEL_1.source.rows, base: '.' };
  }
  const def = STORY_MAPS[key as keyof typeof STORY_MAPS];
  if (!def) throw new Error(`map ${key} is no longer in the game`);
  return { rows: def.rows, base: def.base };
}

function diffLines(before: Grid, after: Grid): string[] {
  const out: string[] = [];
  if (before.width !== after.width || before.height !== after.height) out.push(`size ${before.width} x ${before.height} -> ${after.width} x ${after.height}`);
  let ground = 0;
  let props = 0;
  const w = Math.min(before.width, after.width);
  const h = Math.min(before.height, after.height);
  for (let j = 0; j < h; j++) {
    for (let i = 0; i < w; i++) {
      const a = before.cells[j * before.width + i]!;
      const b = after.cells[j * after.width + i]!;
      if (a.ground !== b.ground) ground++;
      if (a.prop !== b.prop) props++;
    }
  }
  if (ground) out.push(`${plural(ground, 'tile')} of ground changed`);
  if (props) out.push(`${plural(props, 'prop')} placed, moved or removed`);
  const ma = markerCells(before);
  const mb = markerCells(after);
  for (const m of new Set([...ma.keys(), ...mb.keys()])) {
    const a = ma.get(m)?.at(-1);
    const b = mb.get(m)?.at(-1);
    if (a && b && (a.i !== b.i || a.j !== b.j)) out.push(`marker ${m} moved from ${where(a.i, a.j)} to ${where(b.i, b.j)}`);
    else if (!a && b) out.push(`marker ${m} added at ${where(b.i, b.j)}`);
  }
  return out;
}

const plural = (n: number, word: string) => `${n} ${word}${n === 1 ? '' : 's'}`;

const issueText = (x: Issue) => `${x.level === 'error' ? 'ERROR' : 'warning'}: ${x.message}`;

/** Reads a package (a folder) against the repository, and works out what to write. Writes nothing. */
export function planImport(root: string, pkgDir: string, opts: { force?: boolean } = {}): ImportResult {
  const pkg = findPackage(pkgDir);
  const manifest = JSON.parse(readFileSync(join(pkg, MANIFEST_FILE), 'utf8')) as ExportManifest;
  const general: Issue[] = [];
  if (manifest.format !== EXPORT_FORMAT) general.push({ level: 'error', message: `the package is format ${manifest.format}; this importer reads format ${EXPORT_FORMAT}: export again` });
  const env: Record<Bank, EnvManifest> = { current: readManifest(root, 'current'), vibrant: readManifest(root, 'vibrant') };
  const maps: MapReport[] = [];
  const floorPlan = new Map<string, FloorDesignJson | null>();
  const floors: ImportResult['floors'] = [];
  const rowWrites: { key: string; source: ExportManifest['maps'][string]['source']; rows: string[] }[] = [];

  for (const [key, m] of Object.entries(manifest.maps)) {
    const rep: MapReport = { key, file: m.file, status: 'unchanged', issues: [], lines: [], scenes: m.scenes, chapters: m.chapters };
    maps.push(rep);
    const stem = m.file.replace(/\.tmj$/, '');
    const candidates = ['.tmj', '.tmx', '.json'].map((ext) => join(pkg, stem + ext)).filter((f) => existsSync(f));
    if (!candidates.length) {
      rep.status = 'missing';
      rep.issues.push({ level: 'warning', message: `${m.file} is not in the package: the map is left as it is` });
      continue;
    }
    let read: ReadMap | undefined;
    const exportedGrid = rowsToGrid(m.rows, m.base);
    const readings: { file: string; r: ReadMap }[] = [];
    for (const f of candidates) {
      try {
        readings.push({ file: f, r: readEditedMap(readTiledMap(f), m.base) });
      } catch (e) {
        rep.issues.push({ level: 'error', message: `${relative(pkg, f)}: ${e instanceof Error ? e.message : String(e)}` });
      }
    }
    if (!readings.length) {
      rep.status = 'error';
      continue;
    }
    const sameAsExport = (r: ReadMap) =>
      sameGrid(r.grid, exportedGrid) && Object.entries(m.floor).every(([c, f]) => sameTiles(r.floors.get(Number(c))?.tiles ?? {}, f.tiles)) && [...r.floors.keys()].every((c) => m.floor[String(c)]);
    if (readings.length > 1) {
      const edited = readings.filter((x) => !sameAsExport(x.r));
      if (edited.length > 1) {
        rep.status = 'error';
        rep.issues.push({ level: 'error', message: `${readings.map((x) => relative(pkg, x.file)).join(' and ')} differ: keep only the one you edited` });
        continue;
      }
      read = (edited[0] ?? readings[0]!).r;
    } else read = readings[0]!.r;
    rep.issues.push(...read.issues);

    // The rows.
    const { rows: nowRows, base } = currentRows(key);
    const now = rowsToGrid(nowRows, base);
    const written = gridToRows(read.grid);
    rep.issues.push(...written.issues);
    const next = rowsToGrid(written.rows, m.base);
    const rowsChanged = !sameGrid(next, exportedGrid);
    if (rowsChanged) {
      if (!sameGrid(now, exportedGrid) && !opts.force) {
        rep.status = 'conflict';
        rep.issues.push({ level: 'error', message: `the map changed in the repository since the export (${m.file}); export again and redo the edit, or import with --force to overwrite it` });
      } else {
        rep.issues.push(...checkGrid(next, now, { requireExit: key === GREEN_ZONE_KEY }));
        rep.lines.push(...diffLines(exportedGrid, next));
        rep.rows = written.rows;
        rowWrites.push({ key, source: m.source, rows: written.rows });
        if (key === GREEN_ZONE_KEY) {
          rep.issues.push({
            level: 'warning',
            message:
              'the Green Zone (1.0) changed: its rows become a literal in src/content/levels/level1.ts in place of buildGreenZoneRows(); check GREEN_ZONE_ROAD (the road the balance tests walk), npm test, npm run smoke -- walk and npm run smoke:greenzone',
          });
        }
        if (m.form === 'expression' && key !== GREEN_ZONE_KEY) rep.lines.push('its rows were made by structureStoryRows(); they are now written out in full');
      }
    }

    // The floor designs, level by level.
    const levels = new Set([...Object.keys(m.floor).map(Number), ...read.floors.keys()]);
    for (const c of [...levels].sort((a, b) => a - b)) {
      const designKey = `${c}:${key}`;
      const exported = m.floor[String(c)];
      const got = read.floors.get(c);
      if (!exported) {
        rep.issues.push({ level: 'error', message: `floor art for level ${c}: this map has no floor-art layer for that level (level ${c} does not stage it, or its art cannot take a design)` });
        continue;
      }
      if (got && got.zone !== exported.zone) {
        rep.issues.push({ level: 'error', message: `floor art (level ${c}) is painted with ${got.zone} art; level ${c} draws this map with ${exported.zone} (use tilesets/${exported.zone}/floor.tsj)` });
        continue;
      }
      const repoNow = env.current.floorDesigns[designKey];
      const layerEdited = !sameTiles(got?.tiles ?? {}, exported.tiles);
      const sizeChanged = next.width !== m.width || next.height !== m.height;
      if (!layerEdited && !sizeChanged && !rowsChanged) continue;
      let tiles: Record<string, string>;
      if (layerEdited || sizeChanged) {
        // The layer was painted (or resized with the map): it must not overwrite a newer design.
        const exportedDesign = Object.keys(exported.tiles).length ? exported.tiles : undefined;
        const repoMoved = (repoNow ? !exportedDesign || !sameTiles(repoNow.tiles, exportedDesign) || repoNow.width !== m.width || repoNow.height !== m.height : !!exportedDesign);
        if (repoMoved && !opts.force) {
          rep.issues.push({ level: 'error', message: `the floor design ${designKey} changed in the repository since the export; export again, or import with --force` });
          rep.status = 'conflict';
          continue;
        }
        tiles = got?.tiles ?? {};
      } else {
        // Only the ground changed: the repository's design, fitted to the new ground.
        if (!repoNow || repoNow.width !== next.width || repoNow.height !== next.height) continue;
        tiles = { ...repoNow.tiles };
      }
      const lines: string[] = [];
      // Floor art shows only on some grounds: drop the rest.
      let dropped = 0;
      const kept: Record<string, string> = {};
      for (const [index, frame] of Object.entries(tiles)) {
        if (FLOOR_GROUNDS.has(next.cells[Number(index)]!.ground)) kept[index] = frame;
        else dropped++;
      }
      if (dropped) lines.push(`${plural(dropped, 'floor tile')} on ground that shows no floor art (water, tall grass, forest, deep water, walls, void) were left out`);
      const frames = new Set(Object.keys(env.current.zones[exported.zone]!.frames).filter((f) => f.startsWith('floorArt_')));
      const unknown = Object.values(kept).filter((f) => !frames.has(f));
      if (unknown.length) {
        rep.issues.push({ level: 'error', message: `floor art (level ${c}): frames ${[...new Set(unknown)].slice(0, 5).join(', ')} are not in ${exported.zone}` });
        continue;
      }
      const edged = fixFloorEdges(kept, next.width, next.height, frames);
      tiles = edged.tiles;
      if (edged.fixed) lines.push(`${plural(edged.fixed, 'floor tile')} got the edges their neighbours call for`);
      if (edged.missing.length) rep.issues.push({ level: 'warning', message: `floor art (level ${c}): ${exported.zone} has no frame for ${edged.missing.join('; ')}; those tiles keep the edges painted` });
      let bare = 0;
      if (Object.keys(tiles).length) for (let k = 0; k < next.cells.length; k++) if (FLOOR_GROUNDS.has(next.cells[k]!.ground) && !tiles[String(k)]) bare++;
      if (bare) lines.push(`${plural(bare, 'tile')} of floor-art ground have none and show the plain ground`);
      const repoTiles = repoNow?.tiles;
      if (repoNow && repoNow.width === next.width && repoNow.height === next.height && sameTiles(repoNow.tiles, tiles)) continue;
      const count = Object.keys(tiles).length;
      if (!count) {
        if (repoNow) {
          floorPlan.set(designKey, null);
          floors.push({ key: designKey, change: 'removed', lines: [...lines, 'every floor tile was erased: the design is removed'] });
        }
        continue;
      }
      floorPlan.set(designKey, { environment: exported.zone, width: next.width, height: next.height, tiles: sortedTiles(tiles) });
      const before = repoTiles ?? {};
      const diff = new Set([...Object.keys(before), ...Object.keys(tiles)].filter((k) => before[k] !== tiles[k])).size;
      floors.push({ key: designKey, change: repoNow ? 'changed' : 'added', lines: [`${plural(diff, 'tile')} differ (${count} in all, ${next.width} x ${next.height})`, ...lines] });
    }
    if (rep.status === 'unchanged' && (rowsChanged || floors.some((f) => f.key.endsWith(`:${key}`)))) rep.status = 'changed';
    if (rep.issues.some((x) => x.level === 'error') && rep.status !== 'conflict') rep.status = 'error';
  }

  // Maps in the package the export did not make.
  const known = new Set(Object.values(manifest.maps).map((m) => m.file.replace(/\.tmj$/, '')));
  const newMaps: ImportResult['newMaps'] = [];
  const scan = (d: string) => {
    for (const name of readdirSync(d).sort()) {
      const p = join(d, name);
      if (statSync(p).isDirectory()) scan(p);
      else if (/\.(tmj|tmx)$/.test(name)) {
        const rel = relative(pkg, p).split('\\').join('/');
        if (known.has(rel.replace(/\.(tmj|tmx)$/, ''))) continue;
        const issues: Issue[] = [];
        try {
          const map = readTiledMap(p);
          const baseName = typeof map.properties['base ground'] === 'string' ? map.properties['base ground'] : 'grass';
          const base = GROUNDS.find((g) => g.name === baseName)?.symbol ?? '.';
          const r = readEditedMap(map, base);
          const w = gridToRows(r.grid);
          issues.push(...r.issues, ...w.issues, ...checkGrid(rowsToGrid(w.rows, base), undefined, {}));
          newMaps.push({ file: rel, rows: w.rows, issues });
        } catch (e) {
          newMaps.push({ file: rel, rows: [], issues: [{ level: 'error', message: e instanceof Error ? e.message : String(e) }] });
        }
      }
    }
  };
  if (existsSync(join(pkg, 'maps'))) scan(join(pkg, 'maps'));

  const art = artChanges(pkg, manifest, env, general);

  // What to write.
  const writes = new Map<string, string>();
  const ok = !general.some((x) => x.level === 'error') && !maps.some((m) => m.issues.some((x) => x.level === 'error'));
  if (ok) {
    for (const w of rowWrites) {
      const file = w.source.file;
      const text = writes.get(file) ?? readFileSync(join(root, file), 'utf8');
      writes.set(file, replaceRows(file, text, w.source, w.rows));
    }
    if (floorPlan.size) {
      for (const bank of ['current', 'vibrant'] as const) {
        const file = `${BANK_DIRS[bank]}/manifest.json`;
        writes.set(file, spliceFloorDesigns(readFileSync(join(root, file), 'utf8'), floorPlan));
      }
    }
  }
  const result: ImportResult = { ok, writes, maps, floors, art, newMaps, general, report: '' };
  result.report = report(result, manifest, lastScenes(root));
  return result;
}

// ---------------------------------------------------------------- the report

function report(r: ImportResult, manifest: ExportManifest, last: ReadonlyMap<number, string>): string {
  const out: string[] = ['# Tiled import', ''];
  const changed = r.maps.filter((m) => m.status !== 'unchanged' && m.status !== 'missing');
  out.push(r.ok ? (r.writes.size ? `Ready: ${r.writes.size} files to write.` : 'Nothing to write: no map or floor design changed.') : '**Not imported: fix the errors below and send the package again.** Nothing was written.');
  out.push('', `Package made from commit \`${manifest.commit.slice(0, 12)}\`.`, '');
  for (const x of r.general) out.push(`- ${issueText(x)}`);
  out.push('## Maps', '');
  if (!changed.length) out.push('No map changed.');
  for (const m of changed) {
    out.push(`### ${m.key} (${m.status})`, '', `\`${m.file}\`; levels ${m.chapters.join(', ') || 'none'}; scenes ${m.scenes.join(', ') || 'none'}`, '');
    for (const l of m.lines) out.push(`- ${l}`);
    for (const x of m.issues) out.push(`- ${issueText(x)}`);
    for (const f of r.floors.filter((f) => f.key.endsWith(`:${m.key}`))) {
      out.push(`- floor design ${f.key} ${f.change}`);
      for (const l of f.lines) out.push(`  - ${l}`);
    }
    if (m.rows) out.push('', '```', ...m.rows, '```');
    out.push('');
  }
  const missing = r.maps.filter((m) => m.status === 'missing');
  if (missing.length) out.push(`Not in the package (left as they are): ${missing.map((m) => m.key).join(', ')}.`, '');
  if (r.newMaps.length) {
    out.push('## New maps', '', 'Read and written to `new-maps.json`; a new map goes into the game by hand (a scene has to stage it).', '');
    for (const n of r.newMaps) {
      out.push(`### ${n.file}`, '');
      for (const x of n.issues) out.push(`- ${issueText(x)}`);
      if (n.rows.length) out.push('', '```', ...n.rows, '```');
      out.push('');
    }
  }
  if (r.art.length) {
    out.push('## Repainted art', '', 'Cut back to each frame\'s size and staged in `art/<bank>/<zone>/<frame>.png`: to be delivered into the art banks by hand (ASSETS.md).', '');
    for (const a of r.art) out.push(`- ${a.bank} ${a.zone} \`${a.frame}\`${a.spill ? ' (painted outside the frame: the overflow is cut off)' : ''}`);
    out.push('');
  }
  const touched = r.maps.filter((m) => m.status === 'changed');
  if (touched.length && r.ok) {
    const scenes = [...new Set(touched.flatMap((m) => m.scenes))].filter((s) => s !== '1.0');
    const levels = [...new Set(touched.flatMap((m) => m.chapters))].filter((c) => c >= 2).sort((a, b) => a - b);
    out.push('## Checks to run', '', '- `npm run build` and `npm test`');
    if (scenes.length) out.push(`- \`npm run smoke -- ${scenes.join(' ')}\``);
    for (const c of levels) out.push(`- \`npm run playtest -- --from ${c}.1 --to ${last.get(c) ?? `${c}.1`}\` (level ${c}, its action time must stay at 150 s or more)`);
    if (touched.some((m) => m.key === GREEN_ZONE_KEY)) out.push('- `npm run smoke -- walk`, `npm run smoke:greenzone`');
    out.push('- `npm run screens -- <the scenes' + "'" + ' scenarios>` and look at the maps', '');
  }
  return `${out.join('\n')}\n`;
}

// ---------------------------------------------------------------- command line

function unpack(input: string, work: string): string {
  if (statSync(input).isDirectory()) return input;
  const dir = join(work, 'unpacked');
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(dir, { recursive: true });
  extractZip(readZip(readFileSync(input)), dir);
  return dir;
}

export function main(args: string[]): number {
  const root = process.cwd();
  const flags = new Set(args.filter((a) => a.startsWith('--')));
  const value = (name: string) => {
    const k = args.indexOf(name);
    return k >= 0 ? args[k + 1] : undefined;
  };
  const input = args.find((a, k) => !a.startsWith('--') && !['--report', '--out'].includes(args[k - 1] ?? ''));
  if (!input) {
    console.error('usage: npm run tiled:import -- <zip or folder> [--dry-run] [--force] [--out <folder>] [--report <file>]');
    return 2;
  }
  const work = value('--out') ?? 'tiled-import';
  mkdirSync(work, { recursive: true });
  const r = planImport(root, unpack(input, work), { force: flags.has('--force') });
  const reportFile = value('--report') ?? join(work, 'REPORT.md');
  mkdirSync(dirname(reportFile), { recursive: true });
  writeFileSync(reportFile, r.report);
  if (r.newMaps.length) writeFileSync(join(work, 'new-maps.json'), `${JSON.stringify(r.newMaps.map((n) => ({ file: n.file, rows: n.rows })), null, 2)}\n`);
  for (const a of r.art) {
    const p = join(work, 'art', a.bank, a.zone, `${a.frame}.png`);
    mkdirSync(dirname(p), { recursive: true });
    writeFileSync(p, encodePng(a.image));
  }
  if (r.ok && !flags.has('--dry-run')) for (const [file, text] of r.writes) writeFileSync(join(root, file), text);
  const changed = r.maps.filter((m) => m.status === 'changed').map((m) => m.key);
  console.log(`tiled import: ${r.ok ? 'ok' : 'NOT IMPORTED (errors)'}; maps changed: ${changed.join(', ') || 'none'}; floor designs: ${r.floors.map((f) => `${f.key} ${f.change}`).join(', ') || 'none'}; art: ${r.art.length} tiles; new maps: ${r.newMaps.length}`);
  console.log(`  ${r.ok && !flags.has('--dry-run') ? 'wrote' : 'would write'}: ${[...r.writes.keys()].join(', ') || 'nothing'}`);
  console.log(`  report ${reportFile}`);
  return r.ok ? 0 : 1;
}

