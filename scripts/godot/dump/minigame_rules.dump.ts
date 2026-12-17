/**
 * The mini-games' rules against the TS (godot/src/systems/story/rhythm.gd, beat_score.gd, boat.gd, ladders.gd, tug.gd,
 * mini_grade.gd; godot/tests/unit/test_rhythm.gd, test_beat_score.gd, test_action_games.gd, test_mini_grade.gd),
 * computed in the harness's Chromium with src/systems/story/{rhythm,beatScore,boat,ladders,tug,miniGrade}.ts. Only
 * + - * /, the comparisons, Math.floor/round/abs/min/max and mulberry32 (Rng) make the rules' numbers: every one is
 * compared exactly, pitchRate (`2 **`) within check_near. Numbers as `d` writes them (safe integers plain, anything else
 * "d:" bits). DT is 1 / 60. A level is PARADE_RHYTHM or ROWING_RHYTHM (src/story/minigames/rhythm.ts: their beats, bpm and
 * need are STORY.PARADE's and STORY.ROWING's); a difficulty one of DIFFICULTIES, its config `cfgFor` (tests/rhythm.test.ts:
 * rhythmConfig(level, STORY.RHYTHM, RHYTHM_WINDOW, RHYTHM_TEMPO)).
 *
 * - `rhythm/config`: { tuning: STORY.RHYTHM's [WINDOW, START_DELAY, COUNT_IN, END_HOLD, BOUNCE], levels: { parade, rowing:
 *   [beats, bpm, need] }, configs: [[level, label, windowFactor, tempoFactor (null: left to its default), cfg [beats, bpm,
 *   need, window, startDelay, countIn, endHold, bounce], beatInterval, [beatAt(k) for k of AT_KS]]] }: each level at each
 *   difficulty (label the difficulty), with no tempo factor ("default"), and made-up factors ("odd").
 * - `rhythm/scripts`: [{ name, level, difficulty, kind, ... }]: `kind` "play": `times` (s from beat 0), played by the TS
 *   test's `play` (a step of DT at a time, pressed when a time is at most s.time + DT); `events` [[step (from 1),
 *   [[kind, beat], ...]], ...] for the steps that have some, `end` the state. `kind` "seq": `ops` on one fresh state, each
 *   ["press", t] (pressAt: steps of DT up to just before t, then one step of t - s.time with a press), ["until", t] (the
 *   steps of DT alone), ["step", pressed, dt] (one stepRhythm); `out[k]` after ops[k]: [events [[kind, beat], ...], state].
 *   A state: [time, hits, marks ("hit" | "miss" | null each), hitAt, firstAt (a time or null each), clicked, ended,
 *   rhythmWon]. On the beat, early, late, just inside the window, bounces, one press too many, the half-beat tie, the
 *   count-in, after the end, a press either side of a beat, seeded mashes (Rng(7)'s 20 runs of the TS test on the
 *   parade at KNIGHT, four runs of Rng(100 + n) elsewhere), the TS test's own press sequences, and the rules' bounds
 *   met exactly (`edgeScripts`: steps found here to land on them).
 * - `rhythm/fast`: { [level]: { [difficulty]: hits } }: the TS test "playFast gives the hits of a game played at 60 steps a
 *   second": Rng(4) drawn through levels, difficulties and 40 runs of unevenPresses(c, 0.1, 0.9) in that order; `hits` a
 *   text of one hex digit per run (playFast's, equal to play's).
 * - `rhythm/steady_<level>`: { [difficulty]: { top, rates: [ms...], hits: [text per rate: one hex digit per phase 0..59],
 *   onTime: hits of one press a beat on time } }: the steady-rate property test's every game (playFast of steadyPresses).
 * - `rhythm/mash`: { mash: { [level]: { [difficulty]: [[seed, lo, hi, text of 200 hex digits: each run's hits]] } }, hand:
 *   { [level]: [[hits, extras], ...] } }: the mash property test (Rng(seed) per difficulty and seed, drawn through the
 *   five gap pairs and their 200 runs in order) and its hand's error runs (Rng(11), 50 runs at KNIGHT).
 * - `beat_score/scores`: { veni, rowing: [[at, voice, pitch, volume], ...] } (VENI_CREATOR, ROWING_CALL in their order).
 * - `beat_score/due`: { games: [[score, level, difficulty, [[step, [note index, ...]], ...]]] } (a game stepped by DT with no
 *   press to its end as RhythmGame.update steps it: notesDue(score, time / interval before the step, after it)), steps:
 *   [[score, step, [[k, [note index, ...]], ...]]] (the TS test's loop over step sizes 1/50, 1/7, 0.25, 1), queries:
 *   [[score, prev, now, [note index, ...]]] (on, just off and between the notes).
 * - `beat_score/pitch`: [[semitones, pitchRate]] from -24 to 24 by quarters, and odd ones (check_near).
 * - `boat/runs`: { configs: { [difficulty]: [[key, value], ...] } (boatConfig(STORY.BOAT, BOAT_SPLASH), its key order),
 *   runs: [{ name, difficulty, rows: [[strokes, t, progress, water, lastStroke, swampedT, swamps, ready, waterShown, won, events
 *   (joined by ",")]] }] }: one row a step, after it, led by the step's strokes; "steady" (KNIGHT: a stroke when 0.45 s
 *   have gone since the last), "mashed" (every 0.1 s for 1.5 s, then every 0.5 s), as the TS test's cross(), to the
 *   crossing (at most 3,600 steps); "seeded" 180 steps of 0 to 3 strokes drawn by inputs(difficulty index + 1); and
 *   two runs of a made-up dyadic config stepped by 1/64 s (`difficulty` "made-up", `cfg` its entries, `dt` the step)
 *   where the bounds are met exactly (strokes exactly MIN_GAP apart, the water exactly 1, the bailing exactly over).
 * - `ladders/runs`: { configs: { [difficulty]: [[key, value], ...] }, runs: [{ name, difficulty, rungs, seed, draws:
 *   [each rnd() in order], rows: [[climb, moves, events, lane, rung, slide, slideFrom, hitT, climbT, queued, spawnT, hits, height,
 *   spawnGap, won, stones [[lane, r, warn], ...]]] }] }: a step a row (its input, then the state after it); the presses
 *   and moves drawn by inputs(), the stones by Rng(seed); and made-up dyadic runs stepped by 1/64 s (`difficulty`
 *   "made-up", `cfg`, `dt`, `setup`: the fields set by hand on the new state, camelCase, stones [[lane, r, warn]])
 *   where the bounds are met exactly (a stone's reach above and below, FALL_FROM under him, the reel's, the gap's and
 *   the wait's ends, a press while he slides on after the reel, a stone met on the way down, a hit under SLIDE_RUNGS
 *   rungs up).
 * - `tug/runs`: [{ rate, lostAt (the step it is lost, as the TS test's lostAfter; null: not in 120 s), rows: [[t, pos,
 *   lastPull, pulls], ...] (the first ROWS_MAX steps), end: [t, pos, lastPull] }].
 * - `mini_grade/tables`: { grade: [[tally (null or [mistakes, clean]), grade]], reward: [[options, result, grade, reward
 *   (null: undefined)]], retry: [[tries, retries, pick]] }.
 */
import { DIFFICULTIES, DIFFICULTY, STORY, type Difficulty } from '../../../src/config';
import { Rng } from '../../../src/core/util/rng';
import { PARADE_RHYTHM, ROWING_RHYTHM, type RhythmOptions } from '../../../src/story/minigames/rhythm';
import { boatConfig, boatReady, boatWaterShown, boatWon, newBoat, stepBoat, type BoatConfig, type BoatState } from '../../../src/systems/story/boat';
import { notesDue, pitchRate, ROWING_CALL, VENI_CREATOR, type BeatScore } from '../../../src/systems/story/beatScore';
import { laddersConfig, laddersHeight, laddersSpawnGap, laddersWon, newLadders, stepLadders, type LaddersConfig, type LaddersState } from '../../../src/systems/story/ladders';
import { miniGrade, miniReward, retryPick, type MiniTally } from '../../../src/systems/story/miniGrade';
import { beatAt, beatInterval, newRhythm, rhythmConfig, rhythmWon, stepRhythm, type RhythmConfig, type RhythmEvent, type RhythmState } from '../../../src/systems/story/rhythm';
import { newTug, stepTug, tugLost, type TugState } from '../../../src/systems/story/tug';
import { d, enc, fixture, inputs, type Fixture } from './_lib';

const AREA = 'minigame_rules';
const DT = 1 / 60;
/** The made-up runs' step: dyadic, so the rules' sums are exact and their bounds are met. */
const DT64 = 1 / 64;
const LEVELS: Array<[string, RhythmOptions]> = [
  ['parade', PARADE_RHYTHM],
  ['rowing', ROWING_RHYTHM],
];
const AT_KS = [-3, -2, -1, -0.5, 0, 0.5, 1, 2, 2.5, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13];
/** The tug's rows kept a run: its first second (every run is held at MIN by then, if it ever is); then `lostAt` and `end`. */
const ROWS_MAX = 60;

const cfgFor = (o: RhythmOptions, dif: Difficulty = 'knight'): RhythmConfig =>
  rhythmConfig(o, STORY.RHYTHM, DIFFICULTY.LEVELS[dif].RHYTHM_WINDOW, DIFFICULTY.LEVELS[dif].RHYTHM_TEMPO);

// ---------------------------------------------------------------------------------------------------- the beat games

function cfgRow(c: RhythmConfig): unknown[] {
  return [c.beats, c.bpm, c.need, c.window, c.startDelay, c.countIn, c.endHold, c.bounce].map(d);
}

function rhythmConfigs(): unknown {
  const R = STORY.RHYTHM;
  const configs: unknown[] = [];
  const row = (level: string, label: string, wf: number, tf: number | null, c: RhythmConfig) =>
    configs.push([level, label, d(wf), tf === null ? null : d(tf), cfgRow(c), d(beatInterval(c)), AT_KS.map((k) => d(beatAt(c, k)))]);
  for (const [name, o] of LEVELS) {
    for (const dif of DIFFICULTIES) {
      const D = DIFFICULTY.LEVELS[dif];
      row(name, dif, D.RHYTHM_WINDOW, D.RHYTHM_TEMPO, rhythmConfig(o, R, D.RHYTHM_WINDOW, D.RHYTHM_TEMPO));
    }
    row(name, 'default', 1, null, rhythmConfig(o, R, 1));
    for (const [wf, tf] of [
      [0.5, 2],
      [1.3, 0.7],
      [0, 1],
      [2.5, 1.1],
    ] as const) {
      row(name, 'odd', wf, tf, rhythmConfig(o, R, wf, tf));
    }
  }
  return {
    tuning: [R.WINDOW, R.START_DELAY, R.COUNT_IN, R.END_HOLD, R.BOUNCE].map(d),
    levels: Object.fromEntries(LEVELS.map(([name, o]) => [name, [o.beats, o.bpm, o.need].map(d)])),
    configs,
  };
}

function stateRow(s: RhythmState, c: RhythmConfig): unknown[] {
  return [d(s.time), d(s.hits), [...s.marks], s.hitAt.map(d), s.firstAt.map((x) => (x === null ? null : d(x))), d(s.clicked), s.ended, rhythmWon(s, c)];
}

const evRows = (ev: RhythmEvent[]) => ev.map((e) => [e.kind, d(e.beat)]);

/** Steps without a press until the next step would pass `t` (the TS test's `until`). */
function until(s: RhythmState, cfg: RhythmConfig, t: number): RhythmEvent[] {
  const out: RhythmEvent[] = [];
  while (!s.ended && s.time + DT < t - 1e-9) out.push(...stepRhythm(s, cfg, false, DT));
  return out;
}

/** Steps to time `t` exactly and presses there (the TS test's `pressAt`). */
function pressAt(s: RhythmState, cfg: RhythmConfig, t: number): RhythmEvent[] {
  const out = until(s, cfg, t);
  out.push(...stepRhythm(s, cfg, true, t - s.time));
  return out;
}

/** The TS test's `play`, with each step's events. */
function playSteps(cfg: RhythmConfig, times: readonly number[]): { s: RhythmState; steps: unknown[] } {
  const s = newRhythm(cfg);
  const steps: unknown[] = [];
  let next = 0;
  let n = 0;
  while (!s.ended) {
    let pressed = false;
    while (next < times.length && times[next]! <= s.time + DT) {
      pressed = true;
      next++;
    }
    const ev = stepRhythm(s, cfg, pressed, DT);
    n++;
    if (ev.length) steps.push([n, evRows(ev)]);
  }
  return { s, steps };
}

/** The TS test's `play` (the hits and events). */
function play(cfg: RhythmConfig, times: readonly number[]): { s: RhythmState; events: RhythmEvent[] } {
  const s = newRhythm(cfg);
  const events: RhythmEvent[] = [];
  let next = 0;
  while (!s.ended) {
    let pressed = false;
    while (next < times.length && times[next]! <= s.time + DT) {
      pressed = true;
      next++;
    }
    events.push(...stepRhythm(s, cfg, pressed, DT));
  }
  return { s, events };
}

/** The TS test's `playFast`. */
function playFast(cfg: RhythmConfig, times: readonly number[]): number {
  const s = newRhythm(cfg);
  let frame = 0;
  for (const t of times) {
    const f = Math.max(1, Math.ceil((t + cfg.startDelay) / DT - 1e-9));
    if (f <= frame) continue;
    stepRhythm(s, cfg, true, (f - frame) * DT);
    frame = f;
    if (s.ended) return s.hits;
  }
  stepRhythm(s, cfg, false, 60);
  return s.hits;
}

function steadyPresses(cfg: RhythmConfig, rate: number, phase: number): number[] {
  const times: number[] = [];
  for (let t = -cfg.startDelay + phase; t < beatAt(cfg, cfg.beats) + 1; t += rate) times.push(t);
  return times;
}

function unevenPresses(cfg: RhythmConfig, lo: number, hi: number, rng: Rng): number[] {
  const times: number[] = [];
  for (let t = -cfg.startDelay + rng.next() * hi; t < beatAt(cfg, cfg.beats) + 1; t += lo + rng.next() * (hi - lo)) times.push(t);
  return times;
}

/** The press scripts played whole (`play`) for one level at one difficulty. */
function playScripts(level: string, o: RhythmOptions, dif: Difficulty): unknown[] {
  const c = cfgFor(o, dif);
  const T = beatInterval(c);
  const B = c.bounce;
  const beats = Array.from({ length: c.beats }, (_, k) => k);
  const last = c.beats - 1;
  const scripts: Array<[string, number[]]> = [
    ['on the beat', beats.map((k) => beatAt(c, k))],
    ['early', beats.map((k) => beatAt(c, k) - c.window * 1.01)],
    ['just early', beats.map((k) => beatAt(c, k) - c.window)],
    ['0.2 s early', beats.map((k) => beatAt(c, k) - 0.2)],
    ['late', beats.map((k) => beatAt(c, k) + 0.25)],
    ['just inside', beats.map((k) => beatAt(c, k) + (k % 2 ? 0.99 : -0.99) * c.window)],
    ['bounce', beats.flatMap((k) => [beatAt(c, k), beatAt(c, k) + B - 0.02])],
    ['extra', beats.flatMap((k) => [beatAt(c, k), beatAt(c, k) + B + 0.02])],
    ['half beats', beats.map((k) => beatAt(c, k) + T / 2)],
    ['beats and halves', beats.flatMap((k) => [beatAt(c, k), beatAt(c, k) + T / 2])],
    ['count-in', [-c.startDelay + 0.01, -2 * T, -T, -T / 2, -0.01, ...beats.map((k) => beatAt(c, k))]],
    ['after the end', [beatAt(c, last), beatAt(c, last) + 0.3, beatAt(c, last) + T / 2 + 0.02, beatAt(c, last) + c.endHold]],
    ['straddle', beats.flatMap((k) => [beatAt(c, k) - 0.11, beatAt(c, k) + 0.11])],
    ['early then corrected', beats.flatMap((k) => [beatAt(c, k) - c.window * 1.2, beatAt(c, k)])],
    ['every other beat', beats.filter((k) => k % 2 === 0).map((k) => beatAt(c, k))],
    ['none', []],
  ];
  const out: unknown[] = [];
  for (const [name, times] of scripts) {
    const { s, steps } = playSteps(c, times);
    out.push({ name, level, difficulty: dif, kind: 'play', times: times.map(d), events: steps, end: stateRow(s, c) });
  }
  // Seeded mashes: the TS test's Rng(7) runs on the parade at KNIGHT, four runs of their own elsewhere.
  const seedRuns = level === 'parade' && dif === 'knight' ? 20 : 4;
  const rng = new Rng(level === 'parade' && dif === 'knight' ? 7 : 100 + DIFFICULTIES.indexOf(dif) + (level === 'rowing' ? 10 : 0));
  for (let run = 0; run < seedRuns; run++) {
    const times: number[] = [];
    for (let t = -2; t < beatAt(c, c.beats); t += 0.05 + rng.next() * 0.6) times.push(t);
    const { s, steps } = playSteps(c, times);
    out.push({ name: `mash ${run}`, level, difficulty: dif, kind: 'play', times: times.map(d), events: steps, end: stateRow(s, c) });
  }
  return out;
}

type Op = ['press', number] | ['until', number] | ['step', boolean, number];

function seq(name: string, level: string, o: RhythmOptions, dif: Difficulty, ops: (c: RhythmConfig) => Op[]): unknown {
  const c = cfgFor(o, dif);
  const s = newRhythm(c);
  const list = ops(c);
  const out: unknown[] = [];
  for (const op of list) {
    let ev: RhythmEvent[];
    if (op[0] === 'press') ev = pressAt(s, c, op[1]);
    else if (op[0] === 'until') ev = until(s, c, op[1]);
    else ev = stepRhythm(s, c, op[1], op[2]);
    out.push([evRows(ev), stateRow(s, c)]);
  }
  const enc = list.map((op) => (op[0] === 'step' ? ['step', op[1], d(op[2])] : [op[0], d(op[1])]));
  return { name, level, difficulty: dif, kind: 'seq', ops: enc, out };
}

/** The TS test's press sequences (each on one state), and some more. */
function seqScripts(): unknown[] {
  const P = PARADE_RHYTHM;
  const B = STORY.RHYTHM.BOUNCE;
  const out: unknown[] = [];
  for (const off of [-0.99, -0.5, 0, 0.5, 0.99]) out.push(seq(`window ${off}`, 'parade', P, 'knight', (c) => [['press', beatAt(c, 3) + off * c.window]]));
  out.push(
    seq('early then correction', 'parade', P, 'knight', (c) => [
      ['press', beatAt(c, 3) - c.window * 1.01],
      ['press', beatAt(c, 3)],
      ['press', beatAt(c, 4)],
    ]),
  );
  out.push(
    seq('early then past the window', 'parade', P, 'knight', (c) => [
      ['press', beatAt(c, 3) - c.window * 1.01],
      ['press', beatAt(c, 3) + c.window * 1.2],
    ]),
  );
  out.push(seq('late once', 'parade', P, 'knight', (c) => [['press', beatAt(c, 2) + 0.3], ['press', beatAt(c, 3)]]));
  out.push(seq('the same press twice', 'parade', P, 'knight', (c) => [['press', beatAt(c, 2) + 0.25], ['press', beatAt(c, 2) + 0.25 + B + 0.02]]));
  out.push(
    seq('one press a beat', 'parade', P, 'knight', (c) => [
      ['press', beatAt(c, 1)],
      ['press', beatAt(c, 1) + B - 0.02],
      ['press', beatAt(c, 1) + B + 0.02],
      ['press', beatAt(c, 1) + 0.35],
      ['press', beatAt(c, 2)],
      ['press', beatAt(c, 3)],
    ]),
  );
  out.push(seq('straddle at squire', 'parade', P, 'squire', (c) => [['press', beatAt(c, 4) - 0.11], ['press', beatAt(c, 4) + 0.11]]));
  out.push(
    seq('after the last beat struck', 'parade', P, 'knight', (c) => [
      ['press', beatAt(c, c.beats - 1)],
      ['press', beatAt(c, c.beats - 1) + B + 0.02],
      ['press', beatAt(c, c.beats - 1) + 0.3],
    ]),
  );
  for (const late of [false, true]) {
    out.push(
      seq(`half way (${late ? 'gone by' : 'struck'})`, 'parade', P, 'knight', (c) => [
        ...(late ? [] : ([['press', beatAt(c, 2)]] as Op[])),
        ['press', beatAt(c, 2) + beatInterval(c) / 2],
      ]),
    );
  }
  out.push(seq('in the count-in', 'parade', P, 'knight', (c) => [['press', -beatInterval(c)]]));
  out.push(seq('after the last beat', 'parade', P, 'knight', (c) => [['press', beatAt(c, c.beats - 1) + 0.3], ['press', beatAt(c, c.beats - 1) + beatInterval(c) / 2 + 0.02]]));
  out.push(seq('count-in clicks', 'parade', P, 'knight', (c) => [['until', beatAt(c, -STORY.RHYTHM.COUNT_IN) + 2 * DT]]));
  out.push(
    seq('the end', 'parade', P, 'knight', (c) => [
      ['until', beatAt(c, c.beats - 1) + STORY.RHYTHM.END_HOLD],
      ['step', false, DT],
      ['step', true, DT],
    ]),
  );
  for (const [name, o] of LEVELS) {
    for (const dif of DIFFICULTIES) {
      out.push(seq('0.2 s early', name, o, dif, (c) => [['press', beatAt(c, 2) - 0.2]]));
      // Long steps (as playFast takes them) and a step of 0.
      out.push(
        seq('long steps', name, o, dif, (c) => [
          ['step', true, 1.3],
          ['step', false, 0],
          ['step', true, beatInterval(c) * 2.5],
          ['step', true, 0.1],
          ['step', true, 3],
          ['step', false, 60],
          ['step', true, DT],
        ]),
      );
    }
  }
  return out;
}

const view64 = new DataView(new ArrayBuffer(8));
/** The double `k` steps of one ulp from x (x finite, not crossing zero). */
function ulpStep(x: number, k: number): number {
  if (k === 0) return x;
  view64.setFloat64(0, x);
  const b = view64.getBigUint64(0);
  view64.setBigUint64(0, x >= 0 ? b + BigInt(k) : b - BigInt(k));
  return view64.getFloat64(0);
}

/**
 * A time t near base + off with `t - base === off` exactly (the rules' comparisons then meet their bound exactly); null
 * where no double does (off finer than the times' ulps: the bound cannot be met there).
 */
function exactOff(base: number, off: number): number | null {
  const want = base + off;
  for (let k = 0; k <= 64; k++) {
    for (const sgn of [1, -1]) {
      const t = ulpStep(want, sgn * k);
      if (t - base === off) return t;
    }
  }
  return null;
}

/** A step that brings s.time to `t` exactly (s.time + dt === t), null where none does. */
function dtTo(s: RhythmState, t: number): number | null {
  const want = t - s.time;
  for (let k = 0; k <= 64; k++) {
    for (const sgn of [1, -1]) {
      const dt = ulpStep(want, sgn * k);
      if (s.time + dt === t) return dt;
    }
  }
  return null;
}

/**
 * The rules' bounds met exactly (steps whose dt lands s.time on them, found here and written as ["step", pressed, dt]
 * ops): a beat exactly `window` gone by (not yet missed), presses exactly `window` either side of a beat (struck), a
 * beat lost to one press too many whose first press came exactly `window` early (not a correction: the next press in
 * its window is one too many), a beat lost to one press too many for the beat before whose own first press comes
 * exactly `window` late (not TOO LATE), a further press for a beat struck exactly `window` after it, its next beat judged
 * already or none (not TOO LATE), the end exactly END_HOLD after the last beat (not yet ended), a press exactly BOUNCE
 * after a beat's first press (a bounce, by TIE). Each where some double meets the bound exactly (exactOff): on the real
 * configs, and on two made-up ones (`level` "made-up", `difficulty` their name, `cfg` their numbers as `rhythm/config`
 * writes a config) whose beats, window and bounce are dyadic, where every bound is met.
 */
function edgeScripts(): unknown[] {
  const out: unknown[] = [];
  const edge = (name: string, level: string, c: RhythmConfig, dif: string, build: (c: RhythmConfig, s: RhythmState, run: (pressed: boolean, t: number | null) => void) => void) => {
    const s = newRhythm(c);
    const ops: unknown[] = [];
    const res: unknown[] = [];
    let skip = false;
    const step = (pressed: boolean, dt: number) => {
      const ev = stepRhythm(s, c, pressed, dt);
      ops.push(['step', pressed, d(dt)]);
      res.push([evRows(ev), stateRow(s, c)]);
    };
    build(c, s, (pressed, t) => {
      if (t === null) skip = true;
      if (skip || t === null) return;
      // From afar, a step without a press to just before it first (a short last step reaches more doubles).
      if (t - s.time > 0.01) step(false, t - 0.005 - s.time);
      const dt = dtTo(s, t);
      if (dt === null) skip = true;
      else step(pressed, dt);
    });
    // (A bound no double meets at this level and difficulty: left out.)
    if (!skip) out.push({ name, level, difficulty: dif, kind: 'seq', ...(level === 'made-up' ? { cfg: cfgRow(c) } : {}), ops, out: res });
  };
  // The real configs, then made-up ones whose beats, window and bounce are dyadic (every bound met exactly).
  const configs: Array<[string, string, RhythmConfig]> = [];
  for (const [name, o] of LEVELS) for (const dif of DIFFICULTIES) configs.push([name, dif, cfgFor(o, dif)]);
  const made = (bpm: number, window: number, bounce: number): RhythmConfig =>
    rhythmConfig({ beats: 12, bpm, need: 8 }, { WINDOW: window, START_DELAY: 2.5, COUNT_IN: 2, END_HOLD: 0.75, BOUNCE: bounce }, 1);
  configs.push(['made-up', 'bpm 60', made(60, 0.25, 0.125)], ['made-up', 'bpm 120', made(120, 0.125, 0.0625)]);
  {
    for (const [name, dif, c] of configs) {
      edge('a beat exactly a window gone by', name, c, dif, (c, s, run) => {
        run(false, exactOff(beatAt(c, 2), c.window));
        run(false, s.time + 0.002);
      });
      edge('struck exactly a window late', name, c, dif, (c, _s, run) => run(true, exactOff(beatAt(c, 3), c.window)));
      // Beat 0 (at 0 s: its bounds are the window itself, met on every config).
      edge('beat 0 exactly a window gone by', name, c, dif, (c, s, run) => {
        run(false, exactOff(beatAt(c, 0), c.window));
        run(false, s.time + 0.002);
      });
      edge('beat 0 struck exactly a window late', name, c, dif, (c, _s, run) => run(true, exactOff(beatAt(c, 0), c.window)));
      edge('beat 0 struck exactly a window early', name, c, dif, (c, _s, run) => run(true, exactOff(beatAt(c, 0), -c.window)));
      edge('struck exactly a window early', name, c, dif, (c, _s, run) => run(true, exactOff(beatAt(c, 3), -c.window)));
      edge('lost to one too many, its first press exactly a window early', name, c, dif, (c, _s, run) => {
        run(true, beatAt(c, 2));
        run(true, beatAt(c, 2) + 0.15);
        run(true, exactOff(beatAt(c, 3), -c.window));
        run(true, beatAt(c, 3));
      });
      // A beat lost to one press too many for the one before, then its own first press exactly a window late: nothing
      // (TOO LATE only past the window), then one press too many for it.
      edge('lost to one too many, its first press exactly a window late', name, c, dif, (c, _s, run) => {
        run(true, beatAt(c, 2));
        run(true, beatAt(c, 2) + 0.15);
        run(true, exactOff(beatAt(c, 3), c.window));
        run(true, beatAt(c, 3) + c.window + 0.15);
      });
      // A beat struck, one press too many (the next lost), then another exactly a window after the beat: nothing (TOO
      // LATE only past the window), then just past it: TOO LATE. On beat 0 (met on every config), beat 2, and the last
      // beat (no next beat: the press straight after the stroke).
      for (const k of [0, 2]) {
        edge(`beat ${k}: a further press exactly a window late`, name, c, dif, (c, s, run) => {
          run(true, beatAt(c, k) - 0.05);
          run(true, beatAt(c, k) + 0.09);
          run(true, exactOff(beatAt(c, k), c.window));
          run(true, s.time + 0.002);
        });
      }
      edge('the last beat: a further press exactly a window late', name, c, dif, (c, s, run) => {
        run(true, beatAt(c, c.beats - 1));
        run(true, exactOff(beatAt(c, c.beats - 1), c.window));
        run(true, s.time + 0.002);
      });
      edge('the end exactly END_HOLD after the last beat', name, c, dif, (c, s, run) => {
        run(false, beatAt(c, c.beats - 1) + c.endHold);
        run(true, s.time + 0.002);
      });
      edge('a press exactly a bounce after the first', name, c, dif, (c, s, run) => {
        run(true, beatAt(c, 4));
        run(true, exactOff(s.time, c.bounce));
        run(true, s.time + 0.002);
      });
      edge('the last click and a press half way past the last beat', name, c, dif, (c, _s, run) => {
        run(false, beatAt(c, c.beats - 1));
        run(true, exactOff(beatAt(c, c.beats - 1), beatInterval(c) / 2));
        run(true, beatAt(c, c.beats));
      });
    }
  }
  return out;
}

function rhythmScripts(): unknown[] {
  const out: unknown[] = [];
  for (const [name, o] of LEVELS) for (const dif of DIFFICULTIES) out.push(...playScripts(name, o, dif));
  out.push(...seqScripts());
  out.push(...edgeScripts());
  return out;
}

const hex = (hits: number[]) => hits.map((h) => h.toString(16)).join('');

function rhythmFast(): unknown {
  const rng = new Rng(4);
  const out: Record<string, Record<string, string>> = {};
  for (const [name, o] of LEVELS) {
    out[name] = {};
    for (const dif of DIFFICULTIES) {
      const c = cfgFor(o, dif);
      const hits: number[] = [];
      for (let run = 0; run < 40; run++) {
        const times = unevenPresses(c, 0.1, 0.9, rng);
        const fast = playFast(c, times);
        if (fast !== play(c, times).s.hits) throw new Error(`rhythm/fast: playFast differs (${name} ${dif} ${run})`);
        hits.push(fast);
      }
      out[name]![dif] = hex(hits);
    }
  }
  return out;
}

/** The steady-rate sweep's STEADY_BOUND (tests/rhythm.test.ts). */
const STEADY_BOUND: Record<Difficulty, number> = { squire: 0.8, knight: 0.8, crusader: 0.93 };

function rhythmSteady(o: RhythmOptions): unknown {
  const out: Record<string, unknown> = {};
  for (const dif of DIFFICULTIES) {
    const c = cfgFor(o, dif);
    const T = beatInterval(c);
    const top = Math.floor(STEADY_BOUND[dif] * T * 1000);
    const rates = [
      ...Array.from({ length: top - 150 + 1 }, (_, k) => 150 + k),
      ...Array.from({ length: Math.floor(2 * T * 1000) - Math.ceil(1.2 * T * 1000) + 1 }, (_, k) => Math.ceil(1.2 * T * 1000) + k),
    ];
    const hits: string[] = [];
    for (const ms of rates) {
      const rate = ms / 1000;
      const row: number[] = [];
      for (let ph = 0; ph < 60; ph++) row.push(playFast(c, steadyPresses(c, rate, (ph / 60) * rate)));
      hits.push(hex(row));
    }
    const onTime = play(
      c,
      Array.from({ length: c.beats }, (_, k) => beatAt(c, k)),
    ).s.hits;
    out[dif] = { top, rates, hits, onTime };
  }
  return out;
}

function rhythmMash(): unknown {
  const mash: Record<string, Record<string, unknown[]>> = {};
  const hand: Record<string, unknown[]> = {};
  const GAPS = [
    [0.15, 0.4],
    [0.3, 0.5],
    [0.4, 0.55],
    [0.5, 0.6],
    [0.15, 0.6],
  ] as const;
  for (const [name, o] of LEVELS) {
    mash[name] = {};
    for (const dif of DIFFICULTIES) {
      const c = cfgFor(o, dif);
      const rows: unknown[] = [];
      for (const seed of [1, 2, 3]) {
        const rng = new Rng(seed);
        for (const [lo, hi] of GAPS) {
          const hits: number[] = [];
          for (let run = 0; run < 200; run++) hits.push(playFast(c, unevenPresses(c, lo, hi, rng)));
          rows.push([seed, d(lo), d(hi), hex(hits)]);
        }
      }
      mash[name]![dif] = rows;
    }
    const rng = new Rng(11);
    const c = cfgFor(o, 'knight');
    const runs: unknown[] = [];
    for (let run = 0; run < 50; run++) {
      const times: number[] = [];
      for (let k = 0; k < c.beats; k++) {
        const t = beatAt(c, k) + (rng.next() * 2 - 1) * 0.12;
        times.push(t);
        if (rng.next() < 0.5) times.push(t + 0.02 + rng.next() * 0.06);
      }
      const { s, events } = play(c, times);
      runs.push([s.hits, events.filter((e) => e.kind === 'extra').length]);
    }
    hand[name] = runs;
  }
  return { mash, hand };
}

// ---------------------------------------------------------------------------------------------------- the scores

const SCORES: Array<[string, BeatScore]> = [
  ['veni', VENI_CREATOR],
  ['rowing', ROWING_CALL],
];

const noteRow = (n: BeatScore[number]) => [d(n.at), n.voice, d(n.pitch), d(n.volume)];

function scoreDue(): unknown {
  const games: unknown[] = [];
  for (const [sname, score] of SCORES) {
    for (const [lname, o] of LEVELS) {
      for (const dif of DIFFICULTIES) {
        const c = cfgFor(o, dif);
        const s = newRhythm(c);
        const interval = beatInterval(c);
        const rows: unknown[] = [];
        let n = 0;
        while (!s.ended) {
          const from = s.time / interval;
          stepRhythm(s, c, false, DT);
          n++;
          const due = notesDue(score, from, s.time / interval);
          if (due.length) rows.push([n, due.map((x) => score.indexOf(x))]);
        }
        games.push([sname, lname, dif, rows]);
      }
    }
  }
  const steps: unknown[] = [];
  const BEATS = STORY.PARADE.BEATS;
  const COUNT_IN = STORY.RHYTHM.COUNT_IN;
  for (const [sname, score] of SCORES) {
    for (const step of [1 / 50, 1 / 7, 0.25, 1]) {
      const rows: unknown[] = [];
      let prev = -COUNT_IN - 1;
      let k = 0;
      for (let now = prev + step; prev < BEATS; now += step) {
        const due = notesDue(score, prev, now);
        if (due.length) rows.push([k, due.map((x) => score.indexOf(x))]);
        prev = now;
        k++;
      }
      steps.push([sname, d(step), rows]);
    }
  }
  const queries: unknown[] = [];
  for (const [sname, score] of SCORES) {
    const ats = [...new Set(score.map((n) => n.at))];
    for (const at of ats) {
      for (const [prev, now] of [
        [at - 0.5, at],
        [at, at + 0.5],
        [at - 1e-9, at + 1e-9],
        [at - 0.25, at - 1e-12],
        [at, at],
      ]) {
        queries.push([sname, d(prev!), d(now!), notesDue(score, prev!, now!).map((x) => score.indexOf(x))]);
      }
    }
    for (const [prev, now] of [
      [-Infinity, Infinity],
      [-3, 12],
      [12, -3],
      [NaN, 5],
      [-0.5, 0],
      [0, 0.5],
    ]) {
      queries.push([sname, d(prev!), d(now!), notesDue(score, prev!, now!).map((x) => score.indexOf(x))]);
    }
  }
  return { games, steps, queries };
}

function pitchTable(): unknown {
  const rows: unknown[] = [];
  for (let q = -96; q <= 96; q++) rows.push([d(q / 4), d(pitchRate(q / 4))]);
  for (const x of [1 / 3, -7.5, 0.001, -0, 100, -100, 1e-9]) rows.push([d(x), d(pitchRate(x))]);
  return rows;
}

// ---------------------------------------------------------------------------------------------------- the boat

const entries = (o: object) => Object.entries(o).map(([k, v]) => [k, d(v as number)]);

function boatRow(strokes: number, s: BoatState, cfg: BoatConfig, ev: string[]): unknown[] {
  return [strokes, d(s.t), d(s.progress), d(s.water), d(s.lastStroke), d(s.swampedT), d(s.swamps), boatReady(s, cfg), d(boatWaterShown(s, cfg)), boatWon(s), ev.join(',')];
}

function boatRuns(): unknown {
  const configs: Record<string, unknown> = {};
  const runs: unknown[] = [];
  DIFFICULTIES.forEach((dif, di) => {
    const cfg = boatConfig(STORY.BOAT, DIFFICULTY.LEVELS[dif].BOAT_SPLASH);
    configs[dif] = entries(cfg);
    const cross = (name: string, every: (t: number) => number) => {
      const s = newBoat();
      const rows: unknown[] = [];
      let last = -9;
      for (let k = 0; !boatWon(s) && k < 60 * 60; k++) {
        const t = k * DT;
        const press = t - last >= every(t) - 1e-9;
        if (press) last = t;
        rows.push(boatRow(press ? 1 : 0, s, cfg, stepBoat(s, press ? 1 : 0, DT, cfg)));
      }
      runs.push({ name, difficulty: dif, rows });
    };
    if (dif === 'knight') cross('steady', () => 0.45);
    cross('mashed', (t) => (t < 1.5 ? 0.1 : 0.5));
    const r = inputs(di + 1);
    const s = newBoat();
    const rows: unknown[] = [];
    for (let k = 0; k < 180; k++) {
      const x = r();
      const strokes = x < 0.04 ? 3 : x < 0.08 ? 2 : x < 0.2 ? 1 : 0;
      rows.push(boatRow(strokes, s, cfg, stepBoat(s, strokes, DT, cfg)));
    }
    runs.push({ name: 'seeded', difficulty: dif, rows });
  });
  // Made-up dyadic numbers stepped by 1/64 s, where every bound is met exactly: strokes exactly MIN_GAP apart, the
  // water exactly 1, the bailing exactly over (`cfg` the config, `dt` the step, `strokes` a step's strokes by index).
  const made = (name: string, cfg: BoatConfig, steps: number, strokesAt: (k: number) => number) => {
    const s = newBoat();
    const rows: unknown[] = [];
    for (let k = 0; k < steps; k++) {
      const n = strokesAt(k);
      rows.push(boatRow(n, s, cfg, stepBoat(s, n, DT64, cfg)));
    }
    runs.push({ name, difficulty: 'made-up', cfg: entries(cfg), dt: d(DT64), rows });
  };
  const MADE: BoatConfig = { STROKE: 0.125, MIN_GAP: 0.5, SPLASH: 0.25, DRAIN: 0, SWAMP_LOSS: 0.5, SWAMP_TIME: 1, CLEAN: 0 } as BoatConfig;
  // A stroke every 32 steps (MIN_GAP exactly), then one every 2 steps (four splashes: exactly 1, swamped), bailed out
  // over exactly 64 steps, then strokes again.
  made('made-up: the bounds met', MADE, 260, (k) => (k < 128 ? (k % 32 === 0 ? 1 : 0) : k < 160 ? (k % 2 === 0 ? 1 : 0) : k % 32 === 0 ? 2 : 0));
  // The same with the water draining 0.5 a second (1/128 a step).
  made('made-up: draining', { ...MADE, DRAIN: 0.5 }, 260, (k) => (k < 64 ? (k % 32 === 0 ? 1 : 0) : k < 120 ? (k % 3 === 0 ? 1 : 0) : k % 16 === 0 ? 1 : 0));
  return { configs, runs };
}

// ---------------------------------------------------------------------------------------------------- the ladders

function laddersRow(climb: boolean, moves: number, s: LaddersState, cfg: LaddersConfig, ev: string[]): unknown[] {
  return [
    climb,
    moves,
    ev.join(','),
    d(s.lane),
    d(s.rung),
    d(s.slide),
    d(s.slideFrom),
    d(s.hitT),
    d(s.climbT),
    s.queued,
    d(s.spawnT),
    d(s.hits),
    d(laddersHeight(s, cfg)),
    d(laddersSpawnGap(s, cfg)),
    laddersWon(s),
    s.stones.map((f) => [d(f.lane), d(f.r), d(f.warn)]),
  ];
}

function laddersRuns(): unknown {
  const configs: Record<string, unknown> = {};
  const runs: unknown[] = [];
  const run = (name: string, dif: Difficulty, rungs: number, seed: number, steps: number, inputSeed: number, climbEvery: number) => {
    const cfg = laddersConfig(STORY.LADDERS, DIFFICULTY.LEVELS[dif].LADDERS_SPAWN);
    const s = newLadders(rungs, cfg);
    const rng = new Rng(seed);
    const draws: unknown[] = [];
    const rnd = () => {
      const x = rng.next();
      draws.push(d(x));
      return x;
    };
    const r = inputs(inputSeed);
    const rows: unknown[] = [];
    for (let k = 0; k < steps; k++) {
      const x = r();
      const moves = x < 0.03 ? -1 : x > 0.97 ? 1 : x > 0.965 ? 2 : x < 0.035 ? -3 : 0;
      const climb = climbEvery === 1 ? r() < 0.8 : k % climbEvery === 0;
      rows.push(laddersRow(climb, moves, s, cfg, stepLadders(s, { climb, moves }, DT, rnd, cfg)));
    }
    runs.push({ name, difficulty: dif, rungs, seed, draws, rows });
  };
  for (const dif of DIFFICULTIES) configs[dif] = entries(laddersConfig(STORY.LADDERS, DIFFICULTY.LEVELS[dif].LADDERS_SPAWN));
  DIFFICULTIES.forEach((dif, di) => run('every 9th step', dif, 99, 21 + di, 240, 31 + di, 9));
  run('mashed', 'knight', 16, 5, 360, 41, 1);
  // Made-up dyadic numbers stepped by 1/64 s (every bound met exactly; SLIDE_TIME over HIT_TIME, so he slides on after
  // the reel), from a state set up by hand (`setup`: the fields set on newLadders' state, stones [[lane, r, warn]]),
  // each step's input [climb, moves] given (`inputs`).
  const MADE = {
    FIRST_SPAWN: 0.5, SPAWN: 1, SPAWN_TOP: 0.5, SPAWN_LO: 0.5, SPAWN_SPAN: 0.5, CLIMB_GAP: 0.25, WARN: 0.25, FALL_FROM: 8,
    CLEAR: 1, STONE_SPEED: 8, HIT_ABOVE: 0.5, HIT_REACH: 0.5, HIT_TIME: 0.5, SLIDE_TIME: 0.75, SLIDE_RUNGS: 2, CLEAN: 1,
  } as LaddersConfig;
  type Setup = Partial<Omit<LaddersState, 'stones' | 'rungs'>> & { stones?: Array<[number, number, number]> };
  const made = (name: string, rungs: number, seed: number, setup: Setup, inputsAt: Array<[boolean, number]>) => {
    const cfg = MADE;
    const s = newLadders(rungs, cfg);
    const { stones, ...rest } = setup;
    Object.assign(s, rest);
    for (const [lane, r, warn] of stones ?? []) s.stones.push({ lane, r, warn });
    const rng = new Rng(seed);
    const draws: unknown[] = [];
    const rnd = () => {
      const x = rng.next();
      draws.push(d(x));
      return x;
    };
    const rows: unknown[] = [];
    for (const [climb, moves] of inputsAt) rows.push(laddersRow(climb, moves, s, cfg, stepLadders(s, { climb, moves }, DT64, rnd, cfg)));
    const enc = Object.fromEntries(Object.entries(setup).map(([k, v]) => [k, k === 'stones' ? (v as number[][]).map((f) => f.map(d)) : typeof v === 'number' ? d(v) : v]));
    runs.push({ name, difficulty: 'made-up', cfg: entries(cfg), dt: d(DT64), rungs, seed, setup: enc, draws, rows });
  };
  const still = (n: number): Array<[boolean, number]> => Array.from({ length: n }, () => [false, 0]);
  const r = inputs(51);
  // A climb of 5 rungs and past them (the stones' gap held at SPAWN_TOP), a press every third step, the ladder changed now and then.
  made('made-up: a climb', 5, 3, {}, Array.from({ length: 250 }, (_, k) => {
    const x = r();
    return [k % 3 === 0, x < 0.04 ? -1 : x > 0.96 ? 1 : 0];
  }));
  // A stone that ends a step exactly HIT_REACH over the place it hits him: no hit, then a hit.
  made('made-up: just out of reach above', 99, 1, { rung: 5, spawnT: 99, stones: [[1, 5 + 0.5 + 0.5 + 0.125, 0]] }, still(3));
  // One that starts a step exactly HIT_REACH under it: no hit.
  made('made-up: just out of reach below', 99, 1, { rung: 5, spawnT: 99, stones: [[1, 5 + 0.5 - 0.5, 0]] }, still(3));
  // One on another ladder that ends a step exactly FALL_FROM under him: kept, then gone.
  made('made-up: exactly FALL_FROM under him', 99, 1, { rung: 5, spawnT: 99, stones: [[0, 5 - 8 + 0.125, 0]] }, still(3));
  // A hit in the very step his reel ends.
  made('made-up: hit as the reel ends', 99, 1, { rung: 5, hitT: 1 / 64, spawnT: 99, stones: [[1, 5 + 0.5 + 0.125, 0]] }, still(2));
  // A climb in the very step the gap ends; a stone in the very step its wait ends.
  made('made-up: the gap and the wait end', 99, 1, { rung: 5, climbT: 1 / 64, queued: true, spawnT: 1 / 64 }, still(40));
  // A press while he still slides, the reel over: dropped (he stays), then pressed again once the slide is over.
  made('made-up: a press while he slides', 99, 1, { rung: 5, slide: 0.25, slideFrom: 7, hitT: 0, spawnT: 99 }, [[true, 0], ...still(20), [true, 0], ...still(20)]);
  // A stone met on the way down, the reel over: judged from where he was drawn (the slide), not his rung.
  made('made-up: a stone met while he slides', 99, 1, { rung: 5, slide: 0.25, slideFrom: 7, hitT: 0, spawnT: 99, stones: [[1, 5.6, 0]] }, still(3));
  // A hit under SLIDE_RUNGS rungs up: down to the foot (rung 0), never under it.
  made('made-up: a hit low on the ladder', 99, 1, { rung: 1, spawnT: 99, stones: [[1, 1 + 0.5 + 0.125, 0]] }, still(3));
  return { configs, runs };
}

// ---------------------------------------------------------------------------------------------------- the tug

function tugRuns(): unknown {
  const out: unknown[] = [];
  // (150 a second: two or three presses a step, each winning PULL back.)
  for (const rate of [0, STORY.PILOT.TUG_TAPS, 14, 60, 3.5, 150]) {
    const s: TugState = newTug();
    let owed = 0;
    let lostAt: number | null = null;
    const rows: unknown[] = [];
    for (let k = 1; k < 60 * 120; k++) {
      owed += rate * DT;
      const pulls = Math.floor(owed);
      owed -= pulls;
      stepTug(s, pulls, DT, STORY.TUG);
      if (rows.length < ROWS_MAX) rows.push([d(s.t), d(s.pos), d(s.lastPull), pulls]);
      if (tugLost(s)) {
        lostAt = k;
        break;
      }
    }
    out.push({ rate: d(rate), lostAt, rows, end: [d(s.t), d(s.pos), d(s.lastPull)] });
  }
  return out;
}

// ---------------------------------------------------------------------------------------------------- the grades

function gradeTables(): unknown {
  const grade: unknown[] = [[null, miniGrade(null)]];
  for (const mistakes of [0, 1, 2, 3, -1, 0.5, NaN]) {
    for (const clean of [0, 1, 2, NaN]) {
      const t: MiniTally = { mistakes, clean, line: 'ROUGH' };
      grade.push([[d(mistakes), d(clean)], miniGrade(t)]);
    }
  }
  const W = { sentiment: 1 };
  const R = { sentiment: 0.5 };
  const L = { supervillained: 2 };
  const reward: unknown[] = [];
  const optionSets: Array<Record<string, unknown>> = [];
  for (let mask = 0; mask < 8; mask++) {
    const o: Record<string, unknown> = {};
    if (mask & 1) o.won = W;
    if (mask & 2) o.rough = R;
    if (mask & 4) o.lost = L;
    optionSets.push(o);
  }
  optionSets.push({ won: W, rough: null }, { won: null, rough: null, lost: null }, { won: {}, rough: {} });
  for (const o of optionSets) {
    for (const result of ['won', 'lost'] as const) {
      for (const g of ['clean', 'rough'] as const) {
        const r = miniReward(o as { won?: unknown; rough?: unknown; lost?: unknown }, result, g);
        reward.push([enc(o), result, g, r === undefined ? null : enc(r)]);
      }
    }
  }
  const retry: unknown[] = [];
  for (const tries of [0, 1, 2, 3, 4, NaN]) for (const retries of [0, 1, 2, NaN]) retry.push([d(tries), d(retries), retryPick(tries, retries)]);
  return { grade, reward, retry };
}

export function dump(): Fixture[] {
  const R = 'src/systems/story/rhythm.ts';
  const S = 'src/systems/story/beatScore.ts';
  return [
    fixture(AREA, 'rhythm/config', R, rhythmConfigs()),
    fixture(AREA, 'rhythm/scripts', R, rhythmScripts()),
    fixture(AREA, 'rhythm/fast', R, rhythmFast()),
    ...LEVELS.map(([name, o]) => fixture(AREA, `rhythm/steady_${name}`, R, rhythmSteady(o))),
    fixture(AREA, 'rhythm/mash', R, rhythmMash()),
    fixture(AREA, 'beat_score/scores', S, Object.fromEntries(SCORES.map(([name, score]) => [name, score.map(noteRow)]))),
    fixture(AREA, 'beat_score/due', S, scoreDue()),
    fixture(AREA, 'beat_score/pitch', S, pitchTable()),
    fixture(AREA, 'boat/runs', 'src/systems/story/boat.ts', boatRuns()),
    fixture(AREA, 'ladders/runs', 'src/systems/story/ladders.ts', laddersRuns()),
    fixture(AREA, 'tug/runs', 'src/systems/story/tug.ts', tugRuns()),
    fixture(AREA, 'mini_grade/tables', 'src/systems/story/miniGrade.ts', gradeTables()),
  ];
}
