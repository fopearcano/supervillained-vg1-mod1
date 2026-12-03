import { Container, Graphics } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect, retroBox } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { boatSideways } from './sideways';

/**
 * The boat's bars (story/minigames/action.ts BoatGame): the distance to the ship, the water in
 * the boat and the caption over them. Drawn at the end of the game's update.
 */
export class BoatView extends Container {
  private readonly g = new Graphics();
  private readonly caption = new PixelText('EASE ALONGSIDE: GENTLE STROKES', { color: C.cyan, shadow: '#000000', align: 'center' }).setOrigin(0.5);
  /** Sideways, each bar's name over it (made on the first sideways frame). */
  private names: [PixelText, PixelText] | null = null;

  constructor() {
    super();
    this.addChild(this.g, this.caption);
  }

  /** `progress` and `water` in 0..1; `swampedT` > 0 while the boat is swamped. */
  draw(w: number, h: number, progress: number, water: number, swampedT: number): void {
    if (isLandscape(w, h)) {
      this.drawSideways(w, h, progress, water, swampedT);
      return;
    }
    if (this.names) for (const t of this.names) t.visible = false;
    const g = this.g;
    g.clear();
    const bw = w - 60;
    const bar = (y: number, frac: number, color: number) => {
      g.rect(30, y, bw, 8).fill({ color: 0x000000, alpha: 0.6 });
      g.rect(31, y + 1, Math.round((bw - 2) * Math.max(0, Math.min(1, frac))), 6).fill(color);
      frameRect(g, 30, y, bw, 8, hex(C.yellow));
    };
    bar(h - 118, progress, 0x5ac8ff);
    bar(h - 100, water, 0x2a6aff);
    this.caption.setText(swampedT > 0 ? 'SWAMPED!' : progress > 0.75 ? 'ALMOST ALONGSIDE...' : 'EASE ALONGSIDE: GENTLE STROKES\n(DISTANCE / WATER IN THE BOAT)');
    this.caption.position.set(Math.round(w / 2), h - 136);
  }

  /**
   * Sideways: a box at the bottom with the caption and the two bars side by side, each named
   * over it (ui/minigames/sideways.ts), so the stage and the notices keep the middle.
   */
  private drawSideways(w: number, h: number, progress: number, water: number, swampedT: number): void {
    const s = boatSideways(w, h);
    if (!this.names) {
      const name = (text: string) => new PixelText(text, { color: C.white, shadow: '#000000' });
      this.names = [name('DISTANCE'), name('WATER IN THE BOAT')];
      this.addChild(...this.names);
    }
    const g = this.g;
    g.clear();
    retroBox(g, s.panel.x, s.panel.y, s.panel.w, s.panel.h, C.red, C.yellow, 0.6);
    const fills = [
      [progress, 0x5ac8ff],
      [water, 0x2a6aff],
    ] as const;
    s.bars.forEach((b, k) => {
      const [frac, color] = fills[k]!;
      g.rect(b.x, b.y, b.w, b.h).fill({ color: 0x000000, alpha: 0.6 });
      g.rect(b.x + 1, b.y + 1, Math.round((b.w - 2) * Math.max(0, Math.min(1, frac))), b.h - 2).fill(color);
      frameRect(g, b.x, b.y, b.w, b.h, hex(C.yellow));
      const t = this.names![k]!;
      t.visible = true;
      t.position.set(b.x, s.labelY);
    });
    this.caption.setText(swampedT > 0 ? 'SWAMPED!' : progress > 0.75 ? 'ALMOST ALONGSIDE...' : 'EASE ALONGSIDE: GENTLE STROKES');
    this.caption.position.set(Math.round(w / 2), s.captionY);
  }
}
