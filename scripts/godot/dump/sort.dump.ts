/**
 * StableSort's fixtures (godot/src/port/stable_sort.gd; godot/tests/unit/test_stable_sort.gd), sorted in the harness's
 * Chromium by V8's Array.prototype.sort with consistent comparators: numbers ascending (a - b) and descending (b - a),
 * and records { k, i } sorted by k alone with many ties (k from a small range), so stability shows. Arrays of every
 * length from 0 to 70, then lengths in bands up to 300 (the run and merge seams: 31, 32, 33, 63, 64, 65, 127...), random,
 * sorted, reversed, all equal and sawtooth; and one of 10,000 of each kind, which the test also times.
 *
 * A case is [comparator, inputs, order]: the comparator's name ("asc", "desc", "key"), the values (the numbers, or the
 * records' k; a record's i is its index) and the order V8 gave, as the inputs' indices. The numbers are sorted as an
 * array of indices with the comparator reading the values, so equal numbers show their order too.
 */
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'Array.prototype.sort (V8, the harness Chromium)';

type Cmp = 'asc' | 'desc' | 'key';

/** V8's order of `vals` under the comparator: the indices, sorted. */
function order(cmp: Cmp, vals: number[]): number[] {
  const idx = vals.map((_, i) => i);
  if (cmp === 'asc') return idx.sort((p, q) => vals[p]! - vals[q]!);
  if (cmp === 'desc') return idx.sort((p, q) => vals[q]! - vals[p]!);
  // Records sorted by k alone, as the TS sorts objects.
  const recs = vals.map((k, i) => ({ k, i }));
  return recs.sort((a, b) => a.k - b.k).map((r) => r.i);
}

/** The shapes of input: 0 random, 1 sorted, 2 reversed, 3 all equal, 4 sawtooth, 5 random with fractions. */
function values(r: () => number, n: number, shape: number, range: number): number[] {
  const out: number[] = [];
  for (let k = 0; k < n; k++) {
    if (shape === 1) out.push(k * 3);
    else if (shape === 2) out.push((n - k) * 3);
    else if (shape === 3) out.push(7);
    else if (shape === 4) out.push(k % 17);
    else if (shape === 5) out.push((r() - 0.5) * range);
    else out.push(Math.floor(r() * range));
  }
  return out;
}

function lengths(): number[] {
  const out: number[] = [];
  for (let n = 0; n <= 70; n++) out.push(n);
  for (let n = 71; n <= 300; n += 7) out.push(n);
  out.push(95, 96, 97, 127, 128, 129, 159, 160, 161, 255, 256, 257, 299, 300);
  return [...new Set(out)].sort((a, b) => a - b);
}

function cases(cmp: Cmp, seed: number): unknown[] {
  const r = inputs(seed);
  const out: unknown[] = [];
  for (const n of lengths()) {
    // Random first (numbers from a range with duplicates; keys from a small range), then the other shapes in turn.
    const shapes = cmp === 'key' ? [0, 0, 4] : [0, 5, (n % 4) + 1];
    for (const shape of shapes) {
      const range = cmp === 'key' ? 1 + Math.floor(r() * 6) : shape === 5 ? 2000 : r() < 0.5 ? 1e6 : 40;
      const vals = values(r, n, shape, range);
      out.push([cmp, vals.map(d), order(cmp, vals)]);
    }
  }
  return out;
}

/** 10,000 elements: random numbers, and records with keys in 0..99 (about a hundred ties each). */
function big(): unknown[] {
  const r = inputs(503);
  const nums = values(r, 10000, 5, 1e6);
  const keys = values(r, 10000, 0, 100);
  return [
    ['asc', nums.map(d), order('asc', nums)],
    ['key', keys, order('key', keys)],
  ];
}

/**
 * Special values under the same consistent comparators: -0 beside 0 (a - b is 0: a tie), the infinities (Infinity -
 * Infinity is NaN, which JS reads as a tie, so the comparator stays consistent), the largest and smallest doubles, and
 * repeats, in arrays of every length from 0 to 80 and a few longer ones (the merge seams).
 */
function special(seed: number): unknown[] {
  const r = inputs(seed);
  const pool = [0, -0, Infinity, -Infinity, Number.MAX_VALUE, -Number.MAX_VALUE, Number.MIN_VALUE, -Number.MIN_VALUE, 1, -1, 0.5, 2 ** 53, -(2 ** 53)];
  const out: unknown[] = [];
  const ns: number[] = [];
  for (let n = 0; n <= 80; n++) ns.push(n);
  ns.push(97, 128, 129, 200, 257);
  for (const n of ns) {
    for (const cmp of ['asc', 'desc', 'key'] as const) {
      const vals = Array.from({ length: n }, () => pool[Math.floor(r() * pool.length)]!);
      out.push([cmp, vals.map(d), order(cmp, vals)]);
    }
  }
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('sort', 'special', SRC, special(505)),
    fixture('sort', 'asc', SRC, cases('asc', 501)),
    fixture('sort', 'desc', SRC, cases('desc', 502)),
    fixture('sort', 'key', SRC, cases('key', 504)),
    fixture('sort', 'big', SRC, big()),
  ];
}
