/**
 * `npm run floors -- [--base <git rev>] [--write]`: carries every floor design of both art
 * manifests over to the maps as they are now (scripts/floors/carry.ts), from the maps as they were
 * at `--base` (default HEAD). Run it after making a story map bigger or changing its tiles, before
 * committing the map. Without `--write` it only reports. A design whose map did not change comes out
 * byte for byte, so a run over unchanged maps writes nothing.
 *
 * The old maps are read from the revision's sources (`git archive`, then Vite's module runner),
 * so they are exactly what the designs were laid out on.
 */
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { runnerImport } from 'vite';
import { carryFloorDesign, type GroundGrid } from './carry';

const BANKS = ['public/environment-ink/manifest.json', 'public/environment-ink-vibrant/manifest.json'];

interface MapSources {
  storyMaps: Record<string, { rows: readonly string[]; base: string }>;
  arcadeRows: readonly string[];
  parse: (rows: readonly string[], opts: { base?: string; requireExit?: boolean }) => GroundGrid;
}

async function loadMaps(root: string): Promise<MapSources> {
  const opts = { root, configFile: false as const, logLevel: 'error' as const };
  const story = await runnerImport<{ STORY_MAPS: MapSources['storyMaps'] }>('/src/content/maps/storyMaps.ts', opts);
  const level = await runnerImport<{ LEVEL_1: { source: { rows: readonly string[] } } }>('/src/content/levels/level1.ts', opts);
  const parser = await runnerImport<{ parseAsciiMap: MapSources['parse'] }>('/src/systems/world/level.ts', opts);
  return { storyMaps: story.module.STORY_MAPS, arcadeRows: level.module.LEVEL_1.source.rows, parse: parser.module.parseAsciiMap };
}

function gridOf(src: MapSources, map: string): GroundGrid | null {
  if (map === 'arcade') return src.parse(src.arcadeRows, { requireExit: false });
  const def = src.storyMaps[map];
  return def ? src.parse(def.rows, { base: def.base, requireExit: false }) : null;
}

export async function main(args: string[]): Promise<number> {
  const at = args.indexOf('--base');
  const base = at >= 0 ? args[at + 1]! : 'HEAD';
  const write = args.includes('--write');
  const dir = mkdtempSync(join(tmpdir(), 'sv-floors-'));
  try {
    // The sources at `base`, to read the maps the designs were laid out on.
    const tar = execFileSync('git', ['archive', base, 'src'], { maxBuffer: 1 << 28 });
    execFileSync('tar', ['-x', '-C', dir], { input: tar });
    const before = await loadMaps(dir);
    const after = await loadMaps(process.cwd());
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
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}
