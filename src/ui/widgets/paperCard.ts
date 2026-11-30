import { Container, Graphics } from 'pixi.js';
import { PixelText } from '../../core/render/text/pixelText';
import { frameRect } from './retro';
import { hex } from '../../core/util/color';

/** Ink colors on the paper cards of the title page (GLOSSARY, COUCH). */
export const INK = '#1c1626';
export const FADED = '#6a6478';
export const PAPER = 0xf3ecd8;

/**
 * Width of the text itself (a PixelText's sprite is padded and rounded up to 16 px; a BoldText
 * is its text plus the 1-px offset copy).
 */
export function textW(o: Container): number {
  if (o instanceof PixelText) return o.textWidth;
  const first = o.children[0];
  return first instanceof PixelText ? first.textWidth + 1 : o.width;
}

/** Height of the text itself (see textW). */
export function textH(o: Container): number {
  if (o instanceof PixelText) return o.textHeight;
  const first = o.children[0];
  return first instanceof PixelText ? first.textHeight : o.height;
}

/** Faux bold: the text twice, one pixel apart (two PixelTexts, at x 0 and 1). */
export class BoldText extends Container {
  constructor(text: string, color: string, scale = 1, maxWidth = 0, lineGap = 3) {
    super();
    for (const dx of [0, 1]) {
      const t = new PixelText(text, { color, scale, maxWidth, lineGap });
      t.x = dx;
      this.addChild(t);
    }
  }
}

/** A floating paper card: a drop shadow, paper, a double frame in the accent colors. */
export function drawPaperCard(g: Graphics, x: number, y: number, w: number, h: number, accent: string, accentInk: string): void {
  g.clear();
  g.rect(x + 3, y + 3, w, h).fill({ color: 0x000000, alpha: 0.45 });
  g.rect(x, y, w, h).fill({ color: PAPER });
  frameRect(g, x, y, w, h, hex(accent));
  frameRect(g, x + 2, y + 2, w - 4, h - 4, hex(accentInk), 0.6);
}

/**
 * A small framed text button on a card (CLOSE, <, >): its box, then its caption. It stays at
 * (0, 0) in its parent; `place` draws the box and puts the caption in the parent's coordinates.
 */
export class CardButton extends Container {
  private readonly box = new Graphics();
  private readonly caption: PixelText;

  constructor(text: string, color: string) {
    super();
    this.caption = new PixelText(text, { color });
    this.addChild(this.box, this.caption);
  }

  /** Width of the caption's text (the button is that, rounded, plus 16). */
  get captionWidth(): number {
    return this.caption.textWidth;
  }

  /** Draws the button with its top-left corner at (x, y). Returns its size. */
  place(x: number, y: number, accent: string, accentInk: string): { w: number; h: number } {
    const w = Math.round(this.caption.textWidth) + 16;
    const h = 15;
    this.caption.position.set(x + 8, y + 4);
    this.box.clear();
    this.box.rect(x, y, w, h).fill({ color: hex(accent), alpha: 0.18 });
    frameRect(this.box, x, y, w, h, hex(accentInk));
    return { w, h };
  }
}
