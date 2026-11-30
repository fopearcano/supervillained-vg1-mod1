import { Container, Graphics } from 'pixi.js';
import { C } from '../widgets/retro';
import { hex } from '../../core/util/color';
import type { HudState } from './greenZoneHud';

/** The radar's radius (px). */
export const RADAR_R = 17;
/** Screen px covered by the radar radius. */
const RADAR_RANGE = 230;

/**
 * The Green Zone HUD's radar (bottom-left): Zampanò in the centre, the dots around him, the exit
 * (on the rim when out of range) and a sweep line. One Graphics, cleared and redrawn on every HUD
 * update, in the HUD's coordinates (the radar stays at 0, 0).
 */
export class Radar extends Container {
  private readonly g = new Graphics();
  private center = { x: 0, y: 0 };

  constructor() {
    super();
    this.addChild(this.g);
  }

  /** Where the radar's centre is (the HUD's layout). */
  setCenter(x: number, y: number): void {
    this.center = { x, y };
  }

  /** Clears and redraws it; `clock` is the HUD's clock (s). */
  draw(s: HudState, clock: number): void {
    const g = this.g;
    const { x: cx, y: cy } = this.center;
    g.clear();
    g.circle(cx, cy, RADAR_R).fill({ color: 0x2bd12b, alpha: 0.45 });
    g.circle(cx, cy, RADAR_R).stroke({ width: 1, color: hex(C.yellow), alpha: 0.95 });
    g.circle(cx, cy, RADAR_R * 0.5).stroke({ width: 1, color: 0x9dff7a, alpha: 0.35 });
    // Sweep line
    const a = clock * 2.4;
    g.moveTo(cx, cy)
      .lineTo(cx + Math.cos(a) * (RADAR_R - 1), cy + Math.sin(a) * (RADAR_R - 1))
      .stroke({ width: 1, color: 0xd8ffb0, alpha: 0.5 });
    const k = RADAR_R / RADAR_RANGE;
    for (const d of s.radar) {
      if (d.blink && Math.floor(clock * 6) % 2 === 0) continue;
      let x = d.dx * k;
      let y = d.dy * k;
      const len = Math.hypot(x, y);
      if (len > RADAR_R - 2) continue;
      x = Math.round(cx + x);
      y = Math.round(cy + y);
      const sz = d.size ?? 2;
      g.rect(x - (sz >> 1), y - (sz >> 1), sz, sz).fill(d.color);
    }
    // Exit: on the rim if out of range.
    let ex = s.exit.dx * k;
    let ey = s.exit.dy * k;
    const el = Math.hypot(ex, ey);
    if (el > RADAR_R - 2) {
      ex = (ex / el) * (RADAR_R - 2);
      ey = (ey / el) * (RADAR_R - 2);
    }
    if (Math.floor(clock * 3) % 3 !== 0) g.rect(Math.round(cx + ex) - 1, Math.round(cy + ey) - 1, 3, 3).fill(0xffffff);
    // Zampanò in the center
    g.rect(cx - 1, cy - 1, 2, 2).fill(0xffffff);
  }
}
