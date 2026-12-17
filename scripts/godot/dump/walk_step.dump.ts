/**
 * The dream walk (src/story/walk/walkStep.ts; godot/src/story/walk/walk_step.gd, class WalkStep; with the forage,
 * src/story/walk/forage.ts) played as scripted traces (godot/tests/unit/test_walk_runs.gd), computed in the harness's
 * Chromium on the booted game, as story_steps.dump.ts does: a StoryScene made over `__sv.game` with a test chapter (of
 * the run's level, with the run's bullies at the treats) and its one sub-level 'T.1', resized to W x H and entered by
 * hand (never pushed), its script built from the run's SPEC with the real step factories (stage, call, card, wait, the
 * head gear and the visor, walk), a walk's hooks named in the spec and written the same way in the Godot test (HOOKS).
 * Math.random is the harness's stream seeded with the run's seed and counted.
 *
 * Each run (RUNS) steps the scene STEPS times as the game's loop steps it: the step's inputs applied first (the move
 * as `game.input.override = { x, y, run }`, the presses as `game.input.trigger(action)`), then `game.input.update(1/60)`,
 * `scene.update(1/60)`, `scene.render(1, 1/60)`. A scripted run's inputs are worked out here by a driver from the
 * scene as it stands (the stick toward a target along the tiles `Autopilot.findPath` gives, never drawing a number: a
 * driver of the dump's own, not the scene's pilot), and recorded: the Godot test replays them and works out nothing.
 * A run with a `pilot` is played by an Autopilot (`scene.pilot`), which sets the override itself.
 *
 * Per run, `run_<name>.json`: the spec, the level, the seed, the bullies, the belly's meter at the start, the pilot's
 * policy, the art bank, the steps, `fields` (the continuous fields below); `runs` (the RUN flag of the scripted move,
 * from the step named on) and `presses` ([step, action]); `channels`, the discrete record, one list per channel
 * (CHANNELS), each value written only when it changes ([step, value], from step 0, the state after enter): `draws` (so
 * far), `kind` (the running step's TS class name), `walk` [collected, complete, pickups left], `data` (w.data, numbers as
 * bits), `notices` (their words), `sounds` (played in the step), `calls` (the scene's calls made in the step: ['say',
 * text, colour], ['notice', text, colour, delay], ['sayOver', text, colour], ['showcase', sprite, caption]), `card` (the
 * card layer [shown, what it shows]), `hud` [the objective, the mode (label, colour) or null], `fire` [the burning
 * tiles, the sum of their keys], `arrow` [its caption text, the caption shown, its place (null when hidden), its
 * Graphics' instructions with a shape, its fills] and `marks` (the sight cones' and the goal markers' instructions with a
 * shape; both null while the walk is not the running step, plain or resumed: it destroys its drawings when it stops),
 * `forage` (its debugState, null with none), `metrics` [restarts, caught, nerveBroken], `player` [his state, noRun, the
 * action button's mode], `actors` ([name, behaviour kind] in order); `counts`, the number of continuous values each step
 * ([step, n], written when it changes); `fired`, `errors` (none). `run_<name>_cont.bin` (binary, little-endian float64;
 * the layout in `run_<name>_cont.json`): first a scripted run's moves (x, y for each of steps 1..STEPS), then each
 * step's continuous values (steps 0..STEPS): the run's fields (his gx, gy, w.time; w.nerve in a pace walk; w.thirst and
 * his speedMul with thirst; the visor where the script sets it), with a stage the camera's x, y and shakeX, each actor's
 * gx, gy, alert, the mirage (x, y) where the walk has one, and the points of each arrow the pointer filled, summed (one
 * value each; none while the walk is not the running step).
 */
import { DIGESTION, STORY } from '../../../src/config';
import type { MapKey } from '../../../src/content/maps/storyMaps';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey, SpriteKey } from '../../../src/core/assets/manifest';
import type { Dir8 } from '../../../src/core/math/projection';
import type { Actor, Behavior, Point, Who } from '../../../src/entities/actor';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StageOptions, type StoryHooks } from '../../../src/story/engine/storyScene';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { discoverInstrument, playInstrument } from '../../../src/story/band';
import { card, type CardOptions } from '../../../src/story/steps/card';
import { call, wait } from '../../../src/story/steps/control';
import { putOnHeadGear } from '../../../src/story/steps/headGear';
import { stage } from '../../../src/story/steps/stage';
import { Forage } from '../../../src/story/walk/forage';
import { walk, type Pickup, type WalkDef, type WalkState } from '../../../src/story/walk/walkStep';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { clearWay } from '../../../src/systems/combat/cutOff';
import type { VisorStyle } from '../../../src/systems/story/visorSlit';
import { C } from '../../../src/ui/widgets/retro';
import { binary, d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'walk_step';
const SRC = 'src/story/walk/walkStep.ts, src/story/walk/forage.ts';
const DT = 1 / 60;
/** The view the scenes are laid out for. */
const W = 216;
const H = 400;
/** The bucket scene's corner and the pace scene's (1.2's CORNER). */
const CORNER = { x: 3.5, y: 12.4 };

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

// ------------------------------------------------------------------ the hooks (the Godot test has the same)

type Ctx = StoryScene;
const num = (v: unknown): number => (v as number | undefined) ?? 0;

const CALLS: Record<string, (ctx: Ctx) => void> = {
  /** The guard's sight cone. */
  guard: (ctx) => {
    ctx.actor('guard').sight = { range: 3.5, halfAngle: 0.6 };
  },
  /** A hostile who catches him by touch. */
  hostile: (ctx) => {
    ctx.actor('pug').hostile = true;
  },
  /** A companion who falls in beside him. */
  follow: (ctx) => {
    ctx.actor('conf').setBehavior({ kind: 'follow', target: ctx.player, distance: 1.2, speed: 2.6 });
  },
};

const ON_ACTION: Record<string, (ctx: Ctx, w: WalkState) => void> = {
  /** 1.1's bucket echo. */
  bucket: (ctx, w) => {
    ctx.player.startAction('bark', 0.3);
    playInstrument(ctx, 'echo-bucket');
    ctx.say('BWOOF! (IT ECHOES INSIDE THE BUCKET.)', { x: ctx.player.gx, y: ctx.player.gy });
    if (!w.data.bwoof) {
      w.data.bwoof = true;
      ctx.hushMusic();
    }
    discoverInstrument(ctx, 'echo-bucket');
    w.data.bow = 0.8;
  },
  /** A scene's own action that is not a bark. */
  hush: (ctx, w) => {
    w.data.hush = num(w.data.hush) + 1;
    ctx.notice('HUSH...', C.cyan);
  },
};

const ON_UPDATE: Record<string, (ctx: Ctx, w: WalkState, dt: number) => void> = {
  /** 1.1's bucket sliding down. */
  bucket: (ctx, w, dt) => {
    const V = STORY.VISOR;
    const p = ctx.player;
    const still = Math.hypot(p.vx, p.vy) < 0.2;
    const stillT = still ? ((w.data.stillT as number) ?? 0) + dt : 0;
    const bow = Math.max(0, ((w.data.bow as number) ?? 0) - dt);
    w.data.stillT = stillT;
    w.data.bow = bow;
    const down = stillT > V.STILL_AFTER || bow > 0;
    ctx.visor = down ? Math.min(V.MAX, ctx.visor + V.DOWN_RATE * dt) : Math.max(0, ctx.visor - V.UP_RATE * dt);
    if (!w.data.told && w.time > 0.6) {
      w.data.told = true;
      ctx.notice('WALK ON TO PUSH THE BUCKET UP. STOP AND IT SLIDES DOWN', C.cyan);
    }
  },
  /** 1.2's creak in the dark corner; past 4.4 s he is made unshakeable (Supervillained 95). */
  creak: (ctx, w, dt) => {
    const t = ((w.data.creak as number) ?? STORY.LESSONS.CREAK_EVERY) - dt;
    w.data.creak = t;
    if (t <= 0) {
      w.data.creak = STORY.LESSONS.CREAK_EVERY;
      ctx.say('CREAK.', CORNER, '#9aa4c0');
      ctx.shake(1.5);
    }
    if (!w.data.brave && w.time > 4.4) {
      w.data.brave = true;
      ctx.state.meters.supervillained = 95;
    }
  },
};

const ON_PICKUP: Record<string, (ctx: Ctx, p: Pickup, w: WalkState) => void> = {
  /** The first coin drops a shard elsewhere (`w.spawn`). */
  spawnOnce: (_ctx, p, w) => {
    w.data.last = p.label ?? p.kind;
    if (p.kind === 'coin' && !w.data.spawned) {
      w.data.spawned = true;
      w.spawn({ at: { x: 8.5, y: 2.5 }, kind: 'shard', label: 'A SHARD THAT FELL' });
    }
  },
};

const CAUGHT_BACK: Record<string, (ctx: Ctx, w: WalkState) => string> = {
  again: (_ctx, w) => (num(w.data.resets) > 0 ? 'AGAIN, FROM THE CHECKPOINT' : 'BACK TO WHERE YOU STARTED, QUIETLY'),
};

const ON_RESET: Record<string, (ctx: Ctx, w: WalkState) => void> = {
  count: (_ctx, w) => {
    w.data.resets = num(w.data.resets) + 1;
  },
};

const START_AFTER: Record<string, (w: WalkState) => boolean> = {
  after06: (w) => w.time > 0.6,
};

const POINTER: Record<string, (ctx: Ctx, w: WalkState) => { at: Point; label: string | null; ring?: boolean } | null> = {
  lookHere: (_ctx, w) => (w.time < 2.5 ? { at: { x: 4.5, y: 2.5 }, label: 'LOOK HERE', ring: true } : null),
};

const DONE_WHEN: Record<string, (ctx: Ctx, w: WalkState) => boolean> = {
  late: (_ctx, w) => w.time > 6,
};

/** A WalkDef from its spec: the hooks' names replaced by the hooks (the rest as it is). */
function walkDef(spec: Record<string, unknown>): WalkDef {
  const def = { ...spec } as Record<string, unknown>;
  const hook = <T>(key: string, table: Record<string, T>) => {
    if (typeof def[key] !== 'string') return;
    const f = table[def[key] as string];
    if (!f) throw new Error(`walk_step dump: no ${key} hook ${def[key]}`);
    def[key] = f;
  };
  hook('onAction', ON_ACTION);
  hook('onUpdate', ON_UPDATE);
  hook('onPickup', ON_PICKUP);
  hook('caughtBack', CAUGHT_BACK);
  hook('onReset', ON_RESET);
  hook('pointer', POINTER);
  hook('doneWhen', DONE_WHEN);
  if (def.fire) {
    const f = def.fire as Record<string, unknown>;
    def.fire = { ...f, startAfter: START_AFTER[f.startAfter as string]! };
  }
  return def as unknown as WalkDef;
}

// ------------------------------------------------------------------ the spec

/** A step: [factory, ...arguments]. */
type Spec = [string, ...unknown[]];

/** Builds a step from its spec; a walk is noted in `walks`. */
function build(spec: Spec, walks: Step[]): Step {
  const [f, ...a] = spec;
  switch (f) {
    case 'stage':
      return stage(a[0] as MapKey, (a[1] ?? []) as Array<{ name: string; who: Who; at: string | Point; face?: Dir8; behavior?: Behavior }>,
        (a[2] ?? {}) as StageOptions);
    case 'call': {
      const fn = CALLS[a[0] as string];
      if (!fn) throw new Error(`walk_step dump: no call ${a[0]}`);
      return call(fn);
    }
    case 'card':
      return card(a[0] as string, a[1] as string, a[2] as CardOptions);
    case 'wait':
      return wait(a[0] as number);
    case 'gearOn':
      return call((ctx) => putOnHeadGear(ctx, a[0] as VisorStyle));
    case 'visor':
      return call((ctx) => {
        ctx.visor = a[0] as number;
      });
    case 'walk': {
      const s = walk(walkDef(a[0] as Record<string, unknown>));
      walks.push(s);
      return s;
    }
    default:
      throw new Error(`walk_step dump: no step ${f}`);
  }
}

// ------------------------------------------------------------------ the scripts

const BUCKET: Spec[] = [
  ['stage', 'neighborhood', [{ name: 'watson', who: 'watson', at: { x: 4.5, y: 19.4 }, face: 'NW' }], { skin: 'plain', at: { x: 3.5, y: 18.5 }, face: 'E' }],
  ['gearOn', 'bucket'],
  ['visor', STORY.VISOR.MAX],
  ['walk', {
    objective: 'WALK HOME TO THE IVY GATE. KEEP YOUR HEAD UP',
    goal: { reach: '6', label: 'THE IVY GATE', landmark: { style: 'ivy', orientation: 'NE' } },
    noRun: true,
    action: 'BARK',
    onAction: 'bucket',
    onUpdate: 'bucket',
  }],
  ['card', 'HOME', 'THROUGH THE IVY', { seconds: 0.5 }],
];

const PACE: Spec[] = [
  ['stage', 'study', [
    { name: 'prof', who: 'professor', at: { x: 9.7, y: 9.9 }, behavior: { kind: 'idle', face: 'player' } },
    { name: 'conf', who: 'confusione', at: '5', behavior: { kind: 'idle', face: 'player' } },
  ], { skin: 'plain', at: 'S', face: 'NW' }],
  ['call', 'follow'],
  ['walk', {
    objective: 'GO TO THE DARK CORNER. TREMBLE IF YOU MUST. DO NOT STOP, DO NOT CHARGE',
    goal: { reach: CORNER, label: 'THE DARK CORNER' },
    pace: { pressure: STORY.LESSONS.FEAR, companions: ['conf', 'prof'], broken: { title: 'HE RAN BACK', text: 'GO ON AFRAID: NO STOPPING, NO CHARGING, NO TURNING BACK' } },
    onUpdate: 'creak',
  }],
  ['card', '', "IT IS ONE OF THE PROFESSOR'S SLIPPERS.", { color: '#f0d8a0', seconds: 0.5 }],
];

const PICKUPS: Spec[] = [
  ['stage', 'neighborhood', [], { skin: 'plain', at: 'S', face: 'E' }],
  ['walk', {
    objective: 'GATHER WHAT THE LANE LEFT',
    pickups: [
      { at: { x: 3.5, y: 2.5 }, kind: 'coin', label: 'A BISCUIT', sprite: 'biscuit', detail: 'biscuit' },
      { at: { x: 4.5, y: 4.5 }, kind: 'coin', sprite: 'treat', bob: true },
      { at: { x: 5.5, y: 2.5 }, kind: 'shard', label: 'A SHARD OF COURAGE' },
      { at: '3', kind: 'marvel', label: 'MARVEL: THE LANE', effects: { sentiment: 2 } },
      { at: { x: 9.5, y: 4.5 }, kind: 'coin', label: 'A COIN', effects: { coins: 1 } },
      { at: '7', kind: 'relic', label: 'A RELIC', text: 'IT IS VERY OLD, AND IT SMELLS OF SOUP.' },
      { at: { x: 16.5, y: 4.5 }, kind: 'tear', label: 'A TEAR' },
      { at: { x: 16.5, y: 2.5 }, kind: 'spot', label: 'THE CORNER' },
    ],
    need: 8,
    counter: 'THINGS',
    checkpoints: ['1', '5'],
    onPickup: 'spawnOnce',
  }],
];

const GUARD: Spec[] = [
  ['stage', 'lawn', [
    { name: 'guard', who: 'jack', at: { x: 11.5, y: 15.5 }, face: 'S', behavior: { kind: 'idle' } },
    { name: 'pug', who: 'watson', at: { x: 3.5, y: 13.5 }, behavior: { kind: 'idle', face: 'player' } },
  ], { skin: 'plain', at: 'S', face: 'N' }],
  ['call', 'guard'],
  ['call', 'hostile'],
  ['walk', {
    objective: 'REACH THE OLD TREE UNSEEN',
    action: 'HIDE',
    goal: { reach: '2', label: 'THE OLD TREE' },
    caught: 'restart',
    caughtText: 'JACK SAW YOU',
    caughtBack: 'again',
    onAction: 'hush',
    checkpoints: ['9'],
    onReset: 'count',
    forage: false,
  }],
];

const THIRST: Spec[] = [
  ['stage', 'lawn', [], { skin: 'plain', at: 'S', face: 'N' }],
  ['walk', {
    objective: 'FIND THE WATER',
    goal: { reach: 'E', label: 'THE GATE' },
    thirst: { mirage: '3', drain: 0.06 },
    speed: 1.2,
  }],
];

const SCRAMBLE: Spec[] = [
  ['stage', 'neighborhood', [], { skin: 'plain', at: 'S', face: 'E' }],
  ['walk', {
    objective: 'FOLLOW THE LANE',
    goal: { reach: '8', label: 'THE FAR GATE', top: 20 },
    survive: 4,
    scramble: true,
    speed: 0.9,
    pointer: 'lookHere',
    doneWhen: 'late',
    kit: 'pennon',
  }],
];

const FIRE: Spec[] = [
  ['stage', 'neighborhood', [], { skin: 'plain', at: { x: 3.5, y: 14.5 }, face: 'E' }],
  ['walk', {
    objective: 'RUN FROM THE FIRE',
    goal: { reach: { x: 22.5, y: 14.5 }, label: 'THE FAR GATE' },
    fire: { from: { x: 12.5, y: 16.5 }, spread: 0.5, startAfter: 'after06' },
  }],
];

/**
 * The edges the long runs miss (a mutation check let them through): a pickup exactly PICKUP_RADIUS away (taken: `>`
 * skips only a farther one), a stick pushed exactly CHARGE_MAG (a charge: `>=`), standing in the fire where the
 * knockback has nowhere to send him (his start: a knockback of nothing), so the burn waits for the hurt to end (and the
 * digestion's warning, carried over full, waits while he is hurt), and barking all through a warning (the poop waits
 * till he is free). The pace runs start with the meter past full too: no warning while his nerve is held.
 */
const EDGE_RADIUS: Spec[] = [
  // 1.95 - 1.25 is exactly the double 0.7 (both in [1, 2), where 0.7's bits fit): hypot gives PICKUP_RADIUS itself.
  ['stage', 'neighborhood', [], { skin: 'plain', at: { x: 2.5, y: 1.25 }, face: 'S' }],
  ['walk', { objective: "AT ARM'S LENGTH", pickups: [{ at: { x: 2.5, y: 1.95 }, kind: 'coin', label: 'JUST IN REACH' }] }],
];

const EDGE_CHARGE: Spec[] = [
  ['stage', 'study', [], { skin: 'plain', at: 'S', face: 'NW' }],
  ['walk', { objective: 'AT A WALK', goal: { reach: CORNER, label: 'THE DARK CORNER' }, pace: {} }],
];

/** A pace walk past the lawn's treats (the autopilot's: it leaves them be while his nerve is held). */
const PACE_LAWN: Spec[] = [
  ['stage', 'neighborhood', [], { skin: 'plain', at: { x: 3.5, y: 18.5 }, face: 'E' }],
  ['walk', { objective: 'UP TO THE GATE AT A WALK', goal: { reach: '6', label: 'THE IVY GATE' }, pace: { pressure: 0.01 } }],
];

const EDGE_SQUAT: Spec[] = [
  ['stage', 'neighborhood', [], { skin: 'plain', at: 'S', face: 'E' }],
  ['walk', { objective: 'BARK AND HOLD ON', goal: { reach: '9', label: 'THE GATE' } }],
];

const EDGE_FIRE: Spec[] = [
  ['stage', 'neighborhood', [], { skin: 'plain', at: { x: 3.5, y: 14.5 }, face: 'E' }],
  ['walk', {
    objective: 'STAND IN THE FIRE',
    goal: { reach: { x: 22.5, y: 14.5 }, label: 'THE FAR GATE' },
    fire: { from: { x: 3.5, y: 14.5 }, spread: 0.3, startAfter: 'after06' },
  }],
];

// ------------------------------------------------------------------ the drivers (the scripted runs' inputs)

/** The walk's private members the dump reads. */
interface WalkPriv {
  w: WalkState;
  pickups: Array<{ gx: number; gy: number; def: Pickup }>;
  fire: { has(k: number): boolean; keys(): IterableIterator<number> };
  arrow: { g: Gfx; caption: { visible: boolean; position: { x: number; y: number } } | null; captionText: string | null };
  cones: { g: Gfx };
  ring: { g: Gfx };
  scrambleAngle: number;
  mirage: Point | null;
}

type Instr = { action: string; data: { path: { shapePath: { shapePrimitives: Array<{ shape: { points?: number[] } }> } } } };
type Gfx = { context: { instructions: Instr[] } };

/** What a driver asks for this step. */
interface Drive {
  x: number;
  y: number;
  run: boolean;
  press: string[];
}

/** Steers toward targets along findPath's tiles (the autopilot's way, without its noise). */
class Nav {
  private readonly finder = new Autopilot();
  private path: number[] = [];
  private key = '';
  private age = 0;

  /** The stick toward `target` (screen space, magnitude `mag`), or null when within `arrive`. */
  steer(scene: StoryScene, target: Point, mag: number, arrive = 0.3, danger?: (i: number, j: number) => number): [number, number] | null {
    const p = scene.player;
    const map = scene.world!.map;
    if (Math.hypot(target.x - p.gx, target.y - p.gy) <= arrive) return null;
    const ti = Math.floor(target.x);
    const tj = Math.floor(target.y);
    const key = `${ti},${tj}`;
    if (key !== this.key || --this.age <= 0 || !this.path.length) {
      this.key = key;
      this.age = 20;
      this.path = this.finder.findPath(scene, Math.floor(p.gx), Math.floor(p.gy), ti, tj, danger);
    }
    let wp: Point = target;
    while (this.path.length) {
      const k = this.path[0]!;
      const i = k % map.width;
      const j = (k - i) / map.width;
      const c = { x: i + 0.5, y: j + 0.5 };
      if (Math.hypot(c.x - p.gx, c.y - p.gy) < 0.45 && this.path.length > 1) {
        this.path.shift();
        continue;
      }
      wp = this.path.length === 1 ? target : c;
      break;
    }
    return stick(wp.x - p.gx, wp.y - p.gy, mag);
  }
}

/** A grid direction as the screen stick (the autopilot's `stick`), of magnitude `mag`. */
function stick(dx: number, dy: number, mag: number): [number, number] {
  const sx = dx - dy;
  const sy = (dx + dy) / 2;
  const l = Math.hypot(sx, sy);
  if (l < 1e-6) return [0, 0];
  return [(sx / l) * mag, (sy / l) * mag];
}

const still = (press: string[] = []): Drive => ({ x: 0, y: 0, run: false, press });
const go = (v: [number, number] | null, run = false, press: string[] = []): Drive => (v ? { x: v[0], y: v[1], run, press } : still(press));

/** The walk runs (or runs on, resumed after a cut-in). */
function walking(scene: StoryScene): boolean {
  const cur = (scene as unknown as { runner: { current: (Step & { inner?: Step }) | null } }).runner.current;
  if (!cur) return false;
  const inner = cur.constructor.name === 'ResumeStep' ? cur.inner! : cur;
  return inner.constructor.name === 'WalkStep';
}

/** The nearest treat lying within `reach` that he can walk to straight (null: none). */
function treatNear(scene: StoryScene, reach: number): Point | null {
  const f = Forage.peek(scene) as unknown as { treats: Array<{ gx: number; gy: number }> } | null;
  if (!f) return null;
  const p = scene.player;
  let best: Point | null = null;
  let bd = reach;
  for (const t of f.treats) {
    const dd = Math.hypot(t.gx - p.gx, t.gy - p.gy);
    if (dd < bd && clearWay(scene.world!.map, { x: p.gx, y: p.gy }, { x: t.gx, y: t.gy })) {
      bd = dd;
      best = { x: t.gx, y: t.gy };
    }
  }
  return best;
}

type Driver = (k: number, scene: StoryScene, walk: WalkPriv, st: Record<string, unknown>) => Drive;

/** Presses at fixed steps. */
const pressesAt = (table: Record<number, string[]>, k: number): string[] => table[k] ?? [];

const DRIVERS: Record<string, () => Driver> = {
  // Standing still.
  hold: () => () => still(),
  // Standing still, barking every 16 steps until step 240 (a bark's clip is 18 steps: never free till then).
  barking: () => (k) => still(k <= 240 && k % 16 === 0 ? ['bark'] : []),
  // The stick pushed exactly CHARGE_MAG (screen right) while the walk runs.
  charge: () => (_k, scene) => (walking(scene) ? { x: STORY.PACE.CHARGE_MAG, y: 0, run: false, press: [] } : still()),
  // Still at first (the bucket slides down), a bark of the bucket's; then up to the lane, eating up to 5 treats on
  // the way (the digestion: a warning, the squat); presses of every kind on the way; a pause (the bucket again).
  bucket: () => {
    const nav = new Nav();
    const table: Record<number, string[]> = {
      30: ['action'], 150: ['pee'], 250: ['bark'], 300: ['switch'], 302: ['action'], 330: ['strike'], 340: ['guard'],
      350: ['switch'], 420: ['action'],
    };
    return (k, scene, _walk, st) => {
      const press = pressesAt(table, k);
      if (k < 120 || !walking(scene)) return still(press);
      if (k >= 520 && k < 600) return still(press);
      const p = scene.player;
      if (scene.state.belly.treats < 3 && p.gy > 12) {
        const t = treatNear(scene, 8);
        if (t) return go(nav.steer(scene, t, 1, 0.1), false, press);
      }
      if (num(st.leg) === 0 && p.gy > 12) return go(nav.steer(scene, { x: 3.5, y: 11.5 }, 1), false, press);
      st.leg = 1;
      return go(nav.steer(scene, scene.marker('6'), 1), false, press);
    };
  },
  // Things nearest first; after six, he waits about for the bully at the treats (level 2), goes for him and barks
  // him off; then the rest. Presses: the SWORD and the SHIELD he has not got yet, a switch, a bark with no bully.
  pickups: () => {
    const nav = new Nav();
    const table: Record<number, string[]> = { 100: ['strike'], 120: ['guard'], 140: ['switch'], 160: ['action'], 170: ['switch'] };
    return (k, scene, walk, st) => {
      const press = pressesAt(table, k);
      if (k < 20 || !walking(scene)) return still(press);
      const p = scene.player;
      const bully = scene.actors.get('forage-raider');
      const f = Forage.peek(scene)?.debugState() as { raider: { fled: boolean } | null } | null;
      if (bully && f?.raider && !f.raider.fled) {
        st.raided = 1;
        const dd = Math.hypot(bully.gx - p.gx, bully.gy - p.gy);
        if (dd < 2.2 && k - num(st.barkAt) > 20) {
          st.barkAt = k;
          press.push('bark');
        }
        return go(nav.steer(scene, { x: bully.gx, y: bully.gy }, 1, 1.5), false, press);
      }
      if (walk.w.collected >= 6 && !st.raided && k < 760) return still(press);
      let best: { gx: number; gy: number } | null = null;
      for (const e of walk.pickups) if (!best || Math.hypot(e.gx - p.gx, e.gy - p.gy) < Math.hypot(best.gx - p.gx, best.gy - p.gy)) best = e;
      if (!best) return still(press);
      return go(nav.steer(scene, { x: best.gx, y: best.gy }, 1, 0.1), false, press);
    };
  },
  // A charge into the wall behind him (the line breaks, he is put back); then on at a walk, a turn back, a stop, on
  // again, a stop once he is unshakeable (Supervillained 95: the drain eased), and on to the corner.
  pace: () => {
    const nav = new Nav();
    const goal = CORNER;
    return (k, scene, _walk, st) => {
      if (!walking(scene)) return still();
      const p = scene.player;
      const broken = (scene.metrics as { nerveBroken: number }).nerveBroken;
      if (broken === 0) return go(stick(13.4 - p.gx, 10.5 - p.gy, 1));
      if (st.from === undefined) st.from = k;
      const t = k - num(st.from);
      if (t < 30) return go(nav.steer(scene, goal, 0.8));
      if (t < 70) return go(stick(10.5 - p.gx, 10.5 - p.gy, 0.8));
      if (t < 120) return still();
      if (t < 150) return go(nav.steer(scene, goal, 0.8));
      if (t < 190) return still();
      return go(nav.steer(scene, goal, 0.8, 0.1));
    };
  },
  // Straight up the path into the guard's sight (caught: put back); then round by the west, past the checkpoint,
  // into the pug (caught: put back to the checkpoint); then round the pug to the tree. Presses: HIDE (the scene's
  // own), a bark (not the scene's: its action is not a BARK), the PEE key (the scene's own).
  guard: () => {
    const nav = new Nav();
    const table: Record<number, string[]> = { 40: ['action'], 80: ['bark'], 120: ['pee'] };
    return (k, scene, _walk, st) => {
      const press = pressesAt(table, k);
      if (!walking(scene)) {
        st.leg = 0;
        return still(press);
      }
      const caught = (scene.metrics as { caught: number }).caught;
      if (caught === 0) return go(nav.steer(scene, { x: 12.5, y: 17.5 }, 1, 0.05), false, press);
      const legs = caught === 1 ? [{ x: 2.5, y: 22.5 }, { x: 4.5, y: 16.5 }, { x: 3.5, y: 13.6 }] : [{ x: 5.5, y: 15.5 }, { x: 5.5, y: 13.5 }, scene.marker('2')];
      let leg = num(st.leg);
      while (leg < legs.length - 1 && Math.hypot(legs[leg]!.x - scene.player.gx, legs[leg]!.y - scene.player.gy) < 0.4) leg++;
      st.leg = leg;
      return go(nav.steer(scene, legs[leg]!, 1, 0.05), false, press);
    };
  },
  // Round by the east side to the gate, at a walk, running from step 150 (the lake keeps moving ahead of him).
  thirst: () => {
    const nav = new Nav();
    return (k, scene, _walk, st) => {
      if (!walking(scene)) return still();
      const legs = [scene.marker('0'), scene.marker('8'), scene.marker('7'), scene.marker('E')];
      let leg = num(st.leg);
      while (leg < legs.length - 1 && Math.hypot(legs[leg]!.x - scene.player.gx, legs[leg]!.y - scene.player.gy) < 0.5) leg++;
      st.leg = leg;
      return go(nav.steer(scene, legs[leg]!, k >= 150 ? 1 : 0.7), k >= 150);
    };
  },
  // Toward the gate, the stick turned back against the scramble once he has noticed it (30 steps after a change).
  scramble: () => {
    const nav = new Nav();
    const table: Record<number, string[]> = { 50: ['pee'], 200: ['action'] };
    return (k, scene, walk, st) => {
      const press = pressesAt(table, k);
      if (!walking(scene)) return still(press);
      const a = walk.scrambleAngle;
      if (a !== st.angle) {
        st.angle = a;
        st.since = k;
      }
      const known = k - num(st.since) >= 30 ? a : 0;
      const v = nav.steer(scene, scene.marker('8'), 1);
      if (!v) return still(press);
      const c = Math.cos(-known);
      const s = Math.sin(-known);
      return { x: v[0] * c - v[1] * s, y: v[0] * s + v[1] * c, run: false, press };
    };
  },
  // Into the fire once it has spread (HOT!: knocked back), then running to the far gate round the burning tiles.
  fire: () => {
    const nav = new Nav();
    return (_k, scene, walk, st) => {
      if (!walking(scene)) return still();
      const map = scene.world!.map;
      const p = scene.player;
      if (p.state === 'hurt') st.burnt = 1;
      const keys = [...walk.fire.keys()];
      if (!st.burnt && keys.length >= 8) {
        let best: Point | null = null;
        for (const key of keys) {
          const i = key % map.width;
          const c = { x: i + 0.5, y: (key - i) / map.width + 0.5 };
          if (!best || Math.hypot(c.x - p.gx, c.y - p.gy) < Math.hypot(best.x - p.gx, best.y - p.gy)) best = c;
        }
        return go(nav.steer(scene, best!, 0.7, 0.05));
      }
      if (!st.burnt) return go(nav.steer(scene, { x: 8.5, y: 14.5 }, 0.7, 0.2));
      const danger = (i: number, j: number): number => (walk.fire.has(map.index(i, j)) ? Infinity : 0);
      return go(nav.steer(scene, { x: 22.5, y: 14.5 }, 1, 0.3, danger), true);
    };
  },
};

// ------------------------------------------------------------------ runs

interface Run {
  name: string;
  level: number;
  seed: number;
  /** The bullies at the treats (the test chapter's raiders). */
  raiders: Array<{ who: Who; speaker: string; lines: string[] }>;
  /** belly.digestion at the start (null: the new campaign's). */
  belly: number | null;
  pilot: { choice: 'first' | 'last' | 'random'; skill: number; seed: number } | null;
  /** The scripted run's driver (null with a pilot). */
  drive: string | null;
  steps: number;
  script: Spec[];
}

const NEAR_FULL = DIGESTION.MAX - 2;
/** A meter past full: a warning carried over, started again by the walk once he can squat (not in a pace walk). */
const OVER_FULL = DIGESTION.MAX + 1;
const PILOT = { choice: 'first' as const, skill: 0.7, seed: 1 };

const RUNS: Run[] = [
  { name: 'bucket', level: 1, seed: 301, raiders: [], belly: NEAR_FULL, pilot: null, drive: 'bucket', steps: 720, script: BUCKET },
  {
    name: 'pickups', level: 2, seed: 302, belly: null, pilot: null, drive: 'pickups', steps: 1200, script: PICKUPS,
    raiders: [{ who: 'jack', speaker: 'jack', lines: ['THESE ARE MINE, SIGNOR!', 'TOO SLOW, LITTLE KNIGHT!'] }],
  },
  { name: 'pace', level: 1, seed: 303, raiders: [], belly: OVER_FULL, pilot: null, drive: 'pace', steps: 760, script: PACE },
  { name: 'guard', level: 1, seed: 304, raiders: [], belly: null, pilot: null, drive: 'guard', steps: 700, script: GUARD },
  { name: 'thirst', level: 1, seed: 305, raiders: [], belly: null, pilot: null, drive: 'thirst', steps: 320, script: THIRST },
  { name: 'scramble', level: 1, seed: 306, raiders: [], belly: null, pilot: null, drive: 'scramble', steps: 420, script: SCRAMBLE },
  { name: 'fire', level: 1, seed: 307, raiders: [], belly: null, pilot: null, drive: 'fire', steps: 560, script: FIRE },
  { name: 'pilot_bucket', level: 1, seed: 308, raiders: [], belly: NEAR_FULL, pilot: PILOT, drive: null, steps: 560, script: BUCKET },
  { name: 'pilot_pace', level: 1, seed: 309, raiders: [], belly: OVER_FULL, pilot: PILOT, drive: null, steps: 320, script: PACE },
  { name: 'pilot_pace_lawn', level: 1, seed: 314, raiders: [], belly: null, pilot: PILOT, drive: null, steps: 300, script: PACE_LAWN },
  { name: 'edge_radius', level: 1, seed: 310, raiders: [], belly: null, pilot: null, drive: 'hold', steps: 60, script: EDGE_RADIUS },
  { name: 'edge_charge', level: 1, seed: 311, raiders: [], belly: null, pilot: null, drive: 'charge', steps: 240, script: EDGE_CHARGE },
  { name: 'edge_fire', level: 1, seed: 312, raiders: [], belly: OVER_FULL, pilot: null, drive: 'hold', steps: 300, script: EDGE_FIRE },
  { name: 'edge_squat', level: 1, seed: 313, raiders: [], belly: OVER_FULL, pilot: null, drive: 'barking', steps: 330, script: EDGE_SQUAT },
];

/** A PixelText's words (its spans' text joined). */
function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

/** The instructions with a shape (as walk_markers.dump.ts's gfxOf keeps them). */
function shaped(g: Gfx): Instr[] {
  return g.context.instructions.filter((ins) => ins.data.path.shapePath.shapePrimitives.length > 0);
}

/** The discrete record's channels, in order. */
const CHANNELS = ['draws', 'kind', 'walk', 'data', 'notices', 'sounds', 'calls', 'card', 'hud', 'fire', 'arrow', 'marks', 'forage', 'metrics', 'player', 'actors'];

/** The continuous fields a run records each step (before the actors', the mirage's and the arrows'): by its walk. */
function fieldsOf(script: Spec[]): string[] {
  const def = script.find((x) => x[0] === 'walk')![1] as Record<string, unknown>;
  const out = ['gx', 'gy', 'time'];
  if (def.pace) out.push('nerve');
  if (def.thirst) out.push('thirst', 'speedMul');
  if (script.some((x) => x[0] === 'visor')) out.push('visor');
  return out;
}

interface ScenePrivate {
  runner: { current: Step | null; finished: boolean };
  notices: { items: readonly { words: string }[] };
}

function run(c: Run): Fixture[] {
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

function runCounted(c: Run, game: Game, errors: string[]): Fixture[] {
  return counted(c.seed, (draws) => {
    const sounds: string[] = [];
    const audio = game.audio;
    const playWas = audio.play;
    audio.play = ((name: string, opts?: unknown) => {
      sounds.push(name);
      return (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
    }) as typeof audio.play;
    const state = newCampaign();
    if (c.belly !== null) state.belly.digestion = c.belly;
    const fired: string[] = [];
    const walks: Step[] = [];
    const sub: SubLevelDef = { id: 'T.1', title: 'Test scene', happens: 'A TEST.', source: 'ADAPTATION', script: () => c.script.map((s) => build(s, walks)) };
    const chapter = {
      number: c.level, title: 'Test level', intro: 'A TEST.', cast: 'NOBODY', theme: 'study', music: 'medieval', subLevels: [sub],
      professor: { text: 'A TEST.' }, raiders: c.raiders,
    } as unknown as ChapterDef;
    const hooks: StoryHooks = { onFinished: () => fired.push('finished'), onMenu: () => fired.push('menu') };
    const scene = new StoryScene(game, state, chapter, sub, hooks);
    scene.resize(W, H);
    // The scene's says, notices, says over a head and close-ups, as they are made (with their colours).
    const calls: unknown[] = [];
    const sayWas = scene.say.bind(scene);
    scene.say = (text: string, at: Point, color: string = C.white) => {
      calls.push(['say', text, color]);
      sayWas(text, at, color);
    };
    const noticeWas = scene.notice.bind(scene);
    scene.notice = (text: string, color: string = C.yellow, delay = 0) => {
      calls.push(['notice', text, color, d(delay)]);
      noticeWas(text, color, delay);
    };
    const sayOverWas = scene.sayOver.bind(scene);
    scene.sayOver = (a: Actor, text: string, color: string = C.white) => {
      calls.push(['sayOver', text, color]);
      sayOverWas(a, text, color);
    };
    const showWas = scene.showcase.show.bind(scene.showcase);
    scene.showcase.show = ((key: SpriteKey, caption: string, opts?: unknown) => {
      calls.push(['showcase', key, caption]);
      (showWas as (k: SpriteKey, c: string, o?: unknown) => void)(key, caption, opts);
    }) as typeof scene.showcase.show;
    const pilot = c.pilot ? new Autopilot({ choice: c.pilot.choice, skill: c.pilot.skill, ending: 'knight', seed: c.pilot.seed }) : null;
    game.input.clearPending();
    game.input.override = null;
    scene.pilot = pilot;
    const priv = scene as unknown as ScenePrivate;
    // The discrete record, one channel per field, each written only when it changes: [step, value].
    const channels: Record<string, unknown[]> = Object.fromEntries(CHANNELS.map((n) => [n, []]));
    const last: Record<string, string> = {};
    const counts: unknown[] = [];
    const cont: number[] = [];
    const moves: number[] = [];
    const runs: unknown[] = [];
    const presses: unknown[] = [];
    let lastCount = -1;
    let lastRun: boolean | null = null;
    const fields = fieldsOf(c.script);
    const record = (k: number): void => {
      const cur = priv.runner.current;
      const wk = walks[0] as unknown as WalkPriv;
      const w = wk.w;
      const world = scene.world;
      const pl = world ? world.player : null;
      const actors = [...scene.actors.entries()];
      const f = Forage.peek(scene);
      const mode = (scene.hud as unknown as { mode: { label: string; color: number } | null }).mode;
      const keys = [...wk.fire.keys()];
      const arrow = wk.arrow;
      // The walk's drawings, while it runs (it destroys them when it stops).
      const drawn = walking(scene);
      const fills = drawn ? shaped(arrow.g).filter((ins) => ins.action === 'fill').map((ins) => ins.data.path.shapePath.shapePrimitives[0]!.shape.points!) : [];
      const m = scene.metrics;
      const row: Record<string, unknown> = {
        draws: draws(),
        kind: cur ? cur.constructor.name : null,
        walk: [w.collected, w.complete, wk.pickups.length],
        data: enc(w.data),
        notices: priv.notices.items.map((n) => n.words),
        sounds: sounds.splice(0),
        calls: calls.splice(0),
        card: [(scene.cards as unknown as { root: { visible: boolean } }).root.visible,
          enc((scene.cards as unknown as { shown: Record<string, unknown> | null }).shown)],
        hud: [textOf((scene.hud as unknown as { objective: unknown }).objective), mode ? [mode.label, mode.color] : null],
        fire: [keys.length, keys.reduce((a, b) => a + b, 0)],
        arrow: drawn ? [arrow.captionText, arrow.caption ? arrow.caption.visible : null,
          arrow.caption && arrow.caption.visible ? [d(arrow.caption.position.x), d(arrow.caption.position.y)] : null,
          shaped(arrow.g).length, fills.length] : null,
        marks: drawn ? [shaped(wk.cones.g).length, shaped(wk.ring.g).length] : null,
        forage: f ? enc(f.debugState()) : null,
        metrics: [m.restarts, m.caught, m.nerveBroken],
        player: pl ? [pl.state, pl.noRun, scene.actionMode] : null,
        actors: actors.map(([n, a]) => [n, a.behavior.kind]),
      };
      for (const n of CHANNELS) {
        const text = JSON.stringify(row[n]);
        if (text === last[n]) continue;
        last[n] = text;
        channels[n]!.push([k, row[n]]);
      }
      const by: Record<string, number> = {
        gx: pl ? pl.gx : 0, gy: pl ? pl.gy : 0, time: w.time, nerve: w.nerve, thirst: w.thirst, speedMul: pl ? pl.speedMul : 0, visor: scene.visor,
      };
      const cam = world ? [world.camera.x, world.camera.y, world.camera.shakeX] : [];
      const values = [...fields.map((n) => by[n]!), ...cam, ...actors.flatMap(([, a]) => [a.gx, a.gy, a.alert]),
        ...(wk.mirage ? [wk.mirage.x, wk.mirage.y] : []), ...fills.map((q) => q.reduce((a, b) => a + b, 0))];
      if (values.length !== lastCount) {
        counts.push([k, values.length]);
        lastCount = values.length;
      }
      cont.push(...values);
    };
    scene.enter();
    if (walks.length !== 1) throw new Error(`walk_step dump: ${c.name}: ${walks.length} walks`);
    record(0);
    const driver = c.drive ? DRIVERS[c.drive]!() : null;
    const st: Record<string, unknown> = {};
    for (let k = 1; k <= c.steps; k++) {
      if (driver) {
        const dv = driver(k, scene, walks[0] as unknown as WalkPriv, st);
        game.input.override = { x: dv.x, y: dv.y, run: dv.run };
        moves.push(dv.x, dv.y);
        if (dv.run !== lastRun) {
          runs.push([k, dv.run]);
          lastRun = dv.run;
        }
        for (const a of dv.press) {
          presses.push([k, a]);
          game.input.trigger(a as 'action');
        }
      }
      game.input.update(DT);
      scene.update(DT);
      scene.render(1, DT);
      record(k);
    }
    const out = {
      level: c.level,
      seed: c.seed,
      raiders: c.raiders,
      belly: c.belly === null ? null : d(c.belly),
      pilot: c.pilot ? enc(c.pilot) : null,
      bank: environmentArtBank(),
      steps: c.steps,
      script: enc(c.script),
      runs,
      presses,
      fields,
      channels,
      counts,
      fired,
      errors: [...errors],
    };
    scene.exit();
    audio.play = playWas;
    game.input.clearPending();
    game.input.override = null;
    if (errors.length) throw new Error(`walk_step dump: ${c.name}: the TS logged ${errors.join(' | ')}`);
    const layout = { moves: moves.length, values: cont.length };
    return [fixture(AREA, `run_${c.name}`, SRC, out), binary(AREA, `run_${c.name}_cont`, SRC, layout, [...moves, ...cont])];
  });
}

export async function dump(): Promise<Fixture[]> {
  const keys = ['zampano', 'watson', 'jack', 'jackKnight', 'professor', 'confusione'] as CharacterKey[];
  await ensureCharacters(keys);
  return RUNS.flatMap(run);
}
