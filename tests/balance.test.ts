import { describe, expect, it } from 'vitest';
import { DIGESTION, HUNGER, PLAYER, TREAT } from '../src/config';
import { GREEN_ZONE_ROAD, LEVEL_1 } from '../src/content/levels/level1';
import { Digestion, Hunger } from '../src/systems/player/needs';
import { placeTreats } from '../src/systems/greenZone/placement';
import { loadLevel } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

/** The road's corners in world units (its tile coordinates name tile centres). */
const ROAD = GREEN_ZONE_ROAD.map((p) => ({ x: p.x + 0.5, y: p.y + 0.5 }));

/**
 * Balancing sanity check: a simple bot walks Level 1 from S to E at walking speed, detouring to
 * treats within `greed` tiles. The 'spine' bot follows the BFS gradient to the exit (west first,
 * so it takes the gravel spine along the park's west and south edges); the 'road' bot follows
 * the main road, the diagonal a player holding "up" walks. `fast` is the longest walk (tiles)
 * between two treats eaten.
 */
function simulate(greed: number, walker: 'spine' | 'road' = 'spine') {
  const map = new GameMap(loadLevel(LEVEL_1));
  const treats = placeTreats(map, LEVEL_1.spawns.treats, LEVEL_1.seed);
  const hunger = new Hunger();
  let x = map.start.x;
  let y = map.start.y;
  let t = 0;
  let eaten = 0;
  let minHunger: number = HUNGER.MAX;
  let corner = 1;
  let walked = 0;
  let sinceFood = 0;
  let fast = 0;
  const dt = 0.05;
  while (t < 400) {
    if (Math.hypot(x - map.exit.x, y - map.exit.y) < 0.8) break;
    let tx: number;
    let ty: number;
    const near = treats.filter((p) => Math.hypot(p.x - x, p.y - y) < greed).sort((a, b) => Math.hypot(a.x - x, a.y - y) - Math.hypot(b.x - x, b.y - y))[0];
    if (near) {
      tx = near.x;
      ty = near.y;
    } else if (walker === 'road') {
      while (corner < ROAD.length - 1 && Math.hypot(ROAD[corner]!.x - x, ROAD[corner]!.y - y) < 0.3) corner++;
      tx = ROAD[corner]!.x;
      ty = ROAD[corner]!.y;
    } else {
      const i = Math.floor(x);
      const j = Math.floor(y);
      const here = map.exitDistance[map.index(i, j)]!;
      let best = { i, j, d: here < 0 ? Infinity : here };
      for (const [a, b] of [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1],
      ] as const) {
        if (!map.isWalkable(i + a, j + b)) continue;
        const d = map.exitDistance[map.index(i + a, j + b)]!;
        if (d >= 0 && d < best.d) best = { i: i + a, j: j + b, d };
      }
      tx = best.i + 0.5;
      ty = best.j + 0.5;
    }
    const dx = tx - x;
    const dy = ty - y;
    const len = Math.hypot(dx, dy);
    const step = Math.min(len, PLAYER.WALK_SPEED * dt);
    if (len > 1e-6) {
      x += (dx / len) * step;
      y += (dy / len) * step;
    }
    walked += step;
    sinceFood += step;
    for (let k = treats.length - 1; k >= 0; k--) {
      if (Math.hypot(treats[k]!.x - x, treats[k]!.y - y) < TREAT.PICKUP_RADIUS) {
        treats.splice(k, 1);
        hunger.feed(TREAT.HUNGER);
        eaten++;
        fast = Math.max(fast, sinceFood);
        sinceFood = 0;
      }
    }
    hunger.update(dt, 'walk');
    minHunger = Math.min(minHunger, hunger.value);
    t += dt;
  }
  fast = Math.max(fast, sinceFood);
  return { time: t, eaten, minHunger, walked, fast, poops: Math.floor((eaten * TREAT.DIGESTION) / DIGESTION.MAX) };
}

describe('level 1 balance (bot)', () => {
  it('the shortest walk is long; not eating at all leaves him hungry, and a real walk without food starves him', () => {
    const r = simulate(0);
    // A long walk in tiles (its time depends on PLAYER.WALK_SPEED).
    expect(r.time * PLAYER.WALK_SPEED).toBeGreaterThan(150);
    expect(r.time).toBeLessThan(110);
    // The owner's 40 s from full to starving (walking or running) is longer than the shortest walks
    // (it was 19.4 s from 70, and not eating at all lost a life even on the road). Measured,
    // eating nothing: the spine (155 tiles, 35.3 s) ends at 12 hunger, hungry (LOW_WARNING 50); the
    // road a player walks straight (122 tiles, 27.8 s) at 31, hungry too. A dog going for the groups
    // he sees (the road bot at 5 tiles of greed: 254 tiles, 57.7 s) would starve on the way without
    // the food he eats there.
    const end = HUNGER.START - HUNGER.DRAIN_WALK * r.time;
    expect(end).toBeLessThan(HUNGER.LOW_WARNING);
    expect(end).toBeGreaterThan(0);
    expect(HUNGER.START - HUNGER.DRAIN_WALK * simulate(0, 'road').time).toBeLessThan(HUNGER.LOW_WARNING);
    // Walking for the whole par time (240 s) without food loses lives: it burns six full bars
    // (600), a life lost at 40 s and every 20 s after it (each refills him halfway).
    expect(HUNGER.START - HUNGER.DRAIN_WALK * LEVEL_1.parTime).toBeLessThan(0);
  });

  it('eating treats along the way keeps Zampanò out of the hungry band, with few poops to clean', () => {
    // "Alive" is too easy a bound on walks this short: the bound is the hungry line (LOW_WARNING,
    // 50). Measured with the 160 treats in groups, S trails among them, none stacked up the
    // screen (TREAT.MIN_SCREEN_GAP): at 2.5 tiles of greed the spine bot eats 31 (43.0 s, 1 poop,
    // hunger never below 65), the road bot 70 (38.0 s, 2 poops: 70 × 3.5 / 100; never below 89);
    // before 7 groups turned where they lay for the gap, 26 and 65 (0 and 2 poops, never below 64
    // and 86). Without the food the spine walk would starve him and the road one end at 11. With
    // the old 88 treats and 26 digestion it was 21 and 48 eaten, 5 and 12 poops.
    for (const walker of ['spine', 'road'] as const) {
      const r = simulate(2.5, walker);
      expect(r.minHunger, walker).toBeGreaterThan(HUNGER.LOW_WARNING);
      expect(r.eaten, walker).toBeGreaterThanOrEqual(10);
      expect(r.poops, walker).toBeLessThanOrEqual(2);
      expect(r.time, walker).toBeLessThan(LEVEL_1.parTime);
    }
    // Eating still costs poops: the dog that eats what he meets on the road poops on the way.
    expect(simulate(2.5, 'road').poops).toBeGreaterThanOrEqual(1);
  });

  it('a dog meets a group every so often, never a long stretch without food', () => {
    // `fast`, the longest walk between two treats eaten. Measured: the road bot 18.9 tiles at 2.5
    // tiles of greed; a dog going for any group within 5 tiles (on screen) 29.9 on the spine and
    // 35.2 on the road, eating 77 and 88 of the 160 (2 and 3 poops): the road bot's 35 go from a
    // treat at 0.91 of the walk back to a bend of the road the S trail at 0.83 drew it past, and
    // on again to the arc of 5 at 0.97, 6.4 tiles from that treat (just beyond its 5): not a gap
    // between groups (no player walks back). The spine bot at 2.5 tiles goes 61 tiles without
    // food along the hedges (the groups keep to the open) and is still never below 65 hunger.
    // Before 7 groups turned where they lay for TREAT.MIN_SCREEN_GAP (that arc among them, then
    // 5.4 tiles from the treat): 24.9; 29.9 and 34.1, eating 71 and 88. Before the S trails: 25.7;
    // 32.3 and 18.5, eating 49 and 89; 82 tiles.
    expect(simulate(2.5, 'road').fast).toBeLessThanOrEqual(30);
    for (const walker of ['spine', 'road'] as const) {
      const r = simulate(5, walker);
      expect(r.fast, walker).toBeLessThanOrEqual(36);
      expect(r.eaten, walker).toBeGreaterThanOrEqual(40);
      expect(r.poops, walker).toBeLessThanOrEqual(3);
    }
  });

  it('eating every treat of the walk makes about 5 poops, not 22', () => {
    const map = new GameMap(loadLevel(LEVEL_1));
    const n = placeTreats(map, LEVEL_1.spawns.treats, LEVEL_1.seed).length;
    // 160 × 3.5 = 560: 5 poops and a meter at 60 (88 × 26 = 2288 made 22 before).
    const poops = Math.floor((n * TREAT.DIGESTION) / DIGESTION.MAX);
    expect(poops).toBeGreaterThanOrEqual(5);
    expect(poops).toBeLessThanOrEqual(6);
    // The same through the real meter, one treat at a time, each poop done as soon as it is due.
    const d = new Digestion();
    let made = 0;
    for (let k = 0; k < n; k++) {
      d.add(TREAT.DIGESTION);
      while (d.warning || d.due) {
        if (d.update(DIGESTION.WARNING_TIME) === 'poop' || d.due) {
          made++;
          d.done();
        }
      }
    }
    expect(made).toBe(poops);
  });

  it('still offers more food than a walk at par time burns', () => {
    // 6 hunger per treat: 160 treats offer 960, while walking for the whole par time (240 s)
    // burns 400 (1.67 a second; 864 at the 3.6 it was). It was 16 a treat (2560 offered), and
    // hunger never mattered.
    const map = new GameMap(loadLevel(LEVEL_1));
    const offer = placeTreats(map, LEVEL_1.spawns.treats, LEVEL_1.seed).length * TREAT.HUNGER;
    expect(offer).toBeGreaterThan(HUNGER.DRAIN_WALK * LEVEL_1.parTime);
  });
});
