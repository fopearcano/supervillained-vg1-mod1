/**
 * The action games as the scenes play them (src/story/minigames/action.ts: LaddersGame, TugGame, BoatGame;
 * godot/src/story/minigames/action.gd, class ActionGames; godot/tests/unit/test_action_games.gd and
 * test_action_games_input.gd), computed in the harness's Chromium on the booted game, as fight.dump.ts does: a
 * StoryScene made over `__sv.game` with a test chapter of the game's level (its number and its sub-level's id and title
 * as the real chapter has them, so the HUD over the board is the real one) and its one sub-level, resized to the run's
 * view and entered by hand (never pushed), its script [stage (if any), mini(() => new <Game>(o), opts), END] built with
 * the real factories, `o` and `opts` the options the real chapter's `mini()` step gives (4.2's boat, 5.2's ladders,
 * 7.1's and 7.7's tugs), the game's difficulty set for the run (and put back). Math.random is the harness's stream
 * seeded with the run's seed and counted (MiniGameStep draws once to seed each game's own Rng).
 *
 * Each run steps the scene as the game's loop does: the step's schedule ops applied first, in order (["press", x, y]:
 * `input.pushPress`, a finger going down; ["tap", x, y]: `input.pushTap`, the automation's tap; ["key", action]:
 * `input.trigger`; ["touch", bool]: `input.usingTouch`; ["resize", w, h]: `scene.resize`; ["palette", key, value]: a
 * swatch of a copy of the stage's palette set, or taken out when the value is null), then `game.input.update(1/60)`,
 * `scene.update(1/60)`, `scene.render(1, 1/60)`. A run with a `pilot` is played by an Autopilot (`scene.pilot`). A run
 * stops two steps after its `mini()` step is done (the END card running), or at its `steps`; then step STEPS + 1 is
 * recorded after `runner.stop()` (what StoryScene.exit does first: a mini step still running settles and clears).
 *
 * The runs: `ladders_taps` (5.2 on Zara's stage, upright, touch: presses and taps swept across the width, the two
 * splits exactly at w * LADDER_SIDE and w * (1 - LADDER_SIDE), several in one step, keys between, the input switched to
 * the keys and back, turned sideways (the zones) and back); `ladders_keys` (sideways on the darkwood stage, CRUSADER,
 * every climbing key alone and together, LEFT / RIGHT past the ends, a RIGHT triggered twice in a step, a side's
 * press and LEFT / RIGHT in the same step (they add up), its palette's
 * stone set apart, then its wall and its stone taken out: the wall falls back to the stone, then to the plain masonry,
 * as no stage of the game shows, every bank giving every stage a wall); `ladders_plain` (no stage: the plain masonry;
 * played as Sbrimbrulon); `boat_taps` (4.2, upright, touch: strokes, two in a step, too soon, swamped, presses while
 * bailing, afloat, to the rough end);
 * `boat_keys` (sideways, SQUIRE, keys: to the clean end); `row_taps` (7.1, upright, touch: mashed, then let go: lost);
 * `foot_keys` (7.7, sideways, keys); and the autopilot (skills 0 and 1, each difficulty, upright and sideways, Autopilot
 * seed 3, the boat's 1: its eager strokes splash): `pilot_<game>_<difficulty>_<skill>` to the end and its hold.
 *
 * Per run, `run_<name>.json`: the spec (game, id, number, title, stage, playAs, view, difficulty, seed, touch, pilot,
 * the schedule as ops [step, ...op], those of the steps run), `o` and `opts`, the art bank, `every` (the continuous
 * values are recorded on step 0, on each step k with k % every == 0, on the run's last step and on step STEPS + 1),
 * `steps` (the last step run), `doneAt` (the step the mini step was done, -1: never); `channels`, the discrete
 * record, one list per channel (CHANNELS), each value written only when it changes ([step, value], from step 0, the
 * state after enter, to STEPS + 1): `draws` (so far), `kind` (the running step's TS class name), `step` (the mini step's
 * [phase, tries, pending effects, the banner [tone, subText] or null, a choice shown]), `game` ([kind, touch, w, h] or
 * null), `made` (what its view was made with: the ladders [skin], the boat [skin, mate], the tug [skin, labels,
 * friend]), `s` (the game's discrete state: the ladders [rungs, lane, rung, queued, hits, the stones' lanes], the boat
 * [swamps], the tug []), `result` (what the game's update returned this step, null when it did not run), `paints` (each
 * frame handed to the view this step, its discrete part: the ladders [rung, rungs, lane, stones], the boat [bailing,
 * ready], the tug []), `view` (each frame's [w, h, touch] and the ladders' [layout, wall]: layout [base, step, cover,
 * warnY, [bar x, y, w, h], zones [[x, y, w, h] x 3] or null]), `sounds` ([name, options] played this step), `notices`
 * (ctx.notice's [text, colour, delay] this step), `hud` (the objective's words), `minis` (metrics.minis), `meters`,
 * `stage` (the stage layer's visible), `tally` ([mistakes, clean, line] or null: the game's tally() as it stands),
 * `pilot` (the autopilot's timers' keys in their order, null with no autopilot);
 * `run_<name>_cont.bin` (little-endian float64; its layout in `run_<name>_cont.json`, with `counts` [step, n] written
 * when the number of values changes): on each recorded step the game's time, the mini step's outroT, metrics.miniTime,
 * the game's continuous state (the ladders: slide, slideFrom, hitT, climbT, spawnT, then each stone's r and warn; the
 * boat: t, progress, water, lastStroke, swampedT; the tug: t, pos, lastPull) and each frame of the step's continuous
 * part (the ladders: height, hitT, time; the boat: progress, water, sinceStroke, time; the tug: pos, t, sincePull), then
 * with an autopilot its random state (rngState: what its games drew from it) and its timers' values in their order.
 *
 * `pilot_cases`: each game's pilot called once on crafted states (pilotCases: the ladders' threat at its thresholds,
 * the edges, a slide, its timers; the boat's draw, with its timer out and running; the tug's), what it pressed, the
 * autopilot's random state and timers after.
 *
 * `scenes`: for 4.2, 5.2, 7.1 and 7.7 (chapters not ported before phases 11 to 13): the sub-level's title, the chapter's
 * number, the game's TS class, `o`, the mini step's options, its objective, keyObjective, ending, retry, outro,
 * hidesStage and tally() as made; `lines`: laddersRoughLine and boatRoughLine of 0..120 and a few odd counts (NaN,
 * the infinities and -0 among them),
 * LADDERS_NOTICES, BOAT_NOTICES.
 */
import { findSubLevel } from '../../../src/content/campaign/chapters';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StoryHooks } from '../../../src/story/engine/storyScene';
import { BOAT_NOTICES, BoatGame, boatRoughLine, LADDERS_NOTICES, LaddersGame, laddersRoughLine, TugGame } from '../../../src/story/minigames/action';
import { mini, type MiniGame } from '../../../src/story/minigames/miniGame';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { card } from '../../../src/story/steps/card';
import { stage } from '../../../src/story/steps/stage';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { boatConfig, newBoat } from '../../../src/systems/story/boat';
import { laddersConfig, laddersHeight, newLadders } from '../../../src/systems/story/ladders';
import { newTug } from '../../../src/systems/story/tug';
import { DIFFICULTY, STORY } from '../../../src/config';
import { BoatView, type BoatFrame } from '../../../src/ui/minigames/boatView';
import { LaddersView, type LaddersFrame } from '../../../src/ui/minigames/laddersView';
import { LADDER_SIDE, LADDER_STEP, laddersSideways, type LaddersLayout } from '../../../src/ui/minigames/sideways';
import { TugView } from '../../../src/ui/minigames/tugView';
import { binary, d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'action_games';
const SRC = 'src/story/minigames/action.ts';
const DT = 1 / 60;

interface Sv {
  game: Game;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

/** Runs `fn` with Math.random seeded (`seeded`) and counted: `draws()` is the number of draws so far. */
function counted<T>(seed: number, fn: (draws: () => number) => T): T {
  return seeded(seed, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    try {
      return fn(() => n);
    } finally {
      Math.random = inner;
    }
  });
}

// ------------------------------------------------------------------ the games of the scenes

type GameName = 'ladders' | 'boat' | 'row' | 'foot';

/** Each game's sub-level (its real chapter's). */
const SCENE_OF: Record<GameName, string> = { boat: '4.2', ladders: '5.2', row: '7.1', foot: '7.7' };

interface MiniStepPriv {
  play?: string;
  factory?: () => MiniGame;
  options?: Record<string, unknown>;
}

interface SceneGame {
  id: string;
  number: number;
  title: string;
  /** The game's TS class. */
  kind: string;
  o: Record<string, unknown>;
  opts: Record<string, unknown>;
}

/** The (only) action game a sub-level's script plays, as its factory makes it, with the step's options. */
function sceneGame(id: string): SceneGame {
  const found = findSubLevel(id);
  if (!found) throw new Error(`action_games dump: no sub-level ${id}`);
  const sub = found.chapter.subLevels[found.index]!;
  const steps = sub.script() as unknown as MiniStepPriv[];
  const hits: SceneGame[] = [];
  for (const st of steps) {
    if (st.play !== 'mini' || !st.factory) continue;
    let g: MiniGame;
    try {
      g = st.factory();
    } catch {
      continue;
    }
    if (!(g instanceof LaddersGame || g instanceof TugGame || g instanceof BoatGame)) continue;
    hits.push({
      id,
      number: found.chapter.number,
      title: sub.title,
      kind: g.constructor.name,
      o: (g as unknown as { o: Record<string, unknown> }).o,
      opts: st.options ?? {},
    });
  }
  if (hits.length !== 1) throw new Error(`action_games dump: ${id} plays ${hits.length} action games`);
  return hits[0]!;
}

function makeGame(name: GameName, o: Record<string, unknown>): MiniGame {
  if (name === 'ladders') return new LaddersGame(o as never);
  if (name === 'boat') return new BoatGame(o as never);
  return new TugGame(o as never);
}

function scenes(): Fixture {
  const out: unknown[] = [];
  for (const id of ['4.2', '5.2', '7.1', '7.7']) {
    const sg = sceneGame(id);
    const found = findSubLevel(id)!;
    const steps = found.chapter.subLevels[found.index]!.script() as unknown as MiniStepPriv[];
    const g = steps.map((st) => (st.play === 'mini' && st.factory ? safe(st.factory) : null)).find((x) => x && x.constructor.name === sg.kind)!;
    const t = g.tally();
    out.push({
      id,
      title: sg.title,
      number: sg.number,
      kind: sg.kind,
      o: enc(sg.o),
      opts: enc(sg.opts),
      objective: g.objective,
      keyObjective: g.keyObjective,
      ending: enc(g.ending),
      retry: g.retry,
      outro: d(g.outro),
      hidesStage: g.hidesStage,
      tally: t ? [d(t.mistakes), d(t.clean), t.line] : null,
    });
  }
  // (NaN, the infinities and -0 as a template writes them: `${n}`.)
  const counts = [...Array.from({ length: 121 }, (_, k) => k), 1.5, -1, 1e21, 0.1 + 0.2, NaN, Infinity, -Infinity, -0];
  return fixture(AREA, 'scenes', SRC, {
    scenes: out,
    lines: {
      ladders: counts.map((n) => [d(n), laddersRoughLine(n)]),
      boat: counts.map((n) => [d(n), boatRoughLine(n)]),
      laddersNotices: LADDERS_NOTICES,
      boatNotices: BOAT_NOTICES,
    },
  });
}

function safe(f: () => MiniGame): MiniGame | null {
  try {
    return f();
  } catch {
    return null;
  }
}

// ------------------------------------------------------------------ the pilots at their thresholds

/** A ladders' state for the pilot: his lane, rung and slide, the stones [lane, r, warn] (r: `height + dr`, his height's). */
interface LaddersCase {
  name: string;
  lane: number;
  rung: number;
  slide?: number;
  slideFrom?: number;
  /** Each stone: [lane, dr over his height (or `look`: the pilot's reach, `look-`: a hair under it), warn]. */
  stones: Array<[number, number | 'look' | 'look-', number]>;
  /** Timers already running ([key, seconds]). */
  timers?: Array<[string, number]>;
}

/** The pilot's reach in rungs (LaddersGame.pilot's `look`). */
const LOOK = STORY.PILOT.LADDER_LOOKAHEAD / LADDER_STEP;

const LADDERS_CASES: LaddersCase[] = [
  { name: 'clear', lane: 1, rung: 10, stones: [] },
  { name: 'warn exactly 0, below him', lane: 1, rung: 10, stones: [[1, -5, 0]] },
  { name: 'warn exactly 0, at his height', lane: 1, rung: 10, stones: [[1, 0, 0]] },
  { name: 'warn -0, below him', lane: 1, rung: 10, stones: [[1, -5, -0]] },
  { name: 'falling, exactly at his height', lane: 1, rung: 10, stones: [[1, 0, -0.5]] },
  { name: 'falling, a hair over him', lane: 1, rung: 10, stones: [[1, 1e-9, -0.5]] },
  { name: 'falling, exactly at the reach', lane: 1, rung: 10, stones: [[1, 'look', -0.5]] },
  { name: 'falling, a hair under the reach', lane: 1, rung: 10, stones: [[1, 'look-', -0.5]] },
  { name: 'falling, past him', lane: 1, rung: 10, stones: [[1, -0.3, -0.5]] },
  { name: 'warning over him', lane: 1, rung: 10, stones: [[1, 10, 0.3]] },
  { name: 'warning over him and the left', lane: 1, rung: 10, stones: [[1, 10, 0.3], [0, 3, -0.1]] },
  { name: 'warning over him and the right', lane: 1, rung: 10, stones: [[2, 3, -0.1], [1, 10, 0.3]] },
  { name: 'every ladder', lane: 1, rung: 10, stones: [[0, 10, 0.3], [1, 10, 0.3], [2, 10, 0.3]] },
  { name: 'left edge, alone', lane: 0, rung: 4, stones: [[0, 10, 0.3]] },
  { name: 'left edge, and the middle', lane: 0, rung: 4, stones: [[0, 10, 0.3], [1, 2, -0.2]] },
  { name: 'right edge, alone', lane: 2, rung: 30, stones: [[2, 10, 0.3]] },
  { name: 'right edge, and the middle', lane: 2, rung: 30, stones: [[1, 2, -0.2], [2, 10, 0.3]] },
  { name: 'another ladder only', lane: 1, rung: 10, stones: [[0, 1, -0.2], [2, 10, 0.3]] },
  { name: 'sliding, exactly at his height', lane: 1, rung: 8, slide: 0.2, slideFrom: 12, stones: [[1, 0, -0.5]] },
  { name: 'sliding, a hair over him', lane: 1, rung: 8, slide: 0.2, slideFrom: 12, stones: [[1, 1e-9, -0.5]] },
  { name: 'sliding, over the rung he lands on', lane: 1, rung: 8, slide: 0.2, slideFrom: 12, stones: [[1, -1, -0.5]] },
  { name: 'move timer running', lane: 1, rung: 10, stones: [[1, 10, 0.3]], timers: [['ladder-move', 0.05]] },
  { name: 'move timer just out', lane: 1, rung: 10, stones: [[1, 10, 0.3]], timers: [['ladder-move', 0], ['ladder-climb', -0.01]] },
  { name: 'climb timer running', lane: 1, rung: 10, stones: [], timers: [['ladder-climb', 0.01]] },
];

const PILOT_SKILLS = [0, 0.4, 1];

/** What a pilot call left: the actions it pressed (each consumed), the autopilot's random state and its timers. */
function pilotResult(p: Autopilot, game: Game): unknown {
  const priv = p as unknown as { rngState: number; timers: Map<string, number> };
  const pressed = ['left', 'right', 'up', 'confirm'].map((a) => game.input.consume(a as 'action'));
  game.input.clearPending();
  return { pressed, rng: priv.rngState, timers: [...priv.timers].map(([k, v]) => [k, d(v)]) };
}

/**
 * Each pilot called once on crafted states (a fresh Autopilot, seed 3, at skills 0, 0.4 and 1; its timers set first
 * where the case says): the ladders' at the thresholds of its threat (a stone's warning exactly over, its height exactly
 * his or his plus the reach, the edges, every ladder taken, a slide) and its timers; the boat's (seeds 1 to 8, then again
 * with its timer running: it draws either way) and the tug's.
 */
function pilotCases(): Fixture {
  const game = sv().game;
  const ctx = { game } as unknown as StoryScene;
  game.input.clearPending();
  const ladders: unknown[] = [];
  for (const c of LADDERS_CASES) {
    for (const skill of PILOT_SKILLS) {
      const g = new LaddersGame({ rungs: 99, objective: '', won: '' });
      const cfg = laddersConfig(STORY.LADDERS, DIFFICULTY.LEVELS.knight.LADDERS_SPAWN);
      const s = newLadders(99, cfg);
      s.lane = c.lane;
      s.rung = c.rung;
      s.slide = c.slide ?? 0;
      s.slideFrom = c.slideFrom ?? 0;
      const height = laddersHeight(s, cfg);
      s.stones = c.stones.map(([lane, dr, warn]) => ({
        lane,
        r: dr === 'look' ? height + LOOK : dr === 'look-' ? height + LOOK - 1e-9 : height + dr,
        warn,
      }));
      const inner = g as unknown as { cfg: typeof cfg; s: typeof s };
      inner.cfg = cfg;
      inner.s = s;
      const p = new Autopilot({ choice: 'first', skill, ending: 'knight', seed: 3 });
      for (const [k, v] of c.timers ?? []) (p as unknown as { timers: Map<string, number> }).timers.set(k, v);
      const stones = s.stones.map((f) => [d(f.lane), d(f.r), d(f.warn)]);
      g.pilot(DT, ctx, p);
      ladders.push({
        name: c.name, skill: d(skill), lane: d(c.lane), rung: d(c.rung), slide: d(s.slide), slideFrom: d(s.slideFrom),
        stones, timers: (c.timers ?? []).map(([k, v]) => [k, d(v)]), height: d(height), out: pilotResult(p, game),
      });
    }
  }
  const boat: unknown[] = [];
  for (const skill of [0, 0.3, 0.7, 1]) {
    for (let seed = 1; seed <= 8; seed++) {
      const g = new BoatGame({ objective: '', won: '' });
      const inner = g as unknown as { cfg: ReturnType<typeof boatConfig>; s: ReturnType<typeof newBoat> };
      inner.cfg = boatConfig(STORY.BOAT, DIFFICULTY.LEVELS.knight.BOAT_SPLASH);
      inner.s = newBoat();
      const p = new Autopilot({ choice: 'first', skill, ending: 'knight', seed });
      g.pilot(DT, ctx, p);
      const first = pilotResult(p, game);
      // Again at once: its timer runs (no stroke), and it draws all the same.
      g.pilot(DT, ctx, p);
      boat.push({ skill: d(skill), seed, out: [first, pilotResult(p, game)] });
    }
  }
  const tug: unknown[] = [];
  for (const skill of [0, 1]) {
    const g = new TugGame({ objective: '', label: { touch: '', keys: '' }, lost: '', friend: 'prince' });
    (g as unknown as { s: ReturnType<typeof newTug> }).s = newTug();
    const p = new Autopilot({ choice: 'first', skill, ending: 'knight', seed: 3 });
    g.pilot(DT, ctx, p);
    const first = pilotResult(p, game);
    g.pilot(DT, ctx, p);
    tug.push({ skill: d(skill), out: [first, pilotResult(p, game)] });
  }
  return fixture(AREA, 'pilot_cases', SRC, { look: d(LOOK), ladders, boat, tug });
}

// ------------------------------------------------------------------ the runs

/** A schedule op: [step, op, ...args]. */
type Op = [number, string, ...unknown[]];

interface Run {
  name: string;
  game: GameName;
  stage: string | null;
  playAs: 'zampano' | 'sbrimbrulon';
  w: number;
  h: number;
  difficulty: 'squire' | 'knight' | 'crusader';
  seed: number;
  touch: boolean;
  pilot: { choice: 'first'; skill: number; seed: number } | null;
  steps: number;
  every: number;
  ops: Op[];
}

const ACTIONS = ['confirm', 'up', 'pee', 'action'] as const;

/** 5.2 upright by touch: presses and taps across the width, keys between, turned sideways and back. */
function laddersTapsOps(): Op[] {
  const ops: Op[] = [];
  let w = 216;
  let h = 400;
  const at = (k: number, op: string, ...a: unknown[]) => ops.push([k, op, ...a]);
  at(1, 'press', w / 2, h - 20);
  at(3, 'press', w * LADDER_SIDE - 4, h - 20);
  at(5, 'tap', w * (1 - LADDER_SIDE) + 4, h - 20);
  at(7, 'press', w - 2, 10);
  // The two splits exactly: neither is a side (x < w * SIDE, x > w * (1 - SIDE)): a climb each.
  at(15, 'press', w * LADDER_SIDE, 300);
  at(27, 'tap', w * (1 - LADDER_SIDE), 300);
  // Several in one step: left and right (no move) and the middle (a climb); then two lefts (two ladders over).
  at(41, 'press', 10, 380);
  at(41, 'press', 200, 380);
  at(41, 'press', 108, 200);
  at(55, 'press', 0, 0);
  at(55, 'tap', 1, 399);
  // A sweep across the width (37 positions, the ends and the splits among them), presses and taps by turns, at a
  // climbing pace with keys between.
  for (let n = 0; n < 37; n++) {
    const k = 60 + n * 7;
    const x = n === 36 ? w : (w * n) / 36;
    at(k, n % 2 ? 'tap' : 'press', x, 40 + ((n * 53) % 340));
    if (n % 5 === 2) at(k + 3, 'key', ACTIONS[n % 4]);
    if (n % 9 === 4) at(k + 3, 'key', n % 2 ? 'left' : 'right');
  }
  // Keys with a finger: the input switched to the keys and back (the board and the objective worded for it).
  at(320, 'touch', false);
  at(321, 'key', 'confirm');
  at(321, 'key', 'pee');
  at(321, 'key', 'up');
  at(334, 'key', 'right');
  at(334, 'key', 'right');
  at(346, 'key', 'left');
  at(358, 'key', 'action');
  at(370, 'touch', true);
  for (let k = 372; k < 450; k += 9) at(k, 'press', (k * 37) % w, h - 30);
  // Turned sideways: the bar's zones (the middle climbs, the sides change ladder), then the split's two sides.
  at(450, 'resize', 430, 200);
  w = 430;
  h = 200;
  const Z = laddersSideways(w, h).zones;
  for (let n = 0; n < 18; n++) {
    const k = 452 + n * 8;
    const z = Z[n % 3 === 0 ? 1 : n % 3 === 1 ? 0 : 2]!;
    at(k, 'press', z.x + 2 + (n % 4), z.y + 2);
  }
  at(600, 'press', w * LADDER_SIDE, 10);
  at(612, 'press', w * LADDER_SIDE - 1e-9, 10);
  at(624, 'press', w * (1 - LADDER_SIDE) + 1e-9, 10);
  at(636, 'press', w * (1 - LADDER_SIDE), 10);
  at(660, 'resize', 216, 400);
  w = 216;
  h = 400;
  for (let k = 662; k < 720; k += 12) at(k, 'tap', w / 2, h / 2);
  return ops;
}

/** Sideways by the keys: every climbing key alone and together, LEFT / RIGHT past the ends, a key twice in a step. */
function laddersKeysOps(): Op[] {
  const ops: Op[] = [];
  const at = (k: number, op: string, ...a: unknown[]) => ops.push([k, op, ...a]);
  for (let n = 0; n < 40; n++) {
    const k = 2 + n * 13;
    if (n % 7 === 3) {
      at(k, 'key', 'confirm');
      at(k, 'key', 'pee');
      at(k, 'key', 'up');
      at(k, 'key', 'action');
    } else at(k, 'key', ACTIONS[n % 4]);
    // Pressed again too soon: kept for when the gap ends (one at most).
    if (n % 6 === 1) at(k + 4, 'key', ACTIONS[(n + 1) % 4]);
    if (n % 6 === 2) at(k + 4, 'key', ACTIONS[(n + 2) % 4]);
  }
  for (const [k, a] of [[20, 'left'], [33, 'left'], [46, 'left'], [80, 'right'], [93, 'right'], [106, 'right'], [119, 'right'], [140, 'left'],
    [200, 'right'], [260, 'left'], [261, 'left'], [330, 'right'], [400, 'left'], [470, 'right']] as Array<[number, string]>) at(k, 'key', a);
  at(300, 'key', 'right');
  at(300, 'key', 'right');
  // Every palette's wall is a bank's (no stage of the game lacks one): its stone, then the plain masonry, by hand.
  at(150, 'palette', 'stone', ['#112233', '#445566', '#778899']);
  at(200, 'palette', 'wall', null);
  at(400, 'palette', 'stone', null);
  // A finger now and then, with the keys in use (the zones).
  const Z = laddersSideways(430, 200).zones;
  at(150, 'press', Z[1]!.x + 2, Z[1]!.y + 2);
  at(222, 'press', Z[0]!.x + 2, Z[0]!.y + 2);
  at(355, 'press', Z[2]!.x + Z[2]!.w - 2, Z[2]!.y + 2);
  // A side's press and a key in the same step add up: to the right edge, then a left press with LEFT (two ladders
  // over), a right press with LEFT (none), two left presses with RIGHT (one over), a right press with RIGHT (two).
  at(484, 'key', 'right');
  at(487, 'key', 'right');
  at(492, 'press', Z[0]!.x + 2, Z[0]!.y + 2);
  at(492, 'key', 'left');
  at(500, 'key', 'right');
  at(505, 'press', Z[2]!.x + 2, Z[2]!.y + 2);
  at(505, 'key', 'left');
  at(514, 'key', 'right');
  at(518, 'press', Z[0]!.x + 2, Z[0]!.y + 2);
  at(518, 'press', Z[0]!.x + 4, Z[0]!.y + 4);
  at(518, 'key', 'right');
  at(526, 'press', Z[2]!.x + 2, Z[2]!.y + 2);
  at(526, 'key', 'right');
  return ops;
}

/** A few presses, no stage (the plain masonry), played as Sbrimbrulon. */
function laddersPlainOps(): Op[] {
  const ops: Op[] = [];
  for (let k = 1; k < 280; k += 10) ops.push([k, k % 20 === 1 ? 'press' : 'key', ...(k % 20 === 1 ? [100, 400] : ['up'])]);
  return ops;
}

/** 4.2 upright by touch: strokes, two in a step, too soon, swamped, presses while bailing, afloat, to the end. */
function boatTapsOps(): Op[] {
  const ops: Op[] = [];
  const at = (k: number, op: string, ...a: unknown[]) => ops.push([k, op, ...a]);
  at(1, 'press', 100, 100);
  at(2, 'tap', 300, 150);
  at(40, 'press', 5, 5);
  at(40, 'press', 210, 395);
  at(80, 'press', 108, 200);
  for (const k of [81, 82, 83, 84]) at(k, 'press', 20 * (k - 80), 50);
  for (let k = 90; k <= 156; k += 5) at(k, 'press', k, 300);
  // Bailed out at 84 + SWAMP_TIME: strokes count again.
  for (let n = 0; n < 24; n++) {
    const k = 160 + n * 27;
    if (n % 4 === 3) at(k, 'key', ACTIONS[n % 4]);
    else at(k, n % 2 ? 'tap' : 'press', (n * 41) % 216, 60 + n * 13);
    // Now and then a second one a hair under MIN_GAP (25 steps: 0.4166 s): water, not way.
    if (n === 6 || n === 13) at(k + 25, 'press', 50, 50);
  }
  return ops;
}

/** 4.2 sideways by the keys (SQUIRE): every stroking key, two at once, one too soon, to a clean end. */
function boatKeysOps(): Op[] {
  const ops: Op[] = [];
  const at = (k: number, op: string, ...a: unknown[]) => ops.push([k, op, ...a]);
  for (let n = 0; n < 20; n++) {
    const k = 3 + n * 26;
    at(k, 'key', ACTIONS[n % 4]);
    if (n === 4) at(k, 'key', 'confirm');
    if (n === 4) at(k, 'key', 'up');
    if (n === 7) at(k + 6, 'key', 'pee');
  }
  return ops;
}

/** 7.1 upright by touch: mashed, several in a step, then fewer, then let go. */
function rowTapsOps(): Op[] {
  const ops: Op[] = [];
  const at = (k: number, op: string, ...a: unknown[]) => ops.push([k, op, ...a]);
  for (let k = 1; k <= 120; k += 6) at(k, k % 12 === 1 ? 'press' : 'tap', (k * 17) % 216, (k * 29) % 400);
  at(31, 'press', 30, 300);
  at(31, 'press', 180, 40);
  at(130, 'key', 'up');
  at(130, 'key', 'confirm');
  for (let k = 140; k <= 240; k += 15) at(k, 'key', ACTIONS[(k / 5) % 4]);
  return ops;
}

/** 7.7 sideways by the keys: two at once, a mash, then slow. */
function footKeysOps(): Op[] {
  const ops: Op[] = [];
  const at = (k: number, op: string, ...a: unknown[]) => ops.push([k, op, ...a]);
  at(1, 'key', 'up');
  at(1, 'key', 'confirm');
  for (let k = 5; k <= 185; k += 7) at(k, 'key', k % 2 ? 'action' : 'pee');
  for (let k = 190; k <= 400; k += 30) at(k, 'key', 'up');
  at(250, 'press', 215, 100);
  return ops;
}

/** A schedule in step order (stable: the ops of a step keep the order they were written in). */
function sorted(ops: Op[]): Op[] {
  return [...ops].sort((a, b) => a[0] - b[0]);
}

const SCRIPTED: Run[] = [
  { name: 'ladders_taps', game: 'ladders', stage: 'zara', playAs: 'zampano', w: 216, h: 400, difficulty: 'knight', seed: 501, touch: true, pilot: null, steps: 720, every: 1, ops: sorted(laddersTapsOps()) },
  { name: 'ladders_keys', game: 'ladders', stage: 'darkwood', playAs: 'zampano', w: 430, h: 200, difficulty: 'crusader', seed: 502, touch: false, pilot: null, steps: 560, every: 1, ops: sorted(laddersKeysOps()) },
  { name: 'ladders_plain', game: 'ladders', stage: null, playAs: 'sbrimbrulon', w: 200, h: 430, difficulty: 'squire', seed: 503, touch: true, pilot: null, steps: 300, every: 2, ops: sorted(laddersPlainOps()) },
  { name: 'boat_taps', game: 'boat', stage: 'ship', playAs: 'zampano', w: 216, h: 400, difficulty: 'knight', seed: 511, touch: true, pilot: null, steps: 1400, every: 1, ops: sorted(boatTapsOps()) },
  { name: 'boat_keys', game: 'boat', stage: 'ship', playAs: 'zampano', w: 430, h: 200, difficulty: 'squire', seed: 512, touch: false, pilot: null, steps: 1400, every: 1, ops: sorted(boatKeysOps()) },
  { name: 'row_taps', game: 'row', stage: null, playAs: 'zampano', w: 216, h: 400, difficulty: 'knight', seed: 521, touch: true, pilot: null, steps: 1400, every: 1, ops: sorted(rowTapsOps()) },
  { name: 'foot_keys', game: 'foot', stage: 'breach', playAs: 'zampano', w: 430, h: 200, difficulty: 'crusader', seed: 522, touch: false, pilot: null, steps: 1400, every: 1, ops: sorted(footKeysOps()) },
];

/** The autopilot: each difficulty at skills 0 and 1, upright and sideways by turns. */
function pilotRuns(): Run[] {
  const out: Run[] = [];
  const views: Array<[number, number]> = [[200, 430], [430, 200]];
  let n = 0;
  for (const game of ['ladders', 'boat', 'tug'] as const) {
    for (const difficulty of ['squire', 'knight', 'crusader'] as const) {
      for (const skill of [0, 1]) {
        const [w, h] = views[(n + skill) % 2]!;
        const g: GameName = game === 'tug' ? (skill ? 'foot' : 'row') : game;
        out.push({
          name: `pilot_${game}_${difficulty}_${skill}`,
          game: g,
          stage: game === 'ladders' ? 'zara' : game === 'boat' ? 'ship' : null,
          playAs: 'zampano',
          w,
          h,
          difficulty,
          seed: 600 + n * 2 + skill,
          touch: false,
          // (The boat's at Autopilot seed 1: a stroke too eager at skill 0, the splashes its pilot's eagerness makes.)
          pilot: { choice: 'first', skill, seed: game === 'boat' ? 1 : 3 },
          steps: 60 * 70,
          every: game === 'ladders' ? 5 : 2,
          ops: [],
        });
      }
      n++;
    }
  }
  return out;
}

// ------------------------------------------------------------------ recording

/** The discrete record's channels, in order. */
const CHANNELS = ['draws', 'kind', 'step', 'game', 'made', 's', 'result', 'paints', 'view', 'sounds', 'notices', 'hud', 'minis', 'meters', 'stage', 'tally', 'pilot'];

interface MiniStepState {
  game: MiniGame | null;
  banner: { tone: string; subText: string } | null;
  choice: unknown;
  phase: string;
  tries: number;
  outroT: number;
  pending: unknown;
}

interface LaddersPriv {
  view: { skin: string } | null;
  s: { rungs: number; lane: number; rung: number; slide: number; slideFrom: number; hitT: number; climbT: number; queued: boolean; spawnT: number; stones: Array<{ lane: number; r: number; warn: number }>; hits: number };
}
interface BoatPriv {
  view: { skin: string; mateKey: string | null } | null;
  s: { t: number; progress: number; water: number; lastStroke: number; swampedT: number; swamps: number };
}
interface TugPriv {
  view: { skin: string; labels: { touch: string; keys: string }; friendKey: string } | null;
  s: { t: number; pos: number; lastPull: number };
}

/** A paint handed to a view: its discrete part, its view part and its continuous part. */
type Paint = { disc: unknown[]; view: unknown[]; cont: number[] };

function layoutOf(L: LaddersLayout): unknown[] {
  const zones = (L as LaddersLayout & { zones?: Array<{ x: number; y: number; w: number; h: number }> }).zones;
  return [d(L.base), d(L.step), d(L.cover), d(L.warnY), [L.bar.x, L.bar.y, L.bar.w, L.bar.h].map(d), zones ? zones.map((z) => [z.x, z.y, z.w, z.h].map(d)) : null];
}

/** A PixelText's words (its spans' text joined). */
function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

function run(c: Run, sg: SceneGame): Fixture[] {
  const game = sv().game;
  const errors: string[] = [];
  const errorWas = console.error;
  console.error = (...args: unknown[]) => {
    errors.push(args.map(String).join(' '));
  };
  const difficultyWas = game.difficulty;
  const touchWas = game.input.usingTouch;
  game.difficulty = c.difficulty;
  const paints: Paint[] = [];
  const results: string[] = [];
  const protos = {
    ld: LaddersView.prototype.draw,
    bd: BoatView.prototype.draw,
    td: TugView.prototype.draw,
    lu: LaddersGame.prototype.update,
    bu: BoatGame.prototype.update,
    tu: TugGame.prototype.update,
  };
  LaddersView.prototype.draw = function (f: LaddersFrame) {
    paints.push({
      disc: [d(f.rung), d(f.rungs), d(f.lane), f.stones.length],
      view: [d(f.w), d(f.h), f.touch, layoutOf(f.layout), [...f.wall]],
      cont: [f.height, f.hitT, f.time],
    });
    protos.ld.call(this, f);
  };
  BoatView.prototype.draw = function (f: BoatFrame) {
    paints.push({ disc: [f.bailing, f.ready], view: [d(f.w), d(f.h), f.touch], cont: [f.progress, f.water, f.sinceStroke, f.time] });
    protos.bd.call(this, f);
  };
  TugView.prototype.draw = function (w: number, h: number, pos: number, time: number, sincePull: number, touch: boolean) {
    paints.push({ disc: [], view: [d(w), d(h), touch], cont: [pos, time, sincePull] });
    protos.td.call(this, w, h, pos, time, sincePull, touch);
  };
  const wrapUpdate = <T extends MiniGame>(was: (dt: number, ctx: StoryScene) => string) =>
    function (this: T, dt: number, ctx: StoryScene) {
      const r = was.call(this, dt, ctx);
      results.push(r);
      return r;
    };
  LaddersGame.prototype.update = wrapUpdate(protos.lu) as typeof protos.lu;
  BoatGame.prototype.update = wrapUpdate(protos.bu) as typeof protos.bu;
  TugGame.prototype.update = wrapUpdate(protos.tu) as typeof protos.tu;
  try {
    return runCounted(c, sg, game, errors, paints, results);
  } finally {
    console.error = errorWas;
    game.difficulty = difficultyWas;
    game.input.usingTouch = touchWas;
    LaddersView.prototype.draw = protos.ld;
    BoatView.prototype.draw = protos.bd;
    TugView.prototype.draw = protos.td;
    LaddersGame.prototype.update = protos.lu;
    BoatGame.prototype.update = protos.bu;
    TugGame.prototype.update = protos.tu;
  }
}

function runCounted(c: Run, sg: SceneGame, game: Game, errors: string[], paints: Paint[], results: string[]): Fixture[] {
  return counted(c.seed, (draws) => {
    const sounds: unknown[] = [];
    const audio = game.audio;
    const playWas = audio.play;
    audio.play = ((name: string, opts?: Record<string, unknown>) => {
      sounds.push([name, opts === undefined ? {} : enc(opts)]);
      return (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
    }) as typeof audio.play;
    const state = newCampaign();
    const fired: string[] = [];
    const miniSteps: Step[] = [];
    const END = card('OVER', 'THE GAME IS OVER', { seconds: 0.5 });
    const sub: SubLevelDef = {
      id: sg.id,
      title: sg.title,
      happens: 'A TEST.',
      source: 'ADAPTATION',
      script: () => {
        const m = mini(() => makeGame(c.game, sg.o), sg.opts as never);
        miniSteps.push(m);
        return [...(c.stage ? [stage(c.stage as never, [], {})] : []), m, END];
      },
    };
    const chapter = {
      number: sg.number, title: 'Test level', intro: 'A TEST.', cast: 'NOBODY', theme: 'study', music: 'medieval', subLevels: [sub],
      professor: { text: 'A TEST.' }, raiders: [],
    } as unknown as ChapterDef;
    const hooks: StoryHooks = { onFinished: () => fired.push('finished'), onMenu: () => fired.push('menu') };
    const scene = new StoryScene(game, state, chapter, sub, hooks);
    scene.playAs = c.playAs;
    scene.resize(c.w, c.h);
    const notices: unknown[] = [];
    const noticeWas = scene.notice.bind(scene);
    scene.notice = (text: string, color?: string, delay = 0) => {
      notices.push([text, color ?? null, d(delay)]);
      noticeWas(text, color, delay);
    };
    const pilot = c.pilot ? new Autopilot({ choice: c.pilot.choice, skill: c.pilot.skill, ending: 'knight', seed: c.pilot.seed }) : null;
    game.input.clearPending();
    game.input.override = null;
    game.input.usingTouch = c.touch;
    scene.pilot = pilot;
    const runner = (scene as unknown as { runner: { current: Step | null; stop(): void } }).runner;
    // The autopilot's own random numbers and timers (what its games draw from it and tick, even where no press follows).
    const pilotPriv = pilot as unknown as { rngState: number; timers: Map<string, number> } | null;
    const channels: Record<string, unknown[]> = Object.fromEntries(CHANNELS.map((n) => [n, []]));
    const last: Record<string, string> = {};
    const counts: unknown[] = [];
    const cont: number[] = [];
    let lastCount = -1;
    const record = (k: number, contToo: boolean): void => {
      const cur = runner.current;
      const ms = miniSteps[0] as unknown as MiniStepState;
      const g = ms.game;
      let s: unknown = null;
      let made: unknown = null;
      let contState: number[] = [];
      if (g instanceof LaddersGame) {
        const p = g as unknown as LaddersPriv;
        s = [d(p.s.rungs), d(p.s.lane), d(p.s.rung), p.s.queued, d(p.s.hits), p.s.stones.map((f) => d(f.lane))];
        made = p.view ? [p.view.skin] : null;
        contState = [p.s.slide, p.s.slideFrom, p.s.hitT, p.s.climbT, p.s.spawnT, ...p.s.stones.flatMap((f) => [f.r, f.warn])];
      } else if (g instanceof BoatGame) {
        const p = g as unknown as BoatPriv;
        s = [d(p.s.swamps)];
        made = p.view ? [p.view.skin, p.view.mateKey] : null;
        contState = [p.s.t, p.s.progress, p.s.water, p.s.lastStroke, p.s.swampedT];
      } else if (g instanceof TugGame) {
        const p = g as unknown as TugPriv;
        s = [];
        made = p.view ? [p.view.skin, enc(p.view.labels), p.view.friendKey] : null;
        contState = [p.s.t, p.s.pos, p.s.lastPull];
      }
      const t = g ? g.tally() : null;
      const shown = paints.splice(0);
      const ran = results.splice(0);
      const row: Record<string, unknown> = {
        draws: draws(),
        kind: cur ? cur.constructor.name : null,
        step: [ms.phase, ms.tries, enc(ms.pending), ms.banner ? [ms.banner.tone, ms.banner.subText] : null, ms.choice !== null],
        game: g ? [g.constructor.name, g.touch, d((g as unknown as { w: number }).w), d((g as unknown as { h: number }).h)] : null,
        made,
        s,
        result: ran.length ? ran : null,
        paints: shown.map((p) => p.disc),
        view: shown.map((p) => p.view),
        sounds: sounds.splice(0),
        notices: notices.splice(0),
        hud: textOf((scene.hud as unknown as { objective: unknown }).objective),
        minis: [...scene.metrics.minis],
        meters: enc(scene.state.meters),
        stage: scene.stageLayer.visible,
        tally: t ? [d(t.mistakes), d(t.clean), t.line] : null,
        pilot: pilotPriv ? [...pilotPriv.timers.keys()] : null,
      };
      for (const n of CHANNELS) {
        const text = JSON.stringify(row[n]);
        if (text === last[n]) continue;
        last[n] = text;
        channels[n]!.push([k, row[n]]);
      }
      if (!contToo) return;
      const values = [g ? g.time : 0, ms.outroT, scene.metrics.miniTime, ...contState, ...shown.flatMap((p) => p.cont)];
      if (pilotPriv) values.push(pilotPriv.rngState, ...pilotPriv.timers.values());
      if (values.length !== lastCount) {
        counts.push([k, values.length]);
        lastCount = values.length;
      }
      cont.push(...values);
    };
    scene.enter();
    if (miniSteps.length !== 1) throw new Error(`action_games dump: ${c.name}: ${miniSteps.length} mini steps`);
    record(0, true);
    let ptr = 0;
    let k = 1;
    let doneAt = -1;
    for (; k <= c.steps; k++) {
      while (ptr < c.ops.length && c.ops[ptr]![0] === k) {
        const [, op, ...a] = c.ops[ptr]!;
        if (op === 'press') game.input.pushPress(a[0] as number, a[1] as number);
        else if (op === 'tap') game.input.pushTap(a[0] as number, a[1] as number);
        else if (op === 'key') game.input.trigger(a[0] as 'action');
        else if (op === 'touch') game.input.usingTouch = a[0] as boolean;
        else if (op === 'resize') scene.resize(a[0] as number, a[1] as number);
        else if (op === 'palette') {
          // A swatch of the stage's palette (a copy) set, or taken out (null): the ladders' wall falls back to the
          // stone, then to the plain masonry.
          const wd = scene.world as unknown as { palette: Record<string, unknown> };
          const copy = { ...wd.palette };
          if (a[1] === null) delete copy[a[0] as string];
          else copy[a[0] as string] = a[1];
          wd.palette = copy;
        }
        else throw new Error(`action_games dump: op ${op}`);
        ptr++;
      }
      game.input.update(DT);
      scene.update(DT);
      scene.render(1, DT);
      if (doneAt < 0 && runner.current !== miniSteps[0]) doneAt = k;
      const end = doneAt >= 0 && k >= doneAt + 2;
      record(k, k % c.every === 0 || end || k === c.steps);
      if (end) break;
    }
    const steps = Math.min(k, c.steps);
    if (ptr !== c.ops.filter((op) => op[0] <= steps).length) throw new Error(`action_games dump: ${c.name}: an op was not applied`);
    // What a scene's exit does first (StoryScene.exit: `runner.stop()`): a mini step still running settles and clears.
    runner.stop();
    record(steps + 1, true);
    const out = {
      spec: {
        game: c.game,
        id: sg.id,
        number: sg.number,
        title: sg.title,
        stage: c.stage,
        playAs: c.playAs,
        w: c.w,
        h: c.h,
        difficulty: c.difficulty,
        seed: c.seed,
        touch: c.touch,
        pilot: c.pilot ? enc(c.pilot) : null,
        // (The ops of the steps run: a schedule may go on past the game's end.)
        ops: enc(c.ops.filter((op) => op[0] <= steps)),
      },
      o: enc(sg.o),
      opts: enc(sg.opts),
      bank: environmentArtBank(),
      every: c.every,
      steps,
      doneAt,
      channels,
      fired,
      errors: [...errors],
    };
    scene.exit();
    audio.play = playWas;
    game.input.clearPending();
    game.input.override = null;
    if (errors.length) throw new Error(`action_games dump: ${c.name}: the TS logged ${errors.join(' | ')}`);
    return [fixture(AREA, `run_${c.name}`, SRC, out), binary(AREA, `run_${c.name}_cont`, SRC, { values: cont.length, counts }, cont)];
  });
}

export async function dump(): Promise<Fixture[]> {
  const keys = ['zampano', 'zampanoKnight', 'sbrimbrulon', 'sbrimbrulonKnight', 'watson', 'watsonKnight', 'prince', 'confusioneKnight'] as CharacterKey[];
  await ensureCharacters(keys);
  const games = Object.fromEntries((Object.keys(SCENE_OF) as GameName[]).map((g) => [g, sceneGame(SCENE_OF[g])])) as Record<GameName, SceneGame>;
  return [scenes(), pilotCases(), ...[...SCRIPTED, ...pilotRuns()].flatMap((c) => run(c, games[c.game]))];
}
