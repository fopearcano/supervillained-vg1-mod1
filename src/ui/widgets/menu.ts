import { Container } from 'pixi.js';
import type { Input } from '../../core/input';
import { type ArrowDir, PickList, columnStep, type ListNav } from './pickList';
import { MenuButton } from './menuButton';

export interface MenuItem {
  label: string | (() => string);
  action: () => void;
  color?: string;
}

/** Space between two columns of buttons (a screen held sideways, too short for one column). */
const COLUMN_GAP = 8;
/** The narrowest gap between two rows before the menu takes a second column. */
const MIN_GAP = 2;

/**
 * How many of `n` buttons `itemH` high a column holds in `maxHeight`: all of them, unless they
 * cannot fit even with their gaps closed up; then the fewest columns that fit, shared out evenly.
 * Pure (tested).
 */
export function rowsPerColumn(n: number, itemH: number, maxHeight: number): number {
  const fits = (k: number): boolean => k * itemH + (k - 1) * MIN_GAP <= maxHeight;
  if (n < 2 || fits(n)) return n;
  for (let cols = 2; cols < n; cols++) {
    const per = Math.ceil(n / cols);
    if (fits(per)) return per;
  }
  return 1;
}

/**
 * Where an arrow takes a menu's selection, `k` of `n` buttons in columns of `per` (filled top to
 * bottom): up / down through them all, wrapping round; left / right across the columns on the same
 * row (the last column may be shorter: then its last button). Pure (tested).
 */
export function menuStep(k: number, n: number, per: number, dir: ArrowDir): number {
  if (dir === 'up' || dir === 'down') return columnStep(k, n, dir);
  const cols = Math.ceil(n / per);
  const col = (Math.floor(k / per) + (dir === 'left' ? -1 : 1) + cols) % cols;
  return Math.min(n - 1, col * per + (k % per));
}

const UP_DOWN: readonly ArrowDir[] = ['up', 'down'];
const ARROWS: readonly ArrowDir[] = ['up', 'down', 'left', 'right'];

/**
 * Vertical list of retro buttons. Works with taps (hit test on release) and with the keyboard
 * (up/down + Enter/Space/J/X: Input.consumeContinue), through a PickList (pickList.ts: the
 * dialogue's choices are picked the same way). On a screen too short for one column even
 * with its gaps closed up (a phone held sideways, OPTIONS > LANDSCAPE), the buttons go in columns
 * side by side, filled top to bottom; left/right then step across the columns.
 */
export class Menu extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  private readonly rows: MenuButton[] = [];
  /** Selection, keys and taps (it holds `rows` itself). */
  private readonly list = new PickList(this.rows);
  private time = 0;
  /** Rows per column at the last layout (all of them: one column). */
  private perColumn = Infinity;
  /** The arrows: up / down; left / right too while the buttons are in columns (set by layout). */
  private readonly nav: { dirs: readonly ArrowDir[] } & ListNav = {
    dirs: UP_DOWN,
    step: (k, n, dir) => menuStep(k, n, this.perColumn, dir),
  };

  constructor(
    items: MenuItem[],
    private readonly itemWidth = 120,
    private readonly itemH = 18,
    private readonly gap = 6,
  ) {
    super();
    for (const item of items) {
      const row = new MenuButton(item, this.itemWidth, this.itemH);
      this.root.addChild(row);
      this.rows.push(row);
    }
  }

  /** The selected button (the keyboard's; a tap selects the button it picks). */
  get selected(): number {
    return this.list.selected;
  }
  set selected(k: number) {
    this.list.selected = k;
  }

  /** Number of buttons. */
  get count(): number {
    return this.rows.length;
  }

  /** A button's rectangle (after layout). */
  rowRect(i: number): { x: number; y: number; w: number; h: number } {
    const r = this.rows[i]!;
    return { x: r.boxX, y: r.boxY, w: r.boxW, h: r.boxH };
  }

  get contentHeight(): number {
    return this.heightWithin(Infinity);
  }

  /** The menu's height when it must fit in `maxHeight` (its gaps shrunk, to 2 px at least; then in columns). */
  heightWithin(maxHeight: number): number {
    const n = this.rowsPerColumn(maxHeight);
    return n * this.itemH + Math.max(0, n - 1) * this.gapWithin(maxHeight, n);
  }

  /** The menu's width when it must fit in `maxHeight`: one button, or its columns side by side. */
  widthWithin(maxHeight: number): number {
    const cols = Math.ceil(this.rows.length / this.rowsPerColumn(maxHeight));
    return cols * this.itemWidth + (cols - 1) * COLUMN_GAP;
  }

  /** How many rows a column holds in `maxHeight` (rowsPerColumn). */
  private rowsPerColumn(maxHeight: number): number {
    return rowsPerColumn(this.rows.length, this.itemH, maxHeight);
  }

  private gapWithin(maxHeight: number, n = this.rows.length): number {
    if (n < 2 || maxHeight >= n * this.itemH + (n - 1) * this.gap) return this.gap;
    return Math.max(MIN_GAP, Math.min(this.gap, Math.floor((maxHeight - n * this.itemH) / (n - 1))));
  }

  /**
   * Places the menu with its top-center at (cx, top); on a screen too short for it, the gaps
   * between the rows shrink so it fits in `maxHeight`, and if it still does not fit, the rows go
   * in columns side by side, centred on `cx`.
   */
  layout(cx: number, top: number, maxHeight = Infinity): void {
    const per = this.rowsPerColumn(maxHeight);
    this.perColumn = per < this.rows.length ? per : Infinity;
    this.nav.dirs = this.columns ? ARROWS : UP_DOWN;
    const step = this.itemH + this.gapWithin(maxHeight, per);
    const left = cx - this.widthWithin(maxHeight) / 2 + this.itemWidth / 2;
    this.rows.forEach((r, k) => {
      const col = Math.floor(k / per);
      const rcx = per < this.rows.length ? left + col * (this.itemWidth + COLUMN_GAP) : cx;
      const x = Math.round(rcx - this.itemWidth / 2);
      const y = Math.round(top + (k % per) * step);
      r.place(x, y, Math.round(rcx), Math.round(y + this.itemH / 2));
    });
    this.redraw();
  }

  /** The buttons are in columns (left/right step across them). */
  get columns(): boolean {
    return this.perColumn < this.rows.length;
  }

  refreshLabels(): void {
    for (const r of this.rows) r.refreshLabel();
  }

  update(dt: number, input: Input): void {
    this.time += dt;
    const k = this.list.pick(input, this.nav, this.time);
    if (k >= 0) this.rows[k]?.item.action();
  }

  private redraw(): void {
    this.list.draw(this.time);
  }
}
