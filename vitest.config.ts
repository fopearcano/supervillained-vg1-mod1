// The tools' tests (npm run test:tools): the TypeScript and Python tools that read and write the Godot game's data
// (scripts/tiled, scripts/floors, scripts/shared, the city and Venice writers, the art brief). The game's own tests are
// Godot's (npm test, godot/tests/). Until the switch-over (port phase 18) these settings lived in vite.config.ts.
import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: { include: ['tests/**/*.test.ts'], environment: 'node' },
});
