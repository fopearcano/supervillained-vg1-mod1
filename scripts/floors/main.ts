/**
 * `npm run floors -- [--base <git rev>] [--write]`: carries every floor design of both art
 * manifests over to the maps as they are now (scripts/floors/carry.ts), from the maps as they were
 * at `--base` (default HEAD). Run it after making a story map bigger or changing its tiles, before
 * committing the map. Without `--write` it only reports. A design whose map did not change comes out
 * byte for byte, so a run over unchanged maps writes nothing.
 *
 * The maps are the Godot game's data (phase 16: no tool reads the TypeScript game, src/): now, the working tree's
 * godot/data/ (themes.json's STORY_MAP_KEYS, maps/<key>.json, levels/level1.json); at `--base`, the same files'
 * text at that revision (`git show <rev>:godot/data/...`), so they are exactly what the designs were laid out on.
 */
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { parseAsciiMap } from '../shared/level';
import { level1, storyMaps } from '../shared/tables';
import { carryFloorDesign, type GroundGrid } from './carry';

const BANKS = ['godot/art/environment-ink/manifest.json', 'godot/art/environment-ink-vibrant/manifest.json'];

interface MapSources {
  storyMaps: Record<string, { rows: readonly string[]; base: string }>;
  arcadeRows: readonly string[];
}

/** The maps of the working tree (`root`), or at a revision (`readFile`: a root-relative path to its text there). */
function loadMaps(root: string, readFile?: (path: string) => string): MapSources {
  return { storyMaps: storyMaps(root, readFile), arcadeRows: level1(root, readFile).source.rows };
}

function gridOf(src: MapSources, map: string): GroundGrid | null {
  if (map === 'arcade') return parseAsciiMap(src.arcadeRows, { requireExit: false });
  const def = src.storyMaps[map];
  return def ? parseAsciiMap(def.rows, { base: def.base, requireExit: false }) : null;
}

export async function main(args: string[]): Promise<number> {
  const at = args.indexOf('--base');
  const base = at >= 0 ? args[at + 1]! : 'HEAD';
  const write = args.includes('--write');
  const root = process.cwd();
  // The data at `base`, to read the maps the designs were laid out on.
  const atBase = (rel: string) => execFileSync('git', ['show', `${base}:${rel}`], { cwd: root, encoding: 'utf8', maxBuffer: 1 << 28 });
  const before = loadMaps(root, atBase);
  const after = loadMaps(root);
  let changes = 0;
  for (const file of BANKS) {
    const text = readFileSync(file, 'utf8');
    const crlf = text.includes('\r\n');
    const manifest = JSON.parse(text);
    let changed = false;
    for (const [key, design] of Object.entries<{ width: number; height: number; environment: string; tiles: Record<string, string> }>(manifest.floorDesigns ?? {})) {
      const map = key.slice(key.indexOf(':') + 1);
      const old = gridOf(before, map);
      const now = gridOf(after, map);
      if (!old || !now) {
        console.log(`${file} ${key}: no such map ${!old ? `at ${base}` : 'now'}; left as it is`);
        continue;
      }
      if (old.width !== design.width || old.height !== design.height) {
        console.log(`${file} ${key}: laid out for ${design.width} x ${design.height}, the map at ${base} is ${old.width} x ${old.height}; left as it is`);
        continue;
      }
      const frames = new Set(Object.keys(manifest.zones[design.environment]?.frames ?? {}));
      const r = carryFloorDesign(old, now, design.tiles, frames);
      const same = now.width === design.width && now.height === design.height && JSON.stringify(r.tiles) === JSON.stringify(design.tiles);
      if (same) continue;
      changes++;
      changed = true;
      console.log(
        `${file} ${key}: ${design.width} x ${design.height} -> ${now.width} x ${now.height}, ${Object.keys(design.tiles).length} -> ${Object.keys(r.tiles).length} tiles (${r.added} given a material, ${r.dropped} dropped, ${r.approximated} with fewer edges than asked)`,
      );
      manifest.floorDesigns[key] = { width: now.width, height: now.height, environment: design.environment, tiles: r.tiles };
    }
    if (changed && write) {
      let out = JSON.stringify(manifest, null, 2) + '\n';
      if (crlf) out = out.replace(/\n/g, '\r\n');
      writeFileSync(file, out);
    }
  }
  console.log(changes ? `${changes} design(s) ${write ? 'written' : 'would change (run with --write)'}` : 'every design matches its map');
  return 0;
}
