import { execFileSync } from 'node:child_process';
import { copyFileSync, cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { describe, expect, it, vi } from 'vitest';
import { carryFloorDesign, floorFrame, FLOOR_NAME } from '../scripts/floors/carry';
import { main } from '../scripts/floors/main';
import { encData, mapFileValue, readDataText, serializeData } from '../scripts/shared/godotData';
import { STORY_MAPS } from '../scripts/shared/tables';
import { parseAsciiMap } from '../scripts/shared/level';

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
      const manifest = JSON.parse(readFileSync(`godot/art/${bank}/manifest.json`, 'utf8'));
      for (const [key, d] of Object.entries<{ width: number; height: number; environment: string; tiles: Record<string, string> }>(manifest.floorDesigns)) {
        const map = key.slice(key.indexOf(':') + 1);
        if (map === 'arcade') continue;
        const def = STORY_MAPS[map];
        expect(def, key).toBeDefined();
        const level = parseAsciiMap(def!.rows, { base: def!.base, requireExit: false });
        expect([level.width, level.height], `${bank} ${key}`).toEqual([d.width, d.height]);
        // Carried over to its own map, it is as delivered: the rule holds everywhere.
        const frames = new Set(Object.keys(manifest.zones[d.environment].frames));
        expect(carryFloorDesign(level, level, d.tiles, frames).tiles, `${bank} ${key}`).toEqual(d.tiles);
      }
    }
  });
});

describe('npm run floors (scripts/floors/main.ts)', () => {
  it('carries the designs from the maps at --base, read from the data files at that revision', async () => {
    // A repository of its own: the maps' data and the banks' manifests committed, then the study one column wider
    // committed on top (the working tree is that second commit).
    const ROOT = process.cwd();
    const dir = mkdtempSync(join(tmpdir(), 'sv-floors-'));
    const git = (...args: string[]) =>
      execFileSync('git', ['-c', 'user.name=test', '-c', 'user.email=test@example.invalid', '-c', 'commit.gpgsign=false', '-c', 'core.hooksPath=/dev/null', ...args], { cwd: dir, stdio: 'pipe' });
    const banks = ['godot/art/environment-ink/manifest.json', 'godot/art/environment-ink-vibrant/manifest.json'];
    const run = async (args: string[]): Promise<string[]> => {
      const log = vi.spyOn(console, 'log').mockImplementation(() => {});
      try {
        process.chdir(dir);
        expect(await main(args)).toBe(0);
        return log.mock.calls.map((c) => c.join(' '));
      } finally {
        process.chdir(ROOT);
        log.mockRestore();
      }
    };
    try {
      for (const rel of ['godot/data/themes.json', 'godot/data/levels/level1.json', ...banks]) {
        mkdirSync(dirname(join(dir, rel)), { recursive: true });
        copyFileSync(join(ROOT, rel), join(dir, rel));
      }
      cpSync(join(ROOT, 'godot/data/maps'), join(dir, 'godot/data/maps'), { recursive: true });
      git('init', '-q');
      git('add', '-A');
      git('commit', '-q', '-m', 'the maps');
      const file = join(dir, 'godot/data/maps/study.json');
      const { source, value } = readDataText(readFileSync(file, 'utf8'));
      const width = (value.width as number) + 1;
      writeFileSync(file, serializeData(source, encData(mapFileValue({ ...value, rows: (value.rows as string[]).map((r) => r + '#') })) as Record<string, unknown>));
      git('commit', '-q', '-am', 'the study wider');

      // From the study as it was (HEAD~1): its four designs (levels 1 and 8, both banks) carried over, nothing written.
      const before = await run(['--base', 'HEAD~1']);
      expect(before.at(-1)).toBe('4 design(s) would change (run with --write)');
      expect(before.filter((l) => / [18]:study: /.test(l) && l.includes(`-> ${width} x `)).length).toBe(4);
      expect(git('status', '--porcelain').toString()).toBe('');
      // From HEAD, whose study is already the wider one: the designs were laid out for another size, left as they are.
      const now = await run(['--base', 'HEAD']);
      expect(now.at(-1)).toBe('every design matches its map');
      expect(now.filter((l) => /study: laid out for .* left as it is$/.test(l)).length).toBe(4);
      // --write writes the two manifests, every study design as wide as the map now.
      expect((await run(['--base', 'HEAD~1', '--write'])).at(-1)).toBe('4 design(s) written');
      for (const bank of banks) {
        const designs = JSON.parse(readFileSync(join(dir, bank), 'utf8')).floorDesigns as Record<string, { width: number }>;
        expect([designs['1:study']!.width, designs['8:study']!.width], bank).toEqual([width, width]);
      }
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  }, 60_000);
});
