import { Container } from 'pixi.js';
import type { Input } from '../../core/input';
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
 * Vertical list of retro buttons. Works with taps (hit test on release) and with the keyboard
 * (up/down + Enter/Space/J/X: Input.consumeContinue). On a screen too short for one column even
 * with its gaps closed up (a phone held sideways, OPTIONS > LANDSCAPE), the buttons go in columns
 * side by side, filled top to bottom; left/right then step across the columns.
 */
export class Menu extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  private readonly rows: MenuButton[] = [];
  selected = 0;
  private time = 0;
  /** Keyboard navigation is active (shows the selection marker). */
  private keyboard = false;
  /** Rows per column at the last layout (all of them: one column). */
  private perColumn = Infinity;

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
    if (input.consume('up')) {
      this.keyboard = true;
      this.selected = (this.selected + this.rows.length - 1) % this.rows.length;
    }
    if (input.consume('down')) {
      this.keyboard = true;
      this.selected = (this.selected + 1) % this.rows.length;
    }
    if (this.columns) {
      // Across the columns, keeping the row; the last column may be shorter (its last button).
      const per = this.perColumn;
      const across = (dir: number): void => {
        this.keyboard = true;
        const cols = Math.ceil(this.rows.length / per);
        const col = (Math.floor(this.selected / per) + dir + cols) % cols;
        this.selected = Math.min(this.rows.length - 1, col * per + (this.selected % per));
      };
      if (input.consume('left')) across(-1);
      if (input.consume('right')) across(1);
    }
    if (input.consumeContinue()) {
      this.rows[this.selected]?.item.action();
      return;
    }
    for (const tap of input.consumeTaps()) {
      const hit = this.rows.findIndex((r) => tap.x >= r.boxX - 4 && tap.x <= r.boxX + r.boxW + 4 && tap.y >= r.boxY - 3 && tap.y <= r.boxY + r.boxH + 3);
      if (hit >= 0) {
        this.selected = hit;
        this.redraw();
        this.rows[hit]!.item.action();
        return;
      }
    }
    this.redraw();
  }

  private redraw(): void {
    const blink = Math.floor(this.time * 4) % 2 === 0;
    this.rows.forEach((r, k) => {
      const sel = this.keyboard && k === this.selected;
      r.draw(sel, blink);
    });
  }
}
