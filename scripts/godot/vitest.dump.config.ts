/**
 * The Vitest configuration of the dumps that need `vi.mock` (docs/godot-port/phases/07-story-engine.md, step F):
 * `scripts/godot/dump/<area>.vitest.dump.ts`, run by scripts/godot/dump/run.mjs (`npm run godot:dump`, `godot:dump:check`)
 * as `vitest run --config scripts/godot/vitest.dump.config.ts <file>`, never by `npm test` (the root config includes
 * tests/ only, and this file is not under it). The dump writes its fixtures as JSON to the file named by the
 * environment variable SV_DUMP_OUT; run.mjs reads them back and writes them as every other area's.
 */
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vitest/config';

export default defineConfig({
  // The repository root, wherever vitest is started from: the dumps import src/ as the game does.
  root: fileURLToPath(new URL('../..', import.meta.url)),
  test: {
    include: ['scripts/godot/dump/*.vitest.dump.ts'],
    environment: 'node',
    // One file, one test: the dump records module state (the mocks), so nothing runs beside it.
    fileParallelism: false,
    testTimeout: 120_000,
  },
});
