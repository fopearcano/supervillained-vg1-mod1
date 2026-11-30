import { describe, expect, it } from 'vitest';
import { DIGESTION } from '../src/config';
import { LEVEL_1 } from '../src/content/levels/level1';
import { nearestHideSpot } from '../src/systems/greenZone/hideSpot';
import { loadLevel } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

/** Every tile where the poop would hide, the slow way. */
function lowTiles(map: GameMap): Array<{ x: number; y: number }> {
  const out = [];
  for (let j = 0; j < map.height; j++)
    for (let i = 0; i < map.width; i++)
      if (map.isWalkable(i, j) && map.exitDistance[map.index(i, j)]! >= 0 && map.poopSurfaceAt(i + 0.5, j + 0.5) === 'low') out.push({ x: i + 0.5, y: j + 0.5 });
  return out;
}

describe('where to hide the poop (the digestion warning ring)', () => {
  const map = new GameMap(loadLevel(LEVEL_1));
  const low = lowTiles(map);

  it('is the nearest bush or tall grass he can stand on, within the search radius', () => {
    expect(low.length).toBeGreaterThan(0);
    let found = 0;
    // Along the walk: the start, and every tenth walkable tile of the park.
    const spots = [{ x: map.start.x, y: map.start.y }];
    for (let j = 0; j < map.height; j += 10) for (let i = 0; i < map.width; i += 10) if (map.isWalkable(i, j)) spots.push({ x: i + 0.3, y: j + 0.7 });
    for (const p of spots) {
      if (map.poopSurfaceAt(p.x, p.y) === 'low') continue;
      const s = nearestHideSpot(map, p.x, p.y, DIGESTION.HIDE_SEARCH);
      const nearest = Math.min(...low.map((t) => Math.hypot(t.x - p.x, t.y - p.y)));
      if (nearest > DIGESTION.HIDE_SEARCH) {
        expect(s).toBe(null);
        continue;
      }
      found++;
      expect(s).not.toBe(null);
      expect(map.poopSurfaceAt(s!.x, s!.y)).toBe('low');
      expect(map.isWalkable(Math.floor(s!.x), Math.floor(s!.y))).toBe(true);
      expect(Math.hypot(s!.x - p.x, s!.y - p.y)).toBeCloseTo(nearest, 9);
    }
    expect(found).toBeGreaterThan(10);
  });

  it('is none when he already stands in cover, or none is near enough', () => {
    const t = low[0]!;
    expect(nearestHideSpot(map, t.x, t.y, DIGESTION.HIDE_SEARCH)).toBe(null);
    const p = { x: map.start.x, y: map.start.y };
    const nearest = Math.min(...low.map((l) => Math.hypot(l.x - p.x, l.y - p.y)));
    expect(nearestHideSpot(map, p.x, p.y, nearest - 0.01)).toBe(null);
    expect(nearestHideSpot(map, p.x, p.y, nearest)).not.toBe(null);
  });
});
