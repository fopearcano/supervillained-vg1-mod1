/**
 * The beat games as the scenes play them (src/story/minigames/rhythm.ts: RhythmGame, `parade`, `rowing`;
 * godot/src/story/minigames/rhythm.gd, class RhythmGame; godot/tests/unit/test_rhythm.gd), computed in the harness's
 * Chromium on the booted game, as minigame_frame.dump.ts and action_games.dump.ts do: a StoryScene made over `__sv.game`
 * with a test chapter of level 4 (the sub-level's id and title as the real chapter's: 4.1 Veni Creator, 4.3 Rumours on
 * deck) and its one sub-level, resized to the run's view and entered by hand (never pushed), its script [stage('ship',
 * [], { at: '4' }) (or none), mini(parade | rowing, the real chapter's options), END card] built with the real
 * factories, the game's difficulty set for the run (and put back). The beat sounds are the engine's (StoryFlow added
 * them at the boot); the audio is the page's engine with its `play` written down and answered with a voice that writes
 * down its `stop()` (the harness has no AudioContext: the real `play` gives null, so a voice is what a phone's engine
 * hands back). Math.random is the harness's stream seeded with the run's seed and counted (MiniGameStep draws once to
 * seed each try's own Rng).
 *
 * Each run steps the scene as the game's loop does: the run's schedule fired first (each entry once, in the order
 * written: a beat entry [try, beat, offset, op, ...] when the running game is that try, still playing, and its clock
 * plus one step reaches beatAt(cfg, beat) + offset, as tests/rhythm.test.ts presses in `listen`; a choice entry
 * ['choice', n, steps, op, ...] that many steps after the n-th TRY AGAIN / GO ON choice showed; an outro entry the same
 * after the n-th game's end began its hold; a step entry ['step', k, op, ...] at step k), its ops: ["key", action] (`input.trigger`), ["press", x, y] (`input.pushPress`, a finger
 * going down), ["release", x, y] (`input.pushRelease`, a finger lifting: no press), ["tapButton", id] (`input.pushTap`
 * at the middle of the choice's button, resolved here and recorded as a tap at those coordinates), ["touch", bool],
 * ["resize", w, h], ["notice", text]; then `game.input.update(1/60)`, `scene.update(1/60)`, `scene.render(1, 1/60)`.
 * A run with a `pilot` is played by an Autopilot ({ choice: 'first', skill, ending: 'knight', seed }: `scene.pilot`).
 * A run stops two steps after its `mini()` step is done (the END card running), or at its `steps`; then step STEPS + 1
 * is recorded after `runner.stop()` (what StoryScene.exit does first: a mini step still running settles and clears).
 *
 * The runs (each at its difficulty): `parade_keys_knight` (every key on its beat, two in a step, one in the count-in,
 * TOO EARLY and its correction, a bounce, one press too many, a beat it costs pressed, TOO LATE twice, past the last
 * beat's half; a notice over the title: won, the hold, the END card); `parade_fingers_squire` (a touch player, played as
 * Sbrimbrulon: fingers anywhere, a lift, a mash, turned sideways and back: lost; taps on TRY AGAIN dropped during the
 * wait, then one that picks it; the second game won by fingers); `parade_keys_crusader` (keys off the window: lost; TRY
 * AGAIN by the keys (a confirm dropped, one that lights, one that picks); lost again; GO ON by two arrows and a confirm);
 * `rowing_keys_knight` (won by every key, early, late, extra; turned during the hold); `rowing_fingers_crusader` (no
 * stage: a steady mash, lost; GO ON by a tap); `rowing_mixed_squire` (keys, then a finger: the input switched; late
 * ones; won); two test games made with RhythmGame's constructor in 4.1's place: `bare_keys_knight` (BARE_RHYTHM: none
 * of the optional options; a hit, a beat let go, TOO EARLY, one too many, a late one: lost; GO ON by the arrows) and
 * `blank_fingers_squire` (BLANK_RHYTHM: empty lines, the rowing's music, no figure; sideways, by fingers: won); and the
 * autopilot: `pilot_<game>_<difficulty>` at skill 0.7 for each difficulty and both games, and
 * `pilot_<game>_clumsy` at skill 0 on CRUSADER (seeds where the first game is lost: TRY AGAIN, then the second's end).
 *
 * Per run, `run_<name>.json`: the spec (game, id, title, number, stage, playAs, view, difficulty, seed, touch, pilot),
 * the mini step's options, the art bank, `steps` (the last step run), `doneAt` (the step the mini step was done, -1:
 * never), `events` (the schedule as fired: [step, op, ...args], buttons resolved to coordinates); `channels`, the
 * discrete record, one list per channel (CHANNELS), each value written only when it changes ([step, value], from step
 * 0, the state after enter, to STEPS + 1): `draws` (so far), `kind` (the running step's TS class name), `step` (the mini
 * step's [phase, tries, pending effects, the banner [tone, subText, line's words] or null, the choice [live, shown,
 * buttons [id, x, y, w, h]] or null]), `game` ([kind, the games made, touch, w, h, noticesBottom, retry, hidesPlayer,
 * hushMusic, objective, keyObjective, ending] or null), `s` (the game's discrete state: [hits, marks, clicked, ended,
 * the beats pressed (firstAt not null), feedbackText, the voices held [key, its id or null]]), `result` (what the
 * game's update returned this step, null when it did not run), `paints` (each frame handed to the view this step:
 * [countIn, need, hits, marks, status, touch, noticesBottom, interval, its time is the state's, its hitAt is the
 * state's array]), `figure` (setFigure's [skin, pose] this step), `audio` (this step's plays and stops in order:
 * ["play", name, volume, always, id] (an absent option null), ["stop", id]), `hud` (the objective's words), `minis`,
 * `meters`, `stage` (the stage layer shown), `offStage` (the stage's player, null with none), `notices` ([noticesBottom,
 * their words]), `input` (usingTouch); `near`, the continuous record compared within 1e-6 (README, section 6), written
 * as it changes: `rates` (this step's plays' rate options, null when absent), `times` ([hitAt, firstAt, feedbackUntil]
 * of the game), `plan` (the autopilot's press times, null before its first pilot call, [] for a run without one);
 * `run_<name>_cont.bin` (little-endian float64, 4 a step from step 0 to STEPS + 1: the game's time (NaN with none), the
 * mini step's outroT, the choice's t (NaN with none), metrics.miniTime); `fired`, `pilotNext` (the autopilot's next
 * random after the run, or null), `errors` (none).
 *
 * `options`: PARADE_RHYTHM, ROWING_RHYTHM, BARE_RHYTHM and BLANK_RHYTHM (their keys in order, the score as [at, voice,
 * pitch, volume]), rhythmStatuses of the four, RHYTHM_EARLY / LATE / EXTRA, and what parade(), rowing() and the two test
 * games are made with (objective, keyObjective, ending, retry, hidesPlayer, hushMusic, hidesStage, outro, time, and the
 * view's words: its title and each cue's).
 */
import { findSubLevel } from '../../../src/content/campaign/chapters';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StoryHooks } from '../../../src/story/engine/storyScene';
import { mini, type MiniGame } from '../../../src/story/minigames/miniGame';
import {
  PARADE_RHYTHM,
  parade,
  RHYTHM_EARLY,
  RHYTHM_EXTRA,
  RHYTHM_LATE,
  RhythmGame,
  ROWING_RHYTHM,
  rhythmStatuses,
  rowing,
  type RhythmOptions,
} from '../../../src/story/minigames/rhythm';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { card } from '../../../src/story/steps/card';
import { stage } from '../../../src/story/steps/stage';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { ROWING_CALL, type ScoreNote } from '../../../src/systems/story/beatScore';
import { beatAt, type RhythmConfig, type RhythmState } from '../../../src/systems/story/rhythm';
import { RhythmView, type RhythmFrame } from '../../../src/ui/minigames/rhythmView';
import { binary, d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'rhythm_game';
const SRC = 'src/story/minigames/rhythm.ts';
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

/** The two games of the scenes, and two test games made with RhythmGame's constructor (BARE, BLANK: below). */
type GameName = 'parade' | 'rowing' | 'bare' | 'blank';

const SCENE_OF: Record<'parade' | 'rowing', string> = { parade: '4.1', rowing: '4.3' };

/**
 * A beat game with none of the optional options (no cue, hit, miss, score or figure: RAISE on the cues, ON THE BEAT!
 * and OFF BEAT, the clicks alone, nobody on the board), with numbers of its own; played in 4.1's place.
 */
const BARE_RHYTHM: RhythmOptions = {
  beats: 6,
  bpm: 90,
  need: 4,
  title: 'A BARE GAME',
  objective: 'PRESS ON THE BEAT',
  won: 'WON AS ONE',
  lost: 'LOST ALL THE SAME',
};

/** The same with empty lines (`??` keeps an empty text: no RAISE, no ON THE BEAT!), the rowing's music and no figure. */
const BLANK_RHYTHM: RhythmOptions = { ...BARE_RHYTHM, cue: '', hit: '', miss: '', score: ROWING_CALL };

/** A game of `name` as the run's factory makes it. */
function makeGame(name: GameName): RhythmGame {
  if (name === 'parade') return parade();
  if (name === 'rowing') return rowing();
  return new RhythmGame(name === 'bare' ? BARE_RHYTHM : BLANK_RHYTHM);
}

/** The words a game's view shows: its title and each cue's. */
function viewWords(g: RhythmGame): unknown {
  const v = (g as unknown as { view: { title: unknown; cues: unknown[] } }).view;
  return [textOf(v.title), v.cues.map(textOf)];
}

interface MiniStepPriv {
  play?: string;
  factory?: () => MiniGame;
  options?: Record<string, unknown>;
}

interface SceneGame {
  id: string;
  number: number;
  title: string;
  opts: Record<string, unknown>;
}

/** The beat game a sub-level's script plays, with the step's options (the real chapter's). */
function sceneGame(id: string, factory: () => RhythmGame): SceneGame {
  const found = findSubLevel(id);
  if (!found) throw new Error(`rhythm_game dump: no sub-level ${id}`);
  const sub = found.chapter.subLevels[found.index]!;
  const steps = sub.script() as unknown as MiniStepPriv[];
  const hits = steps.filter((st) => st.play === 'mini' && st.factory === factory);
  if (hits.length !== 1) throw new Error(`rhythm_game dump: ${id} plays ${hits.length} of its beat game`);
  return { id, number: found.chapter.number, title: sub.title, opts: hits[0]!.options ?? {} };
}

const scoreOf = (s: readonly ScoreNote[] | undefined) => (s ? s.map((n) => [d(n.at), n.voice, d(n.pitch), d(n.volume)]) : null);

function optionsOf(o: RhythmOptions): unknown {
  return Object.fromEntries(Object.entries(o).map(([k, v]) => [k, k === 'score' ? scoreOf(v as ScoreNote[]) : enc(v)]));
}

function options(): Fixture {
  const made = ([parade(), rowing(), new RhythmGame(BARE_RHYTHM), new RhythmGame(BLANK_RHYTHM)] as RhythmGame[]).map((g) => ({
    kind: g.constructor.name,
    objective: g.objective,
    keyObjective: g.keyObjective,
    ending: enc(g.ending),
    retry: g.retry,
    hidesPlayer: g.hidesPlayer,
    hidesStage: g.hidesStage,
    hushMusic: g.hushMusic,
    outro: d(g.outro),
    time: d(g.time),
    // A fresh game each call (TRY AGAIN starts from the count-in).
    fresh: parade() !== parade(),
    view: viewWords(g),
  }));
  return fixture(AREA, 'options', SRC, {
    parade: optionsOf(PARADE_RHYTHM),
    rowing: optionsOf(ROWING_RHYTHM),
    bare: optionsOf(BARE_RHYTHM),
    blank: optionsOf(BLANK_RHYTHM),
    statuses: [rhythmStatuses(PARADE_RHYTHM), rhythmStatuses(ROWING_RHYTHM), rhythmStatuses(BARE_RHYTHM), rhythmStatuses(BLANK_RHYTHM)],
    lines: [RHYTHM_EARLY, RHYTHM_LATE, RHYTHM_EXTRA],
    made,
  });
}

// ------------------------------------------------------------------ the runs

/** An op of the schedule: [op, ...args]. */
type Op = [string, ...unknown[]];
/** When an op fires: a beat of a try ([try, beat, offset]), steps after a choice showed, or a step. */
type Entry =
  | { at: 'beat'; tryN: number; beat: number; off: number; op: Op }
  | { at: 'choice'; n: number; after: number; op: Op }
  | { at: 'outro'; n: number; after: number; op: Op }
  | { at: 'step'; k: number; op: Op };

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
  pilot: { skill: number; seed: number } | null;
  steps: number;
  schedule: Entry[];
}

const beat = (tryN: number, b: number, off: number, ...op: Op): Entry => ({ at: 'beat', tryN, beat: b, off, op });
const afterChoice = (n: number, after: number, ...op: Op): Entry => ({ at: 'choice', n, after, op });
const afterOutro = (n: number, after: number, ...op: Op): Entry => ({ at: 'outro', n, after, op });

/** The parade by keys at KNIGHT: every key, early, a bounce, one too many, late, the count-in; won. */
function paradeKeys(): Entry[] {
  return [
    beat(1, -1, 0, 'key', 'confirm'),
    beat(1, 0, 0, 'key', 'confirm'),
    beat(1, 1, 0.05, 'key', 'action'),
    beat(1, 2, -0.05, 'key', 'pee'),
    beat(1, 2, 0.4, 'notice', 'A NOTICE OVER THE TITLE'),
    beat(1, 3, 0, 'key', 'up'),
    beat(1, 3, 0, 'key', 'confirm'),
    beat(1, 4, 0.1, 'key', 'left'),
    beat(1, 5, -0.1, 'key', 'right'),
    beat(1, 6, -0.25, 'key', 'confirm'),
    beat(1, 6, 0, 'key', 'confirm'),
    beat(1, 7, 0, 'key', 'confirm'),
    beat(1, 7, 0.05, 'key', 'pee'),
    beat(1, 7, 0.15, 'key', 'confirm'),
    beat(1, 8, 0, 'key', 'confirm'),
    beat(1, 9, 0.02, 'key', 'action'),
    beat(1, 10, 0.3, 'key', 'confirm'),
    beat(1, 11, 0, 'key', 'confirm'),
    beat(1, 11, 0.3, 'key', 'up'),
    beat(1, 11, 0.6, 'key', 'confirm'),
    afterOutro(1, 20, 'notice', 'IN THE HOLD'),
  ];
}

/** The parade by fingers at SQUIRE: a lift, a mash, turned; lost; TRY AGAIN by taps; won by fingers. */
function paradeFingers(): Entry[] {
  const out: Entry[] = [
    beat(1, -1.5, 0, 'press', 60, 300),
    beat(1, 0, 0, 'press', 108, 10),
    beat(1, 1, -0.05, 'release', 108, 10),
    beat(1, 1, 0.1, 'press', 200, 390),
    beat(1, 2, 0, 'press', 5, 200),
    beat(1, 2, 0, 'press', 150, 150),
  ];
  // A mash, a press every 0.2 s from beat 3 to past the last.
  for (let t = 0; t < 8.4; t += 0.2) out.push(beat(1, 3, t, 'press', 20 + ((t * 100) % 170), 50 + ((t * 300) % 300)));
  out.push(beat(1, 5, 0.5, 'resize', 430, 200));
  out.push(beat(1, 9, 0.5, 'resize', 216, 400));
  // The banner alone: taps dropped; then TRY AGAIN.
  out.push(afterChoice(1, 30, 'tapButton', 'retry'));
  out.push(afterChoice(1, 100, 'tapButton', 'on'));
  out.push(afterChoice(1, 110, 'tapButton', 'retry'));
  // The second game: fingers on the beats, off a little either way.
  const offs = [0, 0.1, -0.1, 0.2, -0.2, 0.05, 0, 0.15, -0.15, 0.22, 0, -0.05];
  for (let k = 0; k < 12; k++) out.push(beat(2, k, offs[k]!, 'press', (k * 37) % 216, (k * 71) % 400));
  out.push(beat(2, 4, 0.3, 'release', 30, 30));
  return out;
}

/** The parade by keys at CRUSADER: off the window, lost; TRY AGAIN by keys; lost again; GO ON by the arrows. */
function paradeCrusader(): Entry[] {
  const out: Entry[] = [];
  const offs = [0, 0.15, -0.15, 0.1, -0.14, 0.13, 0, 0.2, -0.2, 0.05, 0.16, -0.13];
  for (let k = 0; k < 12; k++) out.push(beat(1, k, offs[k]!, 'key', ['confirm', 'action', 'pee', 'up', 'left', 'right'][k % 6]!));
  out.push(afterChoice(1, 50, 'key', 'confirm'));
  out.push(afterChoice(1, 110, 'key', 'confirm'));
  out.push(afterChoice(1, 116, 'key', 'confirm'));
  for (let k = 0; k < 6; k++) out.push(beat(2, k, 0, 'key', 'confirm'));
  out.push(afterChoice(2, 110, 'key', 'right'));
  out.push(afterChoice(2, 113, 'key', 'right'));
  out.push(afterChoice(2, 116, 'key', 'confirm'));
  return out;
}

/** The rowing by keys at KNIGHT: every key, early, late, extra; won; turned during the hold. */
function rowingKeys(): Entry[] {
  return [
    beat(1, 0, 0.1, 'key', 'right'),
    beat(1, 1, -0.1, 'key', 'left'),
    beat(1, 2, 0, 'key', 'up'),
    beat(1, 3, -0.3, 'key', 'pee'),
    beat(1, 4, 0, 'key', 'action'),
    beat(1, 4, 0.2, 'key', 'confirm'),
    beat(1, 5, 0.4, 'key', 'confirm'),
    beat(1, 6, 0.17, 'key', 'confirm'),
    beat(1, 7, -0.17, 'key', 'confirm'),
    beat(1, 8, 0, 'key', 'confirm'),
    beat(1, 9, 0, 'key', 'confirm'),
    beat(1, 10, 0, 'key', 'confirm'),
    beat(1, 11, 0.01, 'key', 'confirm'),
    afterOutro(1, 10, 'resize', 430, 200),
    afterOutro(1, 40, 'resize', 216, 400),
  ];
}

/** The rowing by fingers at CRUSADER, no stage: a steady mash, lost; GO ON by a tap. */
function rowingFingers(): Entry[] {
  const out: Entry[] = [];
  for (let t = -2; t < 11; t += 0.37) out.push(beat(1, 0, t, 'press', 108, 300));
  out.push(afterChoice(1, 104, 'tapButton', 'on'));
  return out;
}

/** The rowing at SQUIRE: keys, then a finger (the input switched to touch), late ones; won. */
function rowingMixed(): Entry[] {
  return [
    beat(1, 0, 0, 'key', 'confirm'),
    beat(1, 1, 0.2, 'key', 'confirm'),
    beat(1, 2, 0.25, 'key', 'confirm'),
    beat(1, 3, 0, 'key', 'confirm'),
    beat(1, 3, 0.5, 'touch', true),
    beat(1, 4, 0, 'press', 50, 50),
    beat(1, 5, -0.2, 'press', 60, 60),
    beat(1, 6, 0.35, 'press', 70, 70),
    beat(1, 6, 0.5, 'press', 80, 80),
    beat(1, 7, 0, 'press', 90, 90),
    beat(1, 8, 0, 'press', 100, 100),
    beat(1, 9, 0, 'key', 'confirm'),
    beat(1, 10, 0, 'press', 110, 110),
    beat(1, 11, 0, 'press', 120, 120),
  ];
}

/** The bare game by keys at KNIGHT: a hit, a beat let go, TOO EARLY, one press too many, a late one; lost; GO ON by the arrows. */
function bareKeys(): Entry[] {
  return [
    beat(1, 0, 0, 'key', 'confirm'),
    beat(1, 2, -0.3, 'key', 'action'),
    beat(1, 3, 0, 'key', 'up'),
    beat(1, 3, 0.25, 'key', 'confirm'),
    beat(1, 4, 0.4, 'key', 'pee'),
    beat(1, 5, 0, 'key', 'right'),
    afterChoice(1, 110, 'key', 'right'),
    afterChoice(1, 113, 'key', 'right'),
    afterChoice(1, 116, 'key', 'confirm'),
  ];
}

/** The blank game by fingers at SQUIRE, sideways: hits and a beat let go (their lines empty), the rowing's call; won. */
function blankFingers(): Entry[] {
  return [
    beat(1, 0, 0, 'press', 300, 100),
    beat(1, 1, 0.1, 'press', 40, 40),
    beat(1, 3, -0.05, 'press', 420, 190),
    beat(1, 3, 0.3, 'press', 420, 190),
    beat(1, 4, 0, 'press', 200, 20),
    beat(1, 5, 0.02, 'press', 10, 150),
  ];
}

const SCRIPTED: Run[] = [
  { name: 'parade_keys_knight', game: 'parade', stage: 'ship', playAs: 'zampano', w: 216, h: 400, difficulty: 'knight', seed: 701, touch: false, pilot: null, steps: 1400, schedule: paradeKeys() },
  { name: 'parade_fingers_squire', game: 'parade', stage: 'ship', playAs: 'sbrimbrulon', w: 216, h: 400, difficulty: 'squire', seed: 702, touch: true, pilot: null, steps: 2600, schedule: paradeFingers() },
  { name: 'parade_keys_crusader', game: 'parade', stage: 'ship', playAs: 'zampano', w: 200, h: 430, difficulty: 'crusader', seed: 703, touch: false, pilot: null, steps: 2600, schedule: paradeCrusader() },
  { name: 'rowing_keys_knight', game: 'rowing', stage: 'ship', playAs: 'zampano', w: 216, h: 400, difficulty: 'knight', seed: 704, touch: false, pilot: null, steps: 1400, schedule: rowingKeys() },
  { name: 'rowing_fingers_crusader', game: 'rowing', stage: null, playAs: 'zampano', w: 430, h: 200, difficulty: 'crusader', seed: 705, touch: true, pilot: null, steps: 1400, schedule: rowingFingers() },
  { name: 'rowing_mixed_squire', game: 'rowing', stage: 'ship', playAs: 'zampano', w: 216, h: 400, difficulty: 'squire', seed: 706, touch: false, pilot: null, steps: 1400, schedule: rowingMixed() },
  { name: 'bare_keys_knight', game: 'bare', stage: 'ship', playAs: 'zampano', w: 216, h: 400, difficulty: 'knight', seed: 707, touch: false, pilot: null, steps: 1400, schedule: bareKeys() },
  { name: 'blank_fingers_squire', game: 'blank', stage: 'ship', playAs: 'zampano', w: 430, h: 200, difficulty: 'squire', seed: 708, touch: true, pilot: null, steps: 1400, schedule: blankFingers() },
];

/**
 * The autopilot's seeds at skill 0 on CRUSADER: the first game lost (TRY AGAIN), for each game (found by
 * PILOT_SEARCH, kept here so a dump plays no more than it records).
 */
const CLUMSY_SEED: Record<'parade' | 'rowing', number> = { parade: 2, rowing: 1 };
const PILOT_SEARCH = 0;
/** What the search found (its own fixture, `search`: the page's console is not the terminal's). */
const searchLog: string[] = [];

function pilotRuns(): Run[] {
  const out: Run[] = [];
  let n = 0;
  for (const game of ['parade', 'rowing'] as const) {
    for (const difficulty of ['squire', 'knight', 'crusader'] as const) {
      out.push({
        name: `pilot_${game}_${difficulty}`, game, stage: 'ship', playAs: 'zampano', w: n % 2 ? 430 : 216, h: n % 2 ? 200 : 400, difficulty,
        seed: 720 + n, touch: false, pilot: { skill: 0.7, seed: 1 + n }, steps: 1400, schedule: [],
      });
      n++;
    }
    out.push({
      name: `pilot_${game}_clumsy`, game, stage: 'ship', playAs: 'zampano', w: 216, h: 400, difficulty: 'crusader',
      seed: 740 + n, touch: false, pilot: { skill: 0, seed: CLUMSY_SEED[game] }, steps: 2800, schedule: [],
    });
  }
  return out;
}

// ------------------------------------------------------------------ recording

const CHANNELS = ['draws', 'kind', 'step', 'game', 's', 'result', 'paints', 'figure', 'audio', 'hud', 'minis', 'meters', 'stage', 'offStage',
  'notices', 'input'];
const NEAR = ['rates', 'times', 'plan'];

interface MiniStepState {
  game: MiniGame | null;
  banner: { tone: string; subText: string; line: unknown } | null;
  choice: { t: number; live: boolean; view: { visible: boolean }; buttons: readonly { id: string; x: number; y: number; w: number; h: number }[] } | null;
  phase: string;
  tries: number;
  outroT: number;
  pending: unknown;
}

interface GamePriv {
  s: RhythmState;
  cfg: RhythmConfig;
  feedbackText: string;
  feedbackUntil: number;
  plan: Array<{ at: number; done: boolean }> | null;
  voices: Partial<Record<'chant' | 'drone', unknown>>;
  w: number;
  h: number;
}

/** A PixelText's words (its spans' text joined). */
function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

interface Logged {
  paints: Array<{ f: RhythmFrame; s: RhythmState | null }>;
  figures: unknown[];
  results: string[];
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
  const logged: Logged = { paints: [], figures: [], results: [] };
  // The game drawing now (its state read with each frame it hands the view).
  let current: RhythmGame | null = null;
  const protos = { draw: RhythmView.prototype.draw, setFigure: RhythmView.prototype.setFigure, update: RhythmGame.prototype.update };
  RhythmView.prototype.draw = function (f: RhythmFrame) {
    logged.paints.push({ f, s: current ? (current as unknown as GamePriv).s : null });
    protos.draw.call(this, f);
  };
  RhythmView.prototype.setFigure = function (skin, pose) {
    logged.figures.push([skin, pose]);
    protos.setFigure.call(this, skin, pose);
  };
  RhythmGame.prototype.update = function (this: RhythmGame, dt: number, ctx: StoryScene) {
    current = this;
    const r = protos.update.call(this, dt, ctx);
    logged.results.push(r);
    return r;
  };
  try {
    return runCounted(c, sg, game, errors, logged, (g) => {
      current = g;
    });
  } finally {
    console.error = errorWas;
    game.difficulty = difficultyWas;
    game.input.usingTouch = touchWas;
    RhythmView.prototype.draw = protos.draw;
    RhythmView.prototype.setFigure = protos.setFigure;
    RhythmGame.prototype.update = protos.update;
  }
}

function runCounted(c: Run, sg: SceneGame, game: Game, errors: string[], logged: Logged, drawing: (g: RhythmGame | null) => void): Fixture[] {
  return counted(c.seed, (draws) => {
    // The audio: every play written down and answered with a voice that writes down its stop.
    const audioLog: unknown[] = [];
    const rates: unknown[] = [];
    const audio = game.audio;
    const playWas = audio.play;
    let nextId = 0;
    audio.play = ((name: string, opts?: { volume?: number; rate?: number; always?: boolean }) => {
      (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
      const id = nextId++;
      audioLog.push(['play', name, opts?.volume === undefined ? null : d(opts.volume), opts?.always ?? null, id]);
      rates.push(opts?.rate === undefined ? null : d(opts.rate));
      return { id, stop: () => audioLog.push(['stop', id]) };
    }) as typeof audio.play;
    const state = newCampaign();
    const fired: string[] = [];
    const miniSteps: Step[] = [];
    const made: RhythmGame[] = [];
    const END = card('OVER', 'THE GAME IS OVER', { seconds: 0.5 });
    const factory = (): MiniGame => {
      const g = makeGame(c.game);
      made.push(g);
      drawing(g);
      return g;
    };
    const sub: SubLevelDef = {
      id: sg.id,
      title: sg.title,
      happens: 'A TEST.',
      source: 'ADAPTATION',
      script: () => {
        const m = mini(factory, sg.opts as never);
        miniSteps.push(m);
        return [...(c.stage ? [stage(c.stage as never, [], { at: '4' })] : []), m, END];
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
    const pilot = c.pilot ? new Autopilot({ choice: 'first', skill: c.pilot.skill, ending: 'knight', seed: c.pilot.seed }) : null;
    game.input.clearPending();
    game.input.override = null;
    game.input.usingTouch = c.touch;
    scene.pilot = pilot;
    const priv = scene as unknown as { runner: { current: Step | null; stop(): void }; notices: { items: readonly { words: string }[] }; hud: { objective: unknown } };
    const runner = priv.runner;
    const channels: Record<string, unknown[]> = Object.fromEntries([...CHANNELS, ...NEAR].map((n) => [n, []]));
    const last: Record<string, string> = {};
    const cont: number[] = [];
    const record = (k: number): void => {
      const cur = runner.current;
      const ms = miniSteps[0] as unknown as MiniStepState;
      const g = ms.game as RhythmGame | null;
      const p = g as unknown as GamePriv | null;
      const b = ms.banner;
      const ch = ms.choice;
      const world = scene.world;
      const paints = logged.paints.splice(0);
      const ran = logged.results.splice(0);
      const row: Record<string, unknown> = {
        draws: draws(),
        kind: cur ? cur.constructor.name : null,
        step: [ms.phase, ms.tries, enc(ms.pending), b ? [b.tone, b.subText, textOf(b.line)] : null,
          ch ? [ch.live, ch.view.visible, ch.buttons.map((q) => [q.id, d(q.x), d(q.y), d(q.w), d(q.h)])] : null],
        game: g && p ? [g.constructor.name, made.length, g.touch, d(p.w), d(p.h), d(g.noticesBottom), g.retry, g.hidesPlayer, g.hushMusic,
          g.objective, g.keyObjective, enc(g.ending)] : null,
        s: p ? [d(p.s.hits), [...p.s.marks], d(p.s.clicked), p.s.ended, p.s.firstAt.map((x) => x !== null), p.feedbackText,
          Object.entries(p.voices).map(([key, v]) => [key, v ? (v as { id: number }).id : null])] : null,
        result: ran.length ? ran : null,
        paints: paints.map(({ f, s }) => [d(f.countIn), d(f.need), d(f.hits), [...f.marks], f.status, f.touch, d(f.noticesBottom), d(f.interval),
          s !== null && f.time === s.time, s !== null && f.hitAt === s.hitAt]),
        figure: logged.figures.splice(0),
        audio: audioLog.splice(0),
        hud: textOf(priv.hud.objective),
        minis: [...scene.metrics.minis],
        meters: enc(scene.state.meters),
        stage: scene.stageLayer.visible,
        offStage: world ? world.player.offStage : null,
        notices: [d(scene.noticesBottom), priv.notices.items.map((n) => n.words)],
        input: game.input.usingTouch,
        rates: rates.splice(0),
        times: p ? [p.s.hitAt.map(d), p.s.firstAt.map((x) => (x === null ? null : d(x))), d(p.feedbackUntil)] : null,
        plan: p && p.plan ? p.plan.map((q) => d(q.at)) : null,
      };
      for (const n of [...CHANNELS, ...NEAR]) {
        // (A step with no plays keeps the rates written last: they belong to the plays.)
        if (n === 'rates' && (row.rates as unknown[]).length === 0) continue;
        const text = JSON.stringify(row[n]);
        if (text === last[n]) continue;
        last[n] = text;
        channels[n]!.push([k, row[n]]);
      }
      cont.push(g ? g.time : NaN, ms.outroT, ch ? ch.t : NaN, scene.metrics.miniTime);
    };
    scene.enter();
    if (miniSteps.length !== 1) throw new Error(`rhythm_game dump: ${c.name}: ${miniSteps.length} mini steps`);
    record(0);
    const events: unknown[] = [];
    const firedAt = c.schedule.map(() => false);
    /** The step each choice showed at (the n-th choice: index n - 1). */
    const choiceAt: number[] = [];
    /** The step each end's hold started at (the n-th: index n - 1). */
    const outroAt: number[] = [];
    let k = 1;
    let doneAt = -1;
    for (; k <= c.steps; k++) {
      const ms = miniSteps[0] as unknown as MiniStepState;
      for (let i = 0; i < c.schedule.length; i++) {
        if (firedAt[i]) continue;
        const e = c.schedule[i]!;
        let now = false;
        if (e.at === 'step') now = e.k === k;
        else if (e.at === 'choice') now = choiceAt.length >= e.n && k === choiceAt[e.n - 1]! + e.after;
        else if (e.at === 'outro') now = outroAt.length >= e.n && k === outroAt[e.n - 1]! + e.after;
        else {
          const g = ms.game as RhythmGame | null;
          if (g && ms.phase === 'play' && made.length === e.tryN) {
            const cfg = (g as unknown as GamePriv).cfg;
            now = g.time + DT >= beatAt(cfg, e.beat) + e.off;
          }
        }
        if (!now) continue;
        firedAt[i] = true;
        const [op, ...a] = e.op;
        if (op === 'key') {
          game.input.trigger(a[0] as 'action');
          events.push([k, 'key', a[0]]);
        } else if (op === 'press') {
          game.input.pushPress(a[0] as number, a[1] as number);
          events.push([k, 'press', d(a[0] as number), d(a[1] as number)]);
        } else if (op === 'release') {
          game.input.pushRelease(a[0] as number, a[1] as number);
          events.push([k, 'release', d(a[0] as number), d(a[1] as number)]);
        } else if (op === 'tapButton') {
          const q = ms.choice?.buttons.find((x) => x.id === a[0]);
          if (!q) throw new Error(`rhythm_game dump: ${c.name}: no button ${a[0] as string} to tap at step ${k}`);
          const x = q.x + q.w / 2;
          const y = q.y + q.h / 2;
          game.input.pushTap(x, y);
          events.push([k, 'tap', d(x), d(y)]);
        } else if (op === 'touch') {
          game.input.usingTouch = a[0] as boolean;
          events.push([k, 'touch', a[0]]);
        } else if (op === 'resize') {
          scene.resize(a[0] as number, a[1] as number);
          events.push([k, 'resize', a[0], a[1]]);
        } else if (op === 'notice') {
          scene.notice(a[0] as string);
          events.push([k, 'notice', a[0]]);
        } else throw new Error(`rhythm_game dump: op ${op}`);
      }
      game.input.update(DT);
      scene.update(DT);
      scene.render(1, DT);
      const after = miniSteps[0] as unknown as MiniStepState;
      if (after.phase === 'choice' && choiceAt.length < after.tries) choiceAt.push(k);
      if (after.phase === 'outro' && outroAt.length < after.tries) outroAt.push(k);
      if (doneAt < 0 && runner.current !== miniSteps[0]) doneAt = k;
      record(k);
      if (doneAt >= 0 && k >= doneAt + 2) break;
    }
    const steps = Math.min(k, c.steps);
    if (!PILOT_SEARCH && firedAt.some((f) => !f)) throw new Error(`rhythm_game dump: ${c.name}: an entry of the schedule never fired`);
    // What a scene's exit does first (StoryScene.exit: `runner.stop()`): a mini step still running settles and clears.
    drawing(null);
    runner.stop();
    record(steps + 1);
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
      },
      opts: enc(sg.opts),
      bank: environmentArtBank(),
      steps,
      doneAt,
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
    if (errors.length) throw new Error(`rhythm_game dump: ${c.name}: the TS logged ${errors.join(' | ')}`);
    if (PILOT_SEARCH) searchLog.push(`${c.name} seed ${c.pilot?.seed}: ${scene.metrics.minis.join(' ')}`);
    return [fixture(AREA, `run_${c.name}`, SRC, out), binary(AREA, `run_${c.name}_cont`, SRC, { values: cont.length, per: 4 }, cont)];
  });
}

export async function dump(): Promise<Fixture[]> {
  await ensureCharacters(['zampano', 'zampanoKnight', 'sbrimbrulon', 'sbrimbrulonKnight'] as CharacterKey[]);
  const paradeScene = sceneGame(SCENE_OF.parade, parade);
  // (The test games play in 4.1's place, with its options.)
  const games: Record<GameName, SceneGame> = { parade: paradeScene, rowing: sceneGame(SCENE_OF.rowing, rowing), bare: paradeScene, blank: paradeScene };
  if (PILOT_SEARCH) {
    for (const g of ['parade', 'rowing'] as const) {
      for (let seed = 1; seed <= PILOT_SEARCH; seed++) {
        run({ name: `search_${g}`, game: g, stage: 'ship', playAs: 'zampano', w: 216, h: 400, difficulty: 'crusader', seed: 740, touch: false,
          pilot: { skill: 0, seed }, steps: 2800, schedule: [] }, games[g]);
      }
    }
    return [fixture(AREA, 'search', SRC, searchLog)];
  }
  return [options(), ...[...SCRIPTED, ...pilotRuns()].flatMap((c) => run(c, games[c.game]))];
}
