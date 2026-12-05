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
}

const NO_VIEW: ShowcaseView = { leftHanded: () => false, playerX: () => null, dialogueTop: () => null };

/**
 * A thing seen close up (the plunder of 7.9: its detail drawing at its own size, in a gilt frame,
 * its name under it), over the walk, which goes on: for STORY.SHOWCASE.SECONDS after a pickup, or
 * held through a line until `hide()` (the pile's horses and kings). It is drawn under the HUD and
 * the touch controls (the story scene's layers), which stay readable over it. Upright it hangs
 * under the HUD in the middle; sideways it stands at one side: the side away from Zampanò, or,
 * with him in the middle, away from the action button. Either way it keeps above the dialogue box.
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
    this.picture.texture = texture;
    this.caption.setText(caption);
    this.t = 0;
    this.hold = opts.hold ?? false;
    this.alpha = 0;
    this.visible = true;
    const x = this.view.playerX();
    const middle = x === null || Math.abs(x - this.w / 2) < STORY.SHOWCASE.MIDDLE;
    this.atLeft = middle ? !this.view.leftHanded() : x > this.w / 2;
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
    const pw = this.picture.texture.width;
    const ph = this.picture.texture.height;
    const boxW = Math.max(pw, this.caption.textWidth) + S.PAD * 2;
    const boxH = ph + S.PAD * 3 + this.caption.textHeight;
    const half = Math.ceil(boxW / 2);
    const sideways = isLandscape(this.w, this.h);
    const cx = !sideways ? Math.round(this.w / 2) : this.atLeft ? S.MARGIN + half : this.w - S.MARGIN - half;
    let top = sideways ? SIDEWAYS_TOP : S.TOP;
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
      return;
    }
    this.alpha = Math.min(1, this.t / S.FADE, (S.SECONDS - this.t) / S.FADE);
    this.place();
  }
}
