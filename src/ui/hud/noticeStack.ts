import { Container } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { PixelText } from '../../core/render/text/pixelText';

/**
 * Held sideways (a view wider than tall) the HUD's band is short and Zampanò stands close under
 * it: the notices start just under the HUD (not lower than TOP) and stay out of the HUD's side
 * columns (the meters on the right), SIDE px from each edge, wrapping sooner.
 */
export const NOTICE_LANDSCAPE = { TOP: 30, SIDE: 70 } as const;

/**
 * One screen-space change notice (+5 SENTIMENT...): hidden while its delay lasts, then it rises
 * and fades for 2 s under the HUD. It stays at (0, 0); its text keeps the uiLayer coordinates.
 */
export class Notice extends Container {
  private readonly text: PixelText;
  /** Seconds left: the delay before it shows, then 2 on screen. */
  life: number;

  /** `maxWidth`: where its text wraps (w - 16 upright). */
  constructor(text: string, color: string, w: number, life: number, maxWidth = w - 16) {
    super();
    const t = new PixelText(text, { color, outline: '#000000', align: 'center', maxWidth }).setOrigin(0.5, 0);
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
  /** The view is wider than tall (StoryScene.resize): NOTICE_LANDSCAPE. */
  private sideways = false;

  constructor(
    private readonly layer: Container,
    /** The HUD: its lowest line on screen (notices go below). */
    private readonly hud: { readonly bottom: number },
  ) {}

  /** The view's size (the scene's resize): held sideways, the notices go higher and narrower. */
  layout(w: number, h: number): void {
    this.sideways = isLandscape(w, h);
  }

  /** `w`: the view's width; `delay`: seconds before it shows. */
  push(text: string, color: string, w: number, delay: number): void {
    const n = this.sideways ? new Notice(text, color, w, 2 + delay, w - NOTICE_LANDSCAPE.SIDE * 2) : new Notice(text, color, w, 2 + delay);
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
    let y = Math.max(this.sideways ? NOTICE_LANDSCAPE.TOP : 84, Math.round(this.hud.bottom + 6));
    for (const n of this.notices) y = n.place(y);
  }
}
