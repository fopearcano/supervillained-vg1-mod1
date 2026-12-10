/**
 * The dog's foraging on the story's stages (pure, tested): how many treats a stage gets and its
 * seed, where a piece of the knight's kit hides, which treat a bully goes for. The walk's glue is
 * story/walk/forage.ts; the treats are laid by the Green Zone's own placement
 * (systems/greenZone/placement.ts), the digestion is systems/player/needs.ts.
 */
import { STORY, TREAT } from '../../config';
import { Rng } from '../../core/util/rng';
import { clearWay } from '../combat/cutOff';
import type { GameMap } from '../world/map';
import { Ground } from '../world/tiles';

export interface Point {
  x: number;
  y: number;
}

/** A stage's seed, from the scene and the stage (FNV-1a): the same scene and stage, the same treats. */
export function forageSeed(scene: string, stage: string): number {
  let h = 0x811c9dc5;
  for (const ch of `${scene}|${stage}`) {
    h ^= ch.charCodeAt(0);
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h;
}

/** Treats a stage gets when he can reach `tiles` of it: the Green Zone's density, at most STORY.FORAGE.MAX. */
export function treatCount(tiles: number): number {
  return Math.max(0, Math.min(STORY.FORAGE.MAX, Math.round(tiles * STORY.FORAGE.DENSITY)));
}

/** Tiles reachable (walking, 4-connected) from tile (i, j). */
export function reachableTiles(map: GameMap, i: number, j: number): number {
  const reach = map.bfs(i, j);
  let n = 0;
  for (let k = 0; k < reach.length; k++) if (reach[k]! >= 0) n++;
  return n;
}

/** A tile a thing can lie on: walkable dry ground without a prop, clear of anything solid. */
function freeTile(map: GameMap, i: number, j: number): boolean {
  return map.isWalkable(i, j) && map.groundAt(i, j) !== Ground.Water && !map.propAt(i, j) && !map.circleBlocked(i + 0.5, j + 0.5, TREAT.CLEARANCE);
}

/** Cover round a tile: how many of its 8 neighbours are a wall, the map's edge or a thing standing there. */
export function coverAt(map: GameMap, i: number, j: number): number {
  let n = 0;
  for (let dj = -1; dj <= 1; dj++) {
    for (let di = -1; di <= 1; di++) {
      if (!di && !dj) continue;
      const a = i + di;
      const b = j + dj;
      if (!map.inBounds(a, b) || map.isBlockedTile(a, b) || map.propAt(a, b)) n++;
    }
  }
  return n;
}

/**
 * Where a piece of the knight's kit hides on a stage, off the beaten path: a free tile reachable
 * from tile `from`, at least STORY.KIT.CLEAR tiles from each of `avoid` (the errand's things, its
 * goal); among the farthest STORY.KIT.FAR_SHARE of them by steps, those with the most cover (a wall,
 * a thing beside it), one drawn by `seed`. Null when there is no such tile.
 */
export function kitHideout(map: GameMap, from: { i: number; j: number }, avoid: readonly Point[], seed: number): Point | null {
  const K = STORY.KIT;
  const reach = map.bfs(from.i, from.j);
  const clear2 = K.CLEAR * K.CLEAR;
  const spots: Array<{ i: number; j: number; d: number }> = [];
  for (let j = 0; j < map.height; j++) {
    for (let i = 0; i < map.width; i++) {
      const d = reach[map.index(i, j)]!;
      if (d < 0 || !freeTile(map, i, j)) continue;
      if (avoid.some((p) => (p.x - i - 0.5) ** 2 + (p.y - j - 0.5) ** 2 < clear2)) continue;
      spots.push({ i, j, d });
    }
  }
  if (!spots.length) return null;
  // Farthest first; the same distance in row order (the sort is stable).
  spots.sort((a, b) => b.d - a.d);
  const far = spots.slice(0, Math.max(1, Math.ceil(spots.length * K.FAR_SHARE)));
  let best = -1;
  for (const s of far) best = Math.max(best, coverAt(map, s.i, s.j));
  const hidden = far.filter((s) => coverAt(map, s.i, s.j) === best);
  const pick = new Rng(seed).pick(hidden);
  return { x: pick.i + 0.5, y: pick.j + 0.5 };
}

/**
 * The treat a bully standing at `at` goes for: of the `tries` treats nearest to `near` (Zampano:
 * the bully steals the treats under his nose; without it, the nearest to the bully himself), the
 * first he can walk to in a straight line (scripted characters do not find their way round
 * things); -1 when none of them is.
 */
export function raiderTarget(map: GameMap, at: Point, treats: readonly Point[], near: Point = at, tries = 12): number {
  const order = treats.map((t, k) => ({ k, d: (t.x - near.x) ** 2 + (t.y - near.y) ** 2 })).sort((a, b) => a.d - b.d);
  for (const { k } of order.slice(0, tries)) if (clearWay(map, at, treats[k]!)) return k;
  return -1;
}
