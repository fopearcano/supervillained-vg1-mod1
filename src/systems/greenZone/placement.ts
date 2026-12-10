import { TREAT } from '../../config';
import { gridVecToScreen } from '../../core/math/projection';
import { Rng } from '../../core/util/rng';
import type { SpawnSettings } from '../world/level';
import type { GameMap } from '../world/map';
import { Ground } from '../world/tiles';

type TreatSettings = SpawnSettings['treats'];

/** A group's shape: a short row, an arc, a little circle, a diamond, an S trail, or one treat alone. */
export type TreatShape = (typeof TREAT.GROUPS)[number]['shape'] | 'lone';

export interface TreatGroup {
  shape: TreatShape;
  points: Array<{ x: number; y: number }>;
}

/**
 * The points of one group around (0, 0): `n` treats TREAT.GROUP_SPACING apart (an S trail
 * TREAT.S_SPACING), turned by `angle` (radians, grid space); `mirror` lays an S the other way
 * round (the other shapes are their own mirror images). Shapes lie on the ground, so a circle
 * reads as a flat ring on screen and a square on the grid as a diamond.
 */
export function groupShape(shape: TreatShape, n: number, angle: number, mirror = false): Array<{ x: number; y: number }> {
  const s = TREAT.GROUP_SPACING;
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const turn = (x: number, y: number) => ({ x: x * cos - y * sin, y: x * sin + y * cos });
  switch (shape) {
    case 'row':
      return Array.from({ length: n }, (_, k) => turn((k - (n - 1) / 2) * s, 0));
    case 'arc': {
      // On a circle of ARC_RADIUS, neighbours one spacing apart, the middle of the arc at (0, 0).
      const r = TREAT.ARC_RADIUS;
      const step = 2 * Math.asin(Math.min(1, s / (2 * r)));
      return Array.from({ length: n }, (_, k) => {
        const a = (k - (n - 1) / 2) * step;
        return turn(r * Math.cos(a) - r, r * Math.sin(a));
      });
    }
    case 'circle': {
      const r = s / (2 * Math.sin(Math.PI / n));
      return Array.from({ length: n }, (_, k) => turn(r * Math.cos((2 * Math.PI * k) / n), r * Math.sin((2 * Math.PI * k) / n)));
    }
    case 'diamond': {
      // The outline of a square (8), or its four corners round a middle treat (5).
      if (n >= 8) {
        const ring = [[-1, -1], [0, -1], [1, -1], [1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0]] as const;
        return ring.map(([a, b]) => turn(a * s, b * s));
      }
      const c = s / Math.SQRT2;
      const five = [[0, 0], [-c, -c], [c, -c], [c, c], [-c, c]] as const;
      return five.map(([a, b]) => turn(a, b));
    }
    case 's': {
      const step = TREAT.S_SPACING;
      return sTrail(n).map(([x, y]) => turn(x * step, (mirror ? -y : y) * step));
    }
    case 'lone':
      return [{ x: 0, y: 0 }];
  }
}

/**
 * The turns a group of this shape is tried at, in order from the drawn turn `k0`: k × 45 degrees
 * (grid space), and whether an S lies mirrored there. On screen a step along the grid's diagonal
 * (1, 1) runs straight up and is half as long as one across (0.9 tiles is only 10 px): a row that
 * way would stack its bobbing bones into each other, so it never goes up the screen. An S is the
 * other way round: it only ever stands upright on screen (turns 1 and 5), along the walk, where
 * its swing across is doubled and its length halved, the proportions of the letter, and
 * TREAT.S_SPACING keeps its bones apart. Laid along a grid axis it would lean like a lying S, and
 * along the screen's horizontal it would be a shallow wave, squashed to half its height. Turned
 * half round an S is the same S, so turn 5 lays its mirror image: both ways round show. Arcs,
 * circles and the diamond of 5 can still stack two bones at some of these turns: `clearTurns`.
 */
export function groupTurns(shape: TreatShape, k0: number): Array<{ k: number; mirror: boolean }> {
  // Every turn in `ks`, in the order they come round from k0.
  const from = (ks: number[]) => ks.map((k) => ({ k, r: (((k - k0) % 8) + 8) % 8 })).sort((a, b) => a.r - b.r).map(({ k }) => k);
  const all = [0, 1, 2, 3, 4, 5, 6, 7];
  let ks: number[];
  if (shape === 'diamond' || shape === 'lone') ks = [0]; // square to the grid; nothing to turn
  else if (shape === 'row') ks = from(all.filter((k) => k % 4 !== 1));
  else if (shape === 's') ks = from([1, 5]);
  else ks = from(all);
  return ks.map((k) => ({ k, mirror: shape === 's' && k >= 4 }));
}

/**
 * The turns of `groupTurns` where no two of a group of `n` treats are less than
 * TREAT.MIN_SCREEN_GAP apart on screen, bones one above the other bobbing into each other. Rows
 * and S trails keep every turn; an arc or a circle keeps those where none of its steps runs
 * nearly up the screen (a circle of 7 has none: one of its 7 steps always does). A diamond may
 * also lie an eighth round (a quarter turn lays the same diamond), and the diamond of 5, whose
 * middle sits straight under a corner square to the grid, only lies that way: the five of a die,
 * flat on the lawn.
 */
export function clearTurns(shape: TreatShape, n: number, k0: number): Array<{ k: number; mirror: boolean }> {
  const turns = shape === 'diamond' ? [0, 1].map((k) => ({ k, mirror: false })) : groupTurns(shape, k0);
  return turns.filter(({ k, mirror }) => screenGap(groupShape(shape, n, (k * Math.PI) / 4, mirror)) >= TREAT.MIN_SCREEN_GAP);
}

/** The shortest distance on screen (px) between two of these points (grid space); Infinity for one. */
function screenGap(points: ReadonlyArray<{ x: number; y: number }>): number {
  let best = Infinity;
  for (let a = 0; a < points.length; a++) {
    for (let b = a + 1; b < points.length; b++) {
      const d = gridVecToScreen(points[b]!.x - points[a]!.x, points[b]!.y - points[a]!.y);
      best = Math.min(best, Math.hypot(d.x, d.y));
    }
  }
  return best;
}

/** The S trails worked out so far, by size (see `sTrail`). */
const sTrails = new Map<number, ReadonlyArray<readonly [number, number]>>();

/**
 * An S trail of `n` points along x, centred on (0, 0), each exactly 1 (one spacing) from the
 * next: one wave of a sine, as steep as TREAT.S_SLOPE at its middle and at its ends, stretched so
 * its end points land on the ends of the wave. Each step is a chord of the curve, like the arc's,
 * so neighbours are exactly one spacing apart on the ground and evenly spread along it; and every
 * size is the same S, only bigger.
 */
function sTrail(n: number): ReadonlyArray<readonly [number, number]> {
  const known = sTrails.get(n);
  if (known) return known;
  // One wavelength of the wave, x from -1/2 to 1/2: y = a sin(2πx), its steepest slope tan(S_SLOPE).
  const a = Math.tan((TREAT.S_SLOPE * Math.PI) / 180) / (2 * Math.PI);
  const wave = (x: number) => a * Math.sin(2 * Math.PI * x);
  // Halving: the x in [lo, hi] where `far(x)` turns true (it must only turn once).
  const halve = (lo: number, hi: number, far: (x: number) => boolean) => {
    for (let k = 0; k < 60; k++) {
      const mid = (lo + hi) / 2;
      if (far(mid)) hi = mid;
      else lo = mid;
    }
    return (lo + hi) / 2;
  };
  // No steeper than 45 degrees, the distance from a point only grows as x moves on, and it is at
  // least the gap in x: the next point `c` ahead is within `c` in x.
  const ahead = (x0: number, c: number) => halve(x0, x0 + c, (x) => Math.hypot(x - x0, wave(x) - wave(x0)) >= c);
  const half = Math.floor(n / 2);
  // The points on one side of the middle for steps `c` long: from the middle itself (odd n), or
  // from the point c/2 off it, whose twin through the middle is `c` away (even n).
  const side = (c: number) => {
    const xs: number[] = [];
    let x = 0;
    if (n % 2 === 0 && half > 0) xs.push((x = halve(0, c / 2, (t) => Math.hypot(t, wave(t)) >= c / 2)));
    while (xs.length < half) xs.push((x = ahead(x, c)));
    return xs;
  };
  // The step that puts the last point on the end of the wave, x = 1/2; then scaled so it is 1.
  const c = half > 0 ? halve(0, 1, (t) => side(t)[half - 1]! >= 0.5) : 1;
  const one = side(c).map((x) => [x / c, wave(x) / c] as const);
  // The wave is odd: the other side is this one turned half round (0, 0).
  const points = [...one.map(([x, y]) => [-x, -y] as const).reverse(), ...(n % 2 ? [[0, 0] as const] : []), ...one];
  sTrails.set(n, points);
  return points;
}

/**
 * Where the treats are laid from, when not the map's own start and exit (a story walk: the stage
 * is laid from where he stands, story/walk/forage.ts): `from`, the tile the ground must be
 * reachable from; `ends`, the points no treat comes within TREAT.ROUTE_END_GAP of; `clear`, points
 * no treat comes within `clearRadius` tiles of (the things a walk has him pick up).
 */
export interface TreatRoute {
  from: { i: number; j: number };
  ends: ReadonlyArray<{ x: number; y: number }>;
  clear?: ReadonlyArray<{ x: number; y: number }>;
  clearRadius?: number;
}

/** The Green Zone's route: the ground reachable from the map's start, the start and the exit kept clear. */
function mapRoute(map: GameMap): TreatRoute {
  return { from: map.startTile, ends: [map.start, map.exit] };
}

/**
 * Deterministic treat placement, like the rings of a Sonic level: `count` treats in small groups
 * (TREAT.GROUPS) scattered over all the ground reachable from the start, lawns, gravel and lanes,
 * so the dog meets a group, then open ground, then another group somewhere else: not a trail.
 * `route`: laid from elsewhere than the map's start (a story stage); the Green Zone's by default.
 */
export function placeTreats(map: GameMap, settings: TreatSettings, seed: number, route?: TreatRoute): Array<{ x: number; y: number }> {
  return treatGroups(map, settings, seed, route).flatMap((g) => g.points);
}

/**
 * The groups behind `placeTreats`. Each group goes round a spot drawn among those farthest from
 * every treat placed so far (within TREAT.CENTRE_SLACK of the farthest): the whole park is
 * covered evenly, without lining the groups up on a lattice. A shape that does not fit there (a
 * hedge, a trunk, the pond) is turned, shifted, then shrunk, down to one treat alone: the spot is
 * never left empty. The last TREAT.LONE treats go alone into the widest gaps. Treats stay off
 * water and props, clear of hedges and trunks, away from the start and the exit, and at least
 * TREAT.GROUP_GAP from any other group.
 *
 * No group has two bones stacked up the screen (TREAT.MIN_SCREEN_GAP). The park is laid at the
 * turns of `groupTurns` (never a shape without a clear turn, a circle of 7), then a group that
 * stacks two is turned where it lies, at its first turn of `clearTurns` that fits there. Turned
 * as it is laid, it would move every spot drawn after it, and so the rest of the park: this way
 * the rest stays where it was (a circle of 7 drawn is laid as a 6 at once, which does move the
 * spots after it in some parks: not in the Green Zone's). A park where one has no room to turn
 * (3 of seeds 1 to 40, not the Green Zone's) is laid again at the turns of `clearTurns` alone.
 */
export function treatGroups(map: GameMap, settings: TreatSettings, seed: number, route: TreatRoute = mapRoute(map)): TreatGroup[] {
  // At the clear turns alone no group stacks two bones: that park is never null.
  const groups = layGroups(map, settings, seed, false, route) ?? layGroups(map, settings, seed, true, route)!;
  return groups.map(({ shape, points }) => ({ shape, points }));
}

/** A group as `layGroups` lays it, with the spot and the turn drawn for it (to turn it again). */
interface LaidGroup extends TreatGroup {
  at: { x: number; y: number };
  turn0: number;
}

/**
 * The park of `treatGroups`, laid at the turns of `groupTurns` (or, `clearOnly`, of `clearTurns`);
 * null if a group with two bones stacked up the screen has no room to turn where it lies.
 */
function layGroups(map: GameMap, settings: TreatSettings, seed: number, clearOnly: boolean, route: TreatRoute): LaidGroup[] | null {
  const rng = new Rng(seed);
  const { width, height } = map;
  const reach = map.bfs(route.from.i, route.from.j);
  // Dry ground without a prop, that the dog can reach from the start; and the park's edge.
  const dry = new Uint8Array(width * height);
  const blocked = new Uint8Array(width * height);
  for (let j = 0; j < height; j++) {
    for (let i = 0; i < width; i++) {
      const k = map.index(i, j);
      dry[k] = map.isWalkable(i, j) && map.groundAt(i, j) !== Ground.Water && !map.propAt(i, j) && reach[k]! >= 0 ? 1 : 0;
      blocked[k] = map.isBlockedTile(i, j) ? 1 : 0;
    }
  }
  const tileOk = (i: number, j: number) => map.inBounds(i, j) && dry[map.index(i, j)] === 1;
  const c = TREAT.CLEARANCE;
  const end2 = TREAT.ROUTE_END_GAP * TREAT.ROUTE_END_GAP;
  const clear2 = (route.clearRadius ?? 0) ** 2;
  const pointOk = (x: number, y: number) => {
    for (const e of route.ends) if ((x - e.x) ** 2 + (y - e.y) ** 2 < end2) return false;
    for (const e of route.clear ?? []) if ((x - e.x) ** 2 + (y - e.y) ** 2 < clear2) return false;
    // The tile under it and the ground a clearance around it: never hanging over a pond or a bush.
    if (!tileOk(Math.floor(x), Math.floor(y)) || !tileOk(Math.floor(x + c), Math.floor(y))) return false;
    if (!tileOk(Math.floor(x - c), Math.floor(y)) || !tileOk(Math.floor(x), Math.floor(y + c))) return false;
    if (!tileOk(Math.floor(x), Math.floor(y - c))) return false;
    return !map.circleBlocked(x, y, c);
  };

  const groups: LaidGroup[] = [];
  // Every treat placed so far, flat (x, y, x, y...), for the distance to the other groups.
  const placedXY: number[] = [];
  const gap2 = TREAT.GROUP_GAP * TREAT.GROUP_GAP;
  const farFromGroups = (x: number, y: number) => {
    for (let k = 0; k < placedXY.length; k += 2) if ((placedXY[k]! - x) ** 2 + (placedXY[k + 1]! - y) ** 2 < gap2) return false;
    return true;
  };

  // Candidate spots: every tile centre that could hold a treat, with its (squared) distance to
  // the nearest treat placed so far. The park's edge counts as a treat seen in a mirror
  // (TREAT.EDGE_WEIGHT times the distance to the hedge), or the farthest spots would all be
  // against the hedges.
  const sx: number[] = [];
  const sy: number[] = [];
  for (let j = 0; j < height; j++) {
    for (let i = 0; i < width; i++) {
      if (!pointOk(i + 0.5, j + 0.5)) continue;
      sx.push(i + 0.5);
      sy.push(j + 0.5);
    }
  }
  const edge = TREAT.EDGE_WEIGHT as number;
  const near2 = sx.map((x, k) => (edge > 0 ? (edge * edgeDistance(blocked, width, height, x, sy[k]!, TREAT.EDGE_SCAN)) ** 2 : Infinity));

  const rows = TREAT.GROUPS.find((g) => g.shape === 'row')?.sizes ?? [];
  const totalWeight = TREAT.GROUPS.reduce((sum, g) => sum + g.weight, 0);
  const drawKind = () => {
    let w = rng.range(0, totalWeight);
    for (const g of TREAT.GROUPS) {
      w -= g.weight;
      if (w < 0) return g;
    }
    return TREAT.GROUPS[TREAT.GROUPS.length - 1]!;
  };
  const shifts: Array<readonly [number, number]> = [[0, 0]];
  for (const d of TREAT.FIT_SHIFTS) {
    for (let k = 0; k < 8; k++) shifts.push([Math.cos((k * Math.PI) / 4) * d, Math.sin((k * Math.PI) / 4) * d]);
  }

  // A group's points round `at`: its first turn in `turns` where, at one of the shifts, every
  // treat is on open ground and `clear` of the other groups; null if none fits.
  const placeAt = (
    shape: TreatShape,
    n: number,
    at: { x: number; y: number },
    turns: Array<{ k: number; mirror: boolean }>,
    clear: (x: number, y: number) => boolean,
  ) => {
    for (const { k, mirror } of turns) {
      const pts = groupShape(shape, n, (k * Math.PI) / 4, mirror);
      for (const [dx, dy] of shifts) {
        if (pts.every((p) => pointOk(at.x + p.x + dx, at.y + p.y + dy) && clear(at.x + p.x + dx, at.y + p.y + dy))) {
          return pts.map((p) => ({ x: at.x + p.x + dx, y: at.y + p.y + dy }));
        }
      }
    }
    return null;
  };

  const fit = (at: { x: number; y: number }, left: number): LaidGroup => {
    const kind = drawKind();
    const size = rng.pick(kind.sizes);
    // The drawn shape at its size, then smaller; then a short row; then one treat alone.
    const tries: Array<[TreatShape, number]> = [];
    for (const n of [...kind.sizes].sort((a, b) => b - a)) if (n <= size && n <= left) tries.push([kind.shape, n]);
    if (kind.shape !== 'row') for (const n of [...rows].sort((a, b) => b - a)) if (n <= left) tries.push(['row', n]);
    tries.push(['lone', 1]);
    const turn0 = rng.int(0, 7);
    for (const [shape, n] of tries) {
      // Never a row straight up the screen, where its bones would stack; an S only upright; never
      // a shape that stacks two bones at every turn (a circle of 7).
      const clearOnes = clearTurns(shape, n, turn0);
      if (!clearOnes.length) continue;
      const points = placeAt(shape, n, at, clearOnly ? clearOnes : groupTurns(shape, turn0), farFromGroups);
      if (points) return { shape, points, at, turn0 };
    }
    // Not reached: the spot itself holds a treat and is far enough from every group.
    return { shape: 'lone', points: [{ x: at.x, y: at.y }], at, turn0 };
  };

  let total = 0;
  const lone = Math.min(TREAT.LONE, settings.count);
  while (total < settings.count && sx.length) {
    let best2 = 0;
    for (const g of near2) best2 = Math.max(best2, g);
    if (best2 < gap2) break; // the park is full
    // Groups first, then the last few treats alone, each into the widest gap left.
    const budget = settings.count - lone - total;
    const bar2 = budget > 0 ? Math.max(gap2, best2 * TREAT.CENTRE_SLACK * TREAT.CENTRE_SLACK) : best2;
    const pool: number[] = [];
    for (let k = 0; k < sx.length; k++) if (near2[k]! >= bar2) pool.push(k);
    const pick = rng.pick(pool);
    const at = { x: sx[pick]!, y: sy[pick]! };
    const group: LaidGroup = budget > 0 ? fit(at, budget) : { shape: 'lone', points: [at], at, turn0: 0 };
    groups.push(group);
    total += group.points.length;
    for (const p of group.points) {
      placedXY.push(p.x, p.y);
      for (let k = 0; k < sx.length; k++) near2[k] = Math.min(near2[k]!, (p.x - sx[k]!) ** 2 + (p.y - sy[k]!) ** 2);
    }
  }

  // Then a group with two bones stacked up the screen turns where it lies, clear of every other.
  for (const g of groups) {
    if (screenGap(g.points) >= TREAT.MIN_SCREEN_GAP) continue;
    const others = groups.filter((h) => h !== g).flatMap((h) => h.points);
    const clear = (x: number, y: number) => others.every((p) => (p.x - x) ** 2 + (p.y - y) ** 2 >= gap2);
    const points = placeAt(g.shape, g.points.length, g.at, clearTurns(g.shape, g.points.length, g.turn0), clear);
    if (!points) return null;
    g.points = points;
  }
  return groups;
}

/** Distance from (x, y) to the nearest blocked tile (hedge, forest, outside the map), up to `max`. */
function edgeDistance(blocked: Uint8Array, width: number, height: number, x: number, y: number, max: number): number {
  let best2 = max * max;
  const r = Math.ceil(max);
  const ci = Math.floor(x);
  const cj = Math.floor(y);
  for (let j = cj - r; j <= cj + r; j++) {
    for (let i = ci - r; i <= ci + r; i++) {
      if (i >= 0 && j >= 0 && i < width && j < height && blocked[j * width + i] === 0) continue;
      const dx = x - Math.max(i, Math.min(x, i + 1));
      const dy = y - Math.max(j, Math.min(y, j + 1));
      best2 = Math.min(best2, dx * dx + dy * dy);
    }
  }
  return Math.sqrt(best2);
}

/** Random walkable spot at a distance in [minD, maxD] from (x, y), or null. */
export function randomSpotNear(
  map: GameMap,
  x: number,
  y: number,
  minD: number,
  maxD: number,
  rng: Rng,
  accept: (i: number, j: number) => boolean = () => true,
): { x: number; y: number } | null {
  for (let attempt = 0; attempt < 40; attempt++) {
    const a = rng.range(0, Math.PI * 2);
    const d = rng.range(minD, maxD);
    const px = x + Math.cos(a) * d;
    const py = y + Math.sin(a) * d;
    const i = Math.floor(px);
    const j = Math.floor(py);
    if (!map.isWalkable(i, j) || !accept(i, j)) continue;
    if (map.groundAt(i, j) === Ground.Water) continue;
    return { x: i + 0.5, y: j + 0.5 };
  }
  return null;
}
