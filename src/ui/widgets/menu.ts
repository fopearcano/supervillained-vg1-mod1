import { Container, Graphics } from 'pixi.js';
import { PixelText } from '../../core/render/text/pixelText';
import type { MenuItem } from '../menu';
import { C, frameRect } from '../retro';
import { hex } from '../../core/util/color';

/**
 * One retro button of a Menu: its box and its label, [box, text]. It stays at 0, 0; its
 * rectangle (boxX, boxY, boxW, boxH) is in the menu's coordinates, set by the menu's layout.
 * Scripts read `item` and `text` (scripts/story-smoke.mjs, scripts/screenshot.mjs).
 */
export class MenuButton extends Container {
  private readonly box: Graphics;
  readonly text: PixelText;
  boxX = 0;
  boxY = 0;

  constructor(
    readonly item: MenuItem,
    readonly boxW: number,
    readonly boxH: number,
  ) {
    super();
    const box = new Graphics();
    const text = new PixelText(label(item), { color: item.color ?? C.yellow, shadow: '#120818' }).setOrigin(0.5, 0.5);
    this.box = box;
    this.text = text;
    this.addChild(box, text);
  }

  /** Puts the box's top-left at (boxX, boxY) and the label's centre at (textX, textY). */
  place(boxX: number, boxY: number, textX: number, textY: number): void {
    this.boxX = boxX;
    this.boxY = boxY;
    this.text.position.set(textX, textY);
  }

  refreshLabel(): void {
    this.text.setText(label(this.item));
  }

  /** Repaints the box: `sel` is the keyboard selection, `blink` its frame's blink. */
  draw(sel: boolean, blink: boolean): void {
    const g = this.box;
    g.clear();
    g.rect(this.boxX, this.boxY, this.boxW, this.boxH).fill({ color: sel ? 0x3a1050 : 0x000000, alpha: sel ? 0.75 : 0.55 });
    frameRect(g, this.boxX, this.boxY, this.boxW, this.boxH, hex(C.red));
    frameRect(g, this.boxX + 1, this.boxY + 1, this.boxW - 1, this.boxH - 1, hex(sel && blink ? C.white : C.yellow), 0.9);
  }
}

function label(item: MenuItem): string {
  return typeof item.label === 'function' ? item.label() : item.label;
}
