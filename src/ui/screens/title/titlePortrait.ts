import { Container, Sprite, Texture } from 'pixi.js';
import { TITLE } from '../../../config';
import { titleFrames, TitlePlayer, type TitleFrames } from '../../../core/assets/titleAnim';

/**
 * Zampanò's animated portrait over the title's buttons: the GIF's frames for one width, played as
 * soon as they are decoded. It stays at (0, 0); TitleScene places and shows the portrait.
 */
export class TitlePortrait extends Container {
  /** Zampanò's animated portrait over the buttons. */
  private readonly dog = new Sprite();
  /** The animated portrait's frames (filled while the GIF decodes) and its player. */
  private frames: TitleFrames | null = null;
  private player: TitlePlayer | null = null;
  /** Width the frames were asked for (frames are made for one width). */
  private animWidth = 0;
  /** The layout has room for the real frame size (not just the reserved space). */
  private dogSized = false;

  constructor() {
    super();
    this.dog.anchor.set(0.5, 0);
    this.addChild(this.dog);
  }

  /** Sets the portrait for this width; returns the height it takes. */
  layoutDog(width: number): number {
    if (this.animWidth !== width || !this.player) {
      this.animWidth = width;
      // The frames play as soon as they are decoded (titleAnim.ts).
      this.frames = titleFrames(width);
      this.player = new TitlePlayer(this.frames);
    }
    const f = this.frames!;
    this.dogSized = f.frames.length > 0;
    if (!this.dogSized) {
      // Not decoded yet: keep its place.
      this.dog.texture = Texture.EMPTY;
      return Math.round(width * TITLE.DOG_ASPECT);
    }
    this.dog.texture = f.frames[0]!;
    return f.height;
  }

  /** The portrait's top centre. */
  placeDog(x: number, y: number): void {
    this.dog.position.set(x, y);
  }

  /** Its entrance: hidden for the title's first moments. */
  showDog(on: boolean): void {
    this.dog.visible = on;
  }

  /** The frames have been asked for (layoutDog): they play. */
  get playing(): boolean {
    return this.player !== null;
  }

  /** The first frame has arrived while the layout still reserves the space: lay out again. */
  get firstFrameArrived(): boolean {
    return !this.dogSized && this.frames!.frames.length > 0;
  }

  /** The frame due now. */
  play(dt: number): void {
    const tex = this.player!.update(dt);
    if (tex) this.dog.texture = tex;
  }
}
