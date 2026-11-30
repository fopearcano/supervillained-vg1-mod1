import { Container, Graphics } from 'pixi.js';
import { TITLE } from '../../../config';
import type { Menu } from '../../widgets/menu';

/**
 * A slow glint crossing one of the title's buttons now and then (masked to that button), over the
 * menu. It stays at (0, 0) and draws in the menu's coordinates.
 */
export class MenuShine extends Container {
  private readonly shine = new Graphics();
  private readonly shineMask = new Graphics();
  private shineButton = -1;
  private shineTime = 0;
  private nextShine = 1.2;
  private lastShine = -1;

  constructor() {
    super();
    this.addChild(this.shine, this.shineMask);
    this.shine.mask = this.shineMask;
  }

  /** Now and then a slow light band crosses one of the buttons (never the same one twice in a row). */
  update(dt: number, menu: Menu): void {
    const g = this.shine.clear();
    if (!menu.root.visible) return;
    const rnd = (r: readonly number[]) => r[0]! + Math.random() * (r[1]! - r[0]!);
    if (this.shineButton < 0) {
      this.nextShine -= dt;
      if (this.nextShine > 0) return;
      const n = menu.count;
      let pick = Math.floor(Math.random() * n);
      if (pick === this.lastShine && n > 1) pick = (pick + 1) % n;
      this.shineButton = this.lastShine = pick;
      this.shineTime = 0;
      const r = menu.rowRect(pick);
      this.shineMask.clear().rect(r.x + 1, r.y + 1, r.w - 2, r.h - 2).fill({ color: 0xffffff });
    }
    this.shineTime += dt;
    const p = this.shineTime / TITLE.SHINE_TIME;
    if (p >= 1) {
      this.shineButton = -1;
      this.nextShine = rnd(TITLE.SHINE_EVERY);
      return;
    }
    // Eased so it lingers a little in the middle; brightest there.
    const e = 0.5 - 0.5 * Math.cos(p * Math.PI);
    const r = menu.rowRect(this.shineButton);
    const bw = TITLE.SHINE_WIDTH;
    const sl = TITLE.SHINE_SLANT;
    const x = Math.round(r.x - bw - sl + (r.w + bw + 2 * sl) * e);
    const alpha = TITLE.SHINE_ALPHA * Math.sin(p * Math.PI);
    g.poly([x + sl, r.y, x + sl + bw, r.y, x + bw, r.y + r.h, x, r.y + r.h]).fill({ color: 0xffffff, alpha });
    // A thinner second streak just behind it.
    g.poly([x + sl - 5, r.y, x + sl - 3, r.y, x - 3, r.y + r.h, x - 5, r.y + r.h]).fill({ color: 0xffffff, alpha: alpha * 0.6 });
  }
}
