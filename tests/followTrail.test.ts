import { describe, expect, it, vi } from 'vitest';
import { PLAYER, STORY } from '../src/config';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { Actor, type Point } from '../src/entities/actor';
import type { Entity } from '../src/entities/entity';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

vi.mock('pixi.js', () => {
  class Container {
    addChild(_child: unknown): void {}
    destroy(_options: unknown): void {}
  }
  class Sprite {
    roundPixels = false;
    constructor(public texture: unknown) {}
  }
  return { Container, Sprite };
});
vi.mock('../src/core/assets', () => ({ textures: { get: (name: string) => name } }));

const def = STORY_MAPS.city;
const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
const map = new GameMap(level);

/**
 * Zampanò walks `path` at `speed` (tiles/s), then stands; the follower (7.5's woman: distance 1,
 * speed 3) comes after him from `from`. Returns how far from him it is `after` seconds after he
 * stopped, and the longest it went on held back.
 */
function follow(from: Point, path: Point[], trail: boolean, after = 6, speed = 4) {
  const player = { gx: path[0]!.x, gy: path[0]!.y } as Entity;
  const a = new Actor('householdWoman', 'householdWoman', from.x, from.y);
  a.setBehavior({ kind: 'follow', target: player, distance: 1, speed: 3, side: 0.5, trail });
  const dt = 1 / 60;
  let leg = 1;
  let stood = 0;
  while (stood < after) {
    const to = path[leg];
    if (to) {
      const dx = to.x - player.gx;
      const dy = to.y - player.gy;
      const d = Math.hypot(dx, dy);
      const s = speed * dt;
      if (d <= s) {
        player.gx = to.x;
        player.gy = to.y;
        leg++;
      } else {
        player.gx += (dx / d) * s;
        player.gy += (dy / d) * s;
      }
    } else stood += dt;
    a.step(dt, map, player);
  }
  return Math.hypot(a.gx - player.gx, a.gy - player.gy);
}

describe('a follower that walks his trail (follow with trail, STORY.TRAIL)', () => {
  // Up the Sphorakion street and in at Niketas's gate ('9', 44.5 49.5), to the far side of the
  // courtyard: the low wall stands between the street and the courtyard all the way.
  const gate = { x: 44.5, y: 49.5 };
  const path = [{ x: 46.5, y: 56.5 }, { x: 46.5, y: 49.5 }, gate, { x: 42.5, y: 49.5 }, { x: 40.6, y: 47.6 }];
  const from = { x: 47.2, y: 57.5 };

  it('walks round the corners after him and comes up beside him', () => {
    // A way he can walk: every leg of it clear for his body.
    for (let k = 1; k < path.length; k++) expect(map.lineClear(path[k - 1]!.x, path[k - 1]!.y, path[k]!.x, path[k]!.y, 0.3)).toBe(true);
    expect(follow(from, path, true)).toBeLessThan(1.6);
  });

  it('where a follower going straight at him stays pressed against the wall', () => {
    expect(follow(from, path, false)).toBeGreaterThan(3);
  });

  it('follows as before where the way straight to him is clear (the Mese)', () => {
    const mese = [{ x: 60.5, y: 40.5 }, { x: 75.5, y: 40.5 }];
    expect(map.lineClear(60.5, 40.5, 75.5, 40.5, 0.25)).toBe(true);
    expect(follow({ x: 59.5, y: 40.2 }, mese, true)).toBeCloseTo(follow({ x: 59.5, y: 40.2 }, mese, false), 6);
  });

  it('keeps no more of his trail than STORY.TRAIL.KEEP points', () => {
    // A long walk (over KEEP * STEP tiles) leaves it no longer, and it still comes up.
    // Up the street beside the portico's columns (at 46.5 and 49.5 on row 43), then west along the
    // Mese's open middle (row 41) to the Forum of Theodosius.
    const long = [{ x: 46.5, y: 56.5 }, { x: 47.5, y: 55.5 }, { x: 47.5, y: 41.5 }, { x: 90.5, y: 41.5 }];
    for (let k = 1; k < long.length; k++) expect(map.lineClear(long[k - 1]!.x, long[k - 1]!.y, long[k]!.x, long[k]!.y, 0.3)).toBe(true);
    expect(STORY.TRAIL.KEEP * STORY.TRAIL.STEP).toBeLessThan(14 + 43);
    expect(follow(from, long, true, 12)).toBeLessThan(1.6);
  });

  it('leads the woman home whatever way he takes to the gate (7.5: never sent back along the trail)', () => {
    // He slides along walls as the player does (PLAYER.RADIUS); she has a wider body. Each route
    // used to pin her where no newer point of his trail was reachable straight for her.
    const three = { x: level.markers['3']!.i + 0.5, y: level.markers['3']!.j + 0.5 };
    const from = { x: three.x - 0.4, y: three.y + 0.8 };
    const gate = { x: 44.2, y: 49.45 };
    const routes: Record<string, Point[]> = {
      'straight at the gate from the street head': [three, { x: 47.5, y: 42.5 }, gate],
      'hugging the street\'s west wall': [three, { x: 49.0, y: 43.3 }, { x: 45.26, y: 44.3 }, { x: 45.26, y: 49.4 }, { x: 44.6, y: 49.5 }],
    };
    for (const [name, path] of Object.entries(routes))
      for (const speed of [4.4, 7.5]) {
        const player = { gx: path[0]!.x, gy: path[0]!.y } as Entity;
        const a = new Actor('woman', 'householdWoman', from.x, from.y);
        a.setBehavior({ kind: 'follow', target: player, distance: 1, speed: 3, side: 0.5, trail: true });
        const dt = 1 / 60;
        let leg = 1;
        let stood = 0;
        while (stood < 12 && Math.hypot(a.gx - player.gx, a.gy - player.gy) >= STORY.LEAD_HOME.WITH || path[leg]) {
          const to = path[leg];
          if (to) {
            const dx = to.x - player.gx;
            const dy = to.y - player.gy;
            const d = Math.hypot(dx, dy);
            const s = speed * dt;
            if (d <= s) {
              player.gx = to.x;
              player.gy = to.y;
              leg++;
            } else {
              const r = map.slideCircle(player.gx, player.gy, (dx / d) * s, (dy / d) * s, PLAYER.RADIUS);
              player.gx = r.x;
              player.gy = r.y;
            }
          } else stood += dt;
          a.step(dt, map, player);
        }
        expect(Math.hypot(a.gx - player.gx, a.gy - player.gy), `${name} at ${speed}`).toBeLessThan(STORY.LEAD_HOME.WITH);
      }
  });
});
