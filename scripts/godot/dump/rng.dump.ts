/**
 * Rng's and hash2's fixtures (src/core/util/rng.ts -> godot/src/core/util/rng.gd; godot/tests/unit/test_core.gd),
 * computed in the harness's Chromium. Everything here is exact (32-bit integer arithmetic, then a division by 2^32):
 * the test compares with check_bits.
 *
 * - next_seed_<seed>: 10,000 `next()` draws from `new Rng(seed)`, one file per seed (0, 1, 7, 42, 20240501,
 *   0x9e3779b9, 2^32-1, -12345, 3.7): the constructor's `seed >>> 0 || 0x9e3779b9` for a zero, a negative and a
 *   fractional seed.
 * - next_seeds: 100 draws for more seeds through ToUint32 (2^32, NaN, -0, Infinity, -1, 0.5, -0.5, 2^31, -2^31, 1e10,
 *   the XOR seeds the game makes).
 * - ops_seed_<seed>: a mixed trace of next, range, int, pick and chance on one Rng (arguments from a separate input
 *   stream), each call with its result, so the order of draws is checked too.
 * - hash2_seed_<seed>: hash2(i, j, seed) for i, j in -64..64 (seed 0 through the default argument), one file per seed.
 * - hash2_odd: hash2 of inputs the game never makes but ToInt32 defines (fractions, huge, NaN, the infinities, -0).
 */
import { hash2, Rng } from '../../../src/core/util/rng';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'src/core/util/rng.ts';
const NEXT_SEEDS = [0, 1, 7, 42, 20240501, 0x9e3779b9, 2 ** 32 - 1, -12345, 3.7];
const MORE_SEEDS = [2 ** 32, NaN, -0, Infinity, -Infinity, -1, 0.5, -0.5, 0.9999, 2 ** 31, -(2 ** 31), -(2 ** 31) - 1, 1e10, -1e10, 2 ** 53, 123456789.75, 1 ^ 0x5eed, 0x2c1b3c6d, 7 ^ 0x2c1b3c6d, 0x5bd1e995, 1 ^ 0x5bd1e995, 0xd15c0];
const HASH_SEEDS = [0, 1, 99, 2246822519];

function draws(seed: number, n: number): unknown[] {
  const r = new Rng(seed);
  const out: unknown[] = [];
  for (let k = 0; k < n; k++) out.push(d(r.next()));
  return out;
}

/** One argument for range/int: whole, fractional, negative or large, from the input stream. */
function arg(s: () => number): number {
  const u = s();
  if (u < 0.4) return Math.floor(s() * 41) - 20;
  if (u < 0.7) return (s() - 0.5) * 40;
  if (u < 0.8) return [0, -0, 1, -1, 0.5, -0.5][Math.floor(s() * 6)]!;
  if (u < 0.9) return (s() - 0.5) * 2e9;
  return Math.floor(s() * 4) * 0.25;
}

/** The first row is ['seed', seed]; then one call to a row, with its arguments and its result. */
function ops(seed: number, n: number): unknown[] {
  const r = new Rng(seed);
  const s = inputs(seed);
  const out: unknown[] = [['seed', d(seed)]];
  for (let k = 0; k < n; k++) {
    const u = s();
    if (u < 0.15) out.push(['next', d(r.next())]);
    else if (u < 0.35) {
      const a = arg(s);
      const b = s() < 0.8 ? a + Math.abs(arg(s)) : arg(s);
      out.push(['range', d(a), d(b), d(r.range(a, b))]);
    } else if (u < 0.6) {
      const a = arg(s);
      const b = s() < 0.8 ? a + Math.floor(s() * 12) : arg(s);
      out.push(['int', d(a), d(b), d(r.int(a, b))]);
    } else if (u < 0.8) {
      // Items 0..n-1 (n = 0 now and then: the TS returns undefined after its draw, null here).
      const len = s() < 0.03 ? 0 : 1 + Math.floor(s() * (s() < 0.5 ? 8 : 300));
      const items = Array.from({ length: len }, (_, i) => i);
      const got = r.pick(items) as number | undefined;
      out.push(['pick', len, got === undefined ? null : got]);
    } else {
      const v = s();
      const p = v < 0.1 ? [0, 1, -0.5, 1.5, 0.5][Math.floor(s() * 5)]! : s();
      out.push(['chance', d(p), r.chance(p)]);
    }
  }
  return out;
}

function hashRows(seed: number): unknown[] {
  const out: unknown[] = [];
  for (let i = -64; i <= 64; i++) {
    const h: unknown[] = [];
    for (let j = -64; j <= 64; j++) h.push(d(seed === 0 ? hash2(i, j) : hash2(i, j, seed)));
    out.push({ seed, i, h });
  }
  return out;
}

function hashOdd(): unknown[] {
  const xs = [0, -0, 1, -1, 3.7, -3.7, 0.5, -0.5, 2 ** 31, -(2 ** 31), 2 ** 31 - 1, -(2 ** 31) - 1, 2 ** 32, 2 ** 32 + 5, -(2 ** 32) - 5, 1e10, -1e10, 2 ** 53, 2 ** 60, NaN, Infinity, -Infinity, 374761393, 668265263];
  const seeds = [0, 1, 99, 2246822519, -1, 3.7, 2 ** 32 + 99, NaN];
  const s = inputs(77);
  const out: unknown[] = [];
  for (let k = 0; k < 600; k++) {
    const i = xs[Math.floor(s() * xs.length)]!;
    const j = s() < 0.5 ? xs[Math.floor(s() * xs.length)]! : Math.floor(s() * 2000) - 1000;
    const seed = seeds[Math.floor(s() * seeds.length)]!;
    out.push([d(i), d(j), d(seed), d(hash2(i, j, seed))]);
  }
  return out;
}

export function dump(): Fixture[] {
  return [
    ...NEXT_SEEDS.map((seed) => fixture('rng', `next_seed_${seed}`, SRC, { seed: d(seed), next: draws(seed, 10000) })),
    fixture('rng', 'next_seeds', SRC, MORE_SEEDS.map((seed) => ({ seed: d(seed), next: draws(seed, 100) }))),
    ...[1, 42, -12345].map((seed) => fixture('rng', `ops_seed_${seed}`, SRC, ops(seed, 3000))),
    ...HASH_SEEDS.map((seed) => fixture('rng', `hash2_seed_${seed}`, SRC, hashRows(seed))),
    fixture('rng', 'hash2_odd', SRC, hashOdd()),
  ];
}
