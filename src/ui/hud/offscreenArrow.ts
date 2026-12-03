import { Container, Graphics, type DestroyOptions } from 'pixi.js';
import { STORY } from '../../config';
import { PixelText } from '../../core/render/text/pixelText';
import { captionCentre, goalPointer, type PointerSlit } from '../../systems/story/goalPointer';

const SIZE = STORY.GOAL_POINTER.SIZE;

/**
 * The goal pointer of a walk (story/walk/walkStep.ts): an edge arrow toward a target the player
 * cannot see (off the view, or behind a visor band), and the goal's name. Where they go is
 * systems/story/goalPointer.ts. Screen space, in the story's UI layer just above the screen
 * overlay (the visor's bands), under the touch controls, the HUD, the dialogue and the cards;
 * cleared and redrawn by the walk's drawGoal every step, from the camera as it is then.
 */
export class OffscreenArrow extends Container {
  private readonly g = new Graphics();
  /**
   * The goal's name: over the target while it is in view, beside the arrow while it is not. Made
   * (with its style, once) the first time a walk names its target: the scripts build their walks
   * up front, some where there is no canvas (tests/campaign.test.ts).
   */
  private caption: PixelText | null = null;
  private captionText: string | null = null;

  constructor() {
    super();
    this.addChild(this.g);
  }

  clear(): void {
    this.g.clear();
    if (this.caption) this.caption.visible = false;
  }

  /** The name to show with the pointer (null: none). Redrawn only when it changes. */
  setCaption(text: string | null): void {
    if (text === this.captionText) return;
    this.captionText = text;
    if (!text) return;
    if (this.caption) this.caption.setText(text);
    else {
      this.caption = new PixelText(text, { color: '#fff36a', outline: '#120818', maxWidth: STORY.GOAL_POINTER.CAPTION_MAX_W, align: 'center' }).setOrigin(0.5);
      this.caption.visible = false;
      this.addChild(this.caption);
    }
  }

  /**
   * Points at the target at screen point `s` (world pixels): `cam` is the camera's centre, `w` x
   * `h` the view, `slit` the visor's slit while the visor is down (null otherwise), `near` true
   * when he is next to the target (its name is not needed over it then), `top` how tall the target
   * stands (px; 0 for a place on the ground), `hudBottom` the HUD's lowest line (px; read held
   * sideways only). A target he cannot see gets the arrow (steady) with its name beside it; a
   * target in view gets its name above it.
   */
  pointAt(s: { readonly x: number; readonly y: number }, cam: { readonly x: number; readonly y: number }, w: number, h: number, slit: PointerSlit | null, near: boolean, top = 0, hudBottom = 0): void {
    const p = goalPointer(s.x - (cam.x - w / 2), s.y - (cam.y - h / 2), w, h, slit, hudBottom);
    if (!p.seen) {
      const at = (a: number) => [p.x + Math.cos(a) * SIZE, p.y + Math.sin(a) * SIZE];
      this.g
        .poly([...at(p.angle), ...at(p.angle + 2.5), ...at(p.angle - 2.5)])
        .fill(0xfff36a)
        .stroke({ width: 1, color: 0x120818, alignment: 0 });
    } else if (near) return;
    const c = this.caption;
    if (!c || !this.captionText) return;
    const at = captionCentre(p, c.textWidth, c.textHeight, w, h, top, hudBottom);
    c.position.set(at.x, at.y);
    c.visible = true;
  }

  /**
   * The walk destroys the arrow with no options, as it destroyed the bare Graphics: so the
   * Graphics gets no options either and frees its own context, as before; the caption frees its
   * canvas texture.
   */
  override destroy(options?: DestroyOptions): void {
    this.g.destroy(options);
    this.caption?.destroy();
    super.destroy(options);
  }
}
