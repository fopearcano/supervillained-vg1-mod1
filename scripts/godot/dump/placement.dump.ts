/**
 * The Green Zone's placement and scoring fixtures (godot/src/systems/green_zone/placement.gd, scoring.gd;
 * godot/tests/unit/test_systems.gd, test_balance.gd), computed in the harness's Chromium with
 * src/systems/greenZone/placement.ts and scoring.ts. Placement goes through Math.cos, sin, tan and asin (the platform's
 * maths in Godot, within an ulp or two of V8's): its doubles are compared with check_near, and a discrete result that
 * flips on one (a tile, a turn kept) is listed in the test. A point is [x, y], a group [shape, [point, ...]].
 * - `before`: tests/fixtures/greenZoneTreats.json (the groups as laid before TREAT.MIN_SCREEN_GAP, at 081d71e: the TS
 *   test's golden file), parsed as the TS test parses it (JSON.parse) and written with every double as its bits.
 * - `level1`: `treatGroups(map, LEVEL_1.spawns.treats, LEVEL_1.seed)` on `new GameMap(loadLevel(LEVEL_1))` (the groups)
 *   and `placeTreats` of the same (the treats, flat).
 * - `seeds`: the groups of `treatGroups` for the seeds 1 to 40 (the TS test's screen-gap sweep) and LEVEL_1.seed + 1:
 *   [seed, groups].
 * - `routes`: `treatGroups` on LEVEL_1's map laid from elsewhere (a `TreatRoute`, as story/walk/forage.ts lays a
 *   stage): [name, from i, from j, ends, clear (null: left out), clearRadius (null: left out), count, seed, groups].
 * - `shapes`: `groupShape(shape, n, angle, mirror)` for every shape of TREAT.GROUPS and 'lone', n = 1 to 13, ANGLES,
 *   mirror off and on: [shape, n, angle, mirror, points].
 * - `turns`: `groupTurns(shape, k0)` for every shape and K0S: [shape, k0, [[k, mirror], ...]]; `clear`:
 *   `clearTurns(shape, n, k0)` for every shape, n = 1 to 13, k0 = 0 to 7: [shape, n, k0, [[k, mirror], ...]].
 * - `spots`: `randomSpotNear(map, x, y, minD, maxD, new Rng(seed), accept)` on LEVEL_1's map, SPOTS calls whose inputs
 *   are drawn by `inputs(SPOTS_SEED)` and stored: [seed, x, y, minD, maxD, accept, result ([x, y] or null), the Rng's
 *   next() after the call (how many draws it made)]. `accept` names the callback, written alike in the Godot test:
 *   'none' (the default), 'mod3' ((i + j) % 3 !== 0), 'ahead' (map.progressAt(i + 0.5, j + 0.5) >= 0.3), 'never'.
 * - `scoring`: starsFromHealth, finalHealth, timeBonus, starBonus, formatTime, formatScore over tables (fractions,
 *   negatives, -0, NaN, the infinities, big numbers below 1e21: JsNumber.to_str writes no exponent form) and newStats.
 */
import treatsJson from '../../../tests/fixtures/greenZoneTreats.json?raw';
import { TREAT } from '../../../src/config';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { Rng } from '../../../src/core/util/rng';
import {
  clearTurns,
  groupShape,
  groupTurns,
  placeTreats,
  randomSpotNear,
  treatGroups,
  type TreatGroup,
  type TreatRoute,
  type TreatShape,
} from '../../../src/systems/greenZone/placement';
import { finalHealth, formatScore, formatTime, newStats, starBonus, starsFromHealth, timeBonus } from '../../../src/systems/greenZone/scoring';
import { loadLevel } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { d, enc, fixture, inputs, type Fixture } from './_lib';

const AREA = 'placement';
const SRC = 'src/systems/greenZone/placement.ts';
const SCORING_SRC = 'src/systems/greenZone/scoring.ts';
const SHAPES: TreatShape[] = [...TREAT.GROUPS.map((g) => g.shape), 'lone'];
const SIZES = Array.from({ length: 13 }, (_, k) => k + 1);
/** The eight turns as the code makes them, then three angles off the turns. */
const ANGLES = [...Array.from({ length: 8 }, (_, k) => (k * Math.PI) / 4), 1.1, -0.7, 2.9];
const K0S = [0, 1, 2, 3, 4, 5, 6, 7, 2.5, -3, 9, 15.25];
const SPOTS = 400;
const SPOTS_SEED = 9105;
const ACCEPTS = ['none', 'mod3', 'ahead', 'never'] as const;

const pt = (p: { x: number; y: number }) => [d(p.x), d(p.y)];
const groupsOf = (gs: TreatGroup[]) => gs.map((g) => [g.shape, g.points.map(pt)]);

function placementFixtures(): Fixture[] {
  const map = new GameMap(loadLevel(LEVEL_1));
  const settings = LEVEL_1.spawns.treats;
  const before = JSON.parse(treatsJson) as TreatGroup[];
  const out: Fixture[] = [fixture(AREA, 'before', 'tests/fixtures/greenZoneTreats.json', groupsOf(before))];

  out.push(
    fixture(AREA, 'level1', SRC, {
      seed: LEVEL_1.seed,
      count: settings.count,
      groups: groupsOf(treatGroups(map, settings, LEVEL_1.seed)),
      treats: placeTreats(map, settings, LEVEL_1.seed).map(pt),
    }),
  );

  const seeds = [...Array.from({ length: 40 }, (_, k) => k + 1), LEVEL_1.seed + 1];
  out.push(fixture(AREA, 'seeds', SRC, seeds.map((seed) => [seed, groupsOf(treatGroups(map, settings, seed))])));

  // Laid from elsewhere: the middle of the park (the first walkable tile from (47, 47) on along its row), the exit, and
  // a park so small that every treat goes alone.
  let mi = 47;
  while (!map.isWalkable(mi, 47)) mi++;
  const routes: Array<{ name: string; route: TreatRoute; count: number; seed: number }> = [
    {
      name: 'middle',
      route: {
        from: { i: mi, j: 47 },
        ends: [{ x: mi + 0.5, y: 47.5 }, { x: 30.25, y: 60.75 }],
        clear: [{ x: 52.5, y: 44.5 }, { x: 40.1, y: 50.9 }, { x: 60.5, y: 30.5 }],
        clearRadius: 3,
      },
      count: 60,
      seed: 777,
    },
    { name: 'exit', route: { from: map.exitTile, ends: [map.exit] }, count: 24, seed: 5 },
    { name: 'clear_no_radius', route: { from: map.startTile, ends: [map.start], clear: [{ x: 80.5, y: 80.5 }] }, count: 30, seed: 31 },
    { name: 'all_lone', route: { from: map.startTile, ends: [map.start, map.exit] }, count: 4, seed: 12 },
    { name: 'none', route: { from: map.startTile, ends: [map.start] }, count: 0, seed: 3 },
  ];
  out.push(
    fixture(
      AREA,
      'routes',
      SRC,
      routes.map(({ name, route, count, seed }) => [
        name,
        route.from.i,
        route.from.j,
        route.ends.map(pt),
        route.clear ? route.clear.map(pt) : null,
        route.clearRadius ?? null,
        count,
        seed,
        groupsOf(treatGroups(map, { count }, seed, route)),
      ]),
    ),
  );

  const shapes: unknown[] = [];
  for (const shape of SHAPES) {
    for (const n of SIZES) {
      for (const angle of ANGLES) {
        for (const mirror of [false, true]) shapes.push([shape, n, d(angle), mirror, groupShape(shape, n, angle, mirror).map(pt)]);
      }
    }
  }
  out.push(fixture(AREA, 'shapes', SRC, shapes));

  const turns: unknown[] = [];
  for (const shape of SHAPES) for (const k0 of K0S) turns.push([shape, d(k0), groupTurns(shape, k0).map((t) => [t.k, t.mirror])]);
  const clear: unknown[] = [];
  for (const shape of SHAPES) {
    for (const n of SIZES) for (let k0 = 0; k0 < 8; k0++) clear.push([shape, n, k0, clearTurns(shape, n, k0).map((t) => [t.k, t.mirror])]);
  }
  out.push(fixture(AREA, 'turns', SRC, { turns, clear }));

  const accepts: Record<(typeof ACCEPTS)[number], ((i: number, j: number) => boolean) | undefined> = {
    none: undefined,
    mod3: (i, j) => (i + j) % 3 !== 0,
    ahead: (i, j) => map.progressAt(i + 0.5, j + 0.5) >= 0.3,
    never: () => false,
  };
  const draw = inputs(SPOTS_SEED);
  const spots: unknown[] = [];
  for (let k = 0; k < SPOTS; k++) {
    const seed = Math.floor(draw() * 1e6);
    const x = -2 + draw() * (map.width + 4);
    const y = -2 + draw() * (map.height + 4);
    const minD = draw() < 0.2 ? 0 : draw() * 6;
    const maxD = minD + draw() * 6;
    const accept = ACCEPTS[Math.floor(draw() * ACCEPTS.length)]!;
    const rng = new Rng(seed);
    const fn = accepts[accept];
    const s = fn ? randomSpotNear(map, x, y, minD, maxD, rng, fn) : randomSpotNear(map, x, y, minD, maxD, rng);
    spots.push([seed, d(x), d(y), d(minD), d(maxD), accept, s ? pt(s) : null, d(rng.next())]);
  }
  out.push(fixture(AREA, 'spots', SRC, spots));
  return out;
}

function scoringFixture(): Fixture {
  const healths = [-1, 0, 0.2, 0.5, 0.79, 0.8, 0.8000001, 0.85, 0.8975, 0.9, 0.95, 0.99, 0.995, 0.999, 1, 1.5, NaN, -0, Infinity, -Infinity];
  // The TS test's sweep: h from 0.7 by 0.01 (summed, as its loop sums) while h <= 1.
  for (let h = 0.7; h <= 1; h += 0.01) healths.push(h);
  const r = inputs(4211);
  for (let k = 0; k < 200; k++) healths.push(0.6 + r() * 0.5);
  const finals: number[][] = [
    [0.95, 3, 3],
    [0.95, 5, 3],
    [0.95, 1, 3],
    [0.5, 0, 100],
    [1, 0, 1],
    [0.012, 0, 1],
    [0, 0, 0],
    [0.3, 2.5, 4],
    [NaN, 1, 2],
    [0.9, NaN, 2],
    [-0, 0, 0],
  ];
  for (let k = 0; k < 60; k++) finals.push([r(), Math.floor(r() * 12), Math.floor(r() * 12)]);
  const times: number[][] = [
    [100, 150],
    [200, 150],
    [150, 150],
    [149.5, 150],
    [150.5, 150],
    [0, 240],
    [239.999, 240],
    [-10, 240],
    [NaN, 240],
    [Infinity, 240],
    [-Infinity, 240],
  ];
  for (let k = 0; k < 60; k++) times.push([r() * 300, 240]);
  const stars = [0, 0.5, 1, 2.5, 3.5, 5, 0.001, -0.001, 0.0009, 2.499, NaN, -0, 1e10];
  for (let k = 0; k < 40; k++) stars.push(r() * 5);
  const secs = [0, 34, 87.9, 59.999, 60, 3599, 3600, 6000, 359999, 1e6, -5, -0, NaN, Infinity, -Infinity, 1e20, 2 ** 53, 0.5, 9.99, 599.5];
  for (let k = 0; k < 40; k++) secs.push(r() * 7200);
  const scores = [0, 42, 5134, 99999, 12345678, -3, 0.9, 41.7, -0, NaN, Infinity, -Infinity, 1e20, 2 ** 53 + 2, 9999.999, 7];
  for (let k = 0; k < 40; k++) scores.push(r() * 20000 - 1000);
  return fixture(AREA, 'scoring', SCORING_SRC, {
    stars: healths.map((h) => [d(h), d(starsFromHealth(h))]),
    final: finals.map(([h, pees, poops]) => [d(h!), d(pees!), d(poops!), d(finalHealth(h!, pees!, poops!))]),
    time_bonus: times.map(([t, par]) => [d(t!), d(par!), d(timeBonus(t!, par!))]),
    star_bonus: stars.map((s) => [d(s), d(starBonus(s))]),
    format_time: secs.map((s) => [d(s), formatTime(s)]),
    format_score: scores.map((s) => [d(s), formatScore(s)]),
    new_stats: [2, 3.5, 0].map((lives) => [d(lives), enc(newStats(lives))]),
  });
}

export function dump(): Fixture[] {
  return [...placementFixtures(), scoringFixture()];
}
