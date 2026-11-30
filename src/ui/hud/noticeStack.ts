import { Container } from 'pixi.js';
import { PixelText } from '../../core/render/text/pixelText';

/**
 * One screen-space change notice (+5 COMMOZIONE...): hidden while its delay lasts, then it rises
 * and fades for 2 s under the HUD. It stays at (0, 0); its text keeps the uiLayer coordinates.
 */
export class Notice extends Container {
  private readonly text: PixelText;
  /** Seconds left: the delay before it shows, then 2 on screen. */
  life: number;

  constructor(text: string, color: string, w: number, life: number) {
    super();
    const t = new PixelText(text, { color, outline: '#000000', align: 'center', maxWidth: w - 16 }).setOrigin(0.5, 0);
    t.position.set(Math.round(w / 2), 84);
    t.visible = false;
    this.text = t;
    this.addChild(t);
    this.life = life;
  }

  /** Shows it (once its delay is over) with its top near `y`; returns the next notice's `y`. */
  place(y: number): number {
    this.text.visible = this.life < 2;
    if (!this.text.visible) return y;
    this.text.y = Math.round(y - (2 - this.life) * 3);
    this.text.alpha = Math.min(1, this.life * 2);
    y += this.text.textHeight + 4;
    return y;
  }
}

/**
 * The story's notices, stacked under the HUD. A plain controller: each Notice is appended to the
 * layer when it is pushed (after whatever the layer holds then) and destroyed when it runs out.
 */
export class NoticeStack {
  private readonly notices: Notice[] = [];

  constructor(
    private readonly layer: Container,
    /** The HUD: its lowest line on screen (notices go below). */
    private readonly hud: { readonly bottom: number },
  ) {}

  /** `w`: the view's width; `delay`: seconds before it shows. */
  push(text: string, color: string, w: number, delay: number): void {
    const n = new Notice(text, color, w, 2 + delay);
    this.layer.addChild(n);
    this.notices.push(n);
  }

  update(dt: number): void {
    for (let k = this.notices.length - 1; k >= 0; k--) {
      const n = this.notices[k]!;
      n.life -= dt;
      if (n.life <= 0) {
        n.destroy({ children: true });
        this.notices.splice(k, 1);
      }
    }
    let y = Math.max(84, Math.round(this.hud.bottom + 6));
    for (const n of this.notices) y = n.place(y);
  }
}
