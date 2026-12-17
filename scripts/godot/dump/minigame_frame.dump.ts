/**
 * The frame every mini-game runs in (src/story/minigames/miniGame.ts: `mini()`, the module-private MiniGameStep;
 * godot/src/story/minigames/mini_game.gd, MiniGame.MiniGameStep; godot/tests/unit/test_minigame_frame.gd), computed in
 * the harness's Chromium on the booted game, as fight.dump.ts does: a StoryScene made over `__sv.game` with a test
 * chapter (level 1, or 4 for one run: the feeling's fade notice at enter) and its one sub-level 'T.1', resized to W x H
 * and entered by hand (never pushed), its script `stage('road', [], { skin: 'plain', at: 'S' })`, `mini(factory,
 * opts)`, `card('OVER', 'THE GAME IS OVER', { seconds: 0.5 })` built with the real factories. The game is a probe
 * defined here (Probe: the TS test's, made of the run's spec): its objective TAP TO ROW / SPACE TO ROW, its ending's
 * lines, `retry`, `hidesStage`, `hidesPlayer`, `hushMusic`, `outro`, its own rough line, the tally it answers, where it
 * wants its banner (`bannerTop`), and when it is won or lost (`ends`: [try, update, result], that result from that
 * update of that try on); it counts its starts, updates, redraws, ends, tallies, pilot calls, the banner tops asked and
 * the barks it hears (`input.consume('bark')` at each update: a key pressed with the pick of TRY AGAIN is dropped
 * before the fresh game starts), and draws one of its own random numbers at its start and at each update (the seed: one
 * Math.random draw per try). Math.random is the harness's stream seeded with the run's seed and counted.
 *
 * Each run (RUNS) steps the scene STEPS times as the game's loop steps it: the step's events applied first (EVENTS:
 * keys as `game.input.trigger(action)`, a finger's tap, press or lift at the middle of a retry button as `pushTap` /
 * `pushPress` / `pushRelease` (resolved here to the button's middle, and recorded so: the Godot test replays
 * coordinates), `input.usingTouch` set, `scene.resize(w, h)`, `scene.notice(text)`, `scene.settle()` (SKIP SCENE's
 * settle), `runner.stop()` (the scene torn down)), then `game.input.update(1/60)`, `scene.update(1/60)`,
 * `scene.render(1, 1/60)`. A run with `pilot` is played by an Autopilot (DEFAULT_POLICY, `scene.pilot`); its next
 * random number after the run is recorded (the choice draws none). After the last step every run records step STEPS + 1
 * after `runner.stop()` (what StoryScene.exit does first).
 *
 * The runs: won (a notice before and during the hold, a keyboard player touching the screen mid-game), rough (a tally
 * past its clean count: what went wrong and A SMALLER REWARD under the line), rough_own (the game's own rough line, a
 * banner where the game asks, the screen turned during the hold), rough_won_only (no `rough` option: `won` paid),
 * clean_tally (a tally within its clean count), lost_final (no retry: the lost banner, the lost effects after the hold,
 * the stage hidden), retry_keys (TRY AGAIN by keys: confirms during the wait dropped, the first lights, the second
 * picks; the player kept off the stage through the choice and the fresh game; the music held down; a bark pressed with
 * the pick, dropped, and one during the fresh game, heard), retry_taps (TRY AGAIN twice by taps, taps during the wait
 * dropped, a bark with the first pick dropped, then GO ON by a tap), goon_keys (the arrows and a confirm), finger_down
 * (a finger down during the wait lifts for nothing; one down after the buttons showed picks), settle_hold and
 * settle_choice (SKIP SCENE's settle during the hold and during the choice, then the stop: applied once), stop_play
 * (the scene torn down mid-game: the stage and the player back, the objective cleared), resize_play (upright and
 * sideways during the play and the hold), resize_choice (during the wait and the choice: the buttons laid out again),
 * pilot (the autopilot: TRY AGAIN after the first loss, GO ON after the second), no_outro (outro 0: done at once, paid
 * at once), no_line (no lost line: the buttons by the middle's sliver; no won line: no banner), level4 (the fade notice
 * at enter, a touch player from the start who takes up the keys).
 *
 * Per run, `run_<name>.json`: the spec (probe, opts, level, touch, pilot), the seed, the steps, the bank; `events` (the
 * events as applied, [step, kind, ...args], buttons resolved to coordinates); `channels`, one list per channel, each
 * value written only when it changes ([step, value], from step 0, the state after enter, to STEPS + 1): `draws` (so
 * far), `kind` (the running step's TS class name), `step` (the mini step's phase, tries, pending effects, the input its
 * objective was worded for), `game` (the step's game: [its try, updates, redraws, starts, ended, tallies, pilot calls,
 * touch, noticesBottom, the noticesBottom it saw at its last update, its w and h, its last own draw, the banner tops it
 * was asked, the barks it heard] or null), `made` (every game made: [updates, ended, its root destroyed]), `banner`
 * ([tone, subText, the line's text, the sub-line's text, the sub-line shown, rect, the line's place, the sub-line's
 * place] or null), `choice` ([live, the buttons shown, each button [id, x, y, w, h, label], the keys' highlight] or
 * null), `layer` (the game layer's children: probe<try>, banner, choice or other), `minis`, `applied` (the effects
 * applied in the step), `meters`, `sounds` (played in the step), `objectives` (the HUD objective's settings in the
 * step), `hud` (the objective shown), `controls` (setControls' `on` in the step), `hushes` (hushMusic's seconds in the
 * step), `stage` (the stage layer shown), `offStage` (the stage's player), `notices` ([noticesBottom, their words]),
 * `input` (usingTouch), `size` (the scene's w, h); `near`: channels compared within 1e-6: `clock` ([the hold's outroT,
 * the choice's t, the game's time]); `fired`, `pilotNext` (the autopilot's next random, or null), `errors` (none).
 */
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { ensureCharacters } from '../../../src/core/assets/build';
import { environmentArtBank } from '../../../src/core/assets/environment';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StoryHooks } from '../../../src/story/engine/storyScene';
import { mini, MiniGame, type MiniOptions, type MiniResult } from '../../../src/story/minigames/miniGame';
import { Autopilot, DEFAULT_POLICY } from '../../../src/story/pilot/autopilot';
import { card } from '../../../src/story/steps/card';
import { stage } from '../../../src/story/steps/stage';
import type { Effects } from '../../../src/systems/campaign/model';
import { newCampaign } from '../../../src/systems/campaign/rules';
import type { MiniTally } from '../../../src/systems/story/miniGrade';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'minigame_frame';
const SRC = 'src/story/minigames/miniGame.ts';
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

// ------------------------------------------------------------------ the probe

/** What a run's probe game is (each try's game is a new Probe of it). */
interface ProbeSpec {
  retry?: boolean;
  hidesStage?: boolean;
  hidesPlayer?: boolean;
  hushMusic?: boolean;
  outro?: number;
  /** ending.won / ending.lost (defaults 'ALONGSIDE!' / 'SWAMPED'); ending.rough set only when given. */
  won?: string;
  lost?: string;
  rough?: string;
  /** What tally() answers: [mistakes, clean, line], or null (it measures nothing). */
  measure?: [number, number, string] | null;
  /** What bannerTop answers (null: the board's middle). */
  top?: number | null;
  /** [try (1 = the first game), update (1 = its first), result]: that result from that update of that try on. */
  ends: Array<[number, number, MiniResult]>;
}

/** A game that does what the run says: its result, what it saw, and the hooks the frame calls (the TS test's Probe). */
class Probe extends MiniGame {
  updates = 0;
  redraws = 0;
  ended = 0;
  starts = 0;
  tallies = 0;
  piloted = 0;
  /** The noticesBottom it saw at its last update. */
  seen = 0;
  /** Its last draw of its own random numbers (one at start, one each update). */
  drawn = 0;
  /** The banner heights it was asked where its end stands for. */
  asked: number[] = [];
  /** The barks it heard (a key left pending when it starts would be one). */
  heard = 0;

  constructor(
    readonly spec: ProbeSpec,
    /** Which try it is (1: the first game; 2: after one TRY AGAIN...). */
    readonly index: number,
  ) {
    super();
    this.objective = 'TAP TO ROW';
    this.keyObjective = 'SPACE TO ROW';
    this.ending.won = spec.won ?? 'ALONGSIDE!';
    this.ending.lost = spec.lost ?? 'SWAMPED';
    if (spec.rough !== undefined) this.ending.rough = spec.rough;
    this.retry = spec.retry ?? false;
    this.hidesStage = spec.hidesStage ?? false;
    this.hidesPlayer = spec.hidesPlayer ?? false;
    this.hushMusic = spec.hushMusic ?? false;
    if (spec.outro !== undefined) this.outro = spec.outro;
  }

  override bannerTop(bannerH: number): number | null {
    this.asked.push(bannerH);
    return this.spec.top ?? null;
  }

  override tally(): MiniTally | null {
    this.tallies++;
    const m = this.spec.measure;
    return m ? { mistakes: m[0], clean: m[1], line: m[2] } : null;
  }

  start(): void {
    this.starts++;
    this.drawn = this.rng();
  }

  update(_dt: number, ctx: StoryScene): MiniResult {
    this.updates++;
    this.drawn = this.rng();
    this.seen = this.noticesBottom;
    if (ctx.game.input.consume('bark')) this.heard++;
    const e = this.spec.ends.find(([t, u]) => t === this.index && this.updates >= u);
    return e ? e[2] : 'running';
  }

  override redraw(): void {
    this.redraws++;
  }

  override end(): void {
    this.ended++;
  }

  override pilot(): void {
    this.piloted++;
  }

  size(): [number, number] {
    return [this.w, this.h];
  }
}

// ------------------------------------------------------------------ the runs

/** An event before a step: [step, kind, ...args]. A button's tap, press or lift names the button ('retry', 'on'). */
type Ev =
  | [number, 'key', string]
  | [number, 'tapButton' | 'pressButton' | 'releaseButton', string]
  | [number, 'touch', boolean]
  | [number, 'resize', number, number]
  | [number, 'notice', string]
  | [number, 'settle']
  | [number, 'stop'];

interface Run {
  name: string;
  seed: number;
  level: number;
  /** input.usingTouch at the start. */
  touch: boolean;
  pilot: boolean;
  steps: number;
  probe: ProbeSpec;
  opts: MiniOptions;
  events: Ev[];
}

const PAY: MiniOptions = { won: { sentiment: 4 }, lost: { sentiment: 1 } };
const ROUGH_PAY: MiniOptions = { won: { sentiment: 4 }, rough: { sentiment: 2 } };
const SLIPS: [number, number, string] = [2, 1, 'TWO SLIPS'];

/** The retry buttons show STORY.MINI.RETRY_DELAY (1.7 s, 102 steps) after the loss. */
const RUNS: Run[] = [
  {
    name: 'won', seed: 501, level: 1, touch: false, pilot: false, steps: 170, probe: { ends: [[1, 40, 'won']] }, opts: PAY,
    events: [[2, 'notice', 'A FIRST NOTICE'], [20, 'touch', true], [30, 'notice', 'A SECOND'], [60, 'notice', 'IN THE HOLD'],
      [100, 'notice', 'LATE IN THE HOLD']],
  },
  { name: 'rough', seed: 502, level: 1, touch: false, pilot: false, steps: 130, probe: { measure: SLIPS, ends: [[1, 20, 'won']] }, opts: ROUGH_PAY, events: [] },
  {
    name: 'rough_own', seed: 503, level: 1, touch: true, pilot: false, steps: 130,
    probe: { measure: SLIPS, rough: 'IN ORDER, AT LAST', top: 250, ends: [[1, 20, 'won']] }, opts: ROUGH_PAY,
    events: [[40, 'resize', 430, 200], [70, 'resize', 216, 400]],
  },
  { name: 'rough_won_only', seed: 504, level: 1, touch: false, pilot: false, steps: 120, probe: { measure: SLIPS, ends: [[1, 10, 'won']] }, opts: { won: { sentiment: 4 } }, events: [] },
  { name: 'clean_tally', seed: 505, level: 1, touch: false, pilot: false, steps: 120, probe: { measure: [1, 1, 'ONE SLIP'], ends: [[1, 10, 'won']] }, opts: ROUGH_PAY, events: [] },
  { name: 'lost_final', seed: 506, level: 1, touch: false, pilot: false, steps: 140, probe: { hidesStage: true, measure: SLIPS, ends: [[1, 25, 'lost']] }, opts: PAY, events: [] },
  {
    name: 'retry_keys', seed: 507, level: 1, touch: false, pilot: false, steps: 290,
    probe: { retry: true, hidesPlayer: true, hushMusic: true, ends: [[1, 10, 'lost'], [2, 20, 'won']] }, opts: PAY,
    events: [[30, 'key', 'confirm'], [60, 'key', 'confirm'], [90, 'key', 'confirm'], [130, 'key', 'confirm'], [135, 'key', 'confirm'],
      [135, 'key', 'bark'], [140, 'key', 'bark']],
  },
  {
    name: 'retry_taps', seed: 508, level: 1, touch: true, pilot: false, steps: 420,
    probe: { retry: true, ends: [[1, 5, 'lost'], [2, 8, 'lost'], [3, 3, 'lost']] }, opts: PAY,
    events: [[20, 'tapButton', 'retry'], [50, 'tapButton', 'on'], [100, 'tapButton', 'retry'], [115, 'tapButton', 'retry'], [115, 'key', 'bark'],
      [250, 'tapButton', 'retry'], [380, 'tapButton', 'on']],
  },
  {
    name: 'goon_keys', seed: 509, level: 1, touch: false, pilot: false, steps: 150, probe: { retry: true, ends: [[1, 4, 'lost']] }, opts: PAY,
    events: [[115, 'key', 'right'], [118, 'key', 'right'], [121, 'key', 'up'], [124, 'key', 'down'], [127, 'key', 'action']],
  },
  {
    name: 'finger_down', seed: 510, level: 1, touch: true, pilot: false, steps: 160, probe: { retry: true, ends: [[1, 4, 'lost']] }, opts: PAY,
    events: [[20, 'pressButton', 'on'], [115, 'releaseButton', 'on'], [117, 'releaseButton', 'on'], [125, 'pressButton', 'on'],
      [128, 'releaseButton', 'on']],
  },
  {
    name: 'settle_hold', seed: 511, level: 1, touch: false, pilot: false, steps: 60, probe: { ends: [[1, 10, 'won']] }, opts: PAY,
    events: [[30, 'settle'], [45, 'stop']],
  },
  {
    name: 'settle_choice', seed: 512, level: 1, touch: false, pilot: false, steps: 80, probe: { retry: true, ends: [[1, 10, 'lost']] }, opts: PAY,
    events: [[40, 'settle'], [60, 'stop']],
  },
  {
    name: 'stop_play', seed: 513, level: 1, touch: false, pilot: false, steps: 40,
    probe: { hidesStage: true, hidesPlayer: true, ends: [[1, 99, 'won']] }, opts: PAY, events: [[25, 'stop']],
  },
  {
    name: 'resize_play', seed: 514, level: 1, touch: false, pilot: false, steps: 160, probe: { ends: [[1, 60, 'won']] }, opts: PAY,
    events: [[10, 'resize', 430, 200], [25, 'resize', 341, 211], [40, 'resize', 216, 400], [90, 'resize', 523, 235], [120, 'resize', 192, 310]],
  },
  {
    name: 'resize_choice', seed: 515, level: 1, touch: true, pilot: false, steps: 170, probe: { retry: true, ends: [[1, 10, 'lost']] }, opts: PAY,
    events: [[40, 'resize', 430, 200], [125, 'resize', 523, 235], [135, 'resize', 216, 400], [140, 'resize', 430, 200], [150, 'tapButton', 'on']],
  },
  { name: 'pilot', seed: 516, level: 1, touch: false, pilot: true, steps: 330, probe: { retry: true, ends: [[1, 6, 'lost'], [2, 9, 'lost']] }, opts: PAY, events: [] },
  { name: 'no_outro', seed: 517, level: 1, touch: false, pilot: false, steps: 60, probe: { outro: 0, ends: [[1, 10, 'won']] }, opts: { won: { grace: 4 } }, events: [] },
  {
    name: 'no_line', seed: 518, level: 1, touch: true, pilot: false, steps: 260,
    probe: { retry: true, won: '', lost: '', ends: [[1, 5, 'lost'], [2, 5, 'won']] }, opts: PAY,
    events: [[60, 'resize', 430, 200], [115, 'tapButton', 'retry']],
  },
  {
    name: 'level4', seed: 519, level: 4, touch: true, pilot: false, steps: 200, probe: { hushMusic: true, ends: [[1, 70, 'won']] }, opts: PAY,
    events: [[30, 'touch', false], [50, 'touch', true]],
  },
];

/** A PixelText's words (its spans' text joined). */
function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

/** The discrete record's channels, in order. */
const CHANNELS = ['draws', 'kind', 'step', 'game', 'made', 'banner', 'choice', 'layer', 'minis', 'applied', 'meters', 'sounds', 'objectives',
  'hud', 'controls', 'hushes', 'stage', 'offStage', 'notices', 'input', 'size'];
/** The channels compared within 1e-6. */
const NEAR = ['clock'];

interface Node {
  x: number;
  y: number;
  visible: boolean;
  destroyed: boolean;
  position: { x: number; y: number };
}

interface BannerPriv extends Node {
  tone: string;
  subText: string;
  rect: { x: number; y: number; w: number; h: number };
  line: Node;
  sub: Node;
}

interface ChoicePriv {
  t: number;
  live: boolean;
  view: Node;
  buttons: readonly { id: string; x: number; y: number; w: number; h: number; t: unknown }[];
  picker: { cursor: { current(count: number): number } };
}

interface StepPriv {
  phase: string;
  tries: number;
  outroT: number;
  pending: Effects | null;
  wordedFor: boolean | null;
  game: Probe | null;
  banner: BannerPriv | null;
  choice: ChoicePriv | null;
}

interface ScenePrivate {
  runner: { current: Step | null; stop(): void };
  notices: { items: readonly { words: string }[] };
  hud: { objective: unknown; setObjective(t: string): void };
  gameLayer: { children: unknown[] };
}

function run(c: Run): Fixture {
  const game = sv().game;
  const errors: string[] = [];
  const errorWas = console.error;
  console.error = (...args: unknown[]) => {
    errors.push(args.map(String).join(' '));
  };
  const touchWas = game.input.usingTouch;
  try {
    return runCounted(c, game, errors);
  } finally {
    console.error = errorWas;
    game.input.usingTouch = touchWas;
  }
}

function runCounted(c: Run, game: Game, errors: string[]): Fixture {
  return counted(c.seed, (draws) => {
    const sounds: string[] = [];
    const audio = game.audio;
    const playWas = audio.play;
    audio.play = ((name: string, opts?: unknown) => {
      sounds.push(name);
      return (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
    }) as typeof audio.play;
    const state = newCampaign();
    const fired: string[] = [];
    const made: Probe[] = [];
    const steps: Step[] = [];
    const factory = (): MiniGame => {
      const g = new Probe(c.probe, made.length + 1);
      made.push(g);
      return g;
    };
    const script = (): Step[] => {
      const m = mini(factory, c.opts);
      steps.push(m);
      return [stage('road', [], { skin: 'plain', at: 'S' }), m, card('OVER', 'THE GAME IS OVER', { seconds: 0.5 })];
    };
    const sub: SubLevelDef = { id: 'T.1', title: 'Test scene', happens: 'A TEST.', source: 'ADAPTATION', script };
    const chapter = {
      number: c.level, title: 'Test level', intro: 'A TEST.', cast: 'NOBODY', theme: 'study', music: 'medieval', subLevels: [sub],
      professor: { text: 'A TEST.' }, raiders: [],
    } as unknown as ChapterDef;
    const hooks: StoryHooks = { onFinished: () => fired.push('finished'), onMenu: () => fired.push('menu') };
    const scene = new StoryScene(game, state, chapter, sub, hooks);
    scene.resize(W, H);
    const priv = scene as unknown as ScenePrivate;
    // What the frame calls on the scene, written down (and done).
    const applied: unknown[] = [];
    const applyWas = scene.apply.bind(scene);
    scene.apply = (fx: Effects) => {
      applied.push(enc(fx));
      applyWas(fx);
    };
    const hushes: unknown[] = [];
    const hushWas = scene.hushMusic.bind(scene);
    scene.hushMusic = (seconds?: number) => {
      hushes.push(seconds === undefined ? null : d(seconds));
      hushWas(seconds);
    };
    const controls: boolean[] = [];
    const controlsWas = scene.setControls.bind(scene);
    scene.setControls = ((on: boolean, ...rest: unknown[]) => {
      controls.push(on);
      (controlsWas as (...a: unknown[]) => void)(on, ...rest);
    }) as typeof scene.setControls;
    const objectives: string[] = [];
    const objectiveWas = priv.hud.setObjective.bind(priv.hud);
    priv.hud.setObjective = (t: string) => {
      objectives.push(t);
      objectiveWas(t);
    };
    const pilot = c.pilot ? new Autopilot(DEFAULT_POLICY) : null;
    game.input.clearPending();
    game.input.override = null;
    game.input.usingTouch = c.touch;
    scene.pilot = pilot;
    const channels: Record<string, unknown[]> = Object.fromEntries([...CHANNELS, ...NEAR].map((n) => [n, []]));
    const last: Record<string, string> = {};
    const events: unknown[] = [];
    const record = (k: number): void => {
      const cur = priv.runner.current;
      const st = steps[0] as unknown as StepPriv;
      const g = st.game;
      const b = st.banner;
      const ch = st.choice;
      const world = scene.world;
      const layer = priv.gameLayer.children.map((n) => {
        const p = made.findIndex((q) => q.root === n);
        if (p >= 0) return `probe${p + 1}`;
        if (b && n === b) return 'banner';
        if (ch && n === ch.view) return 'choice';
        return 'other';
      });
      const row: Record<string, unknown> = {
        draws: draws(),
        kind: cur ? cur.constructor.name : null,
        step: [st.phase, st.tries, st.pending ? enc(st.pending) : null, st.wordedFor],
        game: g ? [g.index, g.updates, g.redraws, g.starts, g.ended, g.tallies, g.piloted, g.touch, d(g.noticesBottom), d(g.seen),
          ...g.size().map(d), d(g.drawn), g.asked.map(d), g.heard] : null,
        made: made.map((p) => [p.updates, p.ended, p.root.destroyed]),
        banner: b ? [b.tone, b.subText, textOf(b.line), textOf(b.sub), b.sub.visible, enc(b.rect), [d(b.line.position.x), d(b.line.position.y)],
          [d(b.sub.position.x), d(b.sub.position.y)]] : null,
        choice: ch ? [ch.live, ch.view.visible, ch.buttons.map((q) => [q.id, d(q.x), d(q.y), d(q.w), d(q.h), textOf(q.t)]), ch.picker.cursor.current(2)] : null,
        layer,
        minis: [...scene.metrics.minis],
        applied: applied.splice(0),
        meters: enc(scene.state.meters),
        sounds: sounds.splice(0),
        objectives: objectives.splice(0),
        hud: textOf(priv.hud.objective),
        controls: controls.splice(0),
        hushes: hushes.splice(0),
        stage: scene.stageLayer.visible,
        offStage: world ? world.player.offStage : null,
        notices: [d(scene.noticesBottom), priv.notices.items.map((n) => n.words)],
        input: game.input.usingTouch,
        size: [d(scene.w), d(scene.h)],
        clock: [d(st.outroT), ch ? d(ch.t) : null, g ? d(g.time) : null],
      };
      for (const n of [...CHANNELS, ...NEAR]) {
        const text = JSON.stringify(row[n]);
        if (text === last[n]) continue;
        last[n] = text;
        channels[n]!.push([k, row[n]]);
      }
    };
    /** The middle of the running choice's button `id` (where a finger taps it). */
    const middle = (id: string): [number, number] => {
      const ch = (steps[0] as unknown as StepPriv).choice;
      const q = ch?.buttons.find((x) => x.id === id);
      if (!q) throw new Error(`minigame_frame dump: ${c.name}: no button ${id} to touch`);
      return [q.x + q.w / 2, q.y + q.h / 2];
    };
    scene.enter();
    if (steps.length !== 1) throw new Error(`minigame_frame dump: ${c.name}: ${steps.length} mini steps`);
    record(0);
    for (let k = 1; k <= c.steps; k++) {
      for (const ev of c.events) {
        if (ev[0] !== k) continue;
        switch (ev[1]) {
          case 'key':
            game.input.trigger(ev[2] as 'action');
            events.push([k, 'key', ev[2]]);
            break;
          case 'tapButton':
          case 'pressButton':
          case 'releaseButton': {
            const [x, y] = middle(ev[2]);
            const kind = ev[1] === 'tapButton' ? 'tap' : ev[1] === 'pressButton' ? 'press' : 'release';
            if (kind === 'tap') game.input.pushTap(x, y);
            else if (kind === 'press') game.input.pushPress(x, y);
            else game.input.pushRelease(x, y);
            events.push([k, kind, d(x), d(y)]);
            break;
          }
          case 'touch':
            game.input.usingTouch = ev[2];
            events.push([k, 'touch', ev[2]]);
            break;
          case 'resize':
            scene.resize(ev[2], ev[3]);
            events.push([k, 'resize', ev[2], ev[3]]);
            break;
          case 'notice':
            scene.notice(ev[2]);
            events.push([k, 'notice', ev[2]]);
            break;
          case 'settle':
            scene.settle();
            events.push([k, 'settle']);
            break;
          case 'stop':
            priv.runner.stop();
            events.push([k, 'stop']);
            break;
        }
      }
      game.input.update(DT);
      scene.update(DT);
      scene.render(1, DT);
      record(k);
    }
    // What a scene's exit does first (StoryScene.exit: `runner.stop()`): the step running stops, recorded as STEPS + 1.
    priv.runner.stop();
    record(c.steps + 1);
    const out = {
      level: c.level,
      seed: c.seed,
      touch: c.touch,
      pilot: c.pilot,
      bank: environmentArtBank(),
      steps: c.steps,
      probe: enc(c.probe),
      opts: enc(c.opts),
      events,
      channels,
      near: NEAR,
      fired,
      pilotNext: pilot ? d(pilot.random()) : null,
      errors: [...errors],
    };
    scene.exit();
    audio.play = playWas;
    game.input.clearPending();
    game.input.override = null;
    if (errors.length) throw new Error(`minigame_frame dump: ${c.name}: the TS logged ${errors.join(' | ')}`);
    return fixture(AREA, `run_${c.name}`, SRC, out);
  });
}

export async function dump(): Promise<Fixture[]> {
  await ensureCharacters(['zampano'] as CharacterKey[]);
  return RUNS.map(run);
}
