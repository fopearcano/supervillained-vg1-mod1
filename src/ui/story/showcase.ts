import { Container, Graphics, Sprite, type Texture } from 'pixi.js';
import { STORY } from '../../config';
import { isLandscape } from '../../core/app/display';
import { textures } from '../../core/assets';
import { spriteName, type SpriteKey } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { SIDEWAYS_TOP } from '../minigames/sideways';
import { C } from '../widgets/retro';

/** What the showcase must keep clear of, read from the story scene while it shows. */
export interface ShowcaseView {
  /** Whether the touch buttons are on the left (CONTROLS). */
  leftHanded(): boolean;
  /** Zampanò's x on screen (view px), or null with no one on stage. */
  playerX(): number | null;
  /** The dialogue box's top edge while a line shows, or null. */
  dialogueTop(): number | null;
  /** Upright: the HUD's lowest line (the objective, or the mode bar under it); it hangs below. */
  hudBottom(): number;
  /** Upright: below the notices showing (where the next would go), or 0 with none. */
  noticesBottom(): number;
}

const NO_VIEW: ShowcaseView = { leftHanded: () => false, playerX: () => null, dialogueTop: () => null, hudBottom: () => 0, noticesBottom: () => 0 };

/**
 * A thing seen close up (the plunder of 7.9: its detail drawing at its own size, in a gilt frame,
 * its name under it; a small drawing, a piece of the knight's kit, at a whole multiple of its size,
 * STORY.SHOWCASE.MIN_SIDE px on its long side at least), over the walk, which goes on: for STORY.SHOWCASE.SECONDS after a pickup, or
 * held through a line until `hide()` (the pile's horses and kings). It is drawn under the HUD and
 * the touch controls (the story scene's layers), which stay readable over it. Upright it hangs
 * under the HUD in the middle, and under the notices showing when it comes, as far as it stays
 * above Zampanò's head; sideways it stands at one side: the side away from Zampanò, or, with him
 * in the middle, away from the action button. Either way it keeps above the dialogue box. A
 * pickup's close-up asked for while another pickup's shows waits for it to end (the latest one
 * waiting); a held one, the script's, shows at once.
 */
export class Showcase extends Container {
  private readonly frame = new Graphics();
  private readonly picture = new Sprite();
  private readonly caption = new PixelText('', { color: C.yellow, shadow: '#000000', align: 'center' }).setOrigin(0.5, 0);
  private t = 0;
  private hold = false;
  /** Sideways: whether it stands at the left (chosen when it is shown). */
  private atLeft = true;
  private placed = { cx: NaN, top: NaN };
  /** Upright: the notices' lower edge when it was shown (it hangs below them). */
  private noticeFloor = 0;
  /** A pickup's close-up asked for while another showed: shown when that one ends. */
  private next: { texture: Texture; caption: string } | null = null;
  private w = 216;
  private h = 400;

  constructor(private readonly view: ShowcaseView = NO_VIEW) {
    super();
    this.picture.anchor.set(0.5, 0);
    this.picture.roundPixels = true;
    this.addChild(this.frame, this.picture, this.caption);
    this.visible = false;
  }

  /**
   * Shows `key` (a sprite) with its name; one at a time, the last one asked for. `hold`: it stays
   * until `hide()` (over a line about it), instead of the pickup's few seconds.
   */
  show(key: SpriteKey, caption: string, opts: { hold?: boolean } = {}): void {
    this.showTexture(textures.get(spriteName(key)), caption, opts);
  }

  /** The same for a drawing made outside the sprite manifest (the One-Dog Band's close-ups). */
  showTexture(texture: Texture, caption: string, opts: { hold?: boolean } = {}): void {
    if (opts.hold) this.next = null;
    else if (this.visible && !this.hold) {
      // A pickup's close-up is not cut short by the next one: that one waits (the latest only).
      this.next = { texture, caption };
      return;
    }
    this.picture.texture = texture;
    this.caption.setText(caption);
    this.t = 0;
    this.hold = opts.hold ?? false;
    this.alpha = 0;
    this.visible = true;
    const x = this.view.playerX();
    const middle = x === null || Math.abs(x - this.w / 2) < STORY.SHOWCASE.MIDDLE;
    this.atLeft = middle ? !this.view.leftHanded() : x > this.w / 2;
    this.noticeFloor = this.view.noticesBottom();
    this.placed = { cx: NaN, top: NaN };
    this.place();
  }

  /** Lets it go: a held one fades out now, a timed one as soon as it may. */
  hide(): void {
    if (!this.visible) return;
    const S = STORY.SHOWCASE;
    this.hold = false;
    this.t = Math.max(this.t, S.SECONDS - S.FADE);
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.caption.setStyle({ maxWidth: Math.min(w - 16, 150) });
    this.placed = { cx: NaN, top: NaN };
    if (this.visible) this.place();
  }

  private place(): void {
    const S = STORY.SHOWCASE;
    const tex = this.picture.texture;
    const k = Math.max(1, Math.floor(S.MIN_SIDE / Math.max(tex.width, tex.height, 1)));
    this.picture.scale.set(k);
    const pw = tex.width * k;
    const ph = tex.height * k;
    const boxW = Math.max(pw, this.caption.textWidth) + S.PAD * 2;
    const boxH = ph + S.PAD * 3 + this.caption.textHeight;
    const half = Math.ceil(boxW / 2);
    const sideways = isLandscape(this.w, this.h);
    const cx = !sideways ? Math.round(this.w / 2) : this.atLeft ? S.MARGIN + half : this.w - S.MARGIN - half;
    // Upright under the HUD's lowest line (an errand's objective and its bar reach further down
    // than TOP) and the notices it came under, as far as it stays above Zampanò's head; a tall
    // one there stays at TOP, the HUD reading over it.
    const headroom = Math.round(this.h / 2) - S.HEAD - boxH;
    const below = Math.max(Math.round(this.view.hudBottom()), this.noticeFloor) + S.PAD;
    let top = sideways ? SIDEWAYS_TOP : Math.max(S.TOP, Math.min(below, headroom));
    // Clear of the dialogue box while a line shows (it is drawn over the showcase).
    const under = this.view.dialogueTop();
    if (under !== null) top = Math.max(S.PAD, Math.min(top, under - S.PAD - boxH));
    if (cx === this.placed.cx && top === this.placed.top) return;
    this.placed = { cx, top };
    const left = cx - half;
    this.frame.clear();
    this.frame.rect(left, top, boxW, boxH).fill({ color: 0x120818, alpha: 0.85 });
    this.frame.rect(left, top, boxW, boxH).stroke({ color: 0xe8c040, width: 1, alignment: 1 });
    this.picture.position.set(cx, top + S.PAD);
    this.caption.position.set(cx, top + S.PAD * 2 + ph);
  }

  update(dt: number): void {
    if (!this.visible) return;
    const S = STORY.SHOWCASE;
    this.t += dt;
    if (this.hold) this.t = Math.min(this.t, S.FADE);
    if (this.t >= S.SECONDS) {
      this.visible = false;
      const next = this.next;
      this.next = null;
      if (next) this.showTexture(next.texture, next.caption);
      return;
    }
    this.alpha = Math.min(1, this.t / S.FADE, (S.SECONDS - this.t) / S.FADE);
    this.place();
  }
}
