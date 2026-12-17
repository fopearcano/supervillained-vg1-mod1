/**
 * The flying bridge as 7.7 plays it (src/story/minigames/bridge.ts: BridgeGame, bridgeRoughLine, BRIDGE_NOTICES;
 * godot/src/story/minigames/bridge.gd; godot/tests/unit/test_bridge_game.gd), computed in the harness's Chromium on the
 * booted game, as action_games.dump.ts does for the ladders, the tug and the boat: a StoryScene made over `__sv.game`
 * with a test chapter of level 7 (7.7's id and title, so the HUD over the board is the real one) and its one sub-level,
 * resized to the run's view and entered by hand (never pushed), its script [stage (if any), mini(() => new BridgeGame(),
 * opts), END], `opts` the options 7.7's `mini()` step gives it, the game's difficulty set for the run (and put back).
 * Math.random is the harness's stream seeded with the run's seed and counted (MiniGameStep draws once to seed the
 * game's own Rng, which the gusts draw from).
 *
 * Each run steps the scene as the game's loop does: the step's schedule ops applied first, in order (["press", x, y]:
 * `input.pushPress`, a finger going down; ["tap", x, y]: `input.pushTap`; ["release", x, y]: `input.pushRelease`, a
 * finger lifting; ["key", action]: `input.trigger`; ["touch", bool]: `input.usingTouch`; ["resize", w, h]:
 * `scene.resize`), then `game.input.update(1/60)`, `scene.update(1/60)`, `scene.render(1, 1/60)`. The scripted runs'
 * schedules are made as they run by a planner that reads the game's state (the sea and the lock before the step, a drop
 * predicted on a copy of the state: `stepBridge` draws nothing before the drop) and writes the ops it chose into the
 * spec: Godot replays that list. A run with a `pilot` is played by an Autopilot (`scene.pilot`). A run stops two steps
 * after its `mini()` step is done (the END card running), or at its `steps`; then step STEPS + 1 is recorded after
 * `runner.stop()` (what StoryScene.exit does first).
 *
 * The runs: `taps_upright` (216 x 400, KNIGHT, touch: presses in the guard (the 15th and 16th steps at its edge), a
 * lifting finger, drops short (air), a mash (STEADY!, the dull sound), presses while the wait runs, a calm miss, the
 * stone, the axe-man, the sides pressed before the drop (no haul, no click), the bite; held: the middle third, the
 * thirds' splits exactly, the sides, two on one side and one on each in a step, turned sideways (the thirds of the new
 * width) and back, the input switched to the keys and back, a tear (hauled the wrong way), the bite again and everyone
 * over); `keys_sideways` (430 x 200, CRUSADER, keys, played as Sbrimbrulon: every drop key alone, Space (pee + confirm)
 * and UP in a step, LEFT / RIGHT before the drop, LEFT twice in a step (one), LEFT and RIGHT together (none), a side
 * press with the keys in use, a tear, to the end); `plain_upright` (200 x 430, SQUIRE, no stage: the plain masonry,
 * played as Bagnaskiz, taps); and the autopilot at each difficulty at skills 0.7 and 0 (Autopilot seed 3), upright and
 * sideways, touch and keys by turns: `pilot_<difficulty>_<skill * 10>`.
 *
 * Per run, `run_<name>.json`: the spec (id, number, title, stage, playAs, view, difficulty, seed, touch, pilot, the ops
 * as [step, ...op]), `opts`, the art bank, `every`, `steps`, `doneAt`; `channels`, the discrete record, one list per
 * channel (CHANNELS), each value written only when it changes ([step, value], from step 0, the state after enter, to
 * STEPS + 1): `draws`, `kind` (the running step's TS class name), `step` (the mini step's [phase, tries, pending
 * effects, the banner [tone, subText] or null, a choice shown]), `game` ([kind, touch, w, h] or null), `worn` (the skins
 * its view was dressed in, `wear`), `s` (the state's discrete part: phase, axe, bit, crossed, misses, tears, streak,
 * cause), `glue` (the game's own: shout, shouts, lean, clearTop), `result` (what update returned this step), `told`
 * (the events `tell` was handed this step), `paints` (each frame handed to the view this step, its discrete part: w, h,
 * wall, skin, touch, phase, atTower, openings, axe, bit, cause, streak, lockMax, needleMax, band, tear, crossed,
 * crossers, lean, shout, clearTop), `sounds` ([name, options] played this step), `notices` (ctx.notice's [text, colour,
 * delay]), `nb` (scene.noticesBottom after the step), `hud`, `minis`, `meters`, `stage`, `tally`, `pilot` (the
 * autopilot's timers' keys); `run_<name>_cont.bin` (little-endian float64; its layout in `run_<name>_cont.json`, with
 * `counts` [step, n] where the number of values changes and `at`, the steps recorded): on step 0, every `every`-th
 * step, each step where `step`, `game`, `s` or `told` changed (TRIGGERS), the last step and STEPS + 1: the game's time, the mini step's
 * outroT, metrics.miniTime, the state's continuous part (t, lock, axeT, needle, tearT, crossT, gust, gustLeft, gustT,
 * freeAt), the glue's leanT and shoutT, each frame's continuous part (t, tipX, lift, lock, needle, crossing, shoutT),
 * then with an autopilot its random state and its timers' values.
 *
 * `made`: BRIDGE_NOTICES, bridgeRoughLine over counts (NaN, the infinities and -0 among them), the game as made
 * (objective, keyObjective, ending, retry, outro, hides*, tally, its state and config), 7.7's mini step's options.
 * `starts` (the art bank, then the rows): a game started on scenes of each kind (the breach's palette as it is, with a
 * wall of its own (OWN_WALL: the delivered breach's wall is its stone), its wall taken out, its wall and stone taken out,
 * no stage) at each difficulty, played as each dog: its config, its state, the skin worn and its first frame.
 * `edges`: one update (a few for a gust) of a game started on a scene with no stage (KNIGHT, seed 7) on crafted states
 * (a crafted config where the case gives one: a still sea, the end at 0 and its lift at 0; its state's fields and its
 * glue set) with crafted input (edgeCases: the guard exactly and a hair under, each drop's outcome by each key and by a
 * finger, the streak's sounds, the wait running, the arrows before the drop, the axe-man moving and the shouts by turns,
 * the shout's and the lean's time running out exactly, the thirds' splits exactly and a hair outside at three widths,
 * two on a side, one on each, sides and arrows together, every drop key held, a lifting finger, each man over, a gust, a
 * tear and nearly one): after each update its result, its state whole, the events told, the sounds, the notices, the
 * frame (discrete and continuous parts) and the glue (shout, shouts, lean, leanT, shoutT, clearTop).
 * `pilot_cases`: the pilot called once on crafted states (a sweep of the sea at each difficulty; the aim's and the
 * crest's thresholds exactly, at t = 0 where the end stands at 0 and its lift at 0; the lock exactly 0 and a hair over;
 * the look timer; no opening at all, one alone; held, the needle exactly at the hold's threshold and a hair under,
 * either side, the haul timer):
 * what it pressed, the autopilot's random state and timers.
 */
import { findSubLevel } from '../../../src/content/campaign/chapters';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StoryHooks } from '../../../src/story/engine/storyScene';
import { BRIDGE_NOTICES, BridgeGame, bridgeRoughLine } from '../../../src/story/minigames/bridge';
import { mini, type MiniGame } from '../../../src/story/minigames/miniGame';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { card } from '../../../src/story/steps/card';
import { stage } from '../../../src/story/steps/stage';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { bridgeConfig, newBridge, stepBridge, type BridgeConfig, type BridgeState } from '../../../src/systems/story/flyingBridge';
import { DIFFICULTY, STORY } from '../../../src/config';
import { BridgeView, type BridgeFrame } from '../../../src/ui/minigames/bridgeView';
import { LADDER_SIDE } from '../../../src/ui/minigames/sideways';
import { binary, d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'bridge_game';
const SRC = 'src/story/minigames/bridge.ts';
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

/** What the dump reads inside the game (its private fields, as scripts/story-smoke.mjs reads `s` and `cfg`). */
interface Priv {
  s: BridgeState;
  cfg: BridgeConfig;
  shout: string;
  shoutT: number;
  shouts: number;
  skin: string;
  wall: readonly string[];
  lean: number;
  leanT: number;
  clearTop: number;
}
const priv = (g: BridgeGame) => g as unknown as Priv;

interface MiniStepPriv {
  play?: string;
  factory?: () => MiniGame;
  options?: Record<string, unknown>;
}

interface SceneOf {
  id: string;
  number: number;
  title: string;
  opts: Record<string, unknown>;
}

/** 7.7's bridge: its sub-level and its mini step's options (the one mini step whose factory makes a BridgeGame). */
function sceneOf(): SceneOf {
  const found = findSubLevel('7.7');
  if (!found) throw new Error('bridge_game dump: no sub-level 7.7');
  const sub = found.chapter.subLevels[found.index]!;
  const steps = sub.script() as unknown as MiniStepPriv[];
  const hits: SceneOf[] = [];
  for (const st of steps) {
    if (st.play !== 'mini' || !st.factory) continue;
    const g = st.factory();
    if (g instanceof BridgeGame) hits.push({ id: '7.7', number: found.chapter.number, title: sub.title, opts: st.options ?? {} });
  }
  if (hits.length !== 1) throw new Error(`bridge_game dump: 7.7 plays ${hits.length} bridges`);
  return hits[0]!;
}

/** A state's fields in the TS literal's order (newBridge's). */
function stateOf(s: BridgeState): unknown {
  return enc({ ...s });
}

// ------------------------------------------------------------------ what it is made of

function made(sc: SceneOf): Fixture {
  const g = new BridgeGame();
  const p = priv(g);
  const t = g.tally();
  const counts = [...Array.from({ length: 121 }, (_, k) => k), 1.5, -1, 1e21, 0.1 + 0.2, NaN, Infinity, -Infinity, -0];
  return fixture(AREA, 'made', SRC, {
    notices: BRIDGE_NOTICES,
    lines: counts.map((n) => [d(n), bridgeRoughLine(n)]),
    game: {
      kind: g.constructor.name,
      objective: g.objective,
      keyObjective: g.keyObjective,
      ending: enc(g.ending),
      retry: g.retry,
      outro: d(g.outro),
      hidesStage: g.hidesStage,
      hidesPlayer: g.hidesPlayer,
      hushMusic: g.hushMusic,
      tally: t ? [d(t.mistakes), d(t.clean), t.line] : null,
      s: stateOf(p.s),
      cfg: enc(p.cfg),
      skin: p.skin,
      wall: [...p.wall],
      glue: [p.shout, d(p.shoutT), d(p.shouts), d(p.lean), d(p.leanT), d(p.clearTop)],
    },
    scene: { id: sc.id, number: sc.number, title: sc.title, opts: enc(sc.opts) },
  });
}

// ------------------------------------------------------------------ the scene

/** The frames and the skins its views were handed, the results of its updates and the events it told (the wraps'). */
interface Log {
  frames: BridgeFrame[];
  worn: string[];
  results: string[];
  told: string[];
}

/** Runs `fn` with the views', the game's update's and its tell's calls written into a fresh Log. */
function logged<T>(fn: (log: Log) => T): T {
  const log: Log = { frames: [], worn: [], results: [], told: [] };
  const protos = {
    draw: BridgeView.prototype.draw,
    wear: BridgeView.prototype.wear,
    update: BridgeGame.prototype.update,
    tell: (BridgeGame.prototype as unknown as { tell: (e: string, ctx: StoryScene) => void }).tell,
  };
  BridgeView.prototype.draw = function (f: BridgeFrame) {
    log.frames.push(f);
    protos.draw.call(this, f);
  };
  BridgeView.prototype.wear = function (skin: CharacterKey) {
    log.worn.push(skin);
    protos.wear.call(this, skin);
  };
  BridgeGame.prototype.update = function (dt: number, ctx: StoryScene) {
    const r = protos.update.call(this, dt, ctx);
    log.results.push(r);
    return r;
  };
  (BridgeGame.prototype as unknown as { tell: (e: string, ctx: StoryScene) => void }).tell = function (e: string, ctx: StoryScene) {
    log.told.push(e);
    protos.tell.call(this, e, ctx);
  };
  try {
    return fn(log);
  } finally {
    BridgeView.prototype.draw = protos.draw;
    BridgeView.prototype.wear = protos.wear;
    BridgeGame.prototype.update = protos.update;
    (BridgeGame.prototype as unknown as { tell: (e: string, ctx: StoryScene) => void }).tell = protos.tell;
  }
}

/** A test chapter of level 7 whose one sub-level (7.7's id and title) plays `script`. */
function chapterOf(sc: SceneOf, script: () => Step[]): { chapter: ChapterDef; sub: SubLevelDef } {
  const sub: SubLevelDef = { id: sc.id, title: sc.title, happens: 'A TEST.', source: 'ADAPTATION', script };
  const chapter = {
    number: sc.number, title: 'Test level', intro: 'A TEST.', cast: 'NOBODY', theme: 'study', music: 'medieval', subLevels: [sub],
    professor: { text: 'A TEST.' }, raiders: [],
  } as unknown as ChapterDef;
  return { chapter, sub };
}

/** A frame's discrete part. */
function frameDisc(f: BridgeFrame): unknown[] {
  return [
    d(f.w), d(f.h), [...f.wall], f.skin, f.touch, f.phase, f.atTower, f.openings.map(d), d(f.axe), d(f.bit), f.cause, d(f.streak),
    d(f.lockMax), d(f.needleMax), d(f.band), d(f.tear), d(f.crossed), d(f.crossers), d(f.lean), f.shout, d(f.clearTop),
  ];
}

/** A frame's continuous part. */
function frameCont(f: BridgeFrame): number[] {
  return [f.t, f.tipX, f.lift, f.lock, f.needle, f.crossing, f.shoutT];
}

// ------------------------------------------------------------------ the starts

type Palette = 'as is' | 'a wall of its own' | 'no wall' | 'no wall, no stone' | 'no stage';

/** A wall unlike any stone (the delivered breach's wall is its stone: 'as is' cannot tell which the game reads first). */
const OWN_WALL = ['#102030', '#405060', '#708090'];

/** A game started on a scene of each kind, at each difficulty, played as each dog: what it read. */
function starts(sc: SceneOf): Fixture {
  return seeded(731, () => startsIn(sc));
}

function startsIn(sc: SceneOf): Fixture {
  const game = sv().game;
  const difficultyWas = game.difficulty;
  const out: unknown[] = [];
  try {
    for (const palette of ['as is', 'a wall of its own', 'no wall', 'no wall, no stone', 'no stage'] as Palette[]) {
      for (const difficulty of ['squire', 'knight', 'crusader'] as const) {
        for (const playAs of ['zampano', 'sbrimbrulon', 'bagnaskiz'] as const) {
          game.difficulty = difficulty;
          const steps: Step[] = [...(palette === 'no stage' ? [] : [stage('breach' as never, [], {})]), card('WAIT', 'A TEST', { seconds: 99 })];
          const { chapter, sub } = chapterOf(sc, () => steps);
          const hooks: StoryHooks = { onFinished: () => {}, onMenu: () => {} };
          const scene = new StoryScene(game, newCampaign(), chapter, sub, hooks);
          scene.playAs = playAs;
          scene.resize(216, 400);
          scene.enter();
          if (palette === 'a wall of its own') {
            const wd = scene.world as unknown as { palette: Record<string, unknown> };
            wd.palette = { ...wd.palette, wall: [...OWN_WALL] };
          }
          if (palette === 'no wall' || palette === 'no wall, no stone') {
            const wd = scene.world as unknown as { palette: Record<string, unknown> };
            const copy = { ...wd.palette };
            delete copy.wall;
            if (palette === 'no wall, no stone') delete copy.stone;
            wd.palette = copy;
          }
          const row = logged((log) => {
            const g = new BridgeGame();
            g.layout(216, 400);
            g.start(scene);
            g.redraw();
            const p = priv(g);
            const f = log.frames.at(-1)!;
            return {
              palette, difficulty, playAs,
              cfg: enc(p.cfg), s: stateOf(p.s), skin: p.skin, wall: [...p.wall], worn: [...log.worn],
              frame: [frameDisc(f), frameCont(f).map(d)], frames: log.frames.length,
            };
          });
          out.push(row);
          scene.exit();
          game.input.clearPending();
        }
      }
    }
  } finally {
    game.difficulty = difficultyWas;
  }
  return fixture(AREA, 'starts', SRC, { bank: environmentArtBank(), rows: out });
}

// ------------------------------------------------------------------ the pilot at its thresholds

/** The double just under `x` (x > 0). */
function below(x: number): number {
  const v = new DataView(new ArrayBuffer(8));
  v.setFloat64(0, x);
  v.setBigUint64(0, v.getBigUint64(0) - 1n);
  return v.getFloat64(0);
}

/** What a pilot call left: the actions it pressed (each consumed, then the input emptied), its random state, its timers. */
function pilotResult(p: Autopilot, game: Game): unknown {
  const pr = p as unknown as { rngState: number; timers: Map<string, number> };
  const pressed = ['action', 'left', 'right', 'confirm'].map((a) => game.input.consume(a as 'action'));
  game.input.clearPending();
  return [pressed, pr.rngState, [...pr.timers].map(([k, v]) => [k, d(v)])];
}

interface PilotCase {
  /** The game's config (the tuned one at a difficulty, or one crafted at a threshold). */
  cfg: BridgeConfig;
  phase: 'drop' | 'hold';
  t: number;
  axe: number;
  lock: number;
  needle: number;
  skill: number;
  seed: number;
  timers: Array<[string, number]>;
}

/**
 * Autopilot seeds whose first draw makes the unskilled player rash: three under BRIDGE_RASH * 0.6 (rash at skills 0
 * and 0.4), two between it and BRIDGE_RASH (rash at skill 0 only).
 */
function rashSeeds(): number[] {
  const P = STORY.PILOT;
  const under: number[] = [];
  const between: number[] = [];
  for (let seed = 1; seed < 1e6 && (under.length < 3 || between.length < 2); seed++) {
    const r = new Autopilot({ choice: 'first', skill: 0, ending: 'knight', seed }).random();
    if (r < P.BRIDGE_RASH * (1 - 0.4)) {
      if (under.length < 3) under.push(seed);
    } else if (r < P.BRIDGE_RASH && between.length < 2) between.push(seed);
  }
  return [...under, ...between];
}

function pilotCases(): Fixture {
  const game = sv().game;
  const ctx = { game } as unknown as StoryScene;
  game.input.clearPending();
  const P = STORY.PILOT;
  const cases: PilotCase[] = [];
  // A sweep of the sea at each difficulty: the end's place and lift every 0.1 s, the axe-man at each opening in turn,
  // the skills in turn, now and then a wait still running (the pilot looks no further).
  for (const difficulty of ['squire', 'knight', 'crusader'] as const) {
    const cfg = bridgeConfig(STORY.BRIDGE, DIFFICULTY.LEVELS[difficulty].BRIDGE_WINDOW);
    for (let k = 0; k < 130; k++) {
      cases.push({ cfg, phase: 'drop', t: k / 10, axe: k % 3, lock: k % 11 === 5 ? 0.2 : 0, needle: 0, skill: [0, 0.4, 0.7, 1][k % 4]!, seed: 3 + (k % 5), timers: [] });
    }
  }
  // At t = 0 the end stands at 0 across and its lift is 0: the crest at 0 puts it at the tower, a hair over 0 not. An
  // opening exactly at the aim is not good enough, a hair under it is (the drop bites there: the aim is under BITE_X);
  // the axe-man on it spoils it; the unskilled player is rash now and then (the seeds whose first draw is under
  // BRIDGE_RASH at skill 0.4, then under it at skill 0 only: rashSeeds).
  const base = STORY.BRIDGE as BridgeConfig;
  const rash = rashSeeds();
  for (const skill of [0, 0.4, 1]) {
    const aim = base.BITE_X * (P.BRIDGE_AIM + P.BRIDGE_AIM_UNSKILLED * (1 - skill));
    for (const [crest, opening, axe] of [
      [0, aim, 1], [0, below(aim), 1], [0, -aim, 1], [0, -below(aim), 1], [0, below(aim), 0], [Number.MIN_VALUE, below(aim), 1],
      [0, base.BITE_X, 1], [0, 0, 1],
    ] as Array<[number, number, number]>) {
      const cfg = { ...base, CREST: crest, OPENINGS: [opening, 0.6] };
      for (const seed of skill === 1 ? [1, 2] : [1, 2, ...rash]) {
        cases.push({ cfg, phase: 'drop', t: 0, axe, lock: 0, needle: 0, skill, seed, timers: [] });
      }
    }
    const cfg = { ...base, CREST: 0, OPENINGS: [below(aim), 0.6] };
    for (const [lock, timers] of [
      [0, [['bridge-look', 0]]], [0, [['bridge-look', 1e-9]]], [0, [['bridge-look', -0.01]]], [1e-9, []], [Number.MIN_VALUE, []], [-0, []],
    ] as Array<[number, Array<[string, number]>]>) {
      cases.push({ cfg, phase: 'drop', t: 0, axe: 1, lock, needle: 0, skill, seed: 3, timers });
    }
  }
  // No opening at all (a crafted config): the nearest is the first, past the list (undefined: NaN in the sum), never
  // near enough to drop on, the axe-man there or elsewhere; and one opening alone, near and far.
  for (const openings of [[], [0.05], [0.9]] as number[][]) {
    const cfg = { ...base, CREST: 0, OPENINGS: openings };
    for (const skill of [0, 1]) {
      for (const axe of [0, 1]) cases.push({ cfg, phase: 'drop', t: 0, axe, lock: 0, needle: 0, skill, seed: 1, timers: [] });
    }
  }
  // Held: the needle exactly at the hold's threshold (it hauls), a hair under it (it waits), either side; the timer.
  for (const difficulty of ['squire', 'knight', 'crusader'] as const) {
    const cfg = bridgeConfig(STORY.BRIDGE, DIFFICULTY.LEVELS[difficulty].BRIDGE_WINDOW);
    for (const skill of [0, 0.4, 0.7, 1]) {
      const thr = cfg.BAND * (P.BRIDGE_HOLD + P.BRIDGE_HOLD_UNSKILLED * (1 - skill));
      for (const needle of [thr, below(thr), -thr, -below(thr), 0, -0, 1.2, -1.2, 0.5]) {
        cases.push({ cfg, phase: 'hold', t: 3, axe: 1, lock: 0, needle, skill, seed: 3, timers: [] });
      }
      for (const timers of [[['bridge-haul', 0]], [['bridge-haul', 1e-9]], [['bridge-look', 5], ['bridge-haul', -1]]] as Array<Array<[string, number]>>) {
        cases.push({ cfg, phase: 'hold', t: 3, axe: 1, lock: 0, needle: -thr, skill, seed: 3, timers });
      }
    }
  }
  // The configs once (each case names its own by index).
  const cfgs: BridgeConfig[] = [];
  const out: unknown[] = [];
  for (const c of cases) {
    if (!cfgs.includes(c.cfg)) cfgs.push(c.cfg);
    const g = new BridgeGame();
    const p = priv(g);
    p.cfg = c.cfg;
    p.s = newBridge(c.cfg);
    Object.assign(p.s, { phase: c.phase, t: c.t, axe: c.axe, lock: c.lock, needle: c.needle, bit: c.phase === 'hold' ? 1 : -1 });
    const pilot = new Autopilot({ choice: 'first', skill: c.skill, ending: 'knight', seed: c.seed });
    for (const [k, v] of c.timers) (pilot as unknown as { timers: Map<string, number> }).timers.set(k, v);
    g.pilot(DT, ctx, pilot);
    // [config, phase, t, axe, lock, needle, skill, seed, timers, [pressed, rng state, timers after]]
    out.push([
      cfgs.indexOf(c.cfg), c.phase, d(c.t), d(c.axe), d(c.lock), d(c.needle), d(c.skill), c.seed,
      c.timers.map(([k, v]) => [k, d(v)]), pilotResult(pilot, game),
    ]);
  }
  return fixture(AREA, 'pilot_cases', SRC, { cfgs: cfgs.map((x) => enc(x)), cases: out });
}

// ------------------------------------------------------------------ one step on crafted states

/** A crafted state for one or a few updates: the game laid out at w x h, started on a scene with no stage (KNIGHT), its
 * state's fields, its config (a crafted one replaces the tuned) and its glue set, then the input ops, then updates. */
interface EdgeCase {
  name: string;
  w: number;
  h: number;
  touch: boolean;
  set: Partial<BridgeState>;
  cfg?: Partial<BridgeConfig>;
  glue?: Partial<{ shout: string; shoutT: number; shouts: number; lean: number; leanT: number }>;
  ops: Array<[string, ...unknown[]]>;
  steps?: number;
}

/** A sea that stands still: the end at 0 across, its lift 0 (the crest at 0: at the tower; at 1: short of it). */
const STILL = { SWING_RATE: 0, SWELL_RATE: 0, CREST: 0 };

function edgeCases(): EdgeCase[] {
  const G = STORY.CHOICE_GUARD;
  const B = STORY.BRIDGE;
  const out: EdgeCase[] = [];
  const held = { phase: 'hold' as const, bit: 1, needle: 0, gustT: 99, t: 3 };
  // The guard's edge: a press with the sea's clock exactly at it (a drop), a hair under it (none).
  for (const [name, at] of [['the guard exactly', G], ['a hair under the guard', below(G)], ['past the guard', G + 0.1]] as Array<[string, number]>) {
    out.push({ name: `${name}, a finger`, w: 216, h: 400, touch: true, set: { t: at }, ops: [['press', 108, 300]] });
    out.push({ name: `${name}, ACTION`, w: 216, h: 400, touch: false, set: { t: at }, ops: [['key', 'action']] });
  }
  // What a drop does on a still sea (the axe-man held at his opening): bite, the axe-man, the stone, short; each key.
  const drops: Array<[string, Partial<BridgeConfig>, number]> = [
    ['bite', { ...STILL, OPENINGS: [-0.6, 0, 0.6] }, 2],
    ['axe', { ...STILL, OPENINGS: [-0.6, 0, 0.6] }, 1],
    ['stone', { ...STILL, OPENINGS: [-0.5, 0.5] }, 0],
    ['air', { ...STILL, CREST: 1, OPENINGS: [-0.6, 0, 0.6] }, 1],
  ];
  for (const [name, cfg, axe] of drops) {
    for (const key of ['up', 'confirm', 'pee', 'action']) {
      out.push({ name: `${name}, ${key}`, w: 216, h: 400, touch: false, set: { t: 1, axe, axeT: 99 }, cfg, ops: [['key', key]] });
    }
    // In a row (less than MASH_GAP after the last wait ran out): the streak's second and third, the dull sound.
    for (const streak of [0, 1, 2, 5]) {
      out.push({ name: `${name}, after a streak of ${streak}`, w: 216, h: 400, touch: true, set: { t: 1, axe, axeT: 99, streak, freeAt: 0.9 }, cfg, ops: [['press', 50, 50]] });
    }
    // The wait running: nothing drops; the sides and LEFT / RIGHT before the drop: no haul, no click.
    out.push({ name: `${name}, the wait running`, w: 216, h: 400, touch: true, set: { t: 1, axe, axeT: 99, lock: 0.5 }, cfg, ops: [['press', 50, 50], ['key', 'up']] });
    out.push({ name: `${name}, LEFT and RIGHT before the drop`, w: 216, h: 400, touch: false, set: { t: 1, axe, axeT: 99 }, cfg, ops: [['key', 'left'], ['key', 'right']] });
  }
  // The axe-man moving: Mourtzouphlos's shouts, by turns (GO THITHER! first).
  for (const shouts of [0, 1, 2, 3]) {
    out.push({ name: `the axe-man moves, shout ${shouts}`, w: 216, h: 400, touch: true, set: { t: 1, axe: 0, axeT: DT / 2 }, cfg: { ...STILL, OPENINGS: [-0.6, 0, 0.6] }, glue: { shouts }, ops: [] });
  }
  // The shout's and the lean's time running out: exactly to 0, a hair over, a hair under.
  for (const left of [DT, 2 * DT, below(DT), DT + 1e-12, 0]) {
    out.push({ name: `the shout and the lean ${left}`, w: 216, h: 400, touch: true, set: { ...held }, glue: { shout: 'GO THITHER!', shoutT: left, lean: 1, leanT: left }, ops: [] });
  }
  // Held, the thirds' splits at three widths: exactly at each (the middle), a hair outside (a side).
  for (const [w, h] of [[216, 400], [430, 200], [341, 211]] as Array<[number, number]>) {
    const L = w * LADDER_SIDE;
    const R = w * (1 - LADDER_SIDE);
    for (const [name, x] of [['the left split', L], ['a hair left of it', below(L)], ['the right split', R], ['a hair right of it', R + R * 2 ** -52], ['the middle', w / 2], ['the left edge', 0], ['the right edge', w]] as Array<[string, number]>) {
      out.push({ name: `${w} x ${h}: ${name}`, w, h, touch: true, set: { ...held }, ops: [['press', x, h - 19]] });
    }
  }
  // Held: two on one side (two hauls: the lean is the side), one on each (none: no click, the lean runs out), a side
  // and an arrow, both arrows, an arrow twice (one), every drop key (nothing drops: she is held).
  out.push({ name: 'two on the left', w: 216, h: 400, touch: true, set: { ...held }, ops: [['press', 5, 380], ['press', 9, 380]] });
  out.push({ name: 'two on the right', w: 216, h: 400, touch: true, set: { ...held }, ops: [['press', 210, 380], ['tap', 205, 380]] });
  out.push({ name: 'one on each side', w: 216, h: 400, touch: true, set: { ...held }, glue: { lean: -1, leanT: 0.1 }, ops: [['press', 5, 380], ['press', 210, 380]] });
  out.push({ name: 'the left side and RIGHT', w: 216, h: 400, touch: false, set: { ...held }, glue: { lean: 1, leanT: 0.1 }, ops: [['press', 5, 380], ['key', 'right']] });
  out.push({ name: 'LEFT and the left side', w: 216, h: 400, touch: false, set: { ...held }, ops: [['key', 'left'], ['press', 5, 380]] });
  out.push({ name: 'LEFT and RIGHT', w: 216, h: 400, touch: false, set: { ...held }, ops: [['key', 'left'], ['key', 'right']] });
  out.push({ name: 'LEFT twice', w: 216, h: 400, touch: false, set: { ...held }, ops: [['key', 'left'], ['key', 'left']] });
  out.push({ name: 'RIGHT', w: 216, h: 400, touch: false, set: { ...held }, ops: [['key', 'right']] });
  out.push({ name: 'every drop key, held', w: 216, h: 400, touch: false, set: { ...held }, ops: [['key', 'up'], ['key', 'confirm'], ['key', 'pee'], ['key', 'action']] });
  out.push({ name: 'a lifting finger on the left, held', w: 216, h: 400, touch: true, set: { ...held }, ops: [['release', 5, 380]] });
  // The men going over: each one's notice (Andrew, the other knight, folk a plenty), none after, the last lashes her.
  for (let crossed = 0; crossed < B.CROSSERS; crossed++) {
    out.push({ name: `over: ${crossed} before`, w: 216, h: 400, touch: true, set: { ...held, crossed, crossT: B.CROSS_EACH - DT / 2 }, ops: [] });
  }
  // A gust (two of the game's draws), a tear, and a tear's edge.
  out.push({ name: 'a gust', w: 216, h: 400, touch: true, set: { ...held, gustT: DT / 2 }, ops: [], steps: 3 });
  out.push({ name: 'a tear', w: 216, h: 400, touch: true, set: { ...held, needle: B.TEAR + 0.2, tearT: B.TEAR_TIME - DT / 2 }, ops: [] });
  out.push({ name: 'nearly a tear', w: 216, h: 400, touch: true, set: { ...held, needle: B.TEAR + 0.2, tearT: B.TEAR_TIME - 2 * DT }, ops: [] });
  return out;
}

/** Each crafted case played: what every update left (see edgeCases). */
function edges(sc: SceneOf): Fixture {
  return seeded(741, () => edgesIn(sc));
}

function edgesIn(sc: SceneOf): Fixture {
  const game = sv().game;
  const difficultyWas = game.difficulty;
  const touchWas = game.input.usingTouch;
  game.difficulty = 'knight';
  const out: unknown[] = [];
  try {
    for (const c of edgeCases()) {
      const { chapter, sub } = chapterOf(sc, () => []);
      const hooks: StoryHooks = { onFinished: () => {}, onMenu: () => {} };
      const scene = new StoryScene(game, newCampaign(), chapter, sub, hooks);
      scene.resize(c.w, c.h);
      const notices: unknown[] = [];
      const noticeWas = scene.notice.bind(scene);
      scene.notice = (text: string, color?: string, delay = 0) => {
        notices.push([text, color ?? null, d(delay)]);
        noticeWas(text, color, delay);
      };
      const sounds: unknown[] = [];
      const audio = game.audio;
      const playWas = audio.play;
      audio.play = ((name: string, opts?: Record<string, unknown>) => {
        sounds.push([name, opts === undefined ? {} : enc(opts)]);
        return (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
      }) as typeof audio.play;
      game.input.clearPending();
      game.input.override = null;
      game.input.usingTouch = c.touch;
      try {
        const rows = logged((log) => {
          const g = new BridgeGame();
          g.seed(7);
          g.layout(c.w, c.h);
          g.start(scene);
          const p = priv(g);
          if (c.cfg) p.cfg = { ...p.cfg, ...c.cfg } as BridgeConfig;
          Object.assign(p.s, c.set);
          Object.assign(p, c.glue ?? {});
          g.touch = c.touch;
          for (const [name, ...a] of c.ops) {
            if (name === 'press') game.input.pushPress(a[0] as number, a[1] as number);
            else if (name === 'tap') game.input.pushTap(a[0] as number, a[1] as number);
            else if (name === 'release') game.input.pushRelease(a[0] as number, a[1] as number);
            else if (name === 'key') game.input.trigger(a[0] as 'action');
            else throw new Error(`bridge_game dump: edge op ${name}`);
          }
          const steps: unknown[] = [];
          log.frames.length = 0;
          for (let k = 0; k < (c.steps ?? 1); k++) {
            g.time += DT;
            const r = g.update(DT, scene);
            const f = log.frames.at(-1)!;
            steps.push([
              r, stateOf(p.s), log.told.splice(0), sounds.splice(0), notices.splice(0), frameDisc(f), frameCont(f).map(d),
              [p.shout, d(p.shouts), d(p.lean), d(p.leanT), d(p.shoutT), d(p.clearTop)],
            ]);
            log.frames.length = 0;
          }
          return { cfg: enc(p.cfg), steps };
        });
        out.push({ ...enc(c) as object, ...rows });
      } finally {
        audio.play = playWas;
        game.input.clearPending();
        game.input.override = null;
      }
    }
  } finally {
    game.difficulty = difficultyWas;
    game.input.usingTouch = touchWas;
  }
  return fixture(AREA, 'edges', SRC, out);
}

// ------------------------------------------------------------------ the runs

/** A schedule op: [step, op, ...args]. */
type Op = [number, string, ...unknown[]];

/** The planner of a scripted run: the ops for step `k`, from the game's state before it (null before the game starts). */
type Planner = (k: number, g: BridgeGame | null, w: number, h: number) => Op[];

interface Run {
  name: string;
  stage: string | null;
  playAs: 'zampano' | 'sbrimbrulon' | 'bagnaskiz';
  w: number;
  h: number;
  difficulty: 'squire' | 'knight' | 'crusader';
  seed: number;
  touch: boolean;
  pilot: { choice: 'first'; skill: number; seed: number } | null;
  steps: number;
  every: number;
  plan: (() => Planner) | null;
}

/** What a drop made at the next step would do ('' when none would be made: the wait still running): on a copy. */
function predict(g: BridgeGame): string {
  const p = priv(g);
  if (p.s.phase !== 'drop' || p.s.t < STORY.CHOICE_GUARD) return '';
  const c = { ...p.s };
  const ev = stepBridge(c, { drop: true, haul: 0 }, DT, () => 0.5, p.cfg);
  return ev.find((e) => e === 'bite' || e === 'air' || e === 'stone' || e === 'axe') ?? '';
}

const DROP_KEYS = ['confirm', 'action', 'pee', 'up'] as const;

/**
 * The scripted runs' planner (see the header). `keys`: drops and hauls by the keys (else by fingers); `wrongWayAt`:
 * once so many men are over, he hauls the wrong way until she tears; `turn`: turned to [w, h] once a man is over, and
 * to [w2, h2] once three are (while held);
 * `extras`: the run's odd presses (the guard's edge, a lifting finger, the sides before the drop...).
 */
function planner(o: { keys: boolean; wrongWayAt: number; turn: [number, number, number, number] | null; extras: boolean }): () => Planner {
  return () => {
    // The drops wanted in order before the first bite: a calm miss, a mash, a calm miss, the stone, the axe-man.
    const goals = o.extras ? ['air', 'mash', 'calm', 'stone', 'axe', 'bite'] : ['bite'];
    let goal = 0;
    let waited = 0;
    let lastHaul = -99;
    let tore = false;
    let turned = 0;
    let keyN = 0;
    let lockedPresses = 0;
    let freeSince = -1;
    const dropOp = (k: number, w: number, h: number): Op[] => {
      if (o.keys) {
        const n = keyN++;
        // Every drop key alone; now and then Space (pee + confirm) and UP together: one drop.
        if (n % 5 === 4) return [[k, 'key', 'pee'], [k, 'key', 'confirm'], [k, 'key', 'up']];
        return [[k, 'key', DROP_KEYS[n % 4]!]];
      }
      const n = keyN++;
      return [[k, n % 2 ? 'tap' : 'press', (w * ((n * 37) % 100)) / 100, h - 19 - (n % 3) * 40]];
    };
    const haulOp = (k: number, dir: number, w: number, h: number): Op[] => {
      if (o.keys) return [[k, 'key', dir < 0 ? 'left' : 'right']];
      return [[k, 'press', dir < 0 ? 8 + (k % 5) : w - 8 - (k % 5), h - 19]];
    };
    return (k, g, w, h) => {
      const ops: Op[] = [];
      if (o.extras) {
        // In the guard (meant for the card before it): dropped, never kept. A finger lifting drops nothing ever.
        if (k === 1) ops.push([k, 'press', w / 2, 300], [k, 'key', 'action']);
        if (k === 2) ops.push([k, 'release', w / 2, 300]);
        if (k === 7) ops.push([k, 'tap', 10, 380], [k, 'key', 'up']);
        // The guard's edge: the 15th step's sea time is 14/60, the 16th's 15/60 (summed: a hair either side of it).
        if (k === 15 || k === 16) ops.push([k, o.keys ? 'key' : 'press', ...(o.keys ? ['confirm'] : [w / 2, 200])]);
      }
      if (!g || k <= 16) return ops;
      const p = priv(g);
      const s = p.s;
      if (s.tears > 0) tore = true;
      // Won: its end held on the board, nothing more to press.
      if (s.crossed >= p.cfg.CROSSERS) return ops;
      if (s.phase === 'drop') {
        const want = goals[Math.min(goal, goals.length - 1)]!;
        // Before the drop the ropes have nothing to haul: the sides and LEFT / RIGHT now and then.
        if (o.extras && k % 23 === 0) ops.push(...(o.keys ? [[k, 'key', k % 2 ? 'left' : 'right'] as Op] : []), [k, 'press', k % 2 ? 4 : w - 4, h - 19]);
        if (s.lock > 0) {
          // Presses while the wait runs drop nothing (a few).
          if (o.extras && lockedPresses < 4 && k % 9 === 0) {
            lockedPresses++;
            ops.push(...dropOp(k, w, h));
          }
          freeSince = -1;
          return ops;
        }
        if (freeSince < 0) freeSince = k;
        const next = predict(g);
        waited++;
        const go =
          (want === 'mash' && next !== '' && next !== 'bite') ||
          (want === 'air' && next === 'air') ||
          // A calm miss: past MASH_GAP after the wait ran out (so the streak starts again).
          (want === 'calm' && next === 'air' && (k - freeSince) * DT > p.cfg.MASH_GAP + 0.05) ||
          (want === next && (want === 'stone' || want === 'axe' || want === 'bite')) ||
          // A goal the sea does not bring within 15 s is let go (the next one is tried).
          (want !== 'bite' && waited > 900 && next !== '' && next !== 'bite');
        if (go) {
          ops.push(...dropOp(k, w, h));
          goal++;
          waited = 0;
        }
        return ops;
      }
      // Held.
      goal = goals.length - 1;
      const n = s.needle;
      if (o.turn && turned === 0 && s.crossed >= 1) {
        ops.push([k, 'resize', o.turn[0], o.turn[1]]);
        turned = 1;
        return ops;
      }
      if (o.turn && turned === 1 && s.crossed >= 3) {
        ops.push([k, 'resize', o.turn[2], o.turn[3]]);
        turned = 2;
        return ops;
      }
      if (o.extras && k % 31 === 0) {
        if (o.keys) {
          // LEFT twice in a step (one), LEFT and RIGHT together (none), a side's press with the keys in use.
          const m = (k / 31) % 3;
          if (m === 0) ops.push([k, 'key', 'left'], [k, 'key', 'left']);
          else if (m === 1) ops.push([k, 'key', 'left'], [k, 'key', 'right']);
          else ops.push([k, 'press', n > 0 ? 6 : w - 6, h - 19]);
        } else {
          // The middle third, the splits exactly (neither side), both sides at once, two on one side.
          const m = (k / 31) % 5;
          if (m === 0) ops.push([k, 'press', w / 2, h / 2]);
          else if (m === 1) ops.push([k, 'press', w * LADDER_SIDE, h - 19]);
          else if (m === 2) ops.push([k, 'tap', w * (1 - LADDER_SIDE), h - 19]);
          else if (m === 3) ops.push([k, 'press', 5, h - 19], [k, 'press', w - 5, h - 19]);
          else ops.push(...haulOp(k, n > 0 ? -1 : 1, w, h), ...haulOp(k, n > 0 ? -1 : 1, w, h));
        }
        lastHaul = k;
        return ops;
      }
      if (o.extras && !o.keys && k % 97 === 0) ops.push([k, 'touch', k % 2 === 0]);
      if (!tore && s.crossed >= o.wrongWayAt) {
        // The wrong way, until she tears.
        if (k - lastHaul >= 4) {
          ops.push(...haulOp(k, n >= 0 ? 1 : -1, w, h));
          lastHaul = k;
        }
        return ops;
      }
      if (Math.abs(n) > 0.18 && k - lastHaul >= 7) {
        ops.push(...haulOp(k, n > 0 ? -1 : 1, w, h));
        lastHaul = k;
      }
      return ops;
    };
  };
}

const SCRIPTED: Run[] = [
  {
    name: 'taps_upright', stage: 'breach', playAs: 'zampano', w: 216, h: 400, difficulty: 'knight', seed: 701, touch: true,
    pilot: null, steps: 60 * 150, every: 10, plan: planner({ keys: false, wrongWayAt: 2, turn: [430, 200, 216, 400], extras: true }),
  },
  {
    name: 'keys_sideways', stage: 'breach', playAs: 'sbrimbrulon', w: 430, h: 200, difficulty: 'crusader', seed: 702, touch: false,
    pilot: null, steps: 60 * 150, every: 10, plan: planner({ keys: true, wrongWayAt: 3, turn: null, extras: true }),
  },
  {
    name: 'plain_upright', stage: null, playAs: 'bagnaskiz', w: 200, h: 430, difficulty: 'squire', seed: 703, touch: true,
    pilot: null, steps: 60 * 90, every: 10, plan: planner({ keys: false, wrongWayAt: 99, turn: [341, 211, 200, 430], extras: false }),
  },
];

/** The autopilot: each difficulty at skills 0.7 and 0, upright and sideways, touch and keys by turns. */
function pilotRuns(): Run[] {
  const out: Run[] = [];
  const views: Array<[number, number]> = [[216, 400], [430, 200], [200, 430], [341, 211]];
  let n = 0;
  for (const difficulty of ['squire', 'knight', 'crusader'] as const) {
    for (const skill of [0.7, 0]) {
      const [w, h] = views[n % views.length]!;
      out.push({
        name: `pilot_${difficulty}_${Math.round(skill * 10)}`,
        stage: 'breach',
        playAs: 'zampano',
        w,
        h,
        difficulty,
        seed: 710 + n,
        touch: n % 2 === 0,
        pilot: { choice: 'first', skill, seed: 3 },
        steps: 60 * 180,
        every: 20,
        plan: null,
      });
      n++;
    }
  }
  return out;
}

/** The channels whose change also records the step's continuous values (an event, a phase, the game's state). */
const TRIGGERS = ['step', 'game', 's', 'told'];

/** The discrete record's channels, in order. */
const CHANNELS = ['draws', 'kind', 'step', 'game', 'worn', 's', 'glue', 'result', 'told', 'paints', 'sounds', 'notices', 'nb', 'hud', 'minis', 'meters', 'stage', 'tally', 'pilot'];

interface MiniStepState {
  game: MiniGame | null;
  banner: { tone: string; subText: string } | null;
  choice: unknown;
  phase: string;
  tries: number;
  outroT: number;
  pending: unknown;
}

/** A PixelText's words (its spans' text joined). */
function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

function run(c: Run, sc: SceneOf): Fixture[] {
  const game = sv().game;
  const errors: string[] = [];
  const errorWas = console.error;
  console.error = (...args: unknown[]) => {
    errors.push(args.map(String).join(' '));
  };
  const difficultyWas = game.difficulty;
  const touchWas = game.input.usingTouch;
  game.difficulty = c.difficulty;
  try {
    return logged((log) => counted(c.seed, (draws) => runIn(c, sc, game, errors, log, draws)));
  } finally {
    console.error = errorWas;
    game.difficulty = difficultyWas;
    game.input.usingTouch = touchWas;
  }
}

function runIn(c: Run, sc: SceneOf, game: Game, errors: string[], log: Log, draws: () => number): Fixture[] {
  const sounds: unknown[] = [];
  const audio = game.audio;
  const playWas = audio.play;
  audio.play = ((name: string, opts?: Record<string, unknown>) => {
    sounds.push([name, opts === undefined ? {} : enc(opts)]);
    return (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
  }) as typeof audio.play;
  const fired: string[] = [];
  const miniSteps: Step[] = [];
  const END = card('OVER', 'THE GAME IS OVER', { seconds: 0.5 });
  const { chapter, sub } = chapterOf(sc, () => {
    const m = mini(() => new BridgeGame(), sc.opts as never);
    miniSteps.push(m);
    return [...(c.stage ? [stage(c.stage as never, [], {})] : []), m, END];
  });
  const hooks: StoryHooks = { onFinished: () => fired.push('finished'), onMenu: () => fired.push('menu') };
  const scene = new StoryScene(game, newCampaign(), chapter, sub, hooks);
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
  const pilotPriv = pilot as unknown as { rngState: number; timers: Map<string, number> } | null;
  const channels: Record<string, unknown[]> = Object.fromEntries(CHANNELS.map((n) => [n, []]));
  const last: Record<string, string> = {};
  const counts: unknown[] = [];
  const at: number[] = [];
  const cont: number[] = [];
  let lastCount = -1;
  const ms = () => miniSteps[0] as unknown as MiniStepState;
  const gameOf = (): BridgeGame | null => {
    const g = miniSteps.length ? ms().game : null;
    return g instanceof BridgeGame ? g : null;
  };
  /** Records step `k`: the discrete channels that changed, and the continuous values when asked or when one did. */
  const record = (k: number, contToo: boolean): void => {
    const cur = runner.current;
    const m = ms();
    const g = gameOf();
    const p = g ? priv(g) : null;
    const t = g ? g.tally() : null;
    const frames = log.frames.splice(0);
    const row: Record<string, unknown> = {
      draws: draws(),
      kind: cur ? cur.constructor.name : null,
      step: [m.phase, m.tries, enc(m.pending), m.banner ? [m.banner.tone, m.banner.subText] : null, m.choice !== null],
      game: g ? [g.constructor.name, g.touch, d((g as unknown as { w: number }).w), d((g as unknown as { h: number }).h)] : null,
      worn: [...log.worn],
      s: p ? [p.s.phase, d(p.s.axe), d(p.s.bit), d(p.s.crossed), d(p.s.misses), d(p.s.tears), d(p.s.streak), p.s.cause] : null,
      glue: p ? [p.shout, d(p.shouts), d(p.lean), d(p.clearTop)] : null,
      result: log.results.length ? log.results.splice(0) : null,
      told: log.told.splice(0),
      paints: frames.map(frameDisc),
      sounds: sounds.splice(0),
      notices: notices.splice(0),
      nb: d(scene.noticesBottom),
      hud: textOf((scene.hud as unknown as { objective: unknown }).objective),
      minis: [...scene.metrics.minis],
      meters: enc(scene.state.meters),
      stage: scene.stageLayer.visible,
      tally: t ? [d(t.mistakes), d(t.clean), t.line] : null,
      pilot: pilotPriv ? [...pilotPriv.timers.keys()] : null,
    };
    let changed = false;
    for (const n of CHANNELS) {
      const text = JSON.stringify(row[n]);
      if (text === last[n]) continue;
      last[n] = text;
      channels[n]!.push([k, row[n]]);
      if (TRIGGERS.includes(n)) changed = true;
    }
    if (!contToo && !changed) return;
    const values = [g ? g.time : 0, m.outroT, scene.metrics.miniTime];
    if (p) values.push(p.s.t, p.s.lock, p.s.axeT, p.s.needle, p.s.tearT, p.s.crossT, p.s.gust, p.s.gustLeft, p.s.gustT, p.s.freeAt, p.leanT, p.shoutT);
    for (const f of frames) values.push(...frameCont(f));
    if (pilotPriv) values.push(pilotPriv.rngState, ...pilotPriv.timers.values());
    if (values.length !== lastCount) {
      counts.push([k, values.length]);
      lastCount = values.length;
    }
    at.push(k);
    cont.push(...values);
  };
  const plan = c.plan ? c.plan() : null;
  const ops: Op[] = [];
  scene.enter();
  if (miniSteps.length !== 1) throw new Error(`bridge_game dump: ${c.name}: ${miniSteps.length} mini steps`);
  record(0, true);
  let k = 1;
  let doneAt = -1;
  let w = c.w;
  let h = c.h;
  for (; k <= c.steps; k++) {
    const g = runner.current === miniSteps[0] ? gameOf() : null;
    const now = plan ? plan(k, g, w, h) : [];
    for (const op of now) {
      const [, name, ...a] = op;
      if (name === 'press') game.input.pushPress(a[0] as number, a[1] as number);
      else if (name === 'tap') game.input.pushTap(a[0] as number, a[1] as number);
      else if (name === 'release') game.input.pushRelease(a[0] as number, a[1] as number);
      else if (name === 'key') game.input.trigger(a[0] as 'action');
      else if (name === 'touch') game.input.usingTouch = a[0] as boolean;
      else if (name === 'resize') {
        w = a[0] as number;
        h = a[1] as number;
        scene.resize(w, h);
      } else throw new Error(`bridge_game dump: op ${name}`);
      ops.push(op);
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
  // What a scene's exit does first (StoryScene.exit: `runner.stop()`): a mini step still running settles and clears.
  runner.stop();
  record(steps + 1, true);
  const g = gameOf();
  const out = {
    spec: {
      id: sc.id,
      number: sc.number,
      title: sc.title,
      stage: c.stage,
      playAs: c.playAs,
      w: c.w,
      h: c.h,
      difficulty: c.difficulty,
      seed: c.seed,
      touch: c.touch,
      pilot: c.pilot ? enc(c.pilot) : null,
      ops: enc(ops),
    },
    opts: enc(sc.opts),
    bank: environmentArtBank(),
    every: c.every,
    steps,
    doneAt,
    // (The run's end state, whole: the scripts' `s` and `cfg`.)
    end: g ? { s: stateOf(priv(g).s), cfg: enc(priv(g).cfg) } : null,
    channels,
    fired,
    errors: [...errors],
  };
  scene.exit();
  audio.play = playWas;
  game.input.clearPending();
  game.input.override = null;
  if (errors.length) throw new Error(`bridge_game dump: ${c.name}: the TS logged ${errors.join(' | ')}`);
  if (doneAt < 0) throw new Error(`bridge_game dump: ${c.name}: the bridge was never won in ${c.steps} steps`);
  return [
    fixture(AREA, `run_${c.name}`, SRC, out),
    binary(AREA, `run_${c.name}_cont`, SRC, { values: cont.length, counts, at }, cont),
  ];
}

export async function dump(): Promise<Fixture[]> {
  const keys = ['zampanoKnight', 'sbrimbrulonKnight', 'bagnaskizEmperor', 'king', 'varangian', 'knight'] as CharacterKey[];
  await ensureCharacters(keys);
  const sc = sceneOf();
  return [made(sc), starts(sc), pilotCases(), edges(sc), ...[...SCRIPTED, ...pilotRuns()].flatMap((c) => run(c, sc))];
}
