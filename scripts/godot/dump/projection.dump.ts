/**
 * Projection's fixtures (godot/src/core/math/projection.gd; godot/tests/unit/test_projection.gd), computed in the
 * harness's Chromium with src/core/math/projection.ts:
 * - `grid`: over a grid of halves, fractions, -0, large and random values, then IEEE's specials: [gx, gy, gridToScreen x, y,
 *   screenToGrid(gx, gy) x, y (the pair read as screen coordinates), gridVecToScreen x, y, tileCenterScreen x, y,
 *   depthKey]. Only + - * / make them: exact.
 * - `screen_dir`: screenDirToGrid over unit vectors every degree, the test's stick vectors, random vectors of every
 *   size and the null-vector threshold (lengths about 1e-9, an ulp either side): [dx, dy, x, y]. Exact (Math.hypot is
 *   JS's own rule, JsMath.hypot its port).
 * - `dir_screen`: dirFromScreenVector over the axes, the diagonals, the fallback's 1e-9 threshold, random vectors, and
 *   vectors on the eight sector edges at several sizes with each coordinate moved up to 3 ulps either side, so some sit
 *   exactly on an edge (atan2 / (PI / 4) exactly k + 0.5): [dx, dy, fallback, Math.atan2(dy, dx), result].
 * - `dir_grid`: dirFromGridVector the same way, the edges taken on the ground plane (where it classifies), and the grid
 *   vectors of dirToGridVector: [dgx, dgy, fallback, the ground-plane atan2, result].
 * - `sticky`: dirFromGridVectorSticky for every current direction and for each band of `sticky_bands`
 *   ([band, exactClear]: the config's PLAYER.FACING_HYSTERESIS, the TS test's 6 and 30 degrees with 1 degree clear,
 *   no clear, no band, a NaN band and an infinite one: Math.min's NaN rule), over the TS test's stick angles, a sweep every 0.25 degree, the zero vector, and vectors on
 *   each band's two ends (past the edge by `band`, and `exactClear` short of the exact direction) and an ulp or two
 *   either side: [dgx, dgy, label, dirFromGridVector, the ground-plane atan2, one result per band], a result being
 *   eight digits, the index in DIRS8 of the facing for each current direction in DIRS8 order.
 * - `vectors`: per direction of DIRS8, [dir, dirToScreenVector x, y, dirToGridVector x, y, mirrorDir] (through cos and
 *   sin: compared within check_near), and TW, TH.
 * - `diamond`: insideDiamond over the default 32 x 16 tile and other sizes, two pixels past each side:
 *   [w, h, rows], a row a string of 0 and 1 from px = -2 to w + 1, the rows from py = -2 to h + 1 (w and h null for the
 *   defaults).
 */
import { PLAYER } from '../../../src/config';
import {
  DIRS8,
  TH,
  TW,
  depthKey,
  dirFromGridVector,
  dirFromGridVectorSticky,
  dirFromScreenVector,
  dirToGridVector,
  dirToScreenVector,
  gridToScreen,
  gridVecToScreen,
  insideDiamond,
  mirrorDir,
  screenDirToGrid,
  screenToGrid,
  tileCenterScreen,
  type Dir8,
} from '../../../src/core/math/projection';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'src/core/math/projection.ts';
const deg = Math.PI / 180;
const FALLBACKS: Dir8[] = ['S', 'W', 'NE'];

const view = new DataView(new ArrayBuffer(8));

/** x moved by k ulps (toward +Infinity when k > 0), across zero as the doubles go. */
function ulps(x: number, k: number): number {
  let v = x;
  for (let n = 0; n < Math.abs(k); n++) {
    const up = k > 0;
    if (v === 0) {
      v = up ? 5e-324 : -5e-324;
      continue;
    }
    view.setFloat64(0, v);
    let hi = view.getUint32(0);
    let lo = view.getUint32(4);
    // Away from zero when the step goes the way of the sign, else toward it.
    if (v > 0 === up) {
      lo = (lo + 1) >>> 0;
      if (lo === 0) hi = (hi + 1) >>> 0;
    } else {
      if (lo === 0) hi = (hi - 1) >>> 0;
      lo = (lo - 1) >>> 0;
    }
    view.setUint32(0, hi);
    view.setUint32(4, lo);
    v = view.getFloat64(0);
  }
  return v;
}

const pt = (v: { x: number; y: number }) => [d(v.x), d(v.y)];

function grid(): unknown[] {
  const r = inputs(701);
  const vs: number[] = [];
  for (let k = -6; k <= 6; k++) vs.push(k / 2);
  vs.push(-0, 0.1, 1 / 3, 7.5, 12.345, 67.89, 71.9, 0.1 + 0.2, 1e-9, -1e-9, 1e6 + 0.5, 123456.789);
  const pairs: [number, number][] = [];
  for (const a of vs) for (const b of vs) pairs.push([a, b]);
  for (let k = 0; k < 600; k++) {
    const kind = r();
    if (kind < 0.3) pairs.push([r() * 200 - 100, r() * 200 - 100]);
    else if (kind < 0.6) pairs.push([Math.floor(r() * 2000) / 16 - 60, Math.floor(r() * 2000) / 16 - 60]);
    else pairs.push([(r() - 0.5) * 10 ** (r() * 12 - 4), (r() - 0.5) * 10 ** (r() * 12 - 4)]);
  }
  // IEEE's specials last (the cases above keep their indices): infinities, NaN, the extremes of the doubles.
  const specials = [Infinity, -Infinity, NaN, 5e-324, -5e-324, Number.MAX_VALUE, -Number.MAX_VALUE];
  for (const a of specials) pairs.push([a, 1], [1, a], [a, a], [a, -0]);
  return pairs.map(([a, b]) => [
    d(a),
    d(b),
    ...pt(gridToScreen(a, b)),
    ...pt(screenToGrid(a, b)),
    ...pt(gridVecToScreen(a, b)),
    ...pt(tileCenterScreen(a, b)),
    d(depthKey(a, b)),
  ]);
}

function screenDir(): unknown[] {
  const r = inputs(702);
  const vs: [number, number][] = [
    [0, 0],
    [-0, 0],
    [0, -0],
    [1, 0],
    [0, -1],
    [-1, 0],
    [0, 1],
    [0.6, -0.8],
    [-0.3, 0.95],
    [1, 1],
    [-1, 1],
    [2, 1],
    [2, -1],
  ];
  for (let k = 0; k < 360; k++) vs.push([Math.cos(k * deg), -Math.sin(k * deg)]);
  for (let k = 0; k < 500; k++) {
    const m = 10 ** (r() * 16 - 12);
    vs.push([(r() - 0.5) * m, (r() - 0.5) * m]);
  }
  // The null vector's threshold: hypot(gx, gy) < 1e-9, gx = gy = dy when dx = 0, gx = -gy = dx / 2 when dy = 0.
  for (const base of [1e-9 / Math.SQRT2, 2e-9 / Math.SQRT2]) {
    for (let k = -3; k <= 3; k++) vs.push([0, ulps(base, k)], [0, -ulps(base, k)], [ulps(base, k), 0], [-ulps(base, k), 0]);
  }
  for (const v of [1e-9, 2e-9, 0.9e-9, 1.1e-9, 5e-10]) vs.push([v, v], [v, -v], [v, 0], [0, v], [-v, -v]);
  // IEEE's specials last: hypot's overflow guard (1e308), its Infinity before NaN, NaN, the smallest subnormal.
  vs.push([1e308, 1e308], [-1e308, 1e308], [Number.MAX_VALUE, 0], [5e-324, 0], [Infinity, 0], [Infinity, -Infinity]);
  vs.push([NaN, 0], [0, NaN]);
  return vs.map(([dx, dy]) => [d(dx), d(dy), ...pt(screenDirToGrid(dx, dy))]);
}

/**
 * Vectors on the eight sector edges (angle (k + 0.5) * PI / 4, less `rotate`) at a few sizes, each coordinate moved by
 * -3..3 ulps: some land exactly on the edge.
 */
function edgeVectors(rotate: number): [number, number][] {
  const out: [number, number][] = [];
  for (let k = -4; k < 4; k++) {
    const e = (k + 0.5) * (Math.PI / 4) - rotate;
    for (const m of [1, 3, 16, 100, 1e-3]) {
      const x0 = Math.cos(e) * m;
      const y0 = Math.sin(e) * m;
      for (let i = -3; i <= 3; i++) for (let j = -3; j <= 3; j++) out.push([ulps(x0, i), ulps(y0, j)]);
    }
  }
  return out;
}

function dirScreen(): unknown[] {
  const r = inputs(703);
  const vs: [number, number][] = [
    [1, 0],
    [0, -1],
    [-1, 1],
    [1, -1],
    [0, 0],
    [-1, 0],
    [-1, -0],
    [-0, 0],
    [0, -0],
    [1, 1],
    [-1, -1],
    [0, 1],
  ];
  // The fallback's threshold: both |dx| and |dy| below 1e-9.
  for (const t of [1e-9, ulps(1e-9, -1), ulps(1e-9, 1), 5e-10]) vs.push([t, 0], [0, t], [-t, 0], [0, -t], [t, t], [t, -1e-10]);
  vs.push(...edgeVectors(0));
  for (let k = 0; k < 1500; k++) {
    const m = 10 ** (r() * 10 - 5);
    vs.push([(r() - 0.5) * m, (r() - 0.5) * m]);
  }
  // Infinities and the largest doubles last (the cases above keep their indices; NaN gives no Dir8 in the TS).
  vs.push([Infinity, 0], [0, -Infinity], [Infinity, Infinity], [-Infinity, Infinity], [-Infinity, -0], [-Infinity, 0]);
  vs.push([1e308, 1e308], [-Number.MAX_VALUE, -Number.MAX_VALUE], [5e-324, 5e-324]);
  return vs.map(([dx, dy], k) => {
    const fb = FALLBACKS[k % FALLBACKS.length]!;
    return [d(dx), d(dy), fb, d(Math.atan2(dy, dx)), dirFromScreenVector(dx, dy, fb)];
  });
}

/** The angle dirFromGridVector classifies (the screen vector with its 2:1 squash undone). */
function groundAngle(dgx: number, dgy: number): number {
  const s = gridVecToScreen(dgx, dgy);
  return Math.atan2(s.y * 2, s.x);
}

function dirGrid(): unknown[] {
  const r = inputs(704);
  const vs: [number, number][] = [
    [1, 0],
    [0, 1],
    [-1, 0],
    [0, -1],
    [1, 1],
    [1, -1],
    [-1, 1],
    [-1, -1],
    [0, 0],
    [-0, -0],
    [3.5, -2.25],
  ];
  for (const dir of DIRS8) {
    const g = dirToGridVector(dir);
    vs.push([g.x, g.y]);
  }
  // The fallback's threshold on the ground plane: |dgx - dgy| * 16 and |dgx + dgy| * 16 below 1e-9.
  for (const t of [1e-9 / 32, ulps(1e-9 / 32, -1), ulps(1e-9 / 32, 1), 1e-9 / 16, ulps(1e-9 / 16, -1), 1e-10]) {
    vs.push([t, 0], [0, t], [-t, 0], [t, t], [t, -t], [-t, -t]);
  }
  // The ground plane is the grid turned by 45 degrees: its edges are the grid's angles (k + 0.5) * 45 - 45.
  vs.push(...edgeVectors(Math.PI / 4));
  for (let k = 0; k < 1500; k++) {
    const m = 10 ** (r() * 8 - 4);
    vs.push([(r() - 0.5) * m, (r() - 0.5) * m]);
  }
  // Infinities and overflowing vectors last (the cases above keep their indices; a NaN screen vector gives no Dir8).
  vs.push([Infinity, 0], [0, Infinity], [-Infinity, 0], [0, -Infinity], [1e308, 1e308], [1e308, -1e308]);
  vs.push([-1e308, -1e308], [Number.MAX_VALUE, 0]);
  return vs.map(([dgx, dgy], k) => {
    const fb = FALLBACKS[k % FALLBACKS.length]!;
    return [d(dgx), d(dgy), fb, d(groundAngle(dgx, dgy)), dirFromGridVector(dgx, dgy, fb)];
  });
}

/** The grid vector a stick at `a` degrees above the screen's horizontal sends him along (the TS test's `stick`). */
const stick = (a: number) => screenDirToGrid(Math.cos(a * deg), -Math.sin(a * deg));

/** The bands of `sticky`: [band, exactClear]. */
function bands(): [number, number][] {
  const H = PLAYER.FACING_HYSTERESIS;
  return [
    [H.BAND, H.EXACT_CLEAR],
    [6 * deg, 1 * deg],
    [30 * deg, 1 * deg],
    [6 * deg, 0],
    [0, 1 * deg],
    // A NaN band (its comparison is false: the facing is held whenever it turns by one), and an infinite one.
    [NaN, 1 * deg],
    [Infinity, 1 * deg],
  ];
}

function sticky(): unknown[] {
  const NNE = Math.atan(Math.tan(67.5 * deg) / 2) / deg;
  const NEE = Math.atan(Math.tan(22.5 * deg) / 2) / deg;
  const vs: [number, number, string][] = [];
  const addStick = (a: number, label: string) => {
    const g = stick(a);
    vs.push([g.x, g.y, label]);
  };
  // The TS test's stick angles.
  for (const o of [0.1, -0.1, 2, 5.5, 7, -2]) addStick(NNE + o, `NNE${o >= 0 ? '+' : ''}${o}`);
  for (const o of [5.5, 7, -5.5, -7]) addStick(NEE + o, `NEE${o >= 0 ? '+' : ''}${o}`);
  for (const o of [2, 7, -3, -5]) addStick(-(180 - NNE) + o, `-(180-NNE)${o >= 0 ? '+' : ''}${o}`);
  for (let k = 0; k < 8; k++) addStick(k * 45, `${k * 45}`);
  for (const a of [46.5, 45.5, -90]) addStick(a, `${a}`);
  for (const dir of DIRS8) {
    const g = dirToGridVector(dir);
    vs.push([g.x, g.y, `dirToGridVector(${dir})`]);
  }
  vs.push([0, 0, 'zero']);
  // A sweep every 0.25 degree.
  for (let k = 0; k < 1440; k++) addStick(k / 4, `${k / 4}`);
  // Each band's two ends, as the function measures them (the screen angle past the edge between the directions ci and
  // ci + side), an ulp or two either side.
  const q = Math.PI / 4;
  for (const [band, clear] of bands().slice(0, 4)) {
    for (let ci = 0; ci < 8; ci++) {
      for (const side of [1, -1]) {
        const g = (ci + side * 0.5) * (Math.PI / 4);
        const edge = Math.atan2(Math.sin(g), 2 * Math.cos(g));
        const exact = (side > 0 ? Math.ceil(edge / q) : Math.floor(edge / q)) * q;
        for (const past of [band, Math.abs(exact - edge) - clear]) {
          const t0 = edge + side * past;
          for (let u = -2; u <= 2; u++) {
            const t = ulps(t0, u);
            const gv = screenDirToGrid(Math.cos(t), Math.sin(t));
            vs.push([gv.x, gv.y, `end ${ci}/${side}/${u}`]);
          }
        }
      }
    }
  }
  return vs.map(([dgx, dgy, label]) => {
    const row: unknown[] = [d(dgx), d(dgy), label, dirFromGridVector(dgx, dgy), d(groundAngle(dgx, dgy))];
    for (const [band, clear] of bands()) {
      row.push(DIRS8.map((cur) => DIRS8.indexOf(dirFromGridVectorSticky(dgx, dgy, cur, band, clear))).join(''));
    }
    return row;
  });
}

function vectors(): unknown {
  return {
    tw: d(TW),
    th: d(TH),
    dirs: DIRS8.map((dir) => [dir, ...pt(dirToScreenVector(dir)), ...pt(dirToGridVector(dir)), mirrorDir(dir)]),
  };
}

function diamond(): unknown[] {
  // Its w and h default to TW and TH, whose types are the config's literals (32, 16): other sizes need the wider type.
  const inside = insideDiamond as (px: number, py: number, w?: number, h?: number) => boolean;
  const out: unknown[] = [];
  for (const [w, h] of [[null, null], [64, 32], [16, 8], [48, 24], [33, 17], [2, 2]] as const) {
    const W = w ?? TW;
    const H = h ?? TH;
    const rows: string[] = [];
    for (let py = -2; py <= H + 1; py++) {
      let row = '';
      for (let px = -2; px <= W + 1; px++) row += (w === null ? inside(px, py) : inside(px, py, w, h!)) ? '1' : '0';
      rows.push(row);
    }
    out.push([w, h, rows]);
  }
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('projection', 'grid', SRC, grid()),
    fixture('projection', 'screen_dir', SRC, screenDir()),
    fixture('projection', 'dir_screen', SRC, dirScreen()),
    fixture('projection', 'dir_grid', SRC, dirGrid()),
    fixture('projection', 'sticky_bands', SRC, bands().map(([b, c]) => [d(b), d(c)])),
    fixture('projection', 'sticky', SRC, sticky()),
    fixture('projection', 'vectors', SRC, vectors()),
    fixture('projection', 'diamond', SRC, diamond()),
  ];
}
