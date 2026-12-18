/**
 * `npm run tiled:export`: every map of the game as a Tiled isometric map (.tmj), drawn with the
 * environment art the game draws it with (both art banks as tilesets), plus a README and a manifest
 * of what was exported (supervillained-export.json) that the importer compares the edited maps with.
 * Writes a folder and a zip of it. docs/TILED.md has the workflow.
 *
 * The maps are the Godot game's data (godot/data/maps/<key>.json, the Green Zone's godot/data/levels/level1.json),
 * read with scripts/shared/ (phase 16: no tool reads the TypeScript game, src/, whose maps are frozen).
 */
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { DATA_DIR, readData } from '../shared/godotData';
import { PROP_SPRITE, level1, storyMaps, type BuildingPlacement } from '../shared/tables';
import { BANK_DIRS, buildSheet, markerSheet, naturalCompare, readManifest, zoneAtlas, zoneFor, type Bank, type EnvManifest, type Frame, type Props, type Sheet } from './art';
import { mapUsage, sceneCompare } from './chapters';
import { GENERATED_STAGES, GROUNDS, MARKERS, PROPS, autoDecor, groundFrame, propFrame, rowsToGrid } from './maps';
import { encodePng } from './png';
import { mapJson, tilesetJson, type LayerIn, type TileLayerIn } from './tiledWrite';
import { writeZip } from './zip';

export const EXPORT_FORMAT = 1;
export const MANIFEST_FILE = 'supervillained-export.json';
export const GREEN_ZONE_KEY = 'greenZone';

// ---------------------------------------------------------------- the maps and where they live

export type MapKind = 'greenzone' | 'story' | 'errand';

/**
 * Where a map's rows are written: a Godot data file (repository-relative) and the keys from its value down to the
 * rows array. `copies`: the other places that hold the same rows and are written with them (the Green Zone's).
 */
export interface RowsLocator {
  file: string;
  path: string[];
  copies?: { file: string; path: string[] }[];
}

export interface MapEntry {
  key: string;
  kind: MapKind;
  theme: string;
  base: string;
  rows: readonly string[];
  source: RowsLocator;
  chapters: number[];
  scenes: string[];
  /** The Green Zone's own art zone (its palette's), not looked up by theme. */
  zone?: string;
  /** The buildings bigger than a tile the map places (on its '%' footprints), as the repository has them. */
  buildings?: readonly BuildingPlacement[];
}

/** A story or errand stage's data file. */
export const mapDataFile = (key: string): string => `${DATA_DIR}/maps/${key}.json`;

/**
 * The Green Zone's rows: LEVEL_1.source.rows of godot/data/levels/level1.json, the rows the walk (1.0) plays (Godot's
 * Levels.LEVEL_1, Level.load_level); the same file's buildGreenZoneRows (what the TS generator made: the topology
 * test's) and godot/data/maps/greenzone.json's rows (DEBUG > STAGES' Green Zone) hold the same rows, which the Godot
 * tests check (test_level.gd): the import writes all three.
 */
export const GREEN_ZONE_SOURCE: RowsLocator = {
  file: `${DATA_DIR}/levels/level1.json`,
  path: ['LEVEL_1', 'source', 'rows'],
  copies: [
    { file: `${DATA_DIR}/levels/level1.json`, path: ['buildGreenZoneRows'] },
    { file: `${DATA_DIR}/maps/greenzone.json`, path: ['rows'] },
  ],
};

/** A data file's name for godotData (godot/data/maps/city.json is maps/city). */
export function dataName(file: string): string {
  if (!file.startsWith(`${DATA_DIR}/`) || !file.endsWith('.json')) throw new Error(`${file} is not a data file of ${DATA_DIR}/`);
  return file.slice(DATA_DIR.length + 1, -'.json'.length);
}

/** The value at a path of keys, or undefined. */
export function valueAt(v: unknown, path: readonly string[]): unknown {
  let x = v;
  for (const k of path) x = x && typeof x === 'object' ? (x as Record<string, unknown>)[k] : undefined;
  return x;
}

/**
 * An errand stage is one the TS kept in src/content/maps/errands/levelN.ts: its data file was exported from there
 * and keeps that `source` (a tool that rewrites a data file keeps its source).
 */
const ERRAND_SOURCE = /(^|, )src\/content\/maps\/errands\/level\d+\.ts(,|$)/;

/** Every map: the Green Zone, then the story stages and errand stages, with their source and use. */
export function inventory(root: string): MapEntry[] {
  const keys = (readData(root, 'themes')?.value.STORY_MAP_KEYS ?? []) as string[];
  const missing = keys.filter((k) => !existsSync(join(root, mapDataFile(k))));
  if (missing.length) throw new Error(`maps whose data file was not found: ${missing.map(mapDataFile).join(', ')}`);
  const maps = storyMaps(root);
  const usage = mapUsage(root, new Set(keys));

  const level = level1(root);
  if (level.source.format !== 'ascii') throw new Error('the Green Zone is not an ASCII map');
  for (const c of GREEN_ZONE_SOURCE.copies ?? []) {
    const rows = valueAt(readData(root, dataName(c.file))?.value, c.path);
    if (JSON.stringify(rows) !== JSON.stringify(level.source.rows)) {
      throw new Error(`the Green Zone's rows differ: ${c.file} (${c.path.join('.')}) is not ${GREEN_ZONE_SOURCE.file} (${GREEN_ZONE_SOURCE.path.join('.')}); make them the same (the walk plays LEVEL_1's)`);
    }
  }
  const out: MapEntry[] = [
    {
      key: GREEN_ZONE_KEY,
      kind: 'greenzone',
      theme: 'greenzone',
      base: '.',
      rows: level.source.rows,
      source: GREEN_ZONE_SOURCE,
      chapters: [1],
      scenes: ['1.0'],
      zone: (level.palette as { environment: string }).environment,
    },
  ];
  for (const key of keys) {
    const def = maps[key]!;
    const file = mapDataFile(key);
    const u = usage.get(key);
    out.push({
      key,
      kind: ERRAND_SOURCE.test(readData(root, dataName(file))!.source) ? 'errand' : 'story',
      theme: def.theme,
      base: def.base,
      rows: def.rows,
      source: { file, path: ['rows'] },
      chapters: u ? [...u.chapters].sort((a, b) => a - b) : [],
      scenes: u ? [...u.scenes].sort(sceneCompare) : [],
      buildings: def.buildings,
    });
  }
  return out;
}

/** The map's file in the package: by the first level that stages it. */
export function mapFile(e: Pick<MapEntry, 'key' | 'chapters'>): string {
  return e.chapters.length ? `maps/level-${e.chapters[0]}/${e.key}.tmj` : `maps/unused/${e.key}.tmj`;
}

/** The art zone a map's ground and props are drawn with in the package (its first level's). */
export function groundZone(m: EnvManifest, e: MapEntry): string {
  const z = e.zone ?? zoneFor(m, e.chapters[0], e.theme);
  if (!z || !m.zones[z]) throw new Error(`map ${e.key}: no art zone for theme ${e.theme}`);
  return z;
}

/** The floor designs a level may give a map: its zone must be one the level selects (environment.ts). */
export function floorZone(m: EnvManifest, chapter: number, theme: string): string | undefined {
  const z = zoneFor(m, chapter, theme);
  return z && Object.values(m.chapterThemes[String(chapter)] ?? {}).includes(z) ? z : undefined;
}

// ---------------------------------------------------------------- the tilesets

export type TilesetKind = 'ground' | 'props' | 'floor' | 'markers';

export interface TilesetRecord {
  file: string;
  bank: Bank;
  zone: string;
  kind: TilesetKind;
  cellW: number;
  cellH: number;
  columns: number;
  /** Rows of cells (the last may end in padding cells, which are no tiles). */
  rows: number;
  spacing: number;
  anchorX: number;
  anchorY: number;
  tiles: { id: number; frame: string; hash: string }[];
}

interface FrameSpec {
  frame: string;
  properties: Props;
}

/** The ground tiles, in a fixed order (every zone has them all). */
export function groundSpecs(): FrameSpec[] {
  const variants: Record<string, string[]> = {
    grass: ['grass_0', 'grass_1', 'grass_2', 'grass_3'],
    path: Array.from({ length: 16 }, (_, m) => [`path_${m}_0`, `path_${m}_1`]).flat(),
    tallGrass: ['tallGrass_0', 'tallGrass_1', 'tallGrass_2'],
    water: ['water_0', 'water_1'],
    forest: ['forest_0', 'forest_1', 'forest_2'],
    floor: ['floor_0', 'floor_1', 'floor_2'],
    stone: ['stone_0', 'stone_1', 'stone_2'],
    sand: ['sand_0', 'sand_1', 'sand_2'],
    snow: ['snow_0', 'snow_1', 'snow_2'],
    deep: ['deep_0', 'deep_1'],
    wall: ['wallBase_0'],
    dock: ['dock_0', 'dock_1', 'dock_2'],
    carpet: ['carpet_0', 'carpet_1', 'carpet_2'],
  };
  return GROUNDS.flatMap((g) => variants[g.name]!.map((frame) => ({ frame, properties: { ground: g.name, symbol: g.symbol } })));
}

/** The props (one tile per variant) and the decoration the world adds by itself. */
export function propSpecs(): FrameSpec[] {
  const props = PROPS.flatMap((p) => {
    const s = PROP_SPRITE[p.kind];
    return Array.from({ length: s.variants }, (_, v) => ({ frame: `${s.key}_${v}`, properties: { prop: p.kind, symbol: p.symbol } as Props }));
  });
  const decor: FrameSpec[] = [
    ...['wallBlock_0', 'wallBlock_1'].map((frame) => ({ frame, properties: { auto: true, decor: 'wallBlock' } as Props })),
    ...['forestTree_0', 'forestTree_1'].map((frame) => ({ frame, properties: { auto: true, decor: 'forestTree' } as Props })),
  ];
  return [...props, ...decor];
}

export function floorSpecs(m: EnvManifest, zone: string): FrameSpec[] {
  return Object.keys(m.zones[zone]!.frames)
    .filter((f) => f.startsWith('floorArt_'))
    .sort(naturalCompare)
    .map((frame) => ({ frame, properties: {} }));
}

const COLUMNS: Record<TilesetKind, number> = { ground: 8, props: 8, floor: 16, markers: 12 };

function sheetFor(root: string, bank: Bank, m: EnvManifest, zone: string, kind: 'ground' | 'props' | 'floor'): Sheet {
  const specs = kind === 'ground' ? groundSpecs() : kind === 'props' ? propSpecs() : floorSpecs(m, zone);
  const frames = m.zones[zone]!.frames;
  const atlas = zoneAtlas(root, bank, m, zone);
  const list = specs.map((s) => {
    const f: Frame | undefined = frames[s.frame];
    if (!f) throw new Error(`${BANK_DIRS[bank]}: zone ${zone} has no frame ${s.frame}`);
    return { frame: s.frame, f, properties: s.properties };
  });
  return buildSheet(atlas, list, kind === 'props' ? 'centre' : 'top', COLUMNS[kind]);
}

function tilesetFiles(sheet: Sheet, name: string, imageName: string, props: Props): { tsj: string; png: Buffer } {
  const tsj = tilesetJson({
    name,
    image: imageName,
    imagewidth: sheet.image.width,
    imageheight: sheet.image.height,
    tilewidth: sheet.cellW,
    tileheight: sheet.cellH,
    columns: sheet.columns,
    tilecount: sheet.rows * sheet.columns,
    spacing: sheet.spacing,
    offset: { x: sheet.offsetX, y: sheet.offsetY },
    properties: props,
    tiles: [
      ...sheet.tiles.map((t) => ({ id: t.id, properties: t.properties })),
      // Tiled makes a tile of every cell: the ones after the frames say they are none.
      ...Array.from({ length: sheet.rows * sheet.columns - sheet.tiles.length }, (_, k) => ({ id: sheet.tiles.length + k, properties: { padding: true } as Props })),
    ],
  });
  return { tsj, png: encodePng(sheet.image) };
}

const BANK_FOLDER: Record<Bank, string> = { current: 'tilesets', vibrant: 'tilesets-vibrant' };

// ---------------------------------------------------------------- the package

export interface ExportManifest {
  format: number;
  generator: string;
  commit: string;
  maps: Record<
    string,
    {
      file: string;
      kind: MapKind;
      source: RowsLocator;
      theme: string;
      base: string;
      chapters: number[];
      scenes: string[];
      zone: string;
      width: number;
      height: number;
      rows: string[];
      /** The floor-art layers: level -> the art zone and the design as exported ({} when there was none). */
      floor: Record<string, { zone: string; tiles: Record<string, string> }>;
    }
  >;
  tilesets: TilesetRecord[];
}

export interface ExportResult {
  /** Package-relative path -> content. */
  files: Map<string, Uint8Array>;
  manifest: ExportManifest;
  notes: string[];
}

function commitOf(root: string): string {
  try {
    return execFileSync('git', ['rev-parse', 'HEAD'], { cwd: root, encoding: 'utf8' }).trim();
  } catch {
    return 'unknown';
  }
}

const enc = (s: string) => new TextEncoder().encode(s);

export function buildExport(root: string): ExportResult {
  const manifests: Record<Bank, EnvManifest> = { current: readManifest(root, 'current'), vibrant: readManifest(root, 'vibrant') };
  const m = manifests.current;
  const files = new Map<string, Uint8Array>();
  const notes: string[] = [];
  const entries = inventory(root);
  const manifest: ExportManifest = { format: EXPORT_FORMAT, generator: 'scripts/tiled/export.ts', commit: commitOf(root), maps: {}, tilesets: [] };

  // Tilesets, made once per zone, kind and bank, the same tile ids in both banks.
  const made = new Map<string, Sheet>();
  const tileset = (zone: string, kind: 'ground' | 'props' | 'floor'): Sheet => {
    const id = `${zone}/${kind}`;
    let current = made.get(id);
    if (current) return current;
    for (const bank of ['current', 'vibrant'] as const) {
      const sheet = sheetFor(root, bank, manifests[bank], zone, kind);
      const dir = `${BANK_FOLDER[bank]}/${zone}`;
      const { tsj, png } = tilesetFiles(sheet, `${zone} ${kind}${bank === 'vibrant' ? ' (vibrant)' : ''}`, `${kind}.png`, { environment: zone, kind, bank });
      files.set(`${dir}/${kind}.tsj`, enc(tsj));
      files.set(`${dir}/${kind}.png`, png);
      manifest.tilesets.push({
        file: `${dir}/${kind}.tsj`,
        bank,
        zone,
        kind,
        cellW: sheet.cellW,
        cellH: sheet.cellH,
        columns: sheet.columns,
        rows: sheet.rows,
        spacing: sheet.spacing,
        anchorX: sheet.anchorX,
        anchorY: sheet.anchorY,
        tiles: sheet.tiles.map((t) => ({ id: t.id, frame: t.frame, hash: t.hash })),
      });
      if (bank === 'current') current = sheet;
    }
    made.set(id, current!);
    return current!;
  };
  const markers = markerSheet(MARKERS);
  for (const bank of ['current', 'vibrant'] as const) {
    const { tsj, png } = tilesetFiles(markers, 'markers', 'markers.png', { kind: 'markers' });
    files.set(`${BANK_FOLDER[bank]}/markers.tsj`, enc(tsj));
    files.set(`${BANK_FOLDER[bank]}/markers.png`, png);
    manifest.tilesets.push({
      file: `${BANK_FOLDER[bank]}/markers.tsj`,
      bank,
      zone: '',
      kind: 'markers',
      cellW: markers.cellW,
      cellH: markers.cellH,
      columns: markers.columns,
      rows: markers.rows,
      spacing: markers.spacing,
      anchorX: markers.anchorX,
      anchorY: markers.anchorY,
      tiles: markers.tiles.map((t) => ({ id: t.id, frame: t.frame, hash: t.hash })),
    });
  }

  for (const e of entries) {
    const grid = rowsToGrid(e.rows, e.base);
    const file = mapFile(e);
    const zone = groundZone(m, e);
    const ground = tileset(zone, 'ground');
    const props = tileset(zone, 'props');

    // The floor-art layers: one per level that stages the map (or has a design for it).
    const floorChapters = new Set<number>();
    if (e.kind !== 'greenzone') for (const c of e.chapters) floorChapters.add(c);
    for (const key of Object.keys(m.floorDesigns)) {
      const [c, k] = key.split(':');
      if (k === e.key) floorChapters.add(Number(c));
    }
    const floors: { chapter: number; zone: string; sheet: Sheet; tiles: Record<string, string> }[] = [];
    for (const c of [...floorChapters].sort((a, b) => a - b)) {
      const design = m.floorDesigns[`${c}:${e.key}`];
      const fz = design?.environment ?? floorZone(m, c, e.theme);
      if (!fz) {
        notes.push(`${e.key}: level ${c} draws it with art its own floor designs cannot use (theme ${e.theme}); no floor-art layer`);
        continue;
      }
      if (design && (design.width !== grid.width || design.height !== grid.height)) {
        notes.push(`${e.key}: the level ${c} floor design is ${design.width} x ${design.height}, the map ${grid.width} x ${grid.height}; the game ignores it`);
      }
      floors.push({ chapter: c, zone: fz, sheet: tileset(fz, 'floor'), tiles: { ...(design?.tiles ?? {}) } });
    }

    // Later levels that draw the map with other art (study and the neighbourhood are paler in level 8):
    // a hidden group shows the map in that art, its ground and props a locked copy of the layers that
    // are edited, with that level's floor-art layer between them.
    const previews: { chapter: number; zone: string; ground: Sheet; props: Sheet }[] = [];
    if (e.kind !== 'greenzone') {
      for (const c of e.chapters.slice(1)) {
        const z = zoneFor(m, c, e.theme);
        if (z && z !== zone && m.zones[z]) previews.push({ chapter: c, zone: z, ground: tileset(z, 'ground'), props: tileset(z, 'props') });
      }
    }

    // Tilesets of this map, their first gids.
    const relTo = (f: string) => relative(dirname(file), f).split('\\').join('/');
    const refs: { firstgid: number; source: string }[] = [];
    let next = 1;
    const add = (source: string, count: number) => {
      const firstgid = next;
      refs.push({ firstgid, source: relTo(source) });
      next += count;
      return firstgid;
    };
    const cells = (s: Sheet) => s.rows * s.columns;
    const gGround = add(`tilesets/${zone}/ground.tsj`, cells(ground));
    const gProps = add(`tilesets/${zone}/props.tsj`, cells(props));
    const gMarkers = add('tilesets/markers.tsj', cells(markers));
    const floorGid = new Map<string, number>();
    for (const f of floors) if (!floorGid.has(f.zone)) floorGid.set(f.zone, add(`tilesets/${f.zone}/floor.tsj`, cells(f.sheet)));
    const previewGid = new Map<string, { ground: number; props: number }>();
    for (const p of previews) {
      if (!previewGid.has(p.zone)) previewGid.set(p.zone, { ground: add(`tilesets/${p.zone}/ground.tsj`, cells(p.ground)), props: add(`tilesets/${p.zone}/props.tsj`, cells(p.props)) });
    }

    const idOf = (sheet: Sheet, test: (t: Sheet['tiles'][number]) => boolean, what: string) => {
      const t = sheet.tiles.find(test);
      if (!t) throw new Error(`${e.key}: no tile for ${what}`);
      return t.id;
    };
    const n = grid.width * grid.height;
    const groundData = new Uint32Array(n);
    const propData = new Uint32Array(n);
    const markerData = new Uint32Array(n);
    const decor = autoDecor(grid);
    for (let k = 0; k < n; k++) {
      const i = k % grid.width;
      const j = (k - i) / grid.width;
      const c = grid.cells[k]!;
      const gf = groundFrame(grid, i, j);
      if (gf) groundData[k] = gGround + idOf(ground, (t) => t.frame === gf, gf);
      if (c.prop) {
        const pf = propFrame(c.prop, i, j);
        propData[k] = gProps + idOf(props, (t) => t.frame === pf && t.properties.prop === c.prop, `${c.prop} ${pf}`);
      } else if (decor.has(k)) {
        const df = decor.get(k)!;
        propData[k] = gProps + idOf(props, (t) => t.frame === df && t.properties.auto === true, df);
      }
      if (c.marker) markerData[k] = gMarkers + MARKERS.indexOf(c.marker);
    }
    const floorLayer = (f: (typeof floors)[number], visible: boolean): TileLayerIn => {
      const data = new Uint32Array(n);
      for (const [index, frame] of Object.entries(f.tiles)) {
        const k = Number(index);
        if (k >= n) continue;
        data[k] = floorGid.get(f.zone)! + idOf(f.sheet, (t) => t.frame === frame, frame);
      }
      return { name: `floor art (level ${f.chapter})`, data, visible, properties: { chapter: f.chapter, environment: f.zone } };
    };
    // The same tiles in another zone's tileset: the ground and props tilesets list their frames in
    // one fixed order in every zone, so only the first gid changes.
    const shifted = (data: Uint32Array, from: number, to: number) => data.map((g) => (g ? g - from + to : 0));
    const inGroup = new Set(previews.map((p) => p.chapter));
    const layers: LayerIn[] = [{ name: 'ground', data: groundData }];
    floors.filter((f) => !inGroup.has(f.chapter)).forEach((f, idx) => layers.push(floorLayer(f, idx === 0)));
    layers.push({ name: 'props', data: propData });
    for (const p of previews) {
      const gids = previewGid.get(p.zone)!;
      const floor = floors.find((f) => f.chapter === p.chapter);
      layers.push({
        name: `level ${p.chapter} art (preview)`,
        visible: false,
        properties: { chapter: p.chapter, environment: p.zone },
        layers: [
          { name: `ground (level ${p.chapter} preview)`, data: shifted(groundData, gGround, gids.ground), locked: true, properties: { preview: true, chapter: p.chapter } },
          ...(floor ? [floorLayer(floor, true)] : []),
          { name: `props (level ${p.chapter} preview)`, data: shifted(propData, gProps, gids.props), locked: true, properties: { preview: true, chapter: p.chapter } },
        ],
      });
    }
    layers.push({ name: 'markers', data: markerData, opacity: 0.85 });

    const mapProps: Props = {
      key: e.key,
      kind: e.kind,
      levels: e.chapters.join(', ') || 'none',
      scenes: e.scenes.join(', ') || 'none',
      theme: e.theme,
      'base ground': GROUNDS.find((g) => g.symbol === e.base)?.name ?? e.base,
      source: e.source.file,
      'art zone': zone,
    };
    files.set(file, enc(mapJson({ width: grid.width, height: grid.height, properties: mapProps, layers, tilesets: refs })));
    manifest.maps[e.key] = {
      file,
      kind: e.kind,
      source: e.source,
      theme: e.theme,
      base: e.base,
      chapters: e.chapters,
      scenes: e.scenes,
      zone,
      width: grid.width,
      height: grid.height,
      rows: [...e.rows],
      floor: Object.fromEntries(floors.map((f) => [String(f.chapter), { zone: f.zone, tiles: f.tiles }])),
    };
  }

  files.set(MANIFEST_FILE, enc(`${JSON.stringify(manifest, null, 1)}\n`));
  files.set('supervillained.tiled-project', enc(`${JSON.stringify({ automappingRulesFile: '', commands: [], extensionsPath: 'extensions', folders: ['.'], propertyTypes: [] }, null, 4)}\n`));
  files.set('README.md', enc(readme(entries, manifest, notes)));
  return { files, manifest, notes };
}

// ---------------------------------------------------------------- the README

const LEGEND_TABLE = (): string => {
  const grounds = GROUNDS.map((g) => `| ${g.name} | \`${g.symbol}\` |`).join('\n');
  const props = PROPS.map((p) => `| ${p.kind} | \`${p.symbol}\` | ${p.ground === 'base' ? "the map's base ground" : GROUNDS.find((g) => g.id === p.ground)?.name} |`).join('\n');
  return `| ground | symbol in the source |\n|---|---|\n${grounds}\n\n| prop | symbol | stands on |\n|---|---|---|\n${props}`;
};

function readme(entries: MapEntry[], manifest: ExportManifest, notes: string[]): string {
  const rows = entries
    .slice()
    .sort((a, b) => (a.chapters[0] ?? 99) - (b.chapters[0] ?? 99) || a.key.localeCompare(b.key))
    .map((e) => {
      const mm = manifest.maps[e.key]!;
      const floors = Object.keys(mm.floor).map((c) => `${c}${Object.keys(mm.floor[c]!.tiles).length ? '' : ' (empty)'}`).join(', ') || '-';
      return `| \`${mm.file}\` | ${e.chapters.join(', ') || 'none'} | ${e.scenes.join(', ') || '-'} | ${mm.width} x ${mm.height} | ${e.kind} | ${mm.zone} | ${floors} |`;
    })
    .join('\n');
  return `# SUPERVILLAINED maps for Tiled

Every map of the game (the Green Zone, the story stages and the levels' errand stages) as a Tiled
isometric map, drawn with the game's own environment art. Edit them in Tiled (1.8 or later), zip the
whole folder again and send it back: the importer turns your edits into the game's maps.

Made from commit \`${manifest.commit.slice(0, 12)}\`.

## Open

Open \`supervillained.tiled-project\` in Tiled (File > Open File or Project), then the maps from the
Project panel. Or open any \`maps/level-N/<map>.tmj\` directly. Keep the folder layout as it is: the
maps find their tilesets by relative path.

## The layers (bottom to top)

- **ground**: what each tile is made of. Paint with the tiles of \`tilesets/<zone>/ground.tsj\`;
  every tile has a \`ground\` property (grass, path, tallGrass, water, forest, floor, stone, sand,
  snow, deep, wall, dock, carpet). Erase a tile for void (nothing, not walkable). The variant you
  pick does not matter: the game chooses the variant itself (and a path's edges from its
  neighbours), so the map shows exactly what the game will draw only after the import.
  Walkable: grass, path, tallGrass, water (shallow), floor, stone, sand, snow, dock, carpet. Not
  walkable: deep, forest, wall, void.
- **floor art (level N)**: the painted floor of that level (the floor designs). One layer per
  level that stages the map, only the first visible. Paint with \`tilesets/<zone>/floor.tsj\` of the
  zone named in the layer's \`environment\` property (another zone's floor art is refused on import).
  The game shows floor art only on grass, path, floor, stone, sand, snow, dock and carpet; on
  other ground it is left out. Each floor tile is named \`floorArt_<material>_<variant>_<edges>\`:
  paint the material and variant you want, and the import gives each tile the edges its neighbours
  call for (a border where the next tile is another material), when the zone has that tile. If you
  resize a map, its floor art is saved at the new size with it.
- **props**: trees, bushes, houses, tents, galleys, columns, stalls... from
  \`tilesets/<zone>/props.tsj\` (property \`prop\`). One prop per tile. Each prop stands on its own
  ground (a tree and a bush on grass, a galley on deep water, the rest on the map's base ground):
  the import writes that ground under it. Tiles with \`auto = true\` (wall blocks, forest trees) are
  what the game adds by itself along walls and forests: they are shown for the look and ignored on
  import (paint wall or forest ground instead).
- **markers**: \`S\` the start (exactly one), \`E\` the exit, \`0\`-\`9\` the places the scenes'
  scripts use (where people stand, where things happen). Move them freely; do not delete one or
  add a second of the same (the import refuses that). A marker stands on the map's base ground
  (the import puts it there), and should stay where the walker can reach it from \`S\` (the exit
  must: a walk that goes there could not end otherwise).
- **level N art (preview)**, on the maps a later level draws with other art (\`study\` and
  \`neighborhood\`, paler in level 8): a hidden group. Show it (and hide the layers above it) to
  see the map as that level shows it. Its ground and props are a locked copy, only for the look:
  edit the **ground** and **props** layers, whatever level you are looking at. Its floor-art layer
  is that level's real one: paint it there.

A crossed-out cell at the end of a tileset is not a tile: it only fills the tileset's last row.

Each map's custom properties (Map > Map Properties) say its levels, its scenes and its source file.

## What you can change

- Ground, props, markers and floor art: anything, except on the stages a script writes from its plan
  (${[...new Set(Object.values(GENERATED_STAGES))]
    .map((by) => `${Object.keys(GENERATED_STAGES).filter((k) => GENERATED_STAGES[k] === by).map((k) => `\`${k}\``).join(', ')} by ${by}`)
    .join('; ')}): the import refuses an edit of
  their ground, props or markers (change their plan instead), and their floor art lasts only until
  the script writes their floor designs again.
- The size (Map > Resize Map): allowed, but the scenes give some positions in tiles (an actor at
  "4 tiles right of marker 2", an errand's area): the import warns, and they get checked.
- New maps: a new \`.tmj\` in \`maps/new/\` (isometric, 32 x 16 tiles, same layers) is read and
  reported; it is added to the game by hand (a scene has to use it).
- The art: you can repaint the tileset PNGs (keep each tile in its cell; do not move, add or remove
  tiles in the existing tilesets). Repainted tiles are found and reported as art changes, to be
  delivered to the art banks by hand (\`ASSETS.md\`).

Do not rename the map files, the floor-art layers or the tilesets (the two art-bank folders aside,
below).

## Two art banks

\`tilesets/\` is the current bank (OPTIONS > ART: CURRENT). \`tilesets-vibrant/\` is the vibrant bank
(OPTIONS > ART: NEW), the one a new player sees, with the same tiles in the same order: a tile means
the same in both, and the floor art you paint is used by both. To see the maps in the vibrant
art: close Tiled, rename \`tilesets\` to \`tilesets-current\` and \`tilesets-vibrant\` to \`tilesets\`.
Rename them back before sending the folder (if you forget, the import still reads each tileset as
the bank it says it is).

## Send it back

Zip the whole folder (the maps, the tilesets and \`${MANIFEST_FILE}\`, which the importer needs) and
send the zip. Saving as \`.tmx\` (XML) instead of \`.tmj\` is fine too, with the same file name.

## The maps

| file | levels | scenes | size | kind | art zone | floor art (levels) |
|---|---|---|---|---|---|---|
${rows}

The Green Zone (level 1.0) has no floor-art layer: the game draws it without one.
${notes.length ? `\n## Notes\n\n${notes.map((n) => `- ${n}`).join('\n')}\n` : ''}
## The source legend (for reference)

The game keeps each map as rows of characters, one per tile; the import writes them for you.

${LEGEND_TABLE()}

Markers: \`S\` start, \`E\` exit, \`0\`-\`9\` named places.
`;
}

// ---------------------------------------------------------------- command line

export function writePackage(files: Map<string, Uint8Array>, dir: string, zipFile?: string): void {
  rmSync(dir, { recursive: true, force: true });
  for (const [name, data] of files) {
    const p = join(dir, name);
    mkdirSync(dirname(p), { recursive: true });
    writeFileSync(p, data);
  }
  if (zipFile) {
    const top = 'supervillained-maps';
    const list = [...files.keys()].sort().map((name) => ({ name: `${top}/${name}`, data: files.get(name)! }));
    mkdirSync(dirname(zipFile), { recursive: true });
    writeFileSync(zipFile, writeZip(list));
  }
}

export function main(args: string[]): void {
  const root = process.cwd();
  const opt = (name: string, fallback: string) => {
    const k = args.indexOf(name);
    return k >= 0 && args[k + 1] ? args[k + 1]! : fallback;
  };
  const dir = opt('--dir', 'tiled-export/supervillained-maps');
  const zip = opt('--zip', 'tiled-export/supervillained-maps.zip');
  const { files, manifest, notes } = buildExport(root);
  writePackage(files, dir, zip);
  const size = [...files.values()].reduce((s, f) => s + f.length, 0);
  console.log(`tiled export: ${Object.keys(manifest.maps).length} maps, ${manifest.tilesets.length} tilesets, ${files.size} files (${(size / 1e6).toFixed(1)} MB)`);
  console.log(`  folder ${dir}\n  zip    ${zip}`);
  for (const n of notes) console.log(`  note: ${n}`);
}
