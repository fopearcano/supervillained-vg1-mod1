/**
 * The story forage rules' fixtures (godot/src/systems/story/forage.gd, class ForageRules;
 * godot/tests/unit/test_forage.gd), computed in the harness's Chromium with src/systems/story/forage.ts over the real
 * stages (STORY_MAPS, parsed as story/engine/stage.ts parses them: `parseAsciiMap(rows, { base, requireExit: false })`).
 * Only + - * /, the comparisons, Math.floor/ceil/round/max/min, Math.imul and `>>> 0` (exact in Godot: JsMath),
 * Math.hypot (V8's rule, JsMath.hypot its exact port) and mulberry32 (Rng, bit-exact) make the results: every one is
 * compared exactly.
 *
 * - `seeds`: forageSeed over every sub-level id (CHAPTERS, 1.0 included) x every stage key (Object.keys(STORY_MAPS)):
 *   { scenes, stages, seeds: one row of seeds per scene, in the stages' order }, and `odd`: [scene, stage, seed] rows
 *   for texts the game never hashes: empty ones, a '|' inside (two pairs that hash alike), non-ASCII letters,
 *   characters past U+FFFF (for..of walks code points and charCodeAt(0) reads the lead surrogate alone: 'A😀' and
 *   'A😁' hash alike), control characters, a long text.
 * - `counts`: { upTo: treatCount(0), treatCount(1) ... treatCount(UP_TO), edges: [[tiles, treatCount(tiles)]] }: the
 *   edges are the tiles where tiles * DENSITY meets n + 0.5 (n = 0 .. MAX + 2), each with its three doubles below and
 *   above, then -0, tiny negatives (Math.round to -0, Math.max(0, -0) is +0), negatives that round to -1, NaN, the
 *   infinities, fractions, the TS test's values and huge ones.
 * - `stages`: one case per stage (STORY_MAPS's order): { key, width, height, froms: [[i, j]] (the start, FROMS random
 *   reachable tiles, and a blocked tile beside reachable ground when the stage has one), reach: reachableTiles from
 *   each, cover: coverAt over every tile of the map and the ring round it, as text (one digit per tile, rows from
 *   j = -1 to height, i = -1 to width), avoids: [[[x, y]...]] (the avoid lists, see below), kits: [[from (index),
 *   seed, avoid (index), result: null or [x, y]]], treats: [[[x, y]...]] (the treat lists), raids: [[at x, at y,
 *   treats (index), near: null (the TS default: `at`) or [x, y], tries: null (the default, 12) or a number, result]] }.
 *   The avoid lists: 0 none; 1 where he stands (the from tile's centre, as Forage.hideKit's `here`); 2 that and
 *   THINGS random points on reachable ground (an errand's things, not on tile centres); 3 that and FAR_N tile centres
 *   among the farthest of the ground (the hideout's own candidates: the farthest share's edge moves); 4 that and two
 *   points exactly CLEAR from the hideout list 1 gives (the strict `<` keeps that tile); 5 on stages of at most
 *   SMALL tiles, a point every second tile centre (every tile within CLEAR: no hideout, null). The kits from each
 *   from: (0, seed A), (1, seed B), (2, seed C), (3, seed D), (4, seed A), (5, seed A) where list 5 exists; the
 *   blocked from only (0, A) and (1, B). Seeds: A = forageSeed(a scene, key) ^ (from index + 1) (an int32, negative
 *   at times, as Forage.hideKit's), B = 7, C = 0 (Rng's 0x9e3779b9), D drawn in [0, 2^32 + 5) (2^32 and above wrap).
 *   The treat lists: 0 none; 1 TREATS random points on reachable ground; 2 ties round a tile centre c (offsets
 *   (+-1, +-2), (+-2, +-1), (+-3, 0), (0, +-3), one twice: equal distances, kept in their order); 3 the twelve
 *   points at distance 5 from c ((+-3, +-4), (+-4, +-3), (+-5, 0), (0, +-5)); 4 the forty points of five rings round
 *   c (r^2 = 5, 9, 10, 13, 25), shuffled (ties past a short list's insertion sort). The raids: list 0 from the start;
 *   list 1 from the start (near omitted, and near a random point), from random points with near a random point and
 *   tries 1, 3, 0, -1, 2.5, 40 and null; list 2 from c and from points round it, near c, tries null, 1, 2, 5; list 3
 *   from c and from the start, near c, tries null, 1, 3, 13; list 4 (40 points on five rings round c, shuffled) from
 *   c and from points round it, near c, tries null and 3; and from the blocked tile when there is one.
 * - `small`: hand-made maps (SMALL_MAPS below), in the stages' shape.
 */
import { STORY } from '../../../src/config';
import { CHAPTERS } from '../../../src/content/campaign/chapters';
import { STORY_MAPS, type StoryMap } from '../../../src/content/maps/storyMaps';
import { coverAt, forageSeed, kitHideout, raiderTarget, reachableTiles, treatCount } from '../../../src/systems/story/forage';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'forage_rules';
const SOURCE = 'src/systems/story/forage.ts';
const UP_TO = 5000;
const FROMS = 2;
const THINGS = 6;
const FAR_N = 10;
const SMALL = 600;
const TREATS = 40;

type P = { x: number; y: number };
type T = { i: number; j: number };
const pt = (p: P) => [d(p.x), d(p.y)];
const res = (p: P | null) => (p === null ? null : pt(p));

const view = new DataView(new ArrayBuffer(8));
/** The double `k` steps of one ulp from x (x finite, not crossing zero). */
function ulpStep(x: number, k: number): number {
  if (k === 0) return x;
  view.setFloat64(0, x);
  const b = view.getBigUint64(0);
  view.setBigUint64(0, x >= 0 ? b + BigInt(k) : b - BigInt(k));
  return view.getFloat64(0);
}

function seeds(): unknown {
  const scenes = CHAPTERS.flatMap((ch) => ch.subLevels.map((s) => s.id));
  const stages = Object.keys(STORY_MAPS);
  const odd: Array<[string, string]> = [
    ['', ''],
    ['', 'farms'],
    ['2.3', ''],
    ['|', '|'],
    ['a|b', 'c'],
    ['a', 'b|c'],
    ['é', 'ñandú'],
    ['ÀÉÎÕÜ', 'ÿĀ'],
    ['Ω', '中文'],
    ['\uffff', '\ue000'],
    ['A😀', 'x'],
    ['A😁', 'x'],
    ['𝄞', '😀😁'],
    ['7.9', 'city😀'],
    ['\t', '\n'],
    ['\u0001', '\u001f'],
    ['\u2028', '\u2029'],
    [' ', ' '],
    ['7.9'.repeat(40), 'burnedQuarter'.repeat(9)],
  ];
  return {
    scenes,
    stages,
    seeds: scenes.map((s) => stages.map((k) => d(forageSeed(s, k)))),
    odd: odd.map(([a, b]) => [a, b, d(forageSeed(a, b))]),
  };
}

function counts(): unknown {
  const upTo: unknown[] = [];
  for (let n = 0; n <= UP_TO; n++) upTo.push(d(treatCount(n)));
  const xs: number[] = [];
  const D = STORY.FORAGE.DENSITY;
  for (let n = 0; n <= STORY.FORAGE.MAX + 2; n++) {
    const t = (n + 0.5) / D;
    for (let k = -3; k <= 3; k++) xs.push(ulpStep(t, k));
  }
  xs.push(-0, -1e-300, -1e-9, -0.5 / D, ulpStep(-0.5 / D, 1), ulpStep(-0.5 / D, -1), -11, -1000, NaN, Infinity, -Infinity);
  xs.push(0.25, 1000.5, 3379, 1000, 1e6, 1e300, Number.MAX_VALUE, 2 ** 53, 2 ** 31, 2 ** 32 + 0.5);
  return { upTo, edges: xs.map((x) => [d(x), d(treatCount(x))]) };
}

function storyMap(def: StoryMap): GameMap {
  return new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
}

function stage(key: string, k: number, scenes: readonly string[]): unknown {
  const map = storyMap(STORY_MAPS[key as keyof typeof STORY_MAPS]);
  const next = inputs(9100 + k);
  const start = map.startTile;
  const reach0 = map.bfs(start.i, start.j);
  const reachable: T[] = [];
  for (let j = 0; j < map.height; j++) for (let i = 0; i < map.width; i++) if (reach0[map.index(i, j)]! >= 0) reachable.push({ i, j });
  const pick = () => reachable[Math.floor(next() * reachable.length)]!;
  const pickPoint = (): P => {
    const t = pick();
    return { x: t.i + next(), y: t.j + next() };
  };
  // The froms: the start, random reachable tiles, a blocked tile beside reachable ground.
  const froms: T[] = [{ i: start.i, j: start.j }];
  for (let n = 0; n < FROMS; n++) froms.push(pick());
  let blocked: T | null = null;
  for (let tries = 0; tries < 400 && !blocked; tries++) {
    const t = pick();
    for (const [di, dj] of [[1, 0], [-1, 0], [0, 1], [0, -1]] as const) {
      const a = t.i + di;
      const b = t.j + dj;
      if (map.inBounds(a, b) && !map.isWalkable(a, b)) {
        blocked = { i: a, j: b };
        break;
      }
    }
  }
  const walkFroms = froms.length;
  if (blocked) froms.push(blocked);
  const reach = froms.map((f) => d(reachableTiles(map, f.i, f.j)));
  // Cover over the map and the ring round it.
  let cover = '';
  for (let j = -1; j <= map.height; j++) for (let i = -1; i <= map.width; i++) cover += String(coverAt(map, i, j));
  // The kits.
  const avoids: P[][] = [];
  const kits: unknown[] = [];
  const addAvoid = (list: P[]) => {
    avoids.push(list);
    return avoids.length - 1;
  };
  const scene = scenes[k % scenes.length]!;
  froms.forEach((from, f) => {
    const here = { x: from.i + 0.5, y: from.j + 0.5 };
    const seedA = forageSeed(scene, key) ^ (f + 1);
    const seedD = Math.floor(next() * (2 ** 32 + 5));
    const kit = (list: P[], seed: number) => {
      const a = addAvoid(list);
      const at = kitHideout(map, from, list, seed);
      kits.push([f, d(seed), a, res(at)]);
      return at;
    };
    kit([], seedA);
    const first = kit([here], 7);
    if (f >= walkFroms) return;
    const things = [here];
    for (let n = 0; n < THINGS; n++) things.push(pickPoint());
    kit(things, 0);
    // The farthest of the ground from this tile: FAR_N of its candidates avoided.
    const r = map.bfs(from.i, from.j);
    const far: Array<T & { d: number }> = [];
    for (let j = 0; j < map.height; j++) for (let i = 0; i < map.width; i++) if (r[map.index(i, j)]! >= 0) far.push({ i, j, d: r[map.index(i, j)]! });
    far.sort((a, b) => b.d - a.d);
    const top = far.slice(0, Math.max(1, Math.ceil(far.length * 0.2)));
    const farList = [here];
    for (let n = 0; n < FAR_N && top.length; n++) {
      const t = top[Math.floor(next() * top.length)]!;
      farList.push({ x: t.i + 0.5, y: t.j + 0.5 });
    }
    kit(farList, seedD);
    if (first) kit([here, { x: first.x + STORY.KIT.CLEAR, y: first.y }, { x: first.x, y: first.y - STORY.KIT.CLEAR }], seedA);
    if (map.width * map.height <= SMALL) {
      const grid: P[] = [];
      for (let j = 0; j < map.height; j += 2) for (let i = 0; i < map.width; i += 2) grid.push({ x: i + 0.5, y: j + 0.5 });
      kit(grid, seedA);
    }
  });
  // The treats.
  const c0 = pick();
  const c = { x: c0.i + 0.5, y: c0.j + 0.5 };
  const off = (list: ReadonlyArray<readonly [number, number]>) => list.map(([a, b]) => ({ x: c.x + a, y: c.y + b }));
  const random: P[] = [];
  for (let n = 0; n < TREATS; n++) random.push(pickPoint());
  const ties = off([[1, 2], [-1, 2], [1, -2], [-1, -2], [2, 1], [-2, 1], [2, -1], [-2, -1], [3, 0], [0, 3], [-3, 0], [0, -3], [2, 1]]);
  const ring = off([[3, 4], [-3, 4], [3, -4], [-3, -4], [4, 3], [-4, 3], [4, -3], [-4, -3], [5, 0], [0, 5], [-5, 0], [0, -5]]);
  // Five rings round c (r^2 = 5, 9, 10, 13, 25), shuffled: 40 treats, many at one distance (past a short list's
  // insertion sort: an unstable sort would reorder the ties).
  const rings: Array<readonly [number, number]> = [];
  for (let a = -5; a <= 5; a++) for (let b = -5; b <= 5; b++) if ([5, 9, 10, 13, 25].includes(a * a + b * b)) rings.push([a, b]);
  for (let n = rings.length - 1; n > 0; n--) {
    const m = Math.floor(next() * (n + 1));
    [rings[n], rings[m]] = [rings[m]!, rings[n]!];
  }
  const treats: P[][] = [[], random, ties, ring, off(rings)];
  const raids: unknown[] = [];
  const raid = (at: P, list: number, near: P | null, tries: number | null) => {
    const k = raiderTarget(map, at, treats[list]!, near ?? undefined, tries ?? undefined);
    raids.push([d(at.x), d(at.y), list, near === null ? null : pt(near), tries === null ? null : d(tries), k]);
  };
  const s = { x: start.i + 0.5, y: start.j + 0.5 };
  raid(s, 0, null, null);
  raid(s, 1, null, null);
  raid(s, 1, pickPoint(), null);
  for (const tries of [1, 3, 0, -1, 2.5, 40, null]) raid(pickPoint(), 1, pickPoint(), tries);
  for (const tries of [null, 1, 2, 5]) raid(c, 2, c, tries);
  for (let n = 0; n < 4; n++) raid({ x: c.x - 2.5 + next() * 5, y: c.y - 2.5 + next() * 5 }, 2, c, null);
  for (const tries of [null, 1, 3, 13]) raid(c, 3, c, tries);
  raid(s, 3, c, null);
  raid(pickPoint(), 3, null, null);
  for (const tries of [null, 3]) raid(c, 4, c, tries);
  for (let n = 0; n < 3; n++) raid({ x: c.x - 2.5 + next() * 5, y: c.y - 2.5 + next() * 5 }, 4, c, null);
  if (blocked) {
    raid({ x: blocked.i + 0.5, y: blocked.j + 0.5 }, 1, null, null);
    raid({ x: blocked.i + 0.5, y: blocked.j + 0.5 }, 2, c, null);
  }
  return {
    key,
    width: map.width,
    height: map.height,
    froms: froms.map((f) => [f.i, f.j]),
    reach,
    cover,
    avoids: avoids.map((l) => l.map(pt)),
    kits,
    treats: treats.map((l) => l.map(pt)),
    raids,
  };
}

/**
 * Small maps made for the boundaries the stages never meet, each { name, rows, base, width, height, froms, reach,
 * cover, avoids, kits, treats, raids } as a stage's (rows and base instead of a key; parsed with requireExit false):
 * `water` (the farthest ground is water: walkable, never a hideout), `cover` and `bully` (the TS test's maps), `room`
 * (an open room: many tiles at one distance, the farthest share's edge among them), `open` (no border: the map's edge
 * is cover), `rooms` (two rooms and a wall: the 12 treats nearest Zampano are behind it, the 13th is not: tries 12 and
 * 13, the infinities, NaN, fractions and negatives either side; and from inside the right room, where the nearest are
 * clear, negative fractions: `slice` cuts them toward zero, a floor would keep one more).
 */
const SMALL_MAPS: ReadonlyArray<{ name: string; rows: string[]; base: string }> = [
  { name: 'water', rows: ['#########', '#S.....W#', '#......W#', '#########'], base: '.' },
  { name: 'cover', rows: ['#########', '#S......#', '#.......#', '#.......#', '#########'], base: '.' },
  { name: 'bully', rows: ['###########', '#S........#', '#....#....#', '#....#....#', '###########'], base: '.' },
  { name: 'room', rows: ['######################', ...Array.from({ length: 18 }, (_, j) => (j === 9 ? '#.........S..........#' : '#....................#')), '######################'], base: '.' },
  { name: 'open', rows: ['S.......', '...T....', '........', '.....B..', '........'], base: '.' },
  { name: 'rooms', rows: ['###########', '#S...#....#', '#....#....#', '#....#....#', '#.........#', '###########'], base: '.' },
];

function small(): unknown[] {
  return SMALL_MAPS.map(({ name, rows, base }) => {
    const map = new GameMap(parseAsciiMap(rows, { base, requireExit: false }));
    const start = map.startTile;
    const here = { x: start.i + 0.5, y: start.j + 0.5 };
    const froms: T[] = [{ i: start.i, j: start.j }];
    if (name === 'room') froms.push({ i: 1, j: 1 }, { i: 20, j: 18 });
    let cover = '';
    for (let j = -1; j <= map.height; j++) for (let i = -1; i <= map.width; i++) cover += String(coverAt(map, i, j));
    const avoids: P[][] = [[], [here]];
    if (name === 'cover') avoids.push([{ x: 7.5, y: 3.5 }, { x: 7.5, y: 2.5 }, { x: 6.5, y: 3.5 }, { x: 7.5, y: 1.5 }, { x: 5.5, y: 3.5 }]);
    if (name === 'room') avoids.push([here, { x: 20.5, y: 1.5 }, { x: 1.5, y: 18.5 }, { x: 1.5 + STORY.KIT.CLEAR, y: 1.5 }]);
    const kits: unknown[] = [];
    froms.forEach((from, f) => {
      avoids.forEach((list, a) => {
        for (const seed of [0, 1, 2, 3, 7, 42, -5, 2 ** 32 + 3, forageSeed(name, 'small')]) {
          kits.push([f, d(seed), a, res(kitHideout(map, from, list, seed))]);
        }
      });
    });
    const treats: P[][] = [];
    const raids: unknown[] = [];
    const raid = (at: P, list: number, near: P | null, tries: number | null) => {
      const k = raiderTarget(map, at, treats[list]!, near ?? undefined, tries ?? undefined);
      raids.push([d(at.x), d(at.y), list, near === null ? null : pt(near), tries === null ? null : d(tries), k]);
    };
    if (name === 'bully') {
      treats.push([{ x: 6.5, y: 3.0 }, { x: 1.5, y: 3.5 }], [{ x: 1.5, y: 3.5 }, { x: 8.5, y: 1.5 }], [{ x: 1.5, y: 3.5 }, { x: 8.5, y: 3.5 }]);
      raid({ x: 3.5, y: 2.5 }, 0, null, null);
      raid({ x: 2.5, y: 1.5 }, 1, null, null);
      raid({ x: 2.5, y: 1.5 }, 1, { x: 9.5, y: 1.5 }, null);
      raid({ x: 2.5, y: 1.5 }, 2, { x: 9.5, y: 1.5 }, null);
      raid({ x: 2.5, y: 1.5 }, 2, { x: 9.5, y: 1.5 }, 1);
    }
    if (name === 'rooms') {
      // The right room's twelve tiles (behind the wall from the left room), then one in the left room.
      const right: P[] = [];
      for (let j = 1; j <= 3; j++) for (let i = 6; i <= 9; i++) right.push({ x: i + 0.5, y: j + 0.5 });
      treats.push([...right, { x: 1.5, y: 3.5 }], [{ x: 1.5, y: 3.5 }, ...right]);
      const at = { x: 2.5, y: 1.5 };
      const zampano = { x: 8.5, y: 2.5 };
      for (const list of [0, 1]) {
        for (const tries of [null, 12, 13, 12.9, 13.1, 14, 0, -1, -12, -13, -14, Infinity, -Infinity, NaN, 1e300, -0.5]) raid(at, list, zampano, tries);
        raid(at, list, null, null);
        raid({ x: 7.5, y: 2.5 }, list, zampano, null);
        // From inside the right room (its nearest treats are clear): a negative fraction is cut toward zero, not
        // floored (-0.5 keeps none, -12.5 the first one), a positive one too (0.5 keeps none).
        for (const tries of [-0.5, -11.5, -12.5, 0.5]) raid({ x: 7.5, y: 2.5 }, list, zampano, tries);
      }
    }
    return {
      name,
      rows,
      base,
      width: map.width,
      height: map.height,
      froms: froms.map((f) => [f.i, f.j]),
      reach: froms.map((f) => d(reachableTiles(map, f.i, f.j))),
      cover,
      avoids: avoids.map((l) => l.map(pt)),
      kits,
      treats: treats.map((l) => l.map(pt)),
      raids,
    };
  });
}

export function dump(): Fixture[] {
  const scenes = CHAPTERS.flatMap((ch) => ch.subLevels.map((s) => s.id));
  return [
    fixture(AREA, 'seeds', SOURCE, seeds()),
    fixture(AREA, 'counts', SOURCE, counts()),
    fixture(AREA, 'stages', SOURCE, Object.keys(STORY_MAPS).map((key, k) => stage(key, k, scenes))),
    fixture(AREA, 'small', SOURCE, small()),
  ];
}
