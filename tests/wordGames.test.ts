import { readFileSync } from 'node:fs';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { INPUT, STORY } from '../src/config';
import { Input, type Action } from '../src/core/input';
import { Autopilot, DEFAULT_POLICY, type PilotPolicy } from '../src/story/pilot/autopilot';
import { ButtonPicker, KeyCursor, LETTER_SLOTS, LetterGame, RumourGame, type LetterOptions } from '../src/story/minigames/words';
import type { MiniGame, MiniResult } from '../src/story/minigames/miniGame';
import { letterTone, type LetterTone } from '../src/systems/story/letter';
import { miniGrade } from '../src/systems/story/miniGrade';
import type { StoryScene } from '../src/story/engine/storyScene';
import type { Button } from '../src/ui/minigames/buttonList';
import { gridStep } from '../src/ui/story/storyLayout';
import { tapHit } from '../src/ui/widgets/pickList';

// The word games draw with Pixi and bake their labels on a canvas; the rules need neither.
vi.mock('pixi.js', () => {
  class Graphics {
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
  class Container {
    addChild(): void {}
    destroy(): void {}
  }
  return { Graphics, Container };
});
vi.mock('../src/core/render/text/pixelText', () => ({
  PixelText: class {
    textHeight = 8;
    visible = true;
    readonly position = { set: () => {} };
    setOrigin(): this {
      return this;
    }
    setText(): this {
      return this;
    }
    setStyle(): this {
      return this;
    }
    destroy(): void {}
  },
}));

const DT = 1 / 60;

/** The little of a StoryScene the word games use: input, sounds, effects (each one kept, and the flags they set), notices. */
function scene() {
  const input = new Input();
  const flags: Record<string, unknown> = {};
  const notices: string[] = [];
  const applied: Array<Record<string, unknown>> = [];
  const ctx = {
    game: { input, audio: { play: () => {} } },
    apply: (fx: { flags?: Record<string, unknown> }) => {
      applied.push(fx);
      Object.assign(flags, fx.flags);
    },
    notice: (text: string) => notices.push(text),
  } as unknown as StoryScene;
  return { ctx, input, flags, notices, applied };
}

function begin(game: MiniGame, ctx: StoryScene, w = 216, h = 400): MiniGame {
  game.layout(w, h);
  game.start(ctx);
  return game;
}

/** One logic step, as MiniGameStep runs it. */
function step(game: MiniGame, ctx: StoryScene): MiniResult {
  game.time += DT;
  return game.update(DT, ctx);
}

/** A key press (its actions, as Input queues them), then one step. */
function press(game: MiniGame, ctx: StoryScene, input: Input, ...actions: Action[]): MiniResult {
  for (const a of actions) input.trigger(a);
  return step(game, ctx);
}

/** Steps until the guard after a start or a phase change is over (STORY.CHOICE_GUARD). */
function settle(game: MiniGame, ctx: StoryScene): void {
  for (let k = 0; k < 60 && peek(game).guardT > 0; k++) step(game, ctx);
  expect(peek(game).guardT).toBe(0);
}

/** What the tests read inside a game (private fields, read the way the smoke test does). */
type Peek = {
  buttons: Array<{ id: string; x: number; y: number; w: number; h: number }>;
  picker: { cursor: KeyCursor };
  guardT: number;
  picks: readonly number[];
  placed: readonly number[];
  wrong: { id: string; t: number } | null;
  s: { arriveT: number; phase?: string; mistakes?: number };
  notes: string;
  wordedFor: boolean | null;
};
const peek = (game: MiniGame) => game as unknown as Peek;
const ids = (game: MiniGame) => peek(game).buttons.map((b) => b.id);
const lit = (game: MiniGame): string | null => {
  const { buttons, picker } = peek(game);
  const k = picker.cursor.current(buttons.length);
  return k >= 0 ? buttons[k]!.id : null;
};
/** A tap on button `id` (`dx`: px from its left edge; its middle by default), then one step. */
function tapOn(game: MiniGame, ctx: StoryScene, input: Input, id: string, dx?: number): MiniResult {
  const b = peek(game).buttons.find((q) => q.id === id)!;
  input.pushTap(b.x + (dx ?? b.w / 2), b.y + b.h / 2);
  return step(game, ctx);
}

describe('the keyboard highlight of the word games', () => {
  it('stays hidden until a direction key is used, and the first key only shows it', () => {
    const c = new KeyCursor();
    expect(c.shown).toBe(false);
    expect(c.current(4)).toBe(-1);
    c.move('down', 4);
    expect(c.shown).toBe(true);
    expect(c.current(4)).toBe(0);
    c.move('down', 4);
    expect(c.current(4)).toBe(1);
  });

  it('wraps around a column both ways; left and right do not move it there', () => {
    const c = new KeyCursor();
    c.move('up', 3);
    expect(c.current(3)).toBe(0);
    c.move('up', 3);
    expect(c.current(3)).toBe(2);
    c.move('down', 3);
    expect(c.current(3)).toBe(0);
    c.move('right', 3);
    c.move('left', 3);
    expect(c.current(3)).toBe(0);
  });

  it('follows the grid it is given (the rumour sideways: two pieces a row)', () => {
    const c = new KeyCursor();
    const grid = (k: number, n: number, dir: 'up' | 'down' | 'left' | 'right') => gridStep(k, n, 2, dir);
    c.move('down', 5, grid);
    expect(c.current(5)).toBe(0);
    c.move('down', 5, grid);
    expect(c.current(5)).toBe(2);
    c.move('right', 5, grid);
    expect(c.current(5)).toBe(3);
    c.move('down', 5, grid); // the last row has one piece, in the first column
    expect(c.current(5)).toBe(4);
    c.move('up', 5, grid);
    expect(c.current(5)).toBe(2);
    c.move('left', 5, grid);
    expect(c.current(5)).toBe(1);
  });

  it('stays on the last button when the list shrinks, and moves on from there', () => {
    const c = new KeyCursor();
    c.move('down', 4);
    c.move('up', 4);
    expect(c.current(4)).toBe(3);
    expect(c.current(2)).toBe(1);
    c.move('up', 2);
    expect(c.current(2)).toBe(0);
    expect(c.current(0)).toBe(-1);
    c.move('down', 0);
    expect(c.current(1)).toBe(0);
  });

  it('does not jump by itself when the list shrinks and then grows again (clamp)', () => {
    const c = new KeyCursor();
    c.move('down', 4);
    c.move('up', 4);
    expect(c.current(4)).toBe(3);
    c.clamp(2); // the rumour placed two pieces: two buttons left
    expect(c.current(2)).toBe(1);
    expect(c.current(4)).toBe(1); // two new pieces arrive: still on the same button
  });

  it('can be shown where it is without moving (the first confirm press)', () => {
    const c = new KeyCursor();
    c.select(2);
    c.show(4);
    expect(c.current(4)).toBe(2);
    const empty = new KeyCursor();
    empty.show(0);
    expect(empty.shown).toBe(false);
  });

  it('follows a tap without showing itself', () => {
    const c = new KeyCursor();
    c.select(2);
    expect(c.current(4)).toBe(-1);
    c.move('down', 4);
    expect(c.current(4)).toBe(2);
  });
});

describe("the word games take taps by the menus' rule (tapHit, INPUT.TAP_MARGIN)", () => {
  const M = INPUT.TAP_MARGIN;
  /** Where a tap lands among `buttons` (one tap, one pick, a fresh picker). */
  const tapAt = (buttons: readonly Button[], x: number, y: number): string | null => {
    const input = new Input();
    input.pushTap(x, y);
    return new ButtonPicker().pick(input, buttons)?.id ?? null;
  };

  it("the letter's rows (4 px apart): up to 4 px beside a row or 3 above and below it picks it; between two, the nearer", () => {
    const { ctx } = scene();
    const game = begin(new LetterGame(), ctx);
    const bs = peek(game).buttons as unknown as Button[];
    expect(bs.map((b) => b.id)).toEqual(['slot0', 'slot1', 'slot2', 'send']);
    for (const b of bs) {
      const mid = b.y + b.h / 2;
      expect(tapAt(bs, b.x - M.X, mid), `left of ${b.id}`).toBe(b.id);
      expect(tapAt(bs, b.x + b.w + M.X, mid), `right of ${b.id}`).toBe(b.id);
      expect(tapAt(bs, b.x - M.X - 1, mid), `beyond the left of ${b.id}`).toBe(null);
    }
    const [a, b] = [bs[0]!, bs[1]!];
    expect(b.y - (a.y + a.h)).toBe(4);
    expect(tapAt(bs, 60, a.y - M.Y)).toBe('slot0');
    expect(tapAt(bs, 60, a.y - M.Y - 1)).toBe(null);
    expect(tapAt(bs, 60, a.y + a.h + 1)).toBe('slot0');
    expect(tapAt(bs, 60, a.y + a.h + 3)).toBe('slot1');
    // Every point around them lands where the shared rule puts it.
    const boxes = bs.map((q) => ({ boxX: q.x, boxY: q.y, boxW: q.w, boxH: q.h }));
    for (let y = a.y - 6; y <= bs[3]!.y + bs[3]!.h + 6; y++)
      for (let x = -2; x <= 218; x += 2) {
        const k = tapHit(boxes, { x, y });
        expect(tapAt(bs, x, y), `${x}, ${y}`).toBe(k >= 0 ? bs[k]!.id : null);
      }
  });

  it("the rumour's pieces sideways (two columns, 6 px apart): the nearer column", () => {
    const { ctx } = scene();
    const game = begin(new RumourGame(), ctx, 430, 200);
    for (let k = 0; k < 60 * 3 && ids(game).length < 2; k++) step(game, ctx);
    const bs = peek(game).buttons as unknown as Button[];
    const [a, b] = [bs[0]!, bs[1]!];
    expect(b.y).toBe(a.y);
    const right = a.x + a.w;
    expect(b.x - right).toBe(6);
    const mid = a.y + a.h / 2;
    expect(tapAt(bs, right + 2, mid)).toBe(a.id);
    expect(tapAt(bs, right + 4, mid)).toBe(b.id);
  });
});

describe('5.4 the letter', () => {
  it('reaches every button from the keyboard: change a word both ways, send, write it again, and name the debt', () => {
    const { ctx, input, flags } = scene();
    const game = begin(new LetterGame(), ctx);
    settle(game, ctx);
    expect(lit(game)).toBe(null);
    press(game, ctx, input, 'down');
    expect(lit(game)).toBe('slot0');
    press(game, ctx, input, 'up');
    expect(lit(game)).toBe('send');
    press(game, ctx, input, 'confirm');
    expect(ids(game)).toEqual(['again', 'accept']);
    expect(lit(game)).toBe('accept');
    settle(game, ctx);
    press(game, ctx, input, 'up');
    expect(lit(game)).toBe('again');
    press(game, ctx, input, 'action'); // J / X
    expect(ids(game)).toEqual(['slot0', 'slot1', 'slot2', 'send']);
    settle(game, ctx);
    press(game, ctx, input, 'down');
    expect(lit(game)).toBe('slot1');
    // On a word, > steps it on and < back (the highlight stays on it); Space steps it on too.
    press(game, ctx, input, 'right');
    expect(peek(game).picks).toEqual([0, 1, 0]);
    expect(lit(game)).toBe('slot1');
    press(game, ctx, input, 'left');
    press(game, ctx, input, 'left');
    expect(peek(game).picks).toEqual([0, 3, 0]);
    press(game, ctx, input, 'right');
    press(game, ctx, input, 'pee', 'confirm'); // Space
    expect(peek(game).picks).toEqual([0, 1, 0]);
    // < > on SEND do nothing.
    press(game, ctx, input, 'down');
    press(game, ctx, input, 'down');
    expect(lit(game)).toBe('send');
    press(game, ctx, input, 'left');
    expect(lit(game)).toBe('send');
    expect(ids(game)).toContain('send');
    press(game, ctx, input, 'confirm');
    expect(lit(game)).toBe('accept');
    settle(game, ctx);
    expect(press(game, ctx, input, 'confirm')).toBe('won');
    expect(flags.letter).toBe('named');
    // WERE COMPELLED, OUR DEBT TO VENICE, PENITENT: the cause and the penance owned, the deed excused.
    expect(flags.letterTone).toBe('mixed');
  });

  it('with no highlight, a confirm key only lights the default button: READ IT ALOUD AND SEND IT, then HEAR THE ANSWER OUT', () => {
    const { ctx, input, flags } = scene();
    const game = begin(new LetterGame(), ctx);
    settle(game, ctx);
    expect(press(game, ctx, input, 'confirm')).toBe('running');
    expect(ids(game)).toContain('send');
    expect(lit(game)).toBe('send');
    expect(press(game, ctx, input, 'confirm')).toBe('running');
    expect(ids(game)).toEqual(['again', 'accept']);
    expect(lit(game)).toBe('accept');
    settle(game, ctx);
    expect(press(game, ctx, input, 'confirm')).toBe('won');
    expect(flags.letter).toBe('necessity');
    // Sent by a tap (no highlight): the first confirm key lights HEAR THE ANSWER OUT.
    const o = scene();
    const other = begin(new LetterGame(), o.ctx);
    settle(other, o.ctx);
    tapOn(other, o.ctx, o.input, 'send');
    settle(other, o.ctx);
    expect(lit(other)).toBe(null);
    expect(press(other, o.ctx, o.input, 'confirm')).toBe('running');
    expect(lit(other)).toBe('accept');
  });

  it('drops taps and confirm keys for CHOICE_GUARD after the start and after each change of phase; the arrows still move', () => {
    const { ctx, input, flags } = scene();
    const game = begin(new LetterGame(), ctx);
    expect(peek(game).guardT).toBe(STORY.CHOICE_GUARD);
    press(game, ctx, input, 'confirm');
    expect(lit(game)).toBe(null);
    tapOn(game, ctx, input, 'send');
    expect(ids(game)).toContain('send');
    press(game, ctx, input, 'down');
    expect(lit(game)).toBe('slot0');
    settle(game, ctx);
    tapOn(game, ctx, input, 'send');
    expect(ids(game)).toEqual(['again', 'accept']);
    // A double tap: its second half lands on the answer's buttons and is dropped.
    expect(tapOn(game, ctx, input, 'accept')).toBe('running');
    expect(press(game, ctx, input, 'confirm')).toBe('running');
    settle(game, ctx);
    expect(tapOn(game, ctx, input, 'accept')).toBe('won');
    expect(flags.letter).toBe('necessity');
  });

  it('a tap changes a word (on its left third, back one), leaves the highlight hidden, and reaches every button', () => {
    const { ctx, input, flags } = scene();
    const game = begin(new LetterGame(), ctx);
    settle(game, ctx);
    tapOn(game, ctx, input, 'slot1', 4);
    expect(peek(game).picks).toEqual([0, 3, 0]);
    tapOn(game, ctx, input, 'slot1');
    tapOn(game, ctx, input, 'slot1');
    expect(peek(game).picks).toEqual([0, 1, 0]);
    tapOn(game, ctx, input, 'send');
    settle(game, ctx);
    tapOn(game, ctx, input, 'again');
    settle(game, ctx);
    tapOn(game, ctx, input, 'send');
    settle(game, ctx);
    expect(lit(game)).toBe(null);
    expect(tapOn(game, ctx, input, 'accept')).toBe('won');
    expect(flags.letter).toBe('named');
  });

  it('ends at once when the answer is heard out (no outro), its objective worded for keys and for touch', () => {
    const game = new LetterGame();
    expect(game.outro).toBe(0);
    expect(game.objective).toContain('TAP');
    expect(game.keyObjective).toContain('< >');
  });

  /** ch5.ts's LETTER_REWARDS (the scene's level data), as the tests pay them. */
  const REWARDS: NonNullable<LetterOptions['rewards']> = {
    honest: { grace: 4, standing: -2 },
    mixed: { grace: 2 },
    excusing: { grace: 1, standing: 2 },
  };

  it('pays what the letter as written is worth and sets both flags (letter: the second word; letterTone: the whole)', () => {
    /** Writes `picks` by taps (a word's left third steps it back), sends it and hears the answer out. */
    const write = (taps: Array<[string, boolean]>, opts?: LetterOptions) => {
      const o = scene();
      const game = begin(new LetterGame(opts), o.ctx);
      settle(game, o.ctx);
      for (const [id, back] of taps) tapOn(game, o.ctx, o.input, id, back ? 4 : undefined);
      const picks = [...peek(game).picks];
      tapOn(game, o.ctx, o.input, 'send');
      settle(game, o.ctx);
      expect(tapOn(game, o.ctx, o.input, 'accept')).toBe('won');
      expect(o.applied).toHaveLength(1);
      return { picks, fx: o.applied[0]!, flags: o.flags };
    };
    // TOOK THE CITY, BY OUR DEBT TO VENICE. WE ARE PENITENT: honest.
    let w = write([['slot0', false], ['slot1', false]], { rewards: REWARDS });
    expect(w.picks).toEqual([1, 1, 0]);
    expect(w.fx).toMatchObject({ grace: 4, standing: -2 });
    expect(w.flags).toEqual({ letter: 'named', letterTone: 'honest' });
    // The barons' own draft, sent as it lies on the table: half-honest.
    w = write([], { rewards: REWARDS });
    expect(w.picks).toEqual([0, 0, 0]);
    expect(w.fx).toMatchObject({ grace: 2 });
    expect(w.fx.standing).toBeUndefined();
    expect(w.flags).toEqual({ letter: 'necessity', letterTone: 'mixed' });
    // The debt named, but STILL PILGRIMS: half-honest too.
    w = write([['slot1', false], ['slot2', true]], { rewards: REWARDS });
    expect(w.picks).toEqual([0, 1, 3]);
    expect(w.fx).toMatchObject({ grace: 2 });
    expect(w.flags).toEqual({ letter: 'named', letterTone: 'mixed' });
    // WERE COMPELLED, BY NECESSITY. WE ARE STILL PILGRIMS: a letter of excuses.
    w = write([['slot2', true]], { rewards: REWARDS });
    expect(w.picks).toEqual([0, 0, 3]);
    expect(w.fx).toMatchObject({ grace: 1, standing: 2 });
    expect(w.flags).toEqual({ letter: 'necessity', letterTone: 'excusing' });
    // With no rewards given (a bare LetterGame), only the flags.
    w = write([['slot0', false], ['slot1', false]]);
    expect(w.fx).toEqual({ flags: { letter: 'named', letterTone: 'honest' } });
  });

  it('of the 64 letters the table can write, 2 are honest, 44 half-honest and 18 excuses; the draft on the table is half-honest', () => {
    const counts: Record<LetterTone, number> = { honest: 0, mixed: 0, excusing: 0 };
    const [a, b, c] = LETTER_SLOTS.map((sl) => sl.options.length);
    for (let i = 0; i < a!; i++) for (let j = 0; j < b!; j++) for (let k = 0; k < c!; k++) counts[letterTone(LETTER_SLOTS, [i, j, k])]++;
    expect(counts).toEqual({ honest: 2, mixed: 44, excusing: 18 });
    expect(letterTone(LETTER_SLOTS, [0, 0, 0])).toBe('mixed');
    // Every slot owns by at least one word and excuses by at least one.
    for (const sl of LETTER_SLOTS) {
      expect(sl.owns?.length).toBeGreaterThan(0);
      expect(sl.owns!.length).toBeLessThan(sl.options.length);
    }
  });

  // The autopilot's letter for each --choice: honest, half-honest (today's taps), excuses.
  const policies: Array<[PilotPolicy['choice'], number[], string, LetterTone, number]> = [
    ['first', [1, 1, 0], 'named', 'honest', 4],
    ['random', [1, 0, 0], 'necessity', 'mixed', 3],
    ['last', [0, 0, 3], 'necessity', 'excusing', 3],
  ];
  for (const [choice, picks, outcome, tone, taps] of policies) {
    it(`the autopilot writes the ${tone} letter with taps under --choice ${choice}, with no random draw`, () => {
      const { ctx, flags, applied } = scene();
      const game = begin(new LetterGame({ rewards: REWARDS }), ctx);
      const p = new Autopilot({ ...DEFAULT_POLICY, choice });
      const random = vi.spyOn(p, 'random');
      let r: MiniResult = 'running';
      let k = 0;
      for (; k < 60 * 20 && r === 'running'; k++) {
        p.beginStep(DT, ctx);
        game.pilot?.(DT, ctx, p);
        r = step(game, ctx);
      }
      expect(r).toBe('won');
      expect([...peek(game).picks]).toEqual(picks);
      expect(flags).toEqual({ letter: outcome, letterTone: tone });
      expect(applied[0]).toMatchObject(REWARDS[tone]);
      expect(random).not.toHaveBeenCalled();
      // Its words, the letter sent, the answer heard out: `taps` buttons, STORY.PILOT.LETTER_EVERY apart, after the guard.
      expect(k * DT).toBeLessThan(STORY.CHOICE_GUARD + (taps - 1) * STORY.PILOT.LETTER_EVERY + 0.1);
    });
  }
});

/**
 * The rumour shuffles its pieces with the game's own random numbers, Math.random in a game mini()
 * has not seeded (as here): `order(...)` fixes the shuffle (one value per swap, last index first).
 */
function order(...values: number[]): void {
  let k = 0;
  vi.spyOn(Math, 'random').mockImplementation(() => values[Math.min(k++, values.length - 1)]!);
}

describe('6.2 the rumour', () => {
  afterEach(() => vi.restoreAllMocks());

  it('can be finished with the arrows and the confirm keys only; a piece out of turn blinks in the view, no notice', () => {
    order(0); // pieces arrive 1, 2, 3, 4, 5, 0: the first to place comes last, so a wrong pick is tried
    const { ctx, input, notices } = scene();
    const game = begin(new RumourGame(), ctx);
    const placed = () => peek(game).placed.length;
    settle(game, ctx);
    expect(lit(game)).toBe(null);
    const keys = ['confirm', 'action', 'pee'] as const;
    let r: MiniResult = 'running';
    let wrong = false;
    for (let k = 0; k < 60 * 30 && r === 'running'; k++) {
      const list = ids(game);
      const target = list.indexOf(String(placed()));
      const at = lit(game);
      // Once, pick a piece that came later: it blinks, nothing placed.
      if (!wrong && at !== null && at !== String(placed())) {
        wrong = true;
        const before = placed();
        r = press(game, ctx, input, 'confirm');
        expect(placed()).toBe(before);
        expect(peek(game).wrong?.id).toBe(at);
        expect(notices).toEqual([]);
      } else if (target < 0) r = step(game, ctx);
      else if (at === null) r = press(game, ctx, input, 'down');
      else if (list.indexOf(at) !== target) r = press(game, ctx, input, list.indexOf(at) < target ? 'down' : 'up');
      else r = press(game, ctx, input, keys[placed() % keys.length]!);
    }
    expect(r).toBe('won');
    expect(wrong).toBe(true);
    expect(notices).toEqual([]);
  });

  it('a piece picked out of turn blinks for STORY.RUMOUR.MISTAKE s, and stops at once when the right one is placed', () => {
    order(0); // 1, 2, 3, 4, 5, 0
    const { ctx, input } = scene();
    const game = begin(new RumourGame(), ctx);
    settle(game, ctx);
    tapOn(game, ctx, input, '1');
    expect(peek(game).wrong?.id).toBe('1');
    for (let k = 0; k < Math.ceil(STORY.RUMOUR.MISTAKE / DT) + 1; k++) step(game, ctx);
    expect(peek(game).wrong).toBe(null);
    for (let k = 0; k < 60 * 10 && !ids(game).includes('0'); k++) step(game, ctx);
    tapOn(game, ctx, input, '2');
    expect(peek(game).wrong?.id).toBe('2');
    tapOn(game, ctx, input, '0');
    expect(peek(game).placed).toEqual([0]);
    expect(peek(game).wrong).toBe(null);
  });

  it('the highlight stays put when a piece is placed from the end of the list and another arrives', () => {
    order(0.99, 0.99, 0.99, 0.99, 0); // pieces arrive 1, 0, 2, 3, 4, 5
    const { ctx, input } = scene();
    const game = begin(new RumourGame(), ctx);
    for (let k = 0; k < 60 * 5 && ids(game).length < 2; k++) step(game, ctx);
    expect(ids(game)).toEqual(['1', '0']);
    press(game, ctx, input, 'down'); // shows the highlight on '1'
    press(game, ctx, input, 'down'); // '0', the last of the list
    expect(lit(game)).toBe('0');
    // Place it on the step right before the next piece arrives (no key read in between).
    const timer = () => peek(game).s.arriveT;
    for (let k = 0; k < 60 * 5 && timer() > 2 * DT; k++) step(game, ctx);
    expect(timer()).toBeGreaterThan(DT);
    press(game, ctx, input, 'confirm'); // placed: the list is just '1'
    expect(ids(game)).toEqual(['1']);
    step(game, ctx); // '2' arrives
    expect(ids(game)).toEqual(['1', '2']);
    expect(lit(game)).toBe('1'); // not '2', the piece that just arrived
  });

  it('sideways the arrows follow the grid of pieces (down: the piece under it), upright the column', () => {
    const { ctx, input } = scene();
    const game = begin(new RumourGame(), ctx, 430, 200);
    for (let k = 0; k < 60 * 10 && ids(game).length < 4; k++) step(game, ctx);
    const list = ids(game);
    press(game, ctx, input, 'down'); // shows it on the first piece
    press(game, ctx, input, 'down');
    expect(lit(game)).toBe(list[2]);
    press(game, ctx, input, 'right');
    expect(lit(game)).toBe(list[3]);
    // Turned upright: one column, down is the next piece.
    game.fit(216, 400);
    press(game, ctx, input, 'up');
    expect(lit(game)).toBe(ids(game)[2]);
    press(game, ctx, input, 'right');
    expect(lit(game)).toBe(ids(game)[2]);
  });

  it('a confirm press with no highlight shows it and picks nothing', () => {
    const { ctx, input } = scene();
    const game = begin(new RumourGame(), ctx);
    settle(game, ctx);
    expect(ids(game).length).toBeGreaterThan(0);
    expect(lit(game)).toBe(null);
    press(game, ctx, input, 'action');
    expect(peek(game).placed).toEqual([]);
    expect(lit(game)).not.toBe(null);
  });

  it("the empty paper says how to start for the input in use, and says it again when that changes", () => {
    const { ctx } = scene();
    const game = begin(new RumourGame(), ctx);
    expect(peek(game).notes).toMatch(/^ARROWS, SPACE/);
    game.touch = true;
    step(game, ctx);
    expect(peek(game).wordedFor).toBe(true);
    expect(peek(game).notes).toMatch(/^TAP /);
    expect(game.keyObjective).toBe('');
  });

  it('is won the step the sixth piece is placed, its whole offer left on the paper for the outro', () => {
    order(0.99); // 0, 1, 2, 3, 4, 5
    const { ctx, input } = scene();
    const game = begin(new RumourGame(), ctx);
    for (let k = 0; k < 60 * 10 && ids(game).length < 6; k++) step(game, ctx);
    let r: MiniResult = 'running';
    for (let k = 0; k < 6; k++) {
      settle(game, ctx); // each placement holds taps for CHOICE_GUARD while the list reflows
      r = tapOn(game, ctx, input, String(k));
    }
    expect(r).toBe('won');
    expect(peek(game).notes.split('\n')).toHaveLength(6);
    expect(game.ending.won).toBe('THE WHOLE OFFER');
    expect(game.outro).toBe(STORY.MINI.OUTRO);
    // The end's banner stands in the heading's place, 6 px above the notes' first line, never over
    // the offer: upright y 58 (the notes at 84); sideways the frame keeps it under the HUD's band
    // (tests/minigamesSideways.test.ts plays the end in the frame at every size).
    const view = () => (game as unknown as { view: { notesTop: number; paper: { y: number } } }).view;
    for (const [w, h] of [
      [216, 400],
      [430, 200],
      [523, 235],
      [341, 211],
      [320, 198],
      [192, 310],
      [180, 291],
    ] as const) {
      game.layout(w, h);
      game.redraw();
      expect(view().notesTop).toBe(view().paper.y + 8);
      expect(game.bannerTop(20)).toBe(view().notesTop - 26);
      if (h > w) expect(game.bannerTop(20)).toBe(58);
    }
  });

  it("counts its slips (a piece out of turn, once while the same piece is next); its end says whether it was clean", () => {
    /** A rumour with its pieces arriving 1, 2, 3, 4, 5, 0; `slips`: the pieces tapped out of turn while 0 is next. */
    const play = (slips: string[]) => {
      order(0);
      const { ctx, input } = scene();
      const game = begin(new RumourGame(), ctx);
      for (let k = 0; k < 60 * 10 && ids(game).length < 6; k++) step(game, ctx);
      for (const id of slips) {
        tapOn(game, ctx, input, id);
        tapOn(game, ctx, input, id); // again, as it blinks: no second slip
      }
      let r: MiniResult = 'running';
      for (let k = 0; k < 6; k++) {
        settle(game, ctx);
        r = tapOn(game, ctx, input, String(k));
      }
      expect(r).toBe('won');
      vi.restoreAllMocks();
      return game;
    };
    const clean = play(['1']);
    expect(peek(clean).s.mistakes).toBe(1);
    expect(clean.tally()).toEqual({ mistakes: 1, clean: STORY.RUMOUR.CLEAN, line: '1 SLIPS' });
    expect(miniGrade(clean.tally())).toBe('clean');
    const rough = play(['1', '2']);
    expect(peek(rough).s.mistakes).toBe(2);
    expect(miniGrade(rough.tally())).toBe('rough');
    // Its lines never change: the frame shows `rough` alone on a rough win (one line, as `won`).
    for (const g of [clean, rough]) {
      expect(g.ending.won).toBe('THE WHOLE OFFER');
      expect(g.ending.rough).toBe('IN ORDER, AT LAST');
    }
    // The boundary is STORY.RUMOUR.CLEAN itself.
    expect(STORY.RUMOUR.CLEAN).toBe(1);
    const at = (n: number) => miniGrade({ mistakes: n, clean: STORY.RUMOUR.CLEAN, line: '' });
    expect(at(STORY.RUMOUR.CLEAN)).toBe('clean');
    expect(at(STORY.RUMOUR.CLEAN + 1)).toBe('rough');
    // Its tally's line fits one line of the banner (18 letters) for any count a game reaches.
    expect(`${99} SLIPS`.length).toBeLessThanOrEqual(18);
  });

  it('a double tap on the right piece is no slip: the list reflows under the finger, and taps wait CHOICE_GUARD', () => {
    order(0); // arriving 1, 2, 3, 4, 5, 0
    const { ctx, input } = scene();
    const game = begin(new RumourGame(), ctx);
    for (let k = 0; k < 60 * 10 && ids(game).length < 6; k++) step(game, ctx);
    let r: MiniResult = 'running';
    for (let k = 0; k < 6; k++) {
      settle(game, ctx);
      const b = peek(game).buttons.find((q) => q.id === String(k))!;
      const x = b.x + b.w / 2;
      const y = b.y + b.h / 2;
      input.pushTap(x, y);
      r = step(game, ctx);
      // Its second tap, 8 steps (about 0.13 s) later at the same point: over another piece now, or none.
      for (let j = 0; j < 7; j++) step(game, ctx);
      input.pushTap(x, y);
      if (r !== 'won') r = step(game, ctx);
      expect(peek(game).placed).toHaveLength(k + 1);
      expect(peek(game).wrong).toBeNull();
    }
    expect(r).toBe('won');
    expect(peek(game).s.mistakes).toBe(0);
    expect(miniGrade(game.tally())).toBe('clean');
  });

  it("draws its order from the game's own random numbers once mini() has seeded them, never from Math.random", () => {
    const spy = vi.spyOn(Math, 'random');
    const orderOf = (seed: number) => {
      const game = new RumourGame();
      game.seed(seed);
      begin(game, scene().ctx);
      return [...(game as unknown as { s: { order: number[] } }).s.order];
    };
    const a = orderOf(7);
    expect(orderOf(7)).toEqual(a);
    expect([...a].sort()).toEqual([0, 1, 2, 3, 4, 5]);
    expect(spy).not.toHaveBeenCalled();
  });

  it('the autopilot still wins it, at the playtest skill and at skill 0 (within a minute)', () => {
    for (const skill of [DEFAULT_POLICY.skill, 0]) {
      const { ctx } = scene();
      const game = new RumourGame();
      game.seed(1);
      begin(game, ctx);
      const p = new Autopilot({ ...DEFAULT_POLICY, skill, seed: 1 });
      let r: MiniResult = 'running';
      for (let k = 0; k < 60 * 60 && r === 'running'; k++) {
        p.beginStep(DT, ctx);
        game.pilot?.(DT, ctx, p);
        r = step(game, ctx);
      }
      expect(r, `skill ${skill}`).toBe('won');
    }
  });
});

describe('the word games ignore OPTIONS > DIFFICULTY (difficulty scales timing and fights, never reading)', () => {
  it('neither the letter nor the rumour, nor their rules, reads it', () => {
    for (const f of ['src/story/minigames/words.ts', 'src/systems/story/letter.ts', 'src/systems/story/rumour.ts']) {
      const src = readFileSync(f, 'utf8');
      expect(src, f).not.toMatch(/\bDIFFICULTY\b|\.difficulty\b|config\/difficulty/);
    }
  });
});

describe('the word games word their objective for the input in use', () => {
  /** How many lines `text` takes at `max` letters a line (the pixel font's word wrap). */
  const lines = (text: string, max: number): number => {
    let n = 1;
    let line = '';
    for (const word of text.split(' ')) {
      const next = line ? `${line} ${word}` : word;
      if (next.length > max && line) {
        n++;
        line = word;
      } else line = next;
    }
    return n;
  };

  it("the rumour's empty paper: the keys' line takes no more lines than the touch one at any width (the paper is as tall as it)", () => {
    const notes = (touch: boolean): string => {
      const game = new RumourGame();
      game.touch = touch;
      return peek(game).notes;
    };
    const [keys, touch] = [notes(false), notes(true)];
    expect(keys).toMatch(/^ARROWS, SPACE/);
    expect(touch).toMatch(/^TAP /);
    // The paper's text wraps at w - 32 (ui/minigames/wordsView.ts), 8 px a letter: every upright
    // width computeViewport gives (192 to 270; from 180, narrower than any screen gives) and the sideways ones.
    const widths = [...Array.from({ length: 91 }, (_, k) => 180 + k), 341, 430, 480, 523];
    for (const w of widths) {
      const max = Math.floor((w - 32) / 8);
      expect(lines(keys, max), `${keys} at ${w}`).toBeLessThanOrEqual(lines(touch, max));
    }
  });

  it("the keyboard's wording takes no more lines than the touch one in the HUD, upright and sideways", () => {
    // The HUD wraps the objective at w - 78 (ui/story/storyHud.ts), 8 px a letter.
    const widths = [192, 194, 198, 200, 211, 216, 223, 341, 430, 480, 523];
    for (const game of [new LetterGame(), new RumourGame()]) {
      expect(game.objective).not.toBe('');
      if (!game.keyObjective) continue;
      for (const w of widths) {
        const max = Math.floor((w - 78) / 8);
        expect(lines(game.keyObjective, max), `${game.keyObjective} at ${w}`).toBeLessThanOrEqual(lines(game.objective, max));
      }
    }
  });
});
