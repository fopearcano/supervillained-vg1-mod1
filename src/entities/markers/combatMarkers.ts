import { Container, Graphics, type DestroyOptions } from 'pixi.js';
import { COMBAT, STORY } from '../../config';
import { dirToGridVector, gridToScreen, type Dir8, type Vec2 } from '../../core/math/projection';
import type { Foe } from '../../systems/combat';
import type { Lane } from '../../systems/combat/cutOff';

/**
 * Under each fighting foe in a story fight (story/walk/combat.ts): the swing's ring filling (red),
 * stagger stars (yellow), a cut-off's lane (red, filling toward its end), a dirty trick's spot and
 * the piles left (orange). One Graphics, in the world's decal layer.
 */
export class FoeRings extends Container {
  private readonly g = new Graphics();

  constructor() {
    super();
    this.addChild(this.g);
  }

  clear(): void {
    this.g.clear();
  }

  /** A swing coming: the ring fills (`k` from 0 to 1) under the foe at screen point `s`. */
  drawWindup(s: Vec2, k: number): void {
    const r = this.g;
    r.ellipse(s.x, s.y, 13, 6.5).stroke({ width: 1, color: 0xff3b3b, alpha: 0.9 });
    r.ellipse(s.x, s.y, 13 * k, 6.5 * k).fill({ color: 0xff3b3b, alpha: 0.45 });
  }

  /** Staggered. */
  drawStun(s: Vec2): void {
    const r = this.g;
    r.ellipse(s.x, s.y, 11, 5.5).stroke({ width: 1, color: 0xffe23a, alpha: 0.7 });
  }

  /**
   * A cut-off coming (systems/combat/cutOff.ts): the lane on the ground, CUT_OFF.CONTACT tiles
   * each side of the line, outlined; its fill runs from his feet toward the end as `k` goes from
   * 0 to 1 (the run-up), and chevrons point the way. `running`: the dash itself, brighter.
   */
  drawLane(lane: Lane, k: number, running: boolean): void {
    const r = this.g;
    const dx = lane.to.x - lane.from.x;
    const dy = lane.to.y - lane.from.y;
    const len = Math.hypot(dx, dy);
    if (len < 1e-3) return;
    const ux = dx / len;
    const uy = dy / len;
    const w = COMBAT.CUT_OFF.CONTACT;
    const nx = -uy * w;
    const ny = ux * w;
    const at = (t: number, side: number) => gridToScreen(lane.from.x + ux * t + nx * side, lane.from.y + uy * t + ny * side);
    const strip = (t0: number, t1: number): number[] => {
      const a = at(t0, 1);
      const b = at(t1, 1);
      const c = at(t1, -1);
      const d = at(t0, -1);
      return [a.x, a.y, b.x, b.y, c.x, c.y, d.x, d.y];
    };
    const fill = Math.max(0, Math.min(1, k)) * len;
    if (fill > 0) r.poly(strip(0, fill)).fill({ color: 0xff3b3b, alpha: running ? 0.5 : 0.3 });
    r.poly(strip(0, len)).stroke({ width: 1, color: 0xff3b3b, alpha: running ? 1 : 0.85 });
    // Chevrons along the way, one a tile, pointing where he will run.
    for (let t = 1; t < len - 0.3; t += 1) {
      const l = at(t - 0.35, 0.55);
      const m = at(t, 0);
      const rr = at(t - 0.35, -0.55);
      r.moveTo(l.x, l.y).lineTo(m.x, m.y).lineTo(rr.x, rr.y).stroke({ width: 1, color: 0xffd0d0, alpha: t <= fill ? 0.95 : 0.5 });
    }
  }

  /**
   * A dirty trick coming (systems/combat/dirtyTrick.ts): an orange ring at the spot (screen point
   * `s`) where he will squat, filling (`k` from 0 to 1) while he squats.
   */
  drawTrick(s: Vec2, k: number): void {
    const r = this.g;
    r.ellipse(s.x, s.y, 13, 6.5).stroke({ width: 1, color: 0xff9a1f, alpha: 0.9 });
    if (k > 0) r.ellipse(s.x, s.y, 13 * k, 6.5 * k).fill({ color: 0xff9a1f, alpha: 0.45 });
  }

  /**
   * Bagnaskiz's toll (screen point `s`: the store): a violet ring exactly where taking it counts
   * (STORY.PICKUP_RADIUS), with a darker outline under it for pale ground, filling as he takes it
   * (`k` 0..1); on his way (`feet`), a dotted tether from his feet to it.
   */
  drawToll(s: Vec2, feet: Vec2 | null, k: number): void {
    const r = this.g;
    const c = STORY.PICKUP_RADIUS * Math.SQRT2;
    r.ellipse(s.x, s.y, c * 16 + 1, c * 8 + 1).stroke({ width: 1, color: 0x5a3aa8, alpha: 0.7 });
    r.ellipse(s.x, s.y, c * 16, c * 8).stroke({ width: 1, color: 0xa77bff, alpha: 0.9 });
    if (k > 0) r.ellipse(s.x, s.y, c * 16 * k, c * 8 * k).fill({ color: 0xa77bff, alpha: 0.45 });
    if (!feet) return;
    const dx = s.x - feet.x;
    const dy = s.y - feet.y;
    const n = Math.floor(Math.hypot(dx, dy) / 3);
    for (let i = 1; i < n; i++) r.rect(Math.round(feet.x + (dx * i) / n), Math.round(feet.y + (dy * i) / n), 1, 1).fill({ color: 0xa77bff, alpha: 0.9 });
  }

  /** A pile he left (screen point `s`): a faint orange ring exactly where stepping in counts (TRICK.CONTACT). */
  drawPile(s: Vec2): void {
    const c = COMBAT.TRICK.CONTACT * Math.SQRT2;
    this.g.ellipse(s.x, s.y, c * 16, c * 8).stroke({ width: 1, color: 0xff9a1f, alpha: 0.6 });
  }

  /** Destroyed with no options, as the bare Graphics was: it frees its own context, as before. */
  override destroy(options?: DestroyOptions): void {
    this.g.destroy(options);
    super.destroy(options);
  }
}

/**
 * Over the fight (story/walk/combat.ts): the sword's arc, the bark's ring, the raised shield and the
 * foes' HP pips. One Graphics, in the world's fx layer.
 */
export class FightMarks extends Container {
  private readonly g = new Graphics();

  constructor() {
    super();
    this.addChild(this.g);
  }

  clear(): void {
    this.g.clear();
  }

  /** A crescent sweeping across the front (`ps`: his screen point), fading with `swing`. */
  drawSwordArc(ps: Vec2, swingAngle: number, swing: number): void {
    const g = this.g;
    const a0 = swingAngle - 1.1;
    const sweep = 2.2 * Math.min(1, (1 - swing) * 2.2 + 0.25);
    const cx = ps.x;
    const cy = ps.y - 10;
    const pts: number[] = [];
    const n = 10;
    for (let k = 0; k <= n; k++) {
      const a = a0 + (sweep * k) / n;
      const r = 14 + 11 * Math.sin((Math.PI * k) / n);
      pts.push(cx + Math.cos(a) * r, cy + Math.sin(a) * r * 0.75);
    }
    for (let k = n; k >= 0; k--) {
      const a = a0 + (sweep * k) / n;
      pts.push(cx + Math.cos(a) * 13, cy + Math.sin(a) * 13 * 0.75);
    }
    g.poly(pts).fill({ color: 0xffffff, alpha: 0.75 * swing });
    g.poly(pts).stroke({ width: 1, color: 0x9ad8ff, alpha: swing });
  }

  /** The bark's ring around his screen point `ps`, widening as `barkRing` falls to 0. */
  drawBarkRing(ps: Vec2, barkRing: number): void {
    const g = this.g;
    const r = (1 - barkRing) * COMBAT.BARK.RADIUS * 22;
    g.ellipse(ps.x, ps.y, r, r * 0.5).stroke({ width: 2, color: 0x3ff0ff, alpha: barkRing });
  }

  /** The raised shield: a kite in front of him, `drop` px lower (the curved world). */
  drawShield(p: { readonly gx: number; readonly gy: number; readonly facing: Dir8 }, drop = 0): void {
    const g = this.g;
    const f = dirToGridVector(p.facing);
    const s = gridToScreen(p.gx + f.x * 0.42, p.gy + f.y * 0.42);
    const x = s.x;
    const y = s.y - 14 + drop;
    g.poly([x - 6, y - 8, x + 6, y - 8, x + 6, y + 1, x, y + 8, x - 6, y + 1]).fill({ color: 0x3050c0, alpha: 0.85 }).stroke({ width: 1, color: 0xffc23a });
    g.rect(x - 0.5, y - 7, 1.5, 12).fill({ color: 0xffffff });
    g.rect(x - 4, y - 4, 8, 1.5).fill({ color: 0xffffff });
  }

  /** HP pips over the head of the foe at screen point `s`; `top`: his head's height over his feet (px). */
  drawPips(s: Vec2, f: Foe, top = 32): void {
    const g = this.g;
    for (let k = 0; k < Math.ceil(f.maxHp); k++) {
      const left = f.hp - k;
      const color = left >= 1 ? 0xff4a4a : left > 0 ? 0xff9a6a : 0x3a2a2a;
      g.rect(Math.round(s.x - Math.ceil(f.maxHp) * 2.5 + k * 5), Math.round(s.y - Math.max(40, top + 8)), 4, 2).fill({ color });
    }
  }

  /** Destroyed with no options, as the bare Graphics was: it frees its own context, as before. */
  override destroy(options?: DestroyOptions): void {
    this.g.destroy(options);
    super.destroy(options);
  }
}

/**
 * The fight's marks, shown in two layers: the foes' rings on the ground (decal layer) and the
 * blows, the shield and the pips over everything (fx layer). A plain controller holding the two
 * Containers; story/walk/combat.ts draws into them every step.
 */
export class CombatMarkers {
  readonly marks = new FightMarks();
  readonly rings = new FoeRings();

  /** The rings at the end of the decal layer, the marks at the end of the fx layer. */
  attach(decalLayer: Container, fxLayer: Container): void {
    decalLayer.addChild(this.rings);
    fxLayer.addChild(this.marks);
  }

  destroy(): void {
    this.marks.destroy();
    this.rings.destroy();
  }
}
