/**
 * SvRandom's fixtures (godot/src/port/sv_random.gd; godot/tests/unit/test_sv_random.gd): the harness's seeded
 * Math.random, the stream every TS check, trace and playtest draws from, computed in the harness's Chromium. Exact
 * (32-bit integer arithmetic, then a division by 2^32): the test compares with check_bits.
 *
 * - stream_seed_<seed>: 10,000 draws for the seeds 0, 1, 7, 42 and 2^32-1, one file per seed, with the draw count.
 * - stream_seeds: 100 draws for the seeds `seed >>> 0` turns into others (-1, 2^32, 3.7, -12345, NaN, -0).
 *
 * The generator is copied verbatim from `harnessInit` in scripts/harness.mjs (not taken from _lib.ts's
 * harnessStream), so that this fixture records the harness itself: if the harness changes, copy it again.
 */
import { d, fixture, type Fixture } from './_lib';

const SRC = 'scripts/harness.mjs (harnessInit: the seeded Math.random)';

/**
 * The harness's Math.random for `seed`, and its draw counter (`H.draws`, `__harness.draws`). The page's own
 * Math.random is put back before this returns: dumping never moves the booted game's stream.
 */
function harness(seed: number | null): { random: () => number; H: { draws: number } } {
  const H = { draws: 0 };
  const saved = Math.random;
  try {
    // --- Verbatim from scripts/harness.mjs, harnessInit. ---
    // Seeded Math.random (mulberry32).
    if (seed !== null && seed !== undefined) {
      let a = seed >>> 0;
      Math.random = function random() {
        H.draws++;
        a = (a + 0x6d2b79f5) | 0;
        let t = Math.imul(a ^ (a >>> 15), 1 | a);
        t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
      };
    }
    // --- End of the copy. ---
    return { random: Math.random, H };
  } finally {
    Math.random = saved;
  }
}

function stream(seed: number, n: number): { seed: unknown; draws: number; next: unknown[] } {
  const { random, H } = harness(seed);
  const next: unknown[] = [];
  for (let k = 0; k < n; k++) next.push(d(random()));
  return { seed: d(seed), draws: H.draws, next };
}

export function dump(): Fixture[] {
  return [
    ...[0, 1, 7, 42, 2 ** 32 - 1].map((seed) => fixture('sv_random', `stream_seed_${seed}`, SRC, stream(seed, 10000))),
    fixture('sv_random', 'stream_seeds', SRC, [-1, 2 ** 32, 3.7, -12345, NaN, -0].map((seed) => stream(seed, 100))),
  ];
}
