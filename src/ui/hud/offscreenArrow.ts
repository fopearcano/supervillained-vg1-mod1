import { Container, Graphics, type DestroyOptions } from 'pixi.js';

/**
 * The edge arrow of a walk (story/walk/walkStep.ts): points to a target that is off-screen. Screen space,
 * appended to the story's UI layer when the walk starts; cleared and redrawn by the walk's
 * drawGoal every step, from the camera as it is then.
 */
export class OffscreenArrow extends Container {
  private readonly g = new Graphics();

  constructor() {
    super();
    this.addChild(this.g);
  }

  clear(): void {
    this.g.clear();
  }

  /**
   * The arrow toward the target at screen point `s` (world pixels), if it is off the view: `cam`
   * is the camera's centre, `w` x `h` the view, `time` the scene's clock (the arrow blinks).
   */
  pointAt(s: { readonly x: number; readonly y: number }, cam: { readonly x: number; readonly y: number }, w: number, h: number, time: number): void {
    const vx = s.x - (cam.x - w / 2);
    const vy = s.y - (cam.y - h / 2);
    if (vx < 0 || vy < 70 || vx > w || vy > h - 20) {
      const cx = w / 2;
      const cy = h / 2;
      const ang = Math.atan2(vy - cy, vx - cx);
      const ax = Math.max(14, Math.min(w - 14, cx + Math.cos(ang) * w));
      const ay = Math.max(80, Math.min(h - 70, cy + Math.sin(ang) * h));
      const tip = { x: ax + Math.cos(ang) * 6, y: ay + Math.sin(ang) * 6 };
      const l = { x: ax + Math.cos(ang + 2.5) * 6, y: ay + Math.sin(ang + 2.5) * 6 };
      const rr = { x: ax + Math.cos(ang - 2.5) * 6, y: ay + Math.sin(ang - 2.5) * 6 };
      if (Math.floor(time * 3) % 3 !== 0) this.g.poly([tip.x, tip.y, l.x, l.y, rr.x, rr.y]).fill(0xfff36a);
    }
  }

  /**
   * The walk destroys the arrow with no options, as it destroyed the bare Graphics: so the
   * Graphics gets no options either and frees its own context, as before.
   */
  override destroy(options?: DestroyOptions): void {
    this.g.destroy(options);
    super.destroy(options);
  }
}
