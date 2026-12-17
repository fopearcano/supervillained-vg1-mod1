/**
 * follow.ts's fixtures (godot/src/systems/story/follow.gd; godot/tests/unit/test_follow.gd), computed in the harness's
 * Chromium with src/systems/story/follow.ts. Only + - * /, the comparisons, Math.floor, Math.round, Math.min/max and
 * Math.hypot (V8's rule, JsMath.hypot its exact port) make them: every result is compared exactly.
 *
 * - `plan_3_4`: planFollow of 3.4's follow (content/campaign/chapters/ch3.ts: the bread seller past the guard's beat,
 *   `checkpoints` and `waitForGuards`) as followLeader's `plan` (helpers.ts, module-private: written out here, with
 *   its `watcherOf`) makes it on the real stage: a StoryScene over the page's game, the stage `lido` set at MARKET and
 *   the actors added as the scene's `call` adds them (the seller at '9', the guard g1 at GUARD_A walking his beat with
 *   his sight, Pierre), then the seller's start and the path's markers ('9', SEL, '8'). `fits` is the stage's rule
 *   (`circleBlocked` SPOT_ROOM, `World.hidesSpot` past the people, `screenOverlap` with a guard's figure at a point
 *   of his beat), recorded call by call: { points, watchers [{ beat, reach }], leaderBox, dogBox, posts [{ at, box }],
 *   calls [x, y, who, circleBlocked, hidesSpot, posts' overlap, answer] in the order planFollow asked, plan }. The
 *   test replays the calls (circleBlocked and hidesSpot as recorded, the overlap computed again) and compares the
 *   plan exactly. A waypoint is [x, y, along, src (null or the index), back (null or [x, y]), gate (null or
 *   { stretch [[x, y]...], watchers }), hurry (0/1)].
 * - `plans`: planFollow of every other followLeader of the chapters (unplanned: the path's points alone, as
 *   followLeader's `plan` calls it: every 0, behind 0, step 1, no watchers, no gates), each path's markers resolved on
 *   its stage, the start where the script puts the leader (2.3: Pierre beside the dog at the end of his charge, '6'
 *   + (1, -0.6), the one start not given by the script itself); and 3.4's path unplanned too:
 *   { sub, stage, points, plan }.
 * - `planned`: planFollow over PLANNED sampled cases (`inputs(9101)`): paths of 2 to 7 points (half the cases on the
 *   integer grid with axis-aligned legs, where a checkpoint's `along` ties a path point's and the comparator's second
 *   part decides; points repeated: zero-length legs), 0 to 3 watchers near the path (beats of 1 to 3 points, so
 *   stretches overlooked by several in another order than their indices), every/behind/step from EVERY, BEHIND,
 *   STEPS (the last LAST cases every 0.75 and step 1: half the spacing rounds to no sample), gates on or off, and
 *   `fits` none or one of FITS (rules of the point and who, recorded call by call as [x, y, who, answer]):
 *   { path, watchers, every, behind, step, gates, calls (null: no fits), plan }.
 * - `geometry`: distToBeat per beat { beat, rows [p, result] } (one-point beats, zero-length legs, points projecting
 *   on a leg's ends, points equidistant from two legs, an empty beat: Infinity); overlookedBy [p, watchers, result] (a
 *   reach exactly the distance and the double below); per path { path, lengths (pathLengths), rows: pointAlong
 *   [s, result] } (s at -1, 0, -0, every vertex's length and the doubles on either side, between, past the end; a path
 *   starting at -0, a last leg too short to add to the way's length, and paths whose last leg's end is not
 *   a + (b - a) in doubles); `boxes`, and screenOverlap { p, box, q, other (indices into `boxes`), rows [share,
 *   result] } (on the eighth grid, where the screen boxes are whole px: touching boxes and a share met exactly, shares
 *   0 and 0.25).
 * - `gate`: backTurned per stretch { stretch, rows [at, facing, reach, result] } (a point at exactly `reach`, a facing
 *   at right angles); nextTurn [prev (null or [away, awayFor]), away, dt, result]; per set of turns { turns, rows }:
 *   gateOpen [waited, fresh, maxWait, result] (awayFor exactly fresh, waited exactly maxWait, no turns, Infinity) and
 *   atGate [waited, close, dt, fresh, maxWait, [go, waited]]; lastCheckpoint { backs (1: a checkpoint), results (for reached -1 to backs.length + 1) }
 *   over the plans above and sampled lists.
 */
import { STORY } from '../../../src/config';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import { patrol } from '../../../src/content/campaign/chapters/helpers';
import { LIDO_PLACES as L, VENICE_PLACES } from '../../../src/content/maps/venicePlan';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import type { Rect } from '../../../src/core/math/depth';
import { CAST_BOX, type Actor, type Point } from '../../../src/entities/actor';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StoryHooks } from '../../../src/story/engine/storyScene';
import { newCampaign } from '../../../src/systems/campaign/rules';
import {
  atGate,
  backTurned,
  distToBeat,
  gateOpen,
  lastCheckpoint,
  nextTurn,
  overlookedBy,
  pathLengths,
  planFollow,
  pointAlong,
  screenOverlap,
  type FollowPlanOptions,
  type FollowWaypoint,
  type Pt,
  type Turn,
  type Watcher,
} from '../../../src/systems/story/follow';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'follow';
const SRC = 'src/systems/story/follow.ts';
const PLANNED = 70;
const LAST = 4;
const EVERY = [0, 3, 4.5, 6];
const BEHIND = [0, 1, 2.6, 3.3];
const STEPS = [0.25, 0.5, 1];

interface Sv {
  game: Game;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

const pt = (p: Pt) => [d(p.x), d(p.y)];
const box = (b: Rect) => [d(b.x), d(b.y), d(b.w), d(b.h)];
const wpOut = (w: FollowWaypoint) => [
  d(w.at.x),
  d(w.at.y),
  d(w.along),
  w.src,
  w.back ? pt(w.back) : null,
  w.gate ? { stretch: w.gate.stretch.map(pt), watchers: w.gate.watchers } : null,
  w.hurry ? 1 : 0,
];
const watcherOut = (w: Watcher) => ({ beat: w.beat.map(pt), reach: d(w.reach) });

/** The largest double below x (x finite and positive), and the smallest above. */
function nextDown(x: number): number {
  if (x === 0) return -Number.MIN_VALUE;
  const v = new DataView(new ArrayBuffer(8));
  v.setFloat64(0, x);
  v.setBigUint64(0, x > 0 ? v.getBigUint64(0) - 1n : v.getBigUint64(0) + 1n);
  return v.getFloat64(0);
}
function nextUp(x: number): number {
  return -nextDown(-x);
}

// ------------------------------------------------------------------ scenes

/** A scene over the page's game with a test chapter (never pushed, never entered): setStage only. */
function sceneOver(): StoryScene {
  const sub: SubLevelDef = { id: 'T.1', title: 'Test scene', happens: 'A TEST.', source: 'ADAPTATION', script: (): Step[] => [] };
  const chapter = {
    number: 3,
    title: 'Test level',
    intro: 'A TEST.',
    cast: 'NOBODY',
    theme: 'study',
    music: 'medieval',
    subLevels: [sub],
    professor: { text: 'A TEST.' },
  } as unknown as ChapterDef;
  const hooks: StoryHooks = { onFinished: () => undefined, onMenu: () => undefined };
  const scene = new StoryScene(sv().game, newCampaign(), chapter, sub, hooks);
  scene.resize(216, 400);
  return scene;
}

/** helpers.ts's `watcherOf` (module-private), written out. */
function watcherOf(a: Actor): Watcher {
  const b = a.behavior;
  const reach = a.sight!.range + STORY.LEAD.SIGHT_MARGIN;
  if (b.kind === 'patrol') return { beat: b.points, reach };
  if (b.kind === 'wander') return { beat: [b.center], reach: reach + b.radius };
  return { beat: [{ x: a.gx, y: a.gy }], reach };
}

function plan34(): Fixture {
  const scene = sceneOver();
  // ch3.ts, 3.4: the call before the follow.
  scene.setStage('lido', { at: L.MARKET });
  scene.addActor('seller', 'venetian', '9', { kind: 'idle', face: 'player' });
  const g = scene.addActor('g1', 'knight', L.GUARD_A, patrol(scene, [L.GUARD_A, L.GUARD_B], 1, 1.2));
  g.sight = { range: 3, halfAngle: 0.5 };
  scene.addActor('pierre', 'sbrimbrulonKnight', L.PIERRE_MARKET, { kind: 'idle', face: 'player' });
  const path: Array<string | Point> = ['9', ...L.SEL, '8'];
  // helpers.ts's `plan` (followLeader), with `fits` recorded.
  const a = scene.actor('seller');
  const LEAD = STORY.LEAD;
  const start = { x: a.gx, y: a.gy };
  const points = [start, ...path.map((m) => scene.marker(m))];
  const guards = [...scene.actors.values()].filter((x) => x.sight && x !== a);
  const watchers = guards.map(watcherOf);
  const world = scene.world!;
  const people = [...scene.actors.values()];
  const posts = guards.flatMap((x, i) => watchers[i]!.beat.map((at) => ({ at, box: x.cullBox })));
  const calls: unknown[] = [];
  const fits = (p: Pt, who: 'leader' | 'dog') => {
    const b = who === 'leader' ? a.cullBox : CAST_BOX;
    // helpers.ts's rule (`!blocked && !hidden && !covered`), its three parts read apart (pure reads) to record them.
    const blocked = world.map.circleBlocked(p.x, p.y, STORY.SPOT_ROOM);
    const hidden = world.hidesSpot(p.x, p.y, b, people);
    const covered = posts.some((x) => screenOverlap(p, b, x.at, x.box, STORY.SPOT_HIDDEN));
    const answer = !blocked && !hidden && !covered;
    calls.push([d(p.x), d(p.y), who, blocked ? 1 : 0, hidden ? 1 : 0, covered ? 1 : 0, answer ? 1 : 0]);
    return answer;
  };
  const plan = planFollow(points, { every: LEAD.CHECKPOINT_EVERY, behind: LEAD.BEHIND, step: LEAD.STEP, watchers, gates: true, fits });
  const out = {
    bank: environmentArtBank(),
    points: points.map(pt),
    watchers: watchers.map(watcherOut),
    leaderBox: box(a.cullBox),
    dogBox: box(CAST_BOX),
    posts: posts.map((x) => ({ at: pt(x.at), box: box(x.box) })),
    calls,
    plan: plan.map(wpOut),
  };
  scene.exit();
  return fixture(AREA, 'plan_3_4', `${SRC} (planFollow), src/content/campaign/chapters/helpers.ts (followLeader's plan), ch3.ts (3.4)`, out);
}

/** The other follows: [sub, stage, the leader's start (a marker and an offset), the path]. */
const FOLLOWS: ReadonlyArray<readonly [string, string, string, number, number, ReadonlyArray<string | Point>]> = [
  ['1.2', 'study', 'S', -0.8, -0.6, ['3', '7']],
  ['2.3', 'road', '6', 1, -0.6, ['7', '8', '9']],
  ['3.1', 'venice', 'S', -0.8, -0.6, [...VENICE_PLACES.LEAD, '7']],
  ['3.4', 'lido', '9', 0, 0, ['9', ...L.SEL, '8']],
  ['5.2', 'zara', '2', 0, 0, ['4', '6']],
  ['6.3', 'island', 'S', -1, -0.6, ['5', '4', '6']],
  ['7.2', 'field', 'S', -0.6, -1, ['3', { x: 8.5, y: 12.5 }, '1']],
];

function plans(): Fixture {
  const out: unknown[] = [];
  for (const [sub, stage, from, ox, oy, path] of FOLLOWS) {
    const scene = sceneOver();
    scene.setStage(stage as never);
    const m = scene.marker(from);
    const start = ox === 0 && oy === 0 ? m : { x: m.x + ox, y: m.y + oy };
    const points = [start, ...path.map((p) => scene.marker(p))];
    const plan = planFollow(points, { every: 0, behind: 0, step: 1, watchers: [], gates: false });
    out.push({ sub, stage, points: points.map(pt), plan: plan.map(wpOut) });
    scene.exit();
  }
  return fixture(AREA, 'plans', `${SRC} (planFollow), the chapters' followLeader paths`, out);
}

// ------------------------------------------------------------------ sampled plans

/** `fits` rules of the point and who (FITS[k](p, who, a, b)). */
const FITS: ReadonlyArray<(p: Pt, who: 'leader' | 'dog', a: number, b: number) => boolean> = [
  (p, _who, a, b) => p.x > a || p.y < b,
  (p, who, a, b) => (who === 'leader' ? Math.floor(p.x * 4) + Math.floor(p.y * 4) !== Math.floor(a) : p.x + p.y > b),
  (p, who, a) => (who === 'dog' ? Math.hypot(p.x - a, p.y - a) > 3 : true),
  () => false,
];

function planned(): Fixture {
  const next = inputs(9101);
  const pick = <T>(xs: readonly T[]): T => xs[Math.floor(next() * xs.length)]!;
  const out: unknown[] = [];
  for (let c = 0; c < PLANNED; c++) {
    const grid = c % 2 === 0;
    const count = 2 + Math.floor(next() * 6);
    const path: Pt[] = [];
    let x = 5 + Math.floor(next() * 20);
    let y = 5 + Math.floor(next() * 20);
    path.push({ x: grid ? x : x + next(), y: grid ? y : y + next() });
    for (let k = 1; k < count; k++) {
      if (next() < 0.12) {
        path.push({ x: path[k - 1]!.x, y: path[k - 1]!.y });
        continue;
      }
      if (grid) {
        const len = 1 + Math.floor(next() * 9);
        const dir = Math.floor(next() * 4);
        x += dir === 0 ? len : dir === 1 ? -len : 0;
        y += dir === 2 ? len : dir === 3 ? -len : 0;
        path.push({ x, y });
      } else {
        path.push({ x: path[k - 1]!.x + (next() * 2 - 1) * 9, y: path[k - 1]!.y + (next() * 2 - 1) * 9 });
      }
    }
    const lengths = pathLengths(path);
    const total = lengths[lengths.length - 1]!;
    const watchers: Watcher[] = [];
    const nw = Math.floor(next() * 4);
    for (let w = 0; w < nw; w++) {
      const along = pointAlong(path, lengths, next() * total);
      const beatLen = 1 + Math.floor(next() * 3);
      const beat: Pt[] = [];
      const bx = along.x + (next() * 2 - 1) * 4;
      const by = along.y + (next() * 2 - 1) * 4;
      for (let b = 0; b < beatLen; b++) beat.push(grid ? { x: Math.round(bx) + b * 2, y: Math.round(by) } : { x: bx + next() * 3, y: by + next() * 3 });
      watchers.push({ beat, reach: grid ? 1 + Math.floor(next() * 8) / 2 : 1 + next() * 3 });
    }
    // The last LAST cases: checkpoints closer than a sample (every < step: half the spacing rounds to 0 samples, `gap`
    // kept at 1 sample).
    const last = c >= PLANNED - LAST;
    const every = last ? (pick(EVERY), 0.75) : pick(EVERY);
    const behind = pick(BEHIND);
    const step = last ? (pick(STEPS), 1) : pick(STEPS);
    const gates = next() < 0.7;
    const f = Math.floor(next() * (FITS.length + 2)) - 2;
    const fa = x + (next() * 2 - 1) * 4;
    const fb = y + (next() * 2 - 1) * 4;
    let calls: unknown[] | null = null;
    const o: FollowPlanOptions = { every, behind, step, watchers, gates };
    let opts: FollowPlanOptions = o;
    if (f >= 0) {
      const rule = FITS[f]!;
      const log: unknown[] = [];
      calls = log;
      opts = {
        ...o,
        fits: (p, who) => {
          const answer = rule(p, who, fa, fb);
          log.push([d(p.x), d(p.y), who, answer ? 1 : 0]);
          return answer;
        },
      };
    }
    const plan = planFollow(path, opts);
    out.push({ path: path.map(pt), watchers: watchers.map(watcherOut), every: d(every), behind: d(behind), step: d(step), gates, calls, plan: plan.map(wpOut) });
  }
  return fixture(AREA, 'planned', `${SRC} (planFollow)`, out);
}

// ------------------------------------------------------------------ geometry

function geometry(): Fixture {
  const next = inputs(9201);
  const r = (lo: number, hi: number) => lo + next() * (hi - lo);
  const half = (lo: number, hi: number) => Math.floor(r(lo, hi) * 2) / 2;
  // distToBeat
  const beats: Pt[][] = [
    [{ x: 0, y: 0 }],
    [{ x: 0, y: 0 }, { x: 0, y: 4 }],
    [{ x: 51.5, y: 30.5 }, { x: 51.5, y: 32.5 }],
    [{ x: 2, y: 2 }, { x: 2, y: 2 }],
    [{ x: 1, y: 1 }, { x: 5, y: 1 }, { x: 5, y: 1 }, { x: 5, y: 6 }],
    [{ x: 0, y: 0 }, { x: 4, y: 4 }, { x: 8, y: 0 }],
    [],
  ];
  for (let k = 0; k < 12; k++) {
    const n = 1 + Math.floor(next() * 4);
    const b: Pt[] = [];
    for (let j = 0; j < n; j++) b.push(k % 2 === 0 ? { x: half(0, 10), y: half(0, 10) } : { x: r(0, 10), y: r(0, 10) });
    beats.push(b);
  }
  const dist: unknown[] = [];
  for (const beat of beats) {
    const ps: Pt[] = [{ x: 0, y: 3 }, { x: 2, y: 1 }, { x: 0, y: 6 }, { x: 4, y: 2 }, { x: 3, y: 1 }, { x: -0, y: -0 }];
    for (const q of beat) ps.push({ x: q.x, y: q.y }, { x: q.x + 1, y: q.y }, { x: q.x, y: q.y - 2 });
    for (let k = 0; k < 10; k++) ps.push(k % 2 === 0 ? { x: half(-2, 12), y: half(-2, 12) } : { x: r(-2, 12), y: r(-2, 12) });
    dist.push({ beat: beat.map(pt), rows: ps.map((p) => [pt(p), d(distToBeat(p, beat))]) });
  }
  // overlookedBy
  const over: unknown[] = [];
  for (let k = 0; k < 40; k++) {
    const nw = Math.floor(next() * 4);
    const ws: Watcher[] = [];
    for (let w = 0; w < nw; w++) ws.push({ beat: beats[Math.floor(next() * beats.length)]!, reach: k % 2 === 0 ? half(0, 6) : r(0, 6) });
    const p = k % 2 === 0 ? { x: half(-2, 12), y: half(-2, 12) } : { x: r(-2, 12), y: r(-2, 12) };
    over.push([pt(p), ws.map(watcherOut), overlookedBy(p, ws)]);
    // A reach exactly the distance (in), and the double below (out), for the first watcher.
    if (ws.length > 0 && ws[0]!.beat.length > 0) {
      const dd = distToBeat(p, ws[0]!.beat);
      for (const reach of [dd, nextDown(dd)]) {
        const ws2 = [{ beat: ws[0]!.beat, reach }, ...ws.slice(1)];
        over.push([pt(p), ws2.map(watcherOut), overlookedBy(p, ws2)]);
      }
    }
  }
  over.push([pt(L.GUARD_A), [], overlookedBy(L.GUARD_A, [])]);
  // pathLengths and pointAlong
  const paths: Pt[][] = [
    [{ x: 0, y: 0 }, { x: 4, y: 0 }, { x: 4, y: 3 }],
    [{ x: 58.5, y: 30.5 }, { x: 58.5, y: 30.5 }, ...L.SEL, { x: 35.5, y: 22.5 }],
    [{ x: 3, y: 3 }],
    [{ x: 1, y: 1 }, { x: 1, y: 1 }],
    [{ x: 1, y: 1 }, { x: 2, y: 2 }, { x: 2, y: 2 }, { x: 5, y: 6 }, { x: 5, y: 6 }],
    // Starting at -0: the start is copied (s <= 0), not walked from (0 + -0 would give +0).
    [{ x: -0, y: -0 }, { x: 4, y: 0 }, { x: 4, y: 3 }],
    // A last leg shorter than half an ulp of the way before it: its length adds nothing (l = 0), yet its end is
    // another point (t = 1 walks to it).
    [{ x: 0, y: 0 }, { x: 40, y: 0 }, { x: 40, y: 1e-20 }],
  ];
  // A last leg whose end is not a + (b - a) in doubles: past the end the walk gives a + (b - a), not the end itself.
  // (The input stream's numbers have 32 bits: their differences are exact. Square roots have all 53.)
  for (let found = 0, tries = 0; found < 2; tries++) {
    if (tries > 100000) throw new Error('follow dump: no last leg found');
    const a = { x: Math.sqrt(150 + next() * 250), y: Math.sqrt(150 + next() * 250) };
    const b = { x: Math.sqrt(next() * 40), y: Math.sqrt(next() * 40) };
    if (a.x + (b.x - a.x) * 1 !== b.x && a.y + (b.y - a.y) * 1 !== b.y) {
      paths.push([{ x: half(0, 20), y: half(0, 20) }, a, b]);
      found++;
    }
  }
  for (let k = 0; k < 10; k++) {
    const n = 2 + Math.floor(next() * 5);
    const p: Pt[] = [];
    for (let j = 0; j < n; j++) p.push(k % 2 === 0 ? { x: half(0, 20), y: half(0, 20) } : { x: r(0, 20), y: r(0, 20) });
    paths.push(p);
  }
  const along: unknown[] = [];
  for (const p of paths) {
    const l = pathLengths(p);
    const total = l[l.length - 1]!;
    const ss = [-1, 0, -0, total, total + 1, nextUp(total), Number.MIN_VALUE];
    for (const x of l) ss.push(x, nextDown(x), nextUp(x), x + 0.25);
    for (let k = 0; k < 6; k++) ss.push(next() * total);
    along.push({ path: p.map(pt), lengths: l.map(d), rows: ss.map((s) => [d(s), pt(pointAlong(p, l, s))]) });
  }
  // screenOverlap, on the eighth grid (whole screen px) and anywhere.
  const boxes: Rect[] = [CAST_BOX, { x: -16, y: -60, w: 32, h: 64 }, { x: -8, y: -16, w: 16, h: 16 }, { x: -20, y: -50, w: 40, h: 52 }];
  const shares = [0, 0.25, 0.5, 1, STORY.SPOT_HIDDEN, 0.0625];
  const overlap: unknown[] = [];
  const eighth = (lo: number, hi: number) => Math.floor(r(lo, hi) * 8) / 8;
  for (let k = 0; k < 160; k++) {
    const grid = k % 4 !== 3;
    const p = grid ? { x: eighth(5, 15), y: eighth(5, 15) } : { x: r(5, 15), y: r(5, 15) };
    const q = grid ? { x: p.x + eighth(-3, 3), y: p.y + eighth(-3, 3) } : { x: p.x + r(-3, 3), y: p.y + r(-3, 3) };
    const b = boxes[Math.floor(next() * boxes.length)]!;
    const o = boxes[Math.floor(next() * boxes.length)]!;
    // A share met exactly: the overlap's own area over the box's (both whole px on the grid; the boxes' areas powers of
    // two or not), and a share from the list.
    const a = { x: (p.x - p.y) * 16, y: (p.x + p.y) * 8 };
    const c = { x: (q.x - q.y) * 16, y: (q.x + q.y) * 8 };
    const w = Math.min(a.x + b.x + b.w, c.x + o.x + o.w) - Math.max(a.x + b.x, c.x + o.x);
    const h = Math.min(a.y + b.y + b.h, c.y + o.y + o.h) - Math.max(a.y + b.y, c.y + o.y);
    const all = [...shares, (w * h) / (b.w * b.h), nextUp((w * h) / (b.w * b.h))];
    overlap.push({ p: pt(p), box: boxes.indexOf(b), q: pt(q), other: boxes.indexOf(o), rows: all.map((share) => [d(share), screenOverlap(p, b, q, o, share)]) });
  }
  // Touching boxes: side by side and one above the other (w or h exactly 0).
  for (const [p, q] of [
    [{ x: 10, y: 10 }, { x: 11, y: 9 }],
    [{ x: 10, y: 10 }, { x: 12, y: 12 }],
    [{ x: 10, y: 10 }, { x: 10, y: 10 }],
  ] as const) {
    for (const b of boxes) {
      for (const o of boxes) {
        overlap.push({ p: pt(p), box: boxes.indexOf(b), q: pt(q), other: boxes.indexOf(o), rows: [0, 0.25].map((share) => [d(share), screenOverlap(p, b, q, o, share)]) });
      }
    }
  }
  return fixture(AREA, 'geometry', `${SRC} (distToBeat, overlookedBy, pathLengths, pointAlong, screenOverlap)`, { dist, over, along, boxes: boxes.map(box), overlap });
}

// ------------------------------------------------------------------ the gate

const turnOut = (t: Turn) => [t.away, d(t.awayFor)];

function gate(plans3: FollowWaypoint[][]): Fixture {
  const next = inputs(9301);
  const r = (lo: number, hi: number) => lo + next() * (hi - lo);
  // backTurned
  const back: unknown[] = [];
  const stretches: Pt[][] = [
    [{ x: 50, y: 28.5 }, { x: 51.5, y: 28.5 }, { x: 53, y: 28.5 }],
    [{ x: 3, y: 4 }],
    [{ x: 0, y: 5 }, { x: 5, y: 0 }, { x: -3, y: 4 }],
    [],
  ];
  const facings: Pt[] = [{ x: 0, y: -1 }, { x: 0, y: 1 }, { x: 1, y: 0 }, { x: -1, y: 0 }, { x: 0.6, y: 0.8 }, { x: -0.8, y: 0.6 }];
  for (const s of stretches) {
    const rows: unknown[] = [];
    for (const f of facings) {
      for (const from of [{ x: 0, y: 0 }, L.GUARD_A, { x: 51.5, y: 40 }, { x: 51.5, y: 25.5 }]) {
        for (const reach of [5, 3.5, nextDown(5), 100]) rows.push([pt(from), pt(f), d(reach), backTurned(from, f, s, reach)]);
      }
    }
    back.push({ stretch: s.map(pt), rows });
  }
  for (let k = 0; k < 60; k++) {
    const at = { x: r(0, 10), y: r(0, 10) };
    const a = r(0, Math.PI * 2);
    const f = { x: Math.cos(a), y: Math.sin(a) };
    const s: Pt[] = [];
    const n = Math.floor(next() * 6);
    for (let j = 0; j < n; j++) s.push({ x: r(0, 10), y: r(0, 10) });
    const reach = r(1, 8);
    back.push({ stretch: s.map(pt), rows: [[pt(at), pt(f), d(reach), backTurned(at, f, s, reach)]] });
  }
  // nextTurn
  const turn: unknown[] = [];
  const prevs: Array<Turn | undefined> = [undefined, { away: true, awayFor: Infinity }, { away: true, awayFor: 0 }, { away: true, awayFor: 0.4 }, { away: false, awayFor: 0 }, { away: false, awayFor: 3 }];
  for (const prev of prevs) for (const away of [false, true]) for (const dt of [1 / 60, 0, 0.5, 1e-9]) turn.push([prev ? turnOut(prev) : null, away, d(dt), turnOut(nextTurn(prev, away, dt))]);
  // A watched run of 400 steps: the turns as the leader sees them.
  let t: Turn | undefined;
  for (let k = 0; k < 400; k++) {
    const away = next() < (k % 100 < 50 ? 0.9 : 0.15);
    const dt = k % 37 === 0 ? 0 : 1 / 60;
    const prev = t;
    t = nextTurn(prev, away, dt);
    turn.push([prev ? turnOut(prev) : null, away, d(dt), turnOut(t)]);
  }
  // gateOpen and atGate
  const LEAD = STORY.LEAD;
  const turnSets: Turn[][] = [
    [],
    [{ away: true, awayFor: 0 }],
    [{ away: true, awayFor: LEAD.FRESH }],
    [{ away: true, awayFor: nextUp(LEAD.FRESH) }],
    [{ away: true, awayFor: Infinity }],
    [{ away: false, awayFor: 0 }],
    [{ away: true, awayFor: 0.1 }, { away: true, awayFor: 0.3 }],
    [{ away: true, awayFor: 0.1 }, { away: false, awayFor: 0 }],
    [{ away: true, awayFor: 0.6 }, { away: true, awayFor: 0.1 }],
  ];
  const open: unknown[] = [];
  const atg: unknown[] = [];
  for (const ts of turnSets) {
    const opens: unknown[] = [];
    const ats: unknown[] = [];
    for (const waited of [0, 1, LEAD.MAX_WAIT, nextDown(LEAD.MAX_WAIT), LEAD.MAX_WAIT + 5]) {
      for (const [fresh, maxWait] of [
        [LEAD.FRESH, LEAD.MAX_WAIT],
        [0, 0],
        [0.1, 1],
      ] as const) {
        opens.push([d(waited), d(fresh), d(maxWait), gateOpen(ts, waited, fresh, maxWait)]);
        for (const close of [false, true]) {
          for (const dt of [1 / 60, 0.5]) {
            const g = atGate(waited, ts, close, dt, fresh, maxWait);
            ats.push([d(waited), close, d(dt), d(fresh), d(maxWait), [g.go, d(g.waited)]]);
          }
        }
      }
    }
    open.push({ turns: ts.map(turnOut), rows: opens });
    atg.push({ turns: ts.map(turnOut), rows: ats });
  }
  // lastCheckpoint over the plans and sampled lists of checkpoints.
  const last: unknown[] = [];
  const lists: boolean[][] = plans3.map((p) => p.map((w) => !!w.back));
  lists.push([], [true], [false], [false, false, true, false], [true, true, true]);
  for (let k = 0; k < 10; k++) {
    const n = Math.floor(next() * 12);
    const l: boolean[] = [];
    for (let j = 0; j < n; j++) l.push(next() < 0.3);
    lists.push(l);
  }
  for (const l of lists) {
    const wps = l.map((b, k) => ({ at: { x: k, y: 0 }, along: k, src: b ? null : k, back: b ? { x: k - 1, y: 0 } : null, gate: null, hurry: false }) as FollowWaypoint);
    const results: number[] = [];
    for (let reached = -1; reached <= l.length + 1; reached++) results.push(lastCheckpoint(wps, reached));
    last.push({ backs: l.map((b) => (b ? 1 : 0)), results });
  }
  return fixture(AREA, 'gate', `${SRC} (backTurned, nextTurn, gateOpen, atGate, lastCheckpoint)`, { back, turn, open, at: atg, last });
}

export function dump(): Fixture[] {
  const p34 = plan34();
  const pl = plans();
  const pd = planned();
  // The plans whose checkpoints lastCheckpoint walks: 3.4's (as recorded) and the sampled ones, read back.
  const asPlans = [(p34.cases as { plan: unknown[][] }).plan, ...(pd.cases as Array<{ plan: unknown[][] }>).map((c) => c.plan)].map((p) =>
    p.map((w) => ({ back: w[4] }) as unknown as FollowWaypoint),
  );
  return [p34, pl, pd, geometry(), gate(asPlans)];
}
