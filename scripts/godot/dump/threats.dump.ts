/**
 * The threats' pure rules' fixtures (godot/src/systems/green_zone/threat_logic.gd; godot/tests/unit/test_threats.gd),
 * computed in the harness's Chromium with src/systems/greenZone/threatLogic.ts.
 * - `angles`: fleeDirection's 16 directions, k = 0..15: [a = (k / 16) * Math.PI * 2, Math.cos(a), Math.sin(a)].
 * - `flee`: fleeDirection over LEVEL_1's map (`loadLevel`) and the 9 x 6 map of tests/threats.test.ts
 *   (`parseAsciiMap`), its `random` the harness's Math.random (`seeded(seed, ...)`, as the callers pass Math.random:
 *   SvRandom seeded so in Godot). The inputs are not stored: both sides make them from `Rng` (src/core/util/rng.ts,
 *   ported bit-exact) with the generator below (test_threats.gd holds its twin), and the fixture keeps a hash of them
 *   (FNV-1a of their little-endian f64s: x, y, fromX, fromY, current.x, current.y, radius, call by call), so a generator
 *   that drifts is told from a port that does. Per map { key, seed, calls, walk, edge, inputs, out, first } (`random`:
 *   CALLS calls made by the generator) and, for the small map, `grid` { seed, calls, inputs, out } (every point of a
 *   0.25 grid over it, 4 chasers each). `out` is two characters per call: the direction chosen ('a' + k, '-' for
 *   none: {0, 0}, cornered) and the number of draws it made ('A' + n); `first` the first 12 calls in full
 *   [x, y, fromX, fromY, cx, cy, radius, k, draws, result x, result y].
 *   The generator, per map: `walk` its walkable tiles (isWalkable, row by row), `edge` those with a 4-neighbour inside
 *   the map that is not walkable; per call, c = next(): c < 0.55 (and an edge) a tile of `edge`, c < 0.9 one of `walk`
 *   (list[floor(next() * n)]), (x, y) = (ti + next(), tj + next()); else anywhere, (next() * width, next() * height).
 *   Then next() < 0.05: the chaser on the point; else (x + (next() * 2 - 1) * 3, y + (next() * 2 - 1) * 3). Then
 *   m = next(): m < 0.3 current (0, 0); m < 0.6 (next() * 2 - 1, next() * 2 - 1); else CURRENTS[floor(next() * 6)].
 *   Then r = next(): r < 0.35 CAT.RADIUS; r < 0.6 BAGNASKIZ.RADIUS; else 0.1 + next() * 0.4. x before y everywhere.
 *   The grid: x = 0.25 + 0.25 * a (a = 0..34), y = 0.25 + 0.25 * b (b = 0..22), x outer, y inner, then the chasers
 *   GRID_CHASERS in order (from = (x + ox, y + oy), current, radius 0.22).
 * - `cone`: inBarkCone over a 0.25 grid of 33 x 33 targets round two origins, for every facing of FACINGS and every
 *   [range, halfAngle] of CONES: { origin, facing, cone, out } with `out` a string of 0/1, targets tx outer, ty inner
 *   (tx = px + (a - 16) * 0.25); then `edges`: [px, py, fx, fy, tx, ty, range, half, result].
 * - `bark`: heldByBully, barkAllowed, barkReadiness and barkAims over every Zampanò state (ZState), "" and an unknown
 *   one, both `controllable`s, the cooldowns COOLDOWNS and the full cooldowns FULLS: rows ["held", state, result],
 *   ["allowed", state, controllable, cooldown, result], ["readiness", state, controllable, cooldown, full, result],
 *   ["aims", state, frightOn, result].
 * - `nearest`: nearestBully over 300 sets made by `inputs(9101)` (stored: [px, py, [[x, y, reach]...], index of the
 *   one returned or -1]), then the ties and the empty set.
 * - `magnet`: magnetPull over d for three [radius, strength]: [d, radius, strength, result].
 * - `waves`: PollutionWaveDirector over five wave lists (LEVEL_1's, the test's, one with equal milestones, none, and
 *   `manyTies`: 40 waves on 5 milestones, more than Godot's insertion-sort cutoff, so an unstable sort shows), each
 *   stepped over two progress sequences (a ramp and a seeded walk with jumps and backsteps, NaN once): per list
 *   { waves, runs: [{ steps: [progress, due (indexes into `waves`), remaining] }] }.
 * - `attack`: AttackDirector over four configurations stepped STEPS times by a seeded script (`inputs(9301 + n)`): per
 *   configuration { threshold (null: left out, the default), scripted, steps: [dt, health, progress, pugGone, signal
 *   ("" for null), state, elapsed, cooldown, scriptedDone, intensity(health)] }.
 */
import { AMBUSH, ATTACK, BAGNASKIZ, BALL, BARK, CAT } from '../../../src/config';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { DIRS8, dirToGridVector } from '../../../src/core/math/projection';
import { Rng } from '../../../src/core/util/rng';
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
} from '../../../src/systems/greenZone/threatLogic';
import { loadLevel, parseAsciiMap, type PollutionWaveSettings } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { d, enc, fixture, fnv1a, inputs, seeded, type Fixture } from './_lib';

const AREA = 'threats';
const SOURCE = 'src/systems/greenZone/threatLogic.ts';

// --- angles -----------------------------------------------------------------------------------------------------------

function angles(): Fixture {
  const rows: unknown[] = [];
  for (let k = 0; k < 16; k++) {
    const a = (k / 16) * Math.PI * 2;
    rows.push([k, d(a), d(Math.cos(a)), d(Math.sin(a))]);
  }
  return fixture(AREA, 'angles', SOURCE, rows);
}

// --- flee -------------------------------------------------------------------------------------------------------------

/** The test's map (tests/threats.test.ts, "flee direction"). */
const SMALL = ['#########', '#S......#', '#.......#', '#.......#', '#......E#', '#########'];
const CURRENTS: ReadonlyArray<readonly [number, number]> = [
  [1, 0],
  [0, 1],
  [-1, 0],
  [0, -1],
  [0.6, 0.8],
  [-0.8, 0.6],
];
/** The grid's chasers: [ox, oy, current x, current y]. */
const GRID_CHASERS: ReadonlyArray<readonly [number, number, number, number]> = [
  [-2, 0, 0, 0],
  [2, 0, 0, 0],
  [0, -1.5, 1, 0],
  [0.7, 0.7, 0, -1],
];
const FLEE_CALLS = 3000;

/** Bytes appended little-endian (Godot's PackedByteArray.encode_double), hashed with fnv1a. */
class Bytes {
  private buf = new Uint8Array(1 << 16);
  private view = new DataView(this.buf.buffer);
  private n = 0;
  f64(x: number): void {
    if (this.n + 8 > this.buf.length) {
      const next = new Uint8Array(this.buf.length * 2);
      next.set(this.buf.subarray(0, this.n));
      this.buf = next;
      this.view = new DataView(next.buffer);
    }
    this.view.setFloat64(this.n, x, true);
    this.n += 8;
  }
  hash(): number {
    return fnv1a(this.buf.subarray(0, this.n));
  }
}

interface FleeInput {
  x: number;
  y: number;
  fx: number;
  fy: number;
  cx: number;
  cy: number;
  r: number;
}

class FleeGen {
  readonly walk: number[] = [];
  readonly edge: number[] = [];
  constructor(readonly m: GameMap) {
    for (let j = 0; j < m.height; j++) {
      for (let i = 0; i < m.width; i++) {
        if (!m.isWalkable(i, j)) continue;
        const k = m.index(i, j);
        this.walk.push(k);
        const nbs = [
          [i + 1, j],
          [i - 1, j],
          [i, j + 1],
          [i, j - 1],
        ] as const;
        if (nbs.some(([a, b]) => m.inBounds(a, b) && !m.isWalkable(a, b))) this.edge.push(k);
      }
    }
  }

  input(rng: Rng): FleeInput {
    const m = this.m;
    const c = rng.next();
    let x: number;
    let y: number;
    if (c < 0.9) {
      const list = c < 0.55 && this.edge.length > 0 ? this.edge : this.walk;
      const t = list[Math.floor(rng.next() * list.length)]!;
      const ti = t % m.width;
      const tj = (t - ti) / m.width;
      x = ti + rng.next();
      y = tj + rng.next();
    } else {
      x = rng.next() * m.width;
      y = rng.next() * m.height;
    }
    let fx: number;
    let fy: number;
    if (rng.next() < 0.05) {
      fx = x;
      fy = y;
    } else {
      fx = x + (rng.next() * 2 - 1) * 3;
      fy = y + (rng.next() * 2 - 1) * 3;
    }
    let cx = 0;
    let cy = 0;
    const mo = rng.next();
    if (mo >= 0.3 && mo < 0.6) {
      cx = rng.next() * 2 - 1;
      cy = rng.next() * 2 - 1;
    } else if (mo >= 0.6) {
      [cx, cy] = CURRENTS[Math.floor(rng.next() * CURRENTS.length)]!;
    }
    const rr = rng.next();
    const r = rr < 0.35 ? CAT.RADIUS : rr < 0.6 ? BAGNASKIZ.RADIUS : 0.1 + rng.next() * 0.4;
    return { x, y, fx, fy, cx, cy, r };
  }
}

/** The index k of a result among the 16 directions, -1 for {0, 0}. */
function dirIndex(v: { x: number; y: number }): number {
  for (let k = 0; k < 16; k++) {
    const a = (k / 16) * Math.PI * 2;
    if (v.x === Math.cos(a) && v.y === Math.sin(a)) return k;
  }
  if (v.x === 0 && v.y === 0) return -1;
  throw new Error(`flee: a result not among the 16 directions (${v.x}, ${v.y})`);
}

/** Runs the calls with the harness's stream seeded with `seed`: [inputs hash, out, first]. */
function fleeRun(m: GameMap, seed: number, list: FleeInput[]): { inputs: number; out: string; first: unknown[] } {
  const ins = new Bytes();
  let out = '';
  const first: unknown[] = [];
  seeded(seed, () => {
    let draws = 0;
    const random = (): number => {
      draws++;
      return Math.random();
    };
    for (const p of list) {
      for (const v of [p.x, p.y, p.fx, p.fy, p.cx, p.cy, p.r]) ins.f64(v);
      draws = 0;
      const res = fleeDirection(m, p.x, p.y, p.fx, p.fy, { x: p.cx, y: p.cy }, p.r, random);
      const k = dirIndex(res);
      out += (k < 0 ? '-' : String.fromCharCode(97 + k)) + String.fromCharCode(65 + draws);
      if (first.length < 12) first.push([d(p.x), d(p.y), d(p.fx), d(p.fy), d(p.cx), d(p.cy), d(p.r), k, draws, d(res.x), d(res.y)]);
    }
  });
  return { inputs: ins.hash(), out, first };
}

function flee(): Fixture {
  const maps: Array<[string, GameMap]> = [
    ['greenzone', new GameMap(loadLevel(LEVEL_1))],
    ['small', new GameMap({ def: { id: 't' } as never, ...parseAsciiMap(SMALL) })],
  ];
  const cases = maps.map(([key, m], mi) => {
    const gen = new FleeGen(m);
    const seed = 9001 + mi;
    const rng = new Rng(seed);
    const list: FleeInput[] = [];
    for (let n = 0; n < FLEE_CALLS; n++) list.push(gen.input(rng));
    const run = fleeRun(m, seed, list);
    const out: Record<string, unknown> = { key, seed, calls: FLEE_CALLS, walk: gen.walk.length, edge: gen.edge.length, ...run };
    if (key === 'small') {
      const grid: FleeInput[] = [];
      for (let a = 0; a <= 34; a++) {
        for (let b = 0; b <= 22; b++) {
          const x = 0.25 + 0.25 * a;
          const y = 0.25 + 0.25 * b;
          for (const [ox, oy, cx, cy] of GRID_CHASERS) grid.push({ x, y, fx: x + ox, fy: y + oy, cx, cy, r: 0.22 });
        }
      }
      const gseed = 9051;
      const g = fleeRun(m, gseed, grid);
      out.grid = { seed: gseed, calls: grid.length, inputs: g.inputs, out: g.out };
    }
    return out;
  });
  return fixture(AREA, 'flee', SOURCE, cases);
}

// --- cone -------------------------------------------------------------------------------------------------------------

function cone(): Fixture {
  const facings: Array<[number, number]> = DIRS8.map((dir) => {
    const v = dirToGridVector(dir);
    return [v.x, v.y];
  });
  facings.push([1, 0], [2, 1], [0, 0], [NaN, 0], [-0.3, 0.4]);
  const cones: Array<[number, number]> = [
    [BARK.RANGE, BARK.HALF_ANGLE],
    [BARK.RANGE * 1.3, BARK.HALF_ANGLE * 1.3],
    [AMBUSH.BARK_BACK_RANGE, AMBUSH.BARK_BACK_HALF_ANGLE],
    [2.8, 0.75],
  ];
  const origins: Array<[number, number]> = [
    [0, 0],
    [37.3, 61.85],
  ];
  const grid: unknown[] = [];
  for (const [px, py] of origins) {
    for (const [fx, fy] of facings) {
      for (const [range, half] of cones) {
        let out = '';
        for (let a = 0; a <= 32; a++) {
          for (let b = 0; b <= 32; b++) {
            const tx = px + (a - 16) * 0.25;
            const ty = py + (b - 16) * 0.25;
            out += inBarkCone(px, py, fx, fy, tx, ty, range, half) ? '1' : '0';
          }
        }
        grid.push({ origin: [d(px), d(py)], facing: [d(fx), d(fy)], cone: [d(range), d(half)], out });
      }
    }
  }
  const edgeCases: Array<[number, number, number, number, number, number, number, number]> = [
    // At the range exactly (in), a hair past it (out).
    [0, 0, 1, 0, 2.8, 0, 2.8, 0.75],
    [0, 0, 1, 0, 2.8000000000000003, 0, 2.8, 0.75],
    // Touching: 0.35 behind is out, a hair under it in; on the spot in.
    [0, 0, 1, 0, -0.35, 0, 2.8, 0.75],
    [0, 0, 1, 0, -0.3499999, 0, 2.8, 0.75],
    [0, 0, 1, 0, 0, 0, 2.8, 0.75],
    [5, 5, 0, 1, 5, 5, 0, 0.75],
    // No facing (|f| || 1): the cosine is 0.
    [0, 0, 0, 0, 1, 0, 2.8, 0.75],
    [0, 0, 0, 0, 1, 0, 2.8, Math.PI / 2],
    [0, 0, 0, 0, 1, 0, 2.8, 2],
    [0, 0, 0, 0, 0.2, 0, 2.8, 0.75],
    // A NaN facing (NaN || 1), an infinite one (Inf / Inf).
    [0, 0, NaN, 0, 1, 0, 2.8, 0.75],
    [0, 0, NaN, 0, 0.2, 0, 2.8, 0.75],
    [0, 0, Infinity, 0, 1, 0, 2.8, 0.75],
    [0, 0, -0, 0, 1, 0, 2.8, 2],
    // A NaN range (never too far), a negative one (always).
    [0, 0, 1, 0, 1, 0, NaN, 0.75],
    [0, 0, 1, 0, 0.1, 0, -1, 0.75],
    // Half-angles 0 and pi.
    [0, 0, 1, 0, 2, 0, 2.8, 0],
    [0, 0, 1, 0, 2, 1e-9, 2.8, 0],
    [0, 0, 1, 0, 2, 0.001, 2.8, 0],
    [0, 0, 1, 0, -2, 0, 2.8, Math.PI],
    [0, 0, 1, 0, -2, 1e-9, 2.8, Math.PI],
    // NaN targets.
    [0, 0, 1, 0, NaN, 0, 2.8, 0.75],
    [0, 0, 1, 0, Infinity, 0, Infinity, 0.75],
  ];
  const edges = edgeCases.map((c) => [...c.map(d), inBarkCone(...c)]);
  return fixture(AREA, 'cone', SOURCE, { grid, edges });
}

// --- bark -------------------------------------------------------------------------------------------------------------

const STATES = ['free', 'pee', 'poop', 'bark', 'eat', 'sniff', 'fetch', 'hurt', 'scared', 'drink', 'exit', '', 'Hurt'];
const COOLDOWNS = [-0.005, -0, 0, 0.01, BARK.COOLDOWN / 2, BARK.COOLDOWN, BARK.COOLDOWN + 1, NaN, -Infinity, Infinity, -2];
const FULLS = [BARK.COOLDOWN, 1, 0.3, 0];

function bark(): Fixture {
  const rows: unknown[] = [];
  for (const s of STATES) rows.push(['held', s, heldByBully(s)]);
  for (const s of STATES) for (const c of [true, false]) for (const cd of COOLDOWNS) rows.push(['allowed', s, c, d(cd), barkAllowed(s, c, cd)]);
  for (const s of STATES) {
    for (const c of [true, false]) {
      for (const cd of COOLDOWNS) for (const full of FULLS) rows.push(['readiness', s, c, d(cd), d(full), d(barkReadiness(s, c, cd, full))]);
    }
  }
  for (const s of STATES) for (const f of [true, false]) rows.push(['aims', s, f, barkAims(s, f)]);
  return fixture(AREA, 'bark', SOURCE, rows);
}

// --- nearest ----------------------------------------------------------------------------------------------------------

function nearest(): Fixture {
  const rnd = inputs(9101);
  const sets: Array<{ px: number; py: number; bullies: Array<{ x: number; y: number; reach: number }> }> = [];
  for (let n = 0; n < 300; n++) {
    const count = Math.floor(rnd() * 6);
    const px = (rnd() * 2 - 1) * 2;
    const py = (rnd() * 2 - 1) * 2;
    const bullies: Array<{ x: number; y: number; reach: number }> = [];
    for (let k = 0; k < count; k++) {
      const x = px + (rnd() * 2 - 1) * 4;
      const y = py + (rnd() * 2 - 1) * 4;
      const c = rnd();
      const reach = c < 0.4 ? BARK.RANGE : c < 0.8 ? AMBUSH.BARK_BACK_RANGE : rnd() * 4;
      bullies.push({ x, y, reach });
    }
    sets.push({ px, py, bullies });
  }
  // Ties (the first listed), a bully on the spot, one at its reach exactly, a NaN one, none.
  const a = { x: 1, y: 0, reach: 3 };
  const b = { x: 0, y: 1, reach: 3 };
  const c = { x: -1, y: 0, reach: 3 };
  sets.push({ px: 0, py: 0, bullies: [a, b, c] });
  sets.push({ px: 0, py: 0, bullies: [c, b, a] });
  sets.push({ px: 0, py: 0, bullies: [a, a] });
  sets.push({ px: 2, py: 3, bullies: [{ x: 2, y: 3, reach: 0 }, a] });
  sets.push({ px: 0, py: 0, bullies: [{ x: 3, y: 4, reach: 5 }, { x: 5, y: 0, reach: 5 }] });
  sets.push({ px: 0, py: 0, bullies: [{ x: NaN, y: 0, reach: 5 }, { x: 1, y: 0, reach: NaN }, { x: 2, y: 0, reach: 3 }] });
  sets.push({ px: 0, py: 0, bullies: [{ x: 0, y: 3.6000000000000005, reach: AMBUSH.BARK_BACK_RANGE }] });
  sets.push({ px: 0, py: 0, bullies: [] });
  const rows = sets.map((s) => {
    const got = nearestBully(s.px, s.py, s.bullies);
    return [d(s.px), d(s.py), s.bullies.map((u) => [d(u.x), d(u.y), d(u.reach)]), got ? s.bullies.indexOf(got) : -1];
  });
  return fixture(AREA, 'nearest', SOURCE, rows);
}

// --- magnet -----------------------------------------------------------------------------------------------------------

function magnet(): Fixture {
  const rows: unknown[] = [];
  const configs: Array<[number, number]> = [
    [BALL.MAGNET_RADIUS, BALL.MAGNET_STRENGTH],
    [1, 1],
    [2.5, 7.3],
  ];
  for (const [radius, strength] of configs) {
    const ds: number[] = [];
    for (let k = -2; k <= 42; k++) ds.push((k * radius) / 40);
    ds.push(NaN, Infinity, -0, radius, radius - 1e-12, 1e-300);
    for (const x of ds) rows.push([d(x), d(radius), d(strength), d(magnetPull(x, radius, strength))]);
  }
  return fixture(AREA, 'magnet', SOURCE, rows);
}

// --- the directors ----------------------------------------------------------------------------------------------------

/**
 * 40 waves on 5 milestones (0, 0.25, 0.5, 0.75, 1), `count` their place in the list: more than 16 elements, where Godot's
 * sort_custom leaves insertion sort for an unstable introsort, so only a stable sort (StableSort) keeps the TS order.
 */
function manyTies(): PollutionWaveSettings[] {
  const rnd = inputs(9250);
  const out: PollutionWaveSettings[] = [];
  for (let k = 0; k < 40; k++) out.push({ progress: Math.floor(rnd() * 5) / 4, count: k + 1, radius: 2, strength: 0.7, distance: [3, 6] });
  return out;
}

function waves(): Fixture {
  const lists: PollutionWaveSettings[][] = [
    [...(LEVEL_1.events.pollutionWaves ?? [])],
    [
      { progress: 0.7, count: 3, radius: 3, strength: 0.9, distance: [2, 8] },
      { progress: 0.2, count: 1, radius: 2, strength: 0.7, distance: [3, 6] },
      { progress: 0.45, count: 2, radius: 2.5, strength: 0.8, distance: [3, 7] },
    ],
    [
      { progress: 0.5, count: 1, radius: 2, strength: 0.7, distance: [3, 6] },
      { progress: 0.3, count: 2, radius: 2, strength: 0.7, distance: [3, 6] },
      { progress: 0.5, count: 3, radius: 2, strength: 0.7, distance: [3, 6] },
      { progress: 0.3, count: 4, radius: 2, strength: 0.7, distance: [3, 6] },
      { progress: 0.9, count: 5, radius: 2, strength: 0.7, distance: [3, 6] },
      { progress: 0, count: 6, radius: 2, strength: 0.7, distance: [3, 6] },
    ],
    [],
    manyTies(),
  ];
  const cases = lists.map((list, li) => {
    const sequences: number[][] = [];
    const ramp: number[] = [];
    for (let k = 0; k <= 100; k++) ramp.push(k / 100);
    sequences.push(ramp);
    const rnd = inputs(9201 + li);
    const walk: number[] = [];
    let p = -0.05;
    for (let k = 0; k < 80; k++) {
      const c = rnd();
      if (c < 0.05) p += 0.5;
      else p += (rnd() * 2 - 1) * 0.06 + 0.01;
      walk.push(k === 40 ? NaN : p);
    }
    sequences.push(walk);
    const runs = sequences.map((seq) => {
      const director = new PollutionWaveDirector(list);
      return { steps: seq.map((x) => [d(x), director.update(x).map((w) => list.indexOf(w)), director.remaining]) };
    });
    return { waves: enc(list), runs };
  });
  return fixture(AREA, 'waves', SOURCE, cases);
}

const STEPS = 300;

function attack(): Fixture {
  const configs: Array<[number | undefined, number | null]> = [
    [undefined, LEVEL_1.events.underAttack.scriptedProgress],
    [ATTACK.HEALTH_THRESHOLD, null],
    [0.95, 0.5],
    [0.9, 0],
  ];
  const cases = configs.map(([threshold, scripted], n) => {
    const a = new AttackDirector(threshold, scripted);
    const inside = a as unknown as { cooldown: number; scriptedDone: boolean };
    const thr = a.threshold;
    const rnd = inputs(9301 + n);
    let health = 1;
    let progress = 0;
    let pugGone = true;
    let drift = -0.004;
    const steps: unknown[] = [];
    for (let k = 0; k < STEPS; k++) {
      const c = rnd();
      const dt = c < 0.7 ? 1 / 60 : c < 0.9 ? 0.25 : rnd() * 3;
      if (k % 40 === 0) drift = -drift;
      const h = rnd();
      if (h < 0.05) health = thr;
      else if (h < 0.1) health = thr + ATTACK.HYSTERESIS;
      else if (h < 0.12) health = 0;
      else health = Math.max(0, Math.min(1, health + drift + (rnd() * 2 - 1) * 0.01));
      progress += rnd() * 0.004;
      if (rnd() < 0.03) progress += 0.2;
      if (rnd() < 0.06) pugGone = !pugGone;
      const signal = a.update(dt, health, progress, pugGone);
      steps.push([d(dt), d(health), d(progress), pugGone, signal ?? '', a.state, d(a.elapsed), d(inside.cooldown), inside.scriptedDone, d(a.intensity(health))]);
    }
    return { threshold: threshold === undefined ? null : d(threshold), scripted: scripted === null ? null : d(scripted), steps };
  });
  return fixture(AREA, 'attack', SOURCE, cases);
}

export function dump(): Fixture[] {
  return [angles(), flee(), cone(), bark(), nearest(), magnet(), waves(), attack()];
}
