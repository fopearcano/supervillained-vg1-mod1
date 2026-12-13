import { Container, Graphics } from 'pixi.js';
import { hex } from '../../core/util/color';
import { C, frameRect } from '../widgets/retro';
import { ButtonList, drawHighlight, type Button, type ButtonCursor } from './buttonList';
import { retryLayout, type Rect } from './sideways';

/**
 * A lost beat game's TRY AGAIN and GO ON (story/minigames/retryChoice.ts), under its end's banner
 * (retryLayout): two buttons boxed as the word games' are, with the keyboard's highlight.
 */
export class RetryView extends Container {
  private readonly g = new Graphics();
  private readonly list = new ButtonList();

  constructor() {
    super();
    this.addChild(this.g, this.list);
  }

  /** The two buttons, TRY AGAIN first (ids 'retry' and 'on'). */
  get buttons(): readonly Button[] {
    return this.list.buttons;
  }

  /** Lays the buttons out under (or above) `banner`, the end's plate as laid out. */
  layout(w: number, h: number, banner: Rect, labels: { readonly retry: string; readonly on: string }): void {
    this.list.clear();
    const [a, b] = retryLayout(w, h, banner);
    this.list.add('retry', labels.retry, a.x, a.y, a.w, C.yellow);
    this.list.add('on', labels.on, b.x, b.y, b.w, C.cyan);
  }

  draw(cursor: ButtonCursor, time: number): void {
    const g = this.g;
    g.clear();
    for (const b of this.list.buttons) {
      g.rect(b.x, b.y, b.w, b.h).fill({ color: 0x000000, alpha: 0.82 });
      frameRect(g, b.x, b.y, b.w, b.h, hex(C.red));
    }
    drawHighlight(g, this.list.buttons, cursor, time);
  }
}
