import type { GameMap } from '../../systems/world/map';
import { Ground, type Ground as GroundType } from '../../systems/world/tiles';
import { TH, TW } from '../math/projection';
import { hash2 } from '../util/rng';

/**
 * Common floor frames already supplied by each Color Ink atlas. Stages without placed floor
 * designs still use chapter materials, with stable variation across returns and art-bank switches.
 */
const STONE: Readonly<Record<string, string>> = {
  ch01_greenzone: 'cobble',
  ch01_study: 'marble',
  ch02_darkwood: 'cobble',
  ch02_jerusalem: 'flagstone',
  ch02_road: 'flagstone',
  ch03_venice: 'flagstone',
  ch05_zara: 'brick',
  ch06_island: 'flagstone',
  ch07_constantinople: 'flagstone',
  ch07_palace: 'marble',
  ch08_shattered: 'marble',
  ch08_study: 'marble',
  ch08_greenzone: 'cobble',
};

const ADJACENT = [[0, -1], [1, 0], [0, 1], [-1, 0]] as const;

/**
 * The ground drawn at a tile: the map's own by default; the map renderer passes one that also
 * reads the apron beyond the map's edge (systems/world/apron.ts), so its edges and materials
 * carry on past it.
 */
export type GroundLookup = (x: number, y: number) => GroundType;

/** Dry ground keeps its material. Unauthored path rims keep the native connecting edge tiles. */
export function materialFloorFrame(
  map: GameMap,
  x: number,
  y: number,
  zone: string | undefined,
  groundAt: GroundLookup = (a, b) => map.groundAt(a, b),
): string | undefined {
  if (!zone) return undefined;
  const ground = groundAt(x, y);
  let material: string;
  switch (ground) {
    case Ground.Grass:
      // Keep native wildflowers while giving the lawn distinct seed and clover patches.
      if (hash2(Math.floor(x / 4), Math.floor(y / 4), 646) > 0.6 || hash2(x, y, 1) < 0.1) return undefined;
      material = 'meadow';
      break;
    case Ground.Path:
      if (!ADJACENT.every(([dx, dy]) => groundAt(x + dx, y + dy) === Ground.Path)) return undefined;
      material = zone === 'ch08_shattered' ? 'marble' : zone === 'ch02_road' || zone === 'ch02_darkwood' ? 'earth' : 'gravel';
      break;
    case Ground.Floor:
      material = zone === 'ch04_sea' ? 'deck' : 'planks';
      break;
    case Ground.Stone:
      material = STONE[zone] ?? 'cobble';
      break;
    case Ground.Sand:
      material = 'sand';
      break;
    case Ground.Snow:
      material = 'snow';
      break;
    case Ground.Dock:
      material = 'quay';
      break;
    case Ground.Carpet:
      material = 'rug';
      break;
    default:
      return undefined;
  }
  const variant = Math.floor(hash2(x, y, 649) * 4);
  return `floorArt_${material}_${variant}_0`;
}

const EDGES = ['shore', 'quay', 'masonry', 'verge'] as const;
type EdgeKind = (typeof EDGES)[number];
const edgeName = (kind: EdgeKind, mask: number): string => `terrainEdge_${kind}_${mask}`;
const wet = (ground: GroundType): boolean => ground === Ground.Water || ground === Ground.Deep;
const ACCENTS: Readonly<Record<string, GroundType>> = {
  ch01_greenzone: Ground.Grass,
  ch01_study: Ground.Floor,
  ch02_darkwood: Ground.Grass,
  ch02_jerusalem: Ground.Sand,
  ch02_road: Ground.Path,
  ch03_venice: Ground.Stone,
  ch04_sea: Ground.Floor,
  ch05_zara: Ground.Stone,
  ch06_island: Ground.Sand,
  ch06_winter: Ground.Snow,
  ch07_constantinople: Ground.Stone,
  ch07_palace: Ground.Stone,
  ch08_shattered: Ground.Path,
  ch08_study: Ground.Floor,
  ch08_greenzone: Ground.Grass,
};
const accentName = (variant: number): string => `terrainAccent_${variant}`;
export const TERRAIN_BACKDROP = 'terrainBackdrop';

interface TerrainFrame {
  x: number;
  y: number;
  w: number;
  h: number;
  anchorX: number;
  anchorY: number;
}

/** Source geometry for scripts/paint_terrain_art.py. Backdrops share the edge atlas's final column. */
export const terrainArtworkFrames = Object.fromEntries<TerrainFrame>([
  ...[...EDGES.flatMap((kind) => Array.from({ length: 15 }, (_, i) => edgeName(kind, i + 1))),
    ...Array.from({ length: 4 }, (_, i) => accentName(i))]
    .map((name, i) => [name, {
      x: 2 + i % 8 * (TW + 2), y: 2 + Math.floor(i / 8) * (TH + 2),
      w: TW, h: TH, anchorX: TW / 2, anchorY: 0,
    }] as const),
  [TERRAIN_BACKDROP, { x: 276, y: 2, w: 128, h: 128, anchorX: 0, anchorY: 0 }],
]);

export function terrainEdgeFrames(map: GameMap, x: number, y: number, groundAt: GroundLookup = (a, b) => map.groundAt(a, b)): string[] {
  const tile = groundAt(x, y);
  if (tile === Ground.Void || tile === Ground.Wall || tile === Ground.Forest || tile === Ground.TallGrass) return [];
  let shore = 0;
  let quay = 0;
  let masonry = 0;
  let verge = 0;
  ADJACENT.forEach(([dx, dy], i) => {
    const neighbor = groundAt(x + dx, y + dy);
    if (wet(tile)) {
      if (wet(neighbor) || neighbor === Ground.Void) return;
      if (neighbor === Ground.Dock || neighbor === Ground.Stone || neighbor === Ground.Floor || neighbor === Ground.Wall) quay |= 1 << i;
      else shore |= 1 << i;
    } else if (neighbor === Ground.Wall) {
      masonry |= 1 << i;
    } else if (neighbor === Ground.Forest && (tile === Ground.Path || tile === Ground.Grass || tile === Ground.Snow)) {
      verge |= 1 << i;
    }
  });
  const result: string[] = [];
  if (shore) result.push(edgeName('shore', shore));
  if (quay) result.push(edgeName('quay', quay));
  if (masonry) result.push(edgeName('masonry', masonry));
  if (verge) result.push(edgeName('verge', verge));
  return result;
}

/** Small regional details on compatible ground, with stable placement across visits. */
export function terrainSurfaceFrame(
  map: GameMap,
  x: number,
  y: number,
  zone: string | undefined,
  groundAt: GroundLookup = (a, b) => map.groundAt(a, b),
): string | undefined {
  if (!zone || map.propAt(x, y) || groundAt(x, y) !== ACCENTS[zone] || hash2(x, y, 812) >= 0.21) return undefined;
  return accentName(Math.floor(hash2(x, y, 813) * 4));
}
