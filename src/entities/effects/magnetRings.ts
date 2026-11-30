import { Container, Graphics } from 'pixi.js';
import { BALL } from '../../config';
import { gridToScreen } from '../../core/math/projection';
import type { Ball } from '../critters';
import type { Zampano } from '../zampano';

/**
 * Pulsing rings converging on the magnet balls near Zampanò (the pull area), all in one
 * Graphics redrawn from GameScene.render. In the world's decal layer, after GameFx.below.
 */
export class MagnetRings extends Container {
  private readonly magnetG = new Graphics();

  constructor() {
    super();
    this.addChild(this.magnetG);
  }

  /** Pulsing rings converging on nearby balls: shows the magnet pull area. */
  draw(balls: readonly Ball[], player: Zampano, time: number): void {
    const g = this.magnetG;
    g.clear();
    for (const b of balls) {
      const d = Math.hypot(b.gx - player.gx, b.gy - player.gy);
      if (d > BALL.MAGNET_RADIUS * 1.8 || b.age > BALL.LIFETIME) continue;
      const c = gridToScreen(b.gx, b.gy);
      for (let k = 0; k < 2; k++) {
        const u = 1 - ((time * 0.8 + k * 0.5) % 1);
        const r = BALL.MAGNET_RADIUS * u;
        g.ellipse(Math.round(c.x), Math.round(c.y), r * 16 * Math.SQRT2, r * 8 * Math.SQRT2).stroke({
          width: 1,
          color: 0xdcf23a,
          alpha: 0.55 * (1 - u) + 0.1,
        });
      }
    }
  }
}
