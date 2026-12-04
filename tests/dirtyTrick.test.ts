import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { COMBAT, DIFFICULTY, PLAYER, STORY } from '../src/config';
import { animationDuration } from '../src/core/assets/animationTiming';
import { CHARACTERS } from '../src/core/assets/manifest';
import { damageFoe, newFoe } from '../src/systems/combat';
import { clearAt, clearWay, newRush, type Point } from '../src/systems/combat/cutOff';
import { newTrick, othersBusy, stepPile, stepTrick, trickSpot, type Pile, type TrickInput } from '../src/systems/combat/dirtyTrick';
import type { LevelDef } from '../src/systems/world/level';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

const T = COMBAT.TRICK;
const DT = 1 / 60;

const mapOf = (rows: string[]) => new GameMap({ def: { id: 't' } as LevelDef, ...parseAsciiMap(rows) });

/** An open field 20 × 8 with a wall in the middle of its lower half (as tests/cutOff.test.ts). */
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

/** Two decks joined by a gangplank two tiles wide over deep water (4.3's decks, in small). */
const DECKS = mapOf([
  '##############',
  '#S...~~~~....#',
  '#....~~~~....#',
  '#....^^^^....#',
  '#....^^^^....#',
  '#....~~~~....#',
  '#....~~~~...E#',
  '##############',
]);

/** The spot BESIDE tiles from the store `t`, turned `turn` radians off the way to Zampanò at `p`. */
const beside = (t: Point, p: Point, turn: number): Point => {
  const a = Math.atan2(p.y - t.y, p.x - t.x) + turn;
  return { x: t.x + Math.cos(a) * T.BESIDE, y: t.y + Math.sin(a) * T.BESIDE };
};
const dist = (a: Point, b: Point) => Math.hypot(a.x - b.x, a.y - b.y);

/** Every rule a chosen spot keeps. */
function expectFair(map: GameMap, from: Point, p: Point, stores: Point[], piles: Point[], spot: Point): void {
  expect(clearAt(map, spot.x, spot.y, T.ROOM)).toBe(true);
  expect(clearWay(map, from, spot)).toBe(true);
  for (const s of stores) expect(dist(s, spot)).toBeGreaterThanOrEqual(T.BESIDE - 1e-6);
  for (const q of piles) expect(dist(q, spot)).toBeGreaterThanOrEqual(T.PILE_GAP);
  expect(dist(spot, p)).toBeGreaterThanOrEqual(T.CLEAR);
  expect(dist(spot, p)).toBeLessThanOrEqual(T.SEEN);
}

beforeAll(() => {
  // Pure and deterministic: nothing here may draw a random number (the lock's seeded runs).
  vi.spyOn(Math, 'random').mockImplementation(() => {
    throw new Error('Math.random in the dirty trick');
  });
});
afterAll(() => vi.restoreAllMocks());

describe("Watson's spot (trickSpot)", () => {
  const foe = { x: 10.5, y: 3.5 };
  const p = { x: 4.5, y: 4.5 };
  const store = { x: 8.5, y: 4.5 };

  it("goes beside the store nearest Zampanò, on his side", () => {
    const far = { x: 13.5, y: 2.5 };
    const r = trickSpot(FIELD, foe, p, [far, store], [])!;
    expect(r.target).toEqual(store);
    expect(r.spot.x).toBeCloseTo(beside(store, p, 0).x, 9);
    expect(r.spot.y).toBeCloseTo(beside(store, p, 0).y, 9);
    expectFair(FIELD, foe, p, [far, store], [], r.spot);
  });

  it('turns round the store when a wall is in the way (TURNS, in turn)', () => {
    const t = { x: 12.6, y: 4.6 };
    const z = { x: 9, y: 7 };
    const from = { x: 14.5, y: 3.5 };
    for (const turn of [0, 0.6, -0.6]) expect(clearAt(FIELD, beside(t, z, turn).x, beside(t, z, turn).y, T.ROOM)).toBe(false);
    const r = trickSpot(FIELD, from, z, [t], [])!;
    expect(r.spot.x).toBeCloseTo(beside(t, z, 1.2).x, 9);
    expect(r.spot.y).toBeCloseTo(beside(t, z, 1.2).y, 9);
    expectFair(FIELD, from, z, [t], [], r.spot);
  });

  it('falls back to the next store when no bearing round the first is fair', () => {
    const from = { x: 9.5, y: 7.5 };
    const z = { x: 9.5, y: 3.5 };
    const boxed = { x: 12.5, y: 7.5 };
    const open = { x: 5.5, y: 7.5 };
    expect(dist(boxed, z)).toBeLessThan(dist(open, z));
    expect(trickSpot(FIELD, from, z, [boxed], [])).toBeNull();
    const r = trickSpot(FIELD, from, z, [boxed, open], [])!;
    expect(r.target).toEqual(open);
    expectFair(FIELD, from, z, [boxed, open], [], r.spot);
  });

  it('leaves alone a store Zampanò is about to take, and one out of his own patch', () => {
    expect(trickSpot(FIELD, foe, p, [{ x: 6.5, y: 4.5 }], [])).toBeNull(); // 2 from Zampanò
    expect(trickSpot(FIELD, { x: 18.5, y: 3.5 }, p, [store], [])).toBeNull(); // 10 from Watson
    expect(trickSpot(FIELD, foe, p, [], [])).toBeNull();
  });

  it('keeps every store clear: never within BESIDE of another one', () => {
    const z = { x: 4.9, y: 4.5 };
    const other = beside(store, z, 0); // 2.3 from Zampanò: no target, still a store to keep clear
    const r = trickSpot(FIELD, foe, z, [store, other], [])!;
    expect(r.target).toEqual(store);
    expect(r.spot.x).toBeCloseTo(beside(store, z, 1.2).x, 9);
    expectFair(FIELD, foe, z, [store, other], [], r.spot);
  });

  it('never puts two piles near each other', () => {
    expect(trickSpot(FIELD, foe, p, [store], [beside(store, p, 0)])).toBeNull();
    const pile = { x: 3, y: 2 };
    const r = trickSpot(FIELD, foe, p, [store], [pile])!;
    expectFair(FIELD, foe, p, [store], [pile], r.spot);
  });

  it('keeps the spot off his feet and on the screen (CLEAR to SEEN from Zampanò)', () => {
    const near = trickSpot(FIELD, foe, { x: 5.9, y: 4.5 }, [store], [])!;
    expect(dist(beside(store, { x: 5.9, y: 4.5 }, 0), { x: 5.9, y: 4.5 })).toBeLessThan(T.CLEAR);
    expectFair(FIELD, foe, { x: 5.9, y: 4.5 }, [store], [], near.spot);
    expect(trickSpot(FIELD, { x: 11.5, y: 3.5 }, { x: 3.5, y: 2.5 }, [{ x: 10.5, y: 2.5 }], [])).toBeNull();
  });

  it('only where he can trot in a straight line', () => {
    const t = { x: 8.5, y: 7.5 };
    const z = { x: 5.5, y: 7.5 };
    expect(trickSpot(FIELD, { x: 12.5, y: 7.5 }, z, [t], [])).toBeNull(); // the wall between
    expect(trickSpot(FIELD, { x: 10.3, y: 7.5 }, z, [t], [])).not.toBeNull();
  });

  it('never on a gangplank or anywhere narrower than twice ROOM', () => {
    // Zampanò across the plank: the spot toward him would be on it.
    const t = { x: 3, y: 3.5 };
    const z = { x: 11, y: 4 };
    const r = trickSpot(DECKS, { x: 2.5, y: 2.5 }, z, [t], []);
    if (r) expect(DECKS.groundAt(Math.floor(r.spot.x), Math.floor(r.spot.y))).not.toBe(12);
    for (let x = 5.05; x < 9; x += 0.1) for (let y = 3.05; y < 5; y += 0.1) expect(clearAt(DECKS, x, y, T.ROOM)).toBe(false);
  });

  it('keeps every rule wherever Zampanò stands round him (FIELD)', () => {
    const stores = [{ x: 8.5, y: 4.5 }, { x: 13.5, y: 2.5 }, { x: 6.5, y: 7.5 }, { x: 14.5, y: 6.5 }];
    const piles = [{ x: 3.5, y: 1.5 }];
    let found = 0;
    for (let j = 1; j < 9; j++)
      for (let i = 1; i < 21; i++) {
        const z = { x: i + 0.5, y: j + 0.5 };
        const d = dist(z, foe);
        if (!FIELD.isWalkable(i, j) || d < 2.4 || d > 5) continue;
        const r = trickSpot(FIELD, foe, z, stores, piles);
        if (!r) continue;
        found++;
        expectFair(FIELD, foe, z, stores, piles, r.spot);
        expect(dist(r.target, foe)).toBeLessThanOrEqual(T.REACH);
        expect(dist(r.target, z)).toBeGreaterThanOrEqual(T.TARGET_MIN);
      }
    expect(found).toBeGreaterThan(10);
  });
});

/** A trick foe, as story/walk/combat.ts arms one. */
function trickster(): { f: ReturnType<typeof newFoe>; k: ReturnType<typeof newTrick> } {
  const f = newFoe(2);
  const k = newTrick();
  f.trick = k;
  return { f, k };
}

const SPOT = { spot: { x: 6, y: 4 }, target: { x: 7, y: 4 } };
const input = (over: Partial<TrickInput> = {}): TrickInput => ({
  dt: DT,
  dist: 3,
  engaged: true,
  quiet: true,
  at: { x: 9, y: 4 },
  spot: () => SPOT,
  targetThere: true,
  arrived: false,
  ...over,
});

/** Steps the trick for `seconds`; the events in order (no 'none'). */
function run(k: ReturnType<typeof newTrick>, f: ReturnType<typeof newFoe>, seconds: number, over: Partial<TrickInput> = {}): string[] {
  const out: string[] = [];
  for (let t = 0; t < seconds - 1e-9; t += DT) {
    const ev = stepTrick(k, f, input(over));
    if (ev !== 'none') out.push(ev);
  }
  return out;
}

/** Ready → go → squat: the trick on its spot, squatting. */
function squatting(): { f: ReturnType<typeof newFoe>; k: ReturnType<typeof newTrick> } {
  const s = trickster();
  s.k.t = 0;
  expect(stepTrick(s.k, s.f, input())).toBe('go');
  expect(stepTrick(s.k, s.f, input({ at: SPOT.spot, arrived: true }))).toBe('squat');
  return s;
}

describe('the trick (stepTrick)', () => {
  it('waits FIRST seconds, then starts toward the spot', () => {
    const { f, k } = trickster();
    expect(k.t).toBe(T.FIRST);
    expect(run(k, f, T.FIRST - 0.1)).toEqual([]);
    let ev = 'none';
    for (let n = 0; n < 12 && ev === 'none'; n++) ev = stepTrick(k, f, input());
    expect(ev).toBe('go');
    expect(k.phase).toBe('go');
    expect(k.spot).toEqual(SPOT.spot);
    expect(k.target).toEqual(SPOT.target);
    expect(k.t).toBeCloseTo(3 / T.SPEED + T.SLACK, 9);
  });

  it('never starts too close, off his patch, while another foe moves, staggered, mid-swing, routed or spent', () => {
    const cases: Array<[Partial<TrickInput>, (f: ReturnType<typeof newFoe>, k: ReturnType<typeof newTrick>) => void]> = [
      [{ dist: T.MIN - 0.01 }, () => {}],
      [{ engaged: false }, () => {}],
      [{ quiet: false }, () => {}],
      [{}, (f) => (f.stun = 0.5)],
      [{}, (f) => (f.windup = 0.3)],
      [{}, (f) => (f.routed = true)],
      [{}, (_f, k) => (k.left = 0)],
    ];
    for (const [over, set] of cases) {
      const { f, k } = trickster();
      k.t = 0;
      set(f, k);
      expect(stepTrick(k, f, input(over)), JSON.stringify(over)).toBe('none');
      expect(k.phase).toBe('ready');
    }
  });

  it('looks again after RETRY when there is no spot', () => {
    const { f, k } = trickster();
    k.t = 0;
    expect(stepTrick(k, f, input({ spot: () => null }))).toBe('none');
    expect(k.t).toBe(T.RETRY);
    expect(k.phase).toBe('ready');
  });

  it('squats on arrival and leaves exactly one pile after SQUAT', () => {
    const { f, k } = squatting();
    expect(k.t).toBe(T.SQUAT);
    expect(run(k, f, T.SQUAT - 0.05, { at: SPOT.spot })).toEqual([]);
    let ev = 'none';
    for (let n = 0; n < 6 && ev === 'none'; n++) ev = stepTrick(k, f, input({ at: SPOT.spot }));
    expect(ev).toBe('dropped');
    expect(k.left).toBe(T.PILES - 1);
    expect(k.phase).toBe('ready');
    expect(k.t).toBe(T.COOLDOWN);
    expect(run(k, f, T.COOLDOWN - 0.1, { at: SPOT.spot })).toEqual([]);
  });

  it(`leaves at most PILES (${T.PILES}) piles`, () => {
    const { f, k } = trickster();
    let drops = 0;
    for (let n = 0; n < 6; n++) {
      k.t = 0;
      if (stepTrick(k, f, input()) !== 'go') continue;
      stepTrick(k, f, input({ at: SPOT.spot, arrived: true }));
      drops += run(k, f, T.SQUAT + 0.1, { at: SPOT.spot }).filter((e) => e === 'dropped').length;
    }
    expect(drops).toBe(T.PILES);
    expect(k.left).toBe(0);
  });

  it('ticks the swing cooldown while it trots and squats (no swing in between)', () => {
    const { f, k } = trickster();
    k.t = 0;
    f.cooldown = 1;
    stepTrick(k, f, input());
    run(k, f, 0.5);
    expect(f.cooldown).toBeCloseTo(0.5, 6);
    expect(f.windup).toBe(0);
  });

  it('a bark or a blow during the trot or the squat stops it: no pile, none spent', () => {
    for (const phase of ['go', 'squat'] as const) {
      for (const interrupt of [false, true]) {
        const s = phase === 'squat' ? squatting() : trickster();
        if (phase === 'go') {
          s.k.t = 0;
          expect(stepTrick(s.k, s.f, input())).toBe('go');
        }
        expect(s.f.windup).toBe(0);
        damageFoe(s.f, interrupt ? COMBAT.SWORD.DAMAGE : COMBAT.BARK.DAMAGE, interrupt ? COMBAT.SWORD.STUN : COMBAT.BARK.STUN, interrupt);
        expect(stepTrick(s.k, s.f, input({ at: SPOT.spot }))).toBe('stopped');
        expect(s.k.left).toBe(T.PILES);
        expect(s.k.phase).toBe('ready');
        expect(s.k.t).toBe(T.COOLDOWN);
      }
    }
  });

  it('a shove off the spot stops the squat; a shove on the way does not stop the trot', () => {
    const s = squatting();
    expect(stepTrick(s.k, s.f, input({ at: { x: SPOT.spot.x + T.SPOT_SLACK - 0.01, y: SPOT.spot.y } }))).toBe('none');
    expect(stepTrick(s.k, s.f, input({ at: { x: SPOT.spot.x + T.SPOT_SLACK + 0.01, y: SPOT.spot.y } }))).toBe('stopped');
    expect(s.k.left).toBe(T.PILES);
    const g = trickster();
    g.k.t = 0;
    stepTrick(g.k, g.f, input());
    expect(stepTrick(g.k, g.f, input({ at: { x: 12, y: 7 } }))).toBe('none');
    expect(g.k.phase).toBe('go');
  });

  it('measures the shove from where he squats: arrived short of the spot, a bash through it still stops him', () => {
    // The goto counts as arrived up to 0.15 tiles short (here on the side he came from, +x).
    const s = trickster();
    s.k.t = 0;
    expect(stepTrick(s.k, s.f, input())).toBe('go');
    const short = { x: SPOT.spot.x + 0.15, y: SPOT.spot.y };
    expect(stepTrick(s.k, s.f, input({ at: short, arrived: true }))).toBe('squat');
    expect(s.k.at).toEqual(short);
    // A bash from behind carries him 0.47 tiles on, through the spot: 0.32 from it, 0.47 from his squat.
    const on = { x: short.x - 0.47, y: short.y };
    expect(Math.hypot(on.x - SPOT.spot.x, on.y - SPOT.spot.y)).toBeLessThan(T.SPOT_SLACK);
    expect(stepTrick(s.k, s.f, input({ at: on }))).toBe('stopped');
    expect(s.k.left).toBe(T.PILES);
  });

  it('the store taken first foils it, on the way or squatting', () => {
    const s = squatting();
    expect(stepTrick(s.k, s.f, input({ at: SPOT.spot, targetThere: false }))).toBe('foiled');
    expect(s.k.left).toBe(T.PILES);
    const g = trickster();
    g.k.t = 0;
    stepTrick(g.k, g.f, input());
    expect(stepTrick(g.k, g.f, input({ targetThere: false }))).toBe('foiled');
  });

  it('gives up a trot that never gets there, and every phase ends on its own', () => {
    const g = trickster();
    g.k.t = 0;
    stepTrick(g.k, g.f, input());
    const bound = 3 / T.SPEED + T.SLACK;
    expect(run(g.k, g.f, bound + 0.05)).toEqual(['abort']);
    expect(g.k.left).toBe(T.PILES);
    // Stuck short of the spot, or on it: back to ready within the bounds, again and again.
    for (const arrived of [false, true]) {
      const s = trickster();
      const ev = run(s.k, s.f, 30, { arrived, at: arrived ? SPOT.spot : { x: 9, y: 4 } });
      expect(ev.length).toBeGreaterThan(2);
      expect(s.k.phase === 'ready' || s.k.t <= Math.max(T.SQUAT, bound) + 1e-6).toBe(true);
    }
  });
});

describe('one bully move at a time (othersBusy)', () => {
  it("sees another foe's run-up, run, trot or squat; not itself, not the winded, the ready or the routed", () => {
    const me = trickster().f;
    const jack = newFoe(2);
    jack.rush = newRush();
    const watson2 = trickster().f;
    expect(othersBusy([me, jack, watson2, null, undefined], me)).toBe(false);
    for (const phase of ['windup', 'run'] as const) {
      jack.rush.phase = phase;
      expect(othersBusy([me, jack], me)).toBe(true);
    }
    jack.rush.phase = 'winded';
    expect(othersBusy([me, jack], me)).toBe(false);
    for (const phase of ['go', 'squat'] as const) {
      watson2.trick!.phase = phase;
      expect(othersBusy([me, watson2], me)).toBe(true);
      watson2.routed = true;
      expect(othersBusy([me, watson2], me)).toBe(false);
      watson2.routed = false;
    }
    me.trick!.phase = 'squat';
    expect(othersBusy([me], me)).toBe(false);
  });
});

describe('a pile under him (stepPile)', () => {
  const at = { x: 5, y: 5 };
  it('counts walking into it once, again only after walking out', () => {
    const q: Pile = { at, inside: false };
    expect(stepPile(q, 6, 5, true)).toBe(false);
    expect(stepPile(q, 5.2, 5, true)).toBe(true);
    expect(stepPile(q, 5.1, 5, true)).toBe(false);
    expect(stepPile(q, 5, 5, true)).toBe(false);
    expect(stepPile(q, 5.6, 5, true)).toBe(false);
    expect(stepPile(q, 5.3, 5, true)).toBe(true);
  });

  it('never counts a shove into it or getting up in it, even once he is free again', () => {
    const q: Pile = { at, inside: false };
    expect(stepPile(q, 5.1, 5, false)).toBe(false);
    expect(stepPile(q, 5.1, 5, true)).toBe(false);
    expect(stepPile(q, 5.2, 5, true)).toBe(false);
  });

  it('never counts a pile left under him until he has left it', () => {
    const q: Pile = { at, inside: Math.hypot(5.2 - at.x, 0) < T.CONTACT };
    expect(stepPile(q, 5.2, 5, true)).toBe(false);
    expect(stepPile(q, 6, 5, true)).toBe(false);
    expect(stepPile(q, 5.1, 5, true)).toBe(true);
  });
});

describe('the trick numbers (COMBAT.TRICK)', () => {
  it('keep stores, the bark, the walk, the recoil and the telegraphs fair', () => {
    expect(T.BESIDE).toBeGreaterThanOrEqual(STORY.PICKUP_RADIUS + T.CONTACT);
    expect(T.MIN).toBeGreaterThan(COMBAT.BARK.RADIUS);
    expect(T.SPEED).toBeLessThan(PLAYER.WALK_SPEED);
    expect(T.PILE_GAP).toBeGreaterThan(2 * T.CONTACT + T.YUCK_KNOCK / COMBAT.FOE.KNOCK_DECAY);
    expect(T.YUCK_TIME).toBeLessThanOrEqual(COMBAT.HURT.TIME);
    expect(T.YUCK_TIME).toBeLessThan(COMBAT.FOE.WINDUP * DIFFICULTY.LEVELS.crusader.FOE_WINDUP);
    expect(2 * T.ROOM).toBeGreaterThan(2);
    expect(T.SEEN).toBeGreaterThan(T.CLEAR);
    expect(T.TURNS[0]).toBe(0);
  });

  it("fit Watson's delivered squat, plain and in arms", () => {
    for (const key of ['watson', 'watsonKnight'] as const) {
      const clip = CHARACTERS[key].anims.poop;
      expect(clip, key).toBeDefined();
      expect(Math.abs(animationDuration(clip!) - T.SQUAT), key).toBeLessThan(0.05);
    }
  });
});
