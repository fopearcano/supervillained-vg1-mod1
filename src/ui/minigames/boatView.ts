import { Container, Graphics } from 'pixi.js';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';

/**
 * The boat's bars (story/minigames/action.ts BoatGame): the distance to the ship, the water in
 * the boat and the caption over them. Drawn at the end of the game's update.
 */
export class BoatView extends Container {
  private readonly g = new Graphics();
  private readonly caption = new PixelText('EASE ALONGSIDE: GENTLE STROKES', { color: C.cyan, shadow: '#000000', align: 'center' }).setOrigin(0.5);

  constructor() {
    super();
    this.addChild(this.g, this.caption);
  }

  /** `progress` and `water` in 0..1; `swampedT` > 0 while the boat is swamped. */
  draw(w: number, h: number, progress: number, water: number, swampedT: number): void {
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
}
