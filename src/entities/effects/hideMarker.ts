import { Container, Graphics } from 'pixi.js';
import { C, DIGESTION } from '../../config';
import { gridToScreen } from '../../core/math/projection';
import { FLAT_GROUND, type CurvedGround } from '../../core/math/curve';

interface Pulse {
  x: number;
  y: number;
  t: number;
}

/**
 * Where to hide the coming poop (GameFx.hideSpot, the nearest bush or tall grass): a ring pulsing
 * on it every DIGESTION.HIDE_PULSE s while the digestion warning lasts, growing to
 * DIGESTION.HIDE_RADIUS tiles. In GameFx.above (the world's fx layer), over the props and the
 * characters, so the bush itself or Zampanò does not hide it; in the palette's hot pink, which the
 * park's greens do not have, with a black shadow a pixel below so it also reads on the pale paths.
 */
export class HideMarker extends Container {
  private readonly g = new Graphics();
  private readonly pulses: Pulse[] = [];
  private timer = 0;
  /** The curved world (World.curve): each ring is drawn lower by its spot's drop. */
  ground: CurvedGround = FLAT_GROUND;

  constructor() {
    super();
    this.addChild(this.g);
  }

  /**
   * Steps the rings: a new one on `spot` (grid) every HIDE_PULSE s while `on`; the ones started
   * finish growing after it.
   */
  update(dt: number, spot: { readonly x: number; readonly y: number } | null, on: boolean): void {
    if (spot && on) {
      this.timer -= dt;
      if (this.timer <= 0) {
        this.timer = DIGESTION.HIDE_PULSE;
        const s = gridToScreen(spot.x, spot.y);
        this.pulses.push({ x: Math.round(s.x), y: Math.round(s.y), t: 0 });
      }
    } else this.timer = 0;
    const g = this.g;
    g.clear();
    const w = DIGESTION.HIDE_RING_WIDTH;
    for (let k = this.pulses.length - 1; k >= 0; k--) {
      const p = this.pulses[k]!;
      p.t += dt;
      if (p.t >= DIGESTION.HIDE_RING_TIME) {
        this.pulses.splice(k, 1);
        continue;
      }
      // An iso ellipse growing fast, then slowly (a grid circle seen on the screen).
      const u = p.t / DIGESTION.HIDE_RING_TIME;
      const e = 1 - (1 - u) * (1 - u);
      const rx = Math.max(1, DIGESTION.HIDE_RADIUS * 16 * Math.SQRT2 * e);
      const ry = Math.max(1, DIGESTION.HIDE_RADIUS * 8 * Math.SQRT2 * e);
      const alpha = 1 - u * u * u;
      const y = p.y + Math.round(this.ground.dropAt(p.x, p.y));
      g.ellipse(p.x, y + 1, rx, ry).stroke({ width: w, color: C.black, alpha: alpha * alpha * 0.5 });
      g.ellipse(p.x, y, rx, ry).stroke({ width: w, color: C.hotPink, alpha });
    }
  }
}
