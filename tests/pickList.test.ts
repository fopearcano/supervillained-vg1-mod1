import { describe, expect, it, vi } from 'vitest';
import { INPUT } from '../src/config';
import type { Input } from '../src/core/input';
import { type ArrowDir, type ButtonBox, PickList, columnStep, type ListNav, tapHit } from '../src/ui/widgets/pickList';

// menu.ts draws its rows with Pixi; menuStep is pure.
vi.mock('../src/ui/widgets/menuButton', () => ({ MenuButton: class {} }));
const { menuStep } = await import('../src/ui/widgets/menu');

const box = (x: number, y: number, w: number, h: number): ButtonBox => ({ boxX: x, boxY: y, boxW: w, boxH: h });
const M = INPUT.TAP_MARGIN;

/** The menus' old hit test (menu.ts before PickList): the first row within 4 px across and 3 up or down. */
const oldMenuHit = (rows: readonly ButtonBox[], t: { x: number; y: number }) =>
  rows.findIndex((r) => t.x >= r.boxX - 4 && t.x <= r.boxX + r.boxW + 4 && t.y >= r.boxY - 3 && t.y <= r.boxY + r.boxH + 3);

/** A column of `n` rows `h` high and `gap` apart, from (x, y). */
const column = (n: number, x: number, y: number, w: number, h: number, gap: number) => Array.from({ length: n }, (_, k) => box(x, y + k * (h + gap), w, h));

describe('where a tap lands (tapHit)', () => {
  const rows = column(3, 50, 100, 120, 18, 6);

  it('on a button, or within the margin round it (4 px across, 3 up and down), edges included', () => {
    expect(M).toEqual({ X: 4, Y: 3 });
    expect(tapHit(rows, { x: 60, y: 105 })).toBe(0);
    expect(tapHit(rows, { x: 50 - M.X, y: 105 })).toBe(0);
    expect(tapHit(rows, { x: 170 + M.X, y: 130 })).toBe(1);
    expect(tapHit(rows, { x: 60, y: 100 - M.Y })).toBe(0);
    expect(tapHit(rows, { x: 60, y: 166 + M.Y })).toBe(2);
  });

  it('nowhere beyond the margin, nor on a corner farther than both margins', () => {
    expect(tapHit(rows, { x: 50 - M.X - 0.5, y: 105 })).toBe(-1);
    expect(tapHit(rows, { x: 60, y: 100 - M.Y - 0.5 })).toBe(-1);
    expect(tapHit(rows, { x: 60, y: 166 + M.Y + 0.5 })).toBe(-1);
    expect(tapHit(rows, { x: 50 - M.X - 1, y: 100 - M.Y - 1 })).toBe(-1);
    expect(tapHit([], { x: 0, y: 0 })).toBe(-1);
  });

  it('where two margins overlap, on the nearer button; half way, on the first', () => {
    // Rows 2 px apart (a menu squeezed onto a short screen): the gap splits in the middle.
    const tight = column(2, 0, 0, 100, 18, 2);
    expect(tapHit(tight, { x: 50, y: 18.5 })).toBe(0);
    expect(tapHit(tight, { x: 50, y: 19 })).toBe(0);
    expect(tapHit(tight, { x: 50, y: 19.5 })).toBe(1);
    // Inside a button is always that button, though the one above reaches 3 px into it.
    expect(tapHit(tight, { x: 50, y: 20.5 })).toBe(1);
    // Side by side, 4 px apart (the choices held sideways).
    const pair = [box(0, 0, 100, 16), box(104, 0, 100, 16)];
    expect(tapHit(pair, { x: 101, y: 8 })).toBe(0);
    expect(tapHit(pair, { x: 102, y: 8 })).toBe(0);
    expect(tapHit(pair, { x: 103, y: 8 })).toBe(1);
  });

  it("is the menus' old hit test wherever their rows were never closer than the margins (6 px gaps, columns 8 px apart)", () => {
    const cases = [column(6, 48, 60, 120, 18, 6), [...column(5, 10, 20, 120, 18, 6), ...column(5, 138, 20, 120, 18, 6)], column(4, 30, 40, 160, 14, 6)];
    for (const rows of cases) {
      const right = Math.max(...rows.map((r) => r.boxX + r.boxW)) + 8;
      const bottom = Math.max(...rows.map((r) => r.boxY + r.boxH)) + 8;
      for (let y = 0; y <= bottom; y += 0.5) for (let x = 0; x <= right; x += 0.5) expect(tapHit(rows, { x, y }), `${x}, ${y}`).toBe(oldMenuHit(rows, { x, y }));
    }
  });

  it('rows under 6 px apart: from half way down the gap to 3 px under the upper row now goes to the row below', () => {
    // The menus built with 3 to 5 px gaps (the story menu and a level's scenes 3, the story pause
    // and CONTROLS 4, LEVEL END 5) and a menu squeezed to 2 px: everything else is as before.
    for (const gap of [2, 3, 4, 5]) {
      const rows = column(3, 0, 0, 120, 16, gap);
      const changed: number[] = [];
      for (let y = -4; y <= 3 * 16 + 2 * gap + 4; y += 0.25) if (tapHit(rows, { x: 60, y }) !== oldMenuHit(rows, { x: 60, y })) changed.push(y);
      const want: number[] = [];
      for (const b of [16, 32 + gap]) for (let y = b + gap / 2 + 0.25; y <= b + 3; y += 0.25) want.push(y);
      expect(changed, `${gap} px`).toEqual(want);
    }
  });

  it('squeezed (2 px gaps), a tap on the top of a row picks that row, not the one above as the old test did', () => {
    const rows = column(4, 0, 0, 120, 18, 2);
    // The second row's top line: the old test gave it to the first row (its margin reaches 3 px below).
    expect(oldMenuHit(rows, { x: 60, y: 20 })).toBe(0);
    expect(tapHit(rows, { x: 60, y: 20 })).toBe(1);
    // Every tap goes to a row that holds it in its margin, and to the nearest of them.
    // The column runs from 0 to 78: with the margins, from -3 to 81.
    for (let y = -3; y <= 81; y += 0.25) {
      const k = tapHit(rows, { x: 60, y });
      const dist = rows.map((r) => Math.max(r.boxY - y, 0, y - (r.boxY + r.boxH)));
      expect(k, `${y}`).toBeGreaterThanOrEqual(0);
      expect(dist[k]!, `${y}`).toBe(Math.min(...dist));
    }
  });
});

describe('the arrows', () => {
  it('up and down wrap round a column (columnStep); left and right do nothing there', () => {
    expect([0, 1, 2].map((k) => columnStep(k, 3, 'down'))).toEqual([1, 2, 0]);
    expect([0, 1, 2].map((k) => columnStep(k, 3, 'up'))).toEqual([2, 0, 1]);
    expect(columnStep(1, 3, 'left')).toBe(1);
  });

  it('a menu in columns (menuStep) moves as it always did', () => {
    // The menu's old arrows (menu.ts before PickList), for every size, column height and button.
    const old = (k: number, n: number, per: number, dir: ArrowDir): number => {
      if (dir === 'up') return (k + n - 1) % n;
      if (dir === 'down') return (k + 1) % n;
      const cols = Math.ceil(n / per);
      const col = (Math.floor(k / per) + (dir === 'left' ? -1 : 1) + cols) % cols;
      return Math.min(n - 1, col * per + (k % per));
    };
    for (let n = 1; n <= 13; n++)
      for (let per = 1; per <= n; per++)
        for (let k = 0; k < n; k++) for (const dir of ['up', 'down', 'left', 'right'] as const) expect(menuStep(k, n, per, dir), `${k} of ${n}, ${per} a column, ${dir}`).toBe(old(k, n, per, dir));
  });
});

/** An Input stand-in: the arrows and continue keys pressed this frame, and the taps. */
function frame(opts: { keys?: string[]; go?: boolean; taps?: Array<{ x: number; y: number }> } = {}) {
  const keys = new Set(opts.keys ?? []);
  let go = opts.go ?? false;
  let taps = opts.taps ?? [];
  const input = {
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
  return { input, keys };
}

/** Buttons that record how they were last painted. */
function buttons(n: number) {
  return column(n, 0, 0, 100, 16, 4).map((b) => ({ ...b, sel: false, blink: false, draws: 0, draw(sel: boolean, blink: boolean) { this.sel = sel; this.blink = blink; this.draws++; } }));
}

describe('a list of buttons picked with keys and taps (PickList)', () => {
  const nav: ListNav = { dirs: ['up', 'down'], step: columnStep };

  it('the arrows move the selection and show it; the arrows it does not answer stay for the screen', () => {
    const list = new PickList(buttons(3));
    const { input, keys } = frame({ keys: ['down', 'left'] });
    expect(list.pick(input, nav, 0)).toBe(-1);
    expect(list.selected).toBe(1);
    expect(list.keyboard).toBe(true);
    expect(keys.has('left')).toBe(true);
    expect(list.buttons.map((b) => b.sel)).toEqual([false, true, false]);
  });

  it('a continue key picks the selection (a locked one too) and paints nothing', () => {
    const list = new PickList(buttons(3));
    list.selected = 2;
    expect(list.pick(frame({ go: true }).input, nav, 0)).toBe(2);
    expect(list.buttons.map((b) => b.draws)).toEqual([0, 0, 0]);
  });

  it('a tap picks the button it lands on and selects it; a tap on nothing picks nothing', () => {
    const list = new PickList(buttons(3));
    expect(list.pick(frame({ taps: [{ x: 50, y: 300 }] }).input, nav, 0)).toBe(-1);
    // 3 px right of the second button (at 0-100, 20-36) and 1 px under it: in its margin, nearer it than the third (at 40).
    expect(list.pick(frame({ taps: [{ x: 50, y: 300 }, { x: 103, y: 37 }] }).input, nav, 0)).toBe(1);
    expect(list.selected).toBe(1);
    // Not shown (the keyboard is not in use): the selection marks a button only for the keys.
    expect(list.buttons.some((b) => b.sel)).toBe(false);
  });

  it('the selection blinks four times a second', () => {
    const list = new PickList(buttons(2));
    list.keyboard = true;
    list.draw(0.1);
    expect(list.buttons[0]!.blink).toBe(true);
    list.draw(0.3);
    expect(list.buttons[0]!.blink).toBe(false);
  });
});
