import { screenToGrid } from '../../core/math/projection';
import type { Rect } from '../../core/math/depth';
import { Ground, isGroundWalkable } from './tiles';

/**
 * The apron: the ground drawn around a map, outside it, so the view never shows the empty space
 * beyond its edges (the rectangle of the screen around the diamond of the map). It is drawing only:
 * nothing outside the map is walkable, collides, holds pollution or a marker, and the camera keeps
 * the bounds it always had. Only the tiles a view needs are drawn (`MapRenderer.cover`).
 *
 * Its ground continues the map's own border: the tile of the map's edge nearest to it (the edge
 * tile in its row or column; the corner tile beyond a corner) when that one is solid (forest,
 * walls, deep water), the map's fill (`fill`) where the edge is open ground, so an open edge never
 * looks walkable past the map.
 */

/** What an apron needs of a map: its size and its ground (LevelData, GameMap). */
export interface ApronMap {
  readonly width: number;
  readonly height: number;
  readonly ground: ArrayLike<number>;
}

/** The ground drawn outside the map at (i, j) (inside the map: its own ground). */
export function apronGround(map: ApronMap, i: number, j: number, fill: Ground): Ground {
  const ci = Math.max(0, Math.min(map.width - 1, i));
  const cj = Math.max(0, Math.min(map.height - 1, j));
  const g = map.ground[cj * map.width + ci] as Ground;
  if (ci === i && cj === j) return g;
  return g === Ground.Void || isGroundWalkable(g) ? fill : g;
}

/** A decoration standing on an apron tile (a sprite of the manifest and its variant). */
export interface ApronDecor {
  key: 'forestTree' | 'wallBlock' | 'galley';
  variant: number;
}

/** How near (tiles) the map's walkable ground must be for the dense border (as `World.spawnForest`). */
export const APRON_NEAR = 2;

/** How far round a galley the apron must be deep water (tiles): open sea, not a canal run out of the map. */
export const APRON_OPEN_SEA = 3;

/** How far round a galley no other is drawn (tiles, either axis): closer, two hulls are drawn into each other. */
export const APRON_GALLEY_GAP = 3;

/**
 * The decoration on an apron tile, by the rules the map's own border follows (`World.spawnForest`,
 * `World.spawnWallBlocks`): forest trees, dense near the walkable ground and sparse beyond; wall
 * blocks only next to it; now and then a galley out on deep water, well away from the map and, given
 * the ground drawn round it (`groundAt`: the map's, then the apron's), on open sea only: deep water
 * all round it for APRON_OPEN_SEA tiles, never in a canal or a strait run out past the map's edge
 * (Venice's rii). `hash` is `hash2` (pure: the same tile always gets the same thing); `walkable`
 * the map's own test.
 */
export function apronDecor(
  ground: Ground,
  i: number,
  j: number,
  walkable: (i: number, j: number) => boolean,
  hash: (i: number, j: number, seed: number) => number,
  forest: boolean,
  groundAt?: (i: number, j: number) => Ground,
): ApronDecor | null {
  const nearWithin = (r: number): boolean => {
    for (let b = -r; b <= r; b++) for (let a = -r; a <= r; a++) if (walkable(i + a, j + b)) return true;
    return false;
  };
  switch (ground) {
    case Ground.Forest: {
      if (!forest) return null;
      const h = hash(i, j, 21);
      const near = nearWithin(APRON_NEAR);
      return (near && h < 0.42) || (!near && h < 0.05) ? { key: 'forestTree', variant: hash(i, j, 22) < 0.5 ? 0 : 1 } : null;
    }
    case Ground.Wall:
      return nearWithin(APRON_NEAR) ? { key: 'wallBlock', variant: Math.floor(hash(i, j, 5) * 2) } : null;
    case Ground.Deep: {
      // Clear of the map's edge by a galley's length, and few: a sail on the horizon.
      const h = hash(i, j, 23);
      if (h >= 0.008 || nearWithin(4)) return null;
      // One in a stretch of sea: of the tiles drawn within the gap, the one with the least hash.
      const g = APRON_GALLEY_GAP;
      for (let b = -g; b <= g; b++)
        for (let a = -g; a <= g; a++) {
          if (a === 0 && b === 0) continue;
          const o = hash(i + a, j + b, 23);
          if (o < h || (o === h && (b < 0 || (b === 0 && a < 0)))) return null;
        }
      if (groundAt) {
        const r = APRON_OPEN_SEA;
        for (let b = -r; b <= r; b++) for (let a = -r; a <= r; a++) if (groundAt(i + a, j + b) !== Ground.Deep) return null;
      }
      return { key: 'galley', variant: hash(i, j, 24) < 0.5 ? 0 : 1 };
    }
    default:
      return null;
  }
}

/** Inclusive range of grid tiles. */
export interface TileRange {
  i0: number;
  i1: number;
  j0: number;
  j1: number;
}

/**
 * The tiles whose diamonds can show in a screen rectangle (world px), with `pad` px more on every
 * side (and `below` px more under it, for the tall things standing on tiles under the view).
 */
export function tilesInRect(r: Rect, pad = 0, below = 0): TileRange {
  const x0 = r.x - pad;
  const x1 = r.x + r.w + pad;
  const y0 = r.y - pad;
  const y1 = r.y + r.h + pad + below;
  const corners = [screenToGrid(x0, y0), screenToGrid(x1, y0), screenToGrid(x0, y1), screenToGrid(x1, y1)];
  return {
    i0: Math.floor(Math.min(...corners.map((c) => c.x))) - 1,
    i1: Math.ceil(Math.max(...corners.map((c) => c.x))) + 1,
    j0: Math.floor(Math.min(...corners.map((c) => c.y))) - 1,
    j1: Math.ceil(Math.max(...corners.map((c) => c.y))) + 1,
  };
}
