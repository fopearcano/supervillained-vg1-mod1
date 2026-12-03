import { Container, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import { spriteName } from '../../core/assets/manifest';
import { gridToScreen } from '../../core/math/projection';
import { FLAT_GROUND, type CurvedGround } from '../../core/math/curve';
import type { Zampano } from '../zampano';

/**
 * The digestion warning: a thought bubble above Zampanò's head, blinking while the warning is
 * low, steady above 1, hidden when there is none. In GameFx.above.
 */
export class DigestionBubble extends Container {
  private readonly bubble: Sprite;
  /** The curved world (World.curve): the bubble follows his feet's drop. */
  ground: CurvedGround = FLAT_GROUND;

  constructor() {
    super();
    this.bubble = new Sprite(textures.get(spriteName('thought')));
    this.bubble.visible = false;
    this.bubble.scale.set(2);
    this.addChild(this.bubble);
  }

  /** `w` is the digestion warning (below 0: none); `time` the effects' clock. */
  update(w: number, player: Zampano, time: number): void {
    // Digestion warning bubble above Zampanò's head.
    if (w >= 0) {
      const f = gridToScreen(player.gx, player.gy);
      const s = { x: f.x, y: f.y + this.ground.dropAt(f.x, f.y) };
      this.bubble.visible = w > 1 || Math.floor(time * 8) % 2 === 0;
      this.bubble.position.set(Math.round(s.x + 6), Math.round(s.y - 34 - Math.abs(Math.sin(time * 6)) * 2));
    } else {
      this.bubble.visible = false;
    }
  }
}
