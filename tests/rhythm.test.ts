import { describe, expect, it, vi } from 'vitest';
import { DIFFICULTIES, DIFFICULTY, STORY, type Difficulty } from '../src/config';
import { Input } from '../src/core/input';
import { SPRITES } from '../src/core/assets/manifest';
import { Rng } from '../src/core/util/rng';
import type { StoryScene } from '../src/story/engine/storyScene';
import { PARADE_RHYTHM, parade, RhythmGame, ROWING_RHYTHM, rhythmStatuses, rowing, type RhythmOptions } from '../src/story/minigames/rhythm';
import { Autopilot, DEFAULT_POLICY } from '../src/story/pilot/autopilot';
import { pitchRate, ROWING_CALL, VENI_CREATOR } from '../src/systems/story/beatScore';
import { beatAt, beatInterval, newRhythm, rhythmConfig, rhythmWon, stepRhythm, type RhythmConfig, type RhythmEvent, type RhythmState } from '../src/systems/story/rhythm';
import { CHARACTERS } from '../src/core/assets/manifest';
import { animationFrame } from '../src/core/assets/animationTiming';
import { marchFrame, OAR_STROKE, oarStroke, poseClock } from '../src/ui/minigames/beatFigure';
import { bannerTextWidth } from '../src/ui/minigames/resultBanner';
import { RHYTHM_HINT, rhythmScore, type RhythmView } from '../src/ui/minigames/rhythmView';
import {
  RHYTHM_BANNER,
  RHYTHM_CUE_HALF,
  RHYTHM_FIGURE,
  RHYTHM_FRAME_HALF,
  RHYTHM_PAST,
  RHYTHM_RAIL,
  rhythmSideways,
  rhythmTitleClear,
  rhythmUpright,
  type RhythmLayout,
} from '../src/ui/minigames/sideways';

// The view draws with Pixi and bakes its text on a canvas; the game needs neither. Its texts keep
// what they were last set to (the hint is read back).
vi.mock('pixi.js', () => {
  class Container {
    visible = true;
    alpha = 1;
    readonly position = {
      x: 0,
      y: 0,
      set(x: number, y: number): void {
        this.x = x;
        this.y = y;
      },
    };
    addChild(): void {}
    addChildAt(): void {}
    destroy(): void {}
  }
  class Graphics extends Container {
    clear(): this {
      return this;
    }
    rect(): this {
      return this;
    }
    fill(): this {
      return this;
    }
    moveTo(): this {
      return this;
    }
    lineTo(): this {
      return this;
    }
    stroke(): this {
      return this;
    }
  }
  /** Anchored as the delivered banner's texture is (core/assets/manifest.ts: its foot, 2, 25 of 12 x 26) until set. */
  class Sprite extends Container {
    texture: unknown;
    constructor(texture?: unknown) {
      super();
      this.texture = texture;
    }
    readonly anchor = {
      x: 2 / 12,
      y: 25 / 26,
      set(x: number, y = x): void {
        this.x = x;
        this.y = y;
      },
    };
  }
  return { Container, Graphics, Sprite };
});
vi.mock('../src/core/assets', () => ({ textures: { get: () => ({}) } }));
// Zampanò on the board loads his sheet if it is not built yet: here it never needs to be.
vi.mock('../src/core/assets/build', () => ({ ensureCharacters: async () => {} }));
vi.mock('../src/core/render/text/pixelText', () => ({
  PixelText: class {
    text: string;
    visible = true;
    alpha = 1;
    readonly position = { set: () => {} };
    constructor(text = '') {
      this.text = text;
    }
    setOrigin(): this {
      return this;
    }
    setText(text: string): this {
      this.text = text;
      return this;
    }
    setStyle(): this {
      return this;
    }
  },
}));

const DT = 1 / 60;
/** The pixel font: 8 px a letter. */
const textW = (s: string) => s.length * 8;
const LEVELS: Array<[string, RhythmOptions]> = [
  ['the parade (4.1)', PARADE_RHYTHM],
  ['the rowing (4.3)', ROWING_RHYTHM],
];
const MAX_FACTOR = Math.max(...DIFFICULTIES.map((d) => DIFFICULTY.LEVELS[d].RHYTHM_WINDOW));

const cfgFor = (o: RhythmOptions, d: Difficulty = 'knight'): RhythmConfig =>
  rhythmConfig(o, STORY.RHYTHM, DIFFICULTY.LEVELS[d].RHYTHM_WINDOW, DIFFICULTY.LEVELS[d].RHYTHM_TEMPO);

/** Steps without a press until the next step would pass `t`. */
function until(s: RhythmState, cfg: RhythmConfig, t: number): RhythmEvent[] {
  const out: RhythmEvent[] = [];
  while (!s.ended && s.time + DT < t - 1e-9) out.push(...stepRhythm(s, cfg, false, DT));
  return out;
}

/** Steps to time `t` exactly and presses there. */
function pressAt(s: RhythmState, cfg: RhythmConfig, t: number): RhythmEvent[] {
  const out = until(s, cfg, t);
  out.push(...stepRhythm(s, cfg, true, t - s.time));
  return out;
}

/** Plays a whole game, pressing at each of `times` (s from beat 0), at 60 steps a second. */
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

const kinds = (ev: RhythmEvent[], kind: RhythmEvent['kind']) => ev.filter((e) => e.kind === kind).map((e) => e.beat);

/**
 * `play`'s hits, stepping from one press's frame to the next (the rules read only the time gone
 * by, so a long step judges what the steps between would have): quick enough to sweep every rate.
 */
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

/** Presses every `rate` s, the first `phase` s into the game, to its end. */
function steadyPresses(cfg: RhythmConfig, rate: number, phase: number): number[] {
  const times: number[] = [];
  for (let t = -cfg.startDelay + phase; t < beatAt(cfg, cfg.beats) + 1; t += rate) times.push(t);
  return times;
}

/** Presses with gaps drawn from `lo` to `hi` s, from a random start, to the game's end. */
function unevenPresses(cfg: RhythmConfig, lo: number, hi: number, rng: Rng): number[] {
  const times: number[] = [];
  for (let t = -cfg.startDelay + rng.next() * hi; t < beatAt(cfg, cfg.beats) + 1; t += lo + rng.next() * (hi - lo)) times.push(t);
  return times;
}

describe('the beat games: the rules (systems/story/rhythm.ts)', () => {
  const cfg = cfgFor(PARADE_RHYTHM);
  const T = beatInterval(cfg);

  it('strikes a beat pressed within its window, the same either side of it', () => {
    for (const off of [-0.99, -0.5, 0, 0.5, 0.99]) {
      const s = newRhythm(cfg);
      const ev = pressAt(s, cfg, beatAt(cfg, 3) + off * cfg.window);
      expect(kinds(ev, 'hit'), `off ${off}`).toEqual([3]);
      expect(s.marks[3]).toBe('hit');
      expect(s.hitAt).toEqual([s.time]);
    }
  });

  it('a press before the window loses the beat it is nearest, and that beat only; a correction in its window is free', () => {
    const s = newRhythm(cfg);
    let ev = pressAt(s, cfg, beatAt(cfg, 3) - cfg.window * 1.01);
    expect(kinds(ev, 'early')).toEqual([3]);
    expect(s.marks[3]).toBe('miss');
    expect(s.hits).toBe(0);
    // On the beat now (a correction): that beat is lost already, and the press costs nothing more.
    ev = pressAt(s, cfg, beatAt(cfg, 3));
    expect(ev.filter((e) => e.kind !== 'click')).toEqual([]);
    // The next beat is untouched.
    expect(s.marks[4]).toBe(null);
    ev = pressAt(s, cfg, beatAt(cfg, 4));
    expect(kinds(ev, 'hit')).toEqual([4]);
    // Early, then past the window: not a correction but one press too many, so the next beat goes.
    const t = newRhythm(cfg);
    pressAt(t, cfg, beatAt(cfg, 3) - cfg.window * 1.01);
    ev = pressAt(t, cfg, beatAt(cfg, 3) + cfg.window * 1.2);
    expect(kinds(ev, 'extra')).toEqual([4]);
    expect(t.marks[4]).toBe('miss');
  });

  it('a press after a beat already gone by is TOO LATE and costs nothing; a second one there is one too many', () => {
    const s = newRhythm(cfg);
    const ev = pressAt(s, cfg, beatAt(cfg, 2) + 0.3);
    expect(kinds(ev, 'miss')).toEqual([0, 1, 2]);
    expect(kinds(ev, 'late')).toEqual([2]);
    expect(kinds(ev, 'early')).toEqual([]);
    expect(s.marks[3]).toBe(null);
    expect(kinds(pressAt(s, cfg, beatAt(cfg, 3)), 'hit')).toEqual([3]);
    // A late player pays once a beat: every press 0.25 s late, nothing but TOO LATE.
    const late = play(cfg, Array.from({ length: cfg.beats }, (_, k) => beatAt(cfg, k) + 0.25));
    expect(late.s.hits).toBe(0);
    expect(kinds(late.events, 'late')).toEqual(Array.from({ length: cfg.beats }, (_, k) => k));
    expect(kinds(late.events, 'extra')).toEqual([]);
    // The same press twice, past the bounce: the second loses the next beat.
    const t = newRhythm(cfg);
    pressAt(t, cfg, beatAt(cfg, 2) + 0.25);
    expect(kinds(pressAt(t, cfg, beatAt(cfg, 2) + 0.25 + STORY.RHYTHM.BOUNCE + 0.02), 'extra')).toEqual([3]);
  });

  it('one press a beat: a second press for a beat struck loses the next beat, in its window or after it, unless it is a bounce', () => {
    const B = STORY.RHYTHM.BOUNCE;
    const s = newRhythm(cfg);
    pressAt(s, cfg, beatAt(cfg, 1));
    // A bounce (the same finger or key down again within BOUNCE s): unseen and free.
    expect(pressAt(s, cfg, beatAt(cfg, 1) + B - 0.02).filter((e) => e.kind !== 'click')).toEqual([]);
    expect(s.marks[2]).toBe(null);
    // Past the bounce, still in beat 1's window: one press too many, beat 2 is lost.
    let ev = pressAt(s, cfg, beatAt(cfg, 1) + B + 0.02);
    expect(B + 0.02).toBeLessThan(cfg.window);
    expect(kinds(ev, 'extra')).toEqual([2]);
    expect(kinds(ev, 'late')).toEqual([]);
    expect(s.hits).toBe(1);
    expect(s.marks[2]).toBe('miss');
    // Another, past the window: beat 2 is judged already, so it is only late, and beat 3 is untouched.
    expect(kinds(pressAt(s, cfg, beatAt(cfg, 1) + 0.35), 'late')).toEqual([1]);
    expect(s.marks[3]).toBe(null);
    // Beat 2's own press costs nothing more (a late player of a beat lost pays once), and beat 3 strikes.
    expect(pressAt(s, cfg, beatAt(cfg, 2)).filter((e) => e.kind !== 'click')).toEqual([]);
    expect(kinds(pressAt(s, cfg, beatAt(cfg, 3)), 'hit')).toEqual([3]);
    // Two presses straddling a beat, both inside SQUIRE's window and more than a bounce apart: the
    // first strikes it, the second loses the next.
    const sq = cfgFor(PARADE_RHYTHM, 'squire');
    expect(0.11).toBeLessThan(sq.window);
    expect(0.22).toBeGreaterThan(sq.bounce);
    const q = newRhythm(sq);
    expect(kinds(pressAt(q, sq, beatAt(sq, 4) - 0.11), 'hit')).toEqual([4]);
    expect(kinds(pressAt(q, sq, beatAt(sq, 4) + 0.11), 'extra')).toEqual([5]);
    // After the last beat struck there is no next beat: nothing in its window, TOO LATE after it.
    const t = newRhythm(cfg);
    const last = cfg.beats - 1;
    pressAt(t, cfg, beatAt(cfg, last));
    expect(pressAt(t, cfg, beatAt(cfg, last) + B + 0.02).filter((e) => e.kind !== 'click')).toEqual([]);
    expect(kinds(pressAt(t, cfg, beatAt(cfg, last) + 0.3), 'late')).toEqual([last]);
    expect(t.marks[last]).toBe('hit');
  });

  it('a press exactly half way between two beats belongs to the earlier, however the steps summed the time', () => {
    // The parade's half beat is 25 frames: a press can land on it exactly.
    expect((beatInterval(cfg) / 2 / DT) % 1).toBeCloseTo(0, 9);
    for (const late of [false, true]) {
      // Beat 2 struck (or gone by), then a press on the frame half way to beat 3, by steps of one frame.
      const s = newRhythm(cfg);
      if (!late) pressAt(s, cfg, beatAt(cfg, 2));
      const mid = beatAt(cfg, 2) + beatInterval(cfg) / 2;
      const ev = pressAt(s, cfg, mid);
      expect(Math.abs(s.time - mid)).toBeLessThan(1e-9);
      // Struck: one too many for beat 2 (it costs beat 3); gone by: late for beat 2, free.
      expect(kinds(ev, late ? 'late' : 'extra'), `late ${late}`).toEqual(late ? [2] : [3]);
      expect(kinds(ev, 'early')).toEqual([]);
    }
  });

  it('a press in the count-in or after the last beat says and costs nothing', () => {
    let s = newRhythm(cfg);
    expect(pressAt(s, cfg, -T).filter((e) => e.kind !== 'click')).toEqual([]);
    expect(s.marks.every((m) => m === null)).toBe(true);
    s = newRhythm(cfg);
    const last = cfg.beats - 1;
    // Still nearest the last beat: TOO LATE; past its half, nearest no beat: nothing.
    expect(kinds(pressAt(s, cfg, beatAt(cfg, last) + 0.3), 'late')).toEqual([last]);
    expect(pressAt(s, cfg, beatAt(cfg, last) + T / 2 + 0.02)).toEqual([]);
  });

  it('judges every beat exactly once, however it is pressed', () => {
    const rng = new Rng(7);
    for (let run = 0; run < 20; run++) {
      const times: number[] = [];
      for (let t = -2; t < beatAt(cfg, cfg.beats); t += 0.05 + rng.next() * 0.6) times.push(t);
      const { s, events } = play(cfg, times);
      const judged = events.filter((e) => e.kind === 'hit' || e.kind === 'miss' || e.kind === 'early' || e.kind === 'extra').map((e) => e.beat);
      expect([...judged].sort((a, b) => a - b)).toEqual(Array.from({ length: cfg.beats }, (_, k) => k));
      expect(s.marks.every((m) => m !== null)).toBe(true);
      expect(s.hits).toBe(kinds(events, 'hit').length);
      expect(s.hitAt).toHaveLength(s.hits);
    }
  });

  it('counts in with two clicks on the beats before beat 0, after the first cue has come in, then clicks every beat', () => {
    const { events } = play(cfg, []);
    expect(kinds(events, 'click')).toEqual(Array.from({ length: STORY.RHYTHM.COUNT_IN + cfg.beats }, (_, k) => k - STORY.RHYTHM.COUNT_IN));
    const s = newRhythm(cfg);
    expect(s.time).toBe(-STORY.RHYTHM.START_DELAY);
    const ev = until(s, cfg, beatAt(cfg, -STORY.RHYTHM.COUNT_IN) + 2 * DT);
    expect(kinds(ev, 'click')).toEqual([-STORY.RHYTHM.COUNT_IN]);
  });

  it('ends END_HOLD s after the last beat, won with NEED beats struck', () => {
    const s = newRhythm(cfg);
    const end = beatAt(cfg, cfg.beats - 1) + STORY.RHYTHM.END_HOLD;
    until(s, cfg, end);
    expect(s.ended).toBe(false);
    stepRhythm(s, cfg, false, DT);
    expect(s.ended).toBe(true);
    expect(s.time).toBeGreaterThan(end);
    expect(stepRhythm(s, cfg, true, DT)).toEqual([]);
    expect(rhythmWon(s, cfg)).toBe(false);
    expect(rhythmWon({ ...s, hits: cfg.need }, cfg)).toBe(true);
  });

  it('OPTIONS > DIFFICULTY scales the window and the tempo: a press 0.2 s early strikes at SQUIRE only', () => {
    for (const d of DIFFICULTIES) {
      const c = cfgFor(PARADE_RHYTHM, d);
      expect(c.window).toBe(STORY.RHYTHM.WINDOW * DIFFICULTY.LEVELS[d].RHYTHM_WINDOW);
      expect(c.bpm).toBe(PARADE_RHYTHM.bpm * DIFFICULTY.LEVELS[d].RHYTHM_TEMPO);
      // Without a tempo factor, the level's own.
      expect(rhythmConfig(PARADE_RHYTHM, STORY.RHYTHM, 1).bpm).toBe(PARADE_RHYTHM.bpm);
      const s = newRhythm(c);
      const ev = pressAt(s, c, beatAt(c, 2) - 0.2);
      expect(kinds(ev, d === 'squire' ? 'hit' : 'early'), d).toEqual([2]);
    }
  });

  it("keeps every difficulty's window under a quarter beat of either game, and the timing in step with the tracks and the count-in", () => {
    // Two presses straddling a beat can never both be inside its window, nor a tapper at a rhythm
    // of his own strike beats with presses a quarter beat off (DECISIONS.md, the beat games' SQUIRE).
    for (const [, o] of LEVELS) for (const d of DIFFICULTIES) expect(cfgFor(o, d).window, d).toBeLessThan(beatInterval(cfgFor(o, d)) / 4);
    const slowest = Math.min(...LEVELS.flatMap(([, o]) => DIFFICULTIES.map((d) => cfgFor(o, d).bpm)));
    expect(slowest).toBe(Math.min(...LEVELS.map(([, o]) => o.bpm)) * DIFFICULTY.LEVELS.squire.RHYTHM_TEMPO);
    // The first cue enters at the far end of the longest track; both count-in clicks sound, at the slowest tempo too.
    expect(STORY.RHYTHM.START_DELAY).toBeGreaterThanOrEqual(STORY.RHYTHM.TRACK / STORY.RHYTHM.CUE_SPEED);
    expect(STORY.RHYTHM.START_DELAY).toBeGreaterThan((STORY.RHYTHM.COUNT_IN * 60) / slowest);
    // The last beat is judged before the end.
    expect(STORY.RHYTHM.END_HOLD).toBeGreaterThan(STORY.RHYTHM.WINDOW * MAX_FACTOR);
  });

  /**
   * The slowest steady rate, as a share of the beat, that the sweep below finds no win under at
   * each difficulty (DECISIONS.md, the beat games: the first wins come at about 0.82, 0.82 and 0.96
   * of the beat, a hand pressing about once a beat, which is playing; SQUIRE's at 0.74 before its
   * tempo and window changed on 2026-12-13).
   */
  const STEADY_BOUND: Record<Difficulty, number> = { squire: 0.8, knight: 0.8, crusader: 0.93 };

  it('playFast gives the hits of a game played at 60 steps a second', () => {
    const rng = new Rng(4);
    for (const [, o] of LEVELS) {
      for (const d of DIFFICULTIES) {
        const c = cfgFor(o, d);
        for (let run = 0; run < 40; run++) {
          const times = unevenPresses(c, 0.1, 0.9, rng);
          expect(playFast(c, times), `${d} ${run}`).toBe(play(c, times).s.hits);
        }
      }
    }
  });

  for (const [name, o] of LEVELS) {
    it(`${name}: no steady rate of pressing under STEADY_BOUND of the beat, nor from 1.2 to 2 beats, wins, from any start, at any difficulty; one press a beat on time does`, () => {
      for (const d of DIFFICULTIES) {
        const c = cfgFor(o, d);
        const T = beatInterval(c);
        const top = Math.floor(STEADY_BOUND[d] * T * 1000);
        // Every rate from 0.15 s up, and from 1.2 to 2 beats (a press every beat and a bit, every
        // other beat), in 1 ms steps, each from 60 starts across its gap.
        const rates = [
          ...Array.from({ length: top - 150 + 1 }, (_, k) => 150 + k),
          ...Array.from({ length: Math.floor(2 * T * 1000) - Math.ceil(1.2 * T * 1000) + 1 }, (_, k) => Math.ceil(1.2 * T * 1000) + k),
        ];
        for (const ms of rates) {
          const rate = ms / 1000;
          for (let ph = 0; ph < 60; ph++) {
            const hits = playFast(c, steadyPresses(c, rate, (ph / 60) * rate));
            if (hits >= c.need) expect(hits, `${d}, every ${rate} s, phase ${ph}`).toBeLessThan(c.need);
          }
        }
        const { s } = play(
          c,
          Array.from({ length: c.beats }, (_, k) => beatAt(c, k)),
        );
        expect(s.hits).toBe(c.beats);
        expect(rhythmWon(s, c)).toBe(true);
      }
    });

    it(`${name}: a mash with gaps as uneven as a hand's never wins at any difficulty, whatever the seed; a hand's error and its bounces still strike every beat`, () => {
      for (const d of DIFFICULTIES) {
        const c = cfgFor(o, d);
        // From six presses a second to under two, each gap drawn anew, from a random start, on
        // three seeds (100 seeds x 300 games found no win either: DECISIONS.md).
        for (const seed of [1, 2, 3]) {
          const rng = new Rng(seed);
          for (const [lo, hi] of [
            [0.15, 0.4],
            [0.3, 0.5],
            [0.4, 0.55],
            [0.5, 0.6],
            [0.15, 0.6],
          ] as const) {
            for (let run = 0; run < 200; run++) {
              const hits = playFast(c, unevenPresses(c, lo, hi, rng));
              if (hits >= c.need) expect(hits, `${d}, seed ${seed}, gaps ${lo} to ${hi} s, run ${run}`).toBeLessThan(c.need);
            }
          }
        }
      }
      // One press a beat, each off by up to 0.12 s either way (inside KNIGHT's window), half of
      // them with a bounce 0.02 to 0.08 s after (judged on the frames, at most BOUNCE after): every
      // beat struck.
      const rng = new Rng(11);
      const c = cfgFor(o, 'knight');
      for (let run = 0; run < 50; run++) {
        const times: number[] = [];
        for (let k = 0; k < c.beats; k++) {
          const t = beatAt(c, k) + (rng.next() * 2 - 1) * 0.12;
          times.push(t);
          if (rng.next() < 0.5) times.push(t + 0.02 + rng.next() * 0.06);
        }
        const { s, events } = play(c, times);
        expect(s.hits).toBe(c.beats);
        expect(kinds(events, 'extra')).toEqual([]);
      }
    });
  }
});

/**
 * The upright views: two under DISPLAY.MIN_WIDTH, at MAX_ASPECT (180 x 291 and 187 x 302:
 * narrower than any screen of 192 x 310 device px gives now, computeViewport's floor; kept as the
 * narrowest the boards are known to fit, the parade's miss line included), the smallest phone
 * otherwise (MIN_WIDTH, MAX_ASPECT) up to the default capture, a tall one, the harness's (200 x
 * 430), and the widest (270: a window under the 2x gap, core/app/display.ts), short and tall.
 */
const UPRIGHT: Array<[number, number]> = [
  [180, 291],
  [187, 302],
  [192, 310],
  [200, 323],
  [211, 341],
  [216, 348],
  [216, 400],
  [216, 514],
  [200, 430],
  [270, 437],
  [270, 643],
];
/** The farthest a cue goes past the hit frame unjudged: the widest window at CUE_SPEED. */
const MAX_PAST = STORY.RHYTHM.WINDOW * MAX_FACTOR * STORY.RHYTHM.CUE_SPEED;

describe('the beat games upright (ui/minigames/sideways.ts rhythmUpright)', () => {
  const statuses = LEVELS.flatMap(([, o]) => rhythmStatuses(o));
  const widestScore = Math.max(...LEVELS.map(([, o]) => textW(rhythmScore(o.beats, o.beats, o.need))));

  for (const [w, h] of UPRIGHT) {
    it(`keeps every line inside the box and off the track at ${w} x ${h}`, () => {
      const r = rhythmUpright(w, h);
      const box = r.box;
      const inBox = (y0: number, y1: number) => y0 >= box.y + 2 && y1 <= box.y + box.h - 2;
      expect(box.x).toBeGreaterThanOrEqual(0);
      expect(box.x + box.w).toBeLessThanOrEqual(w);
      expect(box.y + box.h).toBeLessThanOrEqual(h - 4);
      expect([r.dx, r.dy]).toEqual([0, -1]);
      // Every text is centred on the screen: the box's middle.
      expect(box.x + box.w / 2).toBe(w / 2);
      expect(Math.abs(r.hitX - w / 2)).toBeLessThanOrEqual(0.5);
      // The hit frame inside the box; the track down to it from under the title, no longer than the longest.
      expect(inBox(r.hitY - RHYTHM_FRAME_HALF, r.hitY + RHYTHM_FRAME_HALF)).toBe(true);
      expect(r.track).toBeLessThanOrEqual(STORY.RHYTHM.TRACK);
      expect(r.hitY - r.track - 4).toBeGreaterThanOrEqual(r.titleY + 8 + 2);
      if (h >= 400) expect(r.track).toBe(STORY.RHYTHM.TRACK);
      // Under the frame and under the lowest a cue goes unjudged, top to bottom: the status, the
      // score and the hint, each inside the box and as wide as their widest text.
      expect(r.statusY - 4).toBeGreaterThan(r.hitY + Math.max(RHYTHM_FRAME_HALF, MAX_PAST + 4));
      expect(r.scoreY).toBeGreaterThan(r.statusY + 4 + 2);
      expect(r.hintY - 4).toBeGreaterThan(r.scoreY + 8 + 2);
      expect(inBox(r.statusY - 4, r.hintY + 4)).toBe(true);
      expect(r.statusW).toBeLessThanOrEqual(box.w - 8);
      for (const s of statuses) expect(textW(s), s).toBeLessThanOrEqual(r.statusW);
      expect(widestScore).toBeLessThanOrEqual(r.statusW);
      for (const s of Object.values(RHYTHM_HINT)) expect(textW(s), s).toBeLessThanOrEqual(r.statusW);
      // The banners: beside the track's rails, under the title, above the box.
      const [left, right] = r.tearZones;
      expect(left.w).toBeGreaterThanOrEqual(0);
      expect(right.w).toBeGreaterThanOrEqual(0);
      expect(left.x).toBeGreaterThanOrEqual(box.x + 2);
      expect(left.x + left.w + RHYTHM_BANNER.W).toBeLessThan(r.hitX - RHYTHM_RAIL);
      expect(right.x).toBeGreaterThan(r.hitX + RHYTHM_RAIL);
      expect(right.x + right.w + RHYTHM_BANNER.W).toBeLessThanOrEqual(box.x + box.w - 2);
      expect(RHYTHM_RAIL).toBeGreaterThan(RHYTHM_CUE_HALF);
      expect(r.tearTop).toBeGreaterThanOrEqual(r.titleY + 8 + 2);
      expect(r.tearTop + r.tearBand + RHYTHM_BANNER.H).toBeLessThanOrEqual(r.tearFloor);
      expect(r.tearFloor).toBeLessThan(box.y);
      // Zampanò at the box's left: inside it, over the status, under the banners, left of the hit
      // line, which starts clear of the rails and of a cue at the hit frame.
      const F = RHYTHM_FIGURE;
      const fig = { x: r.figureX - F.LEFT, y: r.figureY - F.UP, w: F.LEFT + F.REACH, h: F.UP + F.DIP };
      expect(fig.x).toBeGreaterThanOrEqual(box.x + 2);
      expect(fig.y).toBeGreaterThanOrEqual(box.y + 2);
      expect(fig.x + fig.w).toBeLessThanOrEqual(box.x + box.w - 2);
      expect(r.figureY + F.DIP).toBeLessThanOrEqual(r.statusY - 4);
      expect(fig.x + fig.w + 2).toBeLessThanOrEqual(r.lineX0);
      expect(r.lineX0).toBeLessThan(r.hitX - RHYTHM_RAIL);
      expect(r.lineX0).toBeLessThan(r.hitX - RHYTHM_CUE_HALF - 2);
      expect(fig.y).toBeGreaterThan(r.tearFloor);
      // The title shows with no notice over it, and one reaching past its top hides it.
      expect(rhythmTitleClear(r, 0)).toBe(true);
      expect(rhythmTitleClear(r, r.titleY + 2)).toBe(true);
      expect(rhythmTitleClear(r, r.titleY + 3)).toBe(false);
    });
  }

  it('fits each level\'s cue word in the track and each ending in two banner lines', () => {
    expect(RHYTHM_BANNER).toEqual({ W: SPRITES.banner.w, H: SPRITES.banner.h });
    for (const [, o] of LEVELS) {
      expect(textW(o.cue ?? 'RAISE')).toBeLessThanOrEqual(RHYTHM_CUE_HALF * 2);
      for (const line of [o.won, o.lost]) {
        expect(line).toBe(line.toUpperCase());
        expect(line.length).toBeLessThanOrEqual(36);
        // Word-wrapped as the banner does on the narrowest screen.
        const max = Math.floor(bannerTextWidth(192) / 8);
        const rows = line.split(' ').reduce<string[]>((acc, word) => {
          const last = acc[acc.length - 1];
          if (last !== undefined && `${last} ${word}`.length <= max) acc[acc.length - 1] = `${last} ${word}`;
          else acc.push(word);
          return acc;
        }, []);
        expect(rows.length, line).toBeLessThanOrEqual(2);
      }
    }
  });
});

type PlayOpts = { volume?: number; rate?: number; always?: boolean };
/** What AudioEngine.play gives: a voice, or null (no AudioContext: the headless harness, before the first tap). */
type Player = (s: string, o?: PlayOpts) => { stop(): void } | null;

/**
 * The little of a StoryScene the game uses. `costume`: who the dream's Zampanò is (`?as=`; the
 * same key by default); `play`: the audio engine's answer (null: no sound, as in the harness).
 */
function scene(difficulty: Difficulty = 'knight', play: Player = () => null, costume: (k: string) => string = (k) => k) {
  const input = new Input();
  const sounds: string[] = [];
  const audio = {
    play: (s: string, o?: PlayOpts) => {
      sounds.push(s);
      return play(s, o);
    },
  };
  const ctx = { game: { input, difficulty, audio }, costume } as unknown as StoryScene;
  return { ctx, input, sounds };
}

type Shown = { visible: boolean; alpha: number; position: { x: number; y: number }; anchor: { x: number; y: number } };
type Peek = {
  s: RhythmState;
  cfg: RhythmConfig;
  feedbackText: string;
  view: { hint: { text: string }; status: { text: string }; title: { visible: boolean }; banners: Shown[]; L: RhythmLayout };
};
const peek = (g: RhythmGame) => g as unknown as Peek;

function step(g: RhythmGame, ctx: StoryScene, p?: Autopilot): ReturnType<RhythmGame['update']> {
  if (p) g.pilot(DT, ctx, p);
  g.time += DT;
  return g.update(DT, ctx);
}

/** Steps until the game's clock passes `t`. */
function stepTo(g: RhythmGame, ctx: StoryScene, t: number): void {
  while (g.time + DT < t - 1e-9) step(g, ctx);
}

describe('the beat games: the game (story/minigames/rhythm.ts)', () => {
  it('lost, each offers TRY AGAIN (a fresh game from its factory) or GO ON', () => {
    const a = parade();
    const b = parade();
    expect(a.retry).toBe(true);
    expect(rowing().retry).toBe(true);
    // A fresh game each time: TRY AGAIN starts from the count-in.
    expect(a).not.toBe(b);
    expect(a.time).toBeLessThan(0);
  });

  it('takes a finger anywhere on the screen where it goes down, and its lifting no more', () => {
    const { ctx, input } = scene();
    const g = new RhythmGame(PARADE_RHYTHM);
    g.layout(216, 400);
    g.start(ctx);
    stepTo(g, ctx, 0);
    // At the very top of the screen, far from the box.
    input.pushPress(108, 10);
    step(g, ctx);
    expect(peek(g).s.hits).toBe(1);
    // The finger lifts just before beat 1, inside its window: were a lift a press, it would strike it.
    stepTo(g, ctx, beatAt(peek(g).cfg, 1) - 0.05);
    input.pushRelease(108, 10);
    step(g, ctx);
    expect(peek(g).s.marks[1]).toBe(null);
    expect(peek(g).s.hits).toBe(1);
    // Held sideways too.
    g.fit(430, 200);
    stepTo(g, ctx, beatAt(peek(g).cfg, 1));
    input.pushPress(400, 60);
    step(g, ctx);
    expect(peek(g).s.hits).toBe(2);
  });

  it('takes Space, Enter, J, X and the arrows; both queues drained in one step', () => {
    const { ctx, input } = scene();
    const g = new RhythmGame(ROWING_RHYTHM);
    g.layout(216, 400);
    g.start(ctx);
    const cfg = peek(g).cfg;
    for (const [k, a] of (['confirm', 'up', 'right'] as const).entries()) {
      stepTo(g, ctx, beatAt(cfg, k));
      input.trigger(a);
      if (k === 0) input.trigger('pee');
      step(g, ctx);
      // Nothing left queued for a later step.
      for (const left of ['confirm', 'up', 'right', 'pee'] as const) expect(input.consume(left), `${a}: ${left}`).toBe(false);
    }
    expect(peek(g).s.hits).toBe(3);
    expect(peek(g).s.marks[3]).toBe(null);
  });

  it('words its hint for the input in use, shows the feedback a while, and draws without changing anything', () => {
    const { ctx, input } = scene();
    const g = new RhythmGame(PARADE_RHYTHM);
    g.layout(216, 400);
    g.start(ctx);
    expect(g.objective).toBe(PARADE_RHYTHM.objective);
    expect(g.keyObjective).toBe('');
    expect(g.hushMusic).toBe(true);
    expect(g.ending).toEqual({ won: PARADE_RHYTHM.won, lost: PARADE_RHYTHM.lost });
    step(g, ctx);
    expect(peek(g).view.hint.text).toBe(RHYTHM_HINT.keys);
    g.touch = true;
    step(g, ctx);
    expect(peek(g).view.hint.text).toBe(RHYTHM_HINT.touch);
    // A press too early: TOO EARLY, then gone.
    stepTo(g, ctx, -0.3);
    input.trigger('confirm');
    step(g, ctx);
    expect(peek(g).view.status.text).toBe('TOO EARLY');
    const before = JSON.stringify(peek(g).s);
    g.redraw();
    g.redraw();
    expect(JSON.stringify(peek(g).s)).toBe(before);
    stepTo(g, ctx, g.time + STORY.RHYTHM.FEEDBACK + 2 * DT);
    expect(peek(g).view.status.text).toBe('');
  });

  it('draws each banner, top-left, inside its zone: under the title, above the box upright and the track sideways, fading', () => {
    for (const [w, h] of [[192, 310], [216, 400], [341, 211], [320, 198], [430, 200], [523, 235]] as const) {
      const { ctx, input } = scene();
      const g = new RhythmGame(PARADE_RHYTHM);
      g.layout(w, h);
      g.start(ctx);
      const { cfg, view } = peek(g);
      let shown = 0;
      let next = 0;
      // Every beat struck on time, every frame looked at.
      while (step(g, ctx) === 'running') {
        if (next < cfg.beats && g.time + DT >= beatAt(cfg, next)) {
          input.trigger('confirm');
          next++;
        }
        for (const b of view.banners) {
          if (!b.visible) continue;
          shown++;
          const L = view.L;
          const left = b.position.x - b.anchor.x * RHYTHM_BANNER.W;
          const top = b.position.y - b.anchor.y * RHYTHM_BANNER.H;
          const where = `${w} x ${h} at ${g.time.toFixed(2)} s`;
          expect(L.tearZones.some((z) => left >= z.x && left <= z.x + z.w), where).toBe(true);
          expect(top, where).toBeGreaterThanOrEqual(L.tearTop);
          expect(top + RHYTHM_BANNER.H, where).toBeLessThanOrEqual(L.tearFloor);
          expect(b.alpha, where).toBeGreaterThan(0);
          expect(b.alpha, where).toBeLessThanOrEqual(1);
        }
      }
      expect(peek(g).s.hits).toBe(cfg.beats);
      // Each banner shows about STORY.RHYTHM.BANNER.LIFE s.
      expect(shown).toBeGreaterThan(cfg.beats * STORY.RHYTHM.BANNER.LIFE * 50);
    }
  });

  for (const [name, o] of LEVELS) {
    it(`${name}: the autopilot wins at skill 0.7, and at no skill on CRUSADER loses now and then`, () => {
      const results = (skill: number, d: Difficulty, seeds: number) => {
        const out: string[] = [];
        for (let seed = 1; seed <= seeds; seed++) {
          const { ctx } = scene(d);
          const g = new RhythmGame(o);
          g.layout(216, 400);
          g.start(ctx);
          const p = new Autopilot({ ...DEFAULT_POLICY, skill, seed });
          let r = step(g, ctx, p);
          while (r === 'running') r = step(g, ctx, p);
          out.push(r);
        }
        return out;
      };
      for (const d of DIFFICULTIES) expect(results(0.7, d, 10).every((r) => r === 'won'), d).toBe(true);
      const clumsy = results(0, 'crusader', 30);
      expect(clumsy).toContain('lost');
      expect(clumsy).toContain('won');
    });
  }

  /** A whole game played at 60 steps a second, pressing on `beats`: what was played and stopped, step by step (beat positions). */
  function listen(o: RhythmOptions, d: Difficulty, beats: readonly number[]) {
    const log: Array<{ what: 'play' | 'stop'; s: string; volume?: number; rate?: number; from: number; to: number }> = [];
    let from = 0;
    let to = 0;
    const { ctx, input } = scene(d, (name, opts) => {
      log.push({ what: 'play', s: name, volume: opts?.volume, rate: opts?.rate, from, to });
      return { stop: () => log.push({ what: 'stop', s: name, from, to }) };
    });
    const g = new RhythmGame(o);
    g.layout(216, 400);
    g.start(ctx);
    const { cfg } = peek(g);
    const T = beatInterval(cfg);
    let next = 0;
    let r: ReturnType<RhythmGame['update']> = 'running';
    while (r === 'running') {
      if (next < beats.length && g.time + DT >= beatAt(cfg, beats[next]!)) {
        input.trigger('confirm');
        next++;
      }
      from = peek(g).s.time / T;
      to = (peek(g).s.time + DT) / T;
      r = step(g, ctx);
    }
    return { g, ctx, log, r };
  }

  it("plays the parade's Veni Creator on its own beats: each note in the step its beat position reaches, the clicks softer once the beats start", () => {
    for (const d of DIFFICULTIES) {
      const { g, log } = listen(PARADE_RHYTHM, d, []);
      const chants = VENI_CREATOR.filter((n) => n.voice === 'chant');
      const sung = log.filter((e) => e.what === 'play' && e.s === 'beatChant');
      expect(sung.map((e) => e.rate), d).toEqual(chants.map((n) => pitchRate(n.pitch)));
      expect(sung.map((e) => e.volume), d).toEqual(chants.map((n) => n.volume));
      // In the step where the game's clock first reaches the note's beat position (the same step as its beat's click).
      const clickSteps = new Set(log.filter((e) => e.what === 'play' && e.s === 'click').map((e) => e.from));
      sung.forEach((e, k) => {
        const at = chants[k]!.at;
        expect(at, `${d} note ${k}`).toBeGreaterThan(e.from - 1e-9);
        expect(at, `${d} note ${k}`).toBeLessThanOrEqual(e.to + 1e-9);
        if (Number.isInteger(at)) expect(clickSteps.has(e.from), `${d} note ${k} with its beat's click`).toBe(true);
      });
      expect(log.filter((e) => e.what === 'play' && e.s === 'beatDrone')).toHaveLength(4);
      const clicks = log.filter((e) => e.what === 'play' && e.s === 'click').map((e) => e.volume);
      expect(clicks).toEqual([...Array(STORY.RHYTHM.COUNT_IN).fill(STORY.RHYTHM.CLICK.COUNT_IN), ...Array(12).fill(STORY.RHYTHM.CLICK.BEAT)]);
      expect(STORY.RHYTHM.CLICK.BEAT).toBeLessThan(STORY.RHYTHM.CLICK.COUNT_IN);
      // Legato: each chant note but the last stopped once, just before the next one starts; the drones likewise.
      for (const voice of ['beatChant', 'beatDrone']) {
        const seq = log.filter((e) => e.s === voice).map((e) => e.what);
        const plays = seq.filter((w) => w === 'play').length;
        expect(seq, `${d} ${voice}`).toEqual(Array.from({ length: plays * 2 - 1 }, (_, k) => (k % 2 === 0 ? 'play' : 'stop')));
      }
      // Over or torn down (TRY AGAIN, RESTART, SKIP, QUIT, the end of the hold): the last of each stops.
      g.end();
      expect(log.slice(-2).map((e) => `${e.what} ${e.s}`).sort(), d).toEqual(['stop beatChant', 'stop beatDrone']);
      g.end();
      expect(log.filter((e) => e.what === 'stop')).toHaveLength(chants.length + 4);
    }
  });

  it("plays the rowing's horn on the count-in, a fifth down on its second click, and the drum on every beat; no chant", () => {
    const { log } = listen(ROWING_RHYTHM, 'knight', []);
    const calls = log.filter((e) => e.what === 'play' && e.s === 'beatCall');
    expect(calls.map((e) => e.rate)).toEqual([1, pitchRate(-7)]);
    expect(ROWING_CALL.filter((n) => n.voice === 'call').map((n) => n.at)).toEqual([-2, -1]);
    expect(log.filter((e) => e.what === 'play' && e.s === 'beatDrum')).toHaveLength(14);
    expect(log.some((e) => e.s === 'beatChant' || e.s === 'beatDrone')).toBe(false);
    // The drum and the horn ring out by themselves: nothing is stopped.
    expect(log.filter((e) => e.what === 'stop')).toEqual([]);
  });

  it('without sound (no AudioContext: play gives null) a whole game runs and ends exactly as with it', () => {
    for (const [, o] of LEVELS) {
      const beats = [0, 1, 2, 4, 5, 7, 8, 9, 11];
      const heard = listen(o, 'knight', beats);
      const { ctx, input } = scene('knight');
      const g = new RhythmGame(o);
      g.layout(216, 400);
      g.start(ctx);
      const { cfg } = peek(g);
      let next = 0;
      let r: ReturnType<RhythmGame['update']> = 'running';
      while (r === 'running') {
        if (next < beats.length && g.time + DT >= beatAt(cfg, beats[next]!)) {
          input.trigger('confirm');
          next++;
        }
        r = step(g, ctx);
      }
      expect(r).toBe(heard.r);
      expect(peek(g).s.marks).toEqual(peek(heard.g).s.marks);
      expect(peek(g).s.hitAt).toEqual(peek(heard.g).s.hitAt);
      expect(() => g.end()).not.toThrow();
    }
  });

  it('puts Zampanò on the board in the costume the scene gives him (?as=): marching in the parade, rowing in the rowing; the stage keeps its own off', () => {
    for (const [o, pose] of [
      [PARADE_RHYTHM, 'march'],
      [ROWING_RHYTHM, 'row'],
    ] as const) {
      // Played as Sbrimbrulòn: his own armour.
      const { ctx, input } = scene('knight', () => null, (k) => (k === 'zampanoKnight' ? 'sbrimbrulonKnight' : k));
      const g = new RhythmGame(o);
      expect(g.hidesPlayer).toBe(true);
      g.layout(216, 400);
      const view = peek(g).view as unknown as RhythmView;
      const set = vi.spyOn(view, 'setFigure');
      g.start(ctx);
      expect(set).toHaveBeenCalledWith('sbrimbrulonKnight', pose);
      // He is drawn every step, struck beats and all, without a hitch.
      const { cfg } = peek(g);
      let r: ReturnType<RhythmGame['update']> = 'running';
      let next = 0;
      while (r === 'running') {
        if (next < cfg.beats && g.time + DT >= beatAt(cfg, next)) {
          input.trigger('confirm');
          next++;
        }
        r = step(g, ctx);
      }
      expect(r).toBe('won');
    }
  });

  it('steps its title aside while a notice is over it upright, and shows it again when the notice goes; nothing else moves', () => {
    const { ctx } = scene();
    const g = new RhythmGame(PARADE_RHYTHM);
    g.layout(180, 291);
    g.start(ctx);
    const { view } = peek(g);
    const L = view.L;
    const before = JSON.stringify(L);
    g.redraw();
    expect(view.title.visible).toBe(true);
    g.noticesBottom = L.titleY + 3;
    g.redraw();
    expect(view.title.visible).toBe(false);
    expect(JSON.stringify(view.L)).toBe(before);
    g.noticesBottom = 0;
    g.redraw();
    expect(view.title.visible).toBe(true);
    // Sideways the notices keep beside the meters (noticesBottom 0): the title always shows.
    g.fit(430, 200);
    g.redraw();
    expect(view.title.visible).toBe(true);
  });
});

describe("the beat games: Zampanò's poses on the board (ui/minigames/beatFigure.ts)", () => {
  it('stands and breathes through the count-in: the standing poses loop on the seconds since the start, never a negative clock', () => {
    expect(poseClock(-STORY.RHYTHM.START_DELAY)).toBe(0);
    expect(poseClock(0)).toBeCloseTo(STORY.RHYTHM.START_DELAY, 9);
    for (const key of ['zampanoKnight', 'sbrimbrulonKnight', 'bagnaskizEmperor'] as const) {
      for (const anim of ['idle', 'sit'] as const) {
        const a = CHARACTERS[key].anims[anim]!;
        const frames = new Set<number>();
        for (let t = -STORY.RHYTHM.START_DELAY; t < 0; t += 0.05) frames.add(animationFrame(a, poseClock(t)));
        expect(frames.size, `${key} ${anim}`).toBeGreaterThan(1);
      }
    }
  });
  it('marches half a walk cycle for each beat struck, a left step then a right step, at its own holds, then stands', () => {
    const walk = CHARACTERS.zampano.anims.walk!;
    expect([0, 0.1, 0.18, 0.3].map((t) => marchFrame(walk, t, 1))).toEqual([0, 1, 2, 3]);
    expect(marchFrame(walk, 0.37, 1)).toBeNull();
    expect([0, 0.1, 0.18, 0.3].map((t) => marchFrame(walk, t, 2))).toEqual([4, 5, 6, 7]);
    expect(marchFrame(walk, 0.1, 3)).toBe(1);
    expect(marchFrame(walk, 0, 0)).toBeNull();
    expect(marchFrame(walk, -0.01, 1)).toBeNull();
    // A sheet with no holds of its own (4 frames at 9 fps): 2 frames a step, 1/9 s each.
    expect(marchFrame({ frames: 4, fps: 9, loop: true }, 0.12, 2)).toBe(3);
    // A step is over before the next beat at the fastest tempo.
    expect(marchFrame(walk, 60 / STORY.PARADE.BPM - 0.01, 1)).toBeNull();
  });

  it('pulls the oar through a stroke and holds it ready after', () => {
    expect(oarStroke(-0.1)).toBe(0);
    expect(oarStroke(0)).toBe(0);
    expect(oarStroke(OAR_STROKE)).toBe(0);
    expect(oarStroke(OAR_STROKE + 0.1)).toBe(0);
    expect(oarStroke(OAR_STROKE / 2)).toBeCloseTo(1, 9);
    for (let t = 0; t < OAR_STROKE; t += 0.01) {
      expect(oarStroke(t)).toBeGreaterThanOrEqual(0);
      expect(oarStroke(t)).toBeLessThanOrEqual(1);
    }
    // A stroke is over before the next beat at the rowing's tempo.
    expect(OAR_STROKE).toBeLessThan(60 / STORY.ROWING.BPM);
  });

  it('keeps room for him sideways too: the hit frame and the track never come near him', () => {
    for (const [w, h] of [
      [430, 200],
      [320, 198],
    ] as const) {
      const r = rhythmSideways(w, h);
      expect(r.figureX + RHYTHM_FIGURE.REACH + 2 + RHYTHM_PAST + RHYTHM_CUE_HALF).toBeLessThanOrEqual(r.hitX);
      expect(RHYTHM_PAST).toBeGreaterThanOrEqual(MAX_PAST);
    }
  });
});
