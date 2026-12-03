import { isLandscape } from '../../core/app/display';
import { PixelText } from '../../core/render/text/pixelText';
import { C } from '../widgets/retro';
import { cardBigScale, SIDEWAYS_CARD } from './storyLayout';
import { Container, Graphics } from 'pixi.js';

/**
 * Big centered text (titles, SLAP!, YOU HAVE BEEN SUPERVILLAINED) and the Professor's box.
 * Sideways (a view wider than tall) the block sits in the middle of the view, under the HUD, its
 * big text doubles whenever it fits the width and its small text keeps to SIDEWAYS_CARD.SMALL_MAX_W.
 */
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
  /** What is shown (kept so a turn of the screen can lay it out again). */
  private shown: { big: string; small: string; color: string; dim: number; above: string } | null = null;

  constructor() {
    super();
    this.root.addChild(this.dim, this.above, this.big, this.small, this.tap);
    this.root.visible = false;
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.big.setStyle({ maxWidth: w - 12 });
    this.small.setStyle({ maxWidth: isLandscape(w, h) ? Math.min(w - 20, SIDEWAYS_CARD.SMALL_MAX_W) : w - 20 });
    // The screen turned (or resized) while a card showed: lay it out for the new view.
    const s = this.shown;
    if (s && this.root.visible) this.place(s.big, s.small, s.color, s.dim, s.above);
  }

  show(big: string, small = '', color: string = C.yellow, dim = 0.55, above = ''): void {
    this.root.visible = true;
    this.shown = { big, small, color, dim, above };
    this.place(big, small, color, dim, above);
    this.time = 0;
  }

  private place(big: string, small: string, color: string, dim: number, above: string): void {
    const sideways = isLandscape(this.w, this.h);
    // Double size only when every (explicit) line fits: 12 glyphs at 16 px on a 216-px screen
    // (sideways: the view's width).
    const longest = Math.max(...big.split('\n').map((l) => l.length));
    this.big.setStyle({ color, scale: cardBigScale(longest, this.w, this.h) });
    this.big.setText(big);
    this.small.setText(small);
    this.above.setText(above);
    this.dim.clear().rect(0, 0, this.w, this.h).fill({ color: 0x000000, alpha: dim });
    const aboveH = above ? this.above.textHeight + 10 : 0;
    const total = aboveH + this.big.textHeight + (small ? this.small.textHeight + 12 : 0);
    const top = Math.round(this.h * (sideways ? SIDEWAYS_CARD.CENTRE : 0.42) - total / 2);
    this.above.position.set(Math.round(this.w / 2), top);
    this.big.position.set(Math.round(this.w / 2), top + aboveH + Math.round(this.big.textHeight / 2));
    this.small.position.set(Math.round(this.w / 2), top + aboveH + this.big.textHeight + 12);
    this.tap.position.set(Math.round(this.w / 2), Math.round(this.h * (sideways ? SIDEWAYS_CARD.TAP : 0.82)));
  }

  hide(): void {
    this.root.visible = false;
    this.shown = null;
  }

  update(dt: number): void {
    this.time += dt;
    this.tap.visible = this.showTap && this.time > 0.6 && Math.floor(this.time * 2.5) % 2 === 0;
  }
}
