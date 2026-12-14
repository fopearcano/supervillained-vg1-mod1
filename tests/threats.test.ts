import { describe, expect, it } from 'vitest';
import { AMBUSH, ATTACK, BALL, BARK } from '../src/config';
import { dirFromGridVector, dirToGridVector } from '../src/core/math/projection';
import {
  AttackDirector,
  barkAims,
  barkAllowed,
  barkReadiness,
  fleeDirection,
  heldByBully,
  inBarkCone,
  magnetPull,
  nearestBully,
  PollutionWaveDirector,
} from '../src/systems/greenZone/threatLogic';
import { parseAsciiMap, type LevelDef } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

describe('bark cone', () => {
  it('hits targets in front within range', () => {
    expect(inBarkCone(0, 0, 1, 0, 2, 0, 2.8, 0.75)).toBe(true);
    expect(inBarkCone(0, 0, 1, 0, 2, 0.5, 2.8, 0.75)).toBe(true);
  });
  it('misses targets behind, to the side or too far', () => {
    expect(inBarkCone(0, 0, 1, 0, -2, 0, 2.8, 0.75)).toBe(false);
    expect(inBarkCone(0, 0, 1, 0, 0, 2, 2.8, 0.75)).toBe(false);
    expect(inBarkCone(0, 0, 1, 0, 3, 0, 2.8, 0.75)).toBe(false);
  });
  it('always hits when touching', () => {
    expect(inBarkCone(0, 0, 1, 0, -0.2, 0.1, 2.8, 0.75)).toBe(true);
  });
});

describe('ball magnet', () => {
  it('is zero outside, strongest at the ball and monotonic', () => {
    expect(magnetPull(BALL.MAGNET_RADIUS, BALL.MAGNET_RADIUS, BALL.MAGNET_STRENGTH)).toBe(0);
    expect(magnetPull(0, BALL.MAGNET_RADIUS, BALL.MAGNET_STRENGTH)).toBeCloseTo(BALL.MAGNET_STRENGTH, 9);
    let prev = Infinity;
    for (let d = 0; d < BALL.MAGNET_RADIUS; d += 0.25) {
      const p = magnetPull(d, BALL.MAGNET_RADIUS, BALL.MAGNET_STRENGTH);
      expect(p).toBeLessThanOrEqual(prev);
      prev = p;
    }
  });
  it('running escapes, walking near the ball does not', async () => {
    const { PLAYER } = await import('../src/config');
    expect(PLAYER.RUN_SPEED).toBeGreaterThan(BALL.MAGNET_STRENGTH);
    expect(magnetPull(0.6, BALL.MAGNET_RADIUS, BALL.MAGNET_STRENGTH)).toBeGreaterThan(PLAYER.WALK_SPEED);
  });
});

describe('flee direction', () => {
  const def = { id: 't' } as LevelDef;
  const map = new GameMap({ def, ...parseAsciiMap(['#########', '#S......#', '#.......#', '#.......#', '#......E#', '#########']) });
  it('runs away from the chaser', () => {
    const d = fleeDirection(map, 4.5, 2.5, 2.5, 2.5, { x: 0, y: 0 }, 0.22, () => 0.5);
    expect(d.x).toBeGreaterThan(0.5);
  });
  it('avoids walls', () => {
    const d = fleeDirection(map, 7.4, 2.5, 5.5, 2.5, { x: 1, y: 0 }, 0.22, () => 0.5);
    expect(map.circleBlocked(7.4 + d.x * 0.6, 2.5 + d.y * 0.6, 0.22)).toBe(false);
  });
});

describe('attack director', () => {
  it('starts when health drops below the threshold and ends only after the pug left and health recovered', () => {
    const a = new AttackDirector(ATTACK.HEALTH_THRESHOLD, null);
    expect(a.update(1, 1, 0, true)).toBe(null);
    expect(a.update(1, ATTACK.HEALTH_THRESHOLD - 0.01, 0, true)).toBe('start');
    expect(a.intensity(ATTACK.HEALTH_THRESHOLD - 0.01)).toBeGreaterThan(ATTACK.BASE_INTENSITY);
    // Pug still around → keeps going even if healthy.
    expect(a.update(1, 1, 0, false)).toBe(null);
    // Pug gone but zone still sick → keeps going.
    expect(a.update(1, ATTACK.HEALTH_THRESHOLD - 0.02, 0, true)).toBe(null);
    expect(a.update(1, 1, 0, true)).toBe('end');
    expect(a.intensity(0.5)).toBe(0);
  });

  it('respects the cooldown', () => {
    const a = new AttackDirector(0.95, null);
    a.update(1, 0.9, 0, true);
    a.update(1, 1, 0, true);
    expect(a.update(1, 0.9, 0, true)).toBe(null);
    expect(a.update(ATTACK.COOLDOWN - 2, 0.9, 0, true)).toBe(null);
    expect(a.update(1.5, 0.9, 0, true)).toBe('start');
  });

  it('fires the scripted attack once', () => {
    const a = new AttackDirector(0.95, 0.5);
    expect(a.update(1, 1, 0.4, true)).toBe(null);
    expect(a.update(1, 1, 0.55, true)).toBe('start');
    expect(a.update(1, 1, 0.6, true)).toBe('end');
    expect(a.update(ATTACK.COOLDOWN + 1, 1, 0.8, true)).toBe(null);
  });

  it('intensity grows with the deficit', () => {
    const a = new AttackDirector(0.95, null);
    a.update(1, 0.9, 0, false);
    expect(a.intensity(0.95)).toBeCloseTo(ATTACK.BASE_INTENSITY, 9);
    expect(a.intensity(0.95 - ATTACK.FULL_INTENSITY_DEFICIT)).toBeCloseTo(1, 9);
  });
});

describe('pollution wave director', () => {
  const waves = [
    { progress: 0.7, count: 3, radius: 3, strength: 0.9, distance: [2, 8] as const },
    { progress: 0.2, count: 1, radius: 2, strength: 0.7, distance: [3, 6] as const },
    { progress: 0.45, count: 2, radius: 2.5, strength: 0.8, distance: [3, 7] as const },
  ];

  it('sorts milestones and emits each wave exactly once', () => {
    const d = new PollutionWaveDirector(waves);
    expect(d.remaining).toBe(3);
    expect(d.update(0.1)).toEqual([]);
    expect(d.update(0.21).map((w) => w.progress)).toEqual([0.2]);
    expect(d.update(0.6).map((w) => w.progress)).toEqual([0.45]);
    expect(d.update(0.6)).toEqual([]);
    expect(d.update(1).map((w) => w.progress)).toEqual([0.7]);
    expect(d.remaining).toBe(0);
  });

  it('returns every crossed milestone after a large progress jump', () => {
    const d = new PollutionWaveDirector(waves);
    expect(d.update(0.8).map((w) => w.progress)).toEqual([0.2, 0.45, 0.7]);
  });
});

/**
 * Bullied, he can still bark back (the owner): the bark rule of the Green Zone. Zampanò's states
 * and whether each one lets him move (entities/zampano.ts, LOCKS_MOVEMENT; tests/barkBack.test.ts
 * checks the same against the real Zampano).
 */
const STATES: ReadonlyArray<[string, boolean]> = [
  ['free', true],
  ['bark', true],
  ['eat', true],
  ['sniff', true],
  ['pee', false],
  ['poop', false],
  ['fetch', false],
  ['hurt', false],
  ['scared', false],
  ['drink', false],
  ['exit', false],
];

describe('the bark rule: held by a bully he still barks', () => {
  it("barks free, and held by a bully (the pug's bump, the band's fright), off its cooldown", () => {
    const allowed = STATES.filter(([state, controllable]) => barkAllowed(state, controllable, 0)).map(([s]) => s);
    expect(allowed).toEqual(['free', 'bark', 'eat', 'sniff', 'hurt', 'scared']);
    expect(heldByBully('hurt') && heldByBully('scared')).toBe(true);
    expect(STATES.filter(([s]) => heldByBully(s)).map(([s]) => s)).toEqual(['hurt', 'scared']);
  });

  it('a pee, a squat, a drink, a fetch or the exit still hold the bark', () => {
    for (const state of ['pee', 'poop', 'fetch', 'drink', 'exit']) expect(barkAllowed(state, false, 0)).toBe(false);
  });

  it('never during the cooldown, whatever holds him', () => {
    for (const [state, controllable] of STATES) {
      expect(barkAllowed(state, controllable, 0.01)).toBe(false);
      expect(barkAllowed(state, controllable, BARK.COOLDOWN)).toBe(false);
    }
    // Run down (a step can take it just under 0): it goes.
    expect(barkAllowed('free', true, -0.005)).toBe(true);
  });

  it("the BARK button's ring: the cooldown run down, empty while the bark is held by a pee, a squat...", () => {
    expect(barkReadiness('free', true, 0, BARK.COOLDOWN)).toBe(1);
    expect(barkReadiness('free', true, -0.01, BARK.COOLDOWN)).toBe(1);
    expect(barkReadiness('bark', true, BARK.COOLDOWN, BARK.COOLDOWN)).toBe(0);
    expect(barkReadiness('free', true, BARK.COOLDOWN / 2, BARK.COOLDOWN)).toBeCloseTo(0.5, 9);
    // Frightened or bumped he can bark: the ring says so.
    expect(barkReadiness('scared', false, 0, BARK.COOLDOWN)).toBe(1);
    expect(barkReadiness('hurt', false, 0, BARK.COOLDOWN)).toBe(1);
    for (const state of ['pee', 'poop', 'fetch', 'drink', 'exit']) expect(barkReadiness(state, false, 0, BARK.COOLDOWN)).toBe(0);
    // Every state agrees with the rule: full ring <=> a press barks now.
    for (const [state, controllable] of STATES) expect(barkReadiness(state, controllable, 0, BARK.COOLDOWN) === 1).toBe(barkAllowed(state, controllable, 0));
  });

  it('aims at a bully only while one holds him or the band frightens him (free, he barks where he faces)', () => {
    expect(barkAims('hurt', false)).toBe(true);
    expect(barkAims('scared', false)).toBe(true);
    expect(barkAims('free', true)).toBe(true);
    for (const state of ['free', 'bark', 'eat', 'sniff']) expect(barkAims(state, false)).toBe(false);
  });
});

describe('the nearest bully in reach', () => {
  it('picks the nearest within its own reach, none out of reach', () => {
    const pug = { x: 2, y: 0, reach: BARK.RANGE, who: 'pug' };
    const far = { x: 0, y: 3.2, reach: AMBUSH.BARK_BACK_RANGE, who: 'jack' };
    expect(nearestBully(0, 0, [far, pug])?.who).toBe('pug');
    // The band reaches farther than the pug: at 3.2 tiles only a band member is answered.
    expect(nearestBully(0, 0, [{ ...pug, x: 3.2 }, far])?.who).toBe('jack');
    expect(nearestBully(0, 0, [{ ...pug, x: 3 }])).toBe(null);
    expect(nearestBully(0, 0, [{ ...far, y: AMBUSH.BARK_BACK_RANGE + 0.01 }])).toBe(null);
    expect(nearestBully(0, 0, [])).toBe(null);
  });

  it('on a tie, the first listed', () => {
    const a = { x: 1, y: 0, reach: 3, who: 'a' };
    const b = { x: 0, y: 1, reach: 3, who: 'b' };
    expect(nearestBully(0, 0, [a, b])?.who).toBe('a');
    expect(nearestBully(0, 0, [b, a])?.who).toBe('b');
  });

  it('turned to it (8 facings), his bark reaches it: a bump from any side is answered', () => {
    for (let k = 0; k < 64; k++) {
      const a = (k / 64) * Math.PI * 2;
      for (const [d, range, half] of [
        [BARK.RANGE - 0.05, BARK.RANGE, BARK.HALF_ANGLE],
        [AMBUSH.BARK_BACK_RANGE - 0.05, AMBUSH.BARK_BACK_RANGE, AMBUSH.BARK_BACK_HALF_ANGLE],
      ] as const) {
        const tx = Math.cos(a) * d;
        const ty = Math.sin(a) * d;
        const f = dirToGridVector(dirFromGridVector(tx, ty, 'N'));
        expect(inBarkCone(0, 0, f.x, f.y, tx, ty, range, half)).toBe(true);
      }
    }
  });
});
