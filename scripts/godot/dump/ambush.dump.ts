/**
 * The ambush's pure halves (godot/src/systems/green_zone/ambush_logic.gd, ambush_entry.gd; godot/tests/unit/
 * test_ambush.gd), computed in the harness's Chromium with src/systems/greenZone/ambushLogic.ts and ambushEntry.ts.
 *
 * - `director`, `director_edges`, `director_random`: AmbushDirector driven by scripted sequences (`scenarios`:
 *   walking forward, stepping back, a teleport past `until`, a jump straight into the window, bark-backs in the rush,
 *   in the fright and outside them, ten at once, cuts past what is left; `edgeScenarios`: a skip (`update(0, Infinity,
 *   false)`, as Ambush.skip) in the voices, in the fright and once done, no lines, warnFrom == at, at before warnFrom,
 *   until before at, a NaN cut, every threshold met exactly (`exact`, `exact_cut`: progress on warnFrom and on
 *   `until`, the voice timer run down to 0, dt equal to JUMP_MAX, the fright's length, LEAVE_TIME, the grace);
 *   `randomScenarios`: random walks over LEVEL_1's timing seeded as Ambush seeds its Rng, and three lines with uneven
 *   dt). Per scenario { name, seed, timing: [warnFrom, at, until, lines], steps }, one step
 *   a row: [dt, progress, arrived (0/1), bark (null, or the seconds given to barkBack before the update), signals (each
 *   [kind] or ["voice", line, loud]), phase, holdsAttack (0/1), closeness, cutBy, scareLength, phaseTime, wasSkipped
 *   (0/1), then the private reached, voiceTimer, voices, grace], the state read after the update. Only + - * /, the
 *   comparisons and Math.max/min make them, and Rng (ported bit-exact): every value is compared exactly. The inputs
 *   are stored (a scenario's arrived flag and barks may depend on the director's state; the dump decides them, Godot
 *   replays them).
 * - `stands`: standsAt over LEVEL_1 (`loadLevel`) and two tiles round it, row by row, at an offset inside each tile and a
 *   radius (STANDS below; null: the default, BAND_BODY): a string of 0/1 per [ox, oy, r]. Exact (floor, comparisons,
 *   + - * /).
 * - `runs`: clearRun between pairs of points (`inputs(9101)`: a walkable tile's centre jittered, then a run of a random
 *   length in a random direction; some of length 0, some off the map), with the default radius (null) or one of RADII:
 *   rows [ax, ay, bx, by, r], and `out`, a string of 0/1. Exact (hypot as V8's, ported exactly; ceil; + - * /).
 * - `entries`: offscreenEntry from `froms` (the TS test's trigger spots: every tile centre with progress in [at, at +
 *   0.08] where standsAt holds, the first `triggers`; then FREE random walkable points, `inputs(9102)`) in a direction of
 *   `dirs` (AMBUSH.ENTRY_DIRS, then axis and odd ones) for a view of `views` ([w, h]: the TS test's two, sideways
 *   sizes, an odd size; halves w / 2, h / 2). `calls`: rows [from, dir, view, null or [x, y, offscreen (0/1)]]: every
 *   trigger spot in the ENTRY_DIRS for the TS test's two views (its calls, all of them), every SIDE_EVERY-th also for
 *   the sideways views and every ODD_EVERY-th for the odd one; the random points in every direction, for the first
 *   view and the first sideways one in turn (few: a spot in a pocket of hedges tries every line, slow in GDScript);
 *   then TIES, the spots where `d <= insideD` and `d >= ENTRY_MIN_PX` meet equality and decide the answer.
 *   atan2, cos and sin make the positions: x and y are compared near, null and offscreen exactly.
 */
import { AMBUSH } from '../../../src/config';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { Rng } from '../../../src/core/util/rng';
import { AmbushDirector, type AmbushSignal, type AmbushTiming } from '../../../src/systems/greenZone/ambushLogic';
import { clearRun, offscreenEntry, standsAt } from '../../../src/systems/greenZone/ambushEntry';
import { loadLevel } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'ambush';
const LOGIC = 'src/systems/greenZone/ambushLogic.ts';
const ENTRY = 'src/systems/greenZone/ambushEntry.ts';
const DT = 1 / 60;
const TIMING: AmbushTiming = { warnFrom: 0.25, at: 0.5, until: 0.62, lines: 2 };
const AMB = LEVEL_1.events.ambush!;
const L1: AmbushTiming = { warnFrom: AMB.warnFrom, at: AMB.at, until: AMB.until, lines: AMB.voices.length };

type Priv = { reached: number; voiceTimer: number; voices: number; grace: number };

/** What a scenario's script decides each step, from the step index and the director as it stands before it. */
interface Input {
  dt: number;
  progress: number;
  arrived: boolean;
  bark: number | null;
}
type Script = (k: number, dir: AmbushDirector) => Input | null;

interface Scenario {
  name: string;
  seed: number;
  timing: AmbushTiming;
  script: Script;
}

const step = (progress: number, arrived = false, bark: number | null = null, dt = DT): Input => ({ dt, progress, arrived, bark });
/** Progress from p0 to p1 over n steps (k = 0 .. n), held at p1 after. */
const ramp = (k: number, p0: number, p1: number, n: number) => (k >= n ? p1 : p0 + ((p1 - p0) * k) / n);

/**
 * Counts the steps of each phase: `at(dir, k)` is how many steps the director has already spent in its current phase
 * when step k starts (0 on the first), `doneFor(dir, k)` how many it has spent done (-1 before).
 */
function phaseSteps(): { at: (dir: AmbushDirector, k: number) => number; doneFor: (dir: AmbushDirector, k: number) => number } {
  const seen = new Map<string, number>();
  const at = (dir: AmbushDirector, k: number) => {
    if (!seen.has(dir.phase)) seen.set(dir.phase, k);
    return k - seen.get(dir.phase)!;
  };
  return { at, doneFor: (dir, k) => (dir.phase === 'done' ? at(dir, k) : -1) };
}

/** The scripted scenarios of `director` (the TS test's situations and their edges). */
function scenarios(): Scenario[] {
  const out: Scenario[] = [];
  // Walking forward through the quarter to the middle and on; nobody arrives: the longest jump; the whole grace.
  {
    const ph = phaseSteps();
    out.push({
      name: 'forward',
      seed: 7,
      timing: TIMING,
      script: (k, dir) => (ph.doneFor(dir, k) > Math.ceil(AMBUSH.ATTACK_GRACE / DT) + 20 ? null : step(k < 900 ? ramp(k, 0.18, 0.5, 900) : Math.min(0.66, 0.5 + (k - 900) * 0.0002))),
    });
  }
  // Forward, a step back (the closest he has been counts), forward again; the band reaches him 0.3 s into the jump.
  {
    const ph = phaseSteps();
    out.push({
      name: 'back',
      seed: 1,
      timing: TIMING,
      script: (k, dir) => {
        if (ph.doneFor(dir, k) > 30) return null;
        let p: number;
        if (k < 150) p = ramp(k, 0.2, 0.45, 150);
        else if (k < 180) p = 0.45;
        else if (k < 240) p = ramp(k - 180, 0.45, 0.3, 60);
        else if (k < 270) p = 0.3;
        else p = ramp(k - 270, 0.3, 0.52, 100);
        return step(p, dir.phase === 'jump' && dir.phaseTime > 0.3);
      },
    });
  }
  // Into the voices, then a teleport past `until`: skipped; after, nothing (barks ignored, no grace).
  out.push({
    name: 'teleport',
    seed: 5,
    timing: TIMING,
    script: (k) => {
      if (k > 280) return null;
      if (k < 120) return step(ramp(k, 0.1, 0.3, 120));
      if (k < 220) return step(0.3);
      if (k === 220) return step(0.9);
      return step(0.4, k % 20 === 0, k % 15 === 0 ? AMBUSH.BARK_BACK_CUT : null);
    },
  });
  // Bark-backs: one in the rush (counts), several in the fright (one negative: nothing), one past what is left (they
  // leave on the next step), then in the leave and once done (ignored).
  {
    const ph = phaseSteps();
    out.push({
      name: 'barks',
      seed: 3,
      timing: TIMING,
      script: (k, dir) => {
        if (ph.doneFor(dir, k) > 40) return null;
        const p = ramp(k, 0.35, 0.5, 150);
        const n = ph.at(dir, k);
        let bark: number | null = null;
        if (dir.phase === 'jump' && n === 5) bark = AMBUSH.BARK_BACK_CUT;
        if (dir.phase === 'scare' && (n === 12 || n === 30)) bark = AMBUSH.BARK_BACK_CUT;
        if (dir.phase === 'scare' && n === 31) bark = -0.5;
        if (dir.phase === 'scare' && n === 45) bark = AMBUSH.SCARE_TIME;
        if (dir.phase === 'leave' && n === 10) bark = AMBUSH.BARK_BACK_CUT;
        if (dir.phase === 'done' && n === 3) bark = AMBUSH.BARK_BACK_CUT;
        return step(p, false, bark);
      },
    });
  }
  // Ten bark-backs in the fright: never shorter than SCARE_MIN; then one of Infinity.
  {
    const ph = phaseSteps();
    out.push({
      name: 'floor',
      seed: 6,
      timing: TIMING,
      script: (k, dir) => {
        if (ph.doneFor(dir, k) > 30) return null;
        const n = ph.at(dir, k);
        let bark: number | null = null;
        if (dir.phase === 'scare' && n >= 2 && n < 12) bark = AMBUSH.BARK_BACK_CUT;
        if (dir.phase === 'scare' && n === 20) bark = Number.POSITIVE_INFINITY;
        return step(0.5, dir.phase === 'jump' && dir.phaseTime > 0.5, bark);
      },
    });
  }
  // A jump straight into the window (no walk through the quarter): NOW! on the first step, no voices.
  {
    const ph = phaseSteps();
    out.push({
      name: 'into',
      seed: 5,
      timing: TIMING,
      script: (k, dir) => (ph.doneFor(dir, k) > 30 ? null : step(0.55, dir.phase === 'jump' && dir.phaseTime > 0.5)),
    });
  }
  return out;
}

/** The edges of `director_edges`: skips, no lines, degenerate timings, a NaN cut. */
function edgeScenarios(): Scenario[] {
  const out: Scenario[] = [];
  // LEVEL_1's timing: into the voices, then Ambush.skip() (dt 0, progress Infinity): skipped.
  out.push({
    name: 'skip',
    seed: 9,
    timing: L1,
    script: (k) => {
      if (k > 180) return null;
      if (k === 150) return step(Number.POSITIVE_INFINITY, false, null, 0);
      return step(ramp(k, 0.2, 0.35, 100));
    },
  });
  // A skip in the fright changes nothing (the phase is past the checks); then to done, a skip there too (dt 0: the
  // grace does not run down).
  {
    const ph = phaseSteps();
    out.push({
      name: 'skip_scare',
      seed: 9,
      timing: L1,
      script: (k, dir) => {
        if (ph.doneFor(dir, k) > 40) return null;
        const n = ph.at(dir, k);
        if ((dir.phase === 'scare' && n === 20) || (dir.phase === 'done' && n === 30)) return step(Number.POSITIVE_INFINITY, false, null, 0);
        return step(ramp(k, 0.4, 0.5, 60), dir.phase === 'jump' && dir.phaseTime > 0.8);
      },
    });
  }
  // No lines: the voices phase says nothing; the band is there at once (arrived from the start).
  {
    const ph = phaseSteps();
    out.push({
      name: 'no_lines',
      seed: 2,
      timing: { warnFrom: 0.1, at: 0.3, until: 0.4, lines: 0 },
      script: (k, dir) => (ph.doneFor(dir, k) > 20 ? null : step(ramp(k, 0.05, 0.35, 200), true)),
    });
  }
  // warnFrom == at (closeness divides by 1e-6), at before warnFrom, until before at.
  out.push({
    name: 'same_at',
    seed: 4,
    timing: { warnFrom: 0.4, at: 0.4, until: 0.45, lines: 2 },
    script: (k) => (k > 140 ? null : step(k < 100 ? 0.39 : k < 120 ? 0.3999999 : 0.4)),
  });
  out.push({
    name: 'at_first',
    seed: 8,
    timing: { warnFrom: 0.5, at: 0.3, until: 0.6, lines: 2 },
    script: (k) => (k > 100 ? null : step(ramp(k, 0.2, 0.35, 100))),
  });
  out.push({
    name: 'until_first',
    seed: 8,
    timing: { warnFrom: 0.25, at: 0.5, until: 0.45, lines: 2 },
    script: (k) => (k > 200 ? null : step(ramp(k, 0.2, 0.5, 200))),
  });
  // A NaN cut in the fright: the fright never ends (Math.max keeps the NaN), as in the TS.
  {
    const ph = phaseSteps();
    out.push({
      name: 'nan_cut',
      seed: 10,
      timing: TIMING,
      script: (k, dir) => {
        if (k > 260) return null;
        const n = ph.at(dir, k);
        return step(0.5, false, dir.phase === 'scare' && n === 4 ? Number.NaN : null);
      },
    });
  }
  // Every threshold met exactly (>= against >, <= against <): progress on warnFrom, then on `until` (not past it: the
  // rush, not a skip), the voice timer run down to 0 by one dt, and dt equal to JUMP_MAX, SCARE_TIME, LEAVE_TIME and
  // the grace; then the same with one cut, the fright as long as SCARE_TIME less the cut.
  const listed = (list: Input[]): Script => (k) => list[k] ?? null;
  const exact = (cut: boolean): Input[] => [
    step(TIMING.warnFrom),
    step(TIMING.warnFrom, false, null, 0.4),
    step(TIMING.until),
    step(TIMING.until, false, cut ? AMBUSH.BARK_BACK_CUT : null, AMBUSH.JUMP_MAX),
    step(TIMING.until, false, null, cut ? AMBUSH.SCARE_TIME - AMBUSH.BARK_BACK_CUT : AMBUSH.SCARE_TIME),
    step(TIMING.until, false, null, AMBUSH.LEAVE_TIME),
    step(TIMING.until, false, null, AMBUSH.ATTACK_GRACE),
    step(TIMING.until),
    step(TIMING.until),
  ];
  out.push({ name: 'exact', seed: 12, timing: TIMING, script: listed(exact(false)) });
  out.push({ name: 'exact_cut', seed: 12, timing: TIMING, script: listed(exact(true)) });
  return out;
}

/** Random walks: progress with drift and noise, uneven dt (hitches, zero steps), random arrivals and barks. */
function randomScenarios(): Scenario[] {
  const out: Scenario[] = [];
  const DTS = [DT, DT, DT, DT, DT, DT, 1 / 30, 0, 0.25, 0.5];
  const cases: Array<{ name: string; seed: number; timing: AmbushTiming; steps: number; uneven: boolean }> = [
    // As the game seeds it: Rng(seed ^ 0x2c1b3c6d) (systems/greenZone/ambush.ts).
    { name: 'walk_l1', seed: 12345 ^ 0x2c1b3c6d, timing: L1, steps: 1900, uneven: false },
    { name: 'walk_l1_b', seed: 777 ^ 0x2c1b3c6d, timing: L1, steps: 1200, uneven: false },
    { name: 'lines3_uneven', seed: 11, timing: { warnFrom: 0.2, at: 0.45, until: 0.5, lines: 3 }, steps: 900, uneven: true },
  ];
  cases.forEach((c, n) => {
    const next = inputs(9001 + n);
    let p = 0;
    out.push({
      name: c.name,
      seed: c.seed,
      timing: c.timing,
      script: (k, dir) => {
        if (k >= c.steps) return null;
        const dt = c.uneven ? DTS[Math.floor(next() * DTS.length)]! : DT;
        p = Math.max(0, Math.min(1, p + (next() - 0.3) * (c.uneven ? 0.0012 : 0.0035) * (dt / DT || 0.2)));
        const busy = dir.phase === 'jump' || dir.phase === 'scare';
        const arrived = dir.phase === 'jump' && next() < 0.04;
        const bark = next() < (busy ? 0.04 : 0.01) ? (next() < 0.8 ? AMBUSH.BARK_BACK_CUT : next() * 3) : null;
        return step(p, arrived, bark, dt);
      },
    });
  });
  return out;
}

function sig(s: AmbushSignal): unknown[] {
  return s.kind === 'voice' ? [s.kind, s.line, d(s.loud)] : [s.kind];
}

function run(sc: Scenario): unknown {
  const dir = new AmbushDirector(sc.timing, new Rng(sc.seed));
  const priv = dir as unknown as Priv;
  const steps: unknown[] = [];
  for (let k = 0; ; k++) {
    const inp = sc.script(k, dir);
    if (!inp) break;
    if (inp.bark !== null) dir.barkBack(inp.bark);
    const signals = dir.update(inp.dt, inp.progress, inp.arrived).map(sig);
    steps.push([
      d(inp.dt),
      d(inp.progress),
      inp.arrived ? 1 : 0,
      inp.bark === null ? null : d(inp.bark),
      signals,
      dir.phase,
      dir.holdsAttack ? 1 : 0,
      d(dir.closeness),
      d(dir.cutBy),
      d(dir.scareLength),
      d(dir.phaseTime),
      dir.wasSkipped ? 1 : 0,
      d(priv.reached),
      d(priv.voiceTimer),
      priv.voices,
      d(priv.grace),
    ]);
  }
  const t = sc.timing;
  return { name: sc.name, seed: d(sc.seed), timing: [d(t.warnFrom), d(t.at), d(t.until), t.lines], steps };
}

// --- ambushEntry ---------------------------------------------------------------------------------------------------

/** [ox, oy, r] (r null: the default, BAND_BODY). */
const STANDS: ReadonlyArray<readonly [number, number, number | null]> = [
  [0.5, 0.5, null],
  [0, 0, null],
  [0.13, 0.87, AMBUSH.RUN_BODY],
  [0.95, 0.31, 0],
  [0.5, 0.02, 0.6],
  [0.71, 0.5, 0.3],
];
const RADII = [AMBUSH.RUN_BODY, 0, 0.3, 0.55];
const RUNS = 2500;
const FREE = 12;
/** The TS test's views (the first of VIEWS); every SIDE_EVERY-th trigger spot also takes the sideways views, every
 * ODD_EVERY-th the odd one (the last). */
const TEST_VIEWS = 2;
const SIDE_EVERY = 8;
const ODD_EVERY = 16;
const VIEWS: ReadonlyArray<readonly [number, number]> = [
  [216, 400],
  [240, 520],
  [523, 235],
  [430, 200],
  [341, 211],
  [217, 401],
];
const DIRS: ReadonlyArray<readonly [number, number]> = [...AMBUSH.ENTRY_DIRS, [0, 1], [0, -1], [1, 0], [-1, 0], [0.3, -1]];
/**
 * [x, y, dir, view]: spots of LEVEL_1 where offscreenEntry's ties decide (found by a scan of every walkable tile
 * centre with the comparisons switched): no spot outside the view, and on the lines inside it the walk down from the
 * edge meets `d <= insideD` with d equal to insideD (the first four: direction [1, 0], base angle 0, so the lines at
 * +deg and -deg have the same edge exactly on any maths library) or `d >= ENTRY_MIN_PX` with d exactly 48 (the last
 * three: a vertical direction at 0 degrees, the edge halfH = 200 and 200 - 8 * 19 = 48). Written as `froms` after the
 * random points.
 */
const TIES: ReadonlyArray<readonly [number, number, number, number]> = [
  [31.5, 21.5, 5, 0],
  [31.5, 21.5, 5, 1],
  [12.5, 6.5, 5, 1],
  [29.5, 23.5, 5, 1],
  [4.5, 4.5, 4, 0],
  [10.5, 4.5, 4, 0],
  [33.5, 24.5, 3, 0],
];

function stands(map: GameMap): unknown[] {
  return STANDS.map(([ox, oy, r]) => {
    let s = '';
    for (let j = -2; j < map.height + 2; j++) {
      for (let i = -2; i < map.width + 2; i++) s += (r === null ? standsAt(map, i + ox, j + oy) : standsAt(map, i + ox, j + oy, r)) ? '1' : '0';
    }
    return { ox: d(ox), oy: d(oy), r: r === null ? null : d(r), out: s };
  });
}

function walkable(map: GameMap): Array<{ x: number; y: number }> {
  const out: Array<{ x: number; y: number }> = [];
  for (let j = 0; j < map.height; j++) for (let i = 0; i < map.width; i++) if (map.isWalkable(i, j)) out.push({ x: i + 0.5, y: j + 0.5 });
  return out;
}

/** clearRun with any radius (its parameter's type is the literal of its default, AMBUSH.RUN_BODY's). */
const clearRunR = clearRun as (map: GameMap, a: { x: number; y: number }, b: { x: number; y: number }, r?: number) => boolean;

function runs(map: GameMap): unknown {
  const next = inputs(9101);
  const free = walkable(map);
  const rows: unknown[] = [];
  let out = '';
  for (let k = 0; k < RUNS; k++) {
    const t = free[Math.floor(next() * free.length)]!;
    const a = { x: t.x + (next() - 0.5) * 0.9, y: t.y + (next() - 0.5) * 0.9 };
    const c = next();
    const len = c < 0.04 ? 0 : c < 0.08 ? 40 + next() * 60 : next() * 12;
    const ang = next() * 2 * Math.PI;
    const b = { x: a.x + Math.cos(ang) * len, y: a.y + Math.sin(ang) * len };
    const rc = next();
    const r = rc < 0.5 ? null : RADII[Math.floor(next() * RADII.length)]!;
    const ok = r === null ? clearRun(map, a, b) : clearRunR(map, a, b, r);
    rows.push([d(a.x), d(a.y), d(b.x), d(b.y), r === null ? null : d(r)]);
    out += ok ? '1' : '0';
  }
  return { rows, out };
}

function entries(map: GameMap): unknown {
  const froms: Array<{ x: number; y: number }> = [];
  for (let j = 0; j < map.height; j++) {
    for (let i = 0; i < map.width; i++) {
      const p = map.progressAt(i + 0.5, j + 0.5);
      if (p >= AMB.at && p <= AMB.at + 0.08 && standsAt(map, i + 0.5, j + 0.5)) froms.push({ x: i + 0.5, y: j + 0.5 });
    }
  }
  const triggers = froms.length;
  const next = inputs(9102);
  const free = walkable(map);
  for (let k = 0; k < FREE; k++) {
    const t = free[Math.floor(next() * free.length)]!;
    froms.push({ x: t.x + (next() - 0.5) * 0.8, y: t.y + (next() - 0.5) * 0.8 });
  }
  // [from, dir, view]: the TS test's calls, then the sideways and odd views for some trigger spots, then the random
  // points in every direction (one view each, upright and sideways in turn).
  const plan: Array<[number, number, number]> = [];
  for (let f = 0; f < triggers; f++) {
    for (let k = 0; k < AMBUSH.ENTRY_DIRS.length; k++) {
      for (let v = 0; v < TEST_VIEWS; v++) plan.push([f, k, v]);
      if (f % SIDE_EVERY === 0) for (let v = TEST_VIEWS; v < VIEWS.length - 1; v++) plan.push([f, k, v]);
      if (f % ODD_EVERY === 0) plan.push([f, k, VIEWS.length - 1]);
    }
  }
  for (let n = 0; n < FREE; n++) for (let k = 0; k < DIRS.length; k++) plan.push([triggers + n, k, n % 2 === 0 ? 0 : TEST_VIEWS]);
  TIES.forEach(([x, y, k, v]) => {
    plan.push([froms.length, k, v]);
    froms.push({ x, y });
  });
  const calls = plan.map(([f, k, v]) => {
    const [sx, sy] = DIRS[k]!;
    const [w, h] = VIEWS[v]!;
    const e = offscreenEntry(map, froms[f]!, sx, sy, w / 2, h / 2);
    return [f, k, v, e === null ? null : [d(e.x), d(e.y), e.offscreen ? 1 : 0]];
  });
  return {
    triggers,
    froms: froms.map((p) => [d(p.x), d(p.y)]),
    dirs: DIRS.map(([sx, sy]) => [d(sx), d(sy)]),
    views: VIEWS.map(([w, h]) => [w, h]),
    calls,
  };
}

export function dump(): Fixture[] {
  const map = new GameMap(loadLevel(LEVEL_1));
  return [
    fixture(AREA, 'director', LOGIC, scenarios().map(run)),
    fixture(AREA, 'director_edges', LOGIC, edgeScenarios().map(run)),
    fixture(AREA, 'director_random', LOGIC, randomScenarios().map(run)),
    fixture(AREA, 'stands', ENTRY, stands(map)),
    fixture(AREA, 'runs', ENTRY, runs(map)),
    fixture(AREA, 'entries', ENTRY, entries(map)),
  ];
}
