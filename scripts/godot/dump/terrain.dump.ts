/**
 * The terrain frame choices for every map tile (godot/src/core/assets/terrain_art.gd; godot/tests/unit/
 * test_terrain_art.gd), computed in the harness's Chromium with src/core/assets/terrainArt.ts over every map of
 * godot/data/maps/ (STORY_MAPS's stages in order, then the Green Zone: LEVEL_1's rows), each parsed as terrainArt.test.ts
 * parses them (`parseAsciiMap(rows, { base, requireExit: false })`), in each bank (public/environment-ink/ and
 * public/environment-ink-vibrant/, their manifest.json), with the zone the map's theme falls back to there
 * (`themeFallbacks[theme]`). Integer maths and hash2 only: every choice is compared exactly.
 *
 * `frames`: { names: every frame name any of the streams below gives, sorted; maps: [{ bank, key, zone, streams }] }, a
 * stream { name: [hash, count] }: the FNV-1a of its bytes and how many tiles gave something. Over the map's tiles (row by
 * row), each tile's bytes being a name's code (u16 little-endian: 0 for none, 1 + its index in `names`):
 * - `floor`: materialFloorFrame(map, x, y, zone);
 * - `edges`: terrainEdgeFrames(map, x, y), as a u8 count then the names' codes;
 * - `surface`: terrainSurfaceFrame(map, x, y, zone);
 * - `design <key>` and `design <key> bare`, for each floor design of the bank laid on that map (its key "<chapter>:<map
 *   key>", the Green Zone's "1:arcade"): terrainSurfaceFrame(map, x, y, design.environment, undefined,
 *   design.tiles[String(map.index(x, y))]) and the same without the frame;
 * - `ring`: over the 2-tile ring round the map (j from -2 to height + 1, i from -2 to width + 1, the map's own tiles left
 *   out), with the renderer's lookup (the map's ground inside it, apronGround(map, i, j, fill) outside, fill the stage's
 *   apron: forest for the Green Zone, stage.ts `apronFill(def.apron ?? APRON_BY_THEME[theme])` for a stage):
 *   materialFloorFrame, terrainEdgeFrames (count and codes) and terrainSurfaceFrame (no frame), in that order per tile.
 * `sample`: the first 12 tiles that gave something, per stream kind, in the first bank: [key, x, y, result].
 */
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { APRON_BY_THEME, STORY_MAPS, type StoryMap } from '../../../src/content/maps/storyMaps';
import { materialFloorFrame, terrainEdgeFrames, terrainSurfaceFrame } from '../../../src/core/assets/terrainArt';
import { apronGround } from '../../../src/systems/world/apron';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { Ground, LEGEND, isGroundWalkable } from '../../../src/systems/world/tiles';
import { fixture, fnv1a, type Fixture } from './_lib';

const BANKS = ['environment-ink', 'environment-ink-vibrant'] as const;

interface Bank {
  themeFallbacks: Record<string, string>;
  floorDesigns: Record<string, { environment: string; tiles: Record<string, string> }>;
}

/** story/engine/stage.ts apronFill (module-private there): a solid ground of the legend, forest otherwise. */
function apronFill(symbol: string): Ground {
  const g = LEGEND[symbol]?.ground;
  return typeof g === 'number' && !isGroundWalkable(g) && g !== Ground.Void ? g : Ground.Forest;
}

interface MapEntry {
  key: string;
  theme: string;
  design: string;
  map: GameMap;
  fill: Ground;
}

function maps(): MapEntry[] {
  const out: MapEntry[] = [];
  for (const [key, def] of Object.entries(STORY_MAPS as Record<string, StoryMap>)) {
    const map = new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
    out.push({ key, theme: def.theme, design: key, map, fill: apronFill(def.apron ?? APRON_BY_THEME[def.theme]) });
  }
  const park = LEVEL_1.source;
  if (park.format !== 'ascii') throw new Error('terrain dump: LEVEL_1 is not ASCII');
  out.push({ key: 'greenzone', theme: 'greenzone', design: 'arcade', map: new GameMap(parseAsciiMap(park.rows, { base: '.', requireExit: false })), fill: Ground.Forest });
  return out;
}

/** A stream of results: each tile's names (one, none, or a list). */
type Tile = string | undefined | string[];

export async function dump(): Promise<Fixture[]> {
  const banks: Bank[] = [];
  for (const dir of BANKS) banks.push((await (await fetch(`/${dir}/manifest.json`)).json()) as Bank);
  const all = maps();
  const runs: Array<{ bank: string; key: string; zone: string; streams: Array<[string, Tile[]]> }> = [];
  banks.forEach((bank, b) => {
    for (const { key, theme, design, map, fill } of all) {
      const zone = bank.themeFallbacks[theme]!;
      const floor: Tile[] = [];
      const edges: Tile[] = [];
      const surface: Tile[] = [];
      for (let y = 0; y < map.height; y++) {
        for (let x = 0; x < map.width; x++) {
          floor.push(materialFloorFrame(map, x, y, zone));
          edges.push(terrainEdgeFrames(map, x, y));
          surface.push(terrainSurfaceFrame(map, x, y, zone));
        }
      }
      const streams: Array<[string, Tile[]]> = [
        ['floor', floor],
        ['edges', edges],
        ['surface', surface],
      ];
      for (const [dkey, d] of Object.entries(bank.floorDesigns)) {
        if (dkey.split(':')[1] !== design) continue;
        const withFrame: Tile[] = [];
        const bare: Tile[] = [];
        for (let y = 0; y < map.height; y++) {
          for (let x = 0; x < map.width; x++) {
            withFrame.push(terrainSurfaceFrame(map, x, y, d.environment, undefined, d.tiles[String(map.index(x, y))]));
            bare.push(terrainSurfaceFrame(map, x, y, d.environment));
          }
        }
        streams.push([`design ${dkey}`, withFrame], [`design ${dkey} bare`, bare]);
      }
      const around = (i: number, j: number): Ground => (map.inBounds(i, j) ? map.groundAt(i, j) : apronGround(map, i, j, fill));
      const ring: Tile[] = [];
      for (let j = -2; j < map.height + 2; j++) {
        for (let i = -2; i < map.width + 2; i++) {
          if (map.inBounds(i, j)) continue;
          ring.push(materialFloorFrame(map, i, j, zone, around), terrainEdgeFrames(map, i, j, around), terrainSurfaceFrame(map, i, j, zone, around));
        }
      }
      streams.push(['ring', ring]);
      runs.push({ bank: BANKS[b]!, key, zone, streams });
    }
  });
  const nameSet = new Set<string>();
  for (const r of runs) for (const [, s] of r.streams) for (const t of s) for (const n of Array.isArray(t) ? t : t ? [t] : []) nameSet.add(n);
  const names = [...nameSet].sort();
  const code = new Map(names.map((n, k) => [n, k + 1]));
  const encode = (s: Tile[]): [number, number] => {
    const bytes: number[] = [];
    let count = 0;
    const u16 = (c: number) => bytes.push(c & 255, c >> 8);
    for (const t of s) {
      if (Array.isArray(t)) {
        bytes.push(t.length);
        for (const n of t) u16(code.get(n)!);
        if (t.length) count++;
      } else {
        u16(t ? code.get(t)! : 0);
        if (t) count++;
      }
    }
    return [fnv1a(bytes), count];
  };
  const sample: Record<string, unknown[]> = {};
  const kind = (name: string) => (name.startsWith('design') ? (name.endsWith('bare') ? 'design bare' : 'design') : name);
  for (const r of runs) {
    if (r.bank !== BANKS[0]) continue;
    for (const [name, s] of r.streams) {
      if (name === 'ring') continue;
      const list = (sample[kind(name)] ??= []);
      const w = all.find((m) => m.key === r.key)!.map.width;
      s.forEach((t, k) => {
        if (list.length >= 12) return;
        if (Array.isArray(t) ? t.length : t) list.push([r.key, k % w, Math.floor(k / w), t]);
      });
    }
  }
  const out = runs.map(({ bank, key, zone, streams }) => ({
    bank,
    key,
    zone,
    streams: Object.fromEntries(streams.map(([name, s]) => [name, encode(s)])),
  }));
  return [fixture('terrain', 'frames', 'src/core/assets/terrainArt.ts', { names, maps: out, sample })];
}
