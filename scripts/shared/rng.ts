/**
 * Copied from src/core/util/rng.ts (`hash2`, as it is at the phase 16 freeze) for the tools (phase 16: no tool imports
 * src/). tests/sharedTables.test.ts checks it against the Godot port's fixtures (godot/tests/fixtures/rng/), which
 * record the TS's own results, so the copy cannot drift.
 */

/** Stable hash of two integers (and a seed) to [0, 1). Used for per-tile decoration choices. */
export function hash2(i: number, j: number, seed = 0): number {
  let h = Math.imul(i, 374761393) ^ Math.imul(j, 668265263) ^ Math.imul(seed, 2246822519);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}
