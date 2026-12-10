#!/usr/bin/env node
/**
 * The floor designs carried over to changed maps (scripts/floors/), run through Vite's module
 * runner so it reads the game's TypeScript maps as they are.
 *
 *   npm run floors -- [--base <git rev>] [--write]
 */
import { runnerImport } from 'vite';

const { module } = await runnerImport('/scripts/floors/main.ts', { root: process.cwd(), configFile: false, logLevel: 'error' });
process.exitCode = await module.main(process.argv.slice(2));
