import type { GameMap } from '../world/map';

/**
 * Where to hide the coming poop: the centre of the nearest tile, within `maxDist` tiles of
 * (x, y), where a poop does little harm (a bush or tall grass: `poopSurfaceAt` is 'low') and
 * Zampanò can stand (walkable, joined to the exit). Null when he already stands on one, or when
 * none is that near. Ties go to the first tile in row order.
 */
export function nearestHideSpot(map: GameMap, x: number, y: number, maxDist: number): { x: number; y: number } | null {
  if (map.poopSurfaceAt(x, y) === 'low') return null;
  const r = Math.ceil(maxDist);
  const ci = Math.floor(x);
  const cj = Math.floor(y);
  let best: { x: number; y: number } | null = null;
  let bestD = maxDist;
  for (let j = cj - r; j <= cj + r; j++) {
    for (let i = ci - r; i <= ci + r; i++) {
      const cx = i + 0.5;
      const cy = j + 0.5;
      const d = Math.hypot(cx - x, cy - y);
      if (d > bestD || (best && d === bestD)) continue;
      if (!map.isWalkable(i, j) || map.exitDistance[map.index(i, j)]! < 0) continue;
      if (map.poopSurfaceAt(cx, cy) !== 'low') continue;
      best = { x: cx, y: cy };
      bestD = d;
    }
  }
  return best;
}
