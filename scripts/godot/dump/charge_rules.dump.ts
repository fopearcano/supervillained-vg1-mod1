/**
 * The charge's rules against the TS (godot/src/systems/story/charge.gd, Charge; godot/tests/unit/test_charge.gd),
 * computed in the harness's Chromium with src/systems/story/charge.ts. lineCheck, outOfStep, nerveStep, callSpeed and
 * drawRein are + - * /, Math.abs/max/min and comparisons: exact (check_bits); herdPull's d and its unit vector are
 * Math.hypot (V8's algorithm, exact in Godot too) and + - * /, its sway Math.sin (check_near on x and y, the decision
 * `d < 1e-6 || strength <= 0` exact: its { x: 0, y: 0 }). Numbers as `d` writes them (safe integers plain, anything else
 * "d:" bits). `up(x)` / `down(x)` are the doubles just above and below x: the bounds met exactly and missed by an ulp.
 *
 * - `way`: { s0, g, way } of 7.3's plain as the chapter's `wayOf` computes it (markers S and 1 of STORY_MAPS.plain,
 *   `Math.hypot(...) || 1`), each [x, y].
 * - `line`: { ways, pierres, offs, rows }: lineCheck(me, pierre, way, band, side) with me = pierre + (offs[i], offs[j])
 *   (the sum as JS adds it); a row [pierre index, way index, i, j, ahead, across, levels, outs] for five (band, side):
 *   (R.BAND, R.SIDE), (|ahead|, up(across)), (up(|ahead|), across), (up(|ahead|), up(across)) and (0, 0) (the bounds on
 *   `band` and `side` met exactly, each alone), `levels` their `level` as '1' / '0', `outs` their outOfStep(c, band) as
 *   a letter (null n, ahead a, behind b, aside s). The ways: the plain's, the test's NORTH, the axes, two diagonals
 *   (Math.SQRT1_2), (0.6, -0.8), a zero way and (-0, -0).
 * - `out`: [[level, ahead, across, band, outOfStep]]: ahead on +-band exactly, an ulp either side, 0, -0, NaN, the
 *   infinities; bands 1.4, 0, -0, -1, NaN, Infinity.
 * - `nerve`: { nerves, sinces, pairs, dts, react, rows }: nerveStep(nerves[n], level, sinces[s], react, pairs[p][0],
 *   pairs[p][1], dts[t]) as rows [n, level, s, p, t, result]; sinceCall exactly at REACT, an ulp either side, half of
 *   it, 0, 99, NaN; gain and lose (R.GAIN, R.LOSE), (0, 0) (d is -0: Math.max(0, -0) is 0) and (0.25, 0.5).
 * - `drain`: { calls, rows }: the nerve stepped as 7.3's onUpdate steps it at 1/60 s for 1200 steps: level while
 *   floor(step / 97) % 3 == 0, sinceCall += dt each step and back to 0 at the steps in `calls` (before the step's
 *   nerveStep); rows [nerve, sinceCall] every step (after it).
 * - `call`: [[call, walk, gallop, callSpeed]] for each call, an empty string, 'WALK' and 'unknown'.
 * - `herd`: { camps, offs, strengths, ts, grid, bounds, sweep }: `grid` rows [camp, i, j, strength, t, x, y] (me = camp
 *   + (offs[i], offs[j]); a zero offset is the camp itself); `bounds` rows [me.x, me.y, camp.x, camp.y, strength, t, x,
 *   y] with d exactly 1e-6, an ulp either side, strength 0, -0, negative, NaN, the smallest double; `sweep` rows [t, x,
 *   y] for one me and camp at R.HERD over t from 0 to 30 by 0.05 and odd times (-0, NaN, the infinities, 1e6).
 * - `rein`: { draws, floors, rows }: drawRein(left, draws[d], floors[f]) rows [left, d, f, result]; left at draw
 *   exactly, an ulp either side, half of it, 0.3 of it, 0, -0, -1, 10, 0.9, NaN, the infinities; floors above the share.
 */
import { STORY } from '../../../src/config';
import { STORY_MAPS } from '../../../src/content/maps/storyMaps';
import { callSpeed, drawRein, herdPull, lineCheck, nerveStep, outOfStep, type ChargeCall, type Pt } from '../../../src/systems/story/charge';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { d, fixture, type Fixture } from './_lib';

const AREA = 'charge_rules';
const SRC = 'src/systems/story/charge.ts';
const R = STORY.CHARGE;
const DT = 1 / 60;

const view = new DataView(new ArrayBuffer(8));
/** The double just above x (toward +Infinity). */
function up(x: number): number {
  if (Number.isNaN(x) || x === Infinity) return x;
  if (x === 0) return Number.MIN_VALUE;
  view.setFloat64(0, x);
  const b = view.getBigUint64(0);
  view.setBigUint64(0, x > 0 ? b + 1n : b - 1n);
  return view.getFloat64(0);
}
/** The double just below x (toward -Infinity). */
function down(x: number): number {
  return -up(-x);
}

const xy = (p: Pt): unknown[] => [d(p.x), d(p.y)];
/** outOfStep's answer as one letter (`line`'s rows): null n, ahead a, behind b, aside s. */
const OUT_LETTER: Record<string, string> = { null: 'n', ahead: 'a', behind: 'b', aside: 's' };

// ---------------------------------------------------------------------------------------------------- the line

/** 7.3's `wayOf` on the plain: from the start toward the hillock (the chapter's code). */
function plainWay(): { s0: Pt; g: Pt; way: Pt } {
  const def = STORY_MAPS.plain;
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  const s0 = { x: level.start.i + 0.5, y: level.start.j + 0.5 };
  const m = level.markers['1']!;
  const g = { x: m.i + 0.5, y: m.j + 0.5 };
  const l = Math.hypot(g.x - s0.x, g.y - s0.y) || 1;
  return { s0, g, way: { x: (g.x - s0.x) / l, y: (g.y - s0.y) / l } };
}

function way(): unknown {
  const w = plainWay();
  return { s0: xy(w.s0), g: xy(w.g), way: xy(w.way) };
}

function line(): unknown {
  const w = plainWay();
  const ways: Pt[] = [
    w.way,
    { x: 0, y: -1 },
    { x: 1, y: 0 },
    { x: 0, y: 1 },
    { x: -1, y: 0 },
    { x: Math.SQRT1_2, y: -Math.SQRT1_2 },
    { x: -Math.SQRT1_2, y: Math.SQRT1_2 },
    { x: 0.6, y: -0.8 },
    { x: 0, y: 0 },
    { x: -0, y: -0 },
  ];
  // The test's Pierre, and Pierre on the plain's start line (lineX = marker 1's x - 1, the start's y).
  const pierres: Pt[] = [{ x: 10, y: 40 }, { x: w.g.x - 1, y: w.s0.y }, { x: 13.37, y: 21.9 }];
  const offs = [-3, -1.4, -0.7, 0, 0.3, 1.2, 1.4, 1.6, 3];
  const rows: unknown[] = [];
  pierres.forEach((p, pi) =>
    ways.forEach((wy, wi) => {
      for (let i = 0; i < offs.length; i++) {
        for (let j = 0; j < offs.length; j++) {
          const me = { x: p.x + offs[i]!, y: p.y + offs[j]! };
          const c = lineCheck(me, p, wy, R.BAND, R.SIDE);
          const a = Math.abs(c.ahead);
          const bands: Array<[number, number]> = [
            [R.BAND, R.SIDE],
            [a, up(c.across)],
            [up(a), c.across],
            [up(a), up(c.across)],
            [0, 0],
          ];
          let levels = '';
          let outs = '';
          for (const [band, side] of bands) {
            const k = lineCheck(me, p, wy, band, side);
            levels += k.level ? '1' : '0';
            outs += OUT_LETTER[String(outOfStep(k, band))];
          }
          rows.push([pi, wi, i, j, d(c.ahead), d(c.across), levels, outs]);
        }
      }
    }),
  );
  return { ways: ways.map(xy), pierres: pierres.map(xy), offs: offs.map(d), rows };
}

function out(): unknown {
  const rows: unknown[] = [];
  const bands = [R.BAND, 0, -0, -1, NaN, Infinity];
  for (const band of bands) {
    const aheads = [band, up(band), down(band), -band, up(-band), down(-band), 0, -0, NaN, Infinity, -Infinity, 5, -5];
    for (const level of [true, false]) {
      for (const ahead of aheads) rows.push([level, d(ahead), d(0.5), d(band), outOfStep({ level, ahead, across: 0.5 }, band)]);
    }
  }
  return rows;
}

// ---------------------------------------------------------------------------------------------------- the nerve

function nerve(): unknown {
  const nerves = [0, -0, 1, 0.5, 0.99, 0.01, 1.5, -0.5, NaN];
  const sinces = [R.REACT, down(R.REACT), up(R.REACT), R.REACT / 2, 0, 99, NaN];
  const pairs: Array<[number, number]> = [
    [R.GAIN, R.LOSE],
    [0, 0],
    [0.25, 0.5],
  ];
  const dts = [DT, 1, 0.5, 0];
  const rows: unknown[] = [];
  nerves.forEach((n, ni) =>
    [true, false].forEach((level) =>
      sinces.forEach((sc, si) =>
        pairs.forEach(([gain, lose], pi) =>
          dts.forEach((dt, ti) => rows.push([ni, level, si, pi, ti, d(nerveStep(n, level, sc, R.REACT, gain, lose, dt))])),
        ),
      ),
    ),
  );
  return { nerves: nerves.map(d), sinces: sinces.map(d), pairs: pairs.map((p) => p.map(d)), dts: dts.map(d), react: d(R.REACT), rows };
}

function drain(): unknown {
  const calls = [0, 150, 151, 400, 700, 701, 702, 1000];
  let n = 1;
  let sinceCall = 0;
  const rows: unknown[] = [];
  for (let step = 0; step < 1200; step++) {
    if (calls.includes(step)) sinceCall = 0;
    sinceCall += DT;
    const level = Math.floor(step / 97) % 3 === 0;
    n = nerveStep(n, level, sinceCall, R.REACT, R.GAIN, R.LOSE, DT);
    rows.push([d(n), d(sinceCall)]);
  }
  return { calls, rows };
}

// ---------------------------------------------------------------------------------------------------- calls, herd, rein

function calls(): unknown {
  const rows: unknown[] = [];
  const speeds: Array<[number, number]> = [
    [R.WALK, R.GALLOP],
    [0, 0],
    [-0, NaN],
  ];
  for (const c of ['walk', 'hold', 'gallop', 'halt', '', 'WALK', 'unknown']) {
    for (const [walk, gallop] of speeds) rows.push([c, d(walk), d(gallop), d(callSpeed(c as ChargeCall, walk, gallop))]);
  }
  return rows;
}

function herd(): unknown {
  const plain = STORY_MAPS.plain;
  const level = parseAsciiMap(plain.rows, { base: plain.base, requireExit: false });
  const m2 = level.markers['2']!;
  const camps: Pt[] = [{ x: m2.i + 0.5, y: m2.j + 0.5 }, { x: 10, y: 62 }, { x: 0, y: 0 }];
  const offs = [-12, -1, -0.5, 0, 0.25, 3, 7];
  const strengths = [R.HERD, R.HERD * R.TAUNT_PULL, R.HERD * 0.5];
  const ts = [0, 0.7, 13.37];
  const grid: unknown[] = [];
  camps.forEach((camp, ci) => {
    for (let i = 0; i < offs.length; i++) {
      for (let j = 0; j < offs.length; j++) {
        const me = { x: camp.x + offs[i]!, y: camp.y + offs[j]! };
        strengths.forEach((st, si) =>
          ts.forEach((t, ti) => {
            const v = herdPull(me, camp, st, t);
            grid.push([ci, i, j, si, ti, d(v.x), d(v.y)]);
          }),
        );
      }
    }
  });
  const bounds: unknown[] = [];
  const o = { x: 0, y: 0 };
  const near: Pt[] = [
    { x: 1e-6, y: 0 },
    { x: up(1e-6), y: 0 },
    { x: down(1e-6), y: 0 },
    { x: 0, y: -1e-6 },
    { x: -down(1e-6), y: 0 },
    { x: 6e-7, y: 8e-7 },
    { x: 0, y: 0 },
    { x: -0, y: -0 },
    { x: 5e-7, y: 0 },
    { x: 2e-6, y: 0 },
  ];
  for (const me of near) {
    for (const st of [R.HERD, 0, -0, -1, NaN, Number.MIN_VALUE]) {
      for (const t of [0, 0.7]) {
        const v = herdPull(me, o, st, t);
        bounds.push([d(me.x), d(me.y), d(o.x), d(o.y), d(st), d(t), d(v.x), d(v.y)]);
      }
    }
  }
  // Away from the origin: the camp and me where the differences round; the camp itself; NaN and infinite positions.
  const odd: Array<[Pt, Pt]> = [
    [camps[0]!, camps[0]!],
    [{ x: 10, y: 50 }, { x: 10, y: 62 }],
    [{ x: 10.1, y: 61.9 }, { x: 10, y: 62 }],
    [{ x: NaN, y: 3 }, { x: 10, y: 62 }],
    [{ x: Infinity, y: 3 }, { x: 10, y: 62 }],
  ];
  for (const [me, camp] of odd) {
    for (const st of [R.HERD, 0, NaN]) {
      for (const t of [0, 0.7, -0]) {
        const v = herdPull(me, camp, st, t);
        bounds.push([d(me.x), d(me.y), d(camp.x), d(camp.y), d(st), d(t), d(v.x), d(v.y)]);
      }
    }
  }
  const sweepMe = { x: camps[0]!.x + 2.5, y: camps[0]!.y - 9 };
  const times = Array.from({ length: 601 }, (_, k) => k * 0.05);
  times.push(-0, NaN, Infinity, -Infinity, 1e6, 1 / 3);
  const sweep = times.map((t) => {
    const v = herdPull(sweepMe, camps[0]!, R.HERD, t);
    return [d(t), d(v.x), d(v.y)];
  });
  return {
    camps: camps.map(xy),
    offs: offs.map(d),
    strengths: strengths.map(d),
    ts: ts.map(d),
    grid,
    bounds,
    sweep: { me: xy(sweepMe), rows: sweep },
  };
}

function rein(): unknown {
  const draws = [R.DRAW, 1, 0, -0, -2, NaN, Infinity];
  const floors = [R.FLOOR, 0, 0.6, 1.5, -1, NaN];
  const rows: unknown[] = [];
  draws.forEach((draw, di) => {
    const lefts = [draw, up(draw), down(draw), draw / 2, draw * 0.3, 0, -0, -1, 10, 0.9, NaN, Infinity, -Infinity];
    floors.forEach((floor, fi) => {
      for (const left of lefts) rows.push([d(left), di, fi, d(drawRein(left, draw, floor))]);
    });
  });
  return { draws: draws.map(d), floors: floors.map(d), rows };
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'way', SRC, way()),
    fixture(AREA, 'line', SRC, line()),
    fixture(AREA, 'out', SRC, out()),
    fixture(AREA, 'nerve', SRC, nerve()),
    fixture(AREA, 'drain', SRC, drain()),
    fixture(AREA, 'call', SRC, calls()),
    fixture(AREA, 'herd', SRC, herd()),
    fixture(AREA, 'rein', SRC, rein()),
  ];
}
