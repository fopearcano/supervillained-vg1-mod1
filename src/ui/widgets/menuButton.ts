import { Container, Graphics } from 'pixi.js';
import { PixelText } from '../../core/render/text/pixelText';
import type { MenuItem } from './menu';
import { C, paintButton } from './retro';

/**
 * One retro button of a Menu: its box and its label, [box, text]. It stays at 0, 0; its
 * rectangle (boxX, boxY, boxW, boxH) is in the menu's coordinates, set by the menu's layout. The
 * menu picks it with keys and taps through a PickList (pickList.ts).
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
    paintButton(this.box, this.boxX, this.boxY, this.boxW, this.boxH, sel, blink, { alpha: 0.55, selAlpha: 0.75 });
  }
}

function label(item: MenuItem): string {
  return typeof item.label === 'function' ? item.label() : item.label;
}
