import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { blockFrame, buildingProblems, BUILDINGS, CITY_KINDS, VENICE_KINDS, type BuildingPlacement } from '../scripts/shared/buildings';
import { decodeData } from '../scripts/shared/godotData';
import { groundAt, parseAsciiMap, type LevelData, type ParseOptions } from '../scripts/shared/level';
import { hash2 } from '../scripts/shared/rng';
import { Ground, LEGEND, LEVEL_1, PROP_INFO, STORY_MAPS, isGroundWalkable } from '../scripts/shared/tables';

/**
 * The tools' copies of the TS game's functions (scripts/shared/: phase 16, so no tool imports src/) against the Godot
 * port's fixtures, which record the TS's own results (godot/tests/fixtures/, written by scripts/godot/dump/ in the
 * TS's page): hash2 (rng/), the building catalogue, blockFrame and buildingProblems (buildings/), parseAsciiMap over
 * small maps and every stage the tools read (world/), so neither the copies nor the tables can drift from the game.
 */

const FIX = 'godot/tests/fixtures';
const fixture = (name: string): unknown => decodeData((JSON.parse(readFileSync(`${FIX}/${name}.json`, 'utf8')) as { cases: unknown }).cases);
const utf8 = new TextEncoder();

function fnv1a(bytes: ArrayLike<number>): number {
  let h = 0x811c9dc5;
  for (let k = 0; k < bytes.length; k++) {
    h ^= bytes[k]! & 255;
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h >>> 0;
}

describe('the tools\' hash2 (scripts/shared/rng.ts)', () => {
  it.each([0, 1, 99, 2246822519])('gives the TS\'s hash2 for i, j in -64..64 at seed %i', (seed) => {
    const rows = fixture(`rng/hash2_seed_${seed}`) as { seed: number; i: number; h: number[] }[];
    expect(rows.length).toBe(129);
    for (const row of rows) {
      const got = Array.from({ length: 129 }, (_, k) => (seed === 0 ? hash2(row.i, k - 64) : hash2(row.i, k - 64, seed)));
      expect(got, `seed ${seed}, i ${row.i}`).toEqual(row.h);
    }
  });

  it('gives the TS\'s hash2 of odd inputs (fractions, huge, NaN, the infinities, -0)', () => {
    const cases = fixture('rng/hash2_odd') as [number, number, number, number][];
    expect(cases.length).toBeGreaterThan(10);
    for (const [i, j, seed, h] of cases) expect(Object.is(hash2(i, j, seed), h), `hash2(${i}, ${j}, ${seed})`).toBe(true);
  });
});

describe('the tools\' building catalogue and checks (godot/data/buildings.json, scripts/shared/buildings.ts)', () => {
  it('holds the TS\'s catalogue, kind by kind and in its order', () => {
    const [zones, ...kinds] = fixture('buildings/catalogue') as [string[], ...unknown[][]];
    expect(zones).toEqual(['ch07_constantinople', 'ch03_venice']);
    expect(Object.keys(BUILDINGS)).toEqual(kinds.map((k) => k[0]));
    for (const [kind, a, b, height, landmark, zone, water, group] of kinds as [string, number, number, number, boolean, string, boolean, string][]) {
      const def = BUILDINGS[kind]!;
      expect([def.a, def.b, def.height, def.landmark === true, def.zone, def.water === true], kind).toEqual([a, b, height, landmark, zone, water]);
      expect(group, kind).toBe(kind in CITY_KINDS ? 'city' : kind in VENICE_KINDS ? 'venice' : '');
    }
  });

  it('frames each block as the TS (blockFrame: the frame its pieces were cut from)', () => {
    const cases = fixture('buildings/pieces') as [string, number, number, number, number, unknown][];
    const kinds = Object.keys(BUILDINGS);
    for (const [k, kind] of kinds.entries()) {
      const [name, , , w, h] = cases[4 * k]!;
      expect(name).toBe(kind);
      const f = blockFrame(BUILDINGS[kind]!);
      expect([f.w, f.h, f.anchorX, f.anchorY], kind).toEqual([w, h, 16 * BUILDINGS[kind]!.a, h]);
    }
  });

  it.each([['city', 'city'], ['venice', 'venice'], ['st_marks', 'stMarks'], ['lido', 'lido']])('finds what the TS finds wrong with %s\'s buildings', (file, stage) => {
    const f = fixture(`buildings/problems_${file}`) as {
      stage: string; zone: string; rows: string[]; placements: [string, number, number][]; extra: [string, number, number][];
      cases: { label: string; zone: string | null; di: number; dj: number; extra: boolean; count: number; hash: number; first: string[] }[];
    };
    const place = ([kind, i, j]: [string, number, number]): BuildingPlacement => ({ kind, i, j });
    expect(f.stage).toBe(stage);
    const placements = f.placements.map(place);
    const extra = f.extra.map(place);
    // The stage the tools read is the one the fixture was made from.
    expect(STORY_MAPS[stage]!.rows).toEqual(f.rows);
    expect(STORY_MAPS[stage]!.buildings).toEqual(placements);
    expect(f.cases.length).toBe(9);
    for (const c of f.cases) {
      const moved = placements.map((p) => ({ kind: p.kind, i: p.i + c.di, j: p.j + c.dj }));
      const found = buildingProblems(f.rows, c.extra ? [...moved, ...extra] : moved, c.zone ?? undefined);
      expect({ count: found.length, hash: fnv1a(utf8.encode(found.join('\n'))), first: found.slice(0, 40) }, c.label).toEqual({ count: c.count, hash: c.hash, first: c.first });
    }
  });
});

describe('the tools\' map parser (scripts/shared/level.ts) and stages (godot/data/maps/)', () => {
  function shape(level: LevelData, groundBytes: boolean): Record<string, unknown> {
    const counts = new Array<number>(14).fill(0);
    for (const g of level.ground) counts[g]!++;
    return {
      width: level.width,
      height: level.height,
      ground: groundBytes ? Array.from(level.ground) : fnv1a(level.ground),
      counts,
      props: level.props.map((p) => [p.kind, p.i, p.j]),
      markers: Object.entries(level.markers).map(([k, m]) => [k, m.i, m.j]),
      start: [level.start.i, level.start.j],
      exit: [level.exit.i, level.exit.j],
    };
  }

  it('parses small maps, good and bad, as the TS parses them', () => {
    const cases = fixture('world/parse_cases') as { rows: string[]; opts: ParseOptions | null; error: string | null; out: Record<string, unknown> | null }[];
    expect(cases.length).toBeGreaterThan(20);
    for (const c of cases) {
      let error: string | null = null;
      let out: Record<string, unknown> | null = null;
      try {
        out = shape(parseAsciiMap(c.rows, c.opts ?? undefined), true);
      } catch (e) {
        error = (e as Error).message;
      }
      expect({ error, out }, JSON.stringify(c.rows)).toEqual({ error: c.error, out: c.out });
    }
  });

  it('reads every stage, and the Green Zone, as the TS had it, and parses each as the TS did', () => {
    const cases = fixture('world/parsed_maps') as ({ key: string; base: string; requireExit: boolean } & Record<string, unknown>)[];
    expect(cases.map((c) => c.key)).toEqual([...Object.keys(STORY_MAPS), 'greenzone']);
    for (const c of cases) {
      const rows = c.key === 'greenzone' ? LEVEL_1.source.rows : STORY_MAPS[c.key]!.rows;
      const base = c.key === 'greenzone' ? '.' : STORY_MAPS[c.key]!.base;
      expect(base, c.key).toBe(c.base);
      const level = parseAsciiMap(rows, c.key === 'greenzone' ? {} : { base, requireExit: false });
      const { key: _k, base: _b, requireExit: _r, map: _m, ...want } = c;
      expect(shape(level, false), c.key).toEqual(want);
    }
  });

  it('keeps the legend\'s grounds and walkability (godot/data/tools.json) as the parser reads them', () => {
    expect(Object.values(Ground)).toEqual([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]);
    const walkable = Object.values(Ground).filter((g) => isGroundWalkable(g));
    expect(walkable).toEqual([1, 2, 3, 4, 6, 7, 8, 9, 12, 13]);
    expect(LEGEND['%']).toEqual({ ground: Ground.Wall });
    expect(LEGEND.G).toEqual({ ground: Ground.Deep, prop: 'galley' });
    expect(PROP_INFO.tree).toEqual({ solid: true, radius: 0.32, tall: true, vertical: true });
    expect(groundAt(parseAsciiMap(['S.E']), -1, 0)).toBe(Ground.Void);
  });
});
