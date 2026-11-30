import { PixelText } from '../../core/render/text/pixelText';
import { C } from '../widgets/retro';
import { Container, Graphics } from 'pixi.js';

/** Big centered text (titles, SLAP!, YOU HAVE BEEN SUPERVILLAINED) and the Professor's box. */
export class CardLayer extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  private readonly dim = new Graphics();
  readonly big = new PixelText('', { scale: 2, outline: '#120818', glow: 'self', glowAlpha: 0.35, align: 'center' }).setOrigin(0.5);
  readonly small = new PixelText('', { color: C.white, shadow: '#000000', align: 'center', lineGap: 4 }).setOrigin(0.5, 0);
  /** Optional small line above the big text ("YOU HAVE BEEN"). */
  readonly above = new PixelText('', { color: C.white, shadow: '#000000', align: 'center' }).setOrigin(0.5, 0);
  readonly tap = new PixelText('TAP', { color: C.yellow, shadow: '#000000' }).setOrigin(0.5);
  private w = 216;
  private h = 400;
  private time = 0;
  showTap = false;

  constructor() {
    super();
    this.root.addChild(this.dim, this.above, this.big, this.small, this.tap);
    this.root.visible = false;
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.big.setStyle({ maxWidth: w - 12 });
    this.small.setStyle({ maxWidth: w - 20 });
  }

  show(big: string, small = '', color: string = C.yellow, dim = 0.55, above = ''): void {
    this.root.visible = true;
    // Double size only when every (explicit) line fits: 12 glyphs at 16 px on a 216-px screen.
    const longest = Math.max(...big.split('\n').map((l) => l.length));
    this.big.setStyle({ color, scale: longest <= 12 ? 2 : 1 });
    this.big.setText(big);
    this.small.setText(small);
    this.above.setText(above);
    this.dim.clear().rect(0, 0, this.w, this.h).fill({ color: 0x000000, alpha: dim });
    const aboveH = above ? this.above.textHeight + 10 : 0;
    const total = aboveH + this.big.textHeight + (small ? this.small.textHeight + 12 : 0);
    const top = Math.round(this.h * 0.42 - total / 2);
    this.above.position.set(Math.round(this.w / 2), top);
    this.big.position.set(Math.round(this.w / 2), top + aboveH + Math.round(this.big.textHeight / 2));
    this.small.position.set(Math.round(this.w / 2), top + aboveH + this.big.textHeight + 12);
    this.tap.position.set(Math.round(this.w / 2), Math.round(this.h * 0.82));
    this.time = 0;
  }

  hide(): void {
    this.root.visible = false;
  }

  update(dt: number): void {
    this.time += dt;
    this.tap.visible = this.showTap && this.time > 0.6 && Math.floor(this.time * 2.5) % 2 === 0;
  }
}
