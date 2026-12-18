/**
 * The errands (src/content/campaign/chapters/errand.ts), for godot/tests/unit/test_errand.gd and test_forage.gd's errand
 * cases (docs/godot-port/phases/10-fights-band-levels-2-3.md, step C). A Vitest dump (run by scripts/godot/dump/run.mjs
 * as `vitest run --config scripts/godot/vitest.dump.config.ts`, SV_DUMP_OUT naming its output) because it needs
 * `vi.mock`: as tests/forage.test.ts does, `errand()` is wrapped so that building every sub-level's script (an errand's
 * def is in its closure, most are written inline) records each errand's def with its scene. Fixtures (area `errand`):
 *
 * - `errand/calls`: every errand call of the chapters (13), in the chapters' order: its scene, the stage it runs on and
 *   the `at` its scene's setStage gives just before it (ERRAND_STAGE below, kept by hand as the TS tests keep theirs: a
 *   script sets its stage only when played), where he stands then (`player`, the stage's start for 'S'), what
 *   errandPickups reads of the def (`seed`, `need`, `area`, `things` with every key they have) and the rest of its data
 *   but its fight and its walk's options (`objective`, `counter`, `kit`, `foes`; its keys in the def's order), the pickups errandPickups gives there (on the stage's
 *   map, as the TS tests' sceneOn: the map, where he stands, the markers), and for an errand with a kit piece the
 *   hideout tests/forage.test.ts's hideoutOf computes (kitHideout from where he stands, clear of him and of the
 *   errand's things, seeded with forageSeed(scene, stage) ^ (k + 1), k the piece's index in KIT_PIECES);
 * - `errand/stages`: every errand stage (ERRAND_MAPS, in its order): its walkable tiles and how many of them are reached
 *   from its start (tests/errand.test.ts, 'every errand stage has a start and is one walkable piece around it');
 * - `errand/bread`: tests/errand.test.ts's BREAD on farms (seed 23, then seed 24) and its things given by marker, as
 *   errandPickups places them;
 * - `errand/edges`: defs no chapter has, on farms from its start (their def and pickups): a crowded area (the first
 *   two free tiles side by side, six things, seeds 1 to 6: a round whose candidates all lie on taken tiles keeps its
 *   first), an errand's area beside a thing's own (the thing's wins), a thing with no count (skipped before its area,
 *   an empty one, is looked at); and the whole map, on the first stage with free ground on its last column and row
 *   (`stage`: every case says where it runs);
 * - `errand/sacks` (phase 13): tests/errand.test.ts's describe '7.9, the sacks in the burned quarter (ASHES_SACKS)':
 *   ch7.ts's ASHES_SACKS (`def`, as it is), where he stands on the burned quarter (`player`, its start), and what the
 *   describe measures there: each path's door (`door`: its tile's BFS distance from him) and length (the sum of its
 *   legs' hypot), each post's place (sceneOn's `marker(p.at)`) and its tile's distance.
 *
 * Every number through `d` (`_lib.ts`): a grid point's halves are written as bits.
 */
import { writeFileSync } from 'node:fs';
import { it, vi } from 'vitest';
import { d, fixture, type Fixture } from './_lib';
import type { ErrandDef } from '../../../src/content/campaign/chapters/errand';

/** The errands each build makes, in order (filled by the mock below; vi.mock factories may only reach hoisted values). */
const built = vi.hoisted(() => ({ errands: [] as unknown[] }));
vi.mock('../../../src/content/campaign/chapters/errand', async (original) => {
  const m = await original<typeof import('../../../src/content/campaign/chapters/errand')>();
  return {
    ...m,
    errand: (def: ErrandDef) => {
      built.errands.push(def);
      return m.errand(def);
    },
  };
});

/** A JSON-like value with every number through `d`, functions left out (the walk's hooks: 7.9's race). */
function enc(v: unknown): unknown {
  if (typeof v === 'number') return d(v);
  if (Array.isArray(v)) return v.map(enc);
  if (v && typeof v === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v)) if (typeof x !== 'function') out[k] = enc(x);
    return out;
  }
  return v;
}

it('dumps the errands', async () => {
  const { CHAPTERS } = await import('../../../src/content/campaign/chapters');
  const { errandPickups } = await import('../../../src/content/campaign/chapters/errand');
  const { STORY_MAPS } = await import('../../../src/content/maps/storyMaps');
  const { ERRAND_MAPS } = await import('../../../src/content/maps/errands');
  const { LIDO_PLACES } = await import('../../../src/content/maps/venicePlan');
  const { KIT_PIECES } = await import('../../../src/systems/campaign/kit');
  const { forageSeed, kitHideout } = await import('../../../src/systems/story/forage');
  const { parseAsciiMap } = await import('../../../src/systems/world/level');
  const { STORY } = await import('../../../src/config');
  const { GameMap } = await import('../../../src/systems/world/map');
  type MapKey = keyof typeof STORY_MAPS;
  type Pt = { x: number; y: number };

  /**
   * The stage each scene's errand runs on and the `at` its setStage gives (tests/forage.test.ts's ERRAND_STAGE, with
   * 8.4's, which hides no kit piece). A scene missing here, or one here with no errand, stops the dump.
   */
  const ERRAND_STAGE: Record<string, { stage: MapKey; at: 'S' | Pt }> = {
    '2.2': { stage: 'tourney', at: 'S' },
    '2.3': { stage: 'farms', at: 'S' },
    '3.2': { stage: 'lido', at: LIDO_PLACES.NICOLO },
    '3.4': { stage: 'lido', at: LIDO_PLACES.MARKET },
    '4.1': { stage: 'sailingQuays', at: 'S' },
    '4.3': { stage: 'deckToDeck', at: 'S' },
    '5.2': { stage: 'zarawalls', at: 'S' },
    '5.3': { stage: 'zarastreets', at: 'S' },
    '6.1': { stage: 'wintercamp', at: 'S' },
    '6.3': { stage: 'corfu', at: 'S' },
    '7.9': { stage: 'burnedQuarter', at: 'S' },
    '8.1': { stage: 'dreamScraps', at: 'S' },
    '8.4': { stage: 'longWayRound', at: 'S' },
  };

  /** tests/errand.test.ts's sceneOn: the stage's map, where he stands (`at`, else its start), the markers. */
  function sceneOn(key: MapKey, at?: Pt) {
    const def = STORY_MAPS[key];
    const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
    const map = new GameMap(level);
    const start = at ? { gx: at.x, gy: at.y } : { gx: level.start.i + 0.5, gy: level.start.j + 0.5 };
    const marker = (m: string | Pt): Pt => {
      if (typeof m !== 'string') return m;
      if (m === 'S') return { x: start.gx, y: start.gy };
      const p = level.markers[m];
      if (!p) throw new Error(`errand dump: marker ${m} missing on ${key}`);
      return { x: p.i + 0.5, y: p.j + 0.5 };
    };
    return { ctx: { world: { map }, player: start, marker } as unknown as Parameters<typeof errandPickups>[0], map, start, marker };
  }

  const pickupsOf = (list: ReturnType<typeof errandPickups>) => list.map((p) => enc(p));

  const calls: unknown[] = [];
  const seen = new Set<string>();
  for (const ch of CHAPTERS) {
    for (const sub of ch.subLevels) {
      if (sub.greenZone) continue;
      built.errands.length = 0;
      sub.script();
      const defs = [...built.errands] as ErrandDef[];
      if (!defs.length) continue;
      const where = ERRAND_STAGE[sub.id];
      if (!where) throw new Error(`errand dump: ${sub.id} builds an errand and has no stage in ERRAND_STAGE`);
      seen.add(sub.id);
      for (const [k, def] of defs.entries()) {
        const { ctx, map, start, marker } = sceneOn(where.stage, where.at === 'S' ? undefined : where.at);
        const pickups = errandPickups(ctx, def);
        let hideout: unknown = null;
        if (def.kit) {
          const piece = KIT_PIECES.findIndex((p) => p.id === def.kit);
          if (piece < 0) throw new Error(`errand dump: ${sub.id}: kit ${def.kit} is no piece`);
          const from = { i: Math.floor(start.gx), j: Math.floor(start.gy) };
          const things = pickups.map((q) => marker(q.at));
          const at = kitHideout(map, from, [{ x: start.gx, y: start.gy }, ...things], forageSeed(sub.id, where.stage) ^ (piece + 1));
          hideout = at ? { x: d(at.x), y: d(at.y) } : null;
        }
        calls.push({
          scene: sub.id,
          k,
          stage: where.stage,
          at: where.at === 'S' ? 'S' : { x: d(where.at.x), y: d(where.at.y) },
          player: { x: d(start.gx), y: d(start.gy) },
          // The def's own keys in its order, but the fight and the walk's options (hooks: 7.9's race).
          def: enc(Object.fromEntries(Object.entries(def).filter(([key]) => key !== 'fight' && key !== 'walk'))),
          pickups: pickupsOf(pickups),
          hideout,
        });
      }
    }
  }
  for (const id of Object.keys(ERRAND_STAGE)) if (!seen.has(id)) throw new Error(`errand dump: ${id} is in ERRAND_STAGE and builds no errand`);
  if (calls.length !== 13) throw new Error(`errand dump: ${calls.length} errand calls, 13 expected (the design note's count)`);

  const stages: unknown[] = [];
  for (const key of Object.keys(ERRAND_MAPS) as MapKey[]) {
    const { map, start } = sceneOn(key);
    const reach = map.bfs(Math.floor(start.gx), Math.floor(start.gy));
    let open = 0;
    let reached = 0;
    for (let j = 0; j < map.height; j++)
      for (let i = 0; i < map.width; i++) {
        if (!map.isWalkable(i, j)) continue;
        open++;
        if (reach[map.index(i, j)]! >= 0) reached++;
      }
    stages.push({ key, open, reached });
  }

  // tests/errand.test.ts's BREAD (its own def, no foes), its seed 24, and its things given by marker.
  const BREAD: ErrandDef = {
    objective: 'BRING BREAD',
    counter: 'FOOD',
    seed: 23,
    things: [
      { sprite: 'loaf', label: 'A LOAF', count: 30 },
      { sprite: 'waterskin', label: 'A WATER SKIN', count: 14, area: { x: 32, y: 1, w: 14, h: 54 } },
    ],
  };
  const bread = [
    { name: 'seed 23', pickups: pickupsOf(errandPickups(sceneOn('farms').ctx, BREAD)) },
    { name: 'seed 24', pickups: pickupsOf(errandPickups(sceneOn('farms').ctx, { ...BREAD, seed: 24 })) },
    {
      name: 'by marker',
      pickups: pickupsOf(errandPickups(sceneOn('farms').ctx, { ...BREAD, things: [{ sprite: 'loaf', label: 'A LOAF', at: ['1', { x: 10.5, y: 10.5 }] }] })),
    },
  ];

  // Edges no chapter reaches (the Godot test's mutation checks): a crowded area (two free tiles, six things: every
  // candidate on a tile already taken, so the round keeps its first candidate), an errand's own area beside a thing's
  // own (the thing's wins), a thing with no count (skipped before its area is looked at, even an empty one).
  const farms = sceneOn('farms');
  const free = (i: number, j: number) =>
    farms.map.inBounds(i, j) && farms.map.isWalkable(i, j) && !farms.map.propAt(i, j) &&
    Math.hypot(i + 0.5 - farms.start.gx, j + 0.5 - farms.start.gy) >= STORY.ERRAND.START_CLEAR;
  const reach = farms.map.bfs(Math.floor(farms.start.gx), Math.floor(farms.start.gy));
  let pair: { x: number; y: number; w: number; h: number } | null = null;
  for (let j = 0; j < farms.map.height && !pair; j++)
    for (let i = 0; i + 1 < farms.map.width && !pair; i++)
      if (free(i, j) && free(i + 1, j) && reach[farms.map.index(i, j)]! >= 0 && reach[farms.map.index(i + 1, j)]! >= 0) pair = { x: i, y: j, w: 2, h: 1 };
  if (!pair) throw new Error('errand dump: no two free tiles side by side on farms');
  const edgeDefs: Array<{ name: string; def: ErrandDef }> = [];
  for (let seed = 1; seed <= 6; seed++)
    edgeDefs.push({ name: `crowded ${seed}`, def: { objective: 'X', counter: 'X', seed, things: [{ sprite: 'loaf', label: 'A LOAF', count: 6, area: pair }] } });
  edgeDefs.push({
    name: 'own areas',
    def: {
      objective: 'X',
      counter: 'X',
      seed: 23,
      area: { x: 0, y: 0, w: 24, h: 24 },
      things: [
        { sprite: 'waterskin', label: 'A WATER SKIN', count: 3, area: { x: 32, y: 1, w: 14, h: 54 } },
        { sprite: 'loaf', label: 'A LOAF', count: 3 },
      ],
    },
  });
  edgeDefs.push({
    name: 'no count',
    def: { objective: 'X', counter: 'X', seed: 23, things: [{ sprite: 'loaf', label: 'A LOAF', count: 0, area: { x: 0, y: 0, w: 0, h: 0 } }, { sprite: 'loaf', label: 'A LOAF', count: 2 }] },
  });
  const edges: unknown[] = edgeDefs.map(({ name, def }) => ({ name, stage: 'farms', def: enc(def), pickups: pickupsOf(errandPickups(sceneOn('farms').ctx, def)) }));
  // The whole map's last column and last row count: the first stage (STORY_MAPS's order) with free ground there.
  let edgeStage: MapKey | null = null;
  for (const key of Object.keys(STORY_MAPS) as MapKey[]) {
    const { map, start } = sceneOn(key);
    const r = map.bfs(Math.floor(start.gx), Math.floor(start.gy));
    const ok = (i: number, j: number) =>
      map.isWalkable(i, j) && !map.propAt(i, j) && r[map.index(i, j)]! >= 0 && Math.hypot(i + 0.5 - start.gx, j + 0.5 - start.gy) >= STORY.ERRAND.START_CLEAR;
    let col = false;
    let row = false;
    for (let j = 0; j < map.height; j++) col ||= ok(map.width - 1, j);
    for (let i = 0; i < map.width; i++) row ||= ok(i, map.height - 1);
    if (col && row) {
      edgeStage = key;
      break;
    }
  }
  if (!edgeStage) throw new Error('errand dump: no stage with free ground on its last column and row');
  {
    const def: ErrandDef = { objective: 'X', counter: 'X', seed: 7, things: [{ sprite: 'loaf', label: 'A LOAF', count: 12 }] };
    edges.push({ name: 'the whole map', stage: edgeStage, def: enc(def), pickups: pickupsOf(errandPickups(sceneOn(edgeStage).ctx, def)) });
  }

  // tests/errand.test.ts's describe '7.9, the sacks in the burned quarter (ASHES_SACKS)': ASHES_SACKS, and what the
  // describe measures of it on the burned quarter (sceneOn: its start, its markers).
  const { ASHES_SACKS } = await import('../../../src/content/campaign/chapters/ch7');
  const bq = sceneOn('burnedQuarter');
  const bqReach = bq.map.bfs(Math.floor(bq.start.gx), Math.floor(bq.start.gy));
  const sacks = {
    def: enc(ASHES_SACKS),
    player: { x: d(bq.start.gx), y: d(bq.start.gy) },
    paths: ASHES_SACKS.paths.map((path) => {
      const a = path[0]!;
      let len = 0;
      for (let n = 1; n < path.length; n++) len += Math.hypot(path[n]!.x - path[n - 1]!.x, path[n]!.y - path[n - 1]!.y);
      return { door: bqReach[bq.map.index(Math.floor(a.x), Math.floor(a.y))]!, length: d(len) };
    }),
    posts: ASHES_SACKS.posts.map((p) => {
      const at = bq.marker(p.at);
      return { x: d(at.x), y: d(at.y), reach: bqReach[bq.map.index(Math.floor(at.x), Math.floor(at.y))]! };
    }),
  };

  const source = 'src/content/campaign/chapters/errand.ts';
  const fixtures: Fixture[] = [
    fixture('errand', 'calls', source, calls),
    fixture('errand', 'stages', 'src/content/maps/errands/index.ts', stages),
    fixture('errand', 'bread', source, bread),
    fixture('errand', 'edges', source, edges),
    fixture('errand', 'sacks', 'src/content/campaign/chapters/ch7.ts', sacks),
  ];
  const out = process.env.SV_DUMP_OUT;
  if (!out) throw new Error('errand dump: SV_DUMP_OUT names no file (run it with npm run godot:dump)');
  writeFileSync(out, JSON.stringify({ fixtures, log: [`errand: ${calls.length} errand calls, ${stages.length} errand stages`] }));
});
