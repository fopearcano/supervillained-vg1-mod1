/**
 * The game's maps as grids of cells, both ways: ASCII rows (the game's maps, godot/data/maps/<key>.json; the legend
 * of godot/data/tools.json, the TS's src/systems/world/tiles.ts) to cells of ground, prop and marker (Tiled's three
 * layers), and back. Also the renderer's own choices for the preview (which variant a tile or prop shows, the wall
 * blocks and forest trees it adds) and the checks an edited map must pass. The tables come from scripts/shared/
 * (phase 16: no tool imports src/). Pure: no files, no Tiled.
 */
import { Ground, LEGEND, PROP_INFO, PROP_SPRITE, TILE_VARIANTS, isGroundWalkable, type PropKind } from '../shared/tables';
import { hash2 } from '../shared/rng';
import { buildingProblems, type BuildingPlacement } from '../shared/buildings';

export type GroundId = (typeof Ground)[keyof typeof Ground];

/** Each ground's name in Tiled (the tiles' `ground` property) and the symbol that writes it alone. */
export const GROUNDS: readonly { id: GroundId; name: string; symbol: string }[] = [
  { id: Ground.Grass, name: 'grass', symbol: '.' },
  { id: Ground.Path, name: 'path', symbol: '=' },
  { id: Ground.TallGrass, name: 'tallGrass', symbol: ',' },
  { id: Ground.Water, name: 'water', symbol: 'W' },
  { id: Ground.Forest, name: 'forest', symbol: '#' },
  { id: Ground.Floor, name: 'floor', symbol: '_' },
  { id: Ground.Stone, name: 'stone', symbol: ':' },
  { id: Ground.Sand, name: 'sand', symbol: '-' },
  { id: Ground.Snow, name: 'snow', symbol: '*' },
  { id: Ground.Deep, name: 'deep', symbol: '~' },
  { id: Ground.Wall, name: 'wall', symbol: '%' },
  { id: Ground.Dock, name: 'dock', symbol: '^' },
  { id: Ground.Carpet, name: 'carpet', symbol: '+' },
];
const GROUND_BY_ID = new Map(GROUNDS.map((g) => [g.id as number, g]));
const GROUND_BY_NAME = new Map(GROUNDS.map((g) => [g.name, g]));

export function groundName(id: number): string {
  return id === Ground.Void ? 'void' : (GROUND_BY_ID.get(id)?.name ?? `ground ${id}`);
}

export function groundByName(name: string): GroundId | undefined {
  return GROUND_BY_NAME.get(name)?.id;
}

/** Each prop's symbol in the legend (and the ground it stands on: the map's base, or its own). */
export const PROPS: readonly { kind: PropKind; symbol: string; ground: GroundId | 'base' }[] = Object.entries(LEGEND)
  .filter(([, e]) => e.prop)
  .map(([symbol, e]) => ({ kind: e.prop!, symbol, ground: e.ground }));
const PROP_BY_KIND = new Map(PROPS.map((p) => [p.kind as string, p]));

export function propByKind(kind: string): (typeof PROPS)[number] | undefined {
  return PROP_BY_KIND.get(kind);
}

/** The start, the exit and the ten named markers the scripts read. */
export const MARKERS = ['S', 'E', '0', '1', '2', '3', '4', '5', '6', '7', '8', '9'] as const;
export type Marker = (typeof MARKERS)[number];

export function isMarker(s: string): s is Marker {
  return (MARKERS as readonly string[]).includes(s);
}

export interface Cell {
  ground: GroundId;
  prop?: PropKind;
  marker?: Marker;
}

/** A map as cells, row-major: index = j * width + i (j = row = gy, i = column = gx). */
export interface Grid {
  width: number;
  height: number;
  /** The legend symbol of the ground under props and markers. */
  base: string;
  cells: Cell[];
}

export function baseGround(base: string): GroundId {
  const e = LEGEND[base];
  if (!e || e.ground === 'base') throw new Error(`'${base}' is not a ground symbol`);
  return e.ground;
}

/** Reads ASCII rows as the game does (src/systems/world/level.ts, parseAsciiMap): short rows end in void. */
export function rowsToGrid(rows: readonly string[], base: string): Grid {
  const bg = baseGround(base);
  const width = Math.max(0, ...rows.map((r) => r.length));
  const height = rows.length;
  const cells: Cell[] = [];
  for (let j = 0; j < height; j++) {
    for (let i = 0; i < width; i++) {
      const ch = rows[j]![i] ?? ' ';
      if (ch >= '0' && ch <= '9') {
        cells.push({ ground: bg, marker: ch as Marker });
        continue;
      }
      const e = LEGEND[ch];
      if (!e) throw new Error(`unknown map symbol '${ch}' at row ${j}, column ${i}`);
      const cell: Cell = { ground: e.ground === 'base' ? bg : e.ground };
      if (e.prop) cell.prop = e.prop;
      if (e.marker) cell.marker = e.marker === 'start' ? 'S' : 'E';
      cells.push(cell);
    }
  }
  return { width, height, base, cells };
}

export interface Issue {
  level: 'error' | 'warning';
  message: string;
  i?: number;
  j?: number;
}

const at = (i: number, j: number) => `column ${i}, row ${j}`;

/**
 * Writes cells as ASCII rows. One symbol per tile holds a ground, or a prop on the ground it implies,
 * or a marker on the base ground: what the rows cannot say is fixed the game's way and reported
 * (a prop's or marker's ground wins over the ground layer; a marker wins over a prop).
 */
export function gridToRows(grid: Grid): { rows: string[]; issues: Issue[] } {
  const bg = baseGround(grid.base);
  const issues: Issue[] = [];
  const rows: string[] = [];
  for (let j = 0; j < grid.height; j++) {
    let row = '';
    for (let i = 0; i < grid.width; i++) {
      const c = grid.cells[j * grid.width + i]!;
      if (c.marker) {
        if (c.prop) issues.push({ level: 'error', i, j, message: `${at(i, j)}: marker ${c.marker} and a ${c.prop} on one tile; a tile holds one of them (the marker was kept)` });
        if (c.ground !== bg) issues.push({ level: 'warning', i, j, message: `${at(i, j)}: marker ${c.marker} stands on the map's base ground (${groundName(bg)}), not ${groundName(c.ground)}` });
        row += c.marker;
        continue;
      }
      if (c.prop) {
        const p = propByKind(c.prop)!;
        const g = p.ground === 'base' ? bg : p.ground;
        if (c.ground !== g) issues.push({ level: 'warning', i, j, message: `${at(i, j)}: a ${c.prop} stands on ${groundName(g)}${p.ground === 'base' ? " (the map's base ground)" : ''}, not ${groundName(c.ground)}` });
        row += p.symbol;
        continue;
      }
      row += c.ground === Ground.Void ? ' ' : GROUND_BY_ID.get(c.ground)!.symbol;
    }
    rows.push(row);
  }
  return { rows, issues };
}

/** Whether two maps mean the same to the game (the rows may differ in trailing void). */
export function sameGrid(a: Grid, b: Grid): boolean {
  if (a.width !== b.width || a.height !== b.height || baseGround(a.base) !== baseGround(b.base)) return false;
  return a.cells.every((c, k) => {
    const d = b.cells[k]!;
    return c.ground === d.ground && c.prop === d.prop && c.marker === d.marker;
  });
}

export function cellAt(grid: Grid, i: number, j: number): Cell | undefined {
  return i < 0 || j < 0 || i >= grid.width || j >= grid.height ? undefined : grid.cells[j * grid.width + i];
}

/** What the game lets a character stand on (src/systems/world/map.ts, isWalkable). */
export function isWalkable(grid: Grid, i: number, j: number): boolean {
  const c = cellAt(grid, i, j);
  if (!c || !isGroundWalkable(c.ground)) return false;
  return !(c.prop && PROP_INFO[c.prop].solid);
}

// ---------------------------------------------------------------- what the renderer shows

/** Tall grass's wind loop (src/core/stage/mapRenderer.ts, GRASS_WIND). */
const GRASS_WIND = [0, 1, 2, 1] as const;

/**
 * The ground frame the renderer shows at (i, j) at its first frame (src/core/stage/mapRenderer.ts,
 * makeTile and the animations of tall grass, water and deep water), or null for void.
 */
export function groundFrame(grid: Grid, i: number, j: number): string | null {
  const g = cellAt(grid, i, j)!.ground;
  const h = hash2(i, j, 1);
  const v3 = Math.floor(h * 3);
  switch (g) {
    case Ground.Void:
      return null;
    case Ground.Grass:
      return `grass_${h < 0.1 ? 3 : Math.floor(hash2(j, i, 2) * 3)}`;
    case Ground.TallGrass:
      // Animated: the first frame of its wind loop, phase by hash2(i, j, 72) (mapRenderer.ts, GRASS_WIND).
      return `tallGrass_${GRASS_WIND[Math.floor(hash2(i, j, 72) * 4)]}`;
    case Ground.Path: {
      const notPath = (a: number, b: number) => (cellAt(grid, a, b)?.ground ?? Ground.Void) !== Ground.Path;
      const mask = (notPath(i, j - 1) ? 1 : 0) | (notPath(i + 1, j) ? 2 : 0) | (notPath(i, j + 1) ? 4 : 0) | (notPath(i - 1, j) ? 8 : 0);
      return `path_${mask}_${Math.floor(h * TILE_VARIANTS.path)}`;
    }
    case Ground.Water:
      // Animated in two frames, phase by hash2(i, j, 73).
      return `water_${Math.floor(hash2(i, j, 73) * 2)}`;
    case Ground.Forest:
      return `forest_${Math.floor(h * TILE_VARIANTS.forest)}`;
    case Ground.Floor:
      return `floor_${v3}`;
    case Ground.Stone:
      return `stone_${v3}`;
    case Ground.Sand:
      return `sand_${v3}`;
    case Ground.Snow:
      return `snow_${v3}`;
    case Ground.Deep:
      // Animated in two frames, phase by hash2(i, j, 74).
      return `deep_${Math.floor(hash2(i, j, 74) * 2)}`;
    case Ground.Dock:
      return `dock_${v3}`;
    case Ground.Carpet:
      return `carpet_${v3}`;
    case Ground.Wall:
      return 'wallBase_0';
    default:
      return null;
  }
}

/** The frame of a map prop at (i, j) (src/core/stage/world.ts: the variant by hash2(i, j, 3)). */
export function propFrame(kind: PropKind, i: number, j: number): string {
  const s = PROP_SPRITE[kind];
  return `${s.key}_${Math.floor(hash2(i, j, 3) * s.variants)}`;
}

function nearWalkable(grid: Grid, i: number, j: number): boolean {
  for (let b = -2; b <= 2; b++) for (let a = -2; a <= 2; a++) if (isWalkable(grid, i + a, j + b)) return true;
  return false;
}

/**
 * What the world adds from the map by itself (src/core/stage/world.ts): a wall block on each wall
 * tile near walkable ground, and forest trees on forest tiles (most near the way, a few deeper).
 * Tile index -> frame.
 */
export function autoDecor(grid: Grid): Map<number, string> {
  const out = new Map<number, string>();
  for (let j = 0; j < grid.height; j++) {
    for (let i = 0; i < grid.width; i++) {
      const g = grid.cells[j * grid.width + i]!.ground;
      if (g === Ground.Wall) {
        if (nearWalkable(grid, i, j)) out.set(j * grid.width + i, `wallBlock_${Math.floor(hash2(i, j, 5) * 2)}`);
      } else if (g === Ground.Forest) {
        const near = nearWalkable(grid, i, j);
        const h = hash2(i, j, 21);
        if ((near && h < 0.42) || (!near && h < 0.05)) out.set(j * grid.width + i, `forestTree_${hash2(i, j, 22) < 0.5 ? 0 : 1}`);
      }
    }
  }
  return out;
}

/** The grounds a floor design may dress (src/core/assets/environment.ts, floorFrameForGround). */
export const FLOOR_GROUNDS: ReadonlySet<number> = new Set([Ground.Grass, Ground.Path, Ground.Floor, Ground.Stone, Ground.Sand, Ground.Snow, Ground.Dock, Ground.Carpet]);

// ---------------------------------------------------------------- checks

export function markerCells(grid: Grid): Map<Marker, { i: number; j: number }[]> {
  const out = new Map<Marker, { i: number; j: number }[]>();
  grid.cells.forEach((c, k) => {
    if (!c.marker) return;
    const list = out.get(c.marker) ?? [];
    list.push({ i: k % grid.width, j: Math.floor(k / grid.width) });
    out.set(c.marker, list);
  });
  return out;
}

/** Tiles reachable on foot from (i, j), by the four sides (a conservative check). */
export function reachable(grid: Grid, i: number, j: number): Uint8Array {
  const seen = new Uint8Array(grid.width * grid.height);
  if (!isWalkable(grid, i, j)) return seen;
  const queue = [j * grid.width + i];
  seen[queue[0]!] = 1;
  while (queue.length) {
    const k = queue.pop()!;
    const x = k % grid.width;
    const y = (k - x) / grid.width;
    for (const [a, b] of [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]] as const) {
      if (!isWalkable(grid, a, b)) continue;
      const n = b * grid.width + a;
      if (seen[n]) continue;
      seen[n] = 1;
      queue.push(n);
    }
  }
  return seen;
}

/**
 * The stages a script writes from a plan on the real place (rows, buildings, places, both banks'
 * floor designs), never by hand or in Tiled: the next run of the script would undo an edit made
 * here. An edit of their rows is refused, naming where to change them instead.
 */
export const GENERATED_STAGES: Readonly<Record<string, string>> = {
  city: 'scripts/city/ (plan.py, write.py, floor.mjs; docs/CITY.md)',
  venice: 'scripts/venice/ (plan.py, write.py; docs/VENICE.md)',
  stMarks: 'scripts/venice/ (plan.py, write.py; docs/VENICE.md)',
  lido: 'scripts/venice/ (plan.py, write.py; docs/VENICE.md)',
};

/**
 * Checks an edited map against the one it replaces: one start; the exit where the old map had one;
 * every marker the old map had (the scripts read them); no new duplicates; every marker the start
 * could reach before still reachable; a change of size (fixed positions in the scripts and the
 * errands' areas are in tiles); and, for a map with buildings bigger than a tile (`buildings`: the
 * big Constantinople, Venice, the Lido, Saint Mark's), every building still on its own footprint of
 * '%' (a ship's of '~'): the buildings are not in the Tiled package, so a footprint edited there
 * would leave a building on the street or a wall nothing draws; and a stage a script writes
 * (`generatedBy`, GENERATED_STAGES) not edited at all.
 */
export function checkGrid(
  next: Grid,
  old: Grid | undefined,
  opts: { requireExit?: boolean; buildings?: readonly BuildingPlacement[]; generatedBy?: string } = {},
): Issue[] {
  const issues: Issue[] = [];
  if (opts.generatedBy) {
    issues.push({
      level: 'error',
      message: `this stage's rows are written by ${opts.generatedBy} from its plan, not edited in Tiled (the script's next run would undo the edit): change the plan there`,
    });
  }
  if (opts.buildings?.length) {
    for (const problem of buildingProblems(gridToRows(next).rows, opts.buildings)) {
      issues.push({
        level: 'error',
        message: `building ${problem}: the map's buildings stand on its footprints (godot/data/maps/, not in Tiled); keep each footprint as it was, or move the building in its plan`,
      });
    }
  }
  const now = markerCells(next);
  const was = old ? markerCells(old) : new Map<Marker, { i: number; j: number }[]>();
  const starts = now.get('S') ?? [];
  if (starts.length !== 1) issues.push({ level: 'error', message: starts.length ? `${starts.length} starts (S); a map has exactly one` : 'no start (S)' });
  const exits = now.get('E') ?? [];
  if ((opts.requireExit || was.has('E')) && exits.length === 0) issues.push({ level: 'error', message: 'no exit (E); this map needs one' });
  for (const [m, list] of now) {
    if (m === 'S') continue;
    if (list.length > 1 && (was.get(m)?.length ?? 0) < list.length) {
      issues.push({ level: 'error', message: `marker ${m} appears ${list.length} times (${list.map((p) => at(p.i, p.j)).join('; ')}); the game reads only the last one` });
    }
  }
  if (old) {
    const lost = [...was.keys()].filter((m) => m !== 'S' && !now.has(m));
    if (lost.length) issues.push({ level: 'error', message: `marker${lost.length > 1 ? 's' : ''} ${lost.join(' ')} removed; the scripts read every marker the map had` });
    if (old.width !== next.width || old.height !== next.height) {
      issues.push({ level: 'warning', message: `size changed from ${old.width} x ${old.height} to ${next.width} x ${next.height}: positions the scripts give in tiles (offsets from markers, errand areas) must be checked` });
    }
    const s0 = (was.get('S') ?? [])[0];
    const s1 = starts[0];
    if (s0 && s1) {
      const before = reachable(old, s0.i, s0.j);
      const after = reachable(next, s1.i, s1.j);
      for (const [m, list] of now) {
        if (m === 'S') continue;
        const o = was.get(m)?.at(-1);
        const p = list.at(-1)!;
        if (o && before[o.j * old.width + o.i] && !after[p.j * next.width + p.i]) {
          // The exit is a walk's goal (the Green Zone's, 8.x reach: 'E'): cut off, the walk cannot end.
          issues.push({
            level: m === 'E' ? 'error' : 'warning',
            i: p.i,
            j: p.j,
            message: `marker ${m} (${at(p.i, p.j)}) can no longer be reached on foot from the start${m === 'E' ? ': the walks that go to the exit could not be finished' : ''}`,
          });
        }
      }
    }
  }
  return issues;
}

/** The rows of a map as the source writes them: every row as long as the widest. */
export function padRows(rows: readonly string[]): string[] {
  const width = Math.max(0, ...rows.map((r) => r.length));
  return rows.map((r) => r.padEnd(width, ' '));
}
