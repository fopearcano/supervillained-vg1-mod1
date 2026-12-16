/**
 * The story engine (godot/src/story/engine/*.gd, godot/src/entities/head_gear.gd and carried_label.gd;
 * godot/tests/unit/test_story_scene.gd), computed in the harness's Chromium on the booted game (its textures, its
 * Input, its art bank): a StoryScene is made over `__sv.game` with a test chapter and sub-level (no chapter of the game:
 * the Godot port has none before phase 08), resized to W x H and entered by hand (never pushed: the page's title stays
 * where it is), its script made of logging steps (LogStep: each start, update, stop, resume, settle, resize and pilot
 * written into a log). Every run draws from the harness's stream seeded with its seed and counted (`counted`: SvRandom.draws).
 *
 * - `queue`: the step queue (runner.ts) on a scene with no stage and an autopilot: OPS applied in turn (enter, updates,
 *   the controls on, an interrupt with two steps while a step runs, another inside the ResumeStep, insert, resize,
 *   debugSkip, settle, MENU and Back (the keys and back()), the end, a cut-in after it with debugSkip doing nothing, exit;
 *   a second scene exited while its step runs with the music hushed; a dream scene entered fresh and restarted); after
 *   each op [op, the log's new lines, the queue's length, the current step's kind, its LogStep name (a ResumeStep's
 *   inner one), finished, the hooks fired, BARK still pending (each op runs with it pending: the runner's `next` clears
 *   it), controlsWanted, the stick's override, the notices' `board` (a mini-game's step running)].
 * - `replay_<map>` (REPLAYS: a stage of level 1, one of level 3 (the dream), and level 1 sideways): setStage at S,
 *   actors with behaviours (idle, patrol, wander, goto) added through addActor, the script's LogSteps steering Zampanò
 *   (setIntent in their update), the EVENTS applied before the step they name (later timers due in one step in another
 *   order than pushed, say, sayOver, notice, apply, shake, flash, hushMusic, a behaviour changed, an actor removed, an
 *   interrupt, the controls), then the steps of `scene.update(1/60)` and `scene.render(1, 1/60)` (a logic step and a
 *   frame, as the loop gives them). Per step `discrete` [draws, the current step's kind, the log's length, the timers
 *   run so far, the music's ducking] and `continuous` [the player's gx, gy, the camera's x, y] (bits); every SAMPLE
 *   steps (and the first) debugState(), the actors [name, key, gx, gy, anim, dir], the popups [words, x, y, sx, sy,
 *   their lines' w, h], the popups' keepIn, the notices' words, the controls [wanted, modes, mode].
 * - `gear_<case>` (GEARS): a HeadGear and a CarriedLabel over a scripted host ({ player: a Zampano, visor, world: { map }
 *   }, as the HeadGearHost interface allows): per step the host's events (the visor, Zampanò's intent, knock (from a
 *   point, from nowhere, from where it stands), liftOff), savePrev, Zampanò's intent and updateMovement on the map, then
 *   gear.update and label.update; `continuous` [gear gx, gy, z, sprite x, y, rotation, alpha, shadow alpha, label gx,
 *   gy, player gx, gy] and `discrete` [mode, sprite visible, shadow visible, worn, draws].
 * - `bleach`: the bleach (effects.ts) set to each of BLEACHES in turn on a stage, flat then curved: which of the four
 *   layers carry the filter, its matrix (PIXI's uColorMatrix) and clipToViewport.
 * - `apron`: apronFill (stage.ts, module-private) for every legend symbol and a symbol the legend lacks, read as setStage
 *   hands it to the world (the map renderer's `apronFill`, with the study's `apron` set to the symbol for the call).
 * - `cast`: knighted, costume, dress and portraitOf (stage.ts) over levels, the dog played, the stage's skin options and
 *   the `knight` ability; the player's skin.
 * - `landmarks`: ensureExitLandmark over a stage, twice (the stage set again forgets them), and with no stage.
 * - `spots`: marker() for S, E and every digit of two stages, and checkSpot over spots in walls, on open ground and
 *   twice the same: the console errors, in order.
 */
import { STORY } from '../../../src/config';
import { STORY_MAPS, type MapKey } from '../../../src/content/maps/storyMaps';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { ensureCharacters } from '../../../src/core/assets/build';
import { textures } from '../../../src/core/assets';
import {
  EXIT_LANDMARK_VARIANTS,
  type ExitLandmarkOrientation,
  type ExitLandmarkStyle,
} from '../../../src/core/assets/environmentLandmarks';
import { spriteName, type CharacterKey, type PlayAs, type PlayableCharacterKey } from '../../../src/core/assets/manifest';
import type { Sprite } from 'pixi.js';
import { PropEntity } from '../../../src/entities/prop';
import { CarriedLabel } from '../../../src/entities/carriedLabel';
import { HeadGear } from '../../../src/entities/headGear';
import type { Behavior, Point } from '../../../src/entities/actor';
import { Zampano } from '../../../src/entities/zampano';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import type { Step, StepStatus } from '../../../src/story/engine/step';
import { StoryScene, type StageOptions, type StoryHooks } from '../../../src/story/engine/storyScene';
import { newCampaign } from '../../../src/systems/campaign/rules';
import type { CampaignState } from '../../../src/systems/campaign/model';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { LEGEND } from '../../../src/systems/world/tiles';
import { d, dBits, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'story_engine';
const SRC = 'src/story/engine/storyScene.ts, runner.ts, step.ts, stage.ts, controls.ts, effects.ts';
const DT = 1 / 60;
/** The view the scenes are laid out for. */
const W = 216;
const H = 400;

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

/**
 * A step that writes what is done to it into `log`: ['start' | 'stop' | 'resume' | 'settle' | 'pilot', name],
 * ['update', name, k] and ['resize', name, w, h]; done after `runFor` updates; `onUpdate(ctx, k)` runs in each update
 * (a walk's steering).
 */
class LogStep implements Step {
  k = 0;
  constructor(
    readonly name: string,
    readonly runFor: number,
    readonly log: unknown[][],
    readonly play?: 'walk' | 'mini',
    readonly onUpdate?: (ctx: StoryScene, k: number) => void,
  ) {}
  start(): void {
    this.log.push(['start', this.name]);
  }
  update(_dt: number, ctx: StoryScene): StepStatus {
    this.k++;
    this.log.push(['update', this.name, this.k]);
    this.onUpdate?.(ctx, this.k);
    return this.k >= this.runFor ? 'done' : 'running';
  }
  stop(): void {
    this.log.push(['stop', this.name]);
  }
  resume(): void {
    this.log.push(['resume', this.name]);
  }
  settle(): void {
    this.log.push(['settle', this.name]);
  }
  resize(w: number, h: number): void {
    this.log.push(['resize', this.name, w, h]);
  }
  pilot(): void {
    this.log.push(['pilot', this.name]);
  }
}

/** The test chapter (level `number`) and its one sub-level, whose script is `script`. */
function chapterOf(number: number, script: () => Step[]): { chapter: ChapterDef; sub: SubLevelDef } {
  const sub: SubLevelDef = { id: 'T.1', title: 'Test scene', happens: 'A TEST.', source: 'ADAPTATION', script };
  const chapter = {
    number,
    title: 'Test level',
    intro: 'A TEST.',
    cast: 'NOBODY',
    theme: 'study',
    music: 'medieval',
    subLevels: [sub],
    professor: { text: 'A TEST.' },
  } as unknown as ChapterDef;
  return { chapter, sub };
}

/** Hooks writing [name] into `fired`. */
function hooksInto(fired: string[]): StoryHooks {
  return { onFinished: () => fired.push('finished'), onMenu: () => fired.push('menu') };
}

/** A scene over the page's game: made, laid out w x h (W x H by default; not pushed, not entered). */
function sceneOf(state: CampaignState, number: number, script: () => Step[], fired: string[], w = W, h = H): StoryScene {
  const { chapter, sub } = chapterOf(number, script);
  const scene = new StoryScene(sv().game, state, chapter, sub, hooksInto(fired));
  scene.resize(w, h);
  return scene;
}

/** The scene's private members the dump reads (read at run time: it only reads them). */
interface ScenePrivate {
  runner: { queue: Step[]; current: Step | null; finished: boolean };
  notices: { items: readonly { words: string }[]; board: boolean };
  effects: { bleachFilter: { matrix: number[]; clipToViewport: boolean } };
  timers: unknown[];
}

function priv(s: StoryScene): ScenePrivate {
  return s as unknown as ScenePrivate;
}

/** The running step's LogStep name (a ResumeStep's inner one), or null. */
function stepName(s: StoryScene): string | null {
  const cur = priv(s).runner.current as (Step & { name?: string; inner?: Step & { name?: string } }) | null;
  if (!cur) return null;
  return cur.inner ? (cur.inner.name ?? null) : (cur.name ?? null);
}

function kindOf(s: StoryScene): string | null {
  return priv(s).runner.current?.constructor.name ?? null;
}

// ------------------------------------------------------------------ queue

/** The music's ducking now (the AudioEngine's private `duck`: StoryScene.hushMusic and exit set it). */
function duckOf(game: Game): number {
  return (game.audio as unknown as { duck: number }).duck;
}

/** The input's stick override as [x, y, run], or null. */
function overrideOf(game: Game): [number, number, boolean] | null {
  const o = game.input.override;
  return o ? [o.x, o.y, !!o.run] : null;
}

function queue(): Fixture {
  const game = sv().game;
  return counted(1, () => {
    const log: unknown[][] = [];
    const fired: string[] = [];
    const a = new LogStep('A', 3, log);
    const b = new LogStep('B', 2, log, 'walk');
    const c = new LogStep('C', 1, log, 'mini');
    const scene = sceneOf(newCampaign(), 1, () => [a, b, c], fired);
    // An autopilot: its beginStep sets the stick before every step update, the running step's pilot is called (a
    // ResumeStep's passed on), and exit lets the stick go.
    scene.pilot = new Autopilot({ choice: 'first', skill: 0.7, ending: 'knight', seed: 5 });
    const rows: unknown[] = [];
    let seen = 0;
    let firedSeen = 0;
    // Every op runs with BARK pending: whether it still is afterwards says if the runner's `next` ran (it clears the
    // pending input).
    const op = (name: string, fn: () => void): void => {
      game.input.trigger('bark');
      fn();
      rows.push([name, log.slice(seen), priv(scene).runner.queue.length, kindOf(scene), stepName(scene), priv(scene).runner.finished,
        fired.slice(firedSeen), game.input.consume('bark'), scene.controlsWanted, overrideOf(game), priv(scene).notices.board]);
      seen = log.length;
      firedSeen = fired.length;
    };
    op('enter', () => scene.enter());
    op('update', () => scene.update(DT));
    op('controls on', () => scene.setControls(true, 'LOOK', true, { own: true }));
    op('interrupt X Y', () => scene.interrupt([new LogStep('X', 2, log), new LogStep('Y', 1, log)]));
    op('update', () => scene.update(DT));
    op('update', () => scene.update(DT));
    op('update', () => scene.update(DT));
    op('update', () => scene.update(DT));
    op('interrupt Z', () => scene.interrupt([new LogStep('Z', 1, log)]));
    op('update', () => scene.update(DT));
    op('insert I', () => scene.insert([new LogStep('I', 1, log)]));
    op('resize', () => scene.resize(W, H));
    op('update', () => scene.update(DT));
    op('debugSkip', () => scene.debugSkip());
    op('update', () => scene.update(DT));
    op('settle', () => scene.settle());
    // The pause menu asked for: the hooks' onMenu, and the update goes no further (no step updated).
    op('menu key', () => {
      game.input.trigger('menu');
      scene.update(DT);
    });
    op('back key', () => {
      game.input.trigger('back');
      scene.update(DT);
    });
    op('back()', () => scene.back());
    op('update', () => scene.update(DT));
    op('update', () => scene.update(DT));
    op('update', () => scene.update(DT));
    // After the end: a cut-in with no step to resume, debugSkip doing nothing (finished), the end not told twice.
    op('interrupt W', () => scene.interrupt([new LogStep('W', 2, log)]));
    op('debugSkip', () => scene.debugSkip());
    op('update', () => scene.update(DT));
    op('update', () => scene.update(DT));
    op('debugSkip', () => scene.debugSkip());
    op('update', () => scene.update(DT));
    op('exit', () => scene.exit());
    const metrics = enc(scene.debugState().metrics);
    const debug = enc(scene.debugState());
    // A second scene left while its step runs (the music hushed): the step is stopped, the queue left as it is, the
    // music back up.
    const log2: unknown[][] = [];
    const fired2: string[] = [];
    const scene2 = sceneOf(newCampaign(), 3, () => [new LogStep('P', 5, log2), new LogStep('Q', 1, log2)], fired2);
    scene2.enter();
    const duckBefore = duckOf(game);
    scene2.hushMusic(5);
    scene2.update(DT);
    const duckHushed = duckOf(game);
    scene2.exit();
    const second = [log2, priv(scene2).runner.queue.length, kindOf(scene2), priv(scene2).runner.finished, fired2,
      [d(duckBefore), d(duckHushed), d(duckOf(game))]];
    // A dream scene entered fresh and restarted (the feeling fades both times, its notice only the first), with an
    // empty script: finished at once.
    const restarted: unknown[] = [];
    for (const again of [false, true]) {
      const fired3: string[] = [];
      const state = newCampaign();
      state.meters.sentiment = 40;
      const scene3 = sceneOf(state, 3, () => [], fired3);
      scene3.restarted = again;
      scene3.enter();
      restarted.push([again, d(state.meters.sentiment), priv(scene3).notices.items.map((n) => n.words), priv(scene3).runner.finished,
        fired3, kindOf(scene3)]);
      scene3.exit();
    }
    game.input.clearPending();
    return fixture(AREA, 'queue', SRC, { rows, metrics, debug, second, restarted });
  });
}

// ------------------------------------------------------------------ replays

/** One actor of a replay: name, who, where (a marker or a point), its behaviour. */
interface ActorCase {
  name: string;
  who: string;
  at: string | Point;
  behavior: Behavior;
}

/** An event applied before the step it names ('say': at the actor named, moved by the dx, dy given). */
type Ev =
  | [number, 'later', number, string]
  | [number, 'say', string, string, number?, number?]
  | [number, 'sayOver', string, string]
  | [number, 'notice', string]
  | [number, 'apply', Record<string, unknown>]
  | [number, 'shake', number]
  | [number, 'flash', number, number]
  | [number, 'hush']
  | [number, 'behavior', string, Behavior]
  | [number, 'remove', string]
  | [number, 'interrupt', string, number]
  | [number, 'controls', boolean, string, boolean, Record<string, boolean>];

interface Replay {
  name: string;
  map: MapKey;
  level: number;
  seed: number;
  sentiment: number;
  /** The view (W x H unless given: sideways, wider than tall). */
  w?: number;
  h?: number;
  /** Steps played (STEPS unless given). */
  steps?: number;
  actors: ActorCase[];
  /** The script: [name, updates, intent x, intent y, run] (intent 0, 0: he stands). */
  script: [string, number, number, number, boolean][];
  events: Ev[];
}

const p = (x: number, y: number): Point => ({ x, y });
const STEPS = 600;
const SAMPLE = 30;

const COMMON_EVENTS = (who: string): Ev[] => [
  [1, 'later', 0.5, 'L1'],
  [1, 'later', 0.25, 'L2'],
  [1, 'later', 0.5, 'L3'],
  [2, 'later', 0.3, 'L4'],
  [2, 'later', 0.29, 'L5'],
  [10, 'say', 'HELLO THERE', who],
  [20, 'notice', 'A TEST NOTICE'],
  [21, 'apply', { sentiment: 5, coins: 3, supervillained: -2 }],
  [40, 'shake', 4],
  [60, 'flash', 0xff0000, 0.5],
  [90, 'hush'],
  [300, 'interrupt', 'cut', 20],
  [400, 'sayOver', who, 'OVER HIS HEAD'],
  [450, 'controls', true, 'LOOK', true, { own: true }],
  [520, 'controls', false, 'BARK', true, {}],
];

const REPLAYS: Replay[] = [
  {
    name: 'neighborhood', map: 'neighborhood', level: 1, seed: 21, sentiment: 30,
    actors: [
      { name: 'jack', who: 'jack', at: '2', behavior: { kind: 'idle', face: 'player' } },
      { name: 'watson', who: 'watson', at: '4', behavior: { kind: 'patrol', points: [p(11.5, 5.5), p(13.5, 5.5), p(13.5, 7.5)], speed: 1.5, pause: 0.4 } },
      { name: 'cat', who: 'cat', at: '6', behavior: { kind: 'wander', center: p(12.5, 6.5), radius: 2, speed: 1.2 } },
      { name: 'santina', who: 'santina', at: '3', behavior: { kind: 'goto', to: p(10.5, 3.5), speed: 2 } },
    ],
    script: [['walker', 200, 1, 0.3, false], ['idle', 100, 0, 0, false], ['runner', 150, -0.5, 1, true], ['rest', 400, 0, 0, false]],
    events: [
      ...COMMON_EVENTS('jack'),
      [120, 'behavior', 'santina', { kind: 'goto', to: p(7.5, 12.5), speed: 2.5, run: true }],
      [200, 'remove', 'cat'],
    ],
  },
  {
    name: 'venice', map: 'venice', level: 3, seed: 22, sentiment: 40,
    actors: [
      { name: 'jack', who: 'jack', at: '5', behavior: { kind: 'idle', face: 'player' } },
      { name: 'watson', who: 'watson', at: p(22.5, 11.5), behavior: { kind: 'patrol', points: [p(22.5, 11.5), p(24.5, 11.5), p(24.5, 13.5)], speed: 1.5, pause: 0.4 } },
      { name: 'cat', who: 'cat', at: p(20.5, 12.5), behavior: { kind: 'wander', center: p(20.5, 12.5), radius: 1.5, speed: 1.2 } },
      { name: 'doge', who: 'doge', at: '6', behavior: { kind: 'goto', to: p(25.5, 6.5), speed: 1 } },
    ],
    script: [['walker', 180, 0.6, 1, false], ['idle', 80, 0, 0, false], ['runner', 160, 1, 0.2, true], ['rest', 400, 0, 0, false]],
    events: [
      ...COMMON_EVENTS('jack'),
      [150, 'behavior', 'doge', { kind: 'goto', to: p(26.5, 3.5), speed: 1.2 }],
      [260, 'remove', 'cat'],
    ],
  },
  {
    // Sideways (OPTIONS > LANDSCAPE): the speech's keep-in under the HUD's short band and the notices, and its wider
    // lines (SAY_SIDEWAYS_W).
    name: 'sideways', map: 'neighborhood', level: 1, seed: 23, sentiment: 30, w: 480, h: 220, steps: 300,
    actors: [
      // A figure taller than the cast (his own box): speech at his feet goes over his head, half a tile away not.
      { name: 'prof', who: 'professor', at: p(16.5, 4.5), behavior: { kind: 'idle' } },
      { name: 'jack', who: 'jack', at: '2', behavior: { kind: 'idle', face: 'player' } },
      { name: 'watson', who: 'watson', at: '4', behavior: { kind: 'patrol', points: [p(11.5, 5.5), p(13.5, 5.5), p(13.5, 7.5)], speed: 1.5, pause: 0.4 } },
      { name: 'santina', who: 'santina', at: '3', behavior: { kind: 'goto', to: p(10.5, 3.5), speed: 2 } },
      // Shorter than the cast's head (its box 12 px high): speech over it still keeps 40 px up.
      { name: 'falcon', who: 'falcon', at: p(14.5, 4.5), behavior: { kind: 'idle' } },
    ],
    script: [['walker', 120, 1, 0.3, false], ['runner', 100, -0.5, 1, true], ['rest', 400, 0, 0, false]],
    events: [
      [1, 'later', 0.4, 'L1'],
      [1, 'later', 0.2, 'L2'],
      [5, 'notice', 'A FIRST NOTICE'],
      [6, 'notice', 'A SECOND NOTICE'],
      [10, 'say', 'A LONGER LINE SAID SIDEWAYS, WHERE THE LINES ARE WIDER', 'jack'],
      [30, 'apply', { sentiment: -3, coins: 2 }],
      [60, 'sayOver', 'watson', 'OVER HIS HEAD, SIDEWAYS'],
      [70, 'say', 'THE PROFESSOR SPEAKS', 'prof'],
      [72, 'say', 'HALF A TILE AWAY', 'prof', 0.5, 0],
      [74, 'say', 'JUST INSIDE', 'prof', 0.3, 0.3],
      [76, 'sayOver', 'prof', 'OVER THE PROFESSOR'],
      [78, 'sayOver', 'falcon', 'OVER THE FALCON'],
      [130, 'notice', 'A LATER NOTICE'],
      [140, 'say', 'AND ONE MORE', 'santina'],
      [150, 'interrupt', 'cut', 10],
      [200, 'controls', true, 'LOOK', true, { own: true }],
      [240, 'hush'],
    ],
  },
];

function replay(c: Replay): Fixture {
  const game = sv().game;
  return counted(c.seed, (draws) => {
    const log: unknown[][] = [];
    const fired: string[] = [];
    const ran: string[] = [];
    const steer = (x: number, y: number, run: boolean) => (ctx: StoryScene) => ctx.player.setIntent(x, y, run);
    const state = newCampaign();
    state.meters.sentiment = c.sentiment;
    const w = c.w ?? W;
    const h = c.h ?? H;
    const steps = c.steps ?? STEPS;
    const scene = sceneOf(state, c.level, () => [
      { start: (ctx: StoryScene) => { ctx.setStage(c.map); }, update: () => 'done' } as Step,
      ...c.script.map(([name, n, x, y, run]) => new LogStep(name, n, log, x || y ? 'walk' : undefined, steer(x, y, run))),
    ], fired, w, h);
    scene.enter();
    for (const a of c.actors) {
      const pt = typeof a.at === 'string' ? scene.marker(a.at) : a.at;
      if (scene.world!.map.circleBlocked(pt.x, pt.y, STORY.SPOT_ROOM)) throw new Error(`story_engine dump: ${a.name} in a wall`);
      scene.addActor(a.name, a.who as never, a.at, a.behavior);
    }
    const discrete: unknown[] = [];
    const continuous: unknown[] = [];
    const samples: unknown[] = [];
    type Live = { obj: { content?: { text: string }[] }; x: number; y: number; sx: number; sy: number; size: () => { w: number; h: number } };
    const sample = (step: number) => {
      const keep = scene.popups.keepIn;
      samples.push({
        step,
        draws: draws(),
        debug: enc(scene.debugState()),
        actors: [...scene.actors.values()].map((a) => [a.name, a.animator?.key ?? null, dBits(a.gx), dBits(a.gy), a.animator?.anim ?? null, a.animator?.dir ?? null]),
        // Each popup: its words, where it floats (x, y), where it would show before the keep-in placed it (sx, sy), and
        // its lines' box (the say's widest line decides it).
        popups: (scene.popups as unknown as { live: Live[] }).live.map((x) => [x.obj.content ? x.obj.content.map((s) => s.text).join('') : null,
          ...[x.x, x.y, x.sx, x.sy, x.size().w, x.size().h].map(dBits)]),
        keepIn: keep ? [keep.x, keep.y, keep.w, keep.h].map(dBits) : null,
        notices: priv(scene).notices.items.map((n) => n.words),
        controls: [scene.controlsWanted, [...scene.actionModes], scene.actionMode],
        log: log.length,
      });
    };
    sample(0);
    for (let step = 1; step <= steps; step++) {
      for (const e of c.events) {
        if (e[0] !== step) continue;
        switch (e[1]) {
          case 'later': {
            const tag = e[3];
            scene.later(e[2], () => ran.push(tag));
            break;
          }
          case 'say': scene.say(e[2], { x: scene.actor(e[3]).gx + (e[4] ?? 0), y: scene.actor(e[3]).gy + (e[5] ?? 0) }); break;
          case 'sayOver': scene.sayOver(scene.actor(e[2]), e[3]); break;
          case 'notice': scene.notice(e[2]); break;
          case 'apply': scene.apply(e[2]); break;
          case 'shake': scene.shake(e[2]); break;
          case 'flash': scene.flash(e[2], e[3]); break;
          case 'hush': scene.hushMusic(); break;
          case 'behavior': scene.actor(e[2]).setBehavior(e[3]); break;
          case 'remove': scene.removeActor(e[2]); break;
          case 'interrupt': scene.interrupt([new LogStep(e[2], e[3], log)]); break;
          case 'controls': scene.setControls(e[2], e[3], e[4], e[5]); break;
        }
      }
      scene.update(DT);
      scene.render(1, DT);
      const pl = scene.player;
      discrete.push([draws(), kindOf(scene), log.length, ran.join(','), d(duckOf(game))]);
      continuous.push([pl.gx, pl.gy, scene.world!.camera.x, scene.world!.camera.y].map(dBits));
      if (step % SAMPLE === 0) sample(step);
    }
    const out = {
      map: c.map,
      level: c.level,
      seed: c.seed,
      sentiment: c.sentiment,
      w,
      h,
      bank: environmentArtBank(),
      actors: c.actors.map((a) => enc({ ...a, at: a.at })),
      script: c.script,
      events: c.events.map((e) => enc(e)),
      steps,
      discrete,
      continuous,
      samples,
      log,
      fired,
      ran,
    };
    scene.exit();
    game.input.clearPending();
    game.input.override = null;
    return fixture(AREA, `replay_${c.name}`, SRC, out);
  });
}

// ------------------------------------------------------------------ head gear

interface GearCase {
  name: string;
  kind: 'bucket' | 'helmet';
  skin: PlayableCharacterKey;
  map: MapKey;
  at: [number, number];
  label: string;
  seed: number;
  steps: number;
  /** [from step, intent x, intent y, run] (the last one before a step holds). */
  intents: [number, number, number, boolean][];
  /** The visor: [step, value] set before the step. */
  visor: [number, number][];
  /** [step, 'knock', from (null: none)] or [step, 'lift']. */
  acts: ([number, 'knock', [number, number] | null] | [number, 'lift'])[];
  /** Steps with no world (the host's `world` null). */
  noWorld?: [number, number];
}

const GEARS: GearCase[] = [
  {
    name: 'bucket', kind: 'bucket', skin: 'zampano', map: 'study', at: [10.5, 10.5], label: 'A SCRAP OF RED CLOTH', seed: 31,
    steps: 420,
    intents: [[1, 0, 0, false], [20, -1, 0, false], [80, 0, -1, true], [130, 0, 0, false], [150, 0.7, 0.7, false], [190, 0, 0, false]],
    visor: [[1, 0], [30, 0.2], [60, 0.5], [90, STORY.VISOR.MAX], [120, 0.3], [150, STORY.VISOR.MAX]],
    acts: [[200, 'knock', [9.6, 10.2]]],
  },
  {
    name: 'bucket_left', kind: 'bucket', skin: 'zampano', map: 'study', at: [6.5, 7.5], label: 'THE COLLECTING BOWL', seed: 32,
    steps: 300,
    intents: [[1, 0.5, 0, false], [40, 0, 0, false]],
    visor: [[1, 0.4]],
    acts: [[60, 'knock', null]],
    noWorld: [100, 140],
  },
  {
    // Knocked from where it stands (no way to fly: `Math.hypot(dx, dy) || 1`, the spin to the right).
    name: 'bucket_still', kind: 'bucket', skin: 'zampano', map: 'study', at: [6.5, 7.5], label: 'A CRATE OF BISCUIT', seed: 34,
    steps: 120,
    intents: [[1, 0, 0, false]],
    visor: [[1, 0.25]],
    acts: [[20, 'knock', [6.5, 7.5]]],
  },
  {
    name: 'helmet', kind: 'helmet', skin: 'zampanoKnight', map: 'venice', at: [21.5, 9.5], label: 'A MESSAGE', seed: 33,
    steps: 220,
    intents: [[1, 0, 1, false], [50, 1, 0, true], [100, 0, 0, false]],
    visor: [[1, 0], [10, 0.1], [40, 0.6], [70, STORY.VISOR.MAX]],
    acts: [[120, 'lift']],
  },
];

function gear(c: GearCase): Fixture {
  const def = STORY_MAPS[c.map];
  const map = new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
  return counted(c.seed, (draws) => {
    const player = new Zampano(c.at[0], c.at[1], c.skin);
    const host: { player: Zampano; visor: number; world: { map: GameMap } | null } = { player, visor: 0, world: { map } };
    const g = new HeadGear(host, c.kind);
    const label = new CarriedLabel(host, c.label);
    const priv = g as unknown as { sprite: { x: number; y: number; rotation: number; alpha: number; visible: boolean }; shadow: { visible: boolean; alpha: number }; mode: string };
    const made = draws();
    const discrete: unknown[] = [];
    const continuous: unknown[] = [];
    let intent: [number, number, boolean] = [0, 0, false];
    for (let step = 1; step <= c.steps; step++) {
      for (const [at, x, y, run] of c.intents) if (at === step) intent = [x, y, run];
      for (const [at, v] of c.visor) if (at === step) host.visor = v;
      for (const a of c.acts) {
        if (a[0] !== step) continue;
        if (a[1] === 'knock') g.knock(a[2] ? { x: a[2][0], y: a[2][1] } : null);
        else g.liftOff();
      }
      if (c.noWorld) host.world = step >= c.noWorld[0] && step < c.noWorld[1] ? null : { map };
      player.savePrev();
      g.savePrev();
      label.savePrev();
      player.setIntent(intent[0], intent[1], intent[2]);
      player.updateMovement(DT, map);
      g.update(DT);
      label.update();
      continuous.push([g.gx, g.gy, g.z, priv.sprite.x, priv.sprite.y, priv.sprite.rotation, priv.sprite.alpha, priv.shadow.alpha,
        label.gx, label.gy, player.gx, player.gy].map(dBits));
      discrete.push([priv.mode, priv.sprite.visible, priv.shadow.visible, g.worn, draws()]);
    }
    const out = {
      ...c,
      visor: c.visor.map(([s, v]) => [s, d(v)]),
      made,
      cullBox: enc(g.cullBox),
      depthBias: d(g.depthBias),
      labelDepthBias: d(label.depthBias),
      labelY: d((label.children[0] as { y: number }).y),
      discrete,
      continuous,
    };
    g.destroy();
    label.destroy();
    player.destroy();
    return fixture(AREA, `gear_${c.name}`, 'src/entities/headGear.ts, src/entities/carriedLabel.ts', out);
  });
}

// ------------------------------------------------------------------ bleach, apron, cast, spots

const BLEACHES = [1, 0.5, -0.6, -2, 0.0011, 0.001, 0, -0.0005, 0.25, 3, -0.001];

function bleach(): Fixture {
  const game = sv().game;
  const look = game.worldLook;
  return counted(41, () => {
    const out: unknown[] = [];
    for (const curved of [false, true]) {
      game.setWorldLook(curved ? 'curved' : 'flat');
      const scene = sceneOf(newCampaign(), 6, () => [], []);
      scene.setStage('study');
      const w = scene.world!;
      const layers = [w.mapRenderer.root, w.decalLayer, w.standLayer, w.objectLayer];
      const f = priv(scene).effects.bleachFilter;
      for (const v of BLEACHES) {
        scene.bleach = v;
        out.push([curved, d(v), layers.map((l) => (l.filters?.length ?? 0) === 1 && (l.filters as unknown[])[0] === f), f.matrix.map(d), f.clipToViewport]);
      }
      scene.exit();
    }
    game.setWorldLook(look);
    return fixture(AREA, 'bleach', 'src/story/engine/effects.ts (PIXI ColorMatrixFilter reset, saturate)', out);
  });
}

function apron(): Fixture {
  const def = STORY_MAPS.study;
  const was = (def as { apron?: string }).apron;
  return counted(42, () => {
    const out: unknown[] = [];
    for (const symbol of [...Object.keys(LEGEND), '?']) {
      (def as { apron?: string }).apron = symbol;
      const scene = sceneOf(newCampaign(), 1, () => [], []);
      scene.setStage('study');
      out.push([symbol, (scene.world!.mapRenderer as unknown as { apronFill: number }).apronFill]);
      scene.exit();
    }
    (def as { apron?: string }).apron = was;
    return fixture(AREA, 'apron', 'src/story/engine/stage.ts (apronFill, through setStage)', out);
  });
}

const CAST_KEYS: CharacterKey[] = ['zampano', 'jack', 'watson', 'santina', 'bagnaskiz', 'sbrimbrulon', 'zampanoKnight', 'jackKnight', 'professor', 'doge', 'cat'] as CharacterKey[];

function cast(): Fixture {
  return counted(43, () => {
    const out: unknown[] = [];
    const options: [string, StageOptions][] = [['default', {}], ['plain', { skin: 'plain' }], ['dream', { skin: 'dream' }], ['skinKey', { skinKey: 'sbrimbrulon' }]];
    for (const level of [1, 2, 3, 7, 8]) {
      for (const playAs of ['zampano', 'sbrimbrulon'] as PlayAs[]) {
        for (const knight of [false, true]) {
          for (const [optName, opts] of options) {
            const state = newCampaign();
            if (knight) state.abilities.push('knight');
            const scene = sceneOf(state, level, () => [], []);
            scene.playAs = playAs;
            const before = CAST_KEYS.map((k) => scene.portraitOf(k));
            scene.setStage('study', opts);
            out.push({
              level, playAs, knight, opts: optName,
              skin: scene.player.animator.key,
              knighted: scene.knighted,
              before,
              portrait: CAST_KEYS.map((k) => scene.portraitOf(k)),
              dress: CAST_KEYS.map((k) => scene.dress(k as never)),
              costume: (['zampano', 'zampanoKnight'] as PlayableCharacterKey[]).map((k) => scene.costume(k)),
            });
            scene.exit();
          }
        }
      }
    }
    return fixture(AREA, 'cast', 'src/story/engine/stage.ts (knighted, costume, dress, portraitOf)', out);
  });
}

/** ensureExitLandmark's calls: [def, point] (a key is the style, the orientation (NE by default), x and y to 3 places). */
const LANDMARK_CALLS: [{ style: ExitLandmarkStyle; orientation?: ExitLandmarkOrientation }, Point][] = [
  [{ style: 'ivy', orientation: 'NE' }, p(6.5, 7.5)],
  [{ style: 'ivy' }, p(6.5, 7.5)],
  [{ style: 'ivy', orientation: 'NW' }, p(6.5, 7.5)],
  [{ style: 'palace' }, p(6.5004, 7.5)],
  [{ style: 'palace' }, p(6.5001, 7.4996)],
  [{ style: 'palace' }, p(6.5006, 7.5)],
  [{ style: 'brokenGate', orientation: 'NW' }, p(10.25, 3.125)],
];

/**
 * ensureExitLandmark (stage.ts): per call [what it returns, the pieces added: [variant (the texture shown), gx, gy,
 * depthBias, fadeable]], over a stage, then over the same stage set again (its thresholds forgotten); and the error with
 * no stage.
 */
function landmarks(): Fixture {
  return counted(45, () => {
    const scene = sceneOf(newCampaign(), 2, () => [], []);
    let error: string | null = null;
    try {
      scene.ensureExitLandmark({ style: 'ivy' }, p(1.5, 1.5));
    } catch (e) {
      error = (e as Error).message;
    }
    const variantOf = (e: PropEntity): number => {
      for (let v = 0; v < EXIT_LANDMARK_VARIANTS; v++) if ((e as unknown as { sprite: Sprite }).sprite.texture === textures.get(spriteName('exitLandmark', v))) return v;
      return -1;
    };
    const stages: unknown[] = [];
    for (let k = 0; k < 2; k++) {
      scene.setStage('study');
      const w = scene.world!;
      const rows: unknown[] = [];
      for (const [def, at] of LANDMARK_CALLS) {
        const before = w.entities.length;
        const top = scene.ensureExitLandmark(def, at);
        const added = w.entities.slice(before).map((e) => [e instanceof PropEntity ? e.kind : null, variantOf(e as PropEntity), d(e.gx), d(e.gy),
          d(e.depthBias), e.fadeable]);
        rows.push([top, added]);
      }
      stages.push(rows);
    }
    scene.exit();
    return fixture(AREA, 'landmarks', 'src/story/engine/stage.ts (ensureExitLandmark)', {
      calls: LANDMARK_CALLS.map(([def, at]) => [def.style, def.orientation ?? null, d(at.x), d(at.y)]),
      error,
      stages,
    });
  });
}

function spots(): Fixture {
  return counted(44, () => {
    const out: unknown[] = [];
    const errors: string[] = [];
    const was = console.error;
    console.error = (...args: unknown[]) => errors.push(args.map(String).join(' '));
    try {
      for (const key of ['study', 'venice'] as MapKey[]) {
        const scene = sceneOf(newCampaign(), 3, () => [], []);
        scene.setStage(key);
        const lvl = scene.world!.level;
        const marks = ['S', 'E', ...Object.keys(lvl.markers)];
        const markers = marks.map((m) => [m, ...[scene.marker(m)].map((q) => [d(q.x), d(q.y)])[0]]);
        const pt = scene.marker({ x: 3.25, y: 4.75 });
        const checks: [number, number, number][] = [[0.5, 0.5, STORY.SPOT_ROOM], [0.5, 0.5, STORY.SPOT_ROOM], [1.2, 0.5, STORY.SPOT_ROOM], [2.25, 1.1, 0.3],
          [scene.marker('S').x, scene.marker('S').y, STORY.SPOT_ROOM], [10.03, 3.7, 0.2], [0.5, 0.5, 0.01]];
        const spotErrors: unknown[] = [];
        for (const [x, y, room] of checks) {
          const before = errors.length;
          scene.checkSpot({ x, y }, 'a test spot', room);
          spotErrors.push(errors.slice(before));
        }
        out.push({ key, markers, point: [d(pt.x), d(pt.y)], checks: checks.map((c) => c.map(d)), spotErrors });
        scene.exit();
      }
    } finally {
      console.error = was;
    }
    return fixture(AREA, 'spots', 'src/story/engine/stage.ts (marker, checkSpot)', out);
  });
}

export async function dump(): Promise<Fixture[]> {
  const keys = ['zampano', 'zampanoKnight', 'sbrimbrulon', 'sbrimbrulonKnight', 'jack', 'jackKnight', 'watson', 'watsonKnight',
    'santina', 'santinaKnight', 'cat', 'doge', 'bagnaskiz', 'professor'] as CharacterKey[];
  await ensureCharacters(keys);
  return [queue(), ...REPLAYS.map(replay), ...GEARS.map(gear), bleach(), apron(), cast(), landmarks(), spots()];
}
