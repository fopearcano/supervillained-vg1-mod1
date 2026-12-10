import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { BLADDER, DIGESTION, ENERGY, HUNGER, ISO, SCORE, TREAT, ZONE } from '../src/config';
import { GREEN_ZONE_ROAD, LEVEL_1 } from '../src/content/levels/level1';
import { SPRITES } from '../src/core/assets/manifest';
import { gridToScreen, gridVecToScreen } from '../src/core/math/projection';
import { Bladder, Digestion, Energy, Hunger, isHungry, type Activity } from '../src/systems/player/needs';
import { clearTurns, groupShape, groupTurns, placeTreats, treatGroups, type TreatGroup, type TreatShape } from '../src/systems/greenZone/placement';
import { finalHealth, formatScore, formatTime, starBonus, starsFromHealth, timeBonus } from '../src/systems/greenZone/scoring';
import { loadLevel } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';
import { Ground } from '../src/systems/world/tiles';

describe('hunger', () => {
  it('drains faster when running', () => {
    const idle = new Hunger();
    const run = new Hunger();
    idle.update(10, 'idle');
    run.update(10, 'run');
    expect(run.value).toBeLessThan(idle.value);
    expect(HUNGER.START - idle.value).toBeCloseTo(HUNGER.DRAIN_IDLE * 10, 6);
  });

  it('reports starvation once', () => {
    const h = new Hunger();
    h.value = 0.5;
    expect(h.update(1, 'walk')).toBe(true);
    expect(h.update(1, 'walk')).toBe(false);
  });

  it('feeding is clamped to the max', () => {
    const h = new Hunger();
    h.value = HUNGER.MAX - 1;
    h.feed(TREAT.HUNGER);
    expect(h.value).toBe(HUNGER.MAX);
  });

  /** Seconds (at 60 steps a second, as the game runs) until he is hungry and until he starves. */
  function timeline(activity: Activity): { hungry: number; starved: number } {
    const h = new Hunger();
    const dt = 1 / 60;
    const at = { hungry: -1, starved: -1 };
    for (let k = 1; k <= 400 * 60 && at.starved < 0; k++) {
      if (h.update(dt, activity)) at.starved = k * dt;
      if (at.hungry < 0 && h.hungry) at.hungry = k * dt;
    }
    return at;
  }

  it('at a walk from full: hungry after 20 s, starving after 40 s (the owner\'s timeline)', () => {
    expect(new Hunger().value).toBe(HUNGER.MAX);
    expect([HUNGER.SATED_TIME, HUNGER.HUNGRY_TIME]).toEqual([20, 20]);
    const t = timeline('walk');
    expect(t.hungry).toBeCloseTo(20, 1);
    expect(t.starved).toBeCloseTo(40, 1);
    // The threshold behind it: hungry at half the bar.
    expect(HUNGER.LOW_WARNING).toBeCloseTo(50, 9);
  });

  it('running drains as walking does (the owner\'s seconds hold at a full push); standing lasts longer', () => {
    expect(HUNGER.DRAIN_RUN).toBe(HUNGER.DRAIN_WALK);
    expect(HUNGER.DRAIN_IDLE / HUNGER.DRAIN_WALK).toBeCloseTo(1.6 / 3.6, 9);
    const run = timeline('run');
    expect(run.hungry).toBeCloseTo(20, 1);
    expect(run.starved).toBeCloseTo(40, 1);
    // Standing he lasts 90 s.
    expect(timeline('idle').starved).toBeCloseTo(90, 0);
  });

  it('a life lost refills the bar halfway: hungry again', () => {
    expect(HUNGER.REFILL_ON_LIFE_LOST).toBe(HUNGER.MAX / 2);
    expect(isHungry(HUNGER.REFILL_ON_LIFE_LOST)).toBe(true);
  });
});

describe('digestion', () => {
  it('warns when full, then makes a poop due after the warning', () => {
    const d = new Digestion();
    const treatsToFill = Math.ceil(DIGESTION.MAX / TREAT.DIGESTION);
    let ev = null;
    for (let k = 0; k < treatsToFill; k++) ev = d.add(TREAT.DIGESTION);
    expect(ev).toBe('warning');
    expect(d.update(DIGESTION.WARNING_TIME - 0.1)).toBe(null);
    expect(d.update(0.2)).toBe('poop');
    expect(d.due).toBe(true);
    d.done();
    expect(d.due).toBe(false);
    expect(d.meter).toBeLessThan(DIGESTION.MAX);
  });

  it('the warning waits while the step passes no time (he cannot move)', () => {
    const d = new Digestion();
    expect(d.add(DIGESTION.MAX)).toBe('warning');
    d.update(1);
    const left = d.warningLeft;
    for (let k = 0; k < 600; k++) expect(d.update(0)).toBe(null);
    expect(d.warningLeft).toBe(left);
    expect(d.warning).toBe(true);
    expect(d.due).toBe(false);
  });

  it('carries overflow into a second warning', () => {
    const d = new Digestion();
    d.add(DIGESTION.MAX);
    d.add(DIGESTION.MAX);
    d.update(DIGESTION.WARNING_TIME + 0.01);
    expect(d.done()).toBe('warning');
  });
});

describe('bladder', () => {
  it('holds 5 pees, and starts full', () => {
    const b = new Bladder();
    expect(b.max).toBe(5);
    expect(b.charges).toBe(5);
  });

  it('uses charges and regenerates over time', () => {
    const b = new Bladder();
    for (let k = 0; k < BLADDER.START_CHARGES; k++) expect(b.use()).toBe(true);
    expect(b.use()).toBe(false);
    b.update(BLADDER.REGEN_TIME * 0.5);
    expect(b.regenFraction).toBeCloseTo(0.5, 6);
    b.update(BLADDER.REGEN_TIME * 0.5 + 0.001);
    expect(b.charges).toBe(1);
  });

  it('drinking refills instantly with a cooldown', () => {
    const b = new Bladder();
    while (b.use());
    expect(b.drink()).toBe(true);
    expect(b.charges).toBe(b.max);
    b.use();
    expect(b.drink()).toBe(false);
    b.update(BLADDER.DRINK_COOLDOWN + 0.01);
    expect(b.drink()).toBe(true);
  });
});

describe('scoring and stars', () => {
  it('maps health to half stars', () => {
    expect(starsFromHealth(1)).toBe(5);
    expect(starsFromHealth(ZONE.HEALTH_FULL_STARS)).toBe(5);
    expect(starsFromHealth(ZONE.HEALTH_ZERO_STARS)).toBe(0);
    expect(starsFromHealth(0.2)).toBe(0);
    const mid = (ZONE.HEALTH_ZERO_STARS + ZONE.HEALTH_FULL_STARS) / 2;
    expect(starsFromHealth(mid)).toBe(2.5);
    for (let h = 0.7; h <= 1; h += 0.01) expect((starsFromHealth(h) * 2) % 1).toBe(0);
  });

  it('penalizes PEES < POOPS at the end of the level', () => {
    expect(finalHealth(0.95, 3, 3)).toBe(0.95);
    expect(finalHealth(0.95, 5, 3)).toBe(0.95);
    expect(finalHealth(0.95, 1, 3)).toBeCloseTo(0.95 - 2 * ZONE.PEE_DEFICIT_PENALTY, 9);
  });

  it('computes bonuses', () => {
    expect(timeBonus(100, 150)).toBe(50 * SCORE.TIME_BONUS_PER_SECOND);
    expect(timeBonus(200, 150)).toBe(0);
    expect(starBonus(3.5)).toBe(Math.round(3.5 * SCORE.STAR_BONUS));
  });

  it('formats like the video HUD', () => {
    expect(formatTime(34)).toBe('00:34');
    expect(formatTime(87.9)).toBe('01:27');
    expect(formatScore(42)).toBe('0042');
    expect(formatScore(5134)).toBe('5134');
  });
});

/**
 * Where (x, y) is relative to Level 1's road: distance to it, how far along it the nearest point
 * is (0 = start, 1 = exit), and its side (-1: the west of the screen, x < y; 1: the east).
 */
function onRoad(x: number, y: number): { dist: number; along: number; side: number } {
  const road = GREEN_ZONE_ROAD.map((p) => ({ x: p.x + 0.5, y: p.y + 0.5 }));
  let length = 0;
  for (let k = 1; k < road.length; k++) length += Math.hypot(road[k]!.x - road[k - 1]!.x, road[k]!.y - road[k - 1]!.y);
  let best = { dist: Infinity, along: 0, side: 0 };
  let walked = 0;
  for (let k = 1; k < road.length; k++) {
    const a = road[k - 1]!;
    const b = road[k]!;
    const vx = b.x - a.x;
    const vy = b.y - a.y;
    const seg = Math.hypot(vx, vy);
    const t = Math.max(0, Math.min(1, ((x - a.x) * vx + (y - a.y) * vy) / (seg * seg)));
    const dist = Math.hypot(a.x + vx * t - x, a.y + vy * t - y);
    if (dist < best.dist) best = { dist, along: (walked + t * seg) / length, side: Math.sign(vx * (y - a.y) - vy * (x - a.x)) };
    walked += seg;
  }
  return best;
}

/** Sizes of the chains of treats each within `link` tiles of the next (connected components). */
function chains(points: ReadonlyArray<{ x: number; y: number }>, link: number): number[] {
  const seen = new Array<boolean>(points.length).fill(false);
  const sizes: number[] = [];
  for (let a = 0; a < points.length; a++) {
    if (seen[a]) continue;
    seen[a] = true;
    const stack = [a];
    let size = 0;
    while (stack.length) {
      const k = stack.pop()!;
      size++;
      for (let b = 0; b < points.length; b++) {
        if (seen[b] || Math.hypot(points[k]!.x - points[b]!.x, points[k]!.y - points[b]!.y) > link) continue;
        seen[b] = true;
        stack.push(b);
      }
    }
    sizes.push(size);
  }
  return sizes;
}

describe('treat group shapes', () => {
  const nearest = (pts: Array<{ x: number; y: number }>, k: number) =>
    Math.min(...pts.filter((_, m) => m !== k).map((q) => Math.hypot(q.x - pts[k]!.x, q.y - pts[k]!.y)));

  it('puts every treat one spacing from its nearest neighbour, whatever the turn', () => {
    for (const { shape, sizes } of TREAT.GROUPS) {
      // An S trail has its own, longer spacing (see below).
      const spacing = shape === 's' ? TREAT.S_SPACING : TREAT.GROUP_SPACING;
      for (const n of sizes) {
        for (const angle of [0, Math.PI / 4, 1.1]) {
          const pts = groupShape(shape, n, shape === 'diamond' ? 0 : angle);
          expect(pts.length, `${shape} ${n}`).toBe(n);
          for (let k = 0; k < n; k++) expect(nearest(pts, k), `${shape} ${n} #${k}`).toBeCloseTo(spacing, 6);
        }
      }
    }
    expect(groupShape('lone', 1, 0)).toEqual([{ x: 0, y: 0 }]);
  });

  it('draws a row straight, an arc bent, a circle closed round its middle', () => {
    const row = groupShape('row', 5, 0);
    expect(row.every((p) => Math.abs(p.y) < 1e-9)).toBe(true);
    const arc = groupShape('arc', 5, 0);
    // The middle treat sits at the group's spot, the ends curve back the same way.
    expect(arc[2]!.x).toBeCloseTo(0, 9);
    expect(arc[0]!.x).toBeLessThan(-0.2);
    expect(arc[4]!.x).toBeCloseTo(arc[0]!.x, 9);
    const circle = groupShape('circle', 8, 0.3);
    const r = Math.hypot(circle[0]!.x, circle[0]!.y);
    for (const p of circle) expect(Math.hypot(p.x, p.y)).toBeCloseTo(r, 9);
  });

  const sSizes = TREAT.GROUPS.find((g) => g.shape === 's')!.sizes;

  it('draws an S: a trail of n treats one spacing apart, centred, bending one way then the other', () => {
    for (const n of [...sSizes, 5, 6, 7, 8, 10, 13]) {
      for (const [angle, mirror] of [[0, false], [Math.PI / 4, false], [(5 * Math.PI) / 4, true], [1.1, true]] as const) {
        const pts = groupShape('s', n, angle, mirror);
        const at = `S ${n} at ${angle.toFixed(2)}${mirror ? ' mirrored' : ''}`;
        expect(pts.length, at).toBe(n);
        // Along the trail, each treat exactly one spacing from the next; any other at least half
        // as far again: evenly spread along the curve, never a short cut across it.
        for (let a = 0; a < n; a++) {
          for (let b = a + 1; b < n; b++) {
            const d = Math.hypot(pts[b]!.x - pts[a]!.x, pts[b]!.y - pts[a]!.y);
            if (b === a + 1) expect(d, `${at} #${a}`).toBeCloseTo(TREAT.S_SPACING, 6);
            else expect(d, `${at} #${a}-#${b}`).toBeGreaterThan(1.5 * TREAT.S_SPACING);
          }
        }
        // Centred: every treat has its twin through (0, 0).
        for (let k = 0; k < n; k++) {
          expect(pts[k]!.x + pts[n - 1 - k]!.x, at).toBeCloseTo(0, 9);
          expect(pts[k]!.y + pts[n - 1 - k]!.y, at).toBeCloseTo(0, 9);
        }
        // An S, not a C: from step to step it turns one way along the first half and the other
        // way along the second (the middle step of an odd S goes straight on).
        const steps = pts.slice(1).map((q, k) => ({ x: q.x - pts[k]!.x, y: q.y - pts[k]!.y }));
        const turns = steps.slice(1).map((v, k) => steps[k]!.x * v.y - steps[k]!.y * v.x).filter((t) => Math.abs(t) > 1e-9);
        const flips = turns.slice(1).filter((t, k) => Math.sign(t) !== Math.sign(turns[k]!)).length;
        expect(flips, at).toBe(1);
      }
    }
    // A trail you can see bend: at the sizes it is laid in, it strays a spacing or more off the
    // line through its two ends (Measured: 1.27 tiles for 9, 1.47 for 11).
    for (const n of sSizes) {
      const pts = groupShape('s', n, 0);
      expect(pts[0]!.y).toBeCloseTo(0, 9);
      expect(Math.max(...pts.map((p) => Math.abs(p.y))), `S ${n}`).toBeGreaterThanOrEqual(TREAT.S_SPACING);
    }
  });

  it('never lays a group where its bones would stack on screen', () => {
    // Each step to the next treat on screen (px): its length, and how far it goes sideways.
    const steps = (pts: Array<{ x: number; y: number }>) =>
      pts.slice(1).map((q, k) => {
        const a = gridToScreen(pts[k]!.x, pts[k]!.y);
        const b = gridToScreen(q.x, q.y);
        return { length: Math.hypot(b.x - a.x, b.y - a.y), across: Math.abs(b.x - a.x) };
      });
    const shortest = (pts: Array<{ x: number; y: number }>) => Math.min(...steps(pts).map((s) => s.length));
    const bone = SPRITES.treat.w;
    // The rows' shortest step on screen, at the turns they take: along a grid axis, 0.9 × 17.9 =
    // 16.1 px. Up the screen (turns 1 and 5) it would be 10.2 px straight up, the bones on top
    // of each other.
    const turns = [0, 1, 2, 3, 4, 5, 6, 7];
    const rowTurns = groupTurns('row', 0).map((t) => t.k);
    const rowMin = Math.min(...rowTurns.map((k) => shortest(groupShape('row', 2, (k * Math.PI) / 4))));
    expect(rowMin).toBeCloseTo(TREAT.GROUP_SPACING * Math.hypot(ISO.TILE_W / 2, ISO.TILE_H / 2), 9);
    expect(turns.filter((k) => !rowTurns.includes(k))).toEqual([1, 5]);
    for (const k of [1, 5]) expect(steps(groupShape('row', 2, (k * Math.PI) / 4))[0]!.across).toBeLessThan(bone);
    // Two bones (13 × 8 px) stay clear of each other if they are a bone's width apart across the
    // screen, or its height and the bob (one may be up when the other is down) apart up it.
    const clear = (p: { x: number; y: number }, q: { x: number; y: number }) => {
      const a = gridToScreen(p.x, p.y);
      const b = gridToScreen(q.x, q.y);
      return Math.abs(b.x - a.x) >= SPRITES.treat.w || Math.abs(b.y - a.y) >= SPRITES.treat.h + TREAT.BOB;
    };
    // At S_SPACING a step in any direction keeps two bones clear (straight up the screen 13.6 px);
    // at the rows' spacing, not.
    const around = Array.from({ length: 3600 }, (_, d) => (d / 3600) * 2 * Math.PI);
    const o = { x: 0, y: 0 };
    for (const a of around) expect(clear(o, { x: TREAT.S_SPACING * Math.cos(a), y: TREAT.S_SPACING * Math.sin(a) }), `${a}`).toBe(true);
    expect(around.every((a) => clear(o, { x: TREAT.GROUP_SPACING * Math.cos(a), y: TREAT.GROUP_SPACING * Math.sin(a) }))).toBe(false);
    // An S only stands upright on screen (turns 1 and 5: the same S turned half round, so 5 lays
    // its mirror image), whatever turn is drawn: its two ends one above the other, taller than wide
    // but more than half as wide as tall (the letter's proportions; measured 57 × 90 px for 9 and
    // 66 × 112 for 11), and every bone clear of every other.
    for (const k0 of turns) expect(groupTurns('s', k0).map((t) => t.k).sort()).toEqual([1, 5]);
    for (const n of [...sSizes, 5, 7, 13]) {
      for (const { k, mirror } of groupTurns('s', 0)) {
        expect(mirror, `turn ${k}`).toBe(k === 5);
        const pts = groupShape('s', n, (k * Math.PI) / 4, mirror);
        const at = `S ${n} turn ${k}`;
        const scr = pts.map((p) => gridToScreen(p.x, p.y));
        expect(scr[0]!.x, at).toBeCloseTo(scr[n - 1]!.x, 9);
        const wide = Math.max(...scr.map((p) => p.x)) - Math.min(...scr.map((p) => p.x));
        const high = Math.max(...scr.map((p) => p.y)) - Math.min(...scr.map((p) => p.y));
        expect(wide, at).toBeLessThan(high);
        if (n >= 9) expect(wide, at).toBeGreaterThan(high / 2);
        for (let a = 0; a < n; a++) for (let b = a + 1; b < n; b++) expect(clear(pts[a]!, pts[b]!), `${at} #${a}-#${b}`).toBe(true);
      }
      // Turns 1 and 5 give the S both ways round: one is the other reflected across its axis.
      const one = groupShape('s', n, Math.PI / 4);
      const five = groupShape('s', n, (5 * Math.PI) / 4, true);
      const u = { x: Math.SQRT1_2, y: Math.SQRT1_2 };
      const reflect = (p: { x: number; y: number }) => {
        const d = p.x * u.x + p.y * u.y;
        return { x: 2 * d * u.x - p.x, y: 2 * d * u.y - p.y };
      };
      for (const p of one) expect(Math.min(...five.map((q) => Math.hypot(q.x - reflect(p).x, q.y - reflect(p).y)))).toBeLessThan(1e-9);
      expect(Math.max(...one.map((p) => Math.min(...five.map((q) => Math.hypot(q.x - p.x, q.y - p.y)))))).toBeGreaterThan(0.5);
    }
  });

  it('keeps two bones of a group TREAT.MIN_SCREEN_GAP apart on screen at its clear turns (DECISIONS.md, the open bugs fixed)', () => {
    // The gap is a bone's height and its bob: two bones one above the other never touch. It is
    // more than a GROUP_SPACING step straight up the screen (10.2 px), and no more than an S
    // trail's step that way (13.6) or a row's shortest (16.1): rows and S trails keep every turn.
    expect(TREAT.MIN_SCREEN_GAP).toBe(SPRITES.treat.h + TREAT.BOB);
    const upScreen = (d: number) => gridToScreen(d * Math.SQRT1_2, d * Math.SQRT1_2).y;
    expect(upScreen(TREAT.GROUP_SPACING)).toBeLessThan(TREAT.MIN_SCREEN_GAP);
    expect(upScreen(TREAT.S_SPACING)).toBeGreaterThanOrEqual(TREAT.MIN_SCREEN_GAP);
    const turned = (shape: TreatShape, n: number, k: number) => groupShape(shape, n, (k * Math.PI) / 4, shape === 's' && k >= 4);
    // The clear turns of each shape and size, from turn 0; groupTurns gives rows every turn but 1
    // and 5, S trails 1 and 5, diamonds 0, arcs and circles every turn.
    const sizes: Array<[TreatShape, number]> = [...TREAT.GROUPS.flatMap((g) => g.sizes.map((n): [TreatShape, number] => [g.shape, n])), ['lone', 1]];
    const now = Object.fromEntries(sizes.map(([shape, n]) => [`${shape} ${n}`, clearTurns(shape, n, 0).map((t) => t.k).sort()]));
    expect(now).toEqual({
      'row 3': [0, 2, 3, 4, 6, 7],
      'row 4': [0, 2, 3, 4, 6, 7],
      'row 5': [0, 2, 3, 4, 6, 7],
      // A step runs nearly up the screen: an arc of 4's middle one at turns 3 and 7 (10.2 px); for
      // 5 and 6, an end step at 0, 2, 4, 6 (10.6, 10.2 px) and the middle ones at 3, 7 (10.8, 10.2).
      'arc 4': [0, 1, 2, 4, 5, 6],
      'arc 5': [1, 5],
      'arc 6': [1, 5],
      'circle 6': [0, 2, 3, 4, 6, 7],
      // Its steps lie every 26 degrees on the ground: one is always within 13 of the grid's
      // diagonal, nearly straight up the screen (10.9 px at the best turn). A 7 drawn lays a 6.
      'circle 7': [],
      'circle 8': [0, 1, 2, 3, 4, 5, 6, 7],
      // Square to the grid its middle sits 10.2 px under a corner: an eighth round, a die's five.
      'diamond 5': [1],
      'diamond 8': [0],
      's 9': [1, 5],
      's 11': [1, 5],
      'lone 1': [0],
    });
    // From any drawn turn: the turns of groupTurns in the same order, less the ones that put two
    // bones closer than the gap (the diamond of 5, never clear square to the grid, an eighth round).
    for (const [shape, n] of sizes) {
      for (let k0 = 0; k0 < 8; k0++) {
        const at = `${shape} ${n} from ${k0}`;
        const turns = clearTurns(shape, n, k0);
        for (const { k } of turns) expect(screenGapPx(turned(shape, n, k)), `${at} turn ${k}`).toBeGreaterThanOrEqual(TREAT.MIN_SCREEN_GAP);
        const clear = groupTurns(shape, k0).filter(({ k }) => screenGapPx(turned(shape, n, k)) >= TREAT.MIN_SCREEN_GAP);
        expect(turns, at).toEqual(shape === 'diamond' && n === 5 ? [{ k: 1, mirror: false }] : clear);
        if (shape === 'row' || shape === 's' || (shape === 'diamond' && n === 8) || shape === 'lone') expect(clear, at).toEqual(groupTurns(shape, k0));
      }
    }
  });
});

/** The shortest distance on screen (px) between two of these points (grid space). */
function screenGapPx(points: ReadonlyArray<{ x: number; y: number }>): number {
  let best = Infinity;
  for (const [a, p] of points.entries()) {
    for (const q of points.slice(a + 1)) {
      const d = gridVecToScreen(q.x - p.x, q.y - p.y);
      best = Math.min(best, Math.hypot(d.x, d.y));
    }
  }
  return best;
}

describe('treat placement', () => {
  const map = new GameMap(loadLevel(LEVEL_1));
  const groups = treatGroups(map, LEVEL_1.spawns.treats, LEVEL_1.seed);
  const treats = placeTreats(map, LEVEL_1.spawns.treats, LEVEL_1.seed);
  const reach = map.bfs(map.startTile.i, map.startTile.j);

  it('places every requested treat (160, 88 before), deterministically from the seed', () => {
    expect(treats.length).toBe(LEVEL_1.spawns.treats.count);
    expect(treats.length).toBeGreaterThanOrEqual(150);
    expect(treats.length).toBeLessThanOrEqual(170);
    expect(treats).toEqual(groups.flatMap((g) => g.points));
    expect(placeTreats(map, LEVEL_1.spawns.treats, LEVEL_1.seed)).toEqual(treats);
    expect(placeTreats(map, LEVEL_1.spawns.treats, LEVEL_1.seed + 1)).not.toEqual(treats);
  });

  it('puts every treat on dry ground reachable from the start, off props, clear of hedges', () => {
    for (const t of treats) {
      const i = Math.floor(t.x);
      const j = Math.floor(t.y);
      expect(map.isWalkable(i, j)).toBe(true);
      expect(map.groundAt(i, j)).not.toBe(Ground.Water);
      expect(map.propAt(i, j)).toBe(null);
      expect(reach[map.index(i, j)]).toBeGreaterThanOrEqual(0);
      // The dog's body fits where the treat is, so he can always eat it.
      expect(map.circleBlocked(t.x, t.y, TREAT.CLEARANCE)).toBe(false);
    }
  });

  it('leaves the start and the exit clear', () => {
    for (const t of treats) {
      expect(Math.hypot(t.x - map.start.x, t.y - map.start.y)).toBeGreaterThanOrEqual(TREAT.ROUTE_END_GAP);
      expect(Math.hypot(t.x - map.exit.x, t.y - map.exit.y)).toBeGreaterThanOrEqual(TREAT.ROUTE_END_GAP);
    }
  });

  // The biggest group there can be: an S trail of 11 (the rings themselves are 8 at most).
  const largest = Math.max(...TREAT.GROUPS.flatMap((g) => g.sizes));

  it('lays them in groups like rings: close inside a group, groups well apart', () => {
    for (const g of groups) {
      expect(g.points.length).toBeLessThanOrEqual(largest);
      if (g.points.length < 2) continue;
      // Neighbours about one tile apart inside a group (an S trail's a little more).
      for (const [k, p] of g.points.entries()) {
        const near = Math.min(...g.points.filter((_, m) => m !== k).map((q) => Math.hypot(q.x - p.x, q.y - p.y)));
        expect(near).toBeGreaterThanOrEqual(0.8);
        expect(near).toBeLessThanOrEqual(g.shape === 's' ? TREAT.S_SPACING + 1e-9 : 1.0);
      }
    }
    for (let a = 0; a < groups.length; a++) {
      for (let b = a + 1; b < groups.length; b++) {
        for (const p of groups[a]!.points) {
          for (const q of groups[b]!.points) expect(Math.hypot(p.x - q.x, p.y - q.y)).toBeGreaterThanOrEqual(TREAT.GROUP_GAP);
        }
      }
    }
    // Every kind of group shows up, and a few treats lie alone. Measured: 34 groups, 6 alone (36
    // and 6 before the S trails).
    const kinds = new Set(groups.map((g) => g.shape));
    for (const { shape } of TREAT.GROUPS) expect(kinds.has(shape), shape).toBe(true);
    const lone = groups.filter((g) => g.points.length === 1).length;
    expect(lone).toBeGreaterThanOrEqual(3);
    expect(lone).toBeLessThanOrEqual(10);
    expect(groups.length).toBeGreaterThanOrEqual(25);
  });

  it('stands a few S trails upright in the park, along the walk', () => {
    // A few: 2 to 4 trails a park, a regular sight but not most of the treats. Measured: 3 of
    // the 34 groups, 31 of the 160 treats (two of 11 and one of 9, at 0.45, 0.49 and 0.83 of the
    // walk); over seeds 1 to 20, 3.65 a park (1 to 6; 3.8 before TREAT.MIN_SCREEN_GAP changed
    // the parks with a circle of 7, laid as a 6, or an arc with no room to turn where it lay).
    const trails = groups.filter((g) => g.shape === 's');
    expect(trails.length).toBeGreaterThanOrEqual(2);
    expect(trails.length).toBeLessThanOrEqual(4);
    for (const g of trails) {
      // Laid as drawn, upright: both ends one above the other on screen, and each bone clear of
      // the next (13 × 8 px, bobbing): a bone's width across, or its height and the bob up.
      const ends = [g.points[0]!, g.points[g.points.length - 1]!].map((p) => gridToScreen(p.x, p.y));
      expect(Math.abs(ends[0]!.x - ends[1]!.x)).toBeLessThan(1e-6);
      for (let k = 1; k < g.points.length; k++) {
        const a = gridToScreen(g.points[k - 1]!.x, g.points[k - 1]!.y);
        const b = gridToScreen(g.points[k]!.x, g.points[k]!.y);
        expect(Math.abs(b.x - a.x) >= SPRITES.treat.w || Math.abs(b.y - a.y) >= SPRITES.treat.h + TREAT.BOB).toBe(true);
      }
    }
  });

  it('keeps two bones of a group TREAT.MIN_SCREEN_GAP apart on screen (DECISIONS.md, the open bugs fixed)', () => {
    // Measured: the closest are 11.2 px apart (a circle of 6, 5 px across and 10 up). Over seeds
    // 1 to 40 too, where 3 parks have an arc of 6 with no room to turn where it lies, and are laid
    // again at the clear turns alone.
    for (const [k, g] of groups.entries()) expect(screenGapPx(g.points), `group ${k}: ${g.shape} ${g.points.length}`).toBeGreaterThanOrEqual(TREAT.MIN_SCREEN_GAP);
    for (let seed = 1; seed <= 40; seed++) {
      for (const g of treatGroups(map, LEVEL_1.spawns.treats, seed)) expect(screenGapPx(g.points), `seed ${seed}: ${g.shape} ${g.points.length}`).toBeGreaterThanOrEqual(TREAT.MIN_SCREEN_GAP);
    }
  });

  it('turns only the groups that stacked two bones, where they lay: the rest of the park is as it was (DECISIONS.md, the open bugs fixed)', () => {
    // tests/fixtures/greenZoneTreats.json: the groups as laid before TREAT.MIN_SCREEN_GAP (at
    // 081d71e). 7 of them had two bones 10.2 to 10.6 px apart nearly straight up the screen: the
    // arcs of 5 and 6 and both diamonds of 5. Each keeps its shape and size, turned round its spot
    // (its middle moves 0.3 to 1.1 tiles); every other group keeps its exact points.
    const before = JSON.parse(readFileSync('tests/fixtures/greenZoneTreats.json', 'utf8')) as TreatGroup[];
    const stacked = before.flatMap((g, k) => (screenGapPx(g.points) < TREAT.MIN_SCREEN_GAP ? [k] : []));
    expect(stacked).toEqual([10, 11, 14, 19, 20, 21, 22]);
    expect(stacked.map((k) => `${before[k]!.shape} ${before[k]!.points.length}`)).toEqual(['arc 5', 'arc 6', 'arc 6', 'arc 5', 'diamond 5', 'diamond 5', 'arc 6']);
    expect(groups.length).toBe(before.length);
    const middle = (g: TreatGroup) => ({ x: g.points.reduce((s, p) => s + p.x, 0) / g.points.length, y: g.points.reduce((s, p) => s + p.y, 0) / g.points.length });
    for (const [k, g] of groups.entries()) {
      const was = before[k]!;
      if (!stacked.includes(k)) {
        expect(g, `group ${k}`).toEqual(was);
        continue;
      }
      expect([g.shape, g.points.length], `group ${k}`).toEqual([was.shape, was.points.length]);
      expect(g.points, `group ${k}`).not.toEqual(was.points);
      expect(Math.hypot(middle(g).x - middle(was).x, middle(g).y - middle(was).y), `group ${k}`).toBeLessThan(1.2);
    }
  });

  it('is not a trail to follow', () => {
    // Treats each within 1.6 tiles of the next chain no further than one group (an S trail of
    // 11 at most: the trails are short, and lead nowhere).
    expect(Math.max(...chains(treats, 1.6))).toBeLessThanOrEqual(largest);
    // Nor at 3 tiles: the old road trail (a treat every ~2.5 tiles) chained all 48 of its treats.
    expect(Math.max(...chains(treats, 3))).toBeLessThanOrEqual(largest);
  });

  it('covers the whole park: no reachable ground far from a treat', () => {
    // Measured: no dry reachable tile more than 10.1 tiles from a treat, 92 % within 6 (9.7
    // before TREAT.MIN_SCREEN_GAP turned 7 groups where they lay; 9.5 and 90 % before the S
    // trails; the 88 single treats before the groups: 10.1 and 96 %, grouping them leaves wider
    // gaps between groups).
    const gaps: number[] = [];
    for (let j = 0; j < map.height; j++) {
      for (let i = 0; i < map.width; i++) {
        const k = map.index(i, j);
        if (!map.playable[k] || reach[k]! < 0) continue;
        gaps.push(Math.min(...treats.map((p) => Math.hypot(p.x - i - 0.5, p.y - j - 0.5))));
      }
    }
    expect(Math.max(...gaps)).toBeLessThanOrEqual(10.5);
    expect(gaps.filter((g) => g <= 6).length / gaps.length).toBeGreaterThanOrEqual(0.88);
  });

  it('scatters them over the road, the loops, the lawns and the spine, start to exit', () => {
    const progress = treats.map((t) => map.progressAt(t.x, t.y));
    expect(Math.min(...progress)).toBeLessThan(0.1);
    expect(Math.max(...progress)).toBeGreaterThan(0.9);
    for (let band = 0; band < 5; band++) {
      const inBand = progress.filter((p) => p >= band / 5 && p < (band + 1) / 5).length;
      expect(inBand, `progress band ${band}`).toBeGreaterThanOrEqual(15);
    }
    const where = treats.map((t) => onRoad(t.x, t.y));
    const onTheRoad = where.filter((r) => r.dist <= 2).length;
    const away = where.filter((r) => r.dist >= 6);
    expect(onTheRoad).toBeGreaterThanOrEqual(15);
    expect(away.filter((r) => r.side < 0).length, 'west: the spine').toBeGreaterThanOrEqual(15);
    expect(away.filter((r) => r.side > 0).length, 'east: the loops').toBeGreaterThanOrEqual(15);
    const ground = new Set(treats.map((t) => map.groundAt(Math.floor(t.x), Math.floor(t.y))));
    expect(ground.has(Ground.Path) && ground.has(Ground.Grass)).toBe(true);
  });
});

describe('Energy', () => {
  it('drains while running and empties after a full sprint', () => {
    const e = new Energy();
    const sprint = ENERGY.MAX / ENERGY.DRAIN_RUN;
    let event = null;
    for (let t = 0; t < sprint + 0.1; t += 0.05) event = e.update(0.05, 'run') ?? event;
    expect(event).toBe('empty');
    expect(e.value).toBe(0);
    expect(e.canRun).toBe(false);
  });

  it("a sprint from full lasts 7 s, and walking refills it from empty in 3 s (the owner's numbers)", () => {
    expect([ENERGY.SPRINT_TIME, ENERGY.RECHARGE_TIME]).toEqual([7, 3]);
    const dt = 1 / 60;
    const e = new Energy();
    let ran = 0;
    while (e.update(dt, 'run') !== 'empty') ran += dt;
    expect(ran + dt).toBeCloseTo(7, 1);
    let walked = 0;
    while (e.value < ENERGY.MAX) {
      e.update(dt, 'walk');
      walked += dt;
    }
    expect(walked).toBeCloseTo(3, 1);
    // Standing still keeps recovering faster in the old proportion (24 to 13): full in 1.6 s.
    expect(ENERGY.RECOVER_IDLE / ENERGY.RECOVER_WALK).toBeCloseTo(24 / 13, 9);
    expect(ENERGY.MAX / ENERGY.RECOVER_IDLE).toBeCloseTo(1.625, 3);
  });

  it('stays tired until it recovers to MIN_TO_RUN', () => {
    const e = new Energy();
    e.value = 0.5;
    expect(e.update(1, 'run')).toBe('empty');
    const needed = ENERGY.MIN_TO_RUN / ENERGY.RECOVER_IDLE;
    expect(e.update(needed * 0.9, 'idle')).toBe(null);
    expect(e.canRun).toBe(false);
    expect(e.update(needed * 0.2, 'idle')).toBe('ready');
    expect(e.canRun).toBe(true);
  });

  it('recovers faster standing than walking, slower when hungry', () => {
    const idle = new Energy();
    const walk = new Energy();
    const hungry = new Energy();
    for (const e of [idle, walk, hungry]) e.value = 10;
    hungry.recovery = ENERGY.HUNGRY_RECOVERY;
    idle.update(1, 'idle');
    walk.update(1, 'walk');
    hungry.update(1, 'idle');
    expect(idle.value).toBeGreaterThan(walk.value);
    expect(hungry.value).toBeLessThan(idle.value);
    expect(idle.value).toBeLessThanOrEqual(ENERGY.MAX);
  });
});
