import { Container, Graphics } from 'pixi.js';

interface Ring {
  x: number;
  y: number;
  radius: number;
  t: number;
  dur: number;
  color: number;
}

/**
 * The Green Zone's ground rings (pee, marking, pollution surge): iso ellipses expanding to the
 * cleaned radius, all drawn into one Graphics, redrawn every step. First child of GameFx.below.
 */
export class RingLayer extends Container {
  private readonly rings: Ring[] = [];
  private readonly ringG = new Graphics();

  constructor() {
    super();
    this.addChild(this.ringG);
  }

  /** Starts a ring at screen (x, y); `t` below 0 delays it. */
  add(ring: Ring): void {
    this.rings.push(ring);
  }

  update(dt: number): void {
    // Rings: iso ellipses expanding to the cleaned radius (grid circle → screen ellipse).
    const g = this.ringG;
    g.clear();
    for (let k = this.rings.length - 1; k >= 0; k--) {
      const r = this.rings[k]!;
      r.t += dt;
      if (r.t >= r.dur) {
        this.rings.splice(k, 1);
        continue;
      }
      if (r.t < 0) continue;
      const u = r.t / r.dur;
      const e = 1 - (1 - u) * (1 - u);
      const rx = r.radius * 16 * Math.SQRT2 * e;
      const ry = r.radius * 8 * Math.SQRT2 * e;
      g.ellipse(Math.round(r.x), Math.round(r.y), Math.max(1, rx), Math.max(1, ry)).stroke({ width: 1, color: r.color, alpha: 1 - u });
    }
  }
}
