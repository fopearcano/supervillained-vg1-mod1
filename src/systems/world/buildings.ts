/**
 * Buildings bigger than a tile (the big Constantinople: the Great Church, the columns, the
 * Hippodrome, the sea walls, the houses of many shapes). Pure: the catalogue, where a map places
 * them, the checks, and how one drawing is cut into depth-sorted columns.
 *
 * A building stands on a rectangle of '%' (Ground.Wall) tiles in the map's rows, so collision,
 * BFS, the autopilot, the apron, the masonry edges and the Tiled round trip see a wall and need
 * nothing new. What it looks like is one drawing (`building_<kind>`: the ch07 city atlas of the
 * art bank, or a placeholder), cut into 16 px columns: each column is its own entity sorted at its
 * front edge, so Zampanò walking round the building is drawn in front of it or behind it rightly
 * (entities/building.ts, World). Wall blocks are not drawn on a footprint.
 *
 * The drawing of a footprint a x b (a along gx, b along gy) is (a + b) * 16 px wide, anchored at
 * the footprint's front (bottom) vertex at the bottom of the image: anchorX = 16a, anchorY = h.
 */

export interface BuildingDef {
  /** Footprint along gx (columns) and gy (rows). */
  readonly a: number;
  readonly b: number;
  /** The placeholder's height above the ground (px), when the art bank has no drawing. */
  readonly height: number;
  /** A landmark of the city (drawn with the ink outline), not a house. */
  readonly landmark?: boolean;
}

const L = (a: number, b: number, height: number): BuildingDef => ({ a, b, height, landmark: true });
const H = (a: number, b: number, height: number): BuildingDef => ({ a, b, height });

/** Every building a map can place (the ch07 city atlas draws each, scripts/city_art.py). */
export const BUILDINGS = {
  hagiaSophia: L(6, 6, 210),
  hagiaEirene: L(4, 3, 130),
  boukoleon: L(7, 3, 120),
  palaceHall: L(4, 3, 95),
  octagon: L(3, 3, 115),
  pharos: L(2, 2, 170),
  chalke: L(3, 2, 95),
  justinianColumn: L(2, 2, 188),
  milion: L(2, 2, 90),
  senate: L(4, 2, 80),
  porphyryColumn: L(2, 2, 170),
  carvedColumn: L(2, 2, 165),
  basilica: L(5, 2, 90),
  quadrigaGate: L(3, 2, 120),
  standSeats: L(2, 4, 75),
  standArcade: L(2, 4, 75),
  standEnd: L(4, 2, 75),
  kathisma: L(2, 3, 105),
  obelisk: L(1, 1, 110),
  walledObelisk: L(1, 1, 120),
  serpentColumn: L(1, 1, 60),
  hercules: L(2, 2, 95),
  pedestal: L(2, 2, 35),
  tower: L(2, 2, 100),
  curtainI: L(2, 1, 58),
  curtainJ: L(1, 2, 58),
  mosque: L(3, 2, 75),
  niketasHouse: L(3, 2, 80),
  aqueduct: L(3, 1, 95),
  church: L(2, 2, 80),
  church2: L(2, 2, 80),
  church3: L(3, 3, 100),
  h11a: H(1, 1, 50),
  h11b: H(1, 1, 60),
  h11c: H(1, 1, 70),
  h11d: H(1, 1, 55),
  h11e: H(1, 1, 80),
  h11f: H(1, 1, 50),
  h11g: H(1, 1, 65),
  h11h: H(1, 1, 45),
  h21a: H(2, 1, 60),
  h21b: H(2, 1, 70),
  h21c: H(2, 1, 55),
  h21d: H(2, 1, 75),
  h21e: H(2, 1, 60),
  h21f: H(2, 1, 65),
  h21g: H(2, 1, 65),
  h12a: H(1, 2, 60),
  h12b: H(1, 2, 70),
  h12c: H(1, 2, 55),
  h12d: H(1, 2, 75),
  h12e: H(1, 2, 60),
  h12f: H(1, 2, 65),
  h12g: H(1, 2, 65),
  h22a: H(2, 2, 70),
  h22b: H(2, 2, 80),
  h22c: H(2, 2, 65),
  h22d: H(2, 2, 75),
  h22e: H(2, 2, 75),
  h22f: H(2, 2, 85),
  h31a: H(3, 1, 55),
  h31b: H(3, 1, 60),
  h31c: H(3, 1, 65),
  h31d: H(3, 1, 60),
  h13a: H(1, 3, 55),
  h13b: H(1, 3, 60),
  h13c: H(1, 3, 65),
  h13d: H(1, 3, 60),
  h32a: H(3, 2, 85),
  h32b: H(3, 2, 80),
  h32c: H(3, 2, 85),
  h32d: H(3, 2, 95),
  h32e: H(3, 2, 80),
  h23a: H(2, 3, 85),
  h23b: H(2, 3, 80),
  h23c: H(2, 3, 85),
  h23d: H(2, 3, 95),
  h23e: H(2, 3, 80),
  warehouse: H(3, 2, 65),
  warehouseJ: H(2, 3, 65),
  low11a: H(1, 1, 22),
  low11b: H(1, 1, 24),
  low11c: H(1, 1, 20),
  low11d: H(1, 1, 26),
  low11e: H(1, 1, 22),
  low11f: H(1, 1, 30),
  low11g: H(1, 1, 26),
  low21: H(2, 1, 22),
  low21b: H(2, 1, 24),
  low12: H(1, 2, 22),
  low12b: H(1, 2, 24),
  yard22: H(2, 2, 60),
  yard22b: H(2, 2, 60),
} as const satisfies Record<string, BuildingDef>;

export type BuildingKind = keyof typeof BUILDINGS;

export function isBuildingKind(kind: string): kind is BuildingKind {
  return Object.prototype.hasOwnProperty.call(BUILDINGS, kind);
}

/** The texture name of a building's whole drawing. */
export function buildingTexture(kind: BuildingKind): string {
  return `building_${kind}`;
}

/** Where a map puts a building: (i, j) is the footprint's back (top) corner tile. */
export interface BuildingPlacement {
  readonly kind: BuildingKind;
  readonly i: number;
  readonly j: number;
}

/** The drawing's size and anchor for a footprint and a height (the art contract). */
export function buildingFrame(def: BuildingDef, h: number): { w: number; h: number; anchorX: number; anchorY: number } {
  return { w: (def.a + def.b) * 16, h, anchorX: def.a * 16, anchorY: h };
}

/** Every tile a placement covers, row-major. */
export function footprintTiles(p: BuildingPlacement): { i: number; j: number }[] {
  const d = BUILDINGS[p.kind];
  const out: { i: number; j: number }[] = [];
  for (let j = p.j; j < p.j + d.b; j++) for (let i = p.i; i < p.i + d.a; i++) out.push({ i, j });
  return out;
}

/**
 * What is wrong with a map's buildings (empty when nothing): each one inside the map, on '%'
 * tiles only (rows[j][i]), and no two on the same tile.
 */
export function buildingProblems(rows: readonly string[], placements: readonly BuildingPlacement[]): string[] {
  const problems: string[] = [];
  const taken = new Map<string, number>();
  placements.forEach((p, n) => {
    if (!isBuildingKind(p.kind)) {
      problems.push(`#${n}: unknown building '${String(p.kind)}'`);
      return;
    }
    for (const t of footprintTiles(p)) {
      const ch = rows[t.j]?.[t.i];
      if (ch === undefined) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}): tile (${t.i}, ${t.j}) is outside the map`);
      else if (ch !== '%') problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}): tile (${t.i}, ${t.j}) is '${ch}', not '%'`);
      const key = `${t.i},${t.j}`;
      const other = taken.get(key);
      if (other !== undefined) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}) overlaps #${other} on (${t.i}, ${t.j})`);
      else taken.set(key, n);
    }
  });
  return problems;
}

/** One column of a building's drawing: an entity of its own. */
export interface BuildingPiece {
  /** The columns of the drawing it shows (px, in the drawing). */
  readonly x0: number;
  readonly x1: number;
  /** Where it is sorted (grid): its front edge, pulled back; its screen point is a whole px. */
  readonly gx: number;
  readonly gy: number;
  /** Its anchor in its own piece of the drawing (px), so it draws where the whole drawing would. */
  readonly anchorX: number;
  readonly anchorY: number;
}

/** Depth taken off a column's front edge (tiles of gx + gy): 6 px up on screen. */
export const BUILDING_BACKOFF = 0.75;

/**
 * Cuts the drawing (w x h, anchored at the front vertex) of a building whose back corner is tile
 * (i0, j0) into a + b columns of 16 px. Column k is sorted at the point of the footprint's front
 * edge under its middle (the +j face left of the front vertex, the +i face right of it), pulled
 * back by BUILDING_BACKOFF but never past the middle of the column, so the dog in front of a face
 * is drawn over it and the dog behind the building under it. The two end columns also take
 * whatever the drawing has beyond the side vertices.
 */
export function buildingPieces(i0: number, j0: number, def: BuildingDef, w: number, h: number): BuildingPiece[] {
  const { a, b } = def;
  const anchorX = 16 * a;
  const anchorY = h;
  if (w < 16 * (a + b)) throw new Error('building drawing narrower than its footprint');
  const fx = i0 + a;
  const fy = j0 + b;
  const n = a + b;
  const pieces: BuildingPiece[] = [];
  for (let k = 0; k < n; k++) {
    const dx0 = k === 0 ? -anchorX : 16 * (k - a);
    const dx1 = k === n - 1 ? w - anchorX : 16 * (k - a + 1);
    const c = 16 * (k - a) + 8; // the column's middle, px from the front vertex
    const front = c < 0 ? { x: fx + c / 16, y: fy } : { x: fx, y: fy - c / 16 };
    const t = (c + 16 * a) / 16; // px from the left vertex, in tiles
    const back = t < b ? { x: i0, y: fy - t } : { x: i0 + (t - b), y: j0 };
    const depth = front.x + front.y - (back.x + back.y);
    // A multiple of 1/16 of a tile along (-1, -1) keeps the sort point on whole screen px.
    const off = Math.floor((Math.min(BUILDING_BACKOFF, depth / 2) / 2) * 16) / 16;
    const gx = front.x - off;
    const gy = front.y - off;
    const sx = (gx - gy - (fx - fy)) * 16;
    const sy = (gx + gy - (fx + fy)) * 8;
    pieces.push({
      x0: anchorX + dx0,
      x1: anchorX + dx1,
      gx,
      gy,
      anchorX: anchorX + sx - (anchorX + dx0),
      anchorY: anchorY + sy,
    });
  }
  return pieces;
}
