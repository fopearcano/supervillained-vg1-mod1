/**
 * curve's fixtures (godot/src/core/math/curve.gd; godot/tests/unit/test_curve.gd), computed in the harness's Chromium
 * with src/core/math/curve.ts. All of curve.ts is + - * / and sqrt (exact IEEE results): the Godot side compares
 * bit for bit (any NaN for any NaN: every NaN is written as the canonical one, `d` in _lib.ts).
 * - `grid`: curveFor for every integer view size 192..642 x 198..575, for each shape of WORLD_CURVE (CURVED, GLOBE)
 *   with its TILT and HORIZON_LIMIT. As a table it would be far over 1 MB, so it is stored as hashes: FNV-1a (32 bits)
 *   over the little-endian bytes of kx then ky of every size, w outer and h inner, once for the whole shape and once
 *   per width (`rows`, to tell which width differs).
 * - `curve_for`: explicit curveFor cases: the config shapes (by name) at sizes in and out of the range (a view so
 *   short that reach <= 0, zero sizes, huge ones), and shapes of the test's own (`[RADIUS_X, RADIUS_Y]`) with other
 *   tilts and limits, then edges (NaN and infinite views, tilts of -0, below 0 and NaN, zero radii): [shape, tilt,
 *   limit, w, h, kx, ky].
 * - `drop`: curveDrop and unbendY on curves (flat, ky only, kx only, the config's and the TS test's, random) at points
 *   from the centre to far past the horizon (and exactly on it), -0 and NaN among them: [kx, ky, x, y, curveDrop(x, y),
 *   unbendY(x, y), unbendY(x, y + curveDrop(x, y))] (the second NaN above the horizon).
 * - `reach`: curveReach over view sizes and lifts (null: the default argument), the flat curve and lifts so far up
 *   that the corner shows nothing (NaN: viewH): [kx, ky, w, h, lift, result].
 */
import { WORLD_CURVE } from '../../../src/config';
import { FLAT_CURVE, curveDrop, curveFor, curveReach, unbendY, type Curve, type CurveShape } from '../../../src/core/math/curve';
// `d` writes every NaN as the canonical quiet NaN (_lib.ts): V8 does not keep a NaN's sign and payload the same from
// run to run (d:fff8..., d:ffff... were seen for one case of this dump).
import { d, fixture, fnv1a, inputs, type Fixture } from './_lib';

const SRC = 'src/core/math/curve.ts';
const W0 = 192;
const W1 = 642;
const H0 = 198;
const H1 = 575;

/** The shapes of WORLD_CURVE, in its order: [name, shape]. */
function shapes(): [string, CurveShape][] {
  const out: [string, CurveShape][] = [];
  for (const [k, v] of Object.entries(WORLD_CURVE)) {
    if (v && typeof v === 'object' && 'RADIUS_X' in v) out.push([k, v as CurveShape]);
  }
  return out;
}

const forShape = (s: CurveShape, w: number, h: number) => curveFor(s, WORLD_CURVE.TILT, WORLD_CURVE.HORIZON_LIMIT, w, h);

function grid(): unknown[] {
  const nh = H1 - H0 + 1;
  const nw = W1 - W0 + 1;
  return shapes().map(([name, s]) => {
    const bytes = new Uint8Array(16 * nh * nw);
    const view = new DataView(bytes.buffer);
    const rows: number[] = [];
    for (let w = W0; w <= W1; w++) {
      const at = 16 * nh * (w - W0);
      for (let h = H0; h <= H1; h++) {
        const c = forShape(s, w, h);
        const k = at + 16 * (h - H0);
        view.setFloat64(k, c.kx, true);
        view.setFloat64(k + 8, c.ky, true);
      }
      rows.push(fnv1a(bytes.subarray(at, at + 16 * nh)));
    }
    return {
      shape: name,
      radiusX: d(s.RADIUS_X),
      radiusY: d(s.RADIUS_Y),
      tilt: d(WORLD_CURVE.TILT),
      limit: d(WORLD_CURVE.HORIZON_LIMIT),
      w: [W0, W1],
      h: [H0, H1],
      count: nw * nh,
      hash: fnv1a(bytes),
      rows,
    };
  });
}

function curveForCases(): unknown[] {
  const r = inputs(801);
  const out: unknown[] = [];
  const sizes: [number, number][] = [
    [W0, H0], [W1, H1], [W0, H1], [W1, H0], [216, 400], [192, 457], [270, 435], [180, 640], [430, 200], [523, 235],
    [341, 211], [0, 0], [0, -0], [1, 1], [216, -400], [216, -9.75], [2000, 3000], [10000, 10], [216.5, 400.25],
  ];
  for (let k = 0; k < 60; k++) sizes.push([W0 + Math.floor(r() * (W1 - W0 + 1)), H0 + Math.floor(r() * (H1 - H0 + 1))]);
  for (let k = 0; k < 20; k++) sizes.push([r() * 1200, r() * 1200 - 200]);
  for (const [name, s] of shapes()) {
    for (const [w, h] of sizes) {
      const c = forShape(s, w, h);
      out.push([name, d(WORLD_CURVE.TILT), d(WORLD_CURVE.HORIZON_LIMIT), d(w), d(h), d(c.kx), d(c.ky)]);
    }
  }
  // The TS test's own shapes, then random ones, with other tilts and limits.
  const own: [number, number][] = [[520, 2600], [300, 1500], [120, 300], [280, 1500], [1, 1], [7.5, 0.25]];
  for (let k = 0; k < 40; k++) own.push([1 + r() * 2000, 1 + r() * 8000]);
  const tilts = [0.866, 0, 1, 0.5, 0.123456789];
  const limits = [0.8, 0, 1, 0.5, 0.95];
  for (let k = 0; k < own.length; k++) {
    const [rx, ry] = own[k]!;
    for (let j = 0; j < 5; j++) {
      const tilt = tilts[(k + j) % tilts.length]!;
      const limit = limits[(k * 3 + j) % limits.length]!;
      const [w, h] = sizes[(k * 7 + j * 11) % sizes.length]!;
      const c = curveFor({ RADIUS_X: rx, RADIUS_Y: ry }, tilt, limit, w, h);
      out.push([[d(rx), d(ry)], d(tilt), d(limit), d(w), d(h), d(c.kx), d(c.ky)]);
    }
  }
  // Edges: views of NaN or infinite size (reach NaN, or so far that the limit gives 0), tilts of -0 and below 0
  // (Math.min of two zeros, -0 kept), a NaN tilt or limit, a zero radius.
  const odd: [number, number, number, number, number, number][] = [];
  for (const [w, h] of [[NaN, 400], [216, NaN], [Infinity, 400], [216, Infinity], [-Infinity, 400], [216, -Infinity]]) {
    for (const tilt of [0.866, 0]) odd.push([520, 2600, tilt, 0.8, w!, h!]);
  }
  for (const tilt of [-0, -0.5, NaN]) for (const limit of [0.8, 0, -0]) odd.push([520, 2600, tilt, limit, 216, 400]);
  odd.push([520, 2600, 0.866, NaN, 216, 400], [0, 2600, 0.866, 0.8, 216, 400], [520, 0, 0.866, 0.8, 216, 400], [0, 0, 0, 0.8, 216, 400]);
  for (const [rx, ry, tilt, limit, w, h] of odd) {
    const c = curveFor({ RADIUS_X: rx, RADIUS_Y: ry }, tilt, limit, w, h);
    out.push([[d(rx), d(ry)], d(tilt), d(limit), d(w), d(h), d(c.kx), d(c.ky)]);
  }
  return out;
}

/** The curves the samples run on. */
function curves(): Curve[] {
  const r = inputs(802);
  const out: Curve[] = [FLAT_CURVE, { kx: 0, ky: 0.01 }, { kx: 0.002, ky: 0 }, { kx: 0, ky: 0.0005 }];
  for (const [, s] of shapes()) {
    for (const [w, h] of [[216, 400], [W0, H1], [W1, H0], [523, 235], [180, 640]] as const) out.push(forShape(s, w, h));
  }
  for (const s of [{ RADIUS_X: 520, RADIUS_Y: 2600 }, { RADIUS_X: 300, RADIUS_Y: 1500 }, { RADIUS_X: 120, RADIUS_Y: 300 }, { RADIUS_X: 280, RADIUS_Y: 1500 }]) {
    out.push(curveFor(s, 0.866, 0.8, 216, 400));
  }
  for (let k = 0; k < 8; k++) out.push({ kx: r() * 0.005, ky: r() * 0.004 });
  return out;
}

function drop(): unknown[] {
  const r = inputs(803);
  const out: unknown[] = [];
  const row = (c: Curve, x: number, y: number) => {
    const dy = curveDrop(c, x, y);
    out.push([d(c.kx), d(c.ky), d(x), d(y), d(dy), d(unbendY(c, x, y)), d(unbendY(c, x, y + dy))]);
  };
  const cs = curves();
  for (const c of cs) {
    // The centre, signed zeros, NaN, the horizon (exactly, and either side), then points over the view and far up.
    const horizon = c.ky > 0 ? -1 / (2 * c.ky) : -1000;
    for (const [x, y] of [[0, 0], [-0, -0], [0, -0], [NaN, 0], [0, NaN], [108, 30], [-108, 30], [100, -180], [0, horizon], [0, horizon * (1 + 2 ** -52)], [50, horizon * 2], [0, -6000], [0, 1e6], [Infinity, 0], [0, -Infinity]] as const) {
      row(c, x, y);
    }
    for (let k = 0; k < 70; k++) row(c, r() * 440 - 220, r() * 700 - 400);
    for (let k = 0; k < 40; k++) row(c, r() * 900 - 450, horizon * (r() * 3) - r() * 100);
    for (let k = 0; k < 20; k++) row(c, Math.round(r() * 440 - 220), Math.round(r() * 700 - 400) - 0.5);
  }
  return out;
}

function reach(): unknown[] {
  const r = inputs(804);
  const out: unknown[] = [];
  const row = (c: Curve, w: number, h: number, lift: number | null) => {
    const v = lift === null ? curveReach(c, w, h) : curveReach(c, w, h, lift);
    out.push([d(c.kx), d(c.ky), d(w), d(h), lift === null ? null : d(lift), d(v)]);
  };
  for (const [, s] of shapes()) {
    for (let w = W0; w <= W1; w += 30) {
      for (let h = H0; h <= H1; h += 29) {
        const c = forShape(s, w, h);
        row(c, w, h, null);
        row(c, w, h, 0);
        row(c, w, h, r() * 60);
        row(c, w, h, r() * 600 - 300);
      }
    }
  }
  const cs = curves();
  for (const c of cs) {
    for (const [w, h, lift] of [[216, 400, null], [216, 400, -0], [216, 400, 10.5], [216, 400, -400], [216, 400, -5000], [216, 400, 5000], [0, 0, 0], [430, 200, 3.25], [216, 400, NaN]] as const) {
      row(c, w, h, lift);
    }
    for (let k = 0; k < 30; k++) row(c, Math.round(r() * 450) + 192, Math.round(r() * 378) + 198, r() < 0.5 ? r() * 120 - 20 : r() * 2000 - 1500);
  }
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('curve', 'grid', SRC, grid()),
    fixture('curve', 'curve_for', SRC, curveForCases()),
    fixture('curve', 'drop', SRC, drop()),
    fixture('curve', 'reach', SRC, reach()),
  ];
}
