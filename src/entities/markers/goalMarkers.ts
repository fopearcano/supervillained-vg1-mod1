import { Container, Graphics } from 'pixi.js';
import type { Point } from '../actor';
import { gridToScreen, type Vec2 } from '../../core/math/projection';

/**
 * The rings on the ground in a walk (story/walk/walkStep.ts): the mirage's lake, the spots and the goal.
 * One Graphics, second in the walk's ground decorations, cleared and redrawn by the walk's
 * drawGoal every step.
 */
export class GoalMarkers extends Container {
  private readonly g = new Graphics();

  constructor() {
    super();
    this.addChild(this.g);
  }

  clear(): void {
    this.g.clear();
  }

  /** The lake that is always one hill away (thirst walks). */
  drawMirage(mirage: Point, time: number): void {
    const r = this.g;
    const m = gridToScreen(mirage.x, mirage.y);
    r.ellipse(m.x, m.y, 40, 16).fill({ color: 0x5ac8ff, alpha: 0.35 + 0.1 * Math.sin(time * 3) });
    r.ellipse(m.x - 6, m.y - 3, 18, 5).fill({ color: 0xd8f4ff, alpha: 0.4 });
  }

  /** A spot (a person to hear, a horse to feed, an empty berth, a thing to pick up). */
  drawSpot(e: { readonly gx: number; readonly gy: number }, time: number): void {
    const r = this.g;
    const s = gridToScreen(e.gx, e.gy);
    const pulse = 7 + Math.sin(time * 5 + e.gx) * 1.5;
    r.ellipse(s.x, s.y, pulse * 1.6, pulse * 0.8).stroke({ width: 1, color: 0xfff36a, alpha: 0.85 });
    r.ellipse(s.x, s.y, pulse * 0.9, pulse * 0.45).fill({ color: 0xfff36a, alpha: 0.18 });
  }

  /** The goal's ring, at its screen point `s`. */
  drawGoalRing(s: Vec2, time: number): void {
    const r = this.g;
    const pulse = 10 + Math.sin(time * 5) * 2;
    r.ellipse(s.x, s.y, pulse * 1.6, pulse * 0.8).stroke({ width: 1, color: 0xfff36a, alpha: 0.9 });
  }
}
