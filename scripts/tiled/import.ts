/**
 * `npm run tiled:import -- <zip or folder>`: reads the maps edited in Tiled (a package made by
 * `npm run tiled:export`) and writes them back into the game: each changed map's rows into its data
 * file (godot/data/maps/<key>.json; the Green Zone's into godot/data/levels/level1.json and
 * godot/data/maps/greenzone.json, export.ts's GREEN_ZONE_SOURCE) and each changed floor design into both
 * art banks' manifests. Everything is checked first (one start, every marker the scenes read, known
 * tiles, the right floor art for the level, no edit over a newer change in the repository); with any
 * error nothing is written. Repainted tileset art is cut out and staged for delivery, not applied.
 * A report says what changed and which checks to run. docs/TILED.md has the workflow.
 *
 * Since phase 16 the maps are the Godot game's data (the TypeScript game's, src/, are frozen and never written).
 */
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { dataText, decodeData, encData, mapFileValue, readData, readDataText } from '../shared/godotData';
import { Ground } from '../shared/tables';
import { BANK_DIRS, readManifest, sheetCell, type Bank, type EnvManifest, type FloorDesignJson } from './art';
import { lastScenes } from './chapters';
import { EXPORT_FORMAT, GREEN_ZONE_KEY, MANIFEST_FILE, dataName, inventory, valueAt, type ExportManifest, type MapEntry, type RowsLocator } from './export';
import { FLOOR_GROUNDS, GENERATED_STAGES, GROUNDS, baseGround, checkGrid, groundByName, gridToRows, isMarker, markerCells, propByKind, rowsToGrid, sameGrid, type Cell, type Grid, type Issue } from './maps';
import { crop, decodePng, encodePng, imageHash, type Rgba } from './png';
import { readTiledMap, readTiledTileset, resolveGid, walkLayers, type TiledMap, type TiledTileLayer } from './tiledRead';
import { extractZip, readZip } from './zip';

// ---------------------------------------------------------------- reading one edited map

/** A Tiled map read as the game's map: the cells, the floor-art layers by level, and what was off. */
export interface ReadMap {
  grid: Grid;
  floors: Map<number, { zone: string; tiles: Record<string, string> }>;
  /** The levels that still have a floor-art layer (deleting one is not erasing its tiles). */
  floorLayers: Set<number>;
  /** The locked preview layers of a later level's art (ground and props only), as a grid: not imported. */
  previews: Map<number, Grid>;
  issues: Issue[];
}

const where = (i: number, j: number) => `column ${i}, row ${j}`;

type Kind = 'ground' | 'prop' | 'marker';
const KIND_WORD: Record<Kind, string> = { ground: 'ground', prop: 'props', marker: 'markers' };

/**
 * Reads a Tiled map by its tiles' properties (ground, prop, marker, auto, floor art), whatever layer
 * they are on; the later layer wins where two give the same thing to a tile. A hidden layer counts
 * only when no visible layer holds that kind of tile (a hidden backup copy must not undo the edits
 * of the copy that is shown; a layer hidden by mistake must not lose its props). Floor art goes to
 * the level its layer names (the layer's `chapter` property, or "level N" in its name), hidden or
 * not: the export hides all but one level's.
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
  const placed: { layer: string; visible: boolean; kind: Kind; k: number; value: number | string }[] = [];
  const autos: { layer: string; k: number; decor: string }[] = [];
  const floors = new Map<number, { zone: string; tiles: Record<string, string> }>();
  const floorLayers = new Set<number>();
  const previewSinks = new Map<number, { ground: (number | undefined)[]; prop: (string | undefined)[] }>();
  let flipped = 0;

  walkLayers(map.layers, (layer, path, visible) => {
    const name = [...path, layer.name].join('/');
    if (layer.offset && (layer.offset.x || layer.offset.y)) {
      issues.push({ level: 'warning', message: `layer "${name}" is shifted by ${layer.offset.x}, ${layer.offset.y} px (its offset): the game reads tiles by their cell, so it is read unshifted; move the tiles instead` });
    }
    if (layer.type === 'objectgroup' && layer.objects.length) {
      // Tiled's Insert Tile tool makes tile objects: the game's maps are tiles on a grid, so those
      // would be lost without a word.
      const tiles = layer.objects.filter((o) => o.gid);
      if (tiles.length) issues.push({ level: 'error', message: `layer "${name}" holds ${plural(tiles.length, 'tile object')} (placed with Insert Tile): the importer reads tile layers only; paint them on the ground, props or markers layer with the Stamp Brush` });
      else issues.push({ level: 'warning', message: `object layer "${name}" (${plural(layer.objects.length, 'object')}) is not read: notes only` });
      return;
    }
    if (layer.type === 'imagelayer' && layer.image) issues.push({ level: 'warning', message: `image layer "${name}" is not read` });
    if (layer.type !== 'tilelayer') return;
    const tl = layer as TiledTileLayer;
    if (tl.width !== width || tl.height !== height || tl.x !== 0 || tl.y !== 0) {
      issues.push({ level: 'error', message: `layer "${name}" is ${tl.width} x ${tl.height} at ${tl.x}, ${tl.y}; every layer must cover the map exactly` });
      return;
    }
    const levelProp = tl.properties.chapter;
    const levelName = /level\s*(\d+)/i.exec(tl.name);
    const layerLevel = typeof levelProp === 'number' ? levelProp : levelName ? Number(levelName[1]) : undefined;
    // A later level's art preview: its ground and props are a copy of the real layers, shown only.
    let sink: { ground: (number | undefined)[]; prop: (string | undefined)[] } | undefined;
    if (tl.properties.preview === true && layerLevel !== undefined) {
      sink = previewSinks.get(layerLevel) ?? { ground: new Array<number | undefined>(n).fill(undefined), prop: new Array<string | undefined>(n).fill(undefined) };
      previewSinks.set(layerLevel, sink);
    } else if (layerLevel !== undefined && (typeof tl.properties.environment === 'string' || /floor art/i.test(tl.name))) floorLayers.add(layerLevel);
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
      if (hit.flags) flipped++;
      const props = hit.tileset.tiles.get(hit.localId)?.properties ?? {};
      const frame = typeof props.frame === 'string' ? props.frame : '';
      if (typeof props.ground === 'string') {
        const g = groundByName(props.ground);
        if (g === undefined) issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: unknown ground "${props.ground}"` });
        else if (sink) sink.ground[k] = g;
        else placed.push({ layer: name, visible, kind: 'ground', k, value: g });
      } else if (typeof props.prop === 'string') {
        if (!propByKind(props.prop)) issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: unknown prop "${props.prop}"` });
        else if (sink) sink.prop[k] = props.prop;
        else placed.push({ layer: name, visible, kind: 'prop', k, value: props.prop });
      } else if (typeof props.marker === 'string') {
        if (!isMarker(props.marker)) issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: unknown marker "${props.marker}"` });
        else placed.push({ layer: name, visible, kind: 'marker', k, value: props.marker });
      } else if (props.auto === true) {
        // The wall blocks and forest trees the game adds by itself: shown only (checked below).
        if (!sink && visible) autos.push({ layer: name, k, decor: typeof props.decor === 'string' ? props.decor : '' });
      } else if (props.padding === true) {
        issues.push({ level: 'error', i, j, message: `layer "${name}", ${where(i, j)}: a crossed-out cell of "${hit.tileset.name}", not a tile (erase the tile for void)` });
      } else if (frame.startsWith('floorArt_')) {
        const zone = typeof hit.tileset.properties.environment === 'string' ? hit.tileset.properties.environment : '';
        if (layerLevel === undefined) {
          issues.push({ level: 'error', i, j, message: `layer "${name}" holds floor art but names no level (a "floor art (level N)" layer)` });
          continue;
        }
        floorLayers.add(layerLevel);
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
  if (flipped) issues.push({ level: 'warning', message: `${flipped} flipped or rotated tiles: the game cannot flip them, they are read as they are` });

  // Each kind of tile from the visible layers, or from the hidden ones when no visible layer has any.
  const arrays = {
    ground: new Array<number | undefined>(n).fill(undefined),
    prop: new Array<string | undefined>(n).fill(undefined),
    marker: new Array<string | undefined>(n).fill(undefined),
  };
  const overwritten = new Set<string>();
  for (const kind of ['ground', 'prop', 'marker'] as const) {
    const list = placed.filter((p) => p.kind === kind);
    const anyVisible = list.some((p) => p.visible);
    for (const layer of new Set(list.filter((p) => !p.visible).map((p) => p.layer))) {
      issues.push({
        level: 'warning',
        message: anyVisible
          ? `layer "${layer}" is hidden: its ${KIND_WORD[kind]} are not read (a layer that is shown holds the ${KIND_WORD[kind]}); delete it if it is an old copy`
          : `layer "${layer}" is hidden but read: no layer that is shown holds any ${KIND_WORD[kind]}`,
      });
    }
    const arr = arrays[kind] as (number | string | undefined)[];
    for (const p of list) {
      if (!p.visible && anyVisible) continue;
      if (arr[p.k] !== undefined && arr[p.k] !== p.value) {
        const i = p.k % width;
        overwritten.add(`two ${KIND_WORD[kind]} at ${where(i, (p.k - i) / width)}`);
      }
      arr[p.k] = p.value;
    }
  }
  for (const o of overwritten) issues.push({ level: 'warning', message: `${o}: the upper layer's was kept` });

  const toCells = (g: (number | undefined)[], p: (string | undefined)[], mk: (string | undefined)[]): Cell[] => {
    const cells: Cell[] = [];
    for (let k = 0; k < n; k++) {
      const c: Cell = { ground: (g[k] ?? 0) as Cell['ground'] };
      if (p[k]) c.prop = p[k] as Cell['prop'];
      if (mk[k]) c.marker = mk[k] as Cell['marker'];
      // A prop or marker on void stands on the ground its symbol implies (the rows say so).
      if (g[k] === undefined && (c.prop || c.marker)) c.ground = bg;
      cells.push(c);
    }
    return cells;
  };
  const cells = toCells(arrays.ground, arrays.prop, arrays.marker);

  // The game adds wall blocks on walls and trees in forests by itself: one painted elsewhere is not drawn.
  const strays = autos.filter((a) => {
    const g = cells[a.k]!.ground;
    return a.decor === 'wallBlock' ? g !== Ground.Wall : a.decor === 'forestTree' ? g !== Ground.Forest : true;
  });
  if (strays.length) {
    const first = strays[0]!.k % width;
    issues.push({
      level: 'warning',
      message: `${plural(strays.length, 'wall block or forest tree')} (tiles marked auto) stand off a wall or forest (first at ${where(first, (strays[0]!.k - first) / width)}): the game draws them only where it adds them itself, along walls and in forests; paint wall or forest ground, or use a prop`,
    });
  }

  const previews = new Map<number, Grid>();
  const none = new Array<string | undefined>(n).fill(undefined);
  for (const [c, p] of previewSinks) previews.set(c, { width, height, base, cells: toCells(p.ground, p.prop, none) });
  return { grid: { width, height, base, cells }, floors, floorLayers, previews, issues };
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

/**
 * The package's tileset files by what they say they are (their bank, zone and kind properties), not
 * by folder: the README's vibrant preview renames tilesets-vibrant to tilesets and tilesets to
 * tilesets-current, and a package sent back that way must still read each bank's art as that bank's.
 */
function locateTilesets(pkg: string): Map<string, { file: string; png: string }> {
  const out = new Map<string, { file: string; png: string }>();
  const scan = (d: string, depth: number) => {
    if (depth > 4) return;
    for (const name of readdirSync(d).sort()) {
      if (name.startsWith('.') || name === '__MACOSX' || name === 'maps') continue;
      const p = join(d, name);
      if (statSync(p).isDirectory()) scan(p, depth + 1);
      else if (/\.(tsj|tsx)$/.test(name)) {
        try {
          const ts = readTiledTileset(p);
          const { bank, environment, kind } = ts.properties;
          if (typeof bank !== 'string' || typeof environment !== 'string' || typeof kind !== 'string' || !ts.imageResolved) continue;
          const key = `${bank}/${environment}/${kind}`;
          // Two files saying the same: the one at the exported place wins (an old copy kept aside).
          if (!out.has(key) || relative(pkg, p).split('\\').join('/') === `${bank === 'current' ? 'tilesets' : 'tilesets-vibrant'}/${environment}/${kind}.tsj`) {
            out.set(key, { file: relative(pkg, p).split('\\').join('/'), png: ts.imageResolved });
          }
        } catch {
          // An unreadable tileset is reported by the maps that use it.
        }
      }
    }
  };
  scan(pkg, 0);
  return out;
}

function artChanges(pkg: string, manifest: ExportManifest, env: Record<Bank, EnvManifest>, issues: Issue[]): ArtChange[] {
  const out: ArtChange[] = [];
  const found = locateTilesets(pkg);
  const moved: string[] = [];
  const absent: string[] = [];
  for (const t of manifest.tilesets) {
    if (t.kind === 'markers') continue;
    const at = found.get(`${t.bank}/${t.zone}/${t.kind}`) ?? { file: t.file, png: join(pkg, dirname(t.file), `${t.kind}.png`) };
    if (!existsSync(at.png)) {
      absent.push(t.file);
      continue;
    }
    if (at.file !== t.file) moved.push(`${t.file} (now ${at.file})`);
    const img = decodePng(readFileSync(at.png), at.png);
    if (!fits(img, t)) {
      issues.push({ level: 'warning', message: `${at.file}: its image is ${img.width} x ${img.height}, it was ${sheetSize(t).w} x ${sheetSize(t).h}; tiles were moved, added or removed, so its art is not read (repaint tiles in place)` });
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
      out.push({ tileset: at.file, bank: t.bank, zone: t.zone, frame: tile.frame, image, spill });
    }
  }
  const list = (xs: string[]) => `${xs.slice(0, 2).join(', ')}${xs.length > 2 ? ', ...' : ''}`;
  if (moved.length) issues.push({ level: 'warning', message: `${plural(moved.length, 'tileset')} are not in their folder (${list(moved)}): tilesets and tilesets-vibrant were renamed, as for the vibrant preview; each was read as the art bank it says it holds` });
  if (absent.length) issues.push({ level: 'warning', message: `${plural(absent.length, 'tileset')} are not in the package (${list(absent)}): their art is not read` });
  return out;
}

function sheetSize(t: ExportManifest['tilesets'][number]): { w: number; h: number } {
  return { w: t.columns * t.cellW + (t.columns - 1) * t.spacing, h: t.rows * t.cellH + (t.rows - 1) * t.spacing };
}

function fits(img: Rgba, t: ExportManifest['tilesets'][number]): boolean {
  const { w, h } = sheetSize(t);
  return img.width === w && img.height === h;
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
  /** Repository-relative file -> new text (the maps' data files and the manifests), written unless a dry run. */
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

/** Where a locator puts a map's rows, every copy included, as one comparable text. */
const placesOf = (l: RowsLocator) => [l, ...(l.copies ?? [])].map((x) => `${x.file}\u0000${(x.path ?? []).join('\u0000')}`).join('\u0001');
const sameLocator = (a: RowsLocator, b: RowsLocator) => placesOf(a) === placesOf(b);
/** A locator as the report names it: its file and the keys down to the rows. */
const placeText = (l: RowsLocator) => `${l.file} (${l.path.join('.')})`;

/**
 * Each data file's text with the rows written where the locators say (a map file's width, height and checksum
 * following: mapFileValue), the rest of each file as it was (dataText keeps its source and format), read back and
 * checked. `base` holds the texts already worked out (file -> text).
 */
export function writeRows(root: string, base: ReadonlyMap<string, string>, writes: readonly { source: RowsLocator; rows: readonly string[] }[]): Map<string, string> {
  const byFile = new Map<string, { path: string[]; rows: readonly string[] }[]>();
  for (const w of writes) {
    for (const row of w.rows) if (/[^ -~]/.test(row)) throw new Error(`a row holds a character no map can hold: ${JSON.stringify(row)}`);
    for (const r of [w.source, ...(w.source.copies ?? [])]) {
      const list = byFile.get(r.file) ?? [];
      list.push({ path: r.path, rows: w.rows });
      byFile.set(r.file, list);
    }
  }
  const out = new Map<string, string>();
  for (const [file, places] of byFile) {
    const name = dataName(file);
    const mapFile = name.startsWith('maps/');
    const now = base.has(file) ? readDataText(base.get(file)!) : readData(root, name);
    if (!now) throw new Error(`${file} does not exist`);
    // The file without what the write changes (the rows; a map file's width, height and checksum), encoded.
    const rest = (v: Record<string, unknown>) => {
      const c = decodeData(encData(v, name)) as Record<string, unknown>;
      for (const p of places) delete (valueAt(c, p.path.slice(0, -1)) as Record<string, unknown> | undefined)?.[p.path.at(-1)!];
      if (mapFile) for (const k of ['width', 'height', 'checksum']) delete c[k];
      return JSON.stringify(encData(c, name));
    };
    const was = rest(now.value);
    let value = decodeData(encData(now.value, name)) as Record<string, unknown>;
    for (const p of places) {
      if (!p.path.length || !Array.isArray(valueAt(value, p.path))) throw new Error(`${file}: ${p.path.join('.')} is not a map's rows`);
      (valueAt(value, p.path.slice(0, -1)) as Record<string, unknown>)[p.path.at(-1)!] = [...p.rows];
    }
    if (mapFile) value = mapFileValue(value);
    // dataText keeps the file's own source and format.
    const text = dataText(root, name, now.source, value);
    // Read back: the rows where they were written, a map file's size and checksum following them, nothing else changed.
    const back = readDataText(text);
    for (const p of places) {
      if (JSON.stringify(valueAt(back.value, p.path)) !== JSON.stringify(p.rows)) throw new Error(`${file}: the rows written for ${p.path.join('.')} do not read back the same`);
    }
    if (mapFile && JSON.stringify(encData(mapFileValue(back.value))) !== JSON.stringify(encData(back.value))) throw new Error(`${file}: its width, height or checksum do not follow its rows`);
    if (back.source !== now.source || rest(back.value) !== was) throw new Error(`${file}: more than its rows would change`);
    out.set(file, text);
  }
  return out;
}

/**
 * How a resize moved the old cells (Tiled's Resize Map takes an offset): the shift that lines up the
 * most cells, the smallest on a tie; 0, 0 when the size is the same.
 */
export function resizeShift(before: Grid, after: Grid): { dx: number; dy: number } {
  if (before.width === after.width && before.height === after.height) return { dx: 0, dy: 0 };
  const rx = Math.abs(after.width - before.width) + 2;
  const ry = Math.abs(after.height - before.height) + 2;
  let best = { dx: 0, dy: 0, score: -1 };
  for (let dy = -ry; dy <= ry; dy++) {
    for (let dx = -rx; dx <= rx; dx++) {
      let score = 0;
      for (let j = Math.max(0, -dy); j < Math.min(before.height, after.height - dy); j++) {
        for (let i = Math.max(0, -dx); i < Math.min(before.width, after.width - dx); i++) {
          const a = before.cells[j * before.width + i]!;
          const b = after.cells[(j + dy) * after.width + i + dx]!;
          if (a.ground === b.ground && a.prop === b.prop) score++;
        }
      }
      if (score > best.score || (score === best.score && Math.abs(dx) + Math.abs(dy) < Math.abs(best.dx) + Math.abs(best.dy))) best = { dx, dy, score };
    }
  }
  return { dx: best.dx, dy: best.dy };
}

/** A floor design's tiles moved by a resize's shift into a map of another size (tiles left outside dropped). */
function shiftTiles(tiles: Record<string, string>, width: number, height: number, to: Pick<Grid, 'width' | 'height'>, shift: { dx: number; dy: number }): Record<string, string> {
  if (width === to.width && height === to.height) return tiles;
  const out: Record<string, string> = {};
  for (const [index, frame] of Object.entries(tiles)) {
    const k = Number(index);
    const i = (k % width) + shift.dx;
    const j = Math.floor(k / width) + shift.dy;
    if (i >= 0 && j >= 0 && i < to.width && j < to.height) out[String(j * to.width + i)] = frame;
  }
  return out;
}

function diffLines(before: Grid, after: Grid, shift = { dx: 0, dy: 0 }): string[] {
  const out: string[] = [];
  const { dx, dy } = shift;
  if (before.width !== after.width || before.height !== after.height) {
    const moved = [dx ? `${Math.abs(dx)} ${dx > 0 ? 'right' : 'left'}` : '', dy ? `${Math.abs(dy)} ${dy > 0 ? 'down' : 'up'}` : ''].filter(Boolean).join(' and ');
    out.push(`size ${before.width} x ${before.height} -> ${after.width} x ${after.height}${moved ? `, the old map moved ${moved} (columns and rows)` : ''}`);
  }
  let ground = 0;
  let props = 0;
  let cut = 0;
  const covered = new Set<number>();
  for (let j = 0; j < before.height; j++) {
    for (let i = 0; i < before.width; i++) {
      const a = before.cells[j * before.width + i]!;
      const ni = i + dx;
      const nj = j + dy;
      if (ni < 0 || nj < 0 || ni >= after.width || nj >= after.height) {
        if (a.ground || a.prop) cut++;
        continue;
      }
      covered.add(nj * after.width + ni);
      const b = after.cells[nj * after.width + ni]!;
      if (a.ground !== b.ground) ground++;
      if (a.prop !== b.prop) props++;
    }
  }
  const added = after.cells.filter((c, k) => !covered.has(k) && (c.ground || c.prop)).length;
  if (ground) out.push(`${plural(ground, 'tile')} of ground changed`);
  if (props) out.push(`${plural(props, 'prop')} placed, moved or removed`);
  if (added) out.push(`${plural(added, 'tile')} painted in the new area`);
  if (cut) out.push(`${plural(cut, 'tile')} cut off by the resize`);
  const ma = markerCells(before);
  const mb = markerCells(after);
  for (const m of new Set([...ma.keys(), ...mb.keys()])) {
    const a = ma.get(m)?.at(-1);
    const b = mb.get(m)?.at(-1);
    if (a && b && (a.i + dx !== b.i || a.j + dy !== b.j)) out.push(`marker ${m} moved from ${where(a.i, a.j)} to ${where(b.i, b.j)}`);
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
  const rowWrites: { key: string; source: RowsLocator; rows: string[] }[] = [];
  const repo = new Map<string, MapEntry>(inventory(root).map((e) => [e.key, e]));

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
    // A floor-art layer that is gone leaves its design as it was (erasing its tiles removes it).
    const floorOf = (r: ReadMap, c: number) => (r.floorLayers.has(c) ? (r.floors.get(c)?.tiles ?? {}) : (m.floor[String(c)]?.tiles ?? {}));
    const sameAsExport = (r: ReadMap) =>
      sameGrid(r.grid, exportedGrid) && Object.keys(m.floor).every((c) => sameTiles(floorOf(r, Number(c)), m.floor[c]!.tiles)) && [...r.floors.keys()].every((c) => m.floor[String(c)]);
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
    for (const [c, f] of Object.entries(m.floor)) {
      if (!read.floorLayers.has(Number(c)) && Object.keys(f.tiles).length) {
        rep.issues.push({ level: 'warning', message: `the layer "floor art (level ${c})" is gone: the level ${c} floor design is left as it was (to remove it, erase its tiles instead)` });
      }
    }
    for (const [c, pg] of read.previews) {
      if (pg.width !== exportedGrid.width || pg.height !== exportedGrid.height) continue; // resized with the map
      const sameLook = pg.cells.every((x, k) => x.ground === exportedGrid.cells[k]!.ground && x.prop === exportedGrid.cells[k]!.prop);
      if (!sameLook) {
        rep.issues.push({ level: 'warning', message: `the level ${c} art preview (its locked ground and props) was edited: it only shows the map in level ${c}'s art and is not read; make the change on the ground and props layers` });
      }
    }

    // The map as the repository has it now: where its rows are written comes from the repository,
    // never from the package (its manifest is plain JSON that travelled).
    const entry = repo.get(key);
    if (!entry) {
      if (sameAsExport(read)) general.push({ level: 'warning', message: `${key} (${m.file}) is no longer in the game (renamed or removed since the export): skipped` });
      else {
        rep.status = 'error';
        rep.issues.push({ level: 'error', message: `${key} was edited but is no longer in the game (renamed or removed since the export): export again and redo the edit there` });
      }
      continue;
    }
    if (!sameLocator(entry.source, m.source)) rep.lines.push(`its rows are now in ${placeText(entry.source)}, not where the export found them`);
    const now = rowsToGrid(entry.rows, entry.base);
    const repoChanged = !sameGrid(now, exportedGrid);
    const written = gridToRows(read.grid);
    rep.issues.push(...written.issues);
    const next = rowsToGrid(written.rows, entry.base);
    const rowsChanged = !sameGrid(next, exportedGrid);
    const levels = new Set([
      ...Object.keys(m.floor).map(Number),
      ...read.floors.keys(),
      ...Object.keys(env.current.floorDesigns).filter((d) => d.endsWith(`:${key}`) && d.split(':')[1] === key).map((d) => Number(d.split(':')[0])),
    ]);
    const layerEdited = (c: number) => !!m.floor[String(c)] && !sameTiles(floorOf(read, c), m.floor[String(c)]!.tiles);
    const floorEdited = [...levels].some(layerEdited);
    if ((rowsChanged || floorEdited) && repoChanged && !opts.force) {
      rep.status = 'conflict';
      rep.issues.push({ level: 'error', message: `the map changed in the repository since the export (${m.file}); export again and redo the edit, or import with --force to overwrite it` });
      continue;
    }
    // The ground the floor designs will lie on: the edited map, or the repository's when only floor
    // art was painted.
    const target = rowsChanged ? next : now;
    // How Tiled's Resize Map moved the old cells (to count real edits, not the shift).
    const shift = resizeShift(exportedGrid, target);
    if (rowsChanged) {
      const buildings = key === GREEN_ZONE_KEY ? undefined : entry.buildings;
      rep.issues.push(...checkGrid(next, now, { requireExit: key === GREEN_ZONE_KEY, buildings, generatedBy: GENERATED_STAGES[key] }));
      rep.lines.push(...diffLines(exportedGrid, next, shift));
      rep.rows = written.rows;
      rowWrites.push({ key, source: entry.source, rows: written.rows });
      if (key === GREEN_ZONE_KEY) {
        rep.issues.push({
          level: 'warning',
          message:
            'the Green Zone (1.0) changed: its rows are written into godot/data/levels/level1.json (LEVEL_1.source.rows, the rows the walk plays, and buildGreenZoneRows) and godot/data/maps/greenzone.json; check GREEN_ZONE_ROAD (level1.json: the road the balance tests walk), npm run godot:test, npm run godot:smoke -- walk and npm run godot:smoke -- --edition=greenzone',
        });
      }
    }

    // The floor designs, level by level.
    for (const c of [...levels].sort((a, b) => a - b)) {
      const designKey = `${c}:${key}`;
      const exported = m.floor[String(c)];
      const got = read.floors.get(c);
      const repoNow = env.current.floorDesigns[designKey];
      if (!exported && got) {
        rep.issues.push({ level: 'error', message: `floor art for level ${c}: this map has no floor-art layer for that level (level ${c} does not stage it, or its art cannot take a design)` });
        continue;
      }
      if (exported && got && got.zone !== exported.zone) {
        rep.issues.push({ level: 'error', message: `floor art (level ${c}) is painted with ${got.zone} art; level ${c} draws this map with ${exported.zone} (use tilesets/${exported.zone}/floor.tsj)` });
        continue;
      }
      const zone = exported?.zone ?? repoNow!.environment;
      const edited = layerEdited(c);
      const sizeChanged = target.width !== m.width || target.height !== m.height;
      if (!edited && !rowsChanged) continue;
      let tiles: Record<string, string>;
      if (exported && (edited || sizeChanged)) {
        // The layer was painted (or resized with the map): it must not overwrite a newer design.
        const exportedDesign = Object.keys(exported.tiles).length ? exported.tiles : undefined;
        const repoMoved = repoNow ? !exportedDesign || !sameTiles(repoNow.tiles, exportedDesign) || repoNow.width !== m.width || repoNow.height !== m.height : !!exportedDesign;
        if (repoMoved && !opts.force) {
          rep.issues.push({ level: 'error', message: `the floor design ${designKey} changed in the repository since the export; export again, or import with --force` });
          rep.status = 'conflict';
          continue;
        }
        if (!read.floorLayers.has(c) && sizeChanged && Object.keys(exported.tiles).length) {
          rep.issues.push({ level: 'error', message: `the layer "floor art (level ${c})" is gone and the map's size changed: its design cannot follow the new size; put the layer back (export again) or erase its tiles to remove the design` });
          continue;
        }
        if (read.grid.width !== target.width || read.grid.height !== target.height) {
          rep.issues.push({ level: 'error', message: `floor art (level ${c}) was painted on the map at ${read.grid.width} x ${read.grid.height}; the repository's map is ${target.width} x ${target.height}: export again and redo it` });
          continue;
        }
        tiles = { ...floorOf(read, c) };
      } else if (repoNow && repoNow.width === target.width && repoNow.height === target.height) {
        // Only the ground changed: the repository's design, fitted to the new ground.
        tiles = { ...repoNow.tiles };
      } else if (repoNow && !exported) {
        // A design the package did not have (made after the export), on a map whose size changes.
        if (!opts.force) {
          rep.status = 'conflict';
          rep.issues.push({ level: 'error', message: `the floor design ${designKey} was made in the repository after the export and the map's size changes: export again and redo the edit, or import with --force to remove that design` });
          continue;
        }
        floorPlan.set(designKey, null);
        floors.push({ key: designKey, change: 'removed', lines: [`made after the export at ${repoNow.width} x ${repoNow.height}; the map is now ${target.width} x ${target.height} (--force)`] });
        continue;
      } else continue;
      const lines: string[] = [];
      // Floor art shows only on some grounds: drop the rest.
      let dropped = 0;
      const kept: Record<string, string> = {};
      for (const [index, frame] of Object.entries(tiles)) {
        if (FLOOR_GROUNDS.has(target.cells[Number(index)]!.ground)) kept[index] = frame;
        else dropped++;
      }
      if (dropped) lines.push(`${plural(dropped, 'floor tile')} on ground that shows no floor art (water, tall grass, forest, deep water, walls, void) were left out`);
      const frames = new Set(Object.keys(env.current.zones[zone]!.frames).filter((f) => f.startsWith('floorArt_')));
      const unknown = Object.values(kept).filter((f) => !frames.has(f));
      if (unknown.length) {
        rep.issues.push({ level: 'error', message: `floor art (level ${c}): frames ${[...new Set(unknown)].slice(0, 5).join(', ')} are not in ${zone}` });
        continue;
      }
      const edged = fixFloorEdges(kept, target.width, target.height, frames);
      tiles = edged.tiles;
      if (edged.fixed) lines.push(`${plural(edged.fixed, 'floor tile')} got the edges their neighbours call for`);
      if (edged.missing.length) rep.issues.push({ level: 'warning', message: `floor art (level ${c}): ${zone} has no frame for ${edged.missing.join('; ')}; those tiles keep the edges painted` });
      let bare = 0;
      if (Object.keys(tiles).length) for (let k = 0; k < target.cells.length; k++) if (FLOOR_GROUNDS.has(target.cells[k]!.ground) && !tiles[String(k)]) bare++;
      if (bare) lines.push(`${plural(bare, 'tile')} of floor-art ground have none and show the plain ground`);
      const repoTiles = repoNow?.tiles;
      if (repoNow && repoNow.width === target.width && repoNow.height === target.height && sameTiles(repoNow.tiles, tiles)) continue;
      const count = Object.keys(tiles).length;
      if (!count) {
        if (repoNow) {
          floorPlan.set(designKey, null);
          floors.push({ key: designKey, change: 'removed', lines: [...lines, 'every floor tile was erased: the design is removed'] });
        }
        continue;
      }
      floorPlan.set(designKey, { environment: zone, width: target.width, height: target.height, tiles: sortedTiles(tiles) });
      const before = shiftTiles(repoTiles ?? {}, repoNow?.width ?? target.width, repoNow?.height ?? target.height, target, shift);
      const diff = new Set([...Object.keys(before), ...Object.keys(tiles)].filter((k) => before[k] !== tiles[k])).size;
      floors.push({ key: designKey, change: repoNow ? 'changed' : 'added', lines: [`${plural(diff, 'tile')} differ (${count} in all, ${target.width} x ${target.height})`, ...lines] });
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
  let ok = !general.some((x) => x.level === 'error') && !maps.some((m) => m.issues.some((x) => x.level === 'error'));
  if (ok) {
    // Only the maps' own data files and the two art manifests are ever written, inside the repository.
    const allowed = new Set([
      ...[...repo.values()].flatMap((e) => [e.source, ...(e.source.copies ?? [])].map((x) => x.file)),
      ...Object.values(BANK_DIRS).map((d) => `${d}/manifest.json`),
    ]);
    const inside = (file: string) => {
      const abs = resolve(root, file);
      if (!allowed.has(file) || !abs.startsWith(resolve(root) + sep)) throw new Error(`refusing to write ${file}: not a map's data file or an art manifest of the repository`);
    };
    try {
      for (const w of rowWrites) for (const x of [w.source, ...(w.source.copies ?? [])]) inside(x.file);
      for (const [file, text] of writeRows(root, writes, rowWrites)) writes.set(file, text);
      if (floorPlan.size) {
        for (const bank of ['current', 'vibrant'] as const) {
          const file = `${BANK_DIRS[bank]}/manifest.json`;
          inside(file);
          writes.set(file, spliceFloorDesigns(readFileSync(join(root, file), 'utf8'), floorPlan));
        }
      }
    } catch (e) {
      // A data file or a manifest failed its read-back check: nothing is written at all.
      writes.clear();
      ok = false;
      general.push({ level: 'error', message: `the edits could not be written: ${e instanceof Error ? e.message : String(e)}` });
    }
  }
  const result: ImportResult = { ok, writes, maps, floors, art, newMaps, general, report: '' };
  result.report = report(result, manifest, lastScenes(root));
  return result;
}

// ---------------------------------------------------------------- the report

function report(r: ImportResult, manifest: ExportManifest, last: ReadonlyMap<number, string>): string {
  const out: string[] = ['# Tiled import', ''];
  // Every map that changed, and every map with something to say (a hidden layer, an edited preview...).
  const changed = r.maps.filter((m) => (m.status !== 'unchanged' && m.status !== 'missing') || (m.status === 'unchanged' && m.issues.length));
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
    out.push('## Checks to run', '', '- `npm run godot:test` and `npm test`');
    if (scenes.length) out.push(`- \`npm run godot:smoke -- ${scenes.join(' ')}\``);
    for (const c of levels) out.push(`- \`npm run godot:playtest -- --from ${c}.1 --to ${last.get(c) ?? `${c}.1`}\` (level ${c}, its action time must stay at 150 s or more)`);
    if (touched.some((m) => m.key === GREEN_ZONE_KEY)) out.push('- `npm run godot:smoke -- walk`, `npm run godot:smoke -- --edition=greenzone`');
    out.push('- `npm run godot:screens -- <the scenes' + "'" + ' scenarios>` and look at the maps', '');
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
  if (resolve(work) === resolve(root)) {
    console.error('--out must be a folder of its own, not the repository');
    return 2;
  }
  mkdirSync(work, { recursive: true });
  // What an earlier run left: art staged from another package must not sit beside this report.
  for (const old of ['art/current', 'art/vibrant', 'new-maps.json', 'REPORT.md']) rmSync(join(work, old), { recursive: true, force: true });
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

