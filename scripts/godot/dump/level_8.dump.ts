/**
 * Level 8's closures (godot/src/content/campaign/chapters/ch8.gd; godot/tests/unit/test_ch8_hooks.gd), computed in the
 * harness's Chromium with src/content/campaign/chapters/ch8.ts on the booted game, as level_7.dump.ts does for level 7
 * (its ops, its records, its change compression), on paths the autopilot's trace may not take:
 * 8.1's set-up and the scraps' errand (the stage, the strays placed, the scraps laid, the strays gone after); the
 * shattered walk's onUpdate (the knock at marker 2 when his gy is past 18 and at marker 4 at 18 exactly, every 1.3 s,
 * exactly at 0 and not just before; the smell's burst every 0.5 s at marker 5; JERUSALEM said every 1.6 s (exactly at
 * 0, not just before); moved when he comes under 2.2 (exactly 2.2: not), to 5.5 when his gx is 8 exactly, to 10.5 under
 * it, its y `max(4.5, gy - 4)` on both sides; moved and said in one hook: moved first, said where it went).
 * 8.2's set-up (the bed, the ball, the radiator with its note for a band without the radiator and none with it); the
 * study's pickups with no marvel seen, two (one of them a study one) and all four (labels and texts, two of them picked
 * up); the radiator's band spot (no hint 2.81 away, the hint exactly 2.8 away and once; SCENE out of reach 2.8 and 1.61
 * away; LOOK beside it: not a playing; SCENE exactly 1.6 away: played (the sniff for 0.5 s, the knock's three sounds,
 * TONK-TONK. TONK., the music hushed, the drummer found, the close-up); a bark: played again, found no more); the
 * radiator's own knock and the band walk to the rug when it was not played (the hint, LOOK at nothing, a bark exactly
 * 1.6 below it, the rug), and nothing when played;
 * the branches (the oath enforced with the lamp kept, silent with the lamp declared, undecided with neither); the
 * drawing's options locked and unlocked for every marvel set (none, a ship, a city marvel, the pedestal, all), one
 * chosen; the grace tier's card for high (exactly 70: the burst), mid (exactly 40) and low (39.99); the cat's goto.
 * 8.3's set-up, the friends falling in, the flinch (moving at 0.25 exactly: no flinch, held past 0.6 s; stepping back
 * at vx -0.3 exactly: none, held past 0.6 s; moving along gy at vy -0.31: none, held past 0.6 s; vx under -0.3: a
 * flinch; flinchT 0.6 exactly: no wait, over it: the wait, the notice; still flinching: nothing more; walking on:
 * following again; stopping: the wait again), the friends' notice at gx 7.5 exactly (not) and past it (once);
 * Bagnaskiz's goto; the DRINK walk's pilot (far, exactly 1.4 from the bowl: no act, under it: act) and its action
 * (past 1.6: nothing; exactly 1.6: he drinks for 0.8 s, the bowl pushed back, the walk done); the fx.
 * 8.4's set-up, the carried ball, the errand's stage and foes (the treats laid), the ball dropped after; the gate's
 * set-up, the walk up to her; the PUSH walk's pilot (exactly 1.2 from the ball: no act; under it: act) and its action
 * (past 1.4: the pose; exactly 1.4: the push for 0.5 s, the ball through the bars), the ball rolled on; the branches
 * (vanguard, santinaBall ranOff, bulliesRouted: the two bullies' goto at WANDER_SPEED and their flight at FLEE_SPEED;
 * none; and values they do not take: false, another ball), the dog and his bark (0.4 s), the last fx and the
 * remembered line. Each action's time is bracketed by two records.
 *
 * Each case (`cases`, the fixture `hooks`): one sub-level's script built once (`sub.script()`: its closures share the
 * script's `let`s), the steps at `picks` (checked: a walk by its objective, any other step by its kind) run in a
 * StoryScene over the page's game (a fresh campaign given the case's `before` ops first, the scene laid out W x H and
 * entered by hand, never pushed) whose sub-level is the real one with that script; then the ops applied in turn, each
 * followed by a record. Every case draws from the harness's stream seeded with 1 and counted. An op the case writes as
 * a function of the scene is written to the fixture as the op it gave.
 * `before` (applied to the fresh campaign before the scene is made): ["flag", key, value], ["meter", key, v],
 * ["marvels", ...names] (the Wonders Book's marvels, replaced), ["radiator", b] (the band's radiator struck).
 * The ops of level_7.dump.ts used here (["update", n], ["at", x, y], ["mark", m, dx, dy], ["actor", name, x, y],
 * ["action"], ["hook", dt], ["pilot"] (the hint with no Autopilot), ["complete"], ["perform", mode], ["skip"],
 * ["flag", key, value], ["force", k], ["pickup", k]) and ["vel", vx, vy] Zampano's velocity (levels_5_6.dump.ts's).
 * A record after each op: level_7.dump.ts's (draws, popups, notices, actors, things, props, says, sounds, gear, visor,
 * duck, hud, player, step, walk, pickups, debug, flags, carried, showcase; `hint` after a pilot, `performed` after a
 * perform) with: each prop (put on the stage by a script or a walk) as [kind, variant, gx, gy, tint]; a choice step
 * as ["AskStep", prompt, options, views] (each option [label, locked or null, effects or null, cost or null], each view
 * shown [label, locked or null]); `bursts` the particle bursts asked for since the last record ([x, y, options]);
 * `book` the campaign's Wonders Book (marvels, items, values, remembered, shards); `stage` the stage's map key (or
 * null). To keep the area small a record writes a key's value only where it changed since the case's previous record
 * (level_7.dump.ts's `changes`).
 */
import { CH8 } from '../../../src/content/campaign/chapters/ch8';
import type { SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { textures } from '../../../src/core/assets';
import { ensureCharacters } from '../../../src/core/assets/build';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { CHARACTERS, SPRITES, spriteName } from '../../../src/core/assets/manifest';
import type { Actor } from '../../../src/entities/actor';
import { HeadGear } from '../../../src/entities/headGear';
import { PropEntity } from '../../../src/entities/prop';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene } from '../../../src/story/engine/storyScene';
import { BandThing } from '../../../src/story/bandThing';
import type { Autopilot } from '../../../src/story/pilot/autopilot';
import { carrying } from '../../../src/story/steps/carry';
import type { WalkState } from '../../../src/story/walk/walkStep';
import { newCampaign } from '../../../src/systems/campaign/rules';
import type { CampaignState } from '../../../src/systems/campaign/model';
import { C } from '../../../src/ui/widgets/retro';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'level_8';
const SRC = 'src/content/campaign/chapters/ch8.ts';
const DT = 1 / 60;
const W = 216;
const H = 400;
const SEED = 1;

type Op = [string, ...(number | string | boolean | null)[]];
/** An op as a case writes it: the op, or a function of the scene giving it (written as the op it gave). */
type OpDef = Op | ((s: StoryScene) => Op);

/** A pick: the script's step k, a walk with this objective or a step of this kind ('Object': call, stage...). */
interface Pick {
  k: number;
  walk?: string;
  kind?: string;
}

interface Case {
  name: string;
  sub: string;
  /** Ops applied to the fresh campaign before the scene is made (flag, meter, marvels, radiator). */
  before?: Op[];
  picks: Pick[];
  ops: OpDef[];
}

interface Sv {
  game: Game;
}

interface WalkLike {
  def: {
    objective: string;
    goal?: { reach: string | { x: number; y: number } };
    onAction?: (ctx: StoryScene, w: WalkState) => void;
    onUpdate?: (ctx: StoryScene, w: WalkState, dt: number) => void;
    onPerform?: (ctx: StoryScene, w: WalkState, mode: string) => boolean;
    pilot?: (ctx: StoryScene, w: WalkState, p: Autopilot | null) => { target: { x: number; y: number }; act?: boolean; hold?: boolean; run?: boolean } | null;
  };
  w: WalkState;
  pickups: { def: { label?: string; text?: string }; gx: number; gy: number }[];
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

// ------------------------------------------------------------------ the walks' objectives (the picks' checks)

const SHATTERED = 'FOLLOW THE KNOCKING AND THE SMELL OF YOUR BED';
const BOWL = 'WALK TO THE BOWL BY THE DIRECT PATH. KEEP PACE';
const DRINK = 'DRINK. THEN LEAVE THE BOWL WHERE THE NEXT DOG CAN REACH IT';
const PUSH = 'PUSH THE BALL THROUGH THE BARS';

// ------------------------------------------------------------------ 8.1

/**
 * 8.1, the shattered walk's onUpdate hook by hook. Its three clocks (the knock's 1.3 s, the smell's 0.5 s, Jerusalem's
 * 1.6 s) start at 0 and share every hook's dt: they are followed here as the closures count them (`x -= dt; if x <= 0,
 * x = period`), so a hook can take one of them to exactly 0.
 */
function shatteredOps(): OpDef[] {
  const T = { k: 0, s: 0, j: 0 };
  const P = { k: 1.3, s: 0.5, j: 1.6 };
  const ops: OpDef[] = [];
  const hook = (dt: number) => {
    ops.push(['hook', dt]);
    for (const n of ['k', 's', 'j'] as const) {
      T[n] -= dt;
      if (T[n] <= 0) T[n] = P[n];
    }
  };
  /** The dt that leaves clock n just above 0 (`left` s), checked. */
  const short = (n: 'k' | 's' | 'j', left: number) => {
    const dt = T[n] - left;
    if (!(dt > 0) || !(T[n] - dt > 0)) throw new Error(`level_8: clock ${n} at ${T[n]}`);
    return dt;
  };
  // The walk starts (its clocks untouched: only the hooks below run them).
  ops.push(['update', 1]);
  // All three at once: KNOCK. at marker 4 (gy 18 exactly is not past 18), the smell's burst, JERUSALEM said.
  ops.push(['at', 7.5, 18]);
  hook(DT);
  // Nothing; then the smell exactly 0.5 s after the last: a burst.
  hook(0.25);
  hook(T.s);
  // Past 18: the knock just before its 1.3 s (nothing), then exactly at it: KNOCK. at marker 2.
  ops.push(['at', 7.5, 18.01]);
  hook(short('k', 0.01));
  hook(T.k);
  // Jerusalem's 1.6 s: just before (nothing), exactly (said where it stands).
  hook(short('j', 0.001));
  hook(T.j);
  // Jerusalem (7.5, 24.5): exactly 2.2 from him (stays); his gx 8 exactly, 0.5 from it: moves to (5.5, 20.5).
  ops.push(['at', 5.3, 24.5]);
  hook(DT);
  ops.push(['at', 8, 24.5]);
  hook(DT);
  // (5.5, 20.5): exactly 2.2 (stays); 2.19 with his gx under 8: (10.5, 16.5).
  ops.push(['at', 7.7, 20.5]);
  hook(DT);
  ops.push(['at', 7.69, 20.5]);
  hook(DT);
  // His gx past 8, gy - 4 over 4.5: (5.5, 10.4); then under 8 with gy - 4 under 4.5: (10.5, 4.5); said there.
  ops.push(['at', 10.5, 14.4]);
  hook(DT);
  ops.push(['at', 5.5, 8.3]);
  hook(DT);
  hook(T.j);
  // 2.1 from (10.5, 4.5) in the hook that takes its 1.6 s to exactly 0: it moves first (to (5.5, 4.5)), then is said
  // where it went.
  ops.push(['at', 10.5, 6.6]);
  hook(T.j);
  ops.push(['complete'], ['update', 1]);
  return ops;
}

// ------------------------------------------------------------------ 8.2

/** 8.2: the set-up, the LOOK walk's call, the radiator's own knock. */
const STUDY_PICKS: Pick[] = [{ k: 0, kind: 'Object' }, { k: 3, kind: 'Object' }, { k: 4, kind: 'Object' }];

/** 8.2's branches (the oath, the lamp kept, declared) after the set-up. */
function tellCase(name: string, before: Op[]): Case {
  return {
    name,
    sub: '8.2',
    before,
    picks: [{ k: 0, kind: 'Object' }, { k: 7, kind: 'Object' }, { k: 8, kind: 'Object' }, { k: 9, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['skip'], ['update', 1], ['skip'], ['update', 1], ['skip'], ['update', 1], ['skip'], ['update', 1], ['skip'], ['update', 1]],
  };
}

/** 8.2's drawing for a set of marvels seen: the choices shown, option `k` chosen. */
function drawingCase(name: string, marvels: string[], k: number): Case {
  return {
    name,
    sub: '8.2',
    before: [['marvels', ...marvels]],
    picks: [{ k: 0, kind: 'Object' }, { k: 10, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['update', 90], ['force', k], ['update', 1], ['update', 1]],
  };
}

/** 8.2's telling for a grace meter: the tier's card (and burst), then the cat's goto. */
function graceCase(name: string, grace: number): Case {
  return {
    name,
    sub: '8.2',
    before: [['meter', 'grace', grace]],
    picks: [{ k: 0, kind: 'Object' }, { k: 12, kind: 'Object' }, { k: 13, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['skip'], ['update', 30]],
  };
}

// ------------------------------------------------------------------ 8.4

/** 8.4: the gate's set-up, the walk up to her, the branches, the dog, the fx, the remembered line. */
const TOLD_PICKS: Pick[] = [{ k: 9, kind: 'Object' }, { k: 15, kind: 'Object' }, { k: 25, kind: 'Object' }, { k: 26, kind: 'Object' },
  { k: 28, kind: 'Object' }, { k: 30, kind: 'Object' }, { k: 32, kind: 'Object' }];

/** Exactly 1.2 from the ball at (21.4, 4.2) (found by a search: no point on its axes is). */
const BALL_12: [number, number] = [21.395101030720564, 5.39999];

const CASES: Case[] = [
  {
    // The dark: the strays placed, the scraps laid in their places, the walk; ended: the strays gone.
    name: '8.1-scraps',
    sub: '8.1',
    picks: [{ k: 0, kind: 'Object' }, { k: 5, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['update', 1], ['complete'], ['update', 1], ['update', 1]],
  },
  { name: '8.1-shattered', sub: '8.1', picks: [{ k: 7, kind: 'Object' }, { k: 10, walk: SHATTERED }], ops: shatteredOps() },
  {
    // No marvel seen, the radiator not knocked: its note; the hint 2.81 away (none), exactly 2.8 (once); SCENE 2.8 and
    // 1.61 away (out of reach), LOOK at 1.6 (not a playing), SCENE at exactly 1.6 (played: found); BARK (again); LOOK at
    // nothing; the chair leg picked up (its card cuts in); the walk done; played: no knock by itself.
    name: '8.2-look-none',
    sub: '8.2',
    picks: STUDY_PICKS,
    ops: [
      ['update', 1], ['update', 1],
      ['at', 4.31, 5.5], ['hook', DT], ['at', 4.3, 5.5], ['hook', DT], ['hook', DT],
      ['perform', 'scene'], ['at', 3.11, 5.5], ['perform', 'scene'],
      ['at', 3.1, 5.5], ['perform', 'look'], ['perform', 'scene'], ['hook', DT],
      ['update', 25], ['update', 10], ['update', 25], ['perform', 'bark'], ['update', 60],
      ['action'], ['pickup', 0], ['update', 1], ['skip'], ['update', 1],
      ['complete'], ['update', 1], ['update', 1],
    ],
  },
  {
    // All four marvels seen, the radiator knocked in the save: no note, no hint; the marvels' labels and texts; two picked
    // up; the walk done: no knock by itself.
    name: '8.2-look-all',
    sub: '8.2',
    before: [['marvels', 'THE CARVED COLUMN', 'THE GOLDEN DOMES', 'THE HIPPODROME', 'A LAMP IN A COURTYARD'], ['radiator', true]],
    picks: STUDY_PICKS,
    ops: [
      ['update', 1], ['update', 1],
      ['at', 4.3, 5.5], ['hook', DT],
      ['pickup', 1], ['update', 1], ['update', 30], ['skip'], ['update', 1], ['pickup', 2], ['update', 1], ['skip'], ['update', 1],
      ['complete'], ['update', 1], ['update', 1],
    ],
  },
  {
    // Two marvels seen, one of them the lampshade's: that one named, the others plain.
    name: '8.2-look-some',
    sub: '8.2',
    before: [['marvels', 'THE GREAT SHIPS', 'THE GOLDEN DOMES']],
    picks: STUDY_PICKS,
    ops: [['update', 1], ['update', 1]],
  },
  {
    // The LOOK walk ended without a knock: the radiator knocks by itself, the walk to the rug; the hint; LOOK at
    // nothing; a bark exactly 1.6 below it: played; the rug.
    name: '8.2-knocks',
    sub: '8.2',
    picks: STUDY_PICKS,
    ops: [
      ['update', 1], ['update', 1], ['complete'], ['update', 1], ['update', 1], ['update', 1],
      ['at', 4.3, 5.5], ['hook', DT], ['action'],
      ['at', 1.5, 3.9], ['perform', 'bark'], ['update', 25], ['update', 35],
      ['mark', '1', 0, 0], ['update', 1], ['update', 1],
    ],
  },
  tellCase('8.2-enforced-kept', [['flag', 'oath', 'enforced'], ['flag', 'lamp', 'kept']]),
  tellCase('8.2-silent-declared', [['flag', 'oath', 'silent'], ['flag', 'lamp', 'declared']]),
  tellCase('8.2-undecided', [['flag', 'oath', 'undecided']]),
  drawingCase('8.2-drawing-none', [], 3),
  drawingCase('8.2-drawing-ship', ['THE FLEET LEAVING VENICE'], 0),
  drawingCase('8.2-drawing-city', ['THE HIPPODROME'], 1),
  drawingCase('8.2-drawing-pedestal', ['AN EMPTY PEDESTAL'], 2),
  drawingCase('8.2-drawing-all', ['AN EMPTY PEDESTAL', 'THE GREAT WALLS', 'THE GREAT SHIPS'], 0),
  graceCase('8.2-grace-high', 70),
  graceCase('8.2-grace-mid', 40),
  graceCase('8.2-grace-low', 39.99),
  {
    // The friends fall in; the flinch: moving at 0.25 (none, held past 0.6 s), back at vx -0.3 (none, held past 0.6 s),
    // along gy at vy -0.31 (none: his speed is vx and vy's, held past 0.6 s), back under vx -0.3 for exactly 0.6 s (no
    // wait yet), a step more (they wait, the notice); still flinching (nothing); walking on (following again); stopped
    // (the wait again); the notice at gx 7.5 exactly (not), past it (once).
    name: '8.3-flinch',
    sub: '8.3',
    picks: [{ k: 0, kind: 'Object' }, { k: 5, kind: 'Object' }, { k: 7, walk: BOWL }],
    ops: [
      ['update', 1], ['update', 1],
      ['vel', 1, 0], ['hook', DT],
      ['vel', 0.25, 0], ['hook', 0.6], ['hook', DT],
      ['vel', -0.3, 0], ['hook', 0.6], ['hook', DT],
      ['vel', 0, -0.31], ['hook', 0.6], ['hook', DT],
      ['vel', -0.31, 0], ['hook', 0.6], ['hook', DT],
      ['vel', 0.2, 0], ['hook', DT],
      ['vel', 1, 0], ['hook', DT], ['update', 20],
      ['vel', 0, 0], ['hook', 0.6], ['hook', DT],
      ['vel', 1, 0], ['at', 7.5, 3.5], ['hook', DT], ['at', 7.51, 3.5], ['hook', DT], ['hook', DT],
      ['complete'], ['update', 1],
    ],
  },
  {
    // Bagnaskiz steps aside; the DRINK walk: the pilot far, exactly 1.4 (no act), 1.39 (act); the action past 1.6
    // (nothing), exactly 1.6 (he drinks for 0.8 s, the bowl back on the lane, done); the fx.
    name: '8.3-drink',
    sub: '8.3',
    picks: [{ k: 0, kind: 'Object' }, { k: 8, kind: 'Object' }, { k: 12, walk: DRINK }, { k: 13, kind: 'Object' }],
    ops: [
      ['update', 1], ['update', 30],
      ['pilot'], ['at', 14.6, 3.8], ['pilot'], ['at', 14.6, 3.79], ['pilot'],
      ['at', 14.6, 4.01], ['action'], ['at', 14.6, 4], ['action'],
      ['update', 1], ['update', 1], ['update', 42], ['update', 8],
    ],
  },
  {
    // The long way round: the ball carried, the strays and cats placed, the treats laid; ended: the foes gone, the ball
    // set down.
    name: '8.4-way',
    sub: '8.4',
    picks: [{ k: 0, kind: 'Object' }, { k: 1, kind: 'Object' }, { k: 6, kind: 'Object' }, { k: 7, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['update', 1], ['complete'], ['update', 1], ['update', 1], ['update', 1]],
  },
  {
    // The gate: Santina, the ball; up to her; the PUSH walk's pilot exactly 1.2 away (no act) and under it (act); the
    // action past 1.4 (the pose), exactly 1.4 (the push, his nose to it for 0.5 s); the ball rolled on through the bars.
    name: '8.4-gate',
    sub: '8.4',
    picks: [{ k: 9, kind: 'Object' }, { k: 10, kind: 'Object' }, { k: 18, walk: PUSH }, { k: 19, kind: 'Object' }, { k: 20, kind: 'Object' },
      { k: 21, kind: 'Object' }],
    ops: [
      ['update', 1], ['update', 60], ['update', 1],
      ['pilot'], ['at', BALL_12[0], BALL_12[1]], ['pilot'], ['at', 21.4, 5.39], ['pilot'],
      ['at', 20.56, 3.07], ['action'], ['at', 20.56, 3.08], ['action'],
      ['update', 1], ['update', 20], ['update', 1], ['update', 6], ['update', 4],
    ],
  },
  {
    // Every branch told: the vanguard, the ball he ran off with, the bullies (in at WANDER_SPEED, away at FLEE_SPEED);
    // the dog crossing, his bark; the fx; the remembered line.
    name: '8.4-told',
    sub: '8.4',
    before: [['flag', 'vanguard', true], ['flag', 'santinaBall', 'ranOff'], ['flag', 'bulliesRouted', true]],
    picks: TOLD_PICKS,
    ops: [
      ['update', 1], ['update', 1], ['skip'], ['update', 1], ['update', 1], ['skip'], ['update', 1], ['update', 1],
      ['update', 30], ['update', 60], ['skip'], ['update', 1], ['skip'], ['update', 1], ['update', 30], ['skip'],
      ['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 16], ['update', 8],
    ],
  },
  {
    // None of them: no lines, no bullies; the dog, the bark, the fx, the remembered line.
    name: '8.4-untold',
    sub: '8.4',
    picks: TOLD_PICKS,
    ops: [['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 1]],
  },
  {
    // Values the branches do not take (`=== true`, `=== 'ranOff'`): the vanguard and the bullies false, the ball
    // another value: no lines, no bullies, as with none.
    name: '8.4-other-values',
    sub: '8.4',
    before: [['flag', 'vanguard', false], ['flag', 'santinaBall', 'kept'], ['flag', 'bulliesRouted', false]],
    picks: TOLD_PICKS,
    ops: [['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 1], ['update', 1]],
  },
];

/** The scene's private members the dump reads. */
interface ScenePrivate {
  runner: { current: Step | null };
  notices: { items: readonly { words: string; life: number; color: string }[] };
}

function priv(s: StoryScene): ScenePrivate {
  return s as unknown as ScenePrivate;
}

type Live = { obj: { content?: { text: string }[] } };

function walkOf(scene: StoryScene): WalkLike | null {
  let cur = priv(scene).runner.current as unknown as { inner?: Step; constructor: { name: string } } | null;
  if (cur && cur.constructor.name === 'ResumeStep') cur = cur.inner as unknown as typeof cur;
  return cur && cur.constructor.name === 'WalkStep' ? (cur as unknown as WalkLike) : null;
}

interface AskLike {
  prompt: string;
  options: { label: string; locked?: string; effects?: unknown; cost?: number }[];
  views: { label: string; locked?: string }[];
}

function stepOf(scene: StoryScene): unknown[] | null {
  const cur = priv(scene).runner.current as unknown as Record<string, unknown> | null;
  if (!cur) return null;
  const kind = (cur as { constructor: { name: string } }).constructor.name;
  const walk = walkOf(scene);
  if (walk) {
    const reach = walk.def.goal?.reach ?? null;
    return [kind, walk.def.objective, typeof reach === 'string' || reach === null ? reach : [d(reach.x), d(reach.y)]];
  }
  if (kind === 'CardStep') return [kind, cur.big, cur.small, enc(cur.opts)];
  if (kind === 'AskStep') {
    const a = cur as unknown as AskLike;
    return [kind, a.prompt, a.options.map((o) => [o.label, o.locked ?? null, o.effects === undefined ? null : enc(o.effects), o.cost === undefined ? null : d(o.cost)]),
      a.views.map((v) => [v.label, v.locked ?? null])];
  }
  return [kind, typeof cur.text === 'string' ? cur.text : null];
}

/**
 * A behaviour's value: a point [x, y], a list of them, an entity by name ("player": Zampanò), undefined as null (a key
 * the TS sets to undefined: Godot keeps it as null), the rest as it is.
 */
function valueOf(scene: StoryScene, v: unknown): unknown {
  if (v === undefined) return null;
  if (typeof v === 'number') return d(v);
  if (Array.isArray(v)) return v.map((x) => valueOf(scene, x));
  if (v && typeof v === 'object') {
    if (v === scene.player) return 'player';
    if ('gx' in v && 'name' in v) return (v as { name: string }).name;
    const o = v as Record<string, unknown>;
    if (Object.keys(o).length === 2 && typeof o.x === 'number' && typeof o.y === 'number') return [d(o.x), d(o.y)];
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(o)) out[k] = valueOf(scene, x);
    return out;
  }
  return v;
}

function actorOf(scene: StoryScene, a: Actor): unknown[] {
  const p = a as unknown as { emoteAnim: string; emoteLeft: number; steed: { scheme: string } | null };
  const b: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(a.behavior)) b[k] = valueOf(scene, v);
  return [a.name, a.who, d(a.gx), d(a.gy), b, [d(a.facing.x), d(a.facing.y)], [p.emoteAnim, d(p.emoteLeft)],
    a.sight ? [d(a.sight.range), d(a.sight.halfAngle)] : null, p.steed ? p.steed.scheme : null, a.sprite.tint as number];
}

/** The variant a prop's sprite shows (its texture is the registry's `<kind>_<v>`), or -1. */
function variantOf(e: PropEntity): number {
  const n = SPRITES[e.kind].variants;
  for (let v = 0; v < n; v++) if (textures.get(spriteName(e.kind, v)) === e.sprite.texture) return v;
  return -1;
}

function sortedData(data: Record<string, unknown>): unknown {
  const out: Record<string, unknown> = {};
  for (const k of Object.keys(data).sort()) out[k] = enc(data[k]);
  return out;
}

/** debugState() without `forage` (the walk's treats: the forage_walk fixtures' and the trace's). */
function debugOf(scene: StoryScene): Record<string, unknown> {
  const out = scene.debugState();
  delete out.forage;
  return out;
}

function textOf(t: { content?: { text: string }[] }): string {
  return (t.content ?? []).map((s) => s.text).join('');
}

function record(scene: StoryScene, draws: number, says: unknown[], sounds: unknown[], bursts: unknown[], extra: Record<string, unknown>): Record<string, unknown> {
  const game = sv().game;
  const walk = walkOf(scene);
  const entities = scene.world?.entities ?? [];
  const mode = (scene.hud as unknown as { mode: { label: string; value: number; color: number } | null }).mode;
  const p = scene.world ? scene.player : null;
  const pp = p as unknown as { steed: { scheme: string } | null } | null;
  const show = scene.showcase as unknown as { visible: boolean; hold: boolean; caption: { content?: { text: string }[] } };
  const out: Record<string, unknown> = {
    draws,
    popups: (scene.popups as unknown as { live: Live[] }).live.map((x) => (x.obj.content ? x.obj.content.map((s) => s.text).join('') : null)),
    notices: priv(scene).notices.items.map((n) => [n.words, d(n.life), n.color]),
    actors: [...scene.actors.values()].map((a) => actorOf(scene, a)),
    things: entities.filter((e): e is BandThing => e instanceof BandThing)
      .map((e) => [e.kind, d(e.gx), d(e.gy), d(e.z), e.cue, d((e as unknown as { struck: number }).struck), e.lowered, e.mirrored]),
    props: entities.filter((e): e is PropEntity => e instanceof PropEntity && e.mapProp === null && !e.fadeable)
      .map((e) => [e.kind, variantOf(e), d(e.gx), d(e.gy), e.sprite.tint as number]),
    says: says.splice(0),
    sounds: sounds.splice(0),
    bursts: bursts.splice(0),
    gear: [scene.visorStyle, entities.filter((e): e is HeadGear => e instanceof HeadGear).map((e) => [e.kind, (e as unknown as { mode: string }).mode])],
    visor: d(scene.visor),
    duck: d((game.audio as unknown as { duck: number }).duck),
    hud: mode ? [mode.label, d(mode.value), d(mode.color)] : null,
    player: p ? [d(p.gx), d(p.gy), p.facing, p.state, d(p.speedMul), p.animator.key, d(p.pushX), d(p.pushY), p.running, p.noRun,
      pp!.steed ? pp!.steed.scheme : null] : null,
    step: stepOf(scene),
    walk: walk ? [walk.w.complete, sortedData(walk.w.data), d(walk.w.time)] : null,
    pickups: walk ? walk.pickups.map((e) => [e.def.label ?? null, e.def.text ?? null, d(e.gx), d(e.gy)]) : null,
    debug: enc(debugOf(scene)),
    flags: sortedData(scene.state.flags as Record<string, unknown>),
    book: enc(scene.state.book),
    carried: scene.world ? carrying(scene) : null,
    showcase: [show.visible, textOf(show.caption), show.hold],
    stage: scene.mapKey ?? null,
  };
  return { ...out, ...extra };
}

/**
 * A value as a record writes it against the case's previous one: "=" where its JSON text is the same; a list of the
 * same length element by element ("=" for an element the same); a table with the same keys in the same order key by
 * key; else the value whole.
 */
function changes(was: unknown, v: unknown): unknown {
  const same = (a: unknown, b: unknown) => JSON.stringify(a) === JSON.stringify(b);
  if (same(was, v)) return '=';
  if (Array.isArray(was) && Array.isArray(v) && was.length === v.length) return v.map((x, k) => (same(was[k], x) ? '=' : x));
  const plain = (x: unknown): x is Record<string, unknown> => !!x && typeof x === 'object' && !Array.isArray(x);
  if (plain(was) && plain(v) && same(Object.keys(was), Object.keys(v))) {
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v)) out[k] = same(was[k], x) ? '=' : x;
    return out;
  }
  return v;
}

/** A `before` op applied to the fresh campaign. */
function applyBefore(c: Case, state: CampaignState, op: Op): void {
  switch (op[0]) {
    case 'flag':
      state.flags[op[1] as string] = op[2] as string;
      break;
    case 'meter':
      (state.meters as unknown as Record<string, number>)[op[1] as string] = op[2] as number;
      break;
    case 'marvels':
      state.book.marvels = op.slice(1) as string[];
      break;
    case 'radiator':
      state.band.radiator = op[1] as boolean;
      break;
    default:
      throw new Error(`level_8 ${c.name}: unknown before op ${op[0]}`);
  }
}

function run(c: Case): unknown {
  const game = sv().game;
  const audio = game.audio;
  const playWas = audio.play;
  return seeded(SEED, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    const sounds: unknown[] = [];
    audio.play = ((name: string, opts?: Record<string, unknown>) => {
      sounds.push([name, opts === undefined || Object.keys(opts).length === 0 ? null : enc(opts)]);
      return (playWas as (this: unknown, a: string, b?: unknown) => unknown).call(audio, name, opts);
    }) as typeof audio.play;
    try {
      const sub = CH8.subLevels.find((s) => s.id === c.sub)!;
      const all = sub.script();
      const picked = c.picks.map((p) => {
        const step = all[p.k];
        if (!step) throw new Error(`level_8 ${c.name}: no step ${p.k}`);
        const name = step.constructor.name;
        if (p.walk !== undefined) {
          if (name !== 'WalkStep' || (step as unknown as WalkLike).def.objective !== p.walk) throw new Error(`level_8 ${c.name}: step ${p.k} is not the walk ${p.walk}`);
        } else if (name !== p.kind) {
          throw new Error(`level_8 ${c.name}: step ${p.k} is a ${name}, not ${p.kind}`);
        }
        return step;
      });
      const mine: SubLevelDef = { ...sub, script: () => picked };
      const state = newCampaign();
      for (const op of c.before ?? []) applyBefore(c, state, op);
      const scene = new StoryScene(game, state, CH8, mine, { onFinished: () => {}, onMenu: () => {} });
      const says: unknown[] = [];
      const sayWas = scene.say.bind(scene);
      scene.say = (text: string, at: { x: number; y: number }, color?: string) => {
        says.push([text, d(at.x), d(at.y), color ?? C.white]);
        sayWas(text, at, color);
      };
      const bursts: unknown[] = [];
      const burstWas = scene.particles.burst.bind(scene.particles);
      scene.particles.burst = (x, y, o) => {
        bursts.push([d(x), d(y), enc(o)]);
        burstWas(x, y, o);
      };
      scene.resize(W, H);
      scene.enter();
      const records: unknown[] = [];
      const applied: Op[] = [];
      /** Each key's last value (see the header: "=" for what did not change). */
      const last: Record<string, unknown> = {};
      /** Each op and the step it left running (for the errors). */
      const trail: unknown[] = [];
      const push = (op: Op, extra: Record<string, unknown> = {}) => {
        applied.push(op);
        trail.push([op[0], stepOf(scene)?.slice(0, 2) ?? null]);
        const full = record(scene, n, says, sounds, bursts, extra);
        const out: Record<string, unknown> = {};
        for (const [k, v] of Object.entries(full)) {
          out[k] = k === 'draws' || !(k in last) ? v : changes(last[k], v);
          last[k] = v;
        }
        records.push(out);
      };
      for (const def of c.ops) {
        const op = typeof def === 'function' ? def(scene) : def;
        const walk = walkOf(scene);
        const needsWalk = ['action', 'hook', 'pilot', 'complete', 'perform', 'pickup'].includes(op[0]);
        if (needsWalk && !walk) throw new Error(`level_8 ${c.name}: ${JSON.stringify(op)} with no walk running (${JSON.stringify(trail)})`);
        switch (op[0]) {
          case 'update':
            for (let s = 0; s < (op[1] as number); s++) scene.update(DT);
            push(op);
            break;
          case 'at':
            scene.player.setPosition(op[1] as number, op[2] as number);
            push(op);
            break;
          case 'mark': {
            const m = scene.marker(op[1] as string);
            scene.player.setPosition(m.x + (op[2] as number), m.y + (op[3] as number));
            push(op);
            break;
          }
          case 'actor':
            scene.actor(op[1] as string).setPosition(op[2] as number, op[3] as number);
            push(op);
            break;
          case 'vel':
            scene.player.vx = op[1] as number;
            scene.player.vy = op[2] as number;
            push(op);
            break;
          case 'action':
            walk!.def.onAction!(scene, walk!.w);
            push(op);
            break;
          case 'hook':
            walk!.def.onUpdate!(scene, walk!.w, op[1] as number);
            push(op);
            break;
          case 'pilot': {
            const h = walk!.def.pilot!(scene, walk!.w, null);
            push(op, { hint: h ? [d(h.target.x), d(h.target.y), h.act ?? null, h.hold ?? null, h.run ?? null] : null });
            break;
          }
          case 'complete':
            walk!.w.complete = true;
            push(op);
            break;
          case 'perform':
            push(op, { performed: walk!.def.onPerform!(scene, walk!.w, op[1] as string) });
            break;
          case 'pickup': {
            const e = walk!.pickups[op[1] as number];
            if (!e) throw new Error(`level_8 ${c.name}: no pickup ${op[1]}`);
            scene.player.setPosition(e.gx, e.gy);
            push(op);
            break;
          }
          case 'skip':
            scene.debugSkip();
            push(op);
            break;
          case 'flag':
            scene.state.flags[op[1] as string] = op[2] as string;
            push(op);
            break;
          case 'force': {
            const cur = priv(scene).runner.current as unknown as { forced: number; constructor: { name: string } } | null;
            if (!cur || cur.constructor.name !== 'AskStep') throw new Error(`level_8 ${c.name}: ${JSON.stringify(op)} with no choice running (${JSON.stringify(trail)})`);
            cur.forced = op[1] as number;
            push(op);
            break;
          }
          default:
            throw new Error(`level_8: unknown op ${op[0]}`);
        }
      }
      scene.exit();
      return {
        name: c.name, sub: c.sub, picks: c.picks.map((p) => p.k),
        before: (c.before ?? []).map((o) => o.map((x) => (typeof x === 'number' ? d(x) : x))),
        ops: applied.map((o) => o.map((x) => (typeof x === 'number' ? d(x) : x))), records,
      };
    } finally {
      Math.random = inner;
      audio.play = playWas;
    }
  });
}

export async function dump(): Promise<Fixture[]> {
  await ensureCharacters(Object.keys(CHARACTERS));
  const cases = CASES.map(run);
  return [fixture(AREA, 'hooks', SRC, { bank: environmentArtBank(), seed: SEED, w: W, h: H, cases })];
}
