import { Container, Graphics } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { PixelText } from '../../core/render/text/pixelText';
import { NOTICE_LANDSCAPE, SIDEWAYS_HUD, sidewaysNoticeBand } from '../story/storyHudLayout';

/** The notices' sideways numbers live with the HUD's (ui/story/storyHudLayout.ts). */
export { NOTICE_LANDSCAPE };

/**
 * One screen-space change notice (+5 SENTIMENT...): hidden while its delay lasts, then it rises
 * and fades for 2 s under the HUD. It stays at (0, 0); its text keeps the uiLayer coordinates.
 * Held sideways it sits on a dark plate (the stage runs up to the top edge there) and stays put
 * while it fades: the short view has no room for it to rise into.
 */
export class Notice extends Container {
  private readonly text: PixelText;
  /** Sideways: the plate behind the text (null upright). */
  private readonly plate: Graphics | null;
  /** The text size the plate was drawn for. */
  private plateW = -1;
  private plateH = -1;
  /** Seconds left: the delay before it shows, then 2 on screen. */
  life: number;

  /** `maxWidth`: where its text wraps (w - 16 upright); `plated`: sideways, on its plate. */
  constructor(text: string, color: string, w: number, life: number, maxWidth = w - 16, plated = false) {
    super();
    this.plate = plated ? new Graphics() : null;
    if (this.plate) {
      this.plate.visible = false;
      this.addChild(this.plate);
    }
    const t = new PixelText(text, { color, outline: '#000000', align: 'center', maxWidth }).setOrigin(0.5, 0);
    t.position.set(Math.round(w / 2), 84);
    t.visible = false;
    this.text = t;
    this.addChild(t);
    this.life = life;
  }

  /** Sideways: centred on `cx`, wrapping at `maxWidth` (the text is redrawn only when that changes). */
  fit(cx: number, maxWidth: number): void {
    this.text.x = cx;
    if (this.text.style.maxWidth !== maxWidth) this.text.setStyle({ maxWidth });
  }

  /** Shows it (once its delay is over) with its top near `y`; returns the next notice's `y`. */
  place(y: number): number {
    this.text.visible = this.life < 2;
    if (this.plate) return this.placePlated(y);
    if (!this.text.visible) return y;
    this.text.y = Math.round(y - (2 - this.life) * 3);
    this.text.alpha = Math.min(1, this.life * 2);
    y += this.text.textHeight + 4;
    return y;
  }

  /** The lower edge of its plate while it shows (0 hidden, or upright). */
  get lowerEdge(): number {
    if (!this.plate || !this.text.visible) return 0;
    return this.text.y + this.text.textHeight + NOTICE_LANDSCAPE.PAD;
  }

  /** Sideways: at `y`, on its plate; the next one's plate starts where this one's ends. */
  private placePlated(y: number): number {
    const plate = this.plate!;
    const t = this.text;
    plate.visible = t.visible;
    if (!t.visible) return y;
    const p = NOTICE_LANDSCAPE.PAD;
    if (t.textWidth !== this.plateW || t.textHeight !== this.plateH) {
      this.plateW = t.textWidth;
      this.plateH = t.textHeight;
      plate.clear().rect(0, 0, t.textWidth + p * 2, t.textHeight + p * 2).fill({ color: SIDEWAYS_HUD.PLATE, alpha: SIDEWAYS_HUD.PLATE_ALPHA });
    }
    t.y = Math.round(y);
    t.alpha = plate.alpha = Math.min(1, this.life * 2);
    plate.position.set(t.x - Math.round(t.textWidth / 2) - p, t.y - p);
    return t.y + t.textHeight + p * 2;
  }
}

/** What the notices read on the HUD. */
export interface NoticeHud {
  /** Its lowest line on screen (notices go below, upright). */
  readonly bottom: number;
  /** Sideways: the lower edge of its text's plates (its right-hand column aside). */
  readonly textBandBottom: number;
}

/**
 * The story's notices, stacked under the HUD. A plain controller: each Notice is appended to the
 * layer when it is pushed (after whatever the layer holds then) and destroyed when it runs out.
 * Held sideways they go where ui/story/storyHudLayout.ts says (right under the HUD's text, beside
 * its meters, or under the whole HUD), each on its plate.
 */
export class NoticeStack {
  private readonly notices: Notice[] = [];
  /** The view is wider than tall (StoryScene.resize): sidewaysNoticeBand. */
  private sideways = false;
  private w = 216;
  /** Sideways: speech keeps under this line (the notices' lower edge, coming back up gently). */
  private clear = 0;

  constructor(
    private readonly layer: Container,
    /** The HUD: where its lines end on screen (notices go below). */
    private readonly hud: NoticeHud,
  ) {}

  /** The view's size (the scene's resize): held sideways, the notices go higher, on plates. */
  layout(w: number, h: number): void {
    this.sideways = isLandscape(w, h);
    this.w = w;
  }

  /** `w`: the view's width; `delay`: seconds before it shows. */
  push(text: string, color: string, w: number, delay: number): void {
    const n = this.sideways
      ? new Notice(text, color, w, 2 + delay, sidewaysNoticeBand(w, this.hud.textBandBottom).maxWidth, true)
      : new Notice(text, color, w, 2 + delay);
    this.layer.addChild(n);
    this.notices.push(n);
  }

  /**
   * Sideways: the line speech (StoryScene's popups) keeps under so the two do not print over each
   * other: the notices' lower edge (0 without notices), back up at NOTICE_LANDSCAPE.CLEAR_RETURN.
   */
  get clearBelow(): number {
    return Math.round(this.clear);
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
    if (!this.sideways) {
      let y = Math.max(84, Math.round(this.hud.bottom + 6));
      for (const n of this.notices) y = n.place(y);
      this.clear = 0;
      return;
    }
    const band = sidewaysNoticeBand(this.w, this.hud.textBandBottom);
    let y = band.top;
    let lowest = 0;
    for (const n of this.notices) {
      n.fit(band.cx, band.maxWidth);
      y = n.place(y);
      lowest = Math.max(lowest, n.lowerEdge);
    }
    this.clear = lowest >= this.clear ? lowest : Math.max(lowest, this.clear - NOTICE_LANDSCAPE.CLEAR_RETURN * dt);
  }
}
