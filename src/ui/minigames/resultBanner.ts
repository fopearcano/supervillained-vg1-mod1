import { Container, Graphics } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { PixelText } from '../../core/render/text/pixelText';
import { hex } from '../../core/util/color';
import { C, frameRect } from '../widgets/retro';
import { SIDEWAYS_TOP, type Rect } from './sideways';

/** The banner's padding around its line, and the room kept free either side of it (px). */
const PAD = 6;
const MARGIN = 12;

/**
 * Where the end of a mini-game shows its line (pure: tests/minigameFrame.test.ts): a plate across
 * the board's middle, under the HUD's band sideways. `textW` / `textH` are the line's measured size.
 */
export function bannerRect(w: number, h: number, textW: number, textH: number): Rect {
  const bw = Math.min(w - MARGIN * 2, textW + PAD * 2);
  const bh = textH + PAD * 2;
  const top = isLandscape(w, h) ? SIDEWAYS_TOP : 0;
  const cy = Math.round(top + (h - top) * 0.45);
  return { x: Math.round((w - bw) / 2), y: Math.round(cy - bh / 2), w: bw, h: bh };
}

/** The widest a banner's line may run (px), so the plate keeps MARGIN either side of it. */
export function bannerTextWidth(w: number): number {
  return w - MARGIN * 2 - PAD * 2;
}

/**
 * The end of a mini-game held on its board (story/minigames/miniGame.ts, MiniGameStep): one line
 * on a plate, bordered green when it was won and orange when it was lost.
 */
export class ResultBanner extends Container {
  private readonly plate = new Graphics();
  private readonly line: PixelText;
  private won = true;
  private shownW = -1;

  constructor() {
    super();
    this.line = new PixelText('', { color: C.white, shadow: '#000000', align: 'center' }).setOrigin(0.5);
    this.addChild(this.plate, this.line);
  }

  show(text: string, won: boolean, w: number, h: number): void {
    this.won = won;
    this.line.setText(text);
    this.shownW = -1;
    this.layout(w, h);
  }

  layout(w: number, h: number): void {
    if (w !== this.shownW) {
      this.shownW = w;
      this.line.setStyle({ maxWidth: bannerTextWidth(w) });
    }
    const r = bannerRect(w, h, this.line.textWidth, this.line.textHeight);
    this.plate.clear();
    this.plate.rect(r.x, r.y, r.w, r.h).fill({ color: 0x000000, alpha: 0.82 });
    frameRect(this.plate, r.x, r.y, r.w, r.h, hex(this.won ? C.green : C.orange));
    this.line.position.set(Math.round(r.x + r.w / 2), Math.round(r.y + r.h / 2));
  }
}
