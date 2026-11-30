import { Container, Graphics } from 'pixi.js';
import type { Actor } from '../actor';
import { gridToScreen } from '../../core/math/projection';

/**
 * The watchers' sight cones in a walk (story/walk/walkStep.ts): one Graphics, first in the walk's ground
 * decorations, cleared and redrawn by the walk's detection every step.
 */
export class SightCones extends Container {
  private readonly g = new Graphics();

  constructor() {
    super();
    this.addChild(this.g);
  }

  clear(): void {
    this.g.clear();
  }

  drawCone(a: Actor): void {
    const s = a.sight!;
    const g = this.g;
    const base = Math.atan2(a.facing.y, a.facing.x);
    const pts: number[] = [];
    const c0 = gridToScreen(a.gx, a.gy);
    pts.push(c0.x, c0.y);
    for (let k = 0; k <= 10; k++) {
      const ang = base - s.halfAngle + (2 * s.halfAngle * k) / 10;
      const q = gridToScreen(a.gx + Math.cos(ang) * s.range, a.gy + Math.sin(ang) * s.range);
      pts.push(q.x, q.y);
    }
    const color = a.alert > 0.05 ? 0xff3030 : 0xfff060;
    g.poly(pts).fill({ color, alpha: 0.12 + a.alert * 0.25 });
  }
}
