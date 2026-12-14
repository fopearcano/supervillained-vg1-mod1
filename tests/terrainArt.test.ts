import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { LEVEL_1 } from '../src/content/levels/level1';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { TERRAIN_BACKDROP, materialFloorFrame, terrainArtworkFrames, terrainEdgeFrames, terrainSurfaceFrame } from '../src/core/assets/terrainArt';
import { TH, TW } from '../src/core/math/projection';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

const map = (rows: readonly string[], base = '.') => new GameMap(parseAsciiMap(rows, { base, requireExit: false }));

describe('Color Ink ground composition', () => {
  it('uses delivered material frames on the reworked park and every campaign map', () => {
    const park = LEVEL_1.source;
    if (park.format !== 'ascii') throw new Error('test requires the ASCII park');
    const maps = [
      { theme: 'greenzone', map: map(park.rows) },
      ...Object.values(STORY_MAPS).map(({ theme, rows, base }) => ({ theme, map: map(rows, base) })),
    ];
    let authored = 0;
    for (const dir of ['environment-ink', 'environment-ink-vibrant']) {
      const file = new URL(`../public/${dir}/manifest.json`, import.meta.url);
      const bank = JSON.parse(readFileSync(file, 'utf8')) as {
        zones: Record<string, { frames: Record<string, unknown> }>;
        themeFallbacks: Record<string, string>;
      };
      for (const { theme, map: level } of maps) {
        const zone = bank.themeFallbacks[theme];
        expect(zone, theme).toBeTypeOf('string');
        for (let y = 0; y < level.height; y++) {
          for (let x = 0; x < level.width; x++) {
            const frame = materialFloorFrame(level, x, y, zone);
            if (!frame) continue;
            expect(bank.zones[zone!]!.frames[frame], `${dir}/${zone}/${frame}`).toBeDefined();
            authored++;
          }
        }
      }
    }
    expect(authored).toBeGreaterThan(1000);
  });

  it('distinguishes natural shore, quay, wall footing and woodland boundaries', () => {
    const scenery = map(['S.~..', '.^~_.', '..%#.', '.=..#']);
    expect(terrainEdgeFrames(scenery, 2, 1)).toEqual(['terrainEdge_quay_14']);
    expect(terrainEdgeFrames(scenery, 2, 0)).toEqual(['terrainEdge_shore_10']);
    expect(terrainEdgeFrames(scenery, 2, 3)).toEqual(['terrainEdge_masonry_1']);
    expect(terrainEdgeFrames(scenery, 3, 3)).toEqual(['terrainEdge_verge_3']);
    expect(terrainEdgeFrames(scenery, 2, 2)).toEqual([]);
    expect(materialFloorFrame(scenery, 2, 1, 'ch03_venice')).toBeUndefined();
    expect(materialFloorFrame(scenery, 1, 3, 'ch01_greenzone')).toBeUndefined();
  });

  it('has a backdrop, 60 native border masks and four accent frames in every supplied zone', () => {
    const entries = Object.entries(terrainArtworkFrames);
    expect(entries).toHaveLength(65);
    for (const [name, { w, h, anchorX, anchorY }] of entries) {
      expect([w, h, anchorX, anchorY], name).toEqual(name === TERRAIN_BACKDROP ? [128, 128, 0, 0] : [TW, TH, TW / 2, 0]);
    }
    for (const bank of ['environment-ink', 'environment-ink-vibrant']) {
      const index = new URL(`../public/${bank}/manifest.json`, import.meta.url);
      const { zones } = JSON.parse(readFileSync(index, 'utf8')) as { zones: Record<string, { terrain: string }> };
      for (const [zone, { terrain }] of Object.entries(zones)) {
        expect(terrain, zone).toBe(`${zone}-terrain.png`);
        const png = readFileSync(new URL(terrain, index));
        for (const [name, { x, y, w, h }] of entries) {
          expect(x + w, `${zone}/${name}`).toBeLessThanOrEqual(png.readUInt32BE(16));
          expect(y + h, `${zone}/${name}`).toBeLessThanOrEqual(png.readUInt32BE(20));
        }
      }
    }
  });

  it('places every regional accent variant on its own surface and avoids props', () => {
    const fields = map(Array.from({ length: 30 }, (_, y) => (y === 0 ? 'TS' : 'T').padEnd(15, '.') + '*'.repeat(15)));
    const accents = new Set<string>();
    for (let y = 0; y < fields.height; y++) {
      for (let x = 0; x < fields.width; x++) {
        const accent = terrainSurfaceFrame(fields, x, y, 'ch01_greenzone');
        if (x === 0 || x >= 15) expect(accent).toBeUndefined();
        if (accent) accents.add(accent);
      }
    }
    expect([...accents].sort()).toEqual(['terrainAccent_0', 'terrainAccent_1', 'terrainAccent_2', 'terrainAccent_3']);
  });

  it("draws a pitch (the Lido's battalion pitches) as sand: the sand's details, not the paving's", () => {
    // ch06_island's details lie on sand: a pitch tile keeps them, cobbles there do not.
    const beach = map(Array.from({ length: 30 }, (_, y) => (y === 0 ? 'S' : '-').padEnd(30, '-')), '-');
    let sand = 0;
    for (let y = 0; y < beach.height; y++) {
      for (let x = 0; x < beach.width; x++) {
        const plain = terrainSurfaceFrame(beach, x, y, 'ch06_island', undefined, 'floorArt_sand_0_0');
        expect(terrainSurfaceFrame(beach, x, y, 'ch06_island', undefined, 'floorArt_pitch_0_0'), `${x},${y}`).toBe(plain);
        if (plain) {
          sand++;
          expect(terrainSurfaceFrame(beach, x, y, 'ch06_island', undefined, 'floorArt_cobble_0_0')).toBeUndefined();
        }
      }
    }
    expect(sand).toBeGreaterThan(0);
  });

  it('puts no accent where a floor design paints another kind of surface (the study rug, cobbles on the lawn)', () => {
    const material = (frame: string) => /^floorArt_([a-z]+)_/.exec(frame)![1]!;
    for (const dir of ['environment-ink', 'environment-ink-vibrant']) {
      const bank = JSON.parse(readFileSync(new URL(`../public/${dir}/manifest.json`, import.meta.url), 'utf8')) as {
        floorDesigns: Record<string, { environment: string; tiles: Record<string, string> }>;
      };
      const kept: Record<string, number> = {};
      const dropped: Record<string, number> = {};
      for (const [key, design] of Object.entries(bank.floorDesigns)) {
        const source = STORY_MAPS[key.split(':')[1] as keyof typeof STORY_MAPS];
        if (!source) continue;
        const level = map(source.rows, source.base);
        for (let y = 0; y < level.height; y++) {
          for (let x = 0; x < level.width; x++) {
            const frame = design.tiles[String(level.index(x, y))];
            if (!frame || !terrainSurfaceFrame(level, x, y, design.environment)) continue;
            const tally = terrainSurfaceFrame(level, x, y, design.environment, undefined, frame) ? kept : dropped;
            const k = `${design.environment}:${material(frame)}`;
            tally[k] = (tally[k] ?? 0) + 1;
          }
        }
      }
      // The study's rug (markers 1 and 6 are boards under it) and the palace's carpet keep no scratches or inlay.
      expect(dropped['ch01_study:rug'], dir).toBe(2);
      expect(dropped['ch08_study:rug'], dir).toBe(2);
      expect(dropped['ch07_palace:rug'], dir).toBe(2);
      // Flowers stay on the meadow, scratches on the boards, cracks on the paving (the quay is paving too).
      for (const k of ['ch01_greenzone:meadow', 'ch01_study:planks', 'ch03_venice:quay', 'ch06_winter:snow', 'ch07_constantinople:cobble']) {
        expect(kept[k], `${dir} ${k}`).toBeGreaterThan(0);
      }
      for (const k of Object.keys(dropped)) expect(kept[k], `${dir} ${k}`).toBeUndefined();
      for (const k of ['ch01_greenzone:cobble', 'ch06_winter:mud', 'ch07_constantinople:sand']) {
        expect(dropped[k], `${dir} ${k}`).toBeGreaterThan(0);
      }
    }
  });
});
