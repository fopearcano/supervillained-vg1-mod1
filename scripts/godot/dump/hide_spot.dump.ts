/**
 * hideSpot's and tipQueue's fixtures (godot/src/systems/green_zone/hide_spot.gd, tip_queue.gd;
 * godot/tests/unit/test_hide_spot.gd, test_tip_queue.gd), computed in the harness's Chromium with
 * src/systems/greenZone/hideSpot.ts and src/systems/greenZone/tipQueue.ts. Only + - * /, the comparisons, Math.floor,
 * Math.ceil and Math.hypot (V8's rule, JsMath.hypot its exact port) make them: every result is compared exactly.
 * - `spots`: nearestHideSpot over LEVEL_1's map (`loadLevel`) at the points below, each with every max distance of
 *   DISTS in order: one row per call, [x, y, maxDist, result (null or [x, y])]. The points, in order: the start and
 *   the exit; the spots of tests/hideSpot.test.ts (every tenth walkable tile, (i + 0.3, j + 0.7)); RANDOM points
 *   anywhere on the map and 1.5 tiles round it; NEAR points within 3 tiles of a hiding tile (one picked at random from
 *   the hiding tiles: walkable, joined to the exit, 'low', row by row); HALF points within 4 tiles of one on the half
 *   grid (integer and half coordinates: where tile centres lie at equal distances, the ties); COVER points on hiding
 *   tiles (their centres and points inside them: null); and points off the map. The inputs come from `inputs(7701)`.
 * - `edges`: nearestHideSpot where maxDist is the nearest hiding tile's distance exactly, and the double just below
 *   it (the first null, unless another tile ties), at the start and at EDGE points (`inputs(7702)`, anywhere on the
 *   map): [x, y, maxDist, result (null or [x, y])], two rows per point.
 * - `tips`: TipQueue stepped by a script (`inputs(7801 + n)`) for every [show, gap] of QUEUES: per queue
 *   { show, gap, steps: [dt, held (0/1), pushed (the tips pushed before the update, in order), shown (null or the tip),
 *   pending, left, gapLeft] }; `left` and `gapLeft` are the private countdowns, read after the update. Each step: the
 *   pushes (c = next(): c < 0.006 one tip, c < 0.0075 two to four), the dt (e = next(): e < 0.85 1/60, e < 0.9 0,
 *   e < 0.95 next() * 0.5, else one of SPECIAL_DT), the hold (an attack of 30 to 429 steps, started with probability
 *   0.005 a step when none is on), then update(dt, held). The fourth queue's tips include "" (a tip, not null); the
 *   last two hold a countdown of exactly DONE (1e-6: over, as `<= DONE` and `> DONE` say).
 */
import { DIGESTION, FX } from '../../../src/config';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { nearestHideSpot } from '../../../src/systems/greenZone/hideSpot';
import { TipQueue } from '../../../src/systems/greenZone/tipQueue';
import { loadLevel } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'hide_spot';
const DISTS = [0, 0.5, Math.SQRT1_2, 1, 2.5, 4, 7.3, DIGESTION.HIDE_SEARCH];
const RANDOM = 120;
const NEAR = 80;
const HALF = 60;
const COVER = 12;
const EDGE = 40;
const STEPS = 800;
const DT = 1 / 60;
const QUEUES: ReadonlyArray<readonly [number, number]> = [
  [FX.TIP_TIME, FX.TIP_GAP],
  [3, 0.25],
  [1, 0],
  [0.5, 1 / 60],
  [0, 0],
  [2.2, 1e-6],
  [1e-6, 1e-6],
];
const SPECIAL_DT = [1e-6, 1e-7, 2e-6, 1 / 30, 0.1, 0.25, 3];
const TIPS = ['PEE TO CLEAN IT!', 'PEE (SPACE) TO CLEAN IT!', 'POOP IN A BUSH!', 'DRINK TO REFILL PEE!', 'EAT TREATS!'];
const TIPS_EMPTY = ['EAT TREATS!', '', 'POOP IN A BUSH!'];

type P = { x: number; y: number };
const res = (s: P | null) => (s === null ? null : [d(s.x), d(s.y)]);

/** The hiding tiles' centres, row by row (tests/hideSpot.test.ts `lowTiles`). */
function lowTiles(map: GameMap): P[] {
  const out: P[] = [];
  for (let j = 0; j < map.height; j++)
    for (let i = 0; i < map.width; i++)
      if (map.isWalkable(i, j) && map.exitDistance[map.index(i, j)]! >= 0 && map.poopSurfaceAt(i + 0.5, j + 0.5) === 'low') out.push({ x: i + 0.5, y: j + 0.5 });
  return out;
}

/** The largest double below x (x finite and positive). */
function nextDown(x: number): number {
  const v = new DataView(new ArrayBuffer(8));
  v.setFloat64(0, x);
  v.setBigUint64(0, v.getBigUint64(0) - 1n);
  return v.getFloat64(0);
}

function spots(map: GameMap, low: readonly P[]): unknown[] {
  const next = inputs(7701);
  const pick = () => low[Math.floor(next() * low.length)]!;
  const pts: P[] = [{ x: map.start.x, y: map.start.y }, { x: map.exit.x, y: map.exit.y }];
  for (let j = 0; j < map.height; j += 10) for (let i = 0; i < map.width; i += 10) if (map.isWalkable(i, j)) pts.push({ x: i + 0.3, y: j + 0.7 });
  for (let k = 0; k < RANDOM; k++) pts.push({ x: -1.5 + next() * (map.width + 3), y: -1.5 + next() * (map.height + 3) });
  for (let k = 0; k < NEAR; k++) {
    const t = pick();
    pts.push({ x: t.x + (next() * 2 - 1) * 3, y: t.y + (next() * 2 - 1) * 3 });
  }
  for (let k = 0; k < HALF; k++) {
    const t = pick();
    pts.push({ x: t.x - 0.5 - 4 + Math.floor(next() * 17) * 0.5, y: t.y - 0.5 - 4 + Math.floor(next() * 17) * 0.5 });
  }
  for (let k = 0; k < COVER; k++) {
    const t = pick();
    pts.push(k % 2 === 0 ? { x: t.x, y: t.y } : { x: t.x - 0.5 + next(), y: t.y - 0.5 + next() });
  }
  pts.push({ x: -3, y: -3 }, { x: map.width + 0.25, y: 40.5 }, { x: 48.5, y: -0.5 }, { x: -0.75, y: map.height - 2.25 });
  return pts.flatMap((p) => DISTS.map((m) => [d(p.x), d(p.y), d(m), res(nearestHideSpot(map, p.x, p.y, m))]));
}

function edges(map: GameMap, low: readonly P[]): unknown[] {
  const next = inputs(7702);
  const pts: P[] = [{ x: map.start.x, y: map.start.y }];
  while (pts.length < EDGE + 1) {
    const p = { x: next() * map.width, y: next() * map.height };
    if (map.poopSurfaceAt(p.x, p.y) !== 'low') pts.push(p);
  }
  const out: unknown[] = [];
  for (const p of pts) {
    const nearest = Math.min(...low.map((t) => Math.hypot(t.x - p.x, t.y - p.y)));
    for (const m of [nearest, nextDown(nearest)]) out.push([d(p.x), d(p.y), d(m), res(nearestHideSpot(map, p.x, p.y, m))]);
  }
  return out;
}

function tips(): unknown[] {
  return QUEUES.map(([show, gap], n) => {
    const next = inputs(7801 + n);
    const list = n === 3 ? TIPS_EMPTY : TIPS;
    const tip = () => list[Math.floor(next() * list.length)]!;
    const q = new TipQueue(show, gap);
    const priv = q as unknown as { left: number; gapLeft: number };
    let held = false;
    let holdSteps = 0;
    const steps: unknown[] = [];
    for (let k = 0; k < STEPS; k++) {
      const pushed: string[] = [];
      const c = next();
      if (c < 0.006) pushed.push(tip());
      else if (c < 0.0075) {
        const many = 2 + Math.floor(next() * 3);
        for (let t = 0; t < many; t++) pushed.push(tip());
      }
      const e = next();
      const dt = e < 0.85 ? DT : e < 0.9 ? 0 : e < 0.95 ? next() * 0.5 : SPECIAL_DT[Math.floor(next() * SPECIAL_DT.length)]!;
      if (holdSteps > 0) {
        holdSteps--;
        if (holdSteps === 0) held = false;
      } else if (next() < 0.005) {
        held = true;
        holdSteps = 30 + Math.floor(next() * 400);
      }
      for (const t of pushed) q.push(t);
      const shown = q.update(dt, held);
      steps.push([d(dt), held ? 1 : 0, pushed, shown, q.pending, d(priv.left), d(priv.gapLeft)]);
    }
    return { show: d(show), gap: d(gap), steps };
  });
}

export function dump(): Fixture[] {
  const map = new GameMap(loadLevel(LEVEL_1));
  const low = lowTiles(map);
  return [
    fixture(AREA, 'spots', 'src/systems/greenZone/hideSpot.ts', spots(map, low)),
    fixture(AREA, 'edges', 'src/systems/greenZone/hideSpot.ts', edges(map, low)),
    fixture(AREA, 'tips', 'src/systems/greenZone/tipQueue.ts', tips()),
  ];
}
