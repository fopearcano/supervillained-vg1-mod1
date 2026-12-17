/**
 * The fight rules' fixtures (godot/src/systems/combat/combat_rules.gd and cut_off.gd; godot/tests/unit/test_combat.gd
 * and test_cut_off.gd), computed in the harness's Chromium with src/systems/combat/index.ts and
 * src/systems/combat/cutOff.ts. Every input is stored (the doubles by `d`); the random ones come from `inputs(seed)`.
 * Only + - * /, the comparisons, Math.floor/abs/max/min and Math.hypot (V8's rule, JsMath.hypot its exact port) make
 * the results, every one compared exactly, except inArc's `Math.cos(halfAngle)` (the platform's maths in Godot): the
 * arcs store it to be compared within 4 ulps, and a point whose answer flips is accepted only when its ratio lies
 * between the two cosines (the test lists them). Rows at the functions' boundaries (a value exactly at a `<` or a
 * `<=`) are added where random inputs never land on one: the mutations of the port that change a boundary fail.
 *
 * - `foes`: a scripted sequence (HP left at 1e-6 exactly: routed by `hp <= 1e-6`), then FOE_SEQS sequences of FOE_OPS
 *   operations on one foe (c = next(), or 0 for a routed foe one time in four: c < 0.04 a new foe; c < 0.66 stepFoe;
 *   c < 0.74 damageFoe; c < 0.8 staggerFoe; c < 0.9 a field set to a threshold; c < 0.96 the rush: added (newRush) or
 *   its phase set, or removed; else nothing, a query alone). Each row [op, a, b, c, result, hp, stun, cooldown,
 *   windup, routed, isOpen, rush phase (null: none), maxHp, windupTime]: op 'n' newFoe(a, b) (a null: newFoe(); b
 *   null: newFoe(a)), 's' stepFoe(f, a, b), 'd' damageFoe(f, a, b, c) (c null: the default interrupt), 'g'
 *   staggerFoe(f, a), 'f' f[a] = b, 'p' f.rush = a === null ? undefined : (f.rush ?? newRush()) with phase a, 'q'
 *   nothing. Every sequence starts with 'n'; the first random one's is newFoe() (both defaults). The state is read
 *   after the operation.
 * - `arcs`: { groups, shieldCos, shield }. ARC_GROUPS groups { o: [ox, oy], f: [fx, fy], range, half, cos:
 *   Math.cos(half), pts: [[tx, ty, inArc]] } of ARC_POINTS targets each: random ones round the origin, on the arc's
 *   edge (the facing's angle +- half: the ratio within ulps of the cosine), at a distance of 0.3 or `range` exactly
 *   along an axis, and inside 0.3. Facings of length 1, 0.3, 2.7, 0 (`|| 1`) and the eight grid directions; ranges and
 *   half angles the game's and others (Infinity, 0, PI, PI / 2...). `shield`: SHIELD_N rows [px, py, fx, fy, ax, ay,
 *   shieldBlocks], the facing one of the eight grid directions or random, the attacker random within 3 tiles or on the
 *   edge of SHIELD.HALF_ARC; `shieldCos`: Math.cos(SHIELD.HALF_ARC).
 * - `hearts`: [level, HEARTS, health, heartsFor(health, level)] for squire, knight, crusader and crusader with HEARTS
 *   set to each of CUSTOM_HEARTS ('custom'; -0 among them), over HEALTHS.
 * - `lanes_field`, `lanes_neighborhood`, `lanes_farms`, `lanes_venice`: the TS test's FIELD (tests/cutOff.test.ts) and
 *   the stages `neighborhood`, `farms` (water) and `venice` (walkable on its top row), as story/engine/stage.ts parses
 *   them (`parseAsciiMap(rows, { base, requireExit: false })`): { width, height, clearAt: [[x, y, r, 0/1]], clearWay:
 *   [[ax, ay, bx, by, 0/1]], laneThrough: [[fx, fy, ax, ay, lane]], cutOff: [[fx, fy, px, py, vx, vy, lane, more]] },
 *   a lane null or [from x, from y, to x, to y]. clearAt's points: random, by the map's edges, touching a tile or a
 *   solid prop exactly, then above every walkable tile of the top row and left of every one of the left column (radius
 *   0 and BODY: Math.floor of a negative fraction). `more` (null when no lane): [laneDir x, y, length, qx, qy, laneSide
 *   x, y, runner x, y, rush t, inLane in the run-up (margin omitted, 0.3, PILOT_MARGIN), inLane in the run (margin
 *   omitted, GUARD_MARGIN), inLane ready, rushDue in the run-up, in the run, distToSegment(q, runner, lane end)], q a
 *   point near the lane and the runner a point along it. FIELD's adds rows at the boundaries (laneThroughEdges,
 *   cutOffEdges: an aim exactly 1e-3 away, just short of a whole number of LANE_STEPs, a clear stretch exactly
 *   d + CONTACT, a way passing exactly HEAD_ON from Jack, Zampanò on Jack's spot, a lead's aim exactly CONTACT away,
 *   found by search) and `inLaneEdges`: [lane, runner x, y, q x, y, phase, margin (null: omitted), t, inLane,
 *   rushDue] on lanes of their own (no map), q exactly BODY behind the runner, exactly CONTACT (+ 0.3) across, on lanes
 *   shorter than 1e-9 and exactly 1e-9 long, in the four phases; `segEdges`: [px, py, ax, ay, bx, by, distToSegment] on
 *   segments whose l2 is under, exactly at and over 1e-9; clearWay rows whose start is not clear (clearWayEdges); and
 *   `openEdges`: { rows: OPEN_ROWS, clearAt: [[x, y, r, 0/1]], clearWay, laneThrough } round the edges of a small map
 *   with no border (none of the game's stages is walkable on its left column), its clearWay and laneThrough rows found
 *   by search where a step point lands an ulp or two from the edge of the void (the TS's order of the arithmetic
 *   shows there: clearWayAlt, laneThroughAlt are the search's foils, not the TS), and clearWay rows exactly 1 long
 *   ending on that edge, where its `s < d` shows (clearWayLe, `s <= d`, the foil).
 * - `rush`: { lanes: LANES, fresh, traces }. `fresh`: a newRush()'s fields and rushDue on its lane of no length. A
 *   scripted trace (SCRIPT: every boundary of stepRush and rushContact met exactly, a contact tried in the run-up and
 *   winded, a run that moves exactly the stall's threshold at STALL_DT), then RUSH_TRACES traces of RUSH_STEPS steps
 *   of a cutting foe (newFoe(hp) with newRush(), as combat.ts arms one, its first run-up due at once in some; dt
 *   mostly 1/60, 0.05 or 0.1): each step an action (a bark, a sword blow, a stagger, a contact rushContact(r, a, b)
 *   then on contact c = 1 a block, staggerFoe(f, BLOCK_STUN)), then the step as combat.ts makes it (a rush not
 *   'ready': stepRush alone; else stepFoe(f, dt, dist) and stepRush when that gave 'none'), its `lane` giving
 *   LANES[k] (k < 0: null). Each trace { hp, first (the rush's t at the start), rows }, rows [dt, dist, engaged,
 *   lane k, moved, arrived, act, a, b, c, stepFoe event ("": not called), stepRush event ("": not called), contact
 *   (null: not tried), lanes asked so far, phase, t, landed, ran, stun, cooldown, windup, hp, routed, the rush's lane
 *   (its index in LANES)].
 */
import { COMBAT, DIFFICULTY, type DifficultyLevel } from '../../../src/config';
import { STORY_MAPS, type StoryMap } from '../../../src/content/maps/storyMaps';
import { damageFoe, heartsFor, inArc, isOpen, newFoe, shieldBlocks, staggerFoe, stepFoe, type Foe } from '../../../src/systems/combat';
import { clearAt, clearWay, cutOffLane, distToSegment, inLane, laneDir, laneSide, laneThrough, newRush, rushContact, rushDue, stepRush, type Lane, type Point, type RushPhase } from '../../../src/systems/combat/cutOff';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'combat';
const SOURCE = 'src/systems/combat/index.ts';
const CUT_SOURCE = 'src/systems/combat/cutOff.ts';
const C = COMBAT.CUT_OFF;
const DT = 1 / 60;

const FOE_SEQS = 14;
const FOE_OPS = 110;
const ARC_GROUPS = 48;
const ARC_POINTS = 36;
const SHIELD_N = 300;
const CLEAR_AT = 300;
const CLEAR_WAY = 200;
const LANE_THROUGH = 200;
const CUT_OFF_N = 200;
const RUSH_TRACES = 6;
const RUSH_STEPS = 400;

const HPS = [1, 2, 3, 0.5, 2.5, COMBAT.FOE.HP, 1e-6, 7];
const WINDUPS = [COMBAT.FOE.WINDUP, COMBAT.FOE.WINDUP * 1.45, COMBAT.FOE.WINDUP * 0.75, 0.8, 0.01, DT];
const SPECIAL_DT = [1e-7, 1 / 30, 0.1, 0.5, 2];
const PHASES: RushPhase[] = ['ready', 'windup', 'run', 'winded'];
const HEALTHS = [0, 0.5, 1, 2, 2.5, 3, 3.5, 4, 5, 6, 7, 10, -1];
const CUSTOM_HEARTS = [-9, -2.5, -0, 0.5, 3, -3, -1];
const GRID_DIRS: Point[] = [
  { x: 1, y: 0 },
  { x: -1, y: 0 },
  { x: 0, y: 1 },
  { x: 0, y: -1 },
  { x: Math.SQRT1_2, y: Math.SQRT1_2 },
  { x: -Math.SQRT1_2, y: Math.SQRT1_2 },
  { x: Math.SQRT1_2, y: -Math.SQRT1_2 },
  { x: -Math.SQRT1_2, y: -Math.SQRT1_2 },
];

/** tests/cutOff.test.ts's FIELD: an open field 20 × 9 with a wall in the middle of its lower half. */
const FIELD_ROWS = [
  '######################',
  '#S...................#',
  '#....................#',
  '#....................#',
  '#....................#',
  '#..........#.........#',
  '#..........#.........#',
  '#..........#.........#',
  '#..........#........E#',
  '######################',
];

type Next = () => number;
const pick = <T>(next: Next, a: readonly T[]): T => a[Math.floor(next() * a.length)]!;
const b01 = (x: boolean): number => (x ? 1 : 0);
const laneOut = (l: Lane | null): unknown => (l === null ? null : [d(l.from.x), d(l.from.y), d(l.to.x), d(l.to.y)]);

// --- foes -------------------------------------------------------------------------------------------------------------

/** The scripted sequence (the first): HP left at 1e-6 exactly, routed (`hp <= 1e-6`). */
function scriptedFoes(): unknown[] {
  const rows: unknown[] = [];
  let f = newFoe(1e-6, COMBAT.FOE.WINDUP);
  const state = (): unknown[] => [d(f.hp), d(f.stun), d(f.cooldown), d(f.windup), b01(f.routed), b01(isOpen(f)), f.rush ? f.rush.phase : null, d(f.maxHp), d(f.windupTime)];
  rows.push(['n', d(1e-6), d(COMBAT.FOE.WINDUP), null, null, ...state()]);
  rows.push(['d', 0, d(0.3), null, damageFoe(f, 0, 0.3), ...state()]);
  f = newFoe(2e-6);
  rows.push(['n', d(2e-6), null, null, null, ...state()]);
  rows.push(['d', d(1e-6), 0, 0, damageFoe(f, 1e-6, 0, false), ...state()]);
  f = newFoe(3);
  rows.push(['n', 3, null, null, null, ...state()]);
  rows.push(['d', 1, 0, 0, damageFoe(f, 1, 0, false), ...state()]);
  return rows;
}

function foes(): unknown[] {
  const out: unknown[] = [scriptedFoes()];
  for (let s = 0; s < FOE_SEQS; s++) {
    const next = inputs(9101 + s);
    let f: Foe = newFoe();
    const rows: unknown[] = [];
    const state = (): unknown[] => [d(f.hp), d(f.stun), d(f.cooldown), d(f.windup), b01(f.routed), b01(isOpen(f)), f.rush ? f.rush.phase : null, d(f.maxHp), d(f.windupTime)];
    for (let k = 0; k < FOE_OPS; k++) {
      // A routed foe is replaced more often (a new foe: c = 0).
      const c = k === 0 || (f.routed && next() < 0.25) ? 0 : next();
      let row: unknown[];
      if (c < 0.04) {
        const how = s === 0 && k === 0 ? 0 : Math.floor(next() * 3);
        const hp = pick(next, HPS);
        const wt = pick(next, WINDUPS);
        f = how === 0 ? newFoe() : how === 1 ? newFoe(hp) : newFoe(hp, wt);
        row = ['n', how === 0 ? null : d(hp), how === 2 ? d(wt) : null, null, null];
      } else if (c < 0.66) {
        const e = next();
        const dt = e < 0.7 ? DT : e < 0.78 ? 0 : e < 0.9 ? next() * 0.3 : pick(next, SPECIAL_DT);
        const g = next();
        // Exactly the windup left (its `> 0` and the strike), ATTACK_RANGE exactly (`<=`), or anywhere.
        const step = g < 0.1 && f.windup > 0 ? f.windup : dt;
        const dist = g < 0.2 ? COMBAT.FOE.ATTACK_RANGE : g < 0.3 ? COMBAT.FOE.ATTACK_RANGE + 1e-9 : g < 0.6 ? 0.5 : next() * 2;
        row = ['s', d(step), d(dist), null, stepFoe(f, step, dist)];
      } else if (c < 0.74) {
        const g = next();
        const damage = g < 0.35 ? COMBAT.SWORD.DAMAGE : g < 0.7 ? COMBAT.BARK.DAMAGE : g < 0.85 ? next() * 1.5 : 0;
        const h = next();
        const stun = h < 0.35 ? COMBAT.SWORD.STUN : h < 0.6 ? COMBAT.BARK.STUN : h < 0.85 ? next() * 0.8 : 0;
        const i = next();
        const res = i < 0.3 ? damageFoe(f, damage, stun) : damageFoe(f, damage, stun, i < 0.6);
        row = ['d', d(damage), d(stun), i < 0.3 ? null : b01(i < 0.6), res];
      } else if (c < 0.8) {
        const g = next();
        const stun = g < 0.3 ? COMBAT.SHIELD.BLOCK_STUN : g < 0.5 ? C.BLOCK_STUN : g < 0.6 ? 0 : next();
        staggerFoe(f, stun);
        row = ['g', d(stun), null, null, null];
      } else if (c < 0.9) {
        const field = pick(next, ['cooldown', 'windup', 'stun'] as const);
        const g = next();
        const v =
          field === 'cooldown'
            ? g < 0.3 ? COMBAT.FOE.COOLDOWN - COMBAT.FOE.RECOVER : g < 0.5 ? 0 : g < 0.7 ? COMBAT.FOE.COOLDOWN : next() * 2
            : g < 0.4 ? 0 : g < 0.6 ? DT : next() * 0.6;
        f[field] = v;
        row = ['f', field, d(v), null, null];
      } else if (c < 0.96) {
        const g = next();
        const phase = g < 0.15 ? null : pick(next, PHASES);
        if (phase === null) delete f.rush;
        else (f.rush ??= newRush()).phase = phase;
        row = ['p', phase, null, null, null];
      } else {
        row = ['q', null, null, null, null];
      }
      rows.push([...row, ...state()]);
    }
    out.push(rows);
  }
  return out;
}

// --- arcs -------------------------------------------------------------------------------------------------------------

function arcs(): unknown[] {
  const next = inputs(9201);
  const ranges = [COMBAT.SWORD.RANGE, COMBAT.BARK.RADIUS, Infinity, 0.2, 0.3, 1e9];
  const halves = [COMBAT.SWORD.HALF_ARC, COMBAT.SHIELD.HALF_ARC, 0, Math.PI, Math.PI / 2, 3, 0.05];
  const out: unknown[] = [];
  for (let g = 0; g < ARC_GROUPS; g++) {
    const ox = (next() * 2 - 1) * 5;
    const oy = (next() * 2 - 1) * 5;
    const fk = next();
    let fx: number;
    let fy: number;
    if (fk < 0.35) ({ x: fx, y: fy } = pick(next, GRID_DIRS));
    else if (fk < 0.45) [fx, fy] = [0, 0];
    else {
      const a = next() * 2 * Math.PI;
      const len = pick(next, [1, 0.3, 2.7]);
      fx = Math.cos(a) * len;
      fy = Math.sin(a) * len;
    }
    const range = next() < 0.75 ? pick(next, ranges) : next() * 4;
    const half = next() < 0.75 ? pick(next, halves) : next() * Math.PI;
    const near = Math.min(range, 5);
    const facing = Math.atan2(fy, fx);
    const pts: unknown[] = [];
    for (let k = 0; k < ARC_POINTS; k++) {
      const c = next();
      let tx: number;
      let ty: number;
      if (c < 0.4) {
        const r = next() * near * 1.3;
        const a = next() * 2 * Math.PI;
        tx = ox + Math.cos(a) * r;
        ty = oy + Math.sin(a) * r;
      } else if (c < 0.7) {
        // On the arc's edge: the ratio within ulps of cos(half).
        const r = 0.3 + next() * Math.max(0, near - 0.3);
        const a = facing + (next() < 0.5 ? half : -half);
        tx = ox + Math.cos(a) * r;
        ty = oy + Math.sin(a) * r;
      } else if (c < 0.8) {
        const r = next() < 0.5 ? 0.3 : near;
        const axis = Math.floor(next() * 4);
        tx = ox + (axis === 0 ? r : axis === 1 ? -r : 0);
        ty = oy + (axis === 2 ? r : axis === 3 ? -r : 0);
      } else {
        const r = next() < 0.2 ? 0 : next() * 0.3;
        const a = next() * 2 * Math.PI;
        tx = ox + Math.cos(a) * r;
        ty = oy + Math.sin(a) * r;
      }
      pts.push([d(tx), d(ty), b01(inArc(ox, oy, fx, fy, tx, ty, range, half))]);
    }
    out.push({ o: [d(ox), d(oy)], f: [d(fx), d(fy)], range: d(range), half: d(half), cos: d(Math.cos(half)), pts });
  }
  return out;
}

function shield(): unknown[] {
  const next = inputs(9202);
  const out: unknown[] = [];
  for (let k = 0; k < SHIELD_N; k++) {
    const px = (next() * 2 - 1) * 10;
    const py = (next() * 2 - 1) * 10;
    let fx: number;
    let fy: number;
    if (next() < 0.7) ({ x: fx, y: fy } = pick(next, GRID_DIRS));
    else {
      const a = next() * 2 * Math.PI;
      fx = Math.cos(a);
      fy = Math.sin(a);
    }
    const r = next() * 3;
    const a = next() < 0.3 ? Math.atan2(fy, fx) + (next() < 0.5 ? 1 : -1) * COMBAT.SHIELD.HALF_ARC : next() * 2 * Math.PI;
    const ax = px + Math.cos(a) * r;
    const ay = py + Math.sin(a) * r;
    out.push([d(px), d(py), d(fx), d(fy), d(ax), d(ay), b01(shieldBlocks(px, py, fx, fy, ax, ay))]);
  }
  return out;
}

function hearts(): unknown[] {
  const L = DIFFICULTY.LEVELS;
  const out: unknown[] = [];
  const levels: Array<[string, Readonly<DifficultyLevel>]> = [
    ['squire', L.squire],
    ['knight', L.knight],
    ['crusader', L.crusader],
    ...CUSTOM_HEARTS.map((h): [string, Readonly<DifficultyLevel>] => ['custom', { ...L.crusader, HEARTS: h }]),
  ];
  for (const [name, level] of levels) for (const h of HEALTHS) out.push([name, d(level.HEARTS), d(h), d(heartsFor(h, level))]);
  return out;
}

// --- lanes ------------------------------------------------------------------------------------------------------------

/** A random point within the map and one tile round it; `clear`: one where a body of radius BODY stands. */
function point(next: Next, map: GameMap, clear: boolean): Point {
  for (let tries = 0; ; tries++) {
    const p = { x: -1 + next() * (map.width + 2), y: -1 + next() * (map.height + 2) };
    if (!clear || tries > 500 || clearAt(map, p.x, p.y, C.BODY)) return p;
  }
}

function clearAts(next: Next, map: GameMap): unknown[] {
  const radii = [C.BODY, 0.45, 0, 0.6, 1.1];
  const solids = map.props.filter((p) => p.info.solid);
  const out: unknown[] = [];
  for (let k = 0; k < CLEAR_AT; k++) {
    const c = next();
    const r = pick(next, radii);
    let x: number;
    let y: number;
    if (c < 0.1) {
      // By the map's edge, inside or out (Math.floor of a negative fraction is -1, not 0).
      const e = next();
      const across = e < 0.5 ? -next() : (e < 0.75 ? map.width : map.height) + next() * 0.5 - 0.25;
      const along = next() * (e < 0.5 ? map.height : map.width);
      if (next() < 0.5) [x, y] = [across, along];
      else [x, y] = [along, across];
    } else if (c < 0.5 || (c >= 0.8 && solids.length === 0)) ({ x, y } = point(next, map, false));
    else if (c < 0.8) {
      // A tile's edge, a corner or its middle, off by r exactly: the circle just touching it.
      const i = Math.floor(next() * map.width);
      const j = Math.floor(next() * map.height);
      x = i + Math.floor(next() * 3) * 0.5 + pick(next, [-r, 0, r]);
      y = j + Math.floor(next() * 3) * 0.5 + pick(next, [-r, 0, r]);
    } else {
      // Touching a solid prop: r + its radius from its centre along an axis.
      const p = pick(next, solids);
      const t = r + p.info.radius;
      const axis = Math.floor(next() * 4);
      x = p.x + (axis === 0 ? t : axis === 1 ? -t : 0);
      y = p.y + (axis === 2 ? t : axis === 3 ? -t : 0);
    }
    out.push([d(x), d(y), d(r), b01(clearAt(map, x, y, r))]);
  }
  // Just above a walkable tile of the top row, or left of one of the left column (Math.floor of a negative fraction is
  // -1, not 0: off the map), with no radius (any other reaches the void round the map) and BODY.
  for (let i = 0; i < map.width; i++) {
    if (!map.isWalkable(i, 0)) continue;
    for (const [x, y] of [[i + 0.5, -0.5], [i + 0.25, -1e-9]] as const) for (const r of [0, C.BODY]) out.push([d(x), d(y), d(r), b01(clearAt(map, x, y, r))]);
  }
  for (let j = 0; j < map.height; j++) {
    if (!map.isWalkable(0, j)) continue;
    for (const [x, y] of [[-0.5, j + 0.5], [-1e-9, j + 0.75]] as const) for (const r of [0, C.BODY]) out.push([d(x), d(y), d(r), b01(clearAt(map, x, y, r))]);
  }
  return out;
}

function clearWays(next: Next, map: GameMap): unknown[] {
  const out: unknown[] = [];
  for (let k = 0; k < CLEAR_WAY; k++) {
    const a = point(next, map, next() < 0.85);
    const c = next();
    let b: Point;
    if (c < 0.08) b = { x: a.x, y: a.y };
    else if (c < 0.25) {
      // Along an axis, through whatever lies there.
      const len = next() * 9;
      b = next() < 0.5 ? { x: a.x + (next() < 0.5 ? len : -len), y: a.y } : { x: a.x, y: a.y + (next() < 0.5 ? len : -len) };
    } else {
      const len = next() * 9;
      const ang = next() * 2 * Math.PI;
      b = { x: a.x + Math.cos(ang) * len, y: a.y + Math.sin(ang) * len };
    }
    out.push([d(a.x), d(a.y), d(b.x), d(b.y), b01(clearWay(map, a, b))]);
  }
  return out;
}

function laneThroughs(next: Next, map: GameMap): unknown[] {
  const out: unknown[] = [];
  for (let k = 0; k < LANE_THROUGH; k++) {
    const from = point(next, map, next() < 0.9);
    const c = next();
    const len = c < 0.05 ? 0 : c < 0.1 ? next() * 2e-3 : next() * 8;
    const ang = next() < 0.3 ? Math.floor(next() * 8) * (Math.PI / 4) : next() * 2 * Math.PI;
    const aim = { x: from.x + Math.cos(ang) * len, y: from.y + Math.sin(ang) * len };
    out.push([d(from.x), d(from.y), d(aim.x), d(aim.y), laneOut(laneThrough(map, from, aim))]);
  }
  return out;
}

/** laneDir, laneSide, inLane, rushDue and distToSegment about one lane (`more` of a cutOff row). */
function about(next: Next, lane: Lane): unknown[] {
  const u = laneDir(lane);
  const along = -0.3 + next() * 1.6;
  const off = (next() * 2 - 1) * 1.2;
  const q =
    next() < 0.1
      ? { x: lane.from.x + u.x * u.length * along, y: lane.from.y + u.y * u.length * along }
      : { x: lane.from.x + u.x * u.length * along - u.y * off, y: lane.from.y + u.y * u.length * along + u.x * off };
  const side = laneSide(lane, q.x, q.y);
  const at = next();
  const runner = { x: lane.from.x + (lane.to.x - lane.from.x) * at, y: lane.from.y + (lane.to.y - lane.from.y) * at };
  const r = newRush();
  r.lane = lane;
  r.t = next() < 0.15 ? -next() * 0.1 : next() * C.WINDUP;
  r.phase = 'windup';
  const w0 = inLane(r, q.x, q.y, runner);
  const w1 = inLane(r, q.x, q.y, runner, 0.3);
  const w2 = inLane(r, q.x, q.y, runner, C.PILOT_MARGIN);
  const dueW = rushDue(r, q.x, q.y, runner);
  r.phase = 'run';
  const r0 = inLane(r, q.x, q.y, runner);
  const r1 = inLane(r, q.x, q.y, runner, C.GUARD_MARGIN);
  const dueR = rushDue(r, q.x, q.y, runner);
  r.phase = 'ready';
  const ready = inLane(r, q.x, q.y, runner);
  return [
    d(u.x), d(u.y), d(u.length), d(q.x), d(q.y), d(side.x), d(side.y), d(runner.x), d(runner.y), d(r.t),
    b01(w0), b01(w1), b01(w2), b01(r0), b01(r1), b01(ready), d(dueW), d(dueR), d(distToSegment(q, runner, lane.to)),
  ];
}

function cutOffs(next: Next, map: GameMap): unknown[] {
  const out: unknown[] = [];
  for (let k = 0; k < CUT_OFF_N; k++) {
    const from = point(next, map, next() < 0.9);
    const r = C.MIN - 0.5 + next() * (C.MAX - C.MIN + 1.5);
    const pa = next() * 2 * Math.PI;
    const p = { x: from.x + Math.cos(pa) * r, y: from.y + Math.sin(pa) * r };
    const c = next();
    let vel: Point;
    if (c < 0.12) vel = { x: 0, y: 0 };
    else if (c < 0.2) vel = pick(next, [{ x: 1e-3, y: 0 }, { x: 0, y: -1e-3 }, { x: 6e-4, y: 8e-4 }, { x: 5e-4, y: 0 }]);
    else if (c < 0.5) {
      // About at Jack: his way passing near HEAD_ON of him, on either side.
      const speed = pick(next, [2, 4.4, 7.5, next() * 8]);
      const to = Math.atan2(from.y - p.y, from.x - p.x);
      const miss = (next() * 2 - 1) * 0.7;
      vel = { x: Math.cos(to + miss) * speed, y: Math.sin(to + miss) * speed };
    } else {
      const speed = pick(next, [2, 4.4, 7.5, next() * 8, next() * 20]);
      const a = next() < 0.3 ? Math.floor(next() * 8) * (Math.PI / 4) : next() * 2 * Math.PI;
      vel = { x: Math.cos(a) * speed, y: Math.sin(a) * speed };
    }
    const lane = cutOffLane(map, from, p, vel);
    out.push([d(from.x), d(from.y), d(p.x), d(p.y), d(vel.x), d(vel.y), laneOut(lane), lane === null ? null : about(next, lane)]);
  }
  return out;
}

/** The double next to x towards +Infinity (k > 0) or -Infinity (k < 0), |k| steps (x finite, positive). */
function step(x: number, k: number): number {
  const v = new DataView(new ArrayBuffer(8));
  v.setFloat64(0, x);
  v.setBigUint64(0, v.getBigUint64(0) + BigInt(k));
  return v.getFloat64(0);
}

/**
 * laneThrough's rows at its boundaries, on FIELD: the aim exactly 1e-3 away (`d < 1e-3`), just short of a whole number
 * of LANE_STEPs (`full + 1e-9`), and a lane whose clear stretch is exactly d + CONTACT (`clear < d + CONTACT`).
 */
function laneThroughEdges(map: GameMap): unknown[] {
  const out: unknown[] = [];
  const row = (from: Point, aim: Point): void => {
    out.push([d(from.x), d(from.y), d(aim.x), d(aim.y), laneOut(laneThrough(map, from, aim))]);
  };
  // d === 1e-3 exactly: dx the multiple of 2^-50 under 1e-3 (exact near 5.5), dy found by search.
  const from = { x: 5.5, y: 5.5 };
  const dx = Math.floor(1e-3 / 2 ** -50) * 2 ** -50;
  let found = 0;
  for (let k = 1; k < 4e6 && found < 2; k++) {
    const dy = k * 2 ** -50;
    if (Math.hypot(from.x + dx - from.x, from.y + dy - from.y) === 1e-3) {
      row(from, { x: from.x + dx, y: from.y + dy });
      found++;
    }
  }
  if (found === 0) throw new Error('combat dump: no aim exactly 1e-3 away');
  // Just short of a whole number of LANE_STEPs: d = L - 2^-40 (s reaching full by 1e-9).
  for (const L of [1, 2, 3.25, 4.5]) row({ x: 3.5, y: 2.5 }, { x: 3.5 + L - 2 ** -40, y: 2.5 });
  // clear === d + CONTACT exactly: east towards the wall at column 11, aims round c - CONTACT for each c of LANE_STEPs.
  let hits = 0;
  for (const fx of [6.5, 6.75, 7.25, 5.5, 4.5]) {
    for (let c = C.LANE_STEP; c <= 6; c += C.LANE_STEP) {
      for (let k = -40; k <= 40; k++) {
        const ax = fx + step(c - C.CONTACT, k);
        if (ax <= fx) continue;
        const dd = Math.hypot(ax - fx, 0);
        const lane = laneThrough(map, { x: fx, y: 6.5 }, { x: ax, y: 6.5 });
        if (dd + C.CONTACT === c && lane && lane.to.x - lane.from.x === c) {
          row({ x: fx, y: 6.5 }, { x: ax, y: 6.5 });
          hits++;
          break;
        }
      }
    }
  }
  if (hits === 0) throw new Error('combat dump: no lane whose clear stretch is d + CONTACT exactly');
  return out;
}

/**
 * cutOffLane's rows at its boundaries, on FIELD: his way passing exactly HEAD_ON from Jack (and a hair either side),
 * Zampanò on Jack's spot (closest 0: the cap's `closest > 0`), and the lead's aim exactly CONTACT from Jack.
 */
function cutOffEdges(next: Next, map: GameMap): unknown[] {
  const out: unknown[] = [];
  const row = (from: Point, p: Point, vel: Point): void => {
    const lane = cutOffLane(map, from, p, vel);
    out.push([d(from.x), d(from.y), d(p.x), d(p.y), d(vel.x), d(vel.y), laneOut(lane), lane === null ? null : about(next, lane)]);
  };
  for (const side of [C.HEAD_ON, -C.HEAD_ON, step(C.HEAD_ON, 1), step(C.HEAD_ON, -1)]) {
    row({ x: 5.5, y: 3.5 }, { x: 5.5 - side, y: 6.5 }, { x: 0, y: -4.4 });
    row({ x: 9.5, y: 6.5 }, { x: 6.5, y: 6.5 - side }, { x: 7.5, y: 0 });
  }
  row({ x: 5.5, y: 3.5 }, { x: 5.5, y: 3.5 }, { x: 4.4, y: 0 });
  row({ x: 8.25, y: 4.5 }, { x: 8.25, y: 4.5 }, { x: -3, y: 4 });
  // The aim exactly CONTACT away: Zampanò just ahead of Jack walking away from him, slowly, on a 3-4-5 diagonal; his
  // place found by search (cutOffLane's own arithmetic for the aim after its two guesses, then hypot === CONTACT).
  const from = { x: 5.5, y: 2.5 };
  let hits = 0;
  for (const vel of [{ x: 0.3, y: 0.4 }, { x: 0.24, y: 0.18 }]) {
    const speed = Math.hypot(vel.x, vel.y);
    const ux = vel.x / speed;
    const uy = vel.y / speed;
    const aimOf = (p: Point): Point => {
      let t = C.WINDUP;
      let aim = p;
      for (let g = 0; g < 2; g++) {
        const lead = Math.min(C.LEAD, speed * t);
        aim = { x: p.x + ux * lead, y: p.y + uy * lead };
        t = C.WINDUP + Math.hypot(aim.x - from.x, aim.y - from.y) / C.SPEED;
      }
      return aim;
    };
    // y0 + speed * (WINDUP + (y0 + speed * WINDUP) / SPEED) = CONTACT, solved for y0.
    const y0 = (C.CONTACT - speed * C.WINDUP - (speed * speed * C.WINDUP) / C.SPEED) / (1 + speed / C.SPEED);
    const p0 = { x: from.x + ux * y0, y: from.y + uy * y0 };
    search: for (let i = -60; i <= 60; i++) {
      for (let j = -60; j <= 60; j++) {
        const p = { x: step(p0.x, i), y: step(p0.y, j) };
        const aim = aimOf(p);
        if (Math.hypot(aim.x - from.x, aim.y - from.y) === C.CONTACT) {
          row(from, p, vel);
          hits++;
          break search;
        }
      }
    }
  }
  if (hits === 0) throw new Error('combat dump: no aim exactly CONTACT away');
  return out;
}

/**
 * inLaneEdges: inLane and rushDue on lanes of their own (no map), at their boundaries: a point exactly BODY behind the
 * runner, exactly CONTACT + margin from the stretch ahead, a lane shorter than 1e-9 and one exactly 1e-9 long
 * (laneDir's `length > 1e-9`), in every phase (winded too). Rows [lane, runner x, y, q x, y, phase, margin (null:
 * omitted), t, inLane, rushDue].
 */
function inLaneEdges(): unknown[] {
  const out: unknown[] = [];
  const lanes: Lane[] = [
    { from: { x: 0, y: 0 }, to: { x: 7, y: 0 } },
    { from: { x: 0.5, y: 0 }, to: { x: 0.5, y: 6 } },
    { from: { x: 4, y: 4 }, to: { x: 4, y: 4 + 2 ** -31 } },
    { from: { x: 4, y: 4 }, to: { x: 4 + 2 ** -29, y: 4 } },
    // Exactly 1e-9 long (laneDir's `length > 1e-9`: no direction).
    { from: { x: 0, y: 0 }, to: { x: 1e-9, y: 0 } },
  ];
  for (const lane of lanes) {
    const u = laneDir(lane);
    for (const runner of [lane.from, { x: lane.from.x + u.x * 0.5, y: lane.from.y + u.y * 0.5 }]) {
      const qs: Point[] = [
        // BODY behind his back exactly, and a hair nearer.
        { x: runner.x - u.x * C.BODY, y: runner.y - u.y * C.BODY },
        { x: runner.x - u.x * step(C.BODY, -1), y: runner.y - u.y * step(C.BODY, -1) },
        // CONTACT (+ 0.3) across from him exactly.
        { x: runner.x - u.y * C.CONTACT, y: runner.y + u.x * C.CONTACT },
        { x: runner.x - u.y * (C.CONTACT + 0.3), y: runner.y + u.x * (C.CONTACT + 0.3) },
        { x: runner.x + u.y * step(C.CONTACT, 1), y: runner.y - u.x * step(C.CONTACT, 1) },
        // Ahead within CONTACT, and past the lane's end.
        { x: runner.x + u.x * 0.25, y: runner.y + u.y * 0.25 },
        { x: lane.to.x + 0.5, y: lane.to.y + 0.5 },
        // Two tiles east of him, and 0.4 west (whatever the lane's way: a lane with no direction too).
        { x: runner.x + 2, y: runner.y },
        { x: runner.x - 0.4, y: runner.y + 0.1 },
      ];
      for (const q of qs) {
        for (const phase of ['windup', 'run', 'ready', 'winded'] as const) {
          for (const margin of [null, 0.3]) {
            const r = newRush();
            r.lane = lane;
            r.phase = phase;
            r.t = 0.25;
            const inside = margin === null ? inLane(r, q.x, q.y, runner) : inLane(r, q.x, q.y, runner, margin);
            out.push([laneOut(lane), d(runner.x), d(runner.y), d(q.x), d(q.y), phase, margin === null ? null : d(margin), d(r.t), b01(inside), d(rushDue(r, q.x, q.y, runner))]);
          }
        }
      }
    }
  }
  return out;
}

/**
 * distToSegment at its `l2 > 1e-9`: segments from the origin whose l2 (dx * dx + dy * dy, as distToSegment computes it)
 * is under 1e-9, exactly 1e-9 (found by search) and just over it, with points where the projection's clamp matters.
 * Rows [px, py, ax, ay, bx, by, distToSegment].
 */
function segEdges(): unknown[] {
  const ends: Point[] = [{ x: 1e-5, y: 0 }, { x: 0, y: -2e-5 }];
  const dx = Math.sqrt(5e-10);
  let at: Point | null = null;
  let over: Point | null = null;
  for (let k = -20000; k <= 20000 && !(at && over); k++) {
    const dy = dx + k * 2 ** -68;
    const l2 = dx * dx + dy * dy;
    if (!at && l2 === 1e-9) at = { x: dx, y: dy };
    else if (at && !over && l2 > 1e-9) over = { x: dx, y: dy };
  }
  if (!at || !over) throw new Error('combat dump: no segment with l2 exactly 1e-9');
  ends.push(at, over);
  const out: unknown[] = [];
  const a = { x: 0, y: 0 };
  for (const b of ends) {
    for (const p of [
      { x: b.x * 10, y: b.y * 10 },
      { x: b.x * 0.5, y: b.y * 0.5 },
      { x: -b.x * 3, y: -b.y * 3 },
      { x: b.x * 0.5 - b.y * 4, y: b.y * 0.5 + b.x * 4 },
    ]) {
      out.push([d(p.x), d(p.y), d(a.x), d(a.y), d(b.x), d(b.y), d(distToSegment(p, a, b))]);
    }
  }
  return out;
}

/**
 * clearWay's rows on FIELD whose start is not clear for his body (clearWay never looks at `a`, only every LANE_STEP
 * after it and `b`): beside the left wall and just under the middle wall's top, going away from them, one shorter than
 * a LANE_STEP and one of no length.
 */
function clearWayEdges(map: GameMap): unknown[] {
  const out: unknown[] = [];
  for (const [a, b] of [
    [{ x: 1.2, y: 3.5 }, { x: 4.2, y: 3.5 }],
    [{ x: 1.2, y: 3.5 }, { x: 1.4, y: 3.5 }],
    [{ x: 11.5, y: 4.75 }, { x: 11.5, y: 1.5 }],
    [{ x: 1.2, y: 3.5 }, { x: 1.2, y: 3.5 }],
  ] as const) {
    if (clearAt(map, a.x, a.y, C.BODY)) throw new Error('combat dump: a clearWay edge row starts clear');
    out.push([d(a.x), d(a.y), d(b.x), d(b.y), b01(clearWay(map, a, b))]);
  }
  return out;
}

/** A small map with no border (none of the game's stages is walkable on its left column): clearAt round its edges. */
const OPEN_ROWS = ['S...', '....', '...E'];

/**
 * clearWay with its step point written a + (b - a) * (s / d), and laneThrough with its step point written
 * from + (aim - from) * s / d: not the TS, only a search aid that finds the rows where the TS's order of the
 * arithmetic shows (a step point an ulp or two from the edge of the void round the open map).
 */
function clearWayAlt(map: GameMap, a: Point, b: Point): boolean {
  const dd = Math.hypot(b.x - a.x, b.y - a.y);
  for (let s = C.LANE_STEP; s < dd; s += C.LANE_STEP) {
    if (!clearAt(map, a.x + (b.x - a.x) * (s / dd), a.y + (b.y - a.y) * (s / dd), C.BODY)) return false;
  }
  return clearAt(map, b.x, b.y, C.BODY);
}

/** clearWay looking at the step s === d too (`s <= d`): the foil of the rows where its `s < d` shows. */
function clearWayLe(map: GameMap, a: Point, b: Point): boolean {
  const dd = Math.hypot(b.x - a.x, b.y - a.y);
  for (let s = C.LANE_STEP; s <= dd; s += C.LANE_STEP) {
    if (!clearAt(map, a.x + ((b.x - a.x) * s) / dd, a.y + ((b.y - a.y) * s) / dd, C.BODY)) return false;
  }
  return clearAt(map, b.x, b.y, C.BODY);
}

function laneThroughAlt(map: GameMap, from: Point, aim: Point): Lane | null {
  const dx = aim.x - from.x;
  const dy = aim.y - from.y;
  const dd = Math.hypot(dx, dy);
  if (dd < 1e-3) return null;
  const ux = dx / dd;
  const uy = dy / dd;
  const full = dd + C.OVERSHOOT;
  let clear = 0;
  for (let s = C.LANE_STEP; s <= full + 1e-9; s += C.LANE_STEP) {
    if (!clearAt(map, from.x + (dx * s) / dd, from.y + (dy * s) / dd, C.BODY)) break;
    clear = s;
  }
  if (clear < dd + C.CONTACT) return null;
  return { from: { x: from.x, y: from.y }, to: { x: from.x + ux * clear, y: from.y + uy * clear } };
}

const sameLane = (p: Lane | null, q: Lane | null): boolean =>
  p === null || q === null ? p === q : p.from.x === q.from.x && p.from.y === q.from.y && p.to.x === q.to.x && p.to.y === q.to.y;

function openEdges(): unknown {
  const map = new GameMap({ def: { id: 'open' } as never, ...parseAsciiMap(OPEN_ROWS) });
  const rows: unknown[] = [];
  for (let k = 0; k < 4; k++) {
    for (const [x, y] of [[-0.5, k % 3 + 0.5], [-1e-9, k % 3 + 0.25], [k + 0.5, -0.5], [k + 0.25, -1e-9], [k + 0.5, 1.5], [4 + 1e-9, k % 3 + 0.5]] as const) {
      for (const r of [0, C.BODY]) rows.push([d(x), d(y), d(r), b01(clearAt(map, x, y, r))]);
    }
  }
  // The edge of the void on the left: the least x where a body of radius BODY stands on the middle row.
  const y = 1.5;
  let edge: number = C.BODY;
  while (clearAt(map, step(edge, -1), y, C.BODY)) edge = step(edge, -1);
  while (!clearAt(map, edge, y, C.BODY)) edge = step(edge, 1);
  // clearWay going east from beside the void, its first step on the edge (a is never looked at).
  const ways: unknown[] = [];
  let found = 0;
  search: for (let k = -64; k <= 64; k++) {
    const ax = step(edge - C.LANE_STEP, k);
    for (let n = 0; n < 400; n++) {
      const a = { x: ax, y };
      const b = { x: ax + 1.5 + n * 0.0037, y };
      if (clearWay(map, a, b) !== clearWayAlt(map, a, b)) {
        ways.push([d(a.x), d(a.y), d(b.x), d(b.y), b01(clearWay(map, a, b))]);
        if (++found === 3) break search;
        break;
      }
    }
  }
  if (found === 0) throw new Error('combat dump: no clearWay row where the order of its arithmetic shows');
  // clearWay exactly 1 long (a whole number of LANE_STEPs) ending on the edge, from the south-east: its last step
  // (s === d, never looked at) lands an ulp past the edge, into the void, while b itself is clear.
  found = 0;
  const end = { x: edge, y };
  search: for (let i = -60; i <= 60; i++) {
    for (let j = -60; j <= 60; j++) {
      const a = { x: step(edge + 0.6, i), y: step(0.7, j) };
      if (Math.hypot(end.x - a.x, end.y - a.y) !== 1 || clearWay(map, a, end) === clearWayLe(map, a, end)) continue;
      ways.push([d(a.x), d(a.y), d(end.x), d(end.y), b01(clearWay(map, a, end))]);
      if (++found === 2) break search;
    }
  }
  if (found === 0) throw new Error('combat dump: no clearWay row where its `s < d` shows');
  // laneThrough going west (a little north: along an axis both orders give the same point) towards the void, its step
  // s on the edge, the aim close enough for a lane that ends there.
  const lanes: unknown[] = [];
  found = 0;
  search: for (const s of [0.75, 1.25, 1.75, 2.25]) {
    for (let n = 0; n < 120; n++) {
      const th = 0.01 + n * 4e-4;
      const c = Math.cos(th);
      const sn = Math.sin(th);
      const m = Math.min(0.12, s - 0.62);
      for (let k = -16; k <= 16; k++) {
        const from = { x: step(edge + s * c, k), y };
        const aim = { x: from.x - c * m, y: y - sn * m };
        const lane = laneThrough(map, from, aim);
        if (!sameLane(lane, laneThroughAlt(map, from, aim))) {
          lanes.push([d(from.x), d(from.y), d(aim.x), d(aim.y), laneOut(lane)]);
          if (++found === 4) break search;
          break;
        }
      }
    }
  }
  if (found === 0) throw new Error('combat dump: no laneThrough row where the order of its arithmetic shows');
  return { rows: OPEN_ROWS, clearAt: rows, clearWay: ways, laneThrough: lanes };
}

function lanes(name: string, map: GameMap, seed: number, edges = false): Fixture {
  const cases: Record<string, unknown> = {
    width: map.width,
    height: map.height,
    clearAt: clearAts(inputs(seed), map),
    clearWay: clearWays(inputs(seed + 1), map),
    laneThrough: laneThroughs(inputs(seed + 2), map),
    cutOff: cutOffs(inputs(seed + 3), map),
  };
  if (edges) {
    (cases.clearWay as unknown[]).push(...clearWayEdges(map));
    (cases.laneThrough as unknown[]).push(...laneThroughEdges(map));
    (cases.cutOff as unknown[]).push(...cutOffEdges(inputs(seed + 4), map));
    cases.inLaneEdges = inLaneEdges();
    cases.segEdges = segEdges();
    cases.openEdges = openEdges();
  }
  return fixture(AREA, `lanes_${name}`, CUT_SOURCE, cases);
}

function storyMap(key: 'neighborhood' | 'farms' | 'venice'): GameMap {
  const def: StoryMap = STORY_MAPS[key];
  return new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
}

// --- rush -------------------------------------------------------------------------------------------------------------

/** The traces' lanes: the TS test's LANE, a diagonal, a short one, a lane of no length, one going west. */
const LANES: Lane[] = [
  { from: { x: 2, y: 3 }, to: { x: 9, y: 3 } },
  { from: { x: 4.5, y: 2.5 }, to: { x: 8.75, y: 7.25 } },
  { from: { x: 3, y: 3 }, to: { x: 3.5, y: 3.25 } },
  { from: { x: 4, y: 4 }, to: { x: 4, y: 4 } },
  { from: { x: 12.3, y: 6.1 }, to: { x: 5.05, y: 5.9 } },
  { from: { x: 4, y: 4 }, to: { x: 4, y: 4 + 2 ** -31 } },
];

/**
 * A step at which the stall's threshold, C.STALL * C.SPEED * dt in the TS's order, is under C.STALL * (C.SPEED * dt):
 * a run that moves exactly the threshold is not stalled, and would be if the product were taken in the other order.
 */
const STALL_DT = ((): number => {
  for (let k = 0; k < 100000; k++) {
    const dt = DT + k * 2 ** -40;
    if (C.STALL * C.SPEED * dt < C.STALL * (C.SPEED * dt)) return dt;
  }
  throw new Error('combat dump: no step where the stall threshold rounds apart');
})();

/**
 * The scripted trace (the first): every boundary of stepRush and rushContact met exactly. Each step [dt, dist,
 * engaged, lane k, moved, arrived, act, a, b, c] as the random traces' inputs, `dt` given as 'rest' to step by the
 * rush's own t (it ends exactly then); the action 'still' moves nothing and 'edge' exactly the stall's threshold
 * (both written as no action, their `moved` stored), 'contact' tries rushContact(r, a, b) before the step, in any
 * phase.
 */
const SCRIPT: ReadonlyArray<readonly [number | 'rest', number, number, boolean, string, number, number]> = [
  // [dt, dist, lane k, arrived, act, a (contact dist), b (ahead)]: c = 0 (no block), engaged, moved SPEED * dt.
  [DT, C.MIN, 0, false, '', 0, 0], // run-up at MIN exactly
  ['rest', 3, 0, false, '', 0, 0], // the run-up ends exactly: run
  [DT, 3, 0, false, 'contact', C.CONTACT, 0], // contact at CONTACT exactly
  ['rest', 3, 0, false, '', 0, 0], // the run's time ends exactly: done
  [C.COOLDOWN, C.MAX, 1, false, '', 0, 0], // ready runs out at once, MAX exactly: run-up
  ['rest', 3, 1, false, '', 0, 0], // run
  [C.STALL_GRACE, 3, 1, false, 'still', 0, 0], // ran exactly STALL_GRACE, no way made: not yet stalled
  [DT, 3, 1, false, 'contact', 0.2, -C.BODY], // contact BODY behind exactly
  [STALL_DT, 3, 1, false, 'edge', 0, 0], // moved exactly the stall's threshold: not stalled
  [DT, 3, 1, true, '', 0, 0], // done
  [C.COOLDOWN, 3, 2, false, '', 0, 0], // run-up
  [DT, 3, 2, false, 'contact', 0.2, 0], // no contact in the run-up
  ['rest', 3, 2, false, '', 0, 0], // run
  [DT, 3, 2, true, '', 0, 0], // missed: winded
  [DT, 3, 2, false, 'contact', 0.2, 0], // no contact while winded
  ['rest', 3, 2, false, '', 0, 0], // winded ends exactly: recovered
  [C.COOLDOWN, 3, 5, false, '', 0, 0], // run-up on the tiny lane
  ['rest', 3, 5, false, '', 0, 0], // run: its time is its length / SPEED + RUN_SLACK
  [DT, 3, 5, false, '', 0, 0],
  ['rest', 3, 5, false, '', 0, 0], // missed
];

function scriptedRush(): unknown {
  const f = newFoe(4);
  const r = newRush();
  f.rush = r;
  r.t = 0;
  let asked = 0;
  const rows: unknown[] = [];
  for (const [when, dist, laneK, arrived, what, a, b] of SCRIPT) {
    const dt = when === 'rest' ? r.t : when;
    const moved = what === 'still' ? 0 : what === 'edge' ? C.STALL * C.SPEED * dt : C.SPEED * dt;
    const act = what === 'still' || what === 'edge' ? '' : what;
    let contact: unknown = null;
    if (act === 'contact') contact = b01(rushContact(r, a, b));
    const input = {
      dt,
      dist,
      engaged: true,
      lane: () => {
        asked++;
        return LANES[laneK]!;
      },
      moved,
      arrived,
    };
    let evF = '';
    let evR = '';
    if (!f.routed) {
      if (r.phase !== 'ready') evR = stepRush(r, f, input);
      else {
        evF = stepFoe(f, dt, dist);
        if (evF === 'none') evR = stepRush(r, f, input);
      }
    }
    rows.push([
      d(dt), d(dist), 1, laneK, d(moved), b01(arrived), act, act === 'contact' ? d(a) : null, act === 'contact' ? d(b) : null, act === 'contact' ? 0 : null,
      evF, evR, contact, asked, r.phase, d(r.t), b01(r.landed), d(r.ran), d(f.stun), d(f.cooldown), d(f.windup), d(f.hp), b01(f.routed), LANES.indexOf(r.lane),
    ]);
  }
  return { hp: d(f.maxHp), first: 0, rows };
}

/** A fresh newRush(): its fields, and rushDue at (3, 4) from a runner at (1, 1) on its lane of no length. */
function freshRush(): unknown {
  const r = newRush();
  return { phase: r.phase, t: d(r.t), lane: laneOut(r.lane), landed: b01(r.landed), ran: d(r.ran), due: d(rushDue(r, 3, 4, { x: 1, y: 1 })) };
}

function rush(): unknown[] {
  const out: unknown[] = [scriptedRush()];
  for (let n = 0; n < RUSH_TRACES; n++) {
    const next = inputs(9301 + n);
    const f = newFoe(n === 0 ? 2 : n === 5 ? 3 : 4);
    const r = newRush();
    f.rush = r;
    if (n % 2 === 1) r.t = 0;
    let dist = 3;
    let engaged = true;
    let laneK = n === 3 ? -1 : n % LANES.length;
    let stall = 0;
    let asked = 0;
    const rows: unknown[] = [];
    for (let k = 0; k < RUSH_STEPS; k++) {
      // Longer steps than the game's mostly: a whole cut-off (2.8 s ready, the run-up, the run, winded) in a few dozen.
      const e = next();
      const dt = e < 0.3 ? DT : e < 0.55 ? 0.05 : e < 0.85 ? 0.1 : e < 0.88 ? 0 : e < 0.95 ? next() * 0.3 : pick(next, SPECIAL_DT);
      // His distance wanders round 3.2 tiles (now and then a threshold exactly); engaged mostly; a lane mostly.
      const g = next();
      if (g < 0.05) dist = pick(next, [C.MIN, C.MAX, (C.MIN + C.MAX) / 2, COMBAT.FOE.ATTACK_RANGE, C.MAX + 1e-9]);
      else dist = Math.min(7, Math.max(0, dist + (3.2 - dist) * 0.1 + (next() - 0.5) * 0.6));
      if (next() < (engaged ? 0.015 : 0.1)) engaged = !engaged;
      if (next() < 0.05) laneK = next() < 0.2 ? -1 : Math.floor(next() * LANES.length);
      if (stall === 0 && next() < 0.04) stall = 1 + Math.floor(next() * 8);
      let moved = C.SPEED * dt;
      if (stall > 0) {
        stall--;
        const s = next();
        moved = s < 0.4 ? 0 : s < 0.6 ? C.STALL * C.SPEED * dt : next() * 1.2 * C.STALL * C.SPEED * dt;
      }
      const arrived = next() < (r.phase === 'run' ? 0.15 : 0.01);
      // The action, before the step.
      let act = '';
      let a: unknown = null;
      let b: unknown = null;
      let c: unknown = null;
      let contact: unknown = null;
      const h = next();
      // A stagger more often in a run-up or a run (to break them off).
      const busy = r.phase === 'windup' || r.phase === 'run' ? 0.025 : 0.01;
      if (h < 0.005) {
        act = 'bark';
        damageFoe(f, COMBAT.BARK.DAMAGE, COMBAT.BARK.STUN, false);
      } else if (h < 0.008) {
        act = 'sword';
        damageFoe(f, COMBAT.SWORD.DAMAGE, COMBAT.SWORD.STUN);
      } else if (h < 0.008 + busy) {
        act = 'stagger';
        const stun = next() < 0.5 ? C.BLOCK_STUN : COMBAT.SHIELD.BLOCK_STUN;
        a = d(stun);
        staggerFoe(f, stun);
      } else if (r.phase === 'run' && h < 0.3) {
        act = 'contact';
        const cd = next() * 1;
        const ahead = -0.6 + next() * 1.6;
        const block = next() < 0.5;
        a = d(cd);
        b = d(ahead);
        c = b01(block);
        const hit = rushContact(r, cd, ahead);
        contact = b01(hit);
        if (hit && block) staggerFoe(f, C.BLOCK_STUN);
      }
      // The step, as combat.ts makes it.
      let evF = '';
      let evR = '';
      const k0 = laneK;
      const input = {
        dt,
        dist,
        engaged,
        lane: () => {
          asked++;
          return k0 < 0 ? null : LANES[k0]!;
        },
        moved,
        arrived,
      };
      if (!f.routed) {
        if (r.phase !== 'ready') evR = stepRush(r, f, input);
        else {
          evF = stepFoe(f, dt, dist);
          if (evF === 'none') evR = stepRush(r, f, input);
        }
      }
      rows.push([
        d(dt), d(dist), b01(engaged), laneK, d(moved), b01(arrived), act, a, b, c, evF, evR, contact, asked,
        r.phase, d(r.t), b01(r.landed), d(r.ran), d(f.stun), d(f.cooldown), d(f.windup), d(f.hp), b01(f.routed), LANES.indexOf(r.lane),
      ]);
    }
    out.push({ hp: d(f.maxHp), first: d(n % 2 === 1 ? 0 : C.FIRST), rows });
  }
  return out;
}

export function dump(): Fixture[] {
  const field = new GameMap({ def: { id: 't' } as never, ...parseAsciiMap(FIELD_ROWS) });
  return [
    fixture(AREA, 'foes', SOURCE, foes()),
    fixture(AREA, 'arcs', SOURCE, { groups: arcs(), shieldCos: d(Math.cos(COMBAT.SHIELD.HALF_ARC)), shield: shield() }),
    fixture(AREA, 'hearts', SOURCE, hearts()),
    lanes('field', field, 9401, true),
    lanes('neighborhood', storyMap('neighborhood'), 9411),
    lanes('farms', storyMap('farms'), 9421),
    lanes('venice', storyMap('venice'), 9431),
    fixture(AREA, 'rush', CUT_SOURCE, { lanes: LANES.map(laneOut), fresh: freshRush(), traces: rush() }),
  ];
}
