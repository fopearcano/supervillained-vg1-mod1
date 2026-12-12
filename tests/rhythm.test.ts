import { describe, expect, it, vi } from 'vitest';
import { DIFFICULTIES, DIFFICULTY, STORY, type Difficulty } from '../src/config';
import { Input } from '../src/core/input';
import { SPRITES } from '../src/core/assets/manifest';
import { Rng } from '../src/core/util/rng';
import type { StoryScene } from '../src/story/engine/storyScene';
import { PARADE_RHYTHM, RhythmGame, ROWING_RHYTHM, rhythmStatuses, type RhythmOptions } from '../src/story/minigames/rhythm';
import { Autopilot, DEFAULT_POLICY } from '../src/story/pilot/autopilot';
import { beatAt, beatInterval, newRhythm, rhythmConfig, rhythmWon, stepRhythm, type RhythmConfig, type RhythmEvent, type RhythmState } from '../src/systems/story/rhythm';
import { bannerTextWidth } from '../src/ui/minigames/resultBanner';
import { RHYTHM_HINT, rhythmScore } from '../src/ui/minigames/rhythmView';
import { RHYTHM_BANNER, RHYTHM_CUE_HALF, RHYTHM_FRAME_HALF, RHYTHM_RAIL, rhythmUpright, type RhythmLayout } from '../src/ui/minigames/sideways';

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
  }
  /** Anchored as the delivered banner's texture is (core/assets/manifest.ts: its foot, 2, 25 of 12 x 26) until set. */
  class Sprite extends Container {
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

const cfgFor = (o: RhythmOptions, d: Difficulty = 'knight'): RhythmConfig => rhythmConfig(o, STORY.RHYTHM, DIFFICULTY.LEVELS[d].RHYTHM_WINDOW);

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

  it('a press before the window loses the beat it is nearest, and that beat only', () => {
    const s = newRhythm(cfg);
    let ev = pressAt(s, cfg, beatAt(cfg, 3) - cfg.window * 1.01);
    expect(kinds(ev, 'early')).toEqual([3]);
    expect(s.marks[3]).toBe('miss');
    expect(s.hits).toBe(0);
    // On the beat now: that beat is lost already, and the press costs nothing more.
    ev = pressAt(s, cfg, beatAt(cfg, 3));
    expect(ev.filter((e) => e.kind !== 'click')).toEqual([]);
    // The next beat is untouched.
    expect(s.marks[4]).toBe(null);
    ev = pressAt(s, cfg, beatAt(cfg, 4));
    expect(kinds(ev, 'hit')).toEqual([4]);
  });

  it('a press after a beat already gone by is TOO LATE and costs nothing', () => {
    const s = newRhythm(cfg);
    const ev = pressAt(s, cfg, beatAt(cfg, 2) + 0.3);
    expect(kinds(ev, 'miss')).toEqual([0, 1, 2]);
    expect(kinds(ev, 'late')).toEqual([2]);
    expect(kinds(ev, 'early')).toEqual([]);
    expect(s.marks[3]).toBe(null);
    expect(kinds(pressAt(s, cfg, beatAt(cfg, 3)), 'hit')).toEqual([3]);
  });

  it('a second press on a beat struck: within its window unseen and free, after it early for the next beat, which it loses', () => {
    const s = newRhythm(cfg);
    pressAt(s, cfg, beatAt(cfg, 1));
    expect(pressAt(s, cfg, beatAt(cfg, 1) + 0.05).filter((e) => e.kind !== 'click')).toEqual([]);
    expect(s.marks[2]).toBe(null);
    const ev = pressAt(s, cfg, beatAt(cfg, 1) + 0.3);
    expect(kinds(ev, 'early')).toEqual([2]);
    expect(kinds(ev, 'late')).toEqual([]);
    expect(s.hits).toBe(1);
    expect(s.marks[2]).toBe('miss');
    // Another press there: the next beat is judged already, so it is only late, and beat 3 is untouched.
    expect(kinds(pressAt(s, cfg, beatAt(cfg, 1) + 0.35), 'late')).toEqual([1]);
    expect(s.marks[3]).toBe(null);
    // After the last beat struck there is no next beat: TOO LATE, nothing lost.
    const t = newRhythm(cfg);
    const last = cfg.beats - 1;
    pressAt(t, cfg, beatAt(cfg, last));
    expect(kinds(pressAt(t, cfg, beatAt(cfg, last) + 0.3), 'late')).toEqual([last]);
    expect(t.marks[last]).toBe('hit');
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
      const judged = events.filter((e) => e.kind === 'hit' || e.kind === 'miss' || e.kind === 'early').map((e) => e.beat);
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

  it('OPTIONS > DIFFICULTY scales the window: a press 0.2 s early strikes at SQUIRE only', () => {
    for (const d of DIFFICULTIES) {
      const c = cfgFor(PARADE_RHYTHM, d);
      expect(c.window).toBe(STORY.RHYTHM.WINDOW * DIFFICULTY.LEVELS[d].RHYTHM_WINDOW);
      const s = newRhythm(c);
      const ev = pressAt(s, c, beatAt(c, 2) - 0.2);
      expect(kinds(ev, d === 'squire' ? 'hit' : 'early'), d).toEqual([2]);
    }
  });

  it('keeps every window under half the shortest beat, and the timing in step with the tracks and the count-in', () => {
    const slowest = Math.min(...LEVELS.map(([, o]) => o.bpm));
    for (const [, o] of LEVELS) expect(STORY.RHYTHM.WINDOW * MAX_FACTOR).toBeLessThan(beatInterval(o) / 2);
    // The first cue enters at the far end of the longest track; both count-in clicks sound.
    expect(STORY.RHYTHM.START_DELAY).toBeGreaterThanOrEqual(STORY.RHYTHM.TRACK / STORY.RHYTHM.CUE_SPEED);
    expect(STORY.RHYTHM.START_DELAY).toBeGreaterThan((STORY.RHYTHM.COUNT_IN * 60) / slowest);
    // The last beat is judged before the end.
    expect(STORY.RHYTHM.END_HOLD).toBeGreaterThan(STORY.RHYTHM.WINDOW * MAX_FACTOR);
  });

  for (const [name, o] of LEVELS) {
    it(`${name}: pressing all the time cannot win at any difficulty, one press a beat on time does`, () => {
      for (const d of DIFFICULTIES) {
        const c = cfgFor(o, d);
        for (const rate of [0.2, 0.25, 0.3]) {
          // Every phase of the presses against the beats.
          for (let ph = 0; ph < 60; ph++) {
            const times: number[] = [];
            for (let t = -c.startDelay + (ph / 60) * rate; t < beatAt(c, c.beats) + 1; t += rate) times.push(t);
            const { s } = play(c, times);
            expect(s.hits, `${d}, every ${rate} s, phase ${ph}`).toBeLessThan(c.need);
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

    it(`${name}: a mash at any rate, its gaps uneven as a hand's, never wins at any difficulty; one press a beat off by a hand's error still does`, () => {
      const rng = new Rng(11);
      for (const d of DIFFICULTIES) {
        const c = cfgFor(o, d);
        // From five presses a second to two and a half, each gap drawn anew, from every start.
        for (const [lo, hi] of [
          [0.18, 0.25],
          [0.25, 0.31],
          [0.27, 0.29],
          [0.3, 0.4],
          [0.18, 0.4],
        ] as const) {
          for (let run = 0; run < 150; run++) {
            const times: number[] = [];
            for (let t = -c.startDelay + rng.next() * hi; t < beatAt(c, c.beats) + 1; t += lo + rng.next() * (hi - lo)) times.push(t);
            const { s } = play(c, times);
            expect(s.hits, `${d}, gaps ${lo} to ${hi} s, run ${run}`).toBeLessThan(c.need);
          }
        }
        // A steady rate near three presses a beat (the phase hardly drifts), from every start.
        for (const rate of [0.27, 0.278, 0.28, 0.29, 0.4]) {
          for (let ph = 0; ph < 60; ph++) {
            const times: number[] = [];
            for (let t = -c.startDelay + (ph / 60) * rate; t < beatAt(c, c.beats) + 1; t += rate) times.push(t);
            expect(play(c, times).s.hits, `${d}, every ${rate} s, phase ${ph}`).toBeLessThan(c.need);
          }
        }
      }
      // One press a beat, each off by up to 0.12 s either way (inside KNIGHT's window): every beat struck.
      const c = cfgFor(o, 'knight');
      for (let run = 0; run < 50; run++) {
        const { s } = play(
          c,
          Array.from({ length: c.beats }, (_, k) => beatAt(c, k) + (rng.next() * 2 - 1) * 0.12),
        );
        expect(s.hits).toBe(c.beats);
      }
    });
  }
});

/**
 * The upright views: two under DISPLAY.MIN_WIDTH, at MAX_ASPECT (a usable width of 542 to 575
 * device px, where half passes DISPLAY.MAX_WIDTH and computeViewport takes a third: 180 to 191
 * px; the beat games still fit, the parade's miss line included), the smallest phone otherwise
 * (MIN_WIDTH, MAX_ASPECT) up to the default capture, and a tall one.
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

/** The little of a StoryScene the game uses. */
function scene(difficulty: Difficulty = 'knight') {
  const input = new Input();
  const sounds: string[] = [];
  const ctx = { game: { input, difficulty, audio: { play: (s: string) => sounds.push(s) } } } as unknown as StoryScene;
  return { ctx, input, sounds };
}

type Shown = { visible: boolean; alpha: number; position: { x: number; y: number }; anchor: { x: number; y: number } };
type Peek = {
  s: RhythmState;
  cfg: RhythmConfig;
  feedbackText: string;
  view: { hint: { text: string }; status: { text: string }; banners: Shown[]; L: RhythmLayout };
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
    for (const [w, h] of [[192, 310], [216, 400], [341, 211], [430, 200], [523, 235]] as const) {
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
});
