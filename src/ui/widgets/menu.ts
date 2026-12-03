import { Container } from 'pixi.js';
import type { Input } from '../../core/input';
import { MenuButton } from './menuButton';

export interface MenuItem {
  label: string | (() => string);
  action: () => void;
  color?: string;
}

/**
 * Vertical list of retro buttons. Works with taps (hit test on release) and with the keyboard
 * (up/down + Enter/Space/J/X: Input.consumeContinue).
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

  /** The menu's height when it must fit in `maxHeight` (its gaps shrunk, to 2 px at least). */
  heightWithin(maxHeight: number): number {
    return this.rows.length * this.itemH + Math.max(0, this.rows.length - 1) * this.gapWithin(maxHeight);
  }

  private gapWithin(maxHeight: number): number {
    const n = this.rows.length;
    if (n < 2 || maxHeight >= n * this.itemH + (n - 1) * this.gap) return this.gap;
    return Math.max(2, Math.min(this.gap, Math.floor((maxHeight - n * this.itemH) / (n - 1))));
  }

  /**
   * Places the menu with its top-center at (cx, top); on a screen too short for it, the gaps
   * between the rows shrink so it fits in `maxHeight`.
   */
  layout(cx: number, top: number, maxHeight = Infinity): void {
    const step = this.itemH + this.gapWithin(maxHeight);
    this.rows.forEach((r, k) => {
      const x = Math.round(cx - this.itemWidth / 2);
      const y = Math.round(top + k * step);
      r.place(x, y, Math.round(cx), Math.round(y + this.itemH / 2));
    });
    this.redraw();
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
