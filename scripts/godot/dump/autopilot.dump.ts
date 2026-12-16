/**
 * The autopilot (src/story/pilot/autopilot.ts -> godot/src/story/pilot/autopilot.gd; godot/tests/unit/test_autopilot.gd),
 * computed in the harness's Chromium with the TS class as it is. It needs no game: where it takes a `ctx` (a StoryScene),
 * the dump hands it a stand-in holding only what the autopilot reads, `{ world: { map }, player: { gx, gy }, game: {
 * input } }` (the test gives a real StoryScene on the same stage: the autopilot reads the same three things there).
 * The maps are built as story/engine/stage.ts builds a stage's (`new GameMap(parseAsciiMap(def.rows, { base: def.base,
 * requireExit: false }))`, the World's `map`), for every map of STORY_MAPS (33, in its order).
 *
 * - `random`: for each SEEDS policy seed (1..10, the default seed 12345 through `new Autopilot()`, then 0, -1, 2^32 + 7,
 *   123456789012, 2^53 - 1 and 2.5: the constructor's spread through Math.imul of a sum past 2^32 and of a fraction),
 *   1,000 draws of `random()`, each written as `random() * 2^32` (the xorshift's state: an integer, exact).
 * - `gauss`: for the same streams, 300 `gauss(sigma)` (sigma cycling over GAUSS_SIGMAS) as bits, then the state the
 *   stream is left in (two draws each); the test compares the values with check_near (Math.log, Math.cos).
 * - `pick`: `pickFor(prompt, n)` and `pickIndex(n)` for the three choice policies (and `random` with a second seed):
 *   80 calls each, prompts seen again, n from 0 to 6; each call with its result, then the stream's next state.
 * - `paths`: `findPath` for every story map (one key a map): the samples of `samples()` (the start to the exit, the
 *   start to three markers, four walkable pairs, a wall as the target, a start inside a wall, the same tile, a target
 *   and a start out of bounds), each with no danger and with `danger` (a function of (i, j) the test has too: 0, small
 *   costs and Infinity tiles); per sample [si, sj, ti, tj, the path, the path with danger, how often danger was called].
 * - `navigate_<map>` (NAV_MAPS: neighborhood, a stage of level 1, and venice, the dream's): a scripted walk. Each step:
 *   the position fed in (the segment's `place`, else where the previous step's stick took him: the stick turned back
 *   to grid space, 3 tiles a second walking and 5 running, no move into a tile that is not walkable; frozen while the
 *   segment `holds`), `beginStep(dt)`, `navigate(ctx, target, opts)`; the row is [gx, gy (bits: fed in), arrived, the
 *   stick's x and y (bits), run, the path's length, its first tile or -1, the xorshift's state]. Segments change the
 *   target (markers, a point off a tile's center), run, arrive, a scramble angle (and the moment the pilot notices it),
 *   cautious with a danger that blinks on and off every 45 steps, a hold long enough to be stuck (the jitter's draw),
 *   and a stand exactly on the target with `arrive` -1 (the stick too short to set: it stays at beginStep's {0, 0}).
 * - `timers`: `beginStep` (dt mostly 1/60, some 1/30, one 0.2) then `tick` and `every` with several keys each step
 *   (0 and negative seconds too, a key twice in a step): the results, the presses `every` made (bark, strike) and the
 *   timers as they stand (bits), per step.
 */
import { STORY_MAPS, type StoryMap } from '../../../src/content/maps/storyMaps';
import { Autopilot, type NavOptions, type PilotPolicy } from '../../../src/story/pilot/autopilot';
import type { StoryScene } from '../../../src/story/engine/storyScene';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { d, dBits, fixture, inputs, type Fixture } from './_lib';

const AREA = 'autopilot';
const SRC = 'src/story/pilot/autopilot.ts';
const DT = 1 / 60;
const TWO32 = 4294967296;

/** The policy seeds of `random` and `gauss` (null: no seed, the default 12345). */
const SEEDS: (number | null)[] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, null, 0, -1, 2 ** 32 + 7, 123456789012, 2 ** 53 - 1, 2.5];
const GAUSS_SIGMAS = [1, 0.025, 0.12, 3.5];
const NAV_MAPS = ['neighborhood', 'venice'];

/** The autopilot's private members the dump reads. */
interface PilotPrivate {
  rngState: number;
  path: number[];
  timers: Map<string, number>;
}

function priv(p: Autopilot): PilotPrivate {
  return p as unknown as PilotPrivate;
}

/** A policy: the default's choice, skill and ending with `seed` (left out when null). */
function policyOf(seed: number | null, choice: PilotPolicy['choice'] = 'first', skill = 0.7): PilotPolicy {
  return seed === null ? { choice, skill, ending: 'knight' } : { choice, skill, ending: 'knight', seed };
}

/** The danger of tile (i, j) (the test's `_danger`, the same integers): Infinity on every 23rd, 0.3 to 1.2 on 4 in 23, else 0. */
function danger(i: number, j: number): number {
  const r = (i * 7 + j * 13) % 23;
  return r === 0 ? Infinity : r < 5 ? r * 0.3 : 0;
}

/** The stand-in `ctx`: the map, the player's place and the input the autopilot writes into. */
interface Ctx {
  world: { map: GameMap } | null;
  player: { gx: number; gy: number };
  game: { input: { override: { x: number; y: number; run?: boolean } | null; trigger(a: string): void; pushTap(x: number, y: number): void } };
  pressed: string[];
}

function ctxOf(map: GameMap | null): Ctx {
  const pressed: string[] = [];
  return {
    world: map ? { map } : null,
    player: { gx: 0, gy: 0 },
    game: {
      input: {
        override: null,
        trigger: (a: string) => pressed.push(a),
        pushTap: () => {},
      },
    },
    pressed,
  };
}

function asScene(ctx: Ctx): StoryScene {
  return ctx as unknown as StoryScene;
}

// ------------------------------------------------------------------ random, gauss, pick

function randomCases(): Fixture {
  const cases = SEEDS.map((seed) => {
    const p = seed === null ? new Autopilot() : new Autopilot(policyOf(seed));
    const draws: number[] = [];
    for (let k = 0; k < 1000; k++) draws.push(p.random() * TWO32);
    return { seed: seed === null ? null : d(seed), draws };
  });
  return fixture(AREA, 'random', SRC, cases);
}

function gaussCases(): Fixture {
  const cases = SEEDS.map((seed) => {
    const p = seed === null ? new Autopilot() : new Autopilot(policyOf(seed));
    const values: string[] = [];
    for (let k = 0; k < 300; k++) values.push(dBits(p.gauss(GAUSS_SIGMAS[k % GAUSS_SIGMAS.length]!)));
    return { seed: seed === null ? null : d(seed), sigmas: GAUSS_SIGMAS.map(d), values, after: priv(p).rngState };
  });
  return fixture(AREA, 'gauss', SRC, cases);
}

function pickCases(): Fixture {
  const runs: [PilotPolicy['choice'], number][] = [
    ['first', 7],
    ['last', 7],
    ['random', 7],
    ['random', 3],
  ];
  const prompts = ['WHO GOES THERE?', 'THE TOLL', 'A', ''];
  const cases = runs.map(([choice, seed]) => {
    const p = new Autopilot(policyOf(seed, choice));
    const s = inputs(seed * 31 + choice.length);
    const calls: unknown[] = [];
    for (let k = 0; k < 80; k++) {
      const n = Math.floor(s() * 7);
      if (s() < 0.7) {
        const prompt = prompts[Math.floor(s() * prompts.length)]!;
        calls.push(['pickFor', prompt, n, p.pickFor(prompt, n)]);
      } else calls.push(['pickIndex', n, p.pickIndex(n)]);
    }
    return { choice, seed, calls, after: priv(p).rngState };
  });
  return fixture(AREA, 'pick', SRC, cases);
}

// ------------------------------------------------------------------ findPath

/** The tiles of `m` (indices, row by row) that are walkable, or not. */
function tilesOf(m: GameMap, walkable: boolean): number[] {
  const out: number[] = [];
  for (let j = 0; j < m.height; j++) for (let i = 0; i < m.width; i++) if (m.isWalkable(i, j) === walkable) out.push(m.index(i, j));
  return out;
}

/** The start/target samples of a map: [si, sj, ti, tj]. */
function samples(m: GameMap, level: ReturnType<typeof parseAsciiMap>, seed: number): number[][] {
  const s = inputs(seed);
  const open = tilesOf(m, true);
  const walls = tilesOf(m, false);
  const at = (list: number[]): [number, number] => {
    const k = list[Math.floor(s() * list.length)]!;
    return [k % m.width, Math.floor(k / m.width)];
  };
  const out: number[][] = [];
  const st = level.start;
  out.push([st.i, st.j, level.exit.i, level.exit.j]);
  for (const key of Object.keys(level.markers).sort().slice(0, 3)) {
    const q = level.markers[key]!;
    out.push([st.i, st.j, q.i, q.j]);
  }
  for (let k = 0; k < 4; k++) out.push([...at(open), ...at(open)]);
  if (walls.length) {
    out.push([...at(open), ...at(walls)]);
    out.push([...at(walls), ...at(open)]);
  }
  const same = at(open);
  out.push([...same, ...same]);
  out.push([...at(open), -1, 0]);
  out.push([m.width, 0, ...at(open)]);
  return out;
}

function pathCases(): Fixture {
  const cases: Record<string, unknown> = {};
  const keys = Object.keys(STORY_MAPS);
  keys.forEach((key, n) => {
    const def: StoryMap = STORY_MAPS[key as keyof typeof STORY_MAPS];
    const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
    const m = new GameMap(level);
    const ctx = asScene(ctxOf(m));
    const p = new Autopilot();
    cases[key] = samples(m, level, 1000 + n).map(([si, sj, ti, tj]) => {
      const plain = p.findPath(ctx, si!, sj!, ti!, tj!);
      let calls = 0;
      const risky = p.findPath(ctx, si!, sj!, ti!, tj!, (i, j) => {
        calls++;
        return danger(i, j);
      });
      return [si, sj, ti, tj, plain, risky, calls];
    });
  });
  return fixture(AREA, 'paths', SRC + ' (findPath)', cases);
}

// ------------------------------------------------------------------ navigate

/** A segment of a scripted walk: `steps` steps toward `target` with these options. */
interface Segment {
  steps: number;
  /** A marker of the map, or a point. */
  target: string | [number, number];
  /** He is put here when the segment starts (a marker, or the target itself). */
  place?: string | 'target';
  /** He does not move (stuck against nothing). */
  hold?: boolean;
  run?: boolean;
  arrive?: number;
  scramble?: number;
  /** A danger: 'static' (`danger`), 'blink' (`danger` on for 45 steps, off for 45). */
  danger?: 'static' | 'blink';
  cautious?: boolean;
  dt?: number;
}

const NAV: Record<string, { level: number; skill: number; seed: number; segments: Segment[] }> = {
  neighborhood: {
    level: 1,
    skill: 0.7,
    seed: 5,
    segments: [
      { steps: 140, target: '1' },
      { steps: 90, target: '6', run: true },
      { steps: 120, target: 'E', scramble: 0.7 },
      { steps: 40, target: 'E', scramble: -1.2, dt: 1 / 30 },
      { steps: 330, target: '9', hold: true },
      { steps: 100, target: '9' },
      { steps: 60, target: [13.3, 3.8], arrive: 2 },
      { steps: 120, target: '3', danger: 'blink', cautious: true },
      { steps: 60, target: '5', danger: 'static' },
      { steps: 1, target: '4', place: 'target', arrive: -1 },
      { steps: 20, target: '4', place: '4', arrive: 0 },
    ],
  },
  venice: {
    level: 3,
    skill: 0.2,
    seed: 9,
    segments: [
      { steps: 160, target: '5', run: true },
      { steps: 200, target: '4', scramble: 2.1 },
      { steps: 160, target: '4', scramble: 0 },
      { steps: 300, target: '7', hold: true, run: true },
      { steps: 150, target: '1', danger: 'static', cautious: true },
      { steps: 80, target: [26.75, 48.125], arrive: 0.6 },
    ],
  },
};

/** A marker's tile center (stage.ts `marker`: 'S', 'E', a digit), or the point itself. */
function pointOf(level: ReturnType<typeof parseAsciiMap>, t: string | [number, number]): { x: number; y: number } {
  if (typeof t !== 'string') return { x: t[0], y: t[1] };
  if (t === 'S') return { x: level.start.i + 0.5, y: level.start.j + 0.5 };
  if (t === 'E') return { x: level.exit.i + 0.5, y: level.exit.j + 0.5 };
  const q = level.markers[t]!;
  return { x: q.i + 0.5, y: q.j + 0.5 };
}

function navigateCase(key: string): Fixture {
  const plan = NAV[key]!;
  const def: StoryMap = STORY_MAPS[key as keyof typeof STORY_MAPS];
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  const m = new GameMap(level);
  const ctx = ctxOf(m);
  const scene = asScene(ctx);
  const pilot = new Autopilot(policyOf(plan.seed, 'first', plan.skill));
  const input = ctx.game.input;
  ctx.player.gx = level.start.i + 0.5;
  ctx.player.gy = level.start.j + 0.5;
  const segments: unknown[] = [];
  const rows: unknown[] = [];
  let step = 0;
  for (const seg of plan.segments) {
    const target = pointOf(level, seg.target);
    if (seg.place) {
      const q = seg.place === 'target' ? target : pointOf(level, seg.place);
      ctx.player.gx = q.x;
      ctx.player.gy = q.y;
    }
    const dt = seg.dt ?? DT;
    const blink = (i: number, j: number): number => (Math.floor(step / 45) % 2 === 0 ? danger(i, j) : 0);
    const o: NavOptions = {};
    if (seg.run !== undefined) o.run = seg.run;
    if (seg.arrive !== undefined) o.arrive = seg.arrive;
    if (seg.scramble !== undefined) o.scramble = seg.scramble;
    if (seg.cautious !== undefined) o.cautious = seg.cautious;
    if (seg.danger === 'static') o.danger = danger;
    if (seg.danger === 'blink') o.danger = blink;
    segments.push({
      steps: seg.steps,
      target: [dBits(target.x), dBits(target.y)],
      hold: !!seg.hold,
      run: seg.run ?? null,
      arrive: seg.arrive === undefined ? null : d(seg.arrive),
      scramble: seg.scramble === undefined ? null : d(seg.scramble),
      danger: seg.danger ?? null,
      cautious: seg.cautious ?? null,
      dt: dBits(dt),
    });
    for (let k = 0; k < seg.steps; k++, step++) {
      const x = ctx.player.gx;
      const y = ctx.player.gy;
      pilot.beginStep(dt, scene);
      const arrived = pilot.navigate(scene, target, o);
      const s = input.override!;
      const path = priv(pilot).path;
      rows.push([dBits(x), dBits(y), arrived, dBits(s.x), dBits(s.y), !!s.run, path.length, path.length ? path[0] : -1, priv(pilot).rngState]);
      if (seg.hold) continue;
      // The stick back to grid space (stick = (dx - dy, (dx + dy) / 2)), a step's way at 3 (5 running) tiles a second.
      const gx = s.y + s.x / 2;
      const gy = s.y - s.x / 2;
      const speed = s.run ? 5 : 3;
      const nx = x + gx * speed * dt;
      const ny = y + gy * speed * dt;
      if (m.isWalkable(Math.floor(nx), Math.floor(ny))) {
        ctx.player.gx = nx;
        ctx.player.gy = ny;
      }
    }
  }
  return fixture(AREA, `navigate_${key}`, SRC + ' (navigate)', {
    level: plan.level,
    skill: d(plan.skill),
    seed: plan.seed,
    start: [dBits(level.start.i + 0.5), dBits(level.start.j + 0.5)],
    segments,
    rows,
  });
}

// ------------------------------------------------------------------ timers

function timerCases(): Fixture {
  const ctx = ctxOf(null);
  const scene = asScene(ctx);
  const p = new Autopilot();
  const rows: unknown[] = [];
  for (let k = 0; k < 150; k++) {
    const dt = k === 100 ? 0.2 : k % 50 === 49 ? 1 / 30 : DT;
    p.beginStep(dt, scene);
    ctx.pressed.length = 0;
    const got: boolean[] = [];
    got.push(p.tick('a', 0.5));
    got.push(p.tick('b', 0.25));
    got.push(p.every(scene, 'c', 0.3, 'bark'));
    got.push(p.every(scene, 'd', 1 / 7, 'strike'));
    got.push(k % 3 === 0 ? p.tick('a', 0.5) : false);
    got.push(p.tick('z', 0));
    got.push(p.tick('n', -1));
    const timers = [...priv(p).timers].map(([key, t]) => [key, dBits(t)]);
    rows.push([dBits(dt), got, ctx.pressed.includes('bark'), ctx.pressed.includes('strike'), timers]);
  }
  return fixture(AREA, 'timers', SRC + ' (beginStep, tick, every)', rows);
}

export function dump(): Fixture[] {
  return [randomCases(), gaussCases(), pickCases(), pathCases(), ...NAV_MAPS.map(navigateCase), timerCases()];
}
