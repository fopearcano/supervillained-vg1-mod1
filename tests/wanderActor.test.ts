import { afterEach, describe, expect, it, vi } from 'vitest';
import { STORY } from '../src/config';
import { CITY_SPOTS } from '../src/content/maps/cityPlan';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { Actor } from '../src/entities/actor';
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

/** A seeded Math.random (mulberry32), so every run is the same. */
function seeded(seed: number): () => number {
  let a = seed;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const stage = (key: 'city' | 'zara'): GameMap => {
  const def = STORY_MAPS[key];
  return new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
};
const city = (): GameMap => stage('city');

/** The share of a wanderer's disk (sampled every 0.1 tile) where its body would not fit. */
function blockedShare(map: GameMap, at: { x: number; y: number }, radius: number, body: number): number {
  let blocked = 0;
  let n = 0;
  for (let dx = -radius; dx <= radius; dx += 0.1)
    for (let dy = -radius; dy <= radius; dy += 0.1)
      if (dx * dx + dy * dy <= radius * radius) {
        n++;
        if (map.circleBlocked(at.x + dx, at.y + dy, body)) blocked++;
      }
  return blocked / n;
}

/**
 * Over `seconds` of wandering (or flailing): the longest time (s) the actor went on held back
 * (moving at under STORY.WANDER.SLOW of its speed: pressed against something, legs going), and how
 * often it stood quite still for a second or more.
 */
function wander(map: GameMap, who: 'pilgrim' | 'knight' | 'venetian', kind: 'wander' | 'flail', at: { x: number; y: number }, center: { x: number; y: number }, radius: number, speed: number, seconds: number) {
  const a = new Actor(who, who, at.x, at.y);
  a.setBehavior({ kind, center, radius, speed });
  // Zampanò far off: wandering does not look at him.
  const player = { gx: center.x + 20, gy: center.y } as Entity;
  const dt = 1 / 60;
  let held = 0;
  let longest = 0;
  let still = 0;
  let stops = 0;
  for (let k = 0; k < seconds * 60; k++) {
    const x = a.gx;
    const y = a.gy;
    a.step(dt, map, player);
    const moved = Math.hypot(a.gx - x, a.gy - y);
    held = moved < speed * dt * STORY.WANDER.SLOW ? held + dt : 0;
    longest = Math.max(longest, held);
    if (moved < 0.001) {
      still += dt;
      if (Math.abs(still - 1) < 1e-9) stops++;
    } else still = 0;
  }
  return { longest, stops };
}

describe('wandering characters (Actor wander and flail) never walk on the spot against a house', () => {
  afterEach(() => vi.restoreAllMocks());

  // 7.8's pilgrims by the houses at the Sphorakion crossroads (CITY_SPOTS.oath): part of each one's
  // disk is where a 120 px man (0.45) cannot stand, and he used to walk at such a spot until the
  // scene ended. 5.3's brawlers flail round (11, 11.5) on
  // Zara, half a tile from a tent: they spent almost half the time pressed against it.
  it.each([
    ['7.8: the pilgrim', 'city', 'pilgrim', 'wander', CITY_SPOTS.oath.p1, CITY_SPOTS.oath.p1, 1, 0.8],
    ['7.8: the knight', 'city', 'knight', 'wander', CITY_SPOTS.oath.p2, CITY_SPOTS.oath.p2, 1, 0.8],
    ['5.3: the Venetian brawler', 'zara', 'venetian', 'flail', { x: 10.6, y: 12.4 }, { x: 11, y: 11.5 }, 1.2, 1.4],
    ['5.3: the knight brawler', 'zara', 'knight', 'flail', { x: 11.5, y: 11.5 }, { x: 11, y: 11.5 }, 1.2, 1.4],
  ] as const)('%s keeps moving for a minute (seeds 1 to 40)', (_, mapKey, who, kind, at, center, radius, speed) => {
    const map = stage(mapKey);
    expect(blockedShare(map, center, radius, 0.45)).toBeGreaterThan(0.1);
    for (let seed = 1; seed <= 40; seed++) {
      vi.spyOn(Math, 'random').mockImplementation(seeded(seed));
      const { longest, stops } = wander(map, who, kind, at, center, radius, speed, 60);
      // Held back at most STORY.WANDER.STUCK before it heads elsewhere (a wanderer's one-frame
      // pauses aside).
      expect(longest, `seed ${seed}`).toBeLessThan(STORY.WANDER.STUCK + 3 / 60);
      expect(stops, `seed ${seed}`).toBe(0);
      vi.restoreAllMocks();
    }
  });

  it('draws the spot it heads for as it always has when its body fits there', () => {
    // In the open (nothing within 1.6 tiles of (11.5, 13.5) on the city map): the spots are the
    // same draws as before the rule, two per spot.
    const map = city();
    const at = { x: 11.5, y: 13.5 };
    expect(map.circleBlocked(at.x, at.y, 1.6)).toBe(false);
    const draws: number[] = [];
    const rnd = seeded(7);
    vi.spyOn(Math, 'random').mockImplementation(() => {
      const r = rnd();
      draws.push(r);
      return r;
    });
    const a = new Actor('pilgrim', 'pilgrim', at.x, at.y);
    a.setBehavior({ kind: 'wander', center: at, radius: 1, speed: 0.8 });
    const n = draws.length;
    a.step(1 / 60, map, { gx: 40, gy: 13.5 } as Entity);
    // The spot (two draws) and the step's pause check (one).
    expect(draws.length - n).toBe(3);
    const [u, v] = draws.slice(n, n + 2) as [number, number];
    const want = { x: at.x + Math.cos(u * Math.PI * 2) * Math.sqrt(v), y: at.y + Math.sin(u * Math.PI * 2) * Math.sqrt(v) };
    // It walks straight at it.
    const heading = Math.atan2(a.gy - at.y, a.gx - at.x);
    expect(Math.abs(heading - Math.atan2(want.y - at.y, want.x - at.x))).toBeLessThan(1e-6);
  });
});
