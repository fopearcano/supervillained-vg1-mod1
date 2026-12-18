/**
 * The sacks' rules against the TS (godot/src/systems/story/sack_race.gd, SackRaceRules; godot/tests/unit/
 * test_sack_race.gd), computed in the harness's Chromium with src/systems/story/sackRace.ts. Everything is + - * /,
 * Math.hypot (V8's algorithm, exact in Godot too), Math.max and comparisons: exact. Numbers as `d` writes them (safe
 * integers plain, anything else "d:" bits).
 *
 * - `config`: { tuned: STORY.SACKS's entries in its key order, doors, paths, posts }: 7.9's real race (ch7's
 *   ASHES_SACKS: each path's points, its first point a door; the posts as the glue reads them, `ctx.marker(p.at)`: the
 *   pile is marker 0 of STORY_MAPS.burnedQuarter).
 * - `choose`: { lists, rows }: choosePath(lists[l], me, last, minStart) rows [l, me.x, me.y, last, minStart, result]: the
 *   real doors over a grid of `me` and every `last` (-1..8), minStart exactly a door's distance (and an ulp over), the
 *   test's doors along the x axis, ties of distance, one door, none, `me` NaN.
 * - `runs` and `made`: [{ name, cfg (entries), dt, doors, paths, posts, chases, every, ops, rows, end }]: a race stepped
 *   as the glue steps it, by a stand-in written here (the Godot test plays the same): at each step n (from 1),
 *   (1) when the runners move (op `move`), each running sack in order walks toward the next point of its path at
 *   runnerSpeed(k) * dt (`hypot`, a snap when the rest is <= the step, on to the next point; past the last: escaped);
 *   (2) `me` walks toward his target (op `to` x, y, v: a point; `chase` i, v: sack i where it is) at v * dt the same way
 *   (snapping onto it); (3) the step's ops in order: `me` x y (set), `stop` (no target), `place` i x y (a sack set
 *   there, as the glue copies a runner's place), `blow` kind (blowAt at me), `fall` (fall at me), `escape` i
 *   (escaped), `move` 0/1, `sprintLeft` i v and `lock` v (set by hand: the signed zeros); (4) stepSackRace(s, me,
 *   doors, posts, dt, cfg). A 'start' event gives its sack leg 1. `ops`
 *   are [step, op...]. A row [n, events, t, next, started, last, lock, declared, lost, runningCount, carried index (-1),
 *   sackRaceDone, oathKept, me.x, me.y, sacks, pilot] after the step, at every step with events or ops, every `every`
 *   steps and the last; an event [kind, sack index] plus `by` (stopped) or `post` (declared); a sack [run, path,
 *   where, x, y, sprintLeft, sprinted, runnerSpeed, leg]; `pilot` for each of `chases`: [calls (the sack indices
 *   `ahead` was handed), aim ([target.x, target.y, act, run] or null)], `ahead` the glue's (toward the runner's next
 *   point, min(d, runnerSpeed * PILOT_LEAD) on). `end` the last row. `runs`: STORY.SACKS at 1/60 s on 7.9's real
 *   doors, paths and posts and on the test's; `made`: made-up dyadic configs at 1/64 s, every row, the bounds met
 *   exactly (SPRINT_NEAR, TOUCH, PICKUP, DELIVER at each post, the break after the first post, REPICK's lock, the
 *   blows' reach, FIRST and EVERY on the clock, AT_ONCE, the sprint once, the farthest door, two sacks lying at one
 *   distance, Math.max(0, -0) on the lock and the sprint at dt 0).
 * - `done`: [[started, wheres (letters r l c d x: running lying carried declared lost), declared, RUNS, GOOD,
 *   sackRaceDone, oathKept]].
 * - `pilot`: [{ name, sacks, me, posts, chase, aheads, calls, aim }]: pilotAim over states made by hand; `ahead(k)`
 *   gives aheads[index of k] and notes the index in `calls`; the order of its cases, ties (the first wins), `chase`
 *   and BARK_RANGE * 0.9 met exactly.
 * - `throws`: { message, state }: stepSackRace with `me` NaN when a run is due (choosePath gives -1: `at.x` throws).
 */
import { STORY } from '../../../src/config';
import { ASHES_SACKS } from '../../../src/content/campaign/chapters/ch7';
import { STORY_MAPS } from '../../../src/content/maps/storyMaps';
import {
  blowAt,
  carriedSack,
  choosePath,
  escaped,
  fall,
  newSackRace,
  oathKept,
  pilotAim,
  runnerSpeed,
  runningCount,
  sackRaceDone,
  stepSackRace,
  type Pt,
  type Sack,
  type SackConfig,
  type SackEvent,
  type SackRaceState,
} from '../../../src/systems/story/sackRace';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { d, enc, fixture, type Fixture } from './_lib';

const AREA = 'sack_rules';
const SRC = 'src/systems/story/sackRace.ts';
const CFG: SackConfig = STORY.SACKS;
const DT = 1 / 60;
const DT64 = 1 / 64;

const entries = (o: object) => Object.entries(o).map(([k, v]) => [k, enc(v)]);
const xy = (p: Pt): unknown[] => [d(p.x), d(p.y)];

const view = new DataView(new ArrayBuffer(8));
/** The double just above x (x finite). */
function up(x: number): number {
  if (x === 0) return Number.MIN_VALUE;
  view.setFloat64(0, x);
  const b = view.getBigUint64(0);
  view.setBigUint64(0, x > 0 ? b + 1n : b - 1n);
  return view.getFloat64(0);
}

const dist = (a: Pt, b: Pt): number => Math.hypot(a.x - b.x, a.y - b.y);

// ---------------------------------------------------------------------------------------------------- 7.9's race

function realPosts(): Pt[] {
  const def = STORY_MAPS.burnedQuarter;
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  return ASHES_SACKS.posts.map((p) => {
    if (typeof p.at !== 'string') return p.at;
    const m = level.markers[p.at]!;
    return { x: m.i + 0.5, y: m.j + 0.5 };
  });
}
const REAL_PATHS: Pt[][] = ASHES_SACKS.paths.map((p) => p.map((q) => ({ x: q.x, y: q.y })));
const REAL_DOORS: Pt[] = REAL_PATHS.map((p) => p[0]!);
const REAL_POSTS: Pt[] = realPosts();

/** The test's doors and post (tests/sackRace.test.ts), with paths of its own for the runners. */
const TEST_DOORS: Pt[] = [
  { x: 0, y: 0 },
  { x: 20, y: 0 },
  { x: 40, y: 0 },
];
const TEST_PATHS: Pt[][] = [
  [{ x: 0, y: 0 }, { x: 0, y: 24 }, { x: 30, y: 24 }],
  [{ x: 20, y: 0 }, { x: 20, y: 24 }, { x: 44, y: 24 }],
  [{ x: 40, y: 0 }, { x: 40, y: 30 }],
];
const TEST_POSTS: Pt[] = [{ x: 0, y: 30 }];

function config(): unknown {
  return { tuned: entries(CFG), doors: REAL_DOORS.map(xy), paths: REAL_PATHS.map((p) => p.map(xy)), posts: REAL_POSTS.map(xy) };
}

// ---------------------------------------------------------------------------------------------------- choosePath

function choose(): unknown {
  const lists: Pt[][] = [
    REAL_DOORS,
    TEST_DOORS,
    [{ x: 5, y: 5 }],
    [
      { x: 0, y: 0 },
      { x: 10, y: 0 },
    ],
    [],
    [
      { x: 0, y: 0 },
      { x: 20, y: 0 },
      { x: 0, y: 20 },
      { x: 20, y: 20 },
    ],
  ];
  const rows: unknown[] = [];
  const add = (l: number, me: Pt, last: number, minStart: number) =>
    rows.push([l, d(me.x), d(me.y), last, d(minStart), choosePath(lists[l]!, me, last, minStart)]);
  // The real doors over the burned quarter, every `last`.
  for (const x of [0.5, 8.5, 15, 22.5, 30, 44.5, 52]) {
    for (const y of [1.5, 9.5, 16.5, 25.5, 33.5, 41.5, 48.5]) {
      for (let last = -1; last <= 8; last++) {
        for (const ms of [CFG.MIN_START, 50]) add(0, { x, y }, last, ms);
      }
    }
  }
  // minStart exactly a door's distance, and an ulp over it (`d >= minStart`).
  const spots: Pt[] = [REAL_POSTS[0]!, { x: 22.5, y: 20.5 }, { x: 40.5, y: 45.5 }, { x: 8.5, y: 12 }, { x: 30.25, y: 9.5 }];
  for (const me of spots) {
    REAL_DOORS.forEach((door, k) => {
      const dd = dist(door, me);
      for (const last of [-1, k]) {
        add(0, me, last, dd);
        add(0, me, last, up(dd));
      }
    });
  }
  // The test's doors along the x axis.
  for (let k = 0; k <= 24; k++) {
    const me = { x: -10 + k * 2.5, y: 0 };
    for (let last = -1; last <= 3; last++) for (const ms of [CFG.MIN_START, 0, 10, 20, 50]) add(1, me, last, ms);
  }
  // One door (never skipped, even when it was the last), two, none.
  for (const me of [{ x: 5, y: 5 }, { x: 6, y: 5 }, { x: 50, y: 50 }]) {
    for (const last of [-1, 0, 1]) {
      for (const ms of [0, CFG.MIN_START, 1000]) {
        add(2, me, last, ms);
        add(3, me, last, ms);
        add(4, me, last, ms);
      }
    }
  }
  // Ties of distance: the first wins, near or far.
  for (const me of [{ x: 10, y: 10 }, { x: 10, y: 0 }, { x: 0, y: 10 }, { x: 10, y: 30 }, { x: -10, y: 10 }]) {
    for (let last = -1; last <= 3; last++) for (const ms of [0, CFG.MIN_START, 11, 1000]) add(5, me, last, ms);
  }
  // NaN: no door nearer, none farther.
  for (const last of [-1, 0]) {
    add(0, { x: NaN, y: 3 }, last, CFG.MIN_START);
    add(1, { x: 3, y: NaN }, last, 0);
  }
  return { lists: lists.map((l) => l.map(xy)), rows };
}

// ---------------------------------------------------------------------------------------------------- the runs

type Op =
  | ['me', number, number]
  | ['to', number, number, number]
  | ['chase', number, number]
  | ['stop']
  | ['place', number, number, number]
  | ['blow', 'bark' | 'sword']
  | ['fall']
  | ['escape', number]
  | ['move', number]
  | ['sprintLeft', number, number]
  | ['lock', number];

interface Race {
  s: SackRaceState;
  me: Pt;
  legs: number[];
  moving: boolean;
  target: null | { kind: 'to'; x: number; y: number; v: number } | { kind: 'chase'; i: number; v: number };
}

interface RunDef {
  name: string;
  cfg: SackConfig;
  dt: number;
  doors: Pt[];
  paths: Pt[][];
  posts: Pt[];
  chases: number[];
  every: number;
  steps: number;
  /** The step's ops, decided on the race as it stands before the step (after the movers). */
  script: (n: number, r: Race) => Op[];
  /** Stop after this step when it holds. */
  stopWhen?: (r: Race) => boolean;
}

const LETTER: Record<string, string> = { running: 'r', lying: 'l', carried: 'c', declared: 'd', lost: 'x' };

function encEvents(s: SackRaceState, ev: SackEvent[]): unknown[] {
  return ev.map((e) => {
    const out: unknown[] = [e.kind, s.sacks.indexOf(e.sack)];
    if (e.kind === 'stopped') out.push(e.by);
    if (e.kind === 'declared') out.push(e.post);
    return out;
  });
}

/** The glue's `ahead` (story/walk/sackRace.ts, pilot) with the stand-in's legs for the runner's `to`. */
function aheadOf(r: Race, def: RunDef, calls: number[]): (k: Sack) => Pt {
  return (k: Sack): Pt => {
    const i = r.s.sacks.indexOf(k);
    calls.push(i);
    const to = def.paths[k.path]?.[r.legs[i]!] ?? null;
    if (!to) return { x: k.x, y: k.y };
    const dd = Math.hypot(to.x - k.x, to.y - k.y);
    const lead = Math.min(dd, runnerSpeed(k, def.cfg) * def.cfg.PILOT_LEAD);
    return dd > 0 ? { x: k.x + ((to.x - k.x) / dd) * lead, y: k.y + ((to.y - k.y) / dd) * lead } : { x: k.x, y: k.y };
  };
}

function row(n: number, ev: SackEvent[], r: Race, def: RunDef): unknown[] {
  const s = r.s;
  const held = carriedSack(s);
  const sacks = s.sacks.map((k, i) => [k.run, k.path, k.where, d(k.x), d(k.y), d(k.sprintLeft), k.sprinted, d(runnerSpeed(k, def.cfg)), r.legs[i]]);
  const pilot = def.chases.map((chase) => {
    const calls: number[] = [];
    const aim = pilotAim(s, r.me, def.posts, aheadOf(r, def, calls), chase, def.cfg);
    return [calls, aim ? [d(aim.target.x), d(aim.target.y), aim.act, aim.run] : null];
  });
  return [
    n,
    encEvents(s, ev),
    d(s.t),
    d(s.next),
    s.started,
    s.last,
    d(s.lock),
    s.declared,
    s.lost,
    runningCount(s),
    held ? s.sacks.indexOf(held) : -1,
    sackRaceDone(s, def.cfg),
    oathKept(s, def.cfg),
    d(r.me.x),
    d(r.me.y),
    sacks,
    pilot,
  ];
}

/** Toward (x, y) at `step` a call: the point itself when it is that near. */
function toward(p: Pt, x: number, y: number, step: number): void {
  const dx = x - p.x;
  const dy = y - p.y;
  const l = Math.hypot(dx, dy);
  if (l <= step) {
    p.x = x;
    p.y = y;
  } else {
    p.x += (dx / l) * step;
    p.y += (dy / l) * step;
  }
}

function play(def: RunDef): unknown {
  const r: Race = { s: newSackRace(def.cfg), me: { x: 0, y: 0 }, legs: [], moving: false, target: null };
  const ops: unknown[] = [];
  const rows: unknown[] = [];
  let last: unknown[] = [];
  for (let n = 1; n <= def.steps; n++) {
    const ev: SackEvent[] = [];
    const s = r.s;
    // (1) The runners.
    if (r.moving) {
      for (let i = 0; i < s.sacks.length; i++) {
        const k = s.sacks[i]!;
        if (k.where !== 'running') continue;
        const path = def.paths[k.path]!;
        const to = path[r.legs[i]!]!;
        const dx = to.x - k.x;
        const dy = to.y - k.y;
        const l = Math.hypot(dx, dy);
        const st = runnerSpeed(k, def.cfg) * def.dt;
        if (l <= st) {
          k.x = to.x;
          k.y = to.y;
          r.legs[i]!++;
          if (r.legs[i]! >= path.length) ev.push(...escaped(s, k));
        } else {
          k.x += (dx / l) * st;
          k.y += (dy / l) * st;
        }
      }
    }
    // (2) Him.
    const tg = r.target;
    if (tg) {
      if (tg.kind === 'to') toward(r.me, tg.x, tg.y, tg.v * def.dt);
      else {
        const k = s.sacks[tg.i]!;
        toward(r.me, k.x, k.y, tg.v * def.dt);
      }
    }
    // (3) The step's ops.
    const these = def.script(n, r);
    for (const op of these) {
      ops.push([n, ...op.map((x) => (typeof x === 'number' ? d(x) : x))]);
      switch (op[0]) {
        case 'me':
          r.me = { x: op[1], y: op[2] };
          break;
        case 'to':
          r.target = { kind: 'to', x: op[1], y: op[2], v: op[3] };
          break;
        case 'chase':
          r.target = { kind: 'chase', i: op[1], v: op[2] };
          break;
        case 'stop':
          r.target = null;
          break;
        case 'place':
          s.sacks[op[1]]!.x = op[2];
          s.sacks[op[1]]!.y = op[3];
          break;
        case 'blow':
          ev.push(...blowAt(s, r.me, op[1], def.cfg));
          break;
        case 'fall':
          ev.push(...fall(s, r.me, def.cfg));
          break;
        case 'escape':
          ev.push(...escaped(s, s.sacks[op[1]]!));
          break;
        case 'move':
          r.moving = op[1] !== 0;
          break;
        case 'sprintLeft':
          s.sacks[op[1]]!.sprintLeft = op[2];
          break;
        case 'lock':
          s.lock = op[1];
          break;
      }
    }
    // (4) The step.
    const got = stepSackRace(s, r.me, def.doors, def.posts, def.dt, def.cfg);
    for (const e of got) if (e.kind === 'start') r.legs.push(1);
    ev.push(...got);
    const done = n === def.steps || (def.stopWhen?.(r) ?? false);
    last = row(n, ev, r, def);
    if (ev.length || these.length || n % def.every === 0 || done) rows.push(last);
    if (done) break;
  }
  return {
    name: def.name,
    cfg: entries(def.cfg),
    dt: d(def.dt),
    doors: def.doors.map(xy),
    paths: def.paths.map((p) => p.map(xy)),
    posts: def.posts.map(xy),
    chases: def.chases.map(d),
    every: def.every,
    ops,
    rows,
    end: last,
  };
}

const nearestOf = <T extends Pt>(xs: readonly T[], me: Pt): number => {
  let best = -1;
  for (let k = 0; k < xs.length; k++) if (best < 0 || dist(xs[k]!, me) < dist(xs[best]!, me)) best = k;
  return best;
};

/**
 * A player: carrying, to the nearest post at the carry's pace; a sack lying, to it; else after the nearest runner,
 * barking (or swinging, `sword`) when one is in reach; standing at `home` when none runs. Ops only when a choice
 * changes. `falls`: knocked down at these steps.
 */
function player(
  home: Pt,
  posts: Pt[],
  cfg: SackConfig,
  opts: { sword?: boolean; falls?: number[]; walk?: number; run?: number } = {},
): (n: number, r: Race) => Op[] {
  const walk = opts.walk ?? 4.4;
  const run = opts.run ?? 7.5;
  let aim = '';
  let blowT = 0;
  return (n, r) => {
    const s = r.s;
    const out: Op[] = [];
    if (n === 1) out.push(['me', home.x, home.y], ['move', 1]);
    const held = carriedSack(s);
    let want: string;
    let op: Op;
    if (held) {
      const p = nearestOf(posts, r.me);
      want = `post ${p}`;
      op = ['to', posts[p]!.x, posts[p]!.y, walk * cfg.CARRY_SPEED];
    } else {
      const lying = s.sacks.map((k, i) => [k, i] as const).filter(([k]) => k.where === 'lying');
      const running = s.sacks.map((k, i) => [k, i] as const).filter(([k]) => k.where === 'running');
      if (lying.length) {
        const k = lying[nearestOf(lying.map(([q]) => q), r.me)]!;
        want = `lying ${k[1]}`;
        op = ['to', k[0].x, k[0].y, run];
      } else if (running.length) {
        const k = running[nearestOf(running.map(([q]) => q), r.me)]!;
        want = `chase ${k[1]}`;
        op = ['chase', k[1], run];
        blowT--;
        const reach = opts.sword ? cfg.SWORD_RANGE : cfg.BARK_RANGE * 0.9;
        if (blowT <= 0 && dist(k[0], r.me) <= reach) {
          out.push(['blow', opts.sword ? 'sword' : 'bark']);
          blowT = 30;
        }
      } else {
        want = 'home';
        op = ['to', home.x, home.y, walk];
      }
    }
    if (want !== aim) {
      aim = want;
      out.push(op);
    }
    if (opts.falls?.includes(n)) out.push(['fall']);
    return out;
  };
}

function runs(): unknown[] {
  const real = { doors: REAL_DOORS, paths: REAL_PATHS, posts: REAL_POSTS };
  const test = { doors: TEST_DOORS, paths: TEST_PATHS, posts: TEST_POSTS };
  const chases = [CFG.PILOT_CHASE * (0.5 + 0.5 * 0.4), CFG.PILOT_CHASE];
  const base = { cfg: CFG, dt: DT, chases, every: 120, stopWhen: (r: Race) => sackRaceDone(r.s, CFG) };
  const defs: RunDef[] = [
    {
      ...base,
      ...test,
      name: 'far, the test doors',
      steps: 6000,
      script: (n) => (n === 1 ? [['me', 100, 100], ['move', 1]] : []),
    },
    {
      ...base,
      ...real,
      name: 'standing about, the real doors',
      steps: 8000,
      script: (n) => {
        if (n === 1) return [['me', REAL_POSTS[0]!.x, REAL_POSTS[0]!.y], ['move', 1]];
        if (n === 1500) return [['me', 22.5, 20.5]];
        if (n === 3000) return [['me', 40.5, 45.5]];
        if (n === 4200) return [['me', 8.5, 30.25]];
        return [];
      },
    },
    {
      ...base,
      ...real,
      name: 'walking a runner path',
      steps: 5000,
      script: (() => {
        const way: Pt[] = [...REAL_PATHS[3]!].reverse().concat(REAL_PATHS[0]!, [...REAL_PATHS[2]!].reverse(), REAL_PATHS[4]!);
        let leg = 0;
        return (n: number, r: Race): Op[] => {
          if (n === 1) return [['me', 44.5, 40.5], ['move', 1], ['to', way[0]!.x, way[0]!.y, 4.4]];
          if (leg < way.length && r.me.x === way[leg]!.x && r.me.y === way[leg]!.y) {
            leg++;
            return leg < way.length ? [['to', way[leg]!.x, way[leg]!.y, 4.4]] : [['stop']];
          }
          return [];
        };
      })(),
    },
    { ...base, ...real, name: 'the chase, barking', steps: 9000, script: player({ x: 22.5, y: 20.5 }, REAL_POSTS, CFG) },
    {
      ...base,
      ...real,
      name: 'the chase, the sword, knocked down',
      steps: 9000,
      script: player({ x: 15.5, y: 30.5 }, REAL_POSTS, CFG, { sword: true, falls: [700, 1300, 1310, 2400, 2405, 3600, 5000] }),
    },
    {
      ...base,
      ...real,
      name: 'the chase, slow, escapes by hand',
      steps: 9000,
      script: (() => {
        const p = player({ x: 40.5, y: 12.5 }, REAL_POSTS, CFG, { walk: 2.2, run: 3.3 });
        return (n: number, r: Race): Op[] => {
          const out = p(n, r);
          if (n === 2000 || n === 2001 || n === 4100) {
            const k = r.s.sacks.findIndex((q) => q.where === 'running');
            if (k >= 0) out.push(['escape', k]);
            const c = r.s.sacks.findIndex((q) => q.where === 'carried');
            if (c >= 0) out.push(['escape', c]);
          }
          return out;
        };
      })(),
    },
  ];
  return defs.map(play);
}

// ---------------------------------------------------------------------------------------------------- made-up runs

/** A made-up config, every number dyadic (stepped by 1/64 s: the clocks' sums exact). */
const MADE: SackConfig = {
  ...STORY.SACKS,
  RUNS: 4,
  FIRST: 0.5,
  EVERY: 0.75,
  AT_ONCE: 2,
  MIN_START: 7,
  SPEED: 2,
  SPRINT: 4,
  SPRINT_TIME: 0.25,
  SPRINT_NEAR: 3,
  TOUCH: 0.75,
  BARK_RANGE: 2.5,
  SWORD_RANGE: 1.5,
  PICKUP: 0.75,
  DELIVER: 1.25,
  REPICK: 0.5,
  GOOD: 2,
  PILOT_CHASE: 8,
  PILOT_LEAD: 0.5,
};
const MADE_DOORS: Pt[] = [
  { x: 0, y: 0 },
  { x: 16, y: 0 },
  { x: 32, y: 0 },
];
const MADE_PATHS: Pt[][] = [
  [{ x: 0, y: 0 }, { x: 0, y: 8 }],
  [{ x: 16, y: 0 }, { x: 16, y: 8 }],
  [{ x: 32, y: 0 }, { x: 32, y: 8 }],
];
const MADE_POSTS: Pt[] = [
  { x: 0, y: 16 },
  { x: 1, y: 16 },
  { x: 0, y: -16 },
];

/** A script from a table of [step, ...ops]. */
function table(rows: Array<[number, ...Op[]]>): (n: number) => Op[] {
  const at = new Map<number, Op[]>();
  for (const [n, ...ops] of rows) at.set(n, ops);
  return (n) => at.get(n) ?? [];
}

/** `me` set at p + (dx, dy): dyadic numbers, so his distance to a sack at p is exactly hypot(dx, dy). */
function at(p: Pt, dx: number, dy = 0): ['me', number, number] {
  return ['me', p.x + dx, p.y + dy];
}

function made(): unknown[] {
  const base = {
    cfg: MADE,
    dt: DT64,
    doors: MADE_DOORS,
    paths: MADE_PATHS,
    posts: MADE_POSTS,
    chases: [MADE.PILOT_CHASE, 3],
    every: 1,
  };
  const defs: RunDef[] = [
    {
      ...base,
      name: 'the clock: FIRST, EVERY, AT_ONCE, a slot freed past next',
      steps: 220,
      script: table([
        [1, ['me', 100, 0]],
        [140, ['escape', 0]],
        [150, ['escape', 2]],
        [151, ['escape', 2]],
        [170, ['escape', 1]],
      ]),
    },
    {
      ...base,
      name: 'the sprint and the touch on their bounds, the sprint once',
      steps: 160,
      script: table([
        [1, ['me', 100, 0]],
        // The run starts at step 32 (t 0.5) from the door nearest (100, 0) at MIN_START or more; placed at (8, 8).
        [33, ['place', 0, 8, 8], at({ x: 8, y: 8 }, 3)],
        [34, at({ x: 8, y: 8 }, 0, 2.75)],
        [40, ['me', 100, 0]],
        [55, at({ x: 8, y: 8 }, 0, -2.5)],
        [60, at({ x: 8, y: 8 }, -0.75)],
        [61, at({ x: 8, y: 8 }, 0.75)],
        [62, at({ x: 8, y: 8 }, 0, 0.75)],
        [63, at({ x: 8, y: 8 }, 0.625)],
        [64, ['me', 100, 0]],
        [90, ['place', 1, 24, 8], at({ x: 24, y: 8 }, -2.875)],
        [91, ['me', 100, 0]],
        [110, ['place', 1, 24, 4], ['move', 1]],
        [111, at({ x: 24, y: 4 }, 0, -3)],
      ]),
    },
    {
      ...base,
      name: 'the blows reach, picked up at PICKUP, declared at DELIVER at each post, the first post only',
      steps: 200,
      script: table([
        [1, ['me', 100, 0]],
        [33, ['place', 0, 0, 8], at({ x: 0, y: 8 }, 0, 1.5), ['blow', 'sword']],
        [34, at({ x: 0, y: 8 }, 0, 2.5), ['blow', 'sword'], ['blow', 'bark']],
        [35, at({ x: 0, y: 8 }, 0, 0.875)],
        [36, at({ x: 0, y: 8 }, 0, -0.75)],
        [37, ['blow', 'bark'], ['blow', 'sword'], ['escape', 0]],
        [38, ['me', 0, 14.625]],
        [39, ['me', 0.5, 16]],
        [40, ['me', 100, 0]],
        [81, ['place', 1, 16, 4], at({ x: 16, y: 4 }, 2.5), ['blow', 'sword'], ['blow', 'bark']],
        [82, at({ x: 16, y: 4 }, 0.75)],
        [83, ['me', 0, -14.625]],
        [84, ['me', 0, -14.75]],
        [85, ['me', 100, 0]],
        [129, ['place', 2, 32, 4], at({ x: 32, y: 4 }, 0, 2.625), ['blow', 'bark']],
        [130, at({ x: 32, y: 4 }, 0, 1.5), ['blow', 'sword']],
        [131, ['me', 32, 4]],
        [132, ['me', 1, 14.75]],
        [133, ['me', 100, 0]],
        [177, ['place', 3, 0, 12], ['me', 0, 12]],
        [178, ['me', 0, 14.75]],
      ]),
    },
    {
      ...base,
      name: 'knocked down: the lock to REPICK, picked up again',
      steps: 160,
      script: table([
        [1, ['me', 100, 0]],
        [33, ['place', 0, 4, 4], ['me', 4, 4]],
        [40, ['me', 12, 14], ['fall']],
        [41, ['fall']],
        [42, ['me', 12.5, 14]],
        [76, ['fall'], ['me', 12, 13.5]],
        [90, ['fall']],
        [120, ['me', 0, 16]],
        [121, ['fall']],
      ]),
    },
    {
      ...base,
      name: 'the end: escapes only while running, done and the oath at GOOD',
      steps: 220,
      script: table([
        [1, ['me', 100, 0]],
        [33, ['place', 0, 0, 12], ['me', 0, 12]],
        [34, ['escape', 0], ['me', 0, 16]],
        [35, ['escape', 0], ['me', 100, 0]],
        [81, ['escape', 1], ['escape', 1]],
        [129, ['place', 2, 0, 15], ['me', 0, 15]],
        [130, ['me', 100, 0]],
        [177, ['blow', 'bark'], ['escape', 3]],
        [200, ['escape', 3], ['escape', 2], ['escape', 1]],
      ]),
    },
    {
      ...base,
      cfg: { ...MADE, MIN_START: 100, AT_ONCE: 4, RUNS: 6 },
      name: 'every door too near: the farthest, not the last',
      steps: 300,
      script: table([
        [1, ['me', 15, 0]],
        [60, ['me', 33, 0]],
        [110, ['me', 0, 2]],
        [160, ['escape', 0], ['escape', 1], ['escape', 2]],
      ]),
    },
    {
      ...base,
      name: 'two sacks lying at one distance within PICKUP: the first is picked up',
      steps: 120,
      script: table([
        [1, ['me', 100, 0]],
        [81, ['place', 0, 5, 8], ['place', 1, 4, 8], ['me', 4.5, 8], ['blow', 'bark']],
        [82, ['me', 4.5, 16]],
        [100, ['me', 100, 0]],
      ]),
    },
    {
      ...base,
      cfg: { ...MADE, FIRST: 0, EVERY: 0 },
      dt: 0,
      name: 'dt 0: Math.max(0, -0) is 0 on the lock and the sprint',
      steps: 6,
      script: table([
        [1, ['me', 100, 0]],
        [2, ['sprintLeft', 0, -0], ['lock', -0]],
        [3, ['sprintLeft', 1, -0], ['lock', -0], ['place', 1, 2, 2], ['me', 2, 2]],
        [4, ['lock', -0], ['fall']],
        [5, ['lock', -0]],
      ]),
    },
    {
      ...base,
      name: 'runners moving, a chase with barks',
      every: 4,
      steps: 400,
      script: player({ x: 8, y: 4 }, MADE_POSTS, MADE, { walk: 2.5, run: 3 }),
    },
  ];
  return defs.map(play);
}

// ---------------------------------------------------------------------------------------------------- done, pilot

function done(): unknown[] {
  const rows: unknown[] = [];
  const lists = ['', 'd', 'x', 'dx', 'dddddxxx', 'ddddxxxx', 'dddddxxl', 'dddddxxr', 'dddddxxc', 'rl', 'ddddd', 'xxxxx'];
  const mk = (wheres: string): Sack[] =>
    [...wheres].map((c, k) => ({ run: k, path: 0, where: (Object.keys(LETTER).find((w) => LETTER[w] === c) ?? 'running') as Sack['where'], x: 0, y: 0, sprintLeft: 0, sprinted: false }));
  for (const cfg of [CFG, { ...CFG, RUNS: 0, GOOD: 0 }, { ...CFG, RUNS: 3, GOOD: 2 }]) {
    for (const started of [0, 3, 7, 8, 9, NaN]) {
      for (const wheres of lists) {
        const declared = [...wheres].filter((c) => c === 'd').length;
        for (const dc of [declared, cfg.GOOD, cfg.GOOD - 1, NaN]) {
          const s: SackRaceState = { ...newSackRace(cfg), started, sacks: mk(wheres), declared: dc };
          rows.push([d(started), wheres, d(dc), cfg.RUNS, cfg.GOOD, sackRaceDone(s, cfg), oathKept(s, cfg)]);
        }
      }
    }
  }
  return rows;
}

interface PilotCase {
  name: string;
  sacks: Array<[Sack['where'], number, number]>;
  me: Pt;
  posts: Pt[];
  chase: number;
  aheads?: Pt[];
}

function pilots(): unknown[] {
  const R = CFG.BARK_RANGE * 0.9;
  const cases: PilotCase[] = [
    { name: 'carrying: the nearest post', sacks: [['carried', 5, 5]], me: { x: 5, y: 5 }, posts: [{ x: 0, y: 30 }, { x: 6, y: 8 }, { x: 50, y: 5 }], chase: 99 },
    { name: 'carrying: no post', sacks: [['carried', 5, 5]], me: { x: 5, y: 5 }, posts: [], chase: 99 },
    { name: 'carrying first, before a sack lying and a runner', sacks: [['running', 6, 5], ['lying', 5, 6], ['carried', 5, 5]], me: { x: 5, y: 5 }, posts: [{ x: 0, y: 30 }], chase: 99 },
    { name: 'carrying: a tie between two posts, the first', sacks: [['carried', 0, 0]], me: { x: 0, y: 0 }, posts: [{ x: 9, y: 0 }, { x: 3, y: 4 }, { x: 0, y: -5 }, { x: -4, y: 3 }], chase: 99 },
    { name: 'a sack lying before a runner', sacks: [['running', 6, 5], ['lying', 20, 0]], me: { x: 15, y: 0 }, posts: [{ x: 0, y: 30 }], chase: 10 },
    { name: 'two lying, a tie: the first', sacks: [['lying', 4, 0], ['lying', 0, 4], ['lying', -4, 0]], me: { x: 0, y: 0 }, posts: [], chase: 10 },
    { name: 'two lying: the nearest', sacks: [['lying', 4, 0], ['lying', 0, 3.5], ['declared', 0, 0.5], ['lost', 0.5, 0]], me: { x: 0, y: 0 }, posts: [], chase: 10 },
    { name: 'a runner at chase exactly', sacks: [['running', 10, 0]], me: { x: 0, y: 0 }, posts: [], chase: 10 },
    { name: 'a runner an ulp past chase', sacks: [['running', 10, 0]], me: { x: 0, y: 0 }, posts: [], chase: 9.999999999999998 },
    { name: 'a runner at BARK_RANGE * 0.9 exactly', sacks: [['running', R, 0]], me: { x: 0, y: 0 }, posts: [], chase: 14 },
    { name: 'a runner an ulp past BARK_RANGE * 0.9', sacks: [['running', up(R), 0]], me: { x: 0, y: 0 }, posts: [], chase: 14 },
    { name: 'a runner between 0.8 and 0.9 of BARK_RANGE', sacks: [['running', CFG.BARK_RANGE * 0.85, 0]], me: { x: 0, y: 0 }, posts: [], chase: 14 },
    { name: 'a runner between 0.9 and 1 of BARK_RANGE', sacks: [['running', 0, CFG.BARK_RANGE * 0.95]], me: { x: 0, y: 0 }, posts: [], chase: 14 },
    { name: 'a runner at BARK_RANGE', sacks: [['running', 0, -CFG.BARK_RANGE]], me: { x: 0, y: 0 }, posts: [], chase: 14 },
    {
      name: 'runners: the nearest within chase, ahead handed him once',
      sacks: [['running', 9, 0], ['running', 0, -6], ['running', 3, 4], ['running', -2, 1]],
      me: { x: 0, y: 0 },
      posts: [{ x: 1, y: 1 }],
      chase: 14,
      aheads: [{ x: 9.5, y: 0 }, { x: 0, y: -6.25 }, { x: 3.125, y: 5 }, { x: -2.5, y: 1 }],
    },
    {
      name: 'runners: a tie, the first',
      sacks: [['running', 0, 5], ['running', 5, 0], ['running', 3, 4]],
      me: { x: 0, y: 0 },
      posts: [],
      chase: 14,
      aheads: [{ x: 0, y: 7 }, { x: 7, y: 0 }, { x: 4, y: 5 }],
    },
    { name: 'none running near', sacks: [['running', 30, 0], ['declared', 1, 0], ['lost', 0, 1]], me: { x: 0, y: 0 }, posts: [{ x: 1, y: 1 }], chase: 14 },
    { name: 'nothing at all', sacks: [], me: { x: 0, y: 0 }, posts: [{ x: 1, y: 1 }], chase: 14 },
    { name: 'chase 0: a runner on him', sacks: [['running', 0, 0], ['running', 0, 0]], me: { x: 0, y: 0 }, posts: [], chase: 0 },
    { name: 'chase NaN', sacks: [['running', 1, 0]], me: { x: 0, y: 0 }, posts: [], chase: NaN },
  ];
  return cases.map((c) => {
    const s = newSackRace(CFG);
    c.sacks.forEach(([where, x, y], k) => s.sacks.push({ run: k, path: k, where, x, y, sprintLeft: 0, sprinted: false }));
    const calls: number[] = [];
    const ahead = (k: Sack): Pt => {
      const i = s.sacks.indexOf(k);
      calls.push(i);
      return c.aheads?.[i] ?? { x: k.x + 1, y: k.y };
    };
    const aim = pilotAim(s, c.me, c.posts, ahead, c.chase, CFG);
    return {
      name: c.name,
      sacks: c.sacks.map(([w, x, y]) => [w, d(x), d(y)]),
      me: xy(c.me),
      posts: c.posts.map(xy),
      chase: d(c.chase),
      aheads: s.sacks.map((k, i) => xy(c.aheads?.[i] ?? { x: k.x + 1, y: k.y })),
      calls,
      aim: aim ? [d(aim.target.x), d(aim.target.y), aim.act, aim.run] : null,
    };
  });
}

function throws(): unknown {
  const s = newSackRace(CFG);
  let message = '';
  const me = { x: NaN, y: 0 };
  for (let n = 0; n < 400 && !message; n++) {
    try {
      stepSackRace(s, me, REAL_DOORS, REAL_POSTS, DT, CFG);
    } catch (e) {
      message = (e as Error).message;
    }
  }
  return { message, steps: Math.round(s.t / DT), t: d(s.t), next: d(s.next), lock: d(s.lock), started: s.started, sacks: s.sacks.length };
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'config', SRC, config()),
    fixture(AREA, 'choose', SRC, choose()),
    fixture(AREA, 'runs', SRC, runs()),
    fixture(AREA, 'made', SRC, made()),
    fixture(AREA, 'done', SRC, done()),
    fixture(AREA, 'pilot', SRC, pilots()),
    fixture(AREA, 'throws', SRC, throws()),
  ];
}
