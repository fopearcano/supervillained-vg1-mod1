import { Container, type Graphics } from 'pixi.js';
import { pixelFont } from '../../core/render/text/pixelFont';
import { PixelText } from '../../core/render/text/pixelText';
import { balancedChars } from '../text/format';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';

/** A word game's button (or a lost beat game's TRY AGAIN / GO ON): its hit rect, its label and the id the game reads (scripts read `id`). */
export interface Button {
  x: number;
  y: number;
  w: number;
  h: number;
  t: PixelText;
  id: string;
}

/** The keyboard highlight's state (KeyCursor, story/minigames/buttonPicker.ts). */
export interface ButtonCursor {
  /** The highlighted button among `count`, or -1 while hidden. */
  current(count: number): number;
}

/**
 * The word games' tappable buttons: their labels and their rects. The labels are this list's
 * children, so it sits after the view's texts; the boxes are painted into the view's backdrop
 * Graphics, under those texts.
 */
export class ButtonList extends Container {
  buttons: Button[] = [];

  /** Destroys the labels and empties the list. */
  clear(): void {
    for (const b of this.buttons) b.t.destroy();
    this.buttons = [];
  }

  /**
   * A button `w` wide at (x, y), at least 16 px tall (the rumour's pieces). `even` (the letter's
   * column, sideways): its label kept a glyph clear of both edges and, when it takes two lines,
   * wrapped into lines of even length (no word left alone under the rest).
   */
  add(id: string, label: string, x: number, y: number, w: number, color: string = C.cyan, even = false): void {
    let maxWidth = w - 8;
    if (even) {
      const glyph = pixelFont().advance;
      maxWidth = balancedChars(label, Math.floor((w - 2 * glyph) / glyph)) * glyph;
    }
    const t = new PixelText(label, { color, shadow: '#000000', maxWidth, align: 'center' }).setOrigin(0.5);
    const h = Math.max(16, t.textHeight + 8);
    t.position.set(Math.round(x + w / 2), Math.round(y + h / 2));
    this.addChild(t);
    this.buttons.push({ x, y, w, h, t, id });
  }

  /** Moves button `b` to `y` and makes it `h` tall, its label kept in the middle (a row of a grid, sideways). */
  place(b: Button, y: number, h: number): void {
    b.y = y;
    b.h = h;
    b.t.position.set(Math.round(b.x + b.w / 2), Math.round(y + h / 2));
  }

  /** A row across a screen `w` wide, 16 px in, as tall as its text (the letter's lines); returns its height. */
  addRow(id: string, label: string, y: number, color: string, w: number): number {
    const t = new PixelText(label, { color, shadow: '#000000', maxWidth: w - 40, align: 'center' }).setOrigin(0.5);
    const h = t.textHeight + 8;
    t.position.set(Math.round(w / 2), Math.round(y + h / 2));
    this.addChild(t);
    this.buttons.push({ id, x: 16, y, w: w - 32, h, t });
    return h;
  }
}

/** The highlight (as ui/widgets/menu.ts draws its selection), over the button's box and under its label. */
export function drawHighlight(g: Graphics, buttons: readonly Button[], cursor: ButtonCursor, time: number): void {
  const lit = cursor.current(buttons.length);
  if (lit < 0) return;
  const b = buttons[lit]!;
  const blink = Math.floor(time * 4) % 2 === 0;
  g.rect(b.x, b.y, b.w, b.h).fill({ color: 0x3a1050, alpha: 0.75 });
  frameRect(g, b.x, b.y, b.w, b.h, hex(C.red));
  frameRect(g, b.x + 1, b.y + 1, b.w - 1, b.h - 1, hex(blink ? C.white : C.yellow), 0.9);
}
