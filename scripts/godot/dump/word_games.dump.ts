/**
 * The word games as the scenes play them (src/story/minigames/words.ts: LetterGame, RumourGame;
 * godot/src/story/minigames/words.gd, class WordGames; godot/tests/unit/test_word_games.gd), computed in the harness's
 * Chromium on the booted game, as action_games.dump.ts and minigame_frame.dump.ts do: a StoryScene made over
 * `__sv.game` with a test chapter of the game's level (its number and its sub-level's id and title as the real chapter
 * has them: 5.4 A letter for Rome, 6.2 A prince on credit) and its one sub-level, resized to the run's view and entered
 * by hand (never pushed), its script [stage (if any), mini(() => new <Game>(o), opts), END] built with the real
 * factories, `o` and `opts` what the real chapter's `mini()` step gives (5.4: the letter's rewards, no options; 6.2: no
 * `o`, won +3 and rough +2). Math.random is the harness's stream seeded with the run's seed and counted (MiniGameStep
 * draws once to seed the game's own Rng: the rumour's order is drawn from it).
 *
 * Each run steps the scene as the game's loop does: the step's events applied first, in the order written, then
 * `game.input.update(1/60)`, `scene.update(1/60)`, `scene.render(1, 1/60)`. Events: ["key", action] (`input.trigger`);
 * ["tap", id, where] (`input.pushTap` on the button `id` as laid out now, `where` a point of it: its middle, a word's
 * left third, exactly the third, a hair under it, beside it within INPUT.TAP_MARGIN and beyond it, above, below, in the
 * gap under it; nothing when no such button shows); ["tapAt", x, y]; ["tapNext", where] and ["tapWrong", where, n?]
 * (the rumour's piece that comes next, or the n-th (0: the first) waiting one that does not: nothing when none shows);
 * ["keyNext"] (the key a player with the keys presses to place the next piece, as tests/wordGames.test.ts plays it: an
 * arrow towards it, across the grid sideways, then a confirm key); ["press", id, where] (a finger down only: no tap);
 * ["touch", bool] (`input.usingTouch`); ["resize", w, h] (`scene.resize`). Every event is recorded as applied, buttons
 * resolved to coordinates ([step, "key", action], [step, "tap", x, y], [step, "press", x, y], [step, "touch", bool],
 * [step, "resize", w, h]): the Godot test replays those. A run with `pilot` is played by an Autopilot ({ choice, skill,
 * ending: 'knight', seed }: `scene.pilot`). A run stops two steps after its `mini()` step is done (the END card
 * running), or at its `steps`; then step STEPS + 1 is recorded after `runner.stop()` (what StoryScene.exit does first).
 *
 * The runs: `letter_keys` (216 x 400, keys: confirm, a tap and arrows inside the guard after the start; < > on a word
 * both ways and wrapping, Space and J / X on a word, < > on SEND, up past the top; sent; confirm and a tap inside the
 * answer's guard, the arrows meanwhile, a confirm on its last step (its seconds a hair over 0); WRITE IT AGAIN, the
 * guard again; the debt named, sent by Space, the answer heard out by a confirm on the highlight pulled back onto it);
 * `letter_taps` (200 x 430, the pixel lock's view, touch: taps in the guard, on a word's middle, its left third,
 * exactly its third and a hair under it, beside and beyond its sides, above and below it, in the gap between two rows,
 * nowhere, two in one step, a finger down with no lift; sent, a double tap on the answer dropped; again; the honest
 * letter heard out); `letter_sideways` (430 x 200, keys and then a finger, turned upright and back while writing,
 * turned to a 16:10 tablet during the answer (across the table), again, a wide phone; the letter of excuses);
 * `letter_tablet` (320 x 198, touch, the draft as it lies, turned to 341 x 211 during the answer, a tap nowhere, the
 * answer heard out by a tap beside its button); the rumour's `rumour_taps` (216 x 400, touch: taps in the guard, a slip
 * and the same piece again while it blinks, the blink run out, the right piece during a blink, a tap on the last step
 * of a placement's guard, double taps on the right one, taps in the gaps, the rest in order); `rumour_keys` (430 x 200,
 * keys: a confirm with nothing lit, arrows over the grid, a confirm on a later piece, turned upright and back, the
 * input switched to touch before the first is placed (the empty paper worded again) and back, then each piece placed by
 * the keys, a < on the step a piece arrives); `rumour_rough` (192 x 310, touch: four slips (a fifth on a piece already
 * counted), then in order: rough, IN ORDER, AT LAST, turned sideways, to 180 x 291 and to a wide phone during the hold:
 * the banner over the heading's place); `rumour_tablet` (320 x 198, touch: every piece waits, then placed one by one:
 * the last alone across the screen); and the autopilot: `pilot_letter_<choice>` (first, random, last: upright, sideways
 * and the narrowest), `pilot_rumour_<skill>_<n>` (0.7 and 0, upright and sideways, autopilot seeds 1 to 4, the first on
 * 6.2's stage `winter`, the letter's first on 5.4's `zara`).
 *
 * Per run, `run_<name>.json`: the spec (game, id, number, title, stage, view, seed, touch, pilot), `o` and `opts`, the
 * art bank, `steps` (the last step run), `doneAt` (the step the mini step was done, -1: never), `events` (as applied);
 * `channels`, the discrete record, one list per channel (CHANNELS), each value written only when it changes ([step,
 * value], from step 0, the state after enter, to STEPS + 1): `draws` (so far), `kind` (the running step's TS class
 * name), `step` (the mini step's [phase, tries, pending effects, the input its objective was worded for]), `game`
 * ([kind, touch, w, h] or null), `s` (the letter's [picks, phase, sent]; the rumour's [order, placed, arrived,
 * mistakes, tried, wordedFor]), `wrong` (the rumour's piece blinking, its id, or null), `guard` (guardT > 0), `cursor`
 * ([shown, current(buttons)]), `buttons` ([id, x, y, w, h, the label's words, the label's colour] each), `view` (the
 * letter's [its words, shown, the answer's words, shown, the papers]; the rumour's [heading's words, shown, the red
 * line shown, the notes' words, the paper, notesTop]), `paint` (the board's drawing in short, `paintOf`: the colours
 * and alphas its redraw gave, instruction by instruction), `top` (the game's bannerTop(20)), `result` (what its update
 * returned this step, null when it did not run), `sounds` ([name, options] played this step), `applied` (the effects
 * applied this step), `flags` (the campaign's), `meters`, `banner` ([tone, subText, line's words, rect] or null),
 * `minis`, `hud` (the objective's words), `notices` (ctx.notice's [text, colour, delay] this step), `stage` (the stage
 * layer shown), `pilot` (the autopilot's random state and its timers' keys, null with none); `clock`: [step, [the
 * game's time, its guardT, the mini step's outroT, the rumour's arriveT (null for the letter), the blink's t (null with
 * none), the autopilot's timers' values in their order]] on step 0, each step k with k % every == 0, each step where a
 * channel changed, the last step run and STEPS + 1 (+ - only: compared exactly); `fired`, `errors` (none).
 *
 * `pilot_cases`: each pilot called once on crafted states (pilotCases). `edges`: what the runs cannot show (edges).
 *
 * `scenes`: 5.4's and 6.2's mini steps as the real chapters make them: the sub-level's title, the chapter's number, the
 * game's TS class, `o`, the step's options, its objective, keyObjective, ending, retry, outro, hidesStage, hidesPlayer,
 * hushMusic, touch, bannerTop(20) and at a few other heights (`tops`: 0, 8, 20, 37.5, -8), tally() as made and its
 * board (`board`: [on the game's root, the root's children, its index there]); LETTER_SLOTS.
 */
import type { Graphics } from 'pixi.js';
import { findSubLevel } from '../../../src/content/campaign/chapters';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import { isLandscape } from '../../../src/core/app/display';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StoryHooks } from '../../../src/story/engine/storyScene';
import { mini, type MiniGame } from '../../../src/story/minigames/miniGame';
import { LETTER_SLOTS, LetterGame, RumourGame } from '../../../src/story/minigames/words';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { card } from '../../../src/story/steps/card';
import { stage } from '../../../src/story/steps/stage';
import type { Effects } from '../../../src/systems/campaign/model';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { INPUT, STORY } from '../../../src/config';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'word_games';
const SRC = 'src/story/minigames/words.ts';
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

type GameName = 'letter' | 'rumour';

const SCENE_OF: Record<GameName, string> = { letter: '5.4', rumour: '6.2' };

interface MiniStepPriv {
  play?: string;
  factory?: () => MiniGame;
  options?: Record<string, unknown>;
}

interface SceneGame {
  id: string;
  number: number;
  title: string;
  kind: string;
  /** What the game is made with: the letter's LetterOptions ({ rewards }), the rumour's nothing ({}). */
  o: Record<string, unknown>;
  opts: Record<string, unknown>;
  game: MiniGame;
}

function sceneGame(name: GameName): SceneGame {
  const id = SCENE_OF[name];
  const found = findSubLevel(id);
  if (!found) throw new Error(`word_games dump: no sub-level ${id}`);
  const sub = found.chapter.subLevels[found.index]!;
  const hits: SceneGame[] = [];
  for (const st of sub.script() as unknown as MiniStepPriv[]) {
    if (st.play !== 'mini' || !st.factory) continue;
    const g = st.factory();
    if (!(g instanceof LetterGame || g instanceof RumourGame)) continue;
    const rewards = g instanceof LetterGame ? (g as unknown as { rewards: unknown }).rewards : undefined;
    hits.push({
      id,
      number: found.chapter.number,
      title: sub.title,
      kind: g.constructor.name,
      o: rewards === undefined ? {} : { rewards },
      opts: st.options ?? {},
      game: g,
    });
  }
  if (hits.length !== 1) throw new Error(`word_games dump: ${id} plays ${hits.length} word games`);
  return hits[0]!;
}

function makeGame(name: GameName, o: Record<string, unknown>): MiniGame {
  return name === 'letter' ? new LetterGame(o as never) : new RumourGame();
}

function scenes(): Fixture {
  const out: unknown[] = [];
  for (const name of ['letter', 'rumour'] as const) {
    const sg = sceneGame(name);
    const g = sg.game;
    const t = g.tally();
    out.push({
      id: sg.id,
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
      hidesPlayer: g.hidesPlayer,
      hushMusic: g.hushMusic,
      touch: g.touch,
      top: (() => {
        const v = g.bannerTop(20);
        return v === null ? null : d(v);
      })(),
      tops: [0, 8, 20, 37.5, -8].map((bh) => {
        const v = g.bannerTop(bh);
        return v === null ? null : d(v);
      }),
      board: (() => {
        const view = (g as unknown as { view: { parent: unknown } }).view;
        return [view.parent === g.root, g.root.children.length, g.root.children.indexOf(view as never)];
      })(),
      tally: t ? [d(t.mistakes), d(t.clean), t.line] : null,
    });
  }
  return fixture(AREA, 'scenes', SRC, { scenes: out, slots: enc(LETTER_SLOTS) });
}

// ------------------------------------------------------------------ the pilots on crafted states

/**
 * Each game's pilot called once on crafted states (a fresh Autopilot, seed 3): the letter's for each `--choice` on
 * every pick of the table (4 x 4 x 4, the shorter way round and its ties: a word two away), in the answer, in the
 * guard and on its last step (`lastGuard`), with its timer running and just out; the rumour's at skills 0, 0.4, 0.7 and 1, its random number fixed (`p.random`
 * answers `value`: 0, a half, its threshold exactly, a hair over it, 0.999) on states where the next piece waits with
 * others, alone, not yet, none waits, upright and sideways, its timer running. What it tapped (the taps queued), the
 * autopilot's random state, its draws (the fixed ones counted) and its timers after.
 */
/** The guard's seconds on its last step: STORY.CHOICE_GUARD less 15 steps of 1/60 s as update takes them (4.9e-17, not 0). */
function lastGuard(): number {
  let g: number = STORY.CHOICE_GUARD;
  for (let k = 0; k < 15; k++) g = Math.max(0, g - DT);
  if (!(g > 0)) throw new Error(`word_games dump: the guard's last step holds ${g}`);
  return g;
}

function pilotCases(): Fixture {
  const game = sv().game;
  const ctx = { game } as unknown as StoryScene;
  game.input.clearPending();
  const out = (p: Autopilot, drawn: number) => {
    const priv = p as unknown as { rngState: number; timers: Map<string, number> };
    return { taps: game.input.consumeTaps().map((t) => [d(t.x), d(t.y)]), rng: priv.rngState, drawn, timers: [...priv.timers].map(([k, v]) => [k, d(v)]) };
  };
  const letter: unknown[] = [];
  type LetterCase = { choice: 'first' | 'random' | 'last'; picks: number[]; phase: 'write' | 'answer'; guard: number; timer: number | null };
  const cases: LetterCase[] = [];
  for (const choice of ['first', 'random', 'last'] as const) {
    for (let a = 0; a < 4; a++) for (let b = 0; b < 4; b++) for (let c = 0; c < 4; c++) cases.push({ choice, picks: [a, b, c], phase: 'write', guard: 0, timer: null });
    cases.push({ choice, picks: [2, 3, 1], phase: 'answer', guard: 0, timer: null });
    cases.push({ choice, picks: [0, 0, 0], phase: 'write', guard: 0.1, timer: null });
    cases.push({ choice, picks: [0, 0, 0], phase: 'write', guard: lastGuard(), timer: null });
    cases.push({ choice, picks: [0, 0, 0], phase: 'write', guard: 0, timer: 0.01 });
    cases.push({ choice, picks: [0, 0, 0], phase: 'write', guard: 0, timer: 0 });
  }
  for (const c of cases) {
    const g = new LetterGame();
    g.layout(216, 400);
    g.start(ctx);
    const priv = g as unknown as { s: { picks: number[]; phase: string }; guardT: number; rebuild(): void };
    priv.s.picks = [...c.picks];
    priv.s.phase = c.phase;
    priv.rebuild();
    priv.guardT = c.guard;
    const p = new Autopilot({ choice: c.choice, skill: 0.7, ending: 'knight', seed: 3 });
    if (c.timer !== null) (p as unknown as { timers: Map<string, number> }).timers.set('letter', c.timer);
    g.pilot(DT, ctx, p);
    letter.push({ ...c, picks: c.picks, guard: d(c.guard), timer: c.timer === null ? null : d(c.timer), out: out(p, 0) });
  }
  const rumour: unknown[] = [];
  const P = STORY.PILOT;
  const ORDER = [3, 0, 5, 1, 4, 2];
  const states: Array<{ arrived: number; placed: number[] }> = [
    { arrived: 1, placed: [] },
    { arrived: 2, placed: [] },
    { arrived: 2, placed: [0] },
    { arrived: 6, placed: [0, 1, 2] },
    { arrived: 6, placed: [0, 1, 2, 3, 4] },
    { arrived: 0, placed: [] },
  ];
  for (const [w, h] of [[216, 400], [430, 200]] as const) {
    for (const skill of [0, 0.4, 0.7, 1]) {
      const threshold = P.RUMOUR_RIGHT + P.RUMOUR_RIGHT_SKILL * skill;
      const values = [0, 0.5, threshold, threshold + 1e-9, 0.999].filter((v) => v < 1);
      for (const value of values) {
        for (const st of states) {
          for (const timer of [null, 0.2]) {
            if (timer !== null && (value !== 0.5 || st.arrived !== 2)) continue;
            const g = new RumourGame();
            g.layout(w, h);
            g.seed(1);
            g.start(ctx);
            const priv = g as unknown as { s: { order: number[]; arrived: number; placed: number[] }; guardT: number; rebuild(): void };
            priv.s.order = [...ORDER];
            priv.s.arrived = st.arrived;
            priv.s.placed = [...st.placed];
            priv.rebuild();
            priv.guardT = 0;
            const p = new Autopilot({ choice: 'first', skill, ending: 'knight', seed: 3 });
            let drawn = 0;
            p.random = () => {
              drawn++;
              return value;
            };
            if (timer !== null) (p as unknown as { timers: Map<string, number> }).timers.set('rumour', timer);
            g.pilot(DT, ctx, p);
            rumour.push({ w, h, skill: d(skill), value: d(value), order: ORDER, arrived: st.arrived, placed: st.placed,
              timer: timer === null ? null : d(timer), out: out(p, drawn) });
          }
        }
      }
    }
  }
  game.input.clearPending();
  return fixture(AREA, 'pilot_cases', SRC, { letter, rumour });
}

// ------------------------------------------------------------------ edges the runs never reach

/**
 * What the runs cannot show: the letter's rewards with flags of their own (the game's `letter` and `letterTone` over
 * theirs, in their places; their other flags kept, first), the bare letter's payment for each reading, and the
 * rumour's blink run out exactly (its seconds reaching 0 with steps of 0.6 s: gone; 0.4 s: still there, then gone).
 * Each game on a scene of its own made of the booted game (`{ game, apply }`: the effects written down).
 */
function edges(): Fixture {
  const game = sv().game;
  game.input.clearPending();
  const letters: unknown[] = [];
  const REWARDS = {
    honest: { grace: 1, flags: { letter: 'x', other: true } },
    mixed: { flags: { letterTone: 'y', more: 2 }, sentiment: -1 },
    excusing: { standing: 3, flags: {} },
  };
  const PICKS: Record<string, number[]> = { honest: [1, 1, 0], mixed: [0, 0, 0], excusing: [0, 0, 3] };
  for (const rewards of [REWARDS, undefined]) {
    for (const tone of ['honest', 'mixed', 'excusing']) {
      const applied: unknown[] = [];
      const ctx = { game, apply: (fx: unknown) => applied.push(enc(fx)) } as unknown as StoryScene;
      const g = new LetterGame(rewards === undefined ? {} : { rewards: rewards as never });
      g.layout(216, 400);
      g.start(ctx);
      const priv = g as unknown as { s: { picks: number[]; phase: string }; guardT: number; rebuild(): void; buttons: readonly ButtonPriv[] };
      priv.s.picks = [...PICKS[tone]!];
      priv.s.phase = 'answer';
      priv.rebuild();
      priv.guardT = 0;
      const b = priv.buttons.find((q) => q.id === 'accept')!;
      game.input.pushTap(b.x + b.w / 2, b.y + b.h / 2);
      g.time += DT;
      const r = g.update(DT, ctx);
      letters.push({ rewards: rewards === undefined ? null : enc(rewards), tone, picks: PICKS[tone], tap: [d(b.x + b.w / 2), d(b.y + b.h / 2)], result: r, applied });
    }
  }
  const blinks: unknown[] = [];
  for (const dt of [0.6, 0.4]) {
    const ctx = { game } as unknown as StoryScene;
    const g = new RumourGame();
    g.layout(216, 400);
    g.seed(1);
    g.start(ctx);
    const priv = g as unknown as { s: { order: number[]; arrived: number; arriveT: number }; guardT: number; wrong: { id: string; t: number } | null; rebuild(): void };
    priv.s.order = [3, 0, 5, 1, 4, 2];
    priv.s.arrived = 6;
    priv.s.arriveT = 99;
    priv.rebuild();
    priv.guardT = 0;
    priv.wrong = { id: '3', t: STORY.RUMOUR.MISTAKE };
    const seen: unknown[] = [];
    for (let k = 0; k < 4; k++) {
      g.time += dt;
      g.update(dt, ctx);
      seen.push(priv.wrong ? [priv.wrong.id, d(priv.wrong.t)] : null);
    }
    blinks.push({ dt: d(dt), order: priv.s.order, seen });
  }
  game.input.clearPending();
  return fixture(AREA, 'edges', SRC, { letters, blinks });
}

// ------------------------------------------------------------------ the runs

/** An event: [step, kind, ...args]. */
type Ev = [number, string, ...unknown[]];

interface Run {
  name: string;
  game: GameName;
  stage: string | null;
  w: number;
  h: number;
  seed: number;
  touch: boolean;
  pilot: { choice: 'first' | 'random' | 'last'; skill: number; seed: number } | null;
  steps: number;
  every: number;
  events: Ev[];
}

/** The letter by the keys, upright. */
function letterKeys(): Ev[] {
  const ev: Ev[] = [];
  const at = (k: number, kind: string, ...a: unknown[]) => ev.push([k, kind, ...a]);
  // In the guard after the start (15 steps): a confirm and a tap dropped, the arrows move.
  at(2, 'key', 'confirm');
  at(3, 'tap', 'send', 'mid');
  at(4, 'key', 'down');
  at(6, 'key', 'down');
  // A word stepped on and back, wrapping round; Space and J / X step it on.
  at(20, 'key', 'right');
  at(23, 'key', 'right');
  at(26, 'key', 'left');
  at(29, 'key', 'left');
  at(32, 'key', 'left');
  at(35, 'key', 'confirm');
  at(38, 'key', 'pee');
  at(38, 'key', 'confirm');
  at(41, 'key', 'action');
  // Up past the top: SEND; < > on it do nothing; a key twice in a step.
  at(44, 'key', 'up');
  at(47, 'key', 'up');
  at(50, 'key', 'left');
  at(53, 'key', 'right');
  at(56, 'key', 'down');
  at(56, 'key', 'down');
  at(59, 'key', 'right');
  at(62, 'key', 'down');
  at(65, 'key', 'down');
  at(68, 'key', 'down');
  at(71, 'key', 'confirm');
  // The answer: a confirm and a tap in its guard dropped, the arrows move (wrapping); WRITE IT AGAIN.
  at(73, 'key', 'confirm');
  at(74, 'tap', 'accept', 'mid');
  at(76, 'key', 'up');
  at(79, 'key', 'down');
  at(82, 'key', 'down');
  // The last step of the answer's guard (sent at 71: its seconds a hair over 0 at 86): a confirm still dropped.
  at(86, 'key', 'confirm');
  at(99, 'key', 'action');
  // Writing again: in its guard an arrow moves, a confirm is dropped; then the debt named, a word stepped both ways.
  at(101, 'key', 'down');
  at(104, 'key', 'confirm');
  at(120, 'key', 'left');
  at(123, 'key', 'down');
  at(126, 'key', 'right');
  at(129, 'key', 'left');
  // Sent by Space on SEND; in the answer the highlight is pulled back onto HEAR THE ANSWER OUT: a confirm picks it.
  at(132, 'key', 'down');
  at(135, 'key', 'up');
  at(138, 'key', 'down');
  at(141, 'key', 'pee');
  at(160, 'key', 'confirm');
  return ev;
}

/** The letter by taps, on the pixel lock's view. */
function letterTaps(): Ev[] {
  const ev: Ev[] = [];
  const at = (k: number, kind: string, ...a: unknown[]) => ev.push([k, kind, ...a]);
  at(3, 'tap', 'slot0', 'mid');
  at(5, 'tap', 'send', 'mid');
  at(20, 'tap', 'slot0', 'mid');
  at(23, 'tap', 'slot0', 'left');
  at(26, 'tap', 'slot0', 'third');
  at(29, 'tap', 'slot0', 'under');
  at(32, 'tap', 'slot1', 'besideL');
  at(35, 'tap', 'slot1', 'beyondL');
  at(38, 'tap', 'slot1', 'besideR');
  at(41, 'tap', 'slot1', 'beyondR');
  at(44, 'tap', 'slot1', 'gap2');
  at(47, 'tap', 'slot1', 'gap3');
  at(50, 'tap', 'slot0', 'above');
  at(53, 'tap', 'slot0', 'aboveOut');
  at(56, 'tap', 'slot2', 'below');
  at(59, 'tapAt', 100, 10);
  at(62, 'tap', 'slot2', 'mid');
  at(62, 'tap', 'slot0', 'mid');
  at(65, 'press', 'slot2', 'mid');
  at(68, 'tap', 'send', 'third');
  // A double tap on the answer: its second half dropped.
  at(76, 'tap', 'accept', 'mid');
  at(100, 'tap', 'again', 'mid');
  at(103, 'tap', 'slot0', 'mid');
  // The honest letter: TOOK THE CITY, OUR DEBT TO VENICE, PENITENT.
  at(120, 'tap', 'slot2', 'mid');
  at(123, 'tap', 'slot0', 'mid');
  at(126, 'tap', 'slot0', 'left');
  at(129, 'tap', 'slot1', 'left');
  at(132, 'tap', 'slot1', 'mid');
  at(135, 'tap', 'slot2', 'left');
  at(138, 'tap', 'slot2', 'mid');
  at(150, 'tap', 'send', 'mid');
  at(152, 'tap', 'accept', 'mid');
  at(180, 'tap', 'accept', 'left');
  return ev;
}

/** The letter sideways: keys, then a finger; turned while writing and during the answer; the letter of excuses. */
function letterSideways(): Ev[] {
  const ev: Ev[] = [];
  const at = (k: number, kind: string, ...a: unknown[]) => ev.push([k, kind, ...a]);
  at(18, 'key', 'down');
  at(21, 'key', 'down');
  at(24, 'key', 'down');
  at(27, 'key', 'left');
  at(30, 'key', 'down');
  at(33, 'key', 'up');
  // Turned upright and back while writing: the buttons laid out again, the highlight kept.
  at(36, 'resize', 216, 400);
  at(39, 'key', 'up');
  at(42, 'key', 'left');
  at(45, 'resize', 430, 200);
  at(48, 'key', 'right');
  at(51, 'touch', true);
  at(54, 'tap', 'slot2', 'left');
  at(57, 'tap', 'slot2', 'mid');
  at(60, 'tap', 'slot1', 'mid');
  at(63, 'tap', 'slot1', 'left');
  at(66, 'tap', 'slot0', 'left');
  at(69, 'tap', 'slot0', 'mid');
  at(72, 'tap', 'send', 'mid');
  // The answer turned to a 16:10 tablet (across the table, the letter hidden), then a wide phone.
  at(80, 'resize', 320, 198);
  at(92, 'tap', 'again', 'mid');
  at(95, 'resize', 523, 235);
  at(112, 'tap', 'slot0', 'mid');
  at(115, 'tap', 'slot0', 'left');
  at(118, 'touch', false);
  at(121, 'key', 'up');
  at(124, 'key', 'confirm');
  at(142, 'key', 'confirm');
  return ev;
}

/** The draft as it lies, on a 16:10 tablet; turned during the answer. */
function letterTablet(): Ev[] {
  return [[20, 'tap', 'send', 'mid'], [40, 'resize', 341, 211], [50, 'tapAt', 2, 2], [55, 'tap', 'accept', 'besideL']];
}

/** The rumour by taps, upright. */
function rumourTaps(): Ev[] {
  const ev: Ev[] = [];
  const at = (k: number, kind: string, ...a: unknown[]) => ev.push([k, kind, ...a]);
  // In the guard after the start: a tap on the first piece dropped.
  at(3, 'tapNext', 'mid');
  at(4, 'tapWrong', 'mid');
  // Each arrival 72 steps apart (the first at step 1): a slip and the same piece again while it blinks; its blink run out.
  at(80, 'tapWrong', 'mid');
  at(84, 'tapWrong', 'mid');
  at(160, 'tapWrong', 'gap2');
  at(165, 'tapNext', 'mid');
  // A slip, then the right piece during its blink.
  at(230, 'tapWrong', 'mid');
  at(236, 'tapNext', 'mid');
  at(240, 'tapNext', 'mid');
  // Double taps on the right one (the second in the guard), a tap in a gap, beside, above.
  // The last step of the guard after the placement at 300 (its seconds a hair over 0 at 315): a tap still dropped.
  at(315, 'tapNext', 'mid');
  for (let k = 300; k <= 760; k += 20) {
    at(k, 'tapNext', k % 40 === 0 ? 'mid' : 'besideL');
    at(k + 6, 'tapAt', 108, 200);
    at(k + 8, 'tapNext', 'mid');
    if (k % 60 === 0) at(k + 3, 'tapWrong', 'above');
  }
  return ev;
}

/** The rumour by the keys, sideways: the grid, a turn, the input switched, then each piece placed by the keys. */
function rumourKeys(): Ev[] {
  const ev: Ev[] = [];
  const at = (k: number, kind: string, ...a: unknown[]) => ev.push([k, kind, ...a]);
  at(20, 'key', 'confirm');
  at(23, 'key', 'down');
  at(26, 'key', 'right');
  // On the step the second piece arrives (the first at step 1, then every 72): the arrival is laid out before the keys
  // are read, so < wraps onto the piece that just came.
  at(73, 'key', 'left');
  at(90, 'key', 'down');
  at(93, 'key', 'right');
  at(96, 'key', 'down');
  at(99, 'key', 'left');
  at(102, 'key', 'up');
  at(105, 'key', 'up');
  at(150, 'key', 'right');
  at(153, 'key', 'right');
  at(156, 'key', 'confirm');
  at(159, 'key', 'action');
  at(170, 'touch', true);
  at(180, 'resize', 216, 400);
  at(183, 'key', 'down');
  at(186, 'key', 'up');
  at(200, 'touch', false);
  at(220, 'resize', 430, 200);
  at(223, 'key', 'down');
  at(226, 'key', 'down');
  at(229, 'key', 'right');
  for (let k = 300; k < 1000; k += 4) at(k, 'keyNext');
  return ev;
}

/** The rumour with three slips, then in order: rough; turned during the hold. */
function rumourRough(): Ev[] {
  const ev: Ev[] = [];
  const at = (k: number, kind: string, ...a: unknown[]) => ev.push([k, kind, ...a]);
  // Three later pieces (the first waiting that is not next, then the second, the third), the first again: no new slip.
  for (const [k, n] of [[100, 0], [180, 1], [250, 2], [330, 0], [420, 3]] as Array<[number, number]>) at(k, 'tapWrong', 'mid', n);
  for (let k = 440; k < 700; k += 17) at(k, 'tapNext', 'mid');
  return ev;
}

/** The rumour on a 16:10 tablet: every piece waits, then they are placed one by one. */
function rumourTablet(): Ev[] {
  const ev: Ev[] = [];
  for (let k = 450; k < 700; k += 20) ev.push([k, 'tapNext', 'mid']);
  return ev;
}

const SCRIPTED: Run[] = [
  { name: 'letter_keys', game: 'letter', stage: null, w: 216, h: 400, seed: 701, touch: false, pilot: null, steps: 220, every: 10, events: letterKeys() },
  { name: 'letter_taps', game: 'letter', stage: null, w: 200, h: 430, seed: 702, touch: true, pilot: null, steps: 220, every: 10, events: letterTaps() },
  { name: 'letter_sideways', game: 'letter', stage: null, w: 430, h: 200, seed: 703, touch: false, pilot: null, steps: 200, every: 10, events: letterSideways() },
  { name: 'letter_tablet', game: 'letter', stage: null, w: 320, h: 198, seed: 704, touch: true, pilot: null, steps: 100, every: 10, events: letterTablet() },
  { name: 'rumour_taps', game: 'rumour', stage: null, w: 216, h: 400, seed: 711, touch: true, pilot: null, steps: 900, every: 10, events: rumourTaps() },
  { name: 'rumour_keys', game: 'rumour', stage: null, w: 430, h: 200, seed: 712, touch: false, pilot: null, steps: 1100, every: 10, events: rumourKeys() },
  { name: 'rumour_rough', game: 'rumour', stage: null, w: 192, h: 310, seed: 713, touch: true, pilot: null, steps: 900, every: 10, events: rumourRough() },
  { name: 'rumour_tablet', game: 'rumour', stage: null, w: 320, h: 198, seed: 714, touch: true, pilot: null, steps: 900, every: 10, events: rumourTablet() },
];

/** The rumour turned during its end's hold (appended to rumour_rough once its end is known: see `run`). */
const HOLD_TURNS: Array<[number, number, number]> = [[10, 430, 200], [25, 180, 291], [40, 523, 235]];

function pilotRuns(): Run[] {
  const out: Run[] = [];
  const letters: Array<['first' | 'random' | 'last', number, number, string | null]> = [
    ['first', 216, 400, 'zara'],
    ['random', 430, 200, null],
    ['last', 192, 310, null],
  ];
  for (const [choice, w, h, st] of letters) {
    out.push({ name: `pilot_letter_${choice}`, game: 'letter', stage: st, w, h, seed: 720 + out.length, touch: false,
      pilot: { choice, skill: 0.7, seed: 3 }, steps: 1200, every: 10, events: [] });
  }
  const rumours: Array<[number, number, number, number, string | null]> = [
    [0.7, 216, 400, 1, 'winter'],
    [0.7, 430, 200, 2, null],
    [0, 216, 400, 3, null],
    [0, 341, 211, 4, null],
  ];
  for (const [skill, w, h, seed, st] of rumours) {
    out.push({ name: `pilot_rumour_${skill === 0 ? '0' : '07'}_${seed}`, game: 'rumour', stage: st, w, h, seed: 730 + seed, touch: false,
      pilot: { choice: 'first', skill, seed }, steps: 60 * 60, every: 20, events: [] });
  }
  return out;
}

// ------------------------------------------------------------------ recording

const CHANNELS = ['draws', 'kind', 'step', 'game', 's', 'wrong', 'guard', 'cursor', 'buttons', 'view', 'paint', 'top', 'result', 'sounds', 'applied',
  'flags', 'meters', 'banner', 'minis', 'hud', 'notices', 'stage', 'pilot'];

interface ButtonPriv {
  id: string;
  x: number;
  y: number;
  w: number;
  h: number;
  t: unknown;
}

interface WordPriv {
  guardT: number;
  picker: { cursor: { shown: boolean; current(n: number): number } };
  buttons: readonly ButtonPriv[];
  view: unknown;
}

interface LetterPriv extends WordPriv {
  s: { picks: number[]; phase: string; sent: number };
  view: { text: { visible: boolean }; answer: { visible: boolean }; papers: unknown[] };
}

interface RumourPriv extends WordPriv {
  s: { order: number[]; placed: number[]; arrived: number; arriveT: number; mistakes: number; tried: number[] };
  wrong: { id: string; t: number } | null;
  wordedFor: boolean | null;
  view: { head: { visible: boolean }; wrongLine: { visible: boolean }; body: unknown; paper: unknown; notesTop: number };
}

interface StepPriv {
  phase: string;
  tries: number;
  outroT: number;
  pending: Effects | null;
  wordedFor: boolean | null;
  game: MiniGame | null;
  banner: { tone: string; subText: string; line: unknown; rect: unknown } | null;
}

interface ScenePrivate {
  runner: { current: Step | null; stop(): void };
  hud: { objective: unknown };
}

/** A PixelText's words (its spans' text joined). */
function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

type PaintInstr = { action: string; data: { style: { color: number; alpha: number }; path: { shapePath: { shapePrimitives: unknown[] } } } };

/**
 * The board's drawing as the game last had it painted (its `redraw`: the cursor, the time, the blinking piece, done), in
 * short: each instruction of the view's Graphics with shapes, `<colour in hex>:<Math.round(alpha * 1000)>` (a stroke
 * `s` first), the same ones in a row written once with `x<count>`, joined by `|`. The places are the buttons' and the
 * papers' (recorded on their own); what this adds is which colours and alphas the blink, the highlight and the slip
 * gave, button by button.
 */
function paintOf(g: Graphics): string {
  const out: string[] = [];
  let last = '';
  let n = 0;
  const flush = () => {
    if (n > 0) out.push(n > 1 ? `${last}x${n}` : last);
  };
  for (const ins of g.context.instructions as unknown as PaintInstr[]) {
    if (!ins.data.path.shapePath.shapePrimitives.length) continue;
    const tok = `${ins.action === 'stroke' ? 's' : ''}${ins.data.style.color.toString(16)}:${Math.round(ins.data.style.alpha * 1000)}`;
    if (tok === last) n++;
    else {
      flush();
      last = tok;
      n = 1;
    }
  }
  flush();
  return out.join('|');
}

const M = INPUT.TAP_MARGIN;

/** A point of button `b` (`where`). */
function pointOf(b: ButtonPriv, where: string): [number, number] {
  const mx = b.x + b.w / 2;
  const my = b.y + b.h / 2;
  switch (where) {
    case 'mid':
      return [mx, my];
    case 'left':
      return [b.x + 4, my];
    case 'third':
      return [b.x + b.w / 3, my];
    case 'under':
      return [b.x + b.w / 3 - 0.5, my];
    case 'besideL':
      return [b.x - M.X, my];
    case 'beyondL':
      return [b.x - M.X - 1, my];
    case 'besideR':
      return [b.x + b.w + M.X, my];
    case 'beyondR':
      return [b.x + b.w + M.X + 1, my];
    case 'above':
      return [mx, b.y - M.Y];
    case 'aboveOut':
      return [mx, b.y - M.Y - 1];
    case 'below':
      return [mx, b.y + b.h + 1];
    case 'gap2':
      return [mx, b.y + b.h + 2];
    case 'gap3':
      return [mx, b.y + b.h + 3];
  }
  throw new Error(`word_games dump: a point ${where}`);
}

function run(c: Run, sg: SceneGame): Fixture {
  const game = sv().game;
  const errors: string[] = [];
  const errorWas = console.error;
  console.error = (...args: unknown[]) => {
    errors.push(args.map(String).join(' '));
  };
  const touchWas = game.input.usingTouch;
  const results: string[] = [];
  const protos = { lu: LetterGame.prototype.update, ru: RumourGame.prototype.update };
  const wrap = (was: (dt: number, ctx: StoryScene) => string) =>
    function (this: MiniGame, dt: number, ctx: StoryScene) {
      const r = was.call(this, dt, ctx);
      results.push(r);
      return r;
    };
  LetterGame.prototype.update = wrap(protos.lu) as typeof protos.lu;
  RumourGame.prototype.update = wrap(protos.ru) as typeof protos.ru;
  try {
    return runCounted(c, sg, game, errors, results);
  } finally {
    console.error = errorWas;
    game.input.usingTouch = touchWas;
    delete (LetterGame.prototype as unknown as Record<string, unknown>).update;
    delete (RumourGame.prototype as unknown as Record<string, unknown>).update;
    if (LetterGame.prototype.update !== protos.lu || RumourGame.prototype.update !== protos.ru) {
      LetterGame.prototype.update = protos.lu;
      RumourGame.prototype.update = protos.ru;
    }
  }
}

function runCounted(c: Run, sg: SceneGame, game: Game, errors: string[], results: string[]): Fixture {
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
    scene.resize(c.w, c.h);
    const priv = scene as unknown as ScenePrivate;
    const applied: unknown[] = [];
    const applyWas = scene.apply.bind(scene);
    scene.apply = (fx: Effects) => {
      applied.push(enc(fx));
      applyWas(fx);
    };
    const notices: unknown[] = [];
    const noticeWas = scene.notice.bind(scene);
    scene.notice = (text: string, color?: string, delay = 0) => {
      notices.push([text, color ?? null, d(delay)]);
      noticeWas(text, color, delay);
    };
    const pilot = c.pilot ? new Autopilot({ choice: c.pilot.choice, skill: c.pilot.skill, ending: 'knight', seed: c.pilot.seed }) : null;
    const pilotPriv = pilot as unknown as { rngState: number; timers: Map<string, number> } | null;
    game.input.clearPending();
    game.input.override = null;
    game.input.usingTouch = c.touch;
    scene.pilot = pilot;
    const channels: Record<string, unknown[]> = Object.fromEntries(CHANNELS.map((n) => [n, []]));
    const last: Record<string, string> = {};
    const clock: unknown[] = [];
    const events: unknown[] = [];
    const record = (k: number, clockToo: boolean): void => {
      const cur = priv.runner.current;
      const st = miniSteps[0] as unknown as StepPriv;
      const g = st.game;
      let s: unknown = null;
      let wrong: unknown = null;
      let view: unknown = null;
      let arriveT: number | null = null;
      let wrongT: number | null = null;
      const wp = g as unknown as WordPriv | null;
      if (g instanceof LetterGame) {
        const p = g as unknown as LetterPriv;
        s = [p.s.picks.map(d), p.s.phase, d(p.s.sent)];
        view = [textOf(p.view.text), p.view.text.visible, textOf(p.view.answer), p.view.answer.visible, enc(p.view.papers)];
      } else if (g instanceof RumourGame) {
        const p = g as unknown as RumourPriv;
        s = [p.s.order.map(d), p.s.placed.map(d), d(p.s.arrived), d(p.s.mistakes), p.s.tried.map(d), p.wordedFor];
        wrong = p.wrong ? p.wrong.id : null;
        view = [textOf(p.view.head), p.view.head.visible, p.view.wrongLine.visible, textOf(p.view.body), enc(p.view.paper), d(p.view.notesTop)];
        arriveT = p.s.arriveT;
        wrongT = p.wrong ? p.wrong.t : null;
      }
      const b = st.banner;
      const top = g ? g.bannerTop(20) : null;
      const row: Record<string, unknown> = {
        draws: draws(),
        kind: cur ? cur.constructor.name : null,
        step: [st.phase, st.tries, st.pending ? enc(st.pending) : null, st.wordedFor],
        game: g ? [g.constructor.name, g.touch, d((g as unknown as { w: number }).w), d((g as unknown as { h: number }).h)] : null,
        s,
        wrong,
        guard: wp ? wp.guardT > 0 : null,
        cursor: wp ? [wp.picker.cursor.shown, wp.picker.cursor.current(wp.buttons.length)] : null,
        buttons: wp ? wp.buttons.map((q) => [q.id, d(q.x), d(q.y), d(q.w), d(q.h), textOf(q.t), (q.t as PixelText).style.color]) : null,
        view,
        paint: wp ? paintOf((wp.view as { g: Graphics }).g) : null,
        top: top === null ? null : d(top),
        result: results.length ? results.splice(0) : null,
        sounds: sounds.splice(0),
        applied: applied.splice(0),
        flags: enc(scene.state.flags),
        meters: enc(scene.state.meters),
        banner: b ? [b.tone, b.subText, textOf(b.line), enc(b.rect)] : null,
        minis: [...scene.metrics.minis],
        hud: textOf(priv.hud.objective),
        notices: notices.splice(0),
        stage: scene.stageLayer.visible,
        pilot: pilotPriv ? [pilotPriv.rngState, [...pilotPriv.timers.keys()]] : null,
      };
      let changed = false;
      for (const n of CHANNELS) {
        const text = JSON.stringify(row[n]);
        if (text === last[n]) continue;
        last[n] = text;
        channels[n]!.push([k, row[n]]);
        changed = true;
      }
      if (!clockToo && !changed) return;
      const values: unknown[] = [d(g ? g.time : 0), d(wp ? wp.guardT : 0), d(st.outroT), arriveT === null ? null : d(arriveT),
        wrongT === null ? null : d(wrongT)];
      if (pilotPriv) values.push(...[...pilotPriv.timers.values()].map(d));
      clock.push([k, values]);
    };
    /** The running word game's buttons. */
    const buttons = (): readonly ButtonPriv[] => {
      const g = (miniSteps[0] as unknown as StepPriv).game as unknown as WordPriv | null;
      return g ? g.buttons : [];
    };
    const tapAt = (k: number, x: number, y: number) => {
      game.input.pushTap(x, y);
      events.push([k, 'tap', d(x), d(y)]);
    };
    const apply = (k: number, e: Ev): void => {
      const [, kind, ...a] = e;
      const g = (miniSteps[0] as unknown as StepPriv).game;
      switch (kind) {
        case 'key':
          game.input.trigger(a[0] as 'action');
          events.push([k, 'key', a[0]]);
          return;
        case 'tap':
        case 'press': {
          const b = buttons().find((q) => q.id === a[0]);
          if (!b) return;
          const [x, y] = pointOf(b, a[1] as string);
          if (kind === 'tap') tapAt(k, x, y);
          else {
            game.input.pushPress(x, y);
            events.push([k, 'press', d(x), d(y)]);
          }
          return;
        }
        case 'tapAt':
          tapAt(k, a[0] as number, a[1] as number);
          return;
        case 'tapNext':
        case 'tapWrong': {
          if (!(g instanceof RumourGame)) return;
          const next = String((g as unknown as RumourPriv).s.placed.length);
          const b = kind === 'tapNext' ? buttons().find((q) => q.id === next) : buttons().filter((q) => q.id !== next)[(a[1] as number | undefined) ?? 0];
          if (!b) return;
          const [x, y] = pointOf(b, a[0] as string);
          tapAt(k, x, y);
          return;
        }
        case 'keyNext': {
          if (!(g instanceof RumourGame)) return;
          const p = g as unknown as RumourPriv;
          const list = p.buttons.map((q) => q.id);
          const target = list.indexOf(String(p.s.placed.length));
          if (target < 0) return;
          const lit = p.picker.cursor.current(list.length);
          const across = isLandscape((g as unknown as { w: number }).w, (g as unknown as { h: number }).h);
          let key: string;
          if (lit < 0) key = 'down';
          else if (lit !== target) key = lit < target ? (across ? 'right' : 'down') : across ? 'left' : 'up';
          else key = ['confirm', 'action', 'pee'][p.s.placed.length % 3]!;
          game.input.trigger(key as 'action');
          events.push([k, 'key', key]);
          return;
        }
        case 'touch':
          game.input.usingTouch = a[0] as boolean;
          events.push([k, 'touch', a[0]]);
          return;
        case 'resize':
          scene.resize(a[0] as number, a[1] as number);
          events.push([k, 'resize', a[0], a[1]]);
          return;
      }
      throw new Error(`word_games dump: event ${kind}`);
    };
    scene.enter();
    if (miniSteps.length !== 1) throw new Error(`word_games dump: ${c.name}: ${miniSteps.length} mini steps`);
    record(0, true);
    const evs = [...c.events];
    let k = 1;
    let doneAt = -1;
    let holdAt = -1;
    for (; k <= c.steps; k++) {
      for (const e of evs) if (e[0] === k) apply(k, e);
      game.input.update(DT);
      scene.update(DT);
      scene.render(1, DT);
      const st = miniSteps[0] as unknown as StepPriv;
      // The rough rumour turned during its end's hold, at steps after the hold began.
      if (holdAt < 0 && st.phase === 'outro') {
        holdAt = k;
        if (c.name === 'rumour_rough') for (const [dk, w, h] of HOLD_TURNS) evs.push([k + dk, 'resize', w, h]);
      }
      if (doneAt < 0 && priv.runner.current !== miniSteps[0]) doneAt = k;
      const end = doneAt >= 0 && k >= doneAt + 2;
      record(k, k % c.every === 0 || end || k === c.steps);
      if (end) break;
    }
    const steps = Math.min(k, c.steps);
    priv.runner.stop();
    record(steps + 1, true);
    const out = {
      spec: {
        game: c.game,
        id: sg.id,
        number: sg.number,
        title: sg.title,
        stage: c.stage,
        w: c.w,
        h: c.h,
        seed: c.seed,
        touch: c.touch,
        pilot: c.pilot ? enc(c.pilot) : null,
      },
      o: enc(sg.o),
      opts: enc(sg.opts),
      bank: environmentArtBank(),
      every: c.every,
      steps,
      doneAt,
      events,
      channels,
      clock,
      fired,
      errors: [...errors],
    };
    scene.exit();
    audio.play = playWas;
    game.input.clearPending();
    game.input.override = null;
    if (errors.length) throw new Error(`word_games dump: ${c.name}: the TS logged ${errors.join(' | ')}`);
    if (doneAt < 0) throw new Error(`word_games dump: ${c.name}: the game never ended`);
    return fixture(AREA, `run_${c.name}`, SRC, out);
  });
}

export async function dump(): Promise<Fixture[]> {
  await ensureCharacters(['zampano', 'zampanoKnight'] as CharacterKey[]);
  const games = { letter: sceneGame('letter'), rumour: sceneGame('rumour') };
  return [scenes(), pilotCases(), edges(), ...[...SCRIPTED, ...pilotRuns()].map((c) => run(c, games[c.game]))];
}
