/**
 * Depth's fixtures (godot/src/core/math/depth.gd; godot/tests/unit/test_depth.gd), computed in the harness's Chromium
 * with src/core/math/depth.ts:
 * - `orders`: sortByDepth over seeded random sets (positions on the grid's halves, so depths and gx tie exactly, and
 *   fractional ones, with depth biases), the ids in the order V8 sorted them. No two of a set are near ties: their
 *   depths (and, where the depths tie, their gx) are equal or more than 1e-5 apart, because compareDepth's 1e-6
 *   tolerance is not a strict order (README, D8) and only a strict order fixes one result for every stable sort.
 * - `compare`: compareDepth's result for pairs, among them the tolerance's edges (depths and gx exactly 1e-6 apart and
 *   an ulp either side, half and twice that) and NaN, the infinities, -0 in each field, as bits: only + and - make it.
 * - `rects`: rectsOverlap and overlapWidth over rectangles that touch, overlap, hold one another, are empty or
 *   negative, on integers, halves and fractions, -0 included; NaN, the infinities and the largest double in each field.
 * - `occludes`: occludes over random objects and rectangles.
 * A Sortable is [gx, gy, depthBias, id], a Rect [x, y, w, h].
 */
import { compareDepth, occludes, overlapWidth, rectsOverlap, sortByDepth, type Rect, type Sortable } from '../../../src/core/math/depth';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'src/core/math/depth.ts';
const EPS = 1e-6;
const BIASES = [0, 0, 0, -0.5, -0.1, 0.05, 0.1, 0.5, -0.01];

const obj = (gx: number, gy: number, depthBias: number, id: number): Sortable => ({ gx, gy, depthBias, id });
const encObj = (o: Sortable) => [d(o.gx), d(o.gy), d(o.depthBias), o.id];
const encRect = (r: Rect) => [d(r.x), d(r.y), d(r.w), d(r.h)];

/** True when `o` would make a near tie with one of `set` (depths, or gx where the depths tie, within 1e-5 but not equal). */
function nearTie(o: Sortable, set: Sortable[]): boolean {
  const da = o.gx + o.gy + o.depthBias;
  for (const p of set) {
    const db = p.gx + p.gy + p.depthBias;
    const dd = Math.abs(da - db);
    if (dd !== 0 && dd < 1e-5) return true;
    if (dd <= EPS) {
      const dg = Math.abs(o.gx - p.gx);
      if (dg !== 0 && dg < 1e-5) return true;
    }
  }
  return false;
}

function orders(): unknown[] {
  const r = inputs(601);
  const out: unknown[] = [];
  for (let k = 0; k < 250; k++) {
    const n = k < 70 ? k : 1 + Math.floor(r() * 80);
    // Even sets on the grid's halves (exact ties), odd ones fractional; ids shuffled.
    const halves = k % 2 === 0;
    const ids = Array.from({ length: n }, (_, i) => i * 3 + Math.floor(r() * 3));
    for (let i = ids.length - 1; i > 0; i--) {
      const j = Math.floor(r() * (i + 1));
      [ids[i], ids[j]] = [ids[j]!, ids[i]!];
    }
    const set: Sortable[] = [];
    let tries = 0;
    while (set.length < n && tries < 10000) {
      tries++;
      const gx = halves ? Math.floor(r() * 24) / 2 : r() * 40;
      const gy = halves ? Math.floor(r() * 24) / 2 : r() * 40;
      const bias = BIASES[Math.floor(r() * BIASES.length)]!;
      const o = obj(gx, gy, bias, ids[set.length]!);
      if (!nearTie(o, set)) set.push(o);
    }
    const input = set.map(encObj);
    out.push([input, sortByDepth([...set]).map((o) => o.id)]);
  }
  return out;
}

function compare(): unknown[] {
  const r = inputs(602);
  const pairs: [Sortable, Sortable][] = [];
  const base = [obj(2, 3, 0, 7), obj(5.5, 5.5, 0, 2), obj(0.1, 0.2, 0, 1), obj(100.25, 3.75, -0.5, 4), obj(0, 0, 0, 0)];
  const deltas = [0, EPS, EPS * (1 + 2 ** -52), EPS * (1 - 2 ** -53), EPS / 2, EPS * 2, 1e-7, 1e-5, 0.1, 1];
  for (const a of base) {
    for (const dlt of deltas) {
      for (const s of [1, -1]) {
        // The depth moved by the delta (on gy), the depth kept and gx moved (gy back by as much), the bias moved.
        pairs.push([a, obj(a.gx, a.gy + s * dlt, a.depthBias, a.id + 1)]);
        pairs.push([a, obj(a.gx + s * dlt, a.gy - s * dlt, a.depthBias, a.id + 2)]);
        pairs.push([a, obj(a.gx, a.gy, a.depthBias + s * dlt, a.id + 3)]);
        pairs.push([a, obj(a.gx + s * dlt, a.gy - s * dlt, a.depthBias, a.id - 3)]);
      }
    }
    pairs.push([a, a], [a, obj(a.gx, a.gy, a.depthBias, a.id + 10)]);
  }
  for (let k = 0; k < 900; k++) {
    const a = obj(r() * 60, r() * 60, BIASES[Math.floor(r() * BIASES.length)]!, Math.floor(r() * 50));
    const near = r();
    const b =
      near < 0.3
        ? obj(a.gx + (r() - 0.5) * 4e-6, a.gy + (r() - 0.5) * 4e-6, a.depthBias, Math.floor(r() * 50))
        : near < 0.5
          ? obj(Math.floor(r() * 12) / 2, Math.floor(r() * 12) / 2, 0, Math.floor(r() * 50))
          : obj(r() * 60, r() * 60, BIASES[Math.floor(r() * BIASES.length)]!, Math.floor(r() * 50));
    pairs.push(near < 0.5 && r() < 0.5 ? [b, a] : [a, b]);
  }
  // Special values: NaN (every comparison with it false, so the next key decides), the infinities (Infinity -
  // Infinity is NaN), -0, the largest double.
  const specials = [NaN, Infinity, -Infinity, -0, 0, Number.MAX_VALUE, 1e-300];
  for (const v of specials) {
    for (const w of specials) {
      pairs.push([obj(v, 1, 0, 3), obj(w, 1, 0, 5)]);
      pairs.push([obj(1, v, 0, 5), obj(1, w, 0, 3)]);
      pairs.push([obj(2, 2, v, 8), obj(2, 2, w, 1)]);
    }
  }
  return pairs.map(([a, b]) => [encObj(a), encObj(b), d(compareDepth(a, b))]);
}

function rects(): unknown[] {
  const r = inputs(603);
  const out: unknown[] = [];
  const fixed: Rect[] = [
    { x: 0, y: 0, w: 30, h: 35 },
    { x: 28, y: -100, w: 16, h: 200 },
    { x: 8, y: -100, w: 16, h: 200 },
    { x: 40, y: 0, w: 16, h: 200 },
    { x: 30, y: 0, w: 10, h: 10 },
    { x: -10, y: 35, w: 10, h: 10 },
    { x: 0, y: 0, w: 0, h: 0 },
    { x: 5, y: 5, w: -3, h: 4 },
    { x: -0, y: -0, w: 0, h: 0 },
    { x: -0, y: 0, w: -0, h: 1 },
    { x: 0.5, y: 0.5, w: 29.5, h: 34.5 },
    { x: -15, y: -32, w: 30, h: 35 },
    { x: -20, y: -50, w: 40, h: 60 },
    { x: 200, y: -50, w: 40, h: 60 },
  ];
  for (const a of fixed) for (const b of fixed) out.push([encRect(a), encRect(b), rectsOverlap(a, b), d(overlapWidth(a, b))]);
  const coord = (): number => {
    const kind = r();
    if (kind < 0.4) return Math.floor(r() * 41) - 20;
    if (kind < 0.6) return (Math.floor(r() * 81) - 40) / 2;
    return (r() - 0.5) * 50;
  };
  const size = (): number => {
    const kind = r();
    if (kind < 0.05) return 0;
    if (kind < 0.08) return -Math.floor(r() * 5);
    if (kind < 0.5) return Math.floor(r() * 30);
    return r() * 30;
  };
  // Special values: NaN, the infinities, -0 and the largest double, in each field (NaN overlaps nothing; Math.max and
  // Math.min give NaN for a NaN and +0 over -0).
  const specials = [NaN, Infinity, -Infinity, -0, Number.MAX_VALUE];
  const base: Rect = { x: 0, y: 0, w: 30, h: 35 };
  for (const v of specials) {
    for (const f of ['x', 'y', 'w', 'h'] as const) {
      const a = { ...base, [f]: v };
      for (const b of [base, { x: -0, y: -0, w: -0, h: -0 }, { x: 30, y: 35, w: 5, h: 5 }, { x: -10, y: -10, w: 10, h: 10 }]) {
        out.push([encRect(a), encRect(b), rectsOverlap(a, b), d(overlapWidth(a, b))]);
        out.push([encRect(b), encRect(a), rectsOverlap(b, a), d(overlapWidth(b, a))]);
      }
    }
  }
  for (let k = 0; k < 2000; k++) {
    const a = { x: coord(), y: coord(), w: size(), h: size() };
    // Half the time b touches or straddles a's right or bottom edge exactly.
    const b =
      r() < 0.5
        ? { x: r() < 0.5 ? a.x + a.w : a.x - 5, y: r() < 0.5 ? a.y + a.h : coord(), w: size(), h: size() }
        : { x: coord(), y: coord(), w: size(), h: size() };
    out.push([encRect(a), encRect(b), rectsOverlap(a, b), d(overlapWidth(a, b))]);
  }
  return out;
}

function occ(): unknown[] {
  const r = inputs(604);
  const out: unknown[] = [];
  for (let k = 0; k < 700; k++) {
    const front = obj(r() * 20, r() * 20, BIASES[Math.floor(r() * BIASES.length)]!, Math.floor(r() * 30));
    const subject = r() < 0.2 ? obj(front.gx, front.gy, front.depthBias, Math.floor(r() * 30)) : obj(r() * 20, r() * 20, 0, Math.floor(r() * 30));
    const fr = { x: (r() - 0.5) * 80, y: (r() - 0.5) * 80, w: r() * 60, h: r() * 80 };
    const sr = { x: (r() - 0.5) * 80, y: (r() - 0.5) * 80, w: r() * 40, h: r() * 50 };
    out.push([encObj(front), encRect(fr), encObj(subject), encRect(sr), occludes(front, fr, subject, sr)]);
  }
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('depth', 'orders', SRC, orders()),
    fixture('depth', 'compare', SRC, compare()),
    fixture('depth', 'rects', SRC, rects()),
    fixture('depth', 'occludes', SRC, occ()),
  ];
}
