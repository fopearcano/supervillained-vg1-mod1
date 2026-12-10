import { describe, expect, it, vi } from 'vitest';

// The dialogue box and the menu draw with Pixi; where a tap or a key lands needs no WebGL.
vi.mock('pixi.js', () => {
  class Container {
    visible = true;
    readonly position = { set: () => {} };
    readonly scale = { set: () => {} };
    addChild(..._children: unknown[]): void {}
    removeChildren(): void {}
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
  class Sprite extends Container {
    texture: unknown = null;
  }
  return { Container, Graphics, Sprite, Texture: { EMPTY: {} } };
});
vi.mock('../src/core/render/text/pixelText', () => ({
  PixelText: class {
    readonly position = { set: () => {} };
    private text = '';
    private maxWidth = Infinity;
    constructor(text: string, style: { maxWidth?: number } = {}) {
      this.text = text;
      this.maxWidth = style.maxWidth ?? Infinity;
    }
    /** 6 px a glyph, 8 px a line, 2 px between lines: enough to wrap a long label. */
    get textHeight(): number {
      const lines = Math.max(1, Math.ceil((this.text.length * 6) / this.maxWidth));
      return lines * 8 + (lines - 1) * 2;
    }
    setOrigin(): this {
      return this;
    }
    setText(t: string): this {
      this.text = t;
      return this;
    }
    setStyle(s: { maxWidth?: number }): this {
      if (s.maxWidth !== undefined) this.maxWidth = s.maxWidth;
      return this;
    }
    destroy(): void {}
  },
}));
vi.mock('../src/core/assets', () => ({ textures: { get: () => ({}), has: () => false } }));
vi.mock('../src/core/assets/build', () => ({ ensureCharacters: async () => {} }));

const { ChoiceButton, DialogueBox } = await import('../src/ui/story/dialogueBox');
const { Menu } = await import('../src/ui/widgets/menu');
const { tapHit } = await import('../src/ui/widgets/pickList');
const { INPUT } = await import('../src/config');
import type { Input } from '../src/core/input';
import type { ButtonBox } from '../src/ui/widgets/pickList';

const M = INPUT.TAP_MARGIN;

/** An Input stand-in for one frame: the actions pressed and the taps. */
function frame(opts: { keys?: string[]; go?: boolean; taps?: Array<{ x: number; y: number }> } = {}): Input {
  const keys = new Set(opts.keys ?? []);
  let go = opts.go ?? false;
  let taps = opts.taps ?? [];
  return {
    consume: (a: string) => keys.delete(a),
    consumeContinue: () => {
      const g = go;
      go = false;
      return g;
    },
    consumeTaps: () => {
      const t = taps;
      taps = [];
      return t;
    },
  } as unknown as Input;
}

/** A dialogue box on a `w` x `h` view with these choices shown, and their rectangles. */
function choices(w: number, h: number, options: Array<{ label: string; locked?: string }>) {
  const box = new DialogueBox();
  box.layout(w, h);
  box.setChoices(options);
  const rects = (box as unknown as { choiceList: { buttons: ButtonBox[] } }).choiceList.buttons.map((b) => ({ boxX: b.boxX, boxY: b.boxY, boxW: b.boxW, boxH: b.boxH }));
  const tap = (x: number, y: number) => box.updateChoices(frame({ taps: [{ x, y }] }));
  return { box, rects, tap };
}

const THREE = [{ label: 'TAKE THE CROSS' }, { label: 'STAY HOME' }, { label: 'ASK THE PROFESSOR' }];

describe("the dialogue's choices take taps as a menu's rows do", () => {
  it('upright: a tap up to 4 px beside a choice, or 3 px above or below it, picks it (the old list took none beside, 2 above and below)', () => {
    const { rects, tap } = choices(216, 400, THREE);
    expect(rects).toHaveLength(3);
    rects.forEach((r, k) => {
      const mid = r.boxY + r.boxH / 2;
      expect(tap(r.boxX - M.X, mid), `left of ${k}`).toBe(k);
      expect(tap(r.boxX + r.boxW + M.X, mid), `right of ${k}`).toBe(k);
      expect(tap(r.boxX - M.X - 1, mid), `beyond the left of ${k}`).toBe(-1);
    });
    const first = rects[0]!;
    const last = rects[2]!;
    expect(tap(first.boxX + 20, first.boxY - M.Y)).toBe(0);
    expect(tap(last.boxX + 20, last.boxY + last.boxH + M.Y)).toBe(2);
    expect(tap(last.boxX + 20, last.boxY + last.boxH + M.Y + 1)).toBe(-1);
  });

  it('between two choices (4 px apart), the nearer one; half way, the upper one', () => {
    const { rects, tap } = choices(216, 400, THREE);
    const a = rects[0]!;
    const b = rects[1]!;
    const gap = b.boxY - (a.boxY + a.boxH);
    expect(gap).toBe(4);
    expect(tap(60, a.boxY + a.boxH + 1)).toBe(0);
    expect(tap(60, a.boxY + a.boxH + 2)).toBe(0);
    expect(tap(60, a.boxY + a.boxH + 3)).toBe(1);
  });

  it('every tap lands where the shared rule (tapHit) puts it, upright and sideways, with long labels too', () => {
    const views: Array<[number, number]> = [
      [216, 400],
      [192, 310],
      [480, 216],
      [341, 211],
    ];
    const sets = [THREE, [{ label: 'YES' }, { label: 'NO' }], [{ label: 'A VERY LONG ANSWER THAT WRAPS ON TWO LINES AT LEAST, EVEN ON A WIDE VIEW' }, { label: 'SHORT', locked: 'TOO UNMOVED' }, { label: 'THIRD' }]];
    for (const [w, h] of views)
      for (const opts of sets) {
        const { rects, tap } = choices(w, h, opts);
        const top = Math.min(...rects.map((r) => r.boxY)) - 6;
        const bottom = Math.max(...rects.map((r) => r.boxY + r.boxH)) + 6;
        for (let y = top; y <= bottom; y += 1) for (let x = -2; x <= w + 2; x += 1) expect(tap(x, y), `${w} x ${h}: ${x}, ${y}`).toBe(tapHit(rects, { x, y }));
      }
  });

  it('sideways, two by two: between the columns (4 px apart), the nearer choice', () => {
    const { rects, tap } = choices(480, 216, [{ label: 'ONE' }, { label: 'TWO' }, { label: 'THREE' }, { label: 'FOUR' }]);
    const [a, b] = rects;
    expect(b!.boxY).toBe(a!.boxY);
    const right = a!.boxX + a!.boxW;
    expect(b!.boxX - right).toBe(4);
    const mid = a!.boxY + a!.boxH / 2;
    expect(tap(right + 1, mid)).toBe(0);
    expect(tap(right + 3, mid)).toBe(1);
  });

  it('a locked choice tapped is picked (the caller says why it does not work) and selected: a continue key then repeats it, never another choice', () => {
    const { box, rects, tap } = choices(216, 400, [{ label: 'GO' }, { label: 'FIGHT', locked: 'TOO UNMOVED' }, { label: 'WAIT' }]);
    const r = rects[1]!;
    expect(tap(r.boxX + 10, r.boxY + 4)).toBe(1);
    expect(box.updateChoices(frame({ go: true }))).toBe(1);
  });

  it('the keys as before: the first open choice selected, the arrows wrap round a column, in the grid sideways', () => {
    const upright = choices(216, 400, [{ label: 'X', locked: 'NO' }, { label: 'GO' }, { label: 'WAIT' }]);
    expect(upright.box.updateChoices(frame({ go: true }))).toBe(1);
    expect(upright.box.updateChoices(frame({ keys: ['down'] }))).toBe(-1);
    expect(upright.box.updateChoices(frame({ keys: ['down'], go: true }))).toBe(0);
    // Left and right do nothing in a column.
    expect(upright.box.updateChoices(frame({ keys: ['right'], go: true }))).toBe(0);
    const sideways = choices(480, 216, [{ label: 'ONE' }, { label: 'TWO' }, { label: 'THREE' }, { label: 'FOUR' }]);
    expect(sideways.box.updateChoices(frame({ keys: ['right'], go: true }))).toBe(1);
    expect(sideways.box.updateChoices(frame({ keys: ['down'], go: true }))).toBe(3);
    expect(sideways.box.updateChoices(frame({ keys: ['up', 'left'], go: true }))).toBe(0);
  });

  it('a turn of the screen keeps the selection and the keyboard marker', () => {
    const { box } = choices(216, 400, THREE);
    box.updateChoices(frame({ keys: ['down'] }));
    box.updateChoices(frame({ keys: ['down'] }));
    const drawn = vi.spyOn(ChoiceButton.prototype, 'draw');
    box.layout(480, 216);
    // The new buttons, drawn as they are placed: the marker on the third.
    const sel = drawn.mock.calls.map(([s]) => s);
    drawn.mockRestore();
    expect(sel).toEqual([false, false, true]);
    expect(box.updateChoices(frame({ go: true }))).toBe(2);
  });

  it('no choices: nothing picked, the frame left alone', () => {
    const box = new DialogueBox();
    box.layout(216, 400);
    const input = frame({ go: true });
    expect(box.updateChoices(input)).toBe(-1);
    expect(input.consumeContinue()).toBe(true);
  });
});

describe('a menu takes taps by the same rule', () => {
  function menu(n: number, maxHeight = Infinity) {
    const picked: number[] = [];
    const m = new Menu(Array.from({ length: n }, (_, k) => ({ label: `ROW ${k}`, action: () => picked.push(k) })));
    m.layout(108, 60, maxHeight);
    const rects = Array.from({ length: n }, (_, k) => {
      const r = m.rowRect(k);
      return { boxX: r.x, boxY: r.y, boxW: r.w, boxH: r.h };
    });
    const tap = (x: number, y: number) => {
      picked.length = 0;
      m.update(1 / 60, frame({ taps: [{ x, y }] }));
      return picked.length ? picked[0]! : -1;
    };
    return { m, rects, tap };
  }

  it('wherever it is tapped, at its full height, squeezed, and in columns', () => {
    // 12 rows: at full height (6 px gaps), squeezed to 2 px gaps, and in two columns.
    for (const maxHeight of [Infinity, 12 * 18 + 11 * 2, 150]) {
      const { m, rects, tap } = menu(12, maxHeight);
      expect(m.columns).toBe(maxHeight === 150);
      const top = Math.min(...rects.map((r) => r.boxY)) - 5;
      const bottom = Math.max(...rects.map((r) => r.boxY + r.boxH)) + 5;
      const left = Math.min(...rects.map((r) => r.boxX)) - 6;
      const right = Math.max(...rects.map((r) => r.boxX + r.boxW)) + 6;
      for (let y = top; y <= bottom; y += 1) for (let x = left; x <= right; x += 1) expect(tap(x, y), `${maxHeight}: ${x}, ${y}`).toBe(tapHit(rects, { x, y }));
    }
  });

  it("the menus built with rows under 6 px apart, at their own sizes: every tap by the shared rule; a row's top edge is that row", () => {
    const tight: Array<[string, number, number, number, number]> = [
      ['the story menu', 10, 200, 14, 3],
      ["a level's scenes", 7, 200, 14, 3],
      ['the story pause', 8, 140, 16, 4],
      ['CONTROLS', 8, 176, 16, 4],
      ['LEVEL END', 3, 120, 16, 5],
    ];
    for (const [name, n, w, h, gap] of tight) {
      const picked: number[] = [];
      const m = new Menu(Array.from({ length: n }, (_, k) => ({ label: `ROW ${k}`, action: () => picked.push(k) })), w, h, gap);
      m.layout(108, 60);
      const rects = Array.from({ length: n }, (_, k) => {
        const r = m.rowRect(k);
        return { boxX: r.x, boxY: r.y, boxW: r.w, boxH: r.h };
      });
      expect(rects[1]!.boxY - (rects[0]!.boxY + rects[0]!.boxH), name).toBe(gap);
      const tap = (x: number, y: number) => {
        picked.length = 0;
        m.update(1 / 60, frame({ taps: [{ x, y }] }));
        return picked.length ? picked[0]! : -1;
      };
      for (let y = 55; y <= rects[n - 1]!.boxY + h + 5; y += 0.5) expect(tap(108, y), `${name}: y ${y}`).toBe(tapHit(rects, { x: 108, y }));
      expect(tap(108, rects[1]!.boxY), `${name}: the second row's top edge`).toBe(1);
    }
  });

  it('squeezed, the top line of a row is that row (it went to the row above)', () => {
    const { rects, tap } = menu(12, 12 * 18 + 11 * 2);
    const r = rects[5]!;
    expect(r.boxY - (rects[4]!.boxY + rects[4]!.boxH)).toBe(2);
    expect(tap(r.boxX + 30, r.boxY)).toBe(5);
  });

  it('in columns, left and right step across them, and up and down through them all', () => {
    // 12 rows in 150 px: two columns of 6.
    const { m } = menu(12, 150);
    const picks: number[] = [];
    for (const key of ['right', 'down', 'left', 'up', 'up']) {
      m.update(1 / 60, frame({ keys: [key] }));
      picks.push(m.selected);
    }
    expect(picks).toEqual([6, 7, 1, 0, 11]);
  });
});
