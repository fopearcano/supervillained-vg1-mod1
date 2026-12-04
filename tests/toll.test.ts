import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { COMBAT, PLAYER, STORY } from '../src/config';
import { animationDuration } from '../src/core/assets/animationTiming';
import { CHARACTERS, PLAY_AS } from '../src/core/assets/manifest';
import { dreamCostume } from '../src/systems/campaign/costumes';
import { damageFoe, newFoe } from '../src/systems/combat';
import { clearAt, clearWay, type Point } from '../src/systems/combat/cutOff';
import { othersBusy } from '../src/systems/combat/dirtyTrick';
import { newToll, spareFor, stepToll, storesInView, tollAllowed, tollTarget, type TollInput } from '../src/systems/combat/toll';
import { gridToScreen } from '../src/core/math/projection';
import type { LevelDef } from '../src/systems/world/level';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

const T = COMBAT.TOLL;
const DT = 1 / 60;

const mapOf = (rows: string[]) => new GameMap({ def: { id: 't' } as LevelDef, ...parseAsciiMap(rows) });

/** An open field 20 × 8 with a wall in the middle of its lower half (as tests/dirtyTrick.test.ts). */
const FIELD = mapOf([
  '######################',
  '#S...................#',
  '#....................#',
  '#....................#',
  '#....................#',
  '#..........#.........#',
  '#..........#.........#',
  '#..........#.........#',
  '#..........#........E#',
  '######################',
]);

/** Screen-up in grid space: (-1, -1). */
const UP = Math.atan2(-1, -1);
const standAt = (t: Point, turn: number): Point => ({ x: t.x + Math.cos(UP + turn) * T.STAND, y: t.y + Math.sin(UP + turn) * T.STAND });
const dist = (a: Point, b: Point) => Math.hypot(a.x - b.x, a.y - b.y);

beforeAll(() => {
  // Pure and deterministic: nothing here may draw a random number (the lock's seeded runs).
  vi.spyOn(Math, 'random').mockImplementation(() => {
    throw new Error('toll rules drew Math.random');
  });
});
afterAll(() => vi.restoreAllMocks());

describe('the spare stores (spareFor, tollAllowed)', () => {
  it('counts the stores over what the quota still needs; none once it is met, or with no quota', () => {
    expect(spareFor(18, 16, 0)).toBe(2);
    expect(spareFor(10, 16, 8)).toBe(2);
    expect(spareFor(5, 16, 16)).toBe(0);
    expect(spareFor(3, 0, 0)).toBe(0);
  });

  it('allows a toll only over KEEP spare stores and under TAKES taken', () => {
    expect(tollAllowed(2, 0)).toBe(true);
    expect(tollAllowed(T.KEEP, 0)).toBe(false);
    expect(tollAllowed(5, T.TAKES)).toBe(false);
    expect(tollAllowed(5, T.TAKES - 1)).toBe(true);
  });

  it.each([
    [18, 16],
    [30, 26],
    [26, 24],
    [44, 40],
    [28, 22],
    [19, 18],
  ])('never takes the quota out of reach (%i stores for %i)', (count, need) => {
    // A seeded local generator: the rules' own Math.random is forbidden here.
    let seed = count * 1000 + need;
    const next = () => {
      seed = (seed * 1664525 + 1013904223) % 4294967296;
      return seed / 4294967296;
    };
    let most = 0;
    for (let run = 0; run < 200; run++) {
      let remaining = count;
      let collected = 0;
      let taken = 0;
      for (let step = 0; step < 60 && collected < need; step++) {
        const r = next();
        if (r < 0.4 && remaining > 0) {
          remaining--;
          collected++;
        } else if (r < 0.8 && tollAllowed(spareFor(remaining, need, collected), taken)) {
          remaining--;
          taken++;
        }
        expect(remaining).toBeGreaterThanOrEqual(need - collected);
      }
      most = Math.max(most, taken);
      expect(taken).toBeLessThanOrEqual(T.TAKES);
    }
    if (count - need <= T.KEEP) expect(most).toBe(0);
    else expect(most).toBeGreaterThan(0);
  });
});

describe("Bagnaskiz's store (tollTarget)", () => {
  const foe = { x: 12.5, y: 3.5 };
  const p = { x: 6.5, y: 3.5 };
  const store = { x: 10.5, y: 3.5 };

  it('stands STAND behind the store (screen-up) when the ground there is clear', () => {
    const r = tollTarget(FIELD, foe, p, [store])!;
    expect(r.target).toEqual(store);
    const want = standAt(store, 0);
    expect(r.stand.x).toBeCloseTo(want.x, 9);
    expect(r.stand.y).toBeCloseTo(want.y, 9);
    expect(dist(r.stand, store)).toBeCloseTo(T.STAND, 9);
    expect(clearAt(FIELD, r.stand.x, r.stand.y, COMBAT.CUT_OFF.BODY)).toBe(true);
    expect(clearWay(FIELD, foe, r.stand)).toBe(true);
  });

  it('turns round the store when a wall is behind it (the first clear bearing of TURNS)', () => {
    // Against the top wall: screen-up of (14.5, 1.5) is in the wall.
    const t = { x: 14.5, y: 1.5 };
    const r = tollTarget(FIELD, { x: 16.5, y: 2.5 }, { x: 12.5, y: 5.5 }, [t])!;
    expect(r).not.toBeNull();
    const first = T.TURNS.findIndex((turn) => {
      const s = standAt(t, turn);
      return clearAt(FIELD, s.x, s.y, COMBAT.CUT_OFF.BODY) && clearWay(FIELD, { x: 16.5, y: 2.5 }, s);
    });
    expect(first).toBeGreaterThan(0);
    const want = standAt(t, T.TURNS[first]!);
    expect(r.stand.x).toBeCloseTo(want.x, 9);
    expect(r.stand.y).toBeCloseTo(want.y, 9);
  });

  it('skips stores beyond REACH of his feet, under TARGET_MIN or over SEEN from Zampanò', () => {
    const far = { x: 12.5 - T.REACH - 0.5, y: 6.5 };
    expect(tollTarget(FIELD, foe, { x: 2.5, y: 6.5 }, [far])).toBeNull();
    const underfoot = { x: p.x + T.TARGET_MIN - 0.2, y: p.y };
    expect(tollTarget(FIELD, foe, p, [underfoot])).toBeNull();
    const off = { x: 15.5, y: 3.5 };
    expect(dist(off, p)).toBeGreaterThan(T.SEEN);
    expect(tollTarget(FIELD, foe, p, [off])).toBeNull();
  });

  it('goes for the store nearest Zampanò; at a tie, the first in the walk', () => {
    const near = { x: 9.5, y: 3.5 };
    expect(tollTarget(FIELD, foe, p, [store, near])!.target).toEqual(near);
    const a = { x: 9.5, y: 2.5 };
    const b = { x: 9.5, y: 4.5 };
    expect(dist(a, p)).toBeCloseTo(dist(b, p), 9);
    expect(tollTarget(FIELD, foe, p, [a, b])!.target).toEqual(a);
    expect(tollTarget(FIELD, foe, p, [b, a])!.target).toEqual(b);
  });

  it('null with no straight way from his feet, or no store', () => {
    // Across the wall's lower half: the store within REACH and on screen, every stand cut off by the wall.
    const from = { x: 13.5, y: 7.5 };
    const t = { x: 8.5, y: 7.5 };
    const at = { x: 8.5, y: 4.5 };
    expect(dist(from, t)).toBeLessThanOrEqual(T.REACH);
    expect(dist(at, t)).toBeGreaterThanOrEqual(T.TARGET_MIN);
    expect(dist(at, t)).toBeLessThanOrEqual(T.SEEN);
    expect(tollTarget(FIELD, from, at, [t])).toBeNull();
    // From the same side, the same store is his.
    expect(tollTarget(FIELD, { x: 6.5, y: 4.5 }, { x: 6.5, y: 5.5 }, [t])).not.toBeNull();
    expect(tollTarget(FIELD, foe, p, [])).toBeNull();
  });
});

/** A step's input: at his feet `at`, Zampanò `player`, the pick given. */
function input(over: Partial<TollInput> = {}): TollInput {
  const at = over.at ?? { x: 12.5, y: 3.5 };
  const player = over.player ?? { x: 8.5, y: 3.5 };
  return {
    dt: DT,
    dist: dist(at, player),
    engaged: true,
    quiet: true,
    at,
    player,
    pick: () => ({ target: { x: 10.5, y: 3.5 }, stand: standAt({ x: 10.5, y: 3.5 }, 0) }),
    store: 'there',
    arrived: false,
    ...over,
  };
}

/** A toll already on its way (go). */
function going() {
  const k = newToll();
  const f = newFoe();
  k.t = 0;
  expect(stepToll(k, f, input())).toBe('go');
  return { k, f };
}

/** A toll already taking (on the stand). */
function taking() {
  const { k, f } = going();
  expect(stepToll(k, f, input({ at: k.stand, arrived: true }))).toBe('take');
  return { k, f };
}

describe('only a store in the view (storesInView)', () => {
  const T = COMBAT.TOLL;
  it('keeps the stores VIEW_INSET px or more inside the view, edges included, and nothing else', () => {
    const c = { x: 20.5, y: 20.5 };
    const s = gridToScreen(c.x, c.y);
    // A 216 x 400 view centred on the store's point.
    const view = { x: s.x - 108, y: s.y - 200, w: 216, h: 400 };
    expect(storesInView([c], view)).toEqual([c]);
    // Along the screen's x axis (gx + 1, gy - 1 is 32 px right): just inside, and just past, the inset.
    const right = (px: number) => ({ x: c.x + px / 32, y: c.y - px / 32 });
    const inside = right(108 - T.VIEW_INSET);
    const past = right(108 - T.VIEW_INSET + 0.5);
    expect(gridToScreen(inside.x, inside.y).x - s.x).toBeCloseTo(108 - T.VIEW_INSET, 9);
    expect(storesInView([inside, past], view)).toEqual([inside]);
    // The same at the left edge (the review: a left bound dropped or off by the inset is caught).
    const left = (px: number) => right(-px);
    expect(gridToScreen(left(108 - T.VIEW_INSET).x, left(108 - T.VIEW_INSET).y).x - s.x).toBeCloseTo(-(108 - T.VIEW_INSET), 9);
    expect(storesInView([left(108 - T.VIEW_INSET + 0.5), left(108 - T.VIEW_INSET)], view)).toEqual([left(108 - T.VIEW_INSET)]);
    // Below (gx + 1, gy + 1 is 16 px down) and above, and the order kept.
    const down = (px: number) => ({ x: c.x + px / 16, y: c.y + px / 16 });
    const low = down(200 - T.VIEW_INSET - 1);
    const lower = down(200 - T.VIEW_INSET + 1);
    const high = down(-(200 - T.VIEW_INSET - 1));
    const higher = down(-(200 - T.VIEW_INSET + 1));
    expect(storesInView([high, lower, c, higher, low], view)).toEqual([high, c, low]);
    // Exactly at the inset above and below: kept; half a pixel past it: not (the edges included).
    const top = down(-(200 - T.VIEW_INSET));
    const bottom = down(200 - T.VIEW_INSET);
    expect(gridToScreen(bottom.x, bottom.y).y - s.y).toBeCloseTo(200 - T.VIEW_INSET, 9);
    expect(storesInView([down(-(200 - T.VIEW_INSET + 0.5)), top, bottom, down(200 - T.VIEW_INSET + 0.5)], view)).toEqual([top, bottom]);
    expect(storesInView([], view)).toEqual([]);
  });

  it("keeps the ring (STORY.PICKUP_RADIUS on the ground, drawn in drawToll) inside the view", () => {
    expect(T.VIEW_INSET).toBeGreaterThanOrEqual(STORY.PICKUP_RADIUS * Math.SQRT2 * 16);
  });
});

describe('the toll (stepToll)', () => {
  it('waits FIRST seconds, then sets off toward the stand with time for the way and SLACK', () => {
    const k = newToll();
    const f = newFoe();
    expect(k.t).toBe(T.FIRST);
    let ev = 'none';
    let n = 0;
    while (ev === 'none' && n < 1000) {
      ev = stepToll(k, f, input());
      n++;
    }
    expect(ev).toBe('go');
    expect(n * DT).toBeCloseTo(T.FIRST, 1);
    expect(k.phase).toBe('go');
    expect(k.target).toEqual({ x: 10.5, y: 3.5 });
    const way = dist({ x: 12.5, y: 3.5 }, k.stand);
    expect(k.t).toBeCloseTo(way / T.SPEED + T.SLACK, 9);
  });

  it('never starts too close, off range, while another foe moves, staggered, mid-swing or routed: the clock left as it is', () => {
    const cases: Array<[string, Partial<TollInput>, (f: ReturnType<typeof newFoe>) => void]> = [
      ['too close', { player: { x: 12.5 - T.MIN + 0.1, y: 3.5 } }, () => {}],
      ['not engaged', { engaged: false }, () => {}],
      ['not quiet', { quiet: false }, () => {}],
      ['staggered', {}, (f) => (f.stun = 0.3)],
      ['mid-swing', {}, (f) => (f.windup = 0.3)],
    ];
    for (const [why, over, set] of cases) {
      const k = newToll();
      const f = newFoe();
      k.t = 0;
      set(f);
      expect(stepToll(k, f, input(over)), why).toBe('none');
      expect(k.phase, why).toBe('ready');
      expect(k.t, why).toBe(0);
    }
    const k = newToll();
    const f = newFoe();
    k.t = 0;
    f.routed = true;
    expect(stepToll(k, f, input())).toBe('none');
    expect(k.t).toBe(0);
  });

  it('looks again after RETRY only when there is no store to take', () => {
    const k = newToll();
    const f = newFoe();
    k.t = 0;
    expect(stepToll(k, f, input({ pick: () => null }))).toBe('none');
    expect(k.t).toBe(T.RETRY);
    expect(k.phase).toBe('ready');
  });

  it('takes on arrival (the feet kept for the shove), and the store is taken after TAKE', () => {
    const { k, f } = going();
    const feet = { x: k.stand.x + 0.1, y: k.stand.y };
    expect(stepToll(k, f, input({ at: feet, arrived: true }))).toBe('take');
    expect(k.phase).toBe('take');
    expect(k.t).toBe(T.TAKE);
    expect(k.at).toEqual(feet);
    let ev = 'none';
    let n = 0;
    while (ev === 'none' && n < 1000) {
      ev = stepToll(k, f, input({ at: feet, arrived: true }));
      n++;
    }
    expect(ev).toBe('taken');
    expect(n * DT).toBeCloseTo(T.TAKE, 1);
    expect(k.phase).toBe('ready');
    expect(k.t).toBe(T.AGAIN);
  });

  it('ticks the swing cooldown on the way and in the take (no swing in between)', () => {
    const { k, f } = going();
    f.cooldown = 1;
    stepToll(k, f, input());
    expect(f.cooldown).toBeCloseTo(1 - DT, 9);
    stepToll(k, f, input({ at: k.stand, arrived: true }));
    stepToll(k, f, input({ at: k.stand, arrived: true }));
    expect(f.cooldown).toBeCloseTo(1 - 3 * DT, 9);
  });

  it('a bark or a blow on the way or in the take stops it, with COOLDOWN', () => {
    for (const phase of ['go', 'take'] as const) {
      const { k, f } = phase === 'go' ? going() : taking();
      damageFoe(f, COMBAT.BARK.DAMAGE, COMBAT.BARK.STUN, false);
      expect(stepToll(k, f, input({ at: k.stand, arrived: true })), phase).toBe('stopped');
      expect(k.phase).toBe('ready');
      expect(k.t).toBe(T.COOLDOWN);
    }
  });

  it('a shove off his spot stops the take (over SPOT_SLACK), not under it', () => {
    let { k, f } = taking();
    expect(stepToll(k, f, input({ at: { x: k.at.x + T.SPOT_SLACK - 0.01, y: k.at.y }, arrived: true }))).toBe('none');
    ({ k, f } = taking());
    expect(stepToll(k, f, input({ at: { x: k.at.x + T.SPOT_SLACK + 0.01, y: k.at.y }, arrived: true }))).toBe('stopped');
    expect(k.t).toBe(T.COOLDOWN);
  });

  it('Zampanò on the store foils it, even at PICKUP_RADIUS and on the step the take would end', () => {
    const { k, f } = taking();
    k.t = DT / 2;
    const on = { x: k.target.x - STORY.PICKUP_RADIUS, y: k.target.y };
    expect(stepToll(k, f, input({ at: k.stand, arrived: true, player: on }))).toBe('foiled');
    expect(k.phase).toBe('ready');
    expect(k.t).toBe(T.COOLDOWN);
    const g = going();
    expect(stepToll(g.k, g.f, input({ store: 'gone' }))).toBe('foiled');
  });

  it('gives up silently when the store is no longer spare, or the trot never gets there (AGAIN)', () => {
    let { k, f } = taking();
    expect(stepToll(k, f, input({ at: k.stand, arrived: true, store: 'closed' }))).toBe('abort');
    expect(k.t).toBe(T.AGAIN);
    ({ k, f } = going());
    let ev = 'none';
    for (let n = 0; n < 2000 && ev === 'none'; n++) ev = stepToll(k, f, input());
    expect(ev).toBe('abort');
    expect(k.t).toBe(T.AGAIN);
  });

  it('a routed foe stops nothing and changes nothing', () => {
    const { k, f } = taking();
    f.routed = true;
    const before = JSON.stringify(k);
    expect(stepToll(k, f, input({ at: k.stand, arrived: true }))).toBe('none');
    expect(JSON.stringify(k)).toBe(before);
  });
});

describe('one bully move at a time (othersBusy) and the toll', () => {
  it("sees another foe's trot or take; not itself, not the ready, not the routed", () => {
    const self = newFoe();
    const other = newFoe();
    other.toll = newToll();
    expect(othersBusy([self, other], self)).toBe(false);
    other.toll.phase = 'go';
    expect(othersBusy([self, other], self)).toBe(true);
    expect(othersBusy([other], other)).toBe(false);
    other.toll.phase = 'take';
    expect(othersBusy([self, other], self)).toBe(true);
    other.routed = true;
    expect(othersBusy([self, other], self)).toBe(false);
  });
});

describe('the toll numbers (COMBAT.TOLL)', () => {
  it('keep the bark, the walk, the store and the telegraphs fair', () => {
    expect(T.MIN).toBeGreaterThan(COMBAT.BARK.RADIUS);
    expect(T.TARGET_MIN).toBeGreaterThan(STORY.PICKUP_RADIUS);
    expect(T.SPEED).toBeLessThan(PLAYER.WALK_SPEED);
    // Time to walk into bark range of the stand and bark, or onto the store, even from SEEN.
    expect(T.TAKE).toBeGreaterThanOrEqual((T.SEEN + T.STAND - COMBAT.BARK.RADIUS) / PLAYER.WALK_SPEED + 0.5);
    expect(T.TAKE).toBeGreaterThanOrEqual((T.SEEN - STORY.PICKUP_RADIUS) / PLAYER.WALK_SPEED + 0.5);
    expect(T.TAKE).toBeGreaterThanOrEqual(COMBAT.BARK.COOLDOWN);
    expect(T.COOLDOWN).toBeGreaterThan(T.TAKE);
    expect(T.RANGE).toBeGreaterThanOrEqual(COMBAT.FOE.CHASE_RADIUS);
    expect(T.SEEN).toBeGreaterThan(T.TARGET_MIN);
    expect(T.KEEP).toBeGreaterThanOrEqual(1);
    expect(T.TAKES).toBeGreaterThanOrEqual(1);
    expect(T.TURNS[0]).toBe(0);
  });

  it('stand him behind the store, so it is drawn in front of his paws (painter: gx + gy + depthBias)', () => {
    // A pickup's depthBias is -0.2 (walkStep.ts, PickupEntity), an actor's 0; his goto stops up to
    // 0.15 tiles short of the stand in any direction (actor.ts), which moves gx + gy by 0.15 × √2.
    const PICKUP_BIAS = -0.2;
    const UP = Math.atan2(-1, -1);
    for (const turn of T.TURNS) {
      const a = UP + turn;
      const sum = T.STAND * (Math.cos(a) + Math.sin(a));
      expect(sum + 0.15 * Math.SQRT2, `turn ${turn}`).toBeLessThan(PICKUP_BIAS);
    }
  });

  it("fit Bagnaskiz's delivered eat clip, plain and crowned: BITES bites in TAKE, never too fast", () => {
    for (const key of ['bagnaskiz', 'bagnaskizEmperor'] as const) {
      const clip = CHARACTERS[key].anims.eat;
      expect(clip, key).toBeDefined();
      expect(T.TAKE, key).toBeGreaterThanOrEqual(animationDuration(clip!));
      const rate = (T.BITES * animationDuration(clip!)) / T.TAKE;
      expect(rate, key).toBeGreaterThanOrEqual(1);
      expect(rate, key).toBeLessThanOrEqual(1.5);
    }
  });

  it('his dream faces keep the eat clip, whoever Zampanò is played as', () => {
    for (const key of ['bagnaskiz', 'bagnaskizEmperor'] as const) {
      for (const ch of [2, 3, 5, 6, 7]) {
        for (const as of PLAY_AS) {
          const k = dreamCostume(key, ch, as);
          expect(CHARACTERS[k as keyof typeof CHARACTERS]?.anims.eat, `${key} ${ch} ${as}`).toBeDefined();
        }
      }
    }
  });
});
