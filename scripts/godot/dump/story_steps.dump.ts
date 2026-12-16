/**
 * The script vocabulary (godot/src/story/steps/*.gd; godot/tests/unit/test_story_steps.gd), computed in the harness's
 * Chromium on the booted game (its textures, its Input, its art bank), as story_engine.dump.ts does: a StoryScene made
 * over `__sv.game` with a test chapter and sub-level (no chapter of the game: the Godot port has none before phase 08),
 * resized to W x H and entered by hand (never pushed), its script built from a small spec (SPEC below) with the real
 * step factories (say, prof, ask, card, call, fx, wait, branch, objective, sound, shake, flash, stage, actor, behave,
 * remove, move, moveAsync, face, skin, emote, carry, dropCarried, and calls of setCarried, putOnHeadGear,
 * takeOffHeadGear, the visor). The Godot test builds the same script from the same spec with its factories.
 *
 * - `option_view`: optionView (dialogue.ts) for every option of OPTIONS at every Sentiment of SENTIMENTS.
 * - `run_<name>` (RUNS): one scene per run, stepped STEPS times as the game's loop steps it (the EVENTS of the step
 *   applied first, then `game.input.update(1/60)`, `scene.update(1/60)`, `scene.render(1, 1/60)`); an Autopilot drives
 *   it where the run names a policy. Per step `discrete`: [the draws so far, the running step's id (its spec path:
 *   "3", "0/1/then/0", "i40/0" for a step an event cut in with; "new" for one a step made itself, AskStep's follow-up
 *   say; "resume:<id>" for a ResumeStep), its kind, whether the step that ran ended in this update, the queue's length,
 *   finished, the dialogue [visible, speaker's name, the text shown, typing, the choice buttons [label, locked], the
 *   selection, keyboard], the card layer [visible, what it shows {big, small, color, dim, above} or null, showTap], the
 *   notices' words, the HUD's objective, the campaign [meters, coins, the book's marvels and remembered lines, the
 *   choices made], the sounds played in the step, what he carries [carrying(), mouthFull(), the CarriedLabels in the
 *   world], the head gear [[kind, worn, mode, alive] of each HeadGear in the world, visorStyle], the flash's colour,
 *   the player [skin, anim, facing, state] (null with no world), the actors [[name, skin, anim, dir, behaviour kind,
 *   arrived]], the Autopilot's timer keys and its ask's `forced` pick]; `continuous` (bits): [the dialogue's `shown`,
 *   the flash's alpha, the visor, with a world the camera's shakeX, shakeY (what `shake` asked for), the player's gx,
 *   gy and energy fraction (a scripted run spends none), each actor's gx, gy, each pilot timer's seconds].
 */
import type { MapKey } from '../../../src/content/maps/storyMaps';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey, PlayableCharacterKey } from '../../../src/core/assets/manifest';
import type { Dir8 } from '../../../src/core/math/projection';
import type { Behavior, Point, Who } from '../../../src/entities/actor';
import { CarriedLabel } from '../../../src/entities/carriedLabel';
import { HeadGear } from '../../../src/entities/headGear';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StageOptions, type StoryHooks } from '../../../src/story/engine/storyScene';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { card, type CardOptions } from '../../../src/story/steps/card';
import { carry, carrying, dropCarried, mouthFull, setCarried } from '../../../src/story/steps/carry';
import { branch, call, fx, objective, wait } from '../../../src/story/steps/control';
import { ask, optionView, prof, say, type Option } from '../../../src/story/steps/dialogue';
import { flash, shake, sound } from '../../../src/story/steps/effects';
import { putOnHeadGear, takeOffHeadGear } from '../../../src/story/steps/headGear';
import { actor, behave, emote, face, move, moveAsync, remove, skin, stage } from '../../../src/story/steps/stage';
import type { CampaignState, Effects } from '../../../src/systems/campaign/model';
import { newCampaign } from '../../../src/systems/campaign/rules';
import type { VisorStyle } from '../../../src/systems/story/visorSlit';
import { d, dBits, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'story_steps';
const SRC = 'src/story/steps/dialogue.ts, card.ts, control.ts, effects.ts, stage.ts, carry.ts, headGear.ts';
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

// ------------------------------------------------------------------ option_view

const OPTIONS: Option[] = [
  { label: 'GO ON.' },
  { label: 'NOT NOW.', locked: 'THE MARSHAL WAITS' },
  { label: 'FREE.', cost: 0 },
  { label: 'A LITTLE.', cost: 5 },
  { label: 'SOME.', cost: 10 },
  { label: 'ALL MY GOLD.', cost: 30 },
  { label: 'LOCKED AND DEAR.', locked: 'NO', cost: 5 },
  { label: 'EMPTY LOCK.', locked: '', cost: 10 },
  { label: 'HALF.', cost: 2.5 },
  { label: 'ODD.', cost: Number.NaN },
  { label: 'NEGATIVE.', cost: -5 },
];
const SENTIMENTS = [0, 2.5, 4.5, 5, 9.5, 10, 29, 30, 100, -1];

function optionViews(): Fixture {
  const cases: unknown[] = [];
  for (const s of SENTIMENTS) {
    const state = newCampaign();
    state.meters.sentiment = s;
    for (const o of OPTIONS) cases.push({ option: enc(o), sentiment: d(s), view: enc(optionView(o, state)) });
  }
  return fixture(AREA, 'option_view', 'src/story/steps/dialogue.ts (optionView)', cases);
}

// ------------------------------------------------------------------ the spec

/** A step: [factory, ...arguments], the arguments as the factory takes them (an ask's options' `then` and a branch's arms are specs). */
type Spec = [string, ...unknown[]];

interface OptionSpec {
  label: string;
  locked?: string;
  effects?: Effects;
  then?: Spec[];
  saysInstead?: string;
  cost?: number;
}

/** The branches' conditions, by name (the Godot test has the same). */
const CONDS: Record<string, (s: CampaignState) => boolean> = {
  'sentiment>=20': (s) => s.meters.sentiment >= 20,
  'sentiment>=100': (s) => s.meters.sentiment >= 100,
};

/** Builds a step from its spec, noting its id (`path`) in `ids`. */
function build(spec: Spec, path: string, ids: Map<Step, string>): Step {
  const [f, ...a] = spec;
  let s: Step;
  const list = (specs: Spec[], at: string): Step[] => specs.map((x, k) => build(x, `${at}/${k}`, ids));
  switch (f) {
    case 'say':
      s = a.length > 2 ? say(a[0] as string, a[1] as string, a[2] as { remembered?: boolean; fx?: Effects }) : say(a[0] as string, a[1] as string);
      break;
    case 'prof':
      s = prof(a[0] as string);
      break;
    case 'ask':
      s = ask(a[0] as string, a[1] as string, (a[2] as OptionSpec[]).map((o, k): Option =>
        o.then ? { ...o, then: list(o.then, `${path}/${k}/then`) } : { ...o, then: undefined }));
      break;
    case 'card':
      s = a.length > 2 ? card(a[0] as string, a[1] as string, a[2] as CardOptions) : a.length > 1 ? card(a[0] as string, a[1] as string) : card(a[0] as string);
      break;
    case 'wait':
      s = wait(a[0] as number);
      break;
    case 'branch':
      s = a.length > 2
        ? branch(CONDS[a[0] as string]!, list(a[1] as Spec[], `${path}/yes`), list(a[2] as Spec[], `${path}/no`))
        : branch(CONDS[a[0] as string]!, list(a[1] as Spec[], `${path}/yes`));
      break;
    case 'fx':
      s = fx(a[0] as Effects);
      break;
    case 'objective':
      s = objective(a[0] as string);
      break;
    case 'sound':
      s = sound(a[0] as string);
      break;
    case 'shake':
      s = a.length ? shake(a[0] as number) : shake();
      break;
    case 'flash':
      s = a.length ? flash(a[0] as number) : flash();
      break;
    case 'stage':
      s = stage(a[0] as MapKey, (a[1] ?? []) as Array<{ name: string; who: Who; at: string | Point; face?: Dir8; behavior?: Behavior }>,
        (a[2] ?? {}) as StageOptions);
      break;
    case 'actor':
      s = actor(a[0] as string, a[1] as Who, a[2] as string | Point, a[3] as Behavior | undefined, a[4] as Dir8 | undefined);
      break;
    case 'behave':
      s = behave(a[0] as string, a[1] as Behavior);
      break;
    case 'remove':
      s = remove(a[0] as string);
      break;
    case 'move':
      s = move(a[0] as string, a[1] as string | Point, ...(a.slice(2) as [number?, boolean?]));
      break;
    case 'moveAsync':
      s = moveAsync(a[0] as string, a[1] as string | Point, ...(a.slice(2) as [number?, boolean?]));
      break;
    case 'face':
      s = face(a[0] as string, a[1] as Dir8);
      break;
    case 'skin':
      s = skin(a[0] as PlayableCharacterKey);
      break;
    case 'emote':
      s = a.length > 1 ? emote(a[0] as string, a[1] as 'bark' | 'hurt') : emote(a[0] as string);
      break;
    case 'carry':
      s = carry(a[0] as string);
      break;
    case 'dropCarried':
      s = dropCarried();
      break;
    case 'setCarried':
      s = call((ctx) => setCarried(ctx, a[0] as string | null, a[1] as boolean));
      break;
    case 'gearOn':
      s = call((ctx) => putOnHeadGear(ctx, a[0] as VisorStyle));
      break;
    case 'gearOff':
      s = call((ctx) => takeOffHeadGear(ctx, a[0] as 'knock' | 'lift', (a[1] ?? null) as Point | null));
      break;
    case 'visor':
      s = call((ctx) => {
        ctx.visor = a[0] as number;
      });
      break;
    default:
      throw new Error(`story_steps dump: no step ${f}`);
  }
  ids.set(s, path);
  return s;
}

// ------------------------------------------------------------------ runs

/** An event applied before the step it names. */
type Ev =
  | [number, 'tap', number, number]
  | [number, 'tapChoice', number]
  | [number, 'key', string]
  | [number, 'interrupt', Spec[]]
  | [number, 'speed', 'slow' | 'normal' | 'fast' | 'instant'];

interface Run {
  name: string;
  level: number;
  seed: number;
  sentiment: number;
  speed: 'slow' | 'normal' | 'fast' | 'instant';
  /** An Autopilot's policy (choice, skill, seed), or none. */
  pilot: { choice: 'first' | 'last' | 'random'; skill: number; seed: number } | null;
  steps: number;
  script: Spec[];
  events: Ev[];
}

const p = (x: number, y: number): Point => ({ x, y });

/** Presses of a continue key every `every` steps from `from` to `to`. */
function confirms(from: number, to: number, every: number, key = 'confirm'): Ev[] {
  const out: Ev[] = [];
  for (let s = from; s <= to; s += every) out.push([s, 'key', key]);
  return out;
}

const LONG_SMALL = 'THE SMALL TEXT GOES ON FOR A WHILE SO IT CANNOT BE READ';
const TOO_LONG = 'THIS SMALL TEXT IS SO LONG THAT READING IT WOULD TAKE MORE THAN SIX SECONDS, SO THE CARD WAITS FOR A TAP INSTEAD';

const RUNS: Run[] = [
  {
    name: 'say', level: 1, seed: 41, sentiment: 30, speed: 'normal', pilot: null, steps: 260,
    script: [
      ['say', 'jack', 'THE BUCKET IS ON YOUR HEAD, ZAMPANO.'],
      ['prof', 'A KNIGHT, LADIES AND GENTLEMEN, IS A MAN ON A HORSE.'],
      ['say', 'zampano', 'I WAS A FISH ONCE.', { remembered: true }],
      ['say', 'santina', 'THANK YOU.', { fx: { sentiment: 5, standing: 1 } }],
      ['say', 'nobody', 'AN UNKNOWN SPEAKER.'],
      ['say', 'jack', 'FAST NOW.'],
    ],
    events: [
      [2, 'key', 'confirm'],
      [5, 'tap', 100, 200],
      [12, 'tap', 30, 380],
      [13, 'key', 'confirm'],
      [20, 'key', 'action'],
      [60, 'key', 'pee'],
      [61, 'tap', 108, 300],
      [130, 'key', 'confirm'],
      [140, 'key', 'confirm'],
      [141, 'key', 'confirm'],
      [150, 'speed', 'slow'],
      [160, 'key', 'confirm'],
      [200, 'key', 'confirm'],
      [201, 'speed', 'instant'],
      [215, 'tap', 50, 50],
      [230, 'key', 'confirm'],
    ],
  },
  {
    name: 'ask', level: 1, seed: 42, sentiment: 20, speed: 'normal', pilot: null, steps: 480,
    script: [
      ['ask', 'marshal', 'WILL YOU TAKE THE CROSS?', [
        { label: 'I WILL.' },
        { label: 'I GIVE MY COAT.', cost: 10, effects: { marvel: 'THE COAT' }, then: [['say', 'marshal', 'A FINE COAT.'], ['card', 'THE CROSS', 'SEWN ON', { seconds: 1 }]] },
        { label: 'NOT YET.', locked: 'THE MARSHAL WAITS' },
        { label: 'ALL MY GOLD.', cost: 30 },
        { label: 'NOTHING.', saysInstead: 'I SAY NOTHING AT ALL.' },
      ]],
      ['ask', 'marshal', 'AND NOW?', [{ label: 'EVERYTHING.', cost: 50 }, { label: 'NO.', locked: 'YOU CANNOT' }]],
      ['ask', 'jack', 'ONE MORE?', [{ label: 'YES.', effects: { sentiment: 2 } }, { label: 'OTHER.', saysInstead: 'SOMETHING ELSE.' }]],
      ['say', 'marshal', 'DONE.'],
    ],
    events: [
      [3, 'key', 'confirm'],
      [12, 'tap', 100, 380],
      [22, 'key', 'confirm'],
      [40, 'key', 'down'],
      [41, 'key', 'down'],
      [42, 'key', 'confirm'],
      [50, 'tapChoice', 3],
      [60, 'key', 'up'],
      [61, 'tapChoice', 1],
      ...confirms(90, 230, 20),
      [250, 'interrupt', [['say', 'professor', 'AN ASIDE.'], ['wait', 0.2]]],
      [262, 'key', 'confirm'],
      [275, 'key', 'confirm'],
      [340, 'key', 'down'],
      [341, 'key', 'confirm'],
      ...confirms(360, 460, 12, 'action'),
    ],
  },
  {
    name: 'ask_unmoved', level: 3, seed: 43, sentiment: 3, speed: 'fast', pilot: null, steps: 300,
    script: [
      ['ask', 'jack', 'WHAT WILL YOU GIVE?', [{ label: 'MY BONE.', cost: 5 }, { label: 'MY BED.', cost: 10, then: [['say', 'jack', 'YOUR BED!']] }]],
      ['say', 'jack', 'SO BE IT.'],
    ],
    events: [
      [20, 'tap', 100, 380],
      [60, 'tapChoice', 1],
      ...confirms(90, 290, 20),
    ],
  },
  {
    name: 'card', level: 1, seed: 44, sentiment: 10, speed: 'normal', pilot: null, steps: 900,
    script: [
      ['card', 'UNTIMED', 'WAITS FOR A TAP'],
      ['card', 'TIMED', '', { seconds: 1.5 }],
      ['card', 'A LONG TIMED CARD', LONG_SMALL, { seconds: 1 }],
      ['card', 'TOO LONG', TOO_LONG, { seconds: 1 }],
      ['card', 'FLASH', 'WITH A SOUND', { flash: true, sound: 'glitch', color: '#ff5050', dim: 0.8, above: 'A LINE ABOVE' }],
      ['card', 'SHORT', '', { seconds: 0.5 }],
      ['card', 'BIG ONLY'],
      ['card', 'QUIET', '', { seconds: 0, sound: '', dim: 0 }],
      ['wait', 0.5],
      ['fx', { sentiment: 3, coins: 2 }],
      ['objective', 'FIND THE BOWL'],
      ['sound', 'bark'],
      ['shake'],
      ['shake', 7],
      ['flash'],
      ['flash', 16711680],
      ['branch', 'sentiment>=20', [['say', 'jack', 'YES BRANCH.']], [['say', 'jack', 'NO BRANCH.'], ['wait', 0.1]]],
      ['fx', { sentiment: 20 }],
      ['branch', 'sentiment>=20', [['say', 'jack', 'YES AGAIN.']]],
      ['branch', 'sentiment>=100', [['say', 'jack', 'NEVER.']]],
      ['say', 'jack', 'END.'],
      ['objective', ''],
    ],
    events: [
      [10, 'tap', 100, 200],
      [21, 'tap', 100, 200],
      [30, 'key', 'confirm'],
      [200, 'tap', 100, 200],
      [300, 'key', 'confirm'],
      [500, 'key', 'confirm'],
      [520, 'key', 'confirm'],
      [600, 'tap', 10, 10],
      ...confirms(800, 1400, 25),
    ],
  },
  {
    name: 'stage', level: 1, seed: 45, sentiment: 30, speed: 'fast', pilot: null, steps: 720,
    script: [
      ['stage', 'neighborhood', [{ name: 'jack', who: 'jack', at: '1', face: 'S' }, { name: 'legate', who: 'bishop', at: '7', behavior: { kind: 'idle' } }], { skin: 'plain' }],
      ['say', 'bishop', 'SWEAR.'],
      ['move', 'jack', '3'],
      ['move', 'zampano', '2'],
      ['move', 'zampano', p(10.5, 4.5), 2.4, true],
      ['moveAsync', 'jack', '1', 1.5],
      ['face', 'jack', 'N'],
      ['face', 'legate', 'N'],
      ['face', 'zampano', 'W'],
      ['emote', 'jack', 'hurt'],
      ['emote', 'zampano'],
      ['actor', 'watson', 'watson', '5', { kind: 'wander', center: p(18.5, 3.5), radius: 1, speed: 1.2 }, 'E'],
      ['wait', 1],
      ['behave', 'watson', { kind: 'idle', face: 'player' }],
      ['wait', 0.3],
      ['remove', 'watson'],
      ['actor', 'cat', 'cat', p(12.5, 4.5)],
      ['skin', 'zampanoKnight'],
      ['carry', 'A SCRAP OF RED CLOTH'],
      ['wait', 0.5],
      ['setCarried', 'A SACK', true],
      ['wait', 0.5],
      ['dropCarried'],
      ['gearOn', 'bucket'],
      ['visor', 0.5],
      ['wait', 0.5],
      ['gearOff', 'knock', p(11.5, 4.5)],
      ['wait', 1.5],
      ['gearOn', 'helmet'],
      ['wait', 0.2],
      ['gearOff', 'lift'],
      ['wait', 1],
      ['gearOff', 'knock'],
      ['carry', 'THE BOWL'],
      ['gearOn', 'bucket'],
      ['wait', 0.3],
      ['stage', 'neighborhood', [], {}],
      ['wait', 0.3],
      ['setCarried', null, false],
      ['say', 'jack', 'GONE.'],
    ],
    events: [
      [20, 'key', 'confirm'],
      [40, 'key', 'confirm'],
      ...confirms(610, 710, 20),
    ],
  },
  {
    // The 8 s limit of `move` (an actor and Zampanò walking straight into the wall under them: neither arrives), the
    // calls made before any stage (carry, setCarried, the head gear: nothing, visorStyle kept), a second gear put on
    // over the first (the first taken off the stage), a patrolling actor placed by `stage`, Zampanò's 'hurt', shakes.
    name: 'move_limit', level: 1, seed: 48, sentiment: 10, speed: 'fast', pilot: null, steps: 1100,
    script: [
      ['carry', 'NO STAGE YET'],
      ['setCarried', 'A SACK', true],
      ['gearOn', 'bucket'],
      ['gearOff', 'lift'],
      ['stage', 'neighborhood', [
        { name: 'pug', who: 'watson', at: p(10.5, 5.5), face: 'S' },
        { name: 'santina', who: 'santina', at: '5', behavior: { kind: 'patrol', points: [p(18.5, 3.5), p(20.5, 3.5)], speed: 1 } },
      ], { at: '4' }],
      ['gearOn', 'bucket'],
      ['wait', 0.2],
      ['gearOn', 'helmet'],
      ['shake'],
      ['move', 'pug', p(10.5, 7.5)],
      ['shake', 7],
      ['move', 'zampano', p(11.5, 7.5)],
      ['emote', 'zampano', 'hurt'],
      ['wait', 0.5],
      ['say', 'santina', 'STUCK.'],
    ],
    events: confirms(1040, 1090, 10),
  },
  {
    name: 'pilot_first', level: 1, seed: 46, sentiment: 20, speed: 'normal', pilot: { choice: 'first', skill: 0.7, seed: 3 }, steps: 700,
    script: [
      ['say', 'jack', 'THE AUTOPILOT READS THIS.'],
      ['ask', 'jack', 'PICK ONE.', [{ label: 'NOT THIS.', locked: 'NO' }, { label: 'THIS.' }, { label: 'THAT.' }]],
      ['card', 'A CARD', 'FOR THE AUTOPILOT'],
      ['card', 'TIMED', '', { seconds: 0.3 }],
      ['ask', 'jack', 'PICK ONE.', [{ label: 'NOT THIS.', locked: 'NO' }, { label: 'THIS.' }, { label: 'THAT.' }]],
      ['ask', 'jack', 'PICK ONE.', [{ label: 'NOT THIS.', locked: 'NO' }, { label: 'THIS.' }, { label: 'THAT.' }]],
      ['wait', 0.5],
      ['prof', 'THE END OF THE TEST.'],
    ],
    events: [],
  },
  {
    name: 'pilot_random', level: 3, seed: 47, sentiment: 40, speed: 'slow', pilot: { choice: 'random', skill: 0.4, seed: 9 }, steps: 900,
    script: [
      ['ask', 'marshal', 'WHICH WAY?', [{ label: 'NORTH.' }, { label: 'SOUTH.', cost: 10 }, { label: 'EAST.', cost: 99 }, { label: 'WEST.', then: [['say', 'marshal', 'WEST IT IS.']] }]],
      ['ask', 'marshal', 'WHICH WAY?', [{ label: 'NORTH.' }, { label: 'SOUTH.', cost: 10 }, { label: 'EAST.', cost: 99 }, { label: 'WEST.', then: [['say', 'marshal', 'WEST IT IS.']] }]],
      ['ask', 'marshal', 'AGAIN?', [{ label: 'YES.' }, { label: 'NO.' }, { label: 'MAYBE.' }]],
      ['card', 'THE ROAD', 'GOES ON'],
      ['ask', 'marshal', 'LAST.', [{ label: 'ONLY ONE.', cost: 500 }]],
      ['say', 'marshal', 'GOOD.'],
    ],
    events: [[100, 'interrupt', [['say', 'professor', 'MEANWHILE.']]]],
  },
];

/** A PixelText's words (its spans' text joined). */
function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

/** The scene's private members the dump reads (read at run time: it only reads them). */
interface ScenePrivate {
  runner: { queue: Step[]; current: (Step & { inner?: Step }) | null; finished: boolean };
  notices: { items: readonly { words: string }[] };
}

interface BoxPrivate {
  root: { visible: boolean };
  full: string;
  shown: number;
  text: unknown;
  speakerText: unknown;
  typing: boolean;
  choiceList: { buttons: { text: unknown; locked: boolean; boxX: number; boxY: number; boxW: number; boxH: number }[]; selected: number; keyboard: boolean };
}

function run(c: Run): Fixture {
  const game = sv().game;
  const errors: string[] = [];
  const errorWas = console.error;
  console.error = (...args: unknown[]) => {
    errors.push(args.map(String).join(' '));
  };
  try {
    return runCounted(c, game, errors);
  } finally {
    console.error = errorWas;
  }
}

function runCounted(c: Run, game: Game, errors: string[]): Fixture {
  return counted(c.seed, (draws) => {
    const ids = new Map<Step, string>();
    const sounds: string[] = [];
    const audio = game.audio;
    const playWas = audio.play;
    audio.play = ((name: string, opts?: unknown) => {
      sounds.push(name);
      return (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
    }) as typeof audio.play;
    const speedWas = game.settings.textSpeed;
    game.settings.textSpeed = c.speed;
    const state = newCampaign();
    state.meters.sentiment = c.sentiment;
    const fired: string[] = [];
    const sub: SubLevelDef = { id: 'T.1', title: 'Test scene', happens: 'A TEST.', source: 'ADAPTATION', script: () => c.script.map((s, k) => build(s, String(k), ids)) };
    const chapter = {
      number: c.level, title: 'Test level', intro: 'A TEST.', cast: 'NOBODY', theme: 'study', music: 'medieval', subLevels: [sub],
      professor: { text: 'A TEST.' },
    } as unknown as ChapterDef;
    const hooks: StoryHooks = { onFinished: () => fired.push('finished'), onMenu: () => fired.push('menu') };
    const scene = new StoryScene(game, state, chapter, sub, hooks);
    scene.resize(W, H);
    const pilot = c.pilot ? new Autopilot({ choice: c.pilot.choice, skill: c.pilot.skill, ending: 'knight', seed: c.pilot.seed }) : null;
    game.input.clearPending();
    scene.pilot = pilot;
    const priv = scene as unknown as ScenePrivate;
    const box = scene.dialogue as unknown as BoxPrivate;
    const idOf = (s: (Step & { inner?: Step }) | null): string | null => {
      if (!s) return null;
      if (s.constructor.name === 'ResumeStep') return `resume:${ids.get(s.inner!) ?? 'new'}`;
      return ids.get(s) ?? 'new';
    };
    const discrete: unknown[] = [];
    const continuous: unknown[] = [];
    const record = (ended: boolean): void => {
      const cur = priv.runner.current;
      const cards = scene.cards as unknown as { root: { visible: boolean }; shown: Record<string, unknown> | null; showTap: boolean };
      const so = scene.screenOverlay as unknown as { flashColor: number; flashAlpha: number };
      const w = scene.world;
      const pl = w ? w.player : null;
      const actors = [...scene.actors.values()];
      const timers = pilot ? [...(pilot as unknown as { timers: Map<string, number> }).timers.entries()] : [];
      const inner = cur && cur.constructor.name === 'ResumeStep' ? cur.inner! : cur;
      const forced = inner && inner.constructor.name === 'AskStep' ? (inner as unknown as { forced: number }).forced : null;
      const m = state.meters;
      discrete.push([
        draws(),
        idOf(cur),
        cur ? cur.constructor.name : null,
        ended,
        priv.runner.queue.length,
        priv.runner.finished,
        [box.root.visible, textOf(box.speakerText), textOf(box.text), box.typing,
          box.choiceList.buttons.map((b) => [textOf(b.text), b.locked]), box.choiceList.selected, box.choiceList.keyboard],
        [cards.root.visible, cards.shown ? enc(cards.shown) : null, cards.showTap],
        priv.notices.items.map((n) => n.words),
        textOf((scene.hud as unknown as { objective: unknown }).objective),
        [[d(m.sentiment), d(m.supervillained), d(m.grace), d(m.standing)], d(state.coins), [...state.book.marvels], [...state.book.remembered],
          [...scene.metrics.choices]],
        sounds.splice(0),
        [carrying(scene), mouthFull(scene), w ? w.entities.filter((e) => e instanceof CarriedLabel).length : null],
        [w ? w.entities.filter((e) => e instanceof HeadGear).map((g) => [(g as HeadGear).kind, (g as HeadGear).worn,
          (g as unknown as { mode: string }).mode, g.alive]) : null, scene.visorStyle],
        so.flashColor,
        pl ? [pl.animator.key, pl.animator.anim, pl.facing, pl.state] : null,
        actors.map((a) => [a.label, a.animator?.key ?? null, a.animator?.anim ?? null, a.animator?.dir ?? null, a.behavior.kind, a.arrived]),
        timers.map(([k]) => k),
        forced,
      ]);
      continuous.push([box.shown, so.flashAlpha, scene.visor, ...(w ? [w.camera.shakeX, w.camera.shakeY] : []),
        ...(pl ? [pl.gx, pl.gy, pl.energy.fraction] : []), ...actors.flatMap((a) => [a.gx, a.gy]),
        ...timers.map(([, v]) => v)].map(dBits));
    };
    scene.enter();
    record(false);
    for (let step = 1; step <= c.steps; step++) {
      for (const e of c.events) {
        if (e[0] !== step) continue;
        switch (e[1]) {
          case 'tap': game.input.pushTap(e[2], e[3]); break;
          case 'tapChoice': {
            const b = box.choiceList.buttons[e[2]];
            if (!b) throw new Error(`story_steps dump: ${c.name}: no choice ${e[2]} at step ${step}`);
            game.input.pushTap(b.boxX + b.boxW / 2, b.boxY + b.boxH / 2);
            break;
          }
          case 'key': game.input.trigger(e[2] as 'confirm'); break;
          case 'interrupt': scene.interrupt(e[2].map((s, k) => build(s, `i${step}/${k}`, ids))); break;
          case 'speed': game.settings.textSpeed = e[2]; break;
        }
      }
      game.input.update(DT);
      const before = priv.runner.current;
      scene.update(DT);
      scene.render(1, DT);
      record(priv.runner.current !== before);
    }
    const out = {
      level: c.level,
      seed: c.seed,
      sentiment: d(c.sentiment),
      speed: c.speed,
      pilot: c.pilot ? enc(c.pilot) : null,
      bank: environmentArtBank(),
      steps: c.steps,
      script: enc(c.script),
      events: enc(c.events),
      discrete,
      continuous,
      fired,
      sounds: sounds.splice(0),
      errors,
    };
    scene.exit();
    out.sounds.push(...sounds.splice(0));
    audio.play = playWas;
    game.settings.textSpeed = speedWas;
    game.input.clearPending();
    game.input.override = null;
    return fixture(AREA, `run_${c.name}`, SRC, out);
  });
}

export async function dump(): Promise<Fixture[]> {
  const keys = ['zampano', 'zampanoKnight', 'jack', 'jackKnight', 'watson', 'santina', 'cat', 'bishop', 'professor',
    'bagnaskizMarshal'] as CharacterKey[];
  await ensureCharacters(keys);
  return [optionViews(), ...RUNS.map(run)];
}

