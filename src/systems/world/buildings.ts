/**
 * Buildings bigger than a tile (the big Constantinople: the Great Church, the columns, the
 * Hippodrome, the sea walls, the houses of many shapes; Venice and the Lido of 1202: San Marco, the
 * palace, the campi's churches, the houses, the moored fleet, the camp's pavilions and the inside of
 * Saint Mark's). Pure: the catalogue, where a map places them, the checks, and how one drawing is
 * cut into depth-sorted columns.
 *
 * A building stands on a rectangle of '%' (Ground.Wall) tiles in the map's rows, so collision,
 * BFS, the autopilot, the apron, the masonry edges and the Tiled round trip see a wall and need
 * nothing new; a ship or a boat (`water`) stands on '~' (Ground.Deep) tiles instead, the water it
 * floats on, which nothing walks on either. What it looks like is one drawing (`building_<kind>`:
 * its zone's delivered drawing in the art bank, or, until one is delivered, a plain block labelled
 * with its kind, core/assets/placeholders/buildingArt.ts), cut into 16 px columns: each column is
 * its own entity sorted at its front edge, so Zampanò walking round the building is drawn in front
 * of it or behind it rightly (entities/building.ts, World). Wall blocks are not drawn on a
 * footprint.
 *
 * The drawing of a footprint a x b (a along gx, b along gy) is (a + b) * 16 px wide, anchored at
 * the footprint's front (bottom) vertex at the bottom of the image: anchorX = 16a, anchorY = h; a
 * building `height` px tall stands in a frame h = height + 8 (a + b) (the footprint's diamond under
 * it).
 *
 * Each kind belongs to one environment zone (`zone`, the art bank's zone whose `buildings`
 * supplement draws it, core/assets/environment.ts): a stage places only its own zone's kinds
 * (`buildingProblems`), and each zone's drawings are packed on a page of their own.
 */

export interface BuildingDef {
  /** Footprint along gx (columns) and gy (rows). */
  readonly a: number;
  readonly b: number;
  /**
   * How tall it stands above its footprint (px): the labelled block is drawn to it (a frame
   * height + 8 (a + b) tall), and scripts/city/plan.py and scripts/venice/ read it for the houses
   * (their packers' tall and low rules, the houses under a landmark's eaves). For the city: the
   * heights of the removed code-drawn drawings (their frame's height less the footprint's diamond,
   * DECISIONS.md "Art from ChatGPT, maps by Claude"), so each block's frame is the size its
   * drawing's was. For Venice: the brief's wall + roof (docs/VENICE.md), the frame the drawing is
   * asked in (a delivered drawing should stand as tall).
   */
  readonly height: number;
  /** A landmark (its block in the landmarks' warm tint), not a house (the cool one). */
  readonly landmark?: boolean;
  /** The environment zone whose buildings supplement draws it (`ch07_constantinople`, `ch03_venice`). */
  readonly zone: string;
  /** A ship or a boat: its footprint is water ('~'), not wall ('%'). */
  readonly water?: boolean;
}

/** The big Constantinople's zone. */
export const CITY_ZONE = 'ch07_constantinople';
/** Venice's and the Lido's zone (level 3; 4.1's quays share it). */
export const VENICE_ZONE = 'ch03_venice';

const L = (a: number, b: number, height: number): BuildingDef => ({ a, b, height, landmark: true, zone: CITY_ZONE });
const H = (a: number, b: number, height: number): BuildingDef => ({ a, b, height, zone: CITY_ZONE });

/** The big Constantinople's kinds (none is drawn yet: each shows as its labelled block). */
export const CITY_KINDS = {
  hagiaSophia: L(6, 6, 155),
  hagiaEirene: L(4, 3, 126),
  boukoleon: L(7, 3, 118),
  palaceHall: L(4, 3, 44),
  octagon: L(3, 3, 113),
  pharos: L(2, 2, 163),
  chalke: L(3, 2, 93),
  justinianColumn: L(2, 2, 182),
  milion: L(2, 2, 88),
  senate: L(4, 2, 77),
  porphyryColumn: L(2, 2, 168),
  carvedColumn: L(2, 2, 168),
  basilica: L(5, 2, 89),
  quadrigaGate: L(3, 2, 117),
  standSeats: L(2, 4, 76),
  standArcade: L(2, 4, 76),
  standEnd: L(4, 2, 76),
  kathisma: L(2, 3, 103),
  obelisk: L(1, 1, 111),
  walledObelisk: L(1, 1, 121),
  serpentColumn: L(1, 1, 57),
  hercules: L(2, 2, 97),
  pedestal: L(2, 2, 34),
  tower: L(2, 2, 99),
  curtainI: L(2, 1, 58),
  curtainJ: L(1, 2, 58),
  mosque: L(3, 2, 72),
  niketasHouse: L(3, 2, 79),
  aqueduct: L(3, 1, 95),
  church: L(2, 2, 77),
  church2: L(2, 2, 77),
  church3: L(3, 3, 99),
  h11a: H(1, 1, 45),
  h11b: H(1, 1, 63),
  h11c: H(1, 1, 80),
  h11d: H(1, 1, 44),
  h11e: H(1, 1, 66),
  h11f: H(1, 1, 63),
  h11g: H(1, 1, 45),
  h11h: H(1, 1, 61),
  h21a: H(2, 1, 45),
  h21b: H(2, 1, 63),
  h21c: H(2, 1, 44),
  h21d: H(2, 1, 70),
  h21e: H(2, 1, 45),
  h21f: H(2, 1, 63),
  h21g: H(2, 1, 45),
  h12a: H(1, 2, 45),
  h12b: H(1, 2, 63),
  h12c: H(1, 2, 44),
  h12d: H(1, 2, 65),
  h12e: H(1, 2, 45),
  h12f: H(1, 2, 63),
  h12g: H(1, 2, 46),
  h22a: H(2, 2, 47),
  h22b: H(2, 2, 70),
  h22c: H(2, 2, 70),
  h22d: H(2, 2, 88),
  h22e: H(2, 2, 48),
  h22f: H(2, 2, 89),
  h31a: H(3, 1, 45),
  h31b: H(3, 1, 44),
  h31c: H(3, 1, 65),
  h31d: H(3, 1, 38),
  h13a: H(1, 3, 45),
  h13b: H(1, 3, 44),
  h13c: H(1, 3, 66),
  h13d: H(1, 3, 38),
  h32a: H(3, 2, 87),
  h32b: H(3, 2, 70),
  h32c: H(3, 2, 79),
  h32d: H(3, 2, 98),
  h32e: H(3, 2, 45),
  h23a: H(2, 3, 86),
  h23b: H(2, 3, 69),
  h23c: H(2, 3, 62),
  h23d: H(2, 3, 84),
  h23e: H(2, 3, 61),
  warehouse: H(3, 2, 61),
  warehouseJ: H(2, 3, 61),
  low11a: H(1, 1, 21),
  low11b: H(1, 1, 23),
  low11c: H(1, 1, 19),
  low11d: H(1, 1, 23),
  low11e: H(1, 1, 17),
  low11f: H(1, 1, 26),
  low11g: H(1, 1, 21),
  low21: H(2, 1, 22),
  low21b: H(2, 1, 21),
  low12: H(1, 2, 22),
  low12b: H(1, 2, 26),
  yard22: H(2, 2, 58),
  yard22b: H(2, 2, 58),
} as const satisfies Record<string, BuildingDef>;

/** A Venetian landmark, house, ship or boat (its height the brief's wall + roof, px). */
const VL = (a: number, b: number, height: number): BuildingDef => ({ a, b, height, landmark: true, zone: VENICE_ZONE });
const VH = (a: number, b: number, height: number): BuildingDef => ({ a, b, height, zone: VENICE_ZONE });
const W = (a: number, b: number, height: number): BuildingDef => ({ a, b, height, landmark: true, zone: VENICE_ZONE, water: true });

/**
 * Venice and the Lido in 1202 (level 3: the `venice`, `stMarks` and `lido` stages,
 * content/maps/venicePlan.ts; docs/VENICE.md): the landmarks, the houses (`vh*` two storeys, `vl*`
 * low: yard walls, sheds and boat-houses where a street lies behind them on screen), the ships and
 * boats on the water (`...I` with their long axis along i, `...J` along j; the `...Dressed` ships
 * are the fleet of the departure, 4.1), the camp on the Lido and the inside of Saint Mark's (`sm*`).
 * None is drawn yet: each shows as its labelled block until the brief's drawings are delivered.
 */
export const VENICE_KINDS = {
  arsenaleGate: VL(4, 4, 64),
  arsenaleShed: VL(4, 4, 36),
  bragora: VL(3, 3, 48),
  ospizioOrseolo: VL(5, 3, 24),
  palazzoDucale: VL(6, 6, 72),
  procuratia: VL(4, 4, 48),
  procuratiaEnd: VL(4, 4, 48),
  sanGeminiano: VL(4, 3, 40),
  sanMarco: VL(6, 6, 88),
  sanMarcoCampanile: VL(2, 2, 200),
  sanMarcoCanonica: VL(6, 3, 48),
  sanNicolo: VL(3, 5, 60),
  sanNicoloCampanile: VL(2, 2, 120),
  sanNicoloMonastery: VL(4, 4, 38),
  sanZaccaria: VL(3, 4, 64),
  vHullOnStocks: VL(4, 2, 36),
  vh2x2b: VH(2, 2, 48),
  vh2x3b: VH(2, 3, 48),
  vh2x4a: VH(2, 4, 48),
  vh2x4b: VH(2, 4, 48),
  vh2x4c: VH(2, 4, 48),
  vh3x3a: VH(3, 3, 56),
  vh3x3b: VH(3, 3, 56),
  vh4x2a: VH(4, 2, 48),
  vh4x2b: VH(4, 2, 48),
  vh4x2c: VH(4, 2, 48),
  vl1x1a: VH(1, 1, 14),
  vl1x1b: VH(1, 1, 22),
  vl1x2a: VH(1, 2, 14),
  vl1x2b: VH(1, 2, 22),
  vl2x1a: VH(2, 1, 14),
  vl2x1b: VH(2, 1, 22),
  vl2x2a: VH(2, 2, 22),
  vl2x2b: VH(2, 2, 14),
  vl2x3a: VH(2, 3, 22),
  vl3x2a: VH(3, 2, 22),
  vl3x2b: VH(3, 2, 22),
  vl3x3a: VH(3, 3, 22),
  vDogeGalleyJ: W(1, 6, 60),
  vGalleyI: W(6, 1, 56),
  vGalleyIDressed: W(6, 1, 56),
  vGalleyJ: W(1, 6, 56),
  vGalleyJDressed: W(1, 6, 56),
  vRoundShipI: W(5, 2, 92),
  vRoundShipIDressed: W(5, 2, 92),
  vRoundShipJ: W(2, 5, 92),
  vRoundShipJDressed: W(2, 5, 92),
  vTransportI: W(4, 2, 80),
  vTransportIDressed: W(4, 2, 80),
  vTransportJ: W(2, 4, 80),
  vTransportJDressed: W(2, 4, 80),
  vBargeI: W(3, 1, 14),
  vBargeJ: W(1, 3, 14),
  vBannerBlue: VL(1, 1, 64),
  vBannerGreen: VL(1, 1, 64),
  vBannerRed: VL(1, 1, 64),
  vCouncilAwning: VL(3, 2, 26),
  vLandingShed: VL(3, 2, 26),
  vMarketBooth: VL(3, 2, 26),
  vPavilionA: VL(2, 2, 44),
  vPavilionB: VL(2, 2, 40),
  smAmbo: VL(2, 2, 40),
  smApse: VL(6, 3, 104),
  smCiborium: VL(2, 2, 64),
  smCutS: VL(2, 4, 16),
  smCutW: VL(4, 2, 16),
  smCutW3: VL(3, 2, 16),
  smPier: VL(1, 1, 72),
  smPierCut: VL(1, 1, 16),
  smScreen: VL(4, 1, 16),
  smWallE: VL(4, 2, 112),
  smWallN: VL(2, 4, 112),
} as const satisfies Record<string, BuildingDef>;

/** Every building a map can place, every zone's (a key is unique across zones: tests/venicePlan.test.ts). */
export const BUILDINGS = { ...CITY_KINDS, ...VENICE_KINDS } as const satisfies Record<string, BuildingDef>;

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

/** The frame of a building as tall as the catalogue says (its labelled block's). */
export function blockFrame(def: BuildingDef): { w: number; h: number; anchorX: number; anchorY: number } {
  return buildingFrame(def, def.height + 8 * (def.a + def.b));
}

/** Every tile a placement covers, row-major. */
export function footprintTiles(p: BuildingPlacement): { i: number; j: number }[] {
  const d = BUILDINGS[p.kind];
  const out: { i: number; j: number }[] = [];
  for (let j = p.j; j < p.j + d.b; j++) for (let i = p.i; i < p.i + d.a; i++) out.push({ i, j });
  return out;
}

/**
 * What is wrong with a map's buildings (empty when nothing): each one inside the map, on '%' tiles
 * only (rows[j][i]), a ship or a boat (`water`) on '~' tiles only, no two on the same tile, and,
 * given the stage's environment zone, every kind of that zone (a zone's bank draws only its own).
 */
export function buildingProblems(rows: readonly string[], placements: readonly BuildingPlacement[], zone?: string): string[] {
  const problems: string[] = [];
  const taken = new Map<string, number>();
  placements.forEach((p, n) => {
    if (!isBuildingKind(p.kind)) {
      problems.push(`#${n}: unknown building '${String(p.kind)}'`);
      return;
    }
    const d: BuildingDef = BUILDINGS[p.kind];
    if (zone !== undefined && d.zone !== zone) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}): a ${d.zone} building on a ${zone} stage`);
    const ground = d.water ? '~' : '%';
    for (const t of footprintTiles(p)) {
      const ch = rows[t.j]?.[t.i];
      if (ch === undefined) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}): tile (${t.i}, ${t.j}) is outside the map`);
      else if (ch !== ground) problems.push(`#${n} ${p.kind} at (${p.i}, ${p.j}): tile (${t.i}, ${t.j}) is '${ch}', not '${ground}'`);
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
