import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { carryFloorDesign, floorFrame, FLOOR_NAME } from '../scripts/floors/carry';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { parseAsciiMap } from '../src/systems/world/level';

const grid = (rows: string[]) => parseAsciiMap(rows, { base: '.', requireExit: false });
const all = (materials: string[]) => {
  const s = new Set<string>();
  for (const m of materials) for (let p = 0; p < 4; p++) for (let e = 0; e < 16; e++) s.add(`floorArt_${m}_${p}_${e}`);
  return s;
};

describe('floor designs carried over to a changed map', () => {
  // A 4 x 3 lawn (meadow) with a stone strip (cobble), forest on the right.
  const before = grid(['S..#', '...#', '::::']);
  const design: Record<string, string> = {
    0: 'floorArt_meadow_0_9',
    1: 'floorArt_meadow_1_1',
    2: 'floorArt_meadow_0_3',
    4: 'floorArt_meadow_2_12',
    5: 'floorArt_meadow_3_4',
    6: 'floorArt_meadow_2_6',
    8: 'floorArt_cobble_0_13',
    9: 'floorArt_cobble_1_5',
    10: 'floorArt_cobble_0_5',
    11: 'floorArt_cobble_1_7',
  };
  const frames = all(['meadow', 'cobble', 'planks']);

  it('keeps an unchanged map byte for byte', () => {
    const r = carryFloorDesign(before, before, design, frames);
    expect(r.tiles).toEqual(design);
    expect(r.added + r.dropped + r.approximated).toBe(0);
  });

  it('extends a bigger map with the material the design uses on each ground', () => {
    // Two columns at the right, a row at the bottom; the forest opened into lawn.
    const after = grid(['S.....', '......', '::::::', '......']);
    const r = carryFloorDesign(before, after, design, frames);
    const at = (i: number, j: number) => r.tiles[String(j * 6 + i)];
    // Every old tile at its place, with the same material.
    expect(FLOOR_NAME.exec(at(0, 0)!)?.[1]).toBe('meadow');
    expect(FLOOR_NAME.exec(at(3, 2)!)?.[1]).toBe('cobble');
    // The opened forest and the new tiles: meadow on grass, cobble on stone.
    expect(FLOOR_NAME.exec(at(3, 0)!)?.[1]).toBe('meadow');
    expect(FLOOR_NAME.exec(at(5, 1)!)?.[1]).toBe('meadow');
    expect(FLOOR_NAME.exec(at(5, 2)!)?.[1]).toBe('cobble');
    expect(FLOOR_NAME.exec(at(2, 3)!)?.[1]).toBe('meadow');
    // Edges by the rule: the lawn's old right edge is gone, the new corner has its own.
    expect(at(2, 0)).toBe('floorArt_meadow_0_1');
    expect(at(5, 0)).toBe('floorArt_meadow_1_3');
    // The row under the stone strip is lawn: the strip's bottom edge stays.
    expect(at(1, 2)).toBe('floorArt_cobble_1_5');
    expect(r.added).toBe(2 + 4 + 2 + 6);
    expect(r.approximated).toBe(0);
  });

  it('gives a changed ground a new material, and leaves ground without floor art bare', () => {
    // A lawn tile paved; a stone tile turned to deep water.
    const after = grid(['S:.#', '...#', ':~::']);
    const r = carryFloorDesign(before, after, design, frames);
    expect(r.tiles['1']).toMatch(/^floorArt_cobble_/);
    expect(r.tiles['9']).toBeUndefined();
    expect(r.dropped).toBe(2);
  });

  it('draws fewer edges when the atlas lacks a frame, never more', () => {
    const few = new Set(['floorArt_rug_0_0', 'floorArt_rug_1_0', 'floorArt_rug_2_0', 'floorArt_rug_3_0', 'floorArt_rug_2_1', 'floorArt_rug_1_9']);
    expect(floorFrame('rug', 1, 9, few)).toEqual({ name: 'floorArt_rug_1_9', exact: true });
    expect(floorFrame('rug', 0, 1, few)).toEqual({ name: 'floorArt_rug_2_1', exact: true });
    expect(floorFrame('rug', 3, 11, few)).toEqual({ name: 'floorArt_rug_1_9', exact: false });
    expect(floorFrame('rug', 3, 6, few)).toEqual({ name: 'floorArt_rug_3_0', exact: false });
    expect(floorFrame('mud', 0, 0, few)).toBeNull();
  });

  it('every delivered design matches its map, in both banks', () => {
    for (const bank of ['environment-ink', 'environment-ink-vibrant']) {
      const manifest = JSON.parse(readFileSync(`public/${bank}/manifest.json`, 'utf8'));
      for (const [key, d] of Object.entries<{ width: number; height: number; environment: string; tiles: Record<string, string> }>(manifest.floorDesigns)) {
        const map = key.slice(key.indexOf(':') + 1);
        if (map === 'arcade') continue;
        const def = STORY_MAPS[map as keyof typeof STORY_MAPS];
        expect(def, key).toBeDefined();
        const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
        expect([level.width, level.height], `${bank} ${key}`).toEqual([d.width, d.height]);
        // Carried over to its own map, it is as delivered: the rule holds everywhere.
        const frames = new Set(Object.keys(manifest.zones[d.environment].frames));
        expect(carryFloorDesign(level, level, d.tiles, frames).tiles, `${bank} ${key}`).toEqual(d.tiles);
      }
    }
  });
});
