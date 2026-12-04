import { Container, Sprite } from 'pixi.js';
import { STORY } from '../config';
import { textures } from '../core/assets';
import { spriteName } from '../core/assets/manifest';
import { STEED_FRAMES, STEED_SADDLE, STEED_SCHEME_INDEX, type SteedScheme } from '../core/assets/placeholders/steedArt';

export type { SteedScheme };

/**
 * A war horse under a rider (7.3, the charge): a child of the rider's entity, drawn under his body,
 * which sits on its saddle. Seen from the side, it faces the way its rider last went on screen
 * (left or right) and canters as fast as he goes: one stride frame every STORY.RIDE.STRIDE tiles
 * (times its size: a man's bigger horse takes longer strides);
 * it stands once he has been still for STORY.RIDE.STAND s.
 */
export class Steed extends Container {
  private readonly body: Sprite;
  private readonly shade: Sprite;
  private readonly base: number;
  private stride = 0;
  private frame = 0;
  private right = true;
  /** How long it has been slower than STILL (s): it stands only after STAND, so a rider who
   * stops for a step to keep his place in a line does not break his horse's canter. */
  private stillT = 0;

  /** `factor`: how many times the drawn horse it is (a man's horse: STORY.RIDE.MAN_STEED). */
  constructor(
    readonly scheme: SteedScheme,
    readonly factor = 1,
  ) {
    super();
    this.base = STEED_SCHEME_INDEX[scheme] * STEED_FRAMES;
    this.shade = new Sprite(textures.get(spriteName('shadowBig')));
    this.shade.scale.set(STORY.RIDE.SHADOW_SCALE * factor, factor);
    this.shade.alpha = 0.9;
    this.body = new Sprite(textures.get(spriteName('steed', this.base)));
    this.body.roundPixels = true;
    this.body.scale.set(factor);
    this.addChild(this.shade, this.body);
  }

  /**
   * One step: it went `speed` tiles/s over the ground and `screenDx` px/s across the screen (its
   * sign turns the horse; standing still keeps the side it had).
   */
  step(dt: number, speed: number, screenDx: number): void {
    if (screenDx > STORY.RIDE.TURN) this.right = true;
    else if (screenDx < -STORY.RIDE.TURN) this.right = false;
    if (speed < STORY.RIDE.STILL) {
      this.stillT += dt;
      if (this.stillT >= STORY.RIDE.STAND) {
        this.frame = 0;
        this.stride = 0;
      }
    } else {
      this.stillT = 0;
      this.stride += (speed * dt) / (STORY.RIDE.STRIDE * this.factor);
      this.frame = 1 + (Math.floor(this.stride) % (STEED_FRAMES - 1));
    }
    this.body.texture = textures.get(spriteName('steed', this.base + this.frame));
    this.body.scale.x = this.right ? this.factor : -this.factor;
  }

  /** The side it faces on screen. */
  get facingRight(): boolean {
    return this.right;
  }

  /** Turns it to a side at once (a rider placed by a script). */
  faceSide(right: boolean): void {
    this.right = right;
    this.body.scale.x = right ? this.factor : -this.factor;
  }

  /** Where the rider's feet go, in px from the entity's feet (the stride's push lifts him a pixel). */
  get saddle(): { x: number; y: number } {
    const lift = this.frame === 1 || this.frame === 3 ? -this.factor : 0;
    return { x: STEED_SADDLE.x * this.factor * (this.right ? 1 : -1), y: STEED_SADDLE.y * this.factor + lift };
  }
}
