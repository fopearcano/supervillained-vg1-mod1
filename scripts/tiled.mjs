#!/usr/bin/env node
/**
 * The Tiled tools (scripts/tiled/, docs/TILED.md), run through Vite's module runner so they can
 * load their own TypeScript (scripts/tiled/, scripts/shared/), which reads and writes the Godot
 * game's maps (godot/data/) and the art banks' floor designs.
 *
 *   npm run tiled:export [-- --dir <folder> --zip <file>]
 *   npm run tiled:import -- <edited zip or folder> [--dry-run] [--force] [--report <file>]
 */
import { runnerImport } from 'vite';

const [command, ...args] = process.argv.slice(2);
if (command !== 'export' && command !== 'import') {
  console.error('usage: node scripts/tiled.mjs export|import [options]');
  process.exit(2);
}
const { module } = await runnerImport(`/scripts/tiled/${command}.ts`, { root: process.cwd(), configFile: false, logLevel: 'error' });
const code = await module.main(args);
process.exitCode = typeof code === 'number' ? code : 0;
