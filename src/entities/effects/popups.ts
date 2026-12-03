import { Container, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import type { Rect } from '../../core/math/depth';
import { FLAT_GROUND, type CurvedGround } from '../../core/math/curve';
import { keptPlace } from '../../core/math/keptPlace';
import { spriteName, type SpriteKey } from '../../core/assets/manifest';
import { PixelText, type PixelTextStyle } from '../../core/render/text/pixelText';

interface Popup {
  obj: Container;
  x: number;
  y: number;
  vy: number;
  life: number;
  maxLife: number;
  scale: number;
  pop: boolean;
  /** Kept inside `Popups.keepIn` (speech that must stay readable at the edge of the view). */
  keep: boolean;
  /** Where a kept one would be this step before `keepClear` places it (with its drop). */
  sx: number;
  sy: number;
  /** Its box for `keepClear`: the text's own lines, or the icon as drawn. */
  size: () => { w: number; h: number };
  /** An icon with a tag replaces the live one with the same tag (a run of pickups shows one). */
  tag?: string;
  /**
   * The ground y it stands over (the feet of who speaks, the tile of what happened): the curved
   * world moves it by the drop there, as it moves the speaker, however high it floats.
   */
  gy: number;
  release: () => void;
}

/**
 * World-space popups: big pixel icons (rainbow, poop, bone) and floating score text.
 * Icons "pop" in (overshoot), float up, then blink out.
 */
export class Popups extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  /**
   * The visible area, in the same coordinates as the popups (set every step by the owner).
   * Popups made with `keep` are pushed inside it: a speaker standing at the edge of the view is
   * still read in full.
   */
  keepIn: Rect | null = null;
  /**
   * Held sideways (set by the owner with `keepIn`, same coordinates): the kept popups also keep
   * out of these rects (the thumbs' corners) and off each other (core/math/keptPlace.ts). Null
   * (upright, and the story): only `keepIn`.
   */
  keepClear: readonly Rect[] | null = null;
  /**
   * Held sideways (with `keepClear`): other popups whose kept ones these keep clear of too, where
   * that one placed them this step. It must update first (GreenZoneFx: the band's voices, then
   * the popups, so POLLUTION SURGE! never prints over HE'S COMING!).
   */
  keepClearOf: Popups | null = null;
  /** The curved world (World.curve): each popup is shown lower by its drop (then kept in view). */
  ground: CurvedGround = FLAT_GROUND;
  private readonly live: Popup[] = [];
  /** The kept popups' boxes as placed this step (held sideways; empty otherwise). */
  private readonly placed: Rect[] = [];
  private readonly textPool = new Map<string, PixelText[]>();

  /** `groundY`: the ground y it stands over (see `Popup.gy`); `y` when it is drawn on the ground. */
  icon(key: SpriteKey, x: number, y: number, scale = 2, life = 1.1, vy = -14, tag?: string, groundY = y, keep = false): void {
    if (tag !== undefined) {
      const k = this.live.findIndex((p) => p.tag === tag);
      if (k >= 0) {
        this.live[k]!.release();
        this.live.splice(k, 1);
      }
    }
    const s = new Sprite(textures.get(spriteName(key)));
    s.anchor.set(0.5, 1);
    this.root.addChild(s);
    const size = () => ({ w: s.width, h: s.height });
    this.live.push({ obj: s, x, y, vy, life, maxLife: life, scale, pop: true, keep, sx: x, sy: y, size, tag, gy: groundY, release: () => s.destroy() });
  }

  text(str: string, x: number, y: number, style: Partial<PixelTextStyle>, life = 0.9, vy = -22, keep = false, groundY = y): void {
    const key = `${str}|${style.color}|${style.scale ?? 1}|${style.outline}|${style.glowAlpha ?? ''}`;
    const pool = this.textPool.get(key) ?? [];
    const t =
      pool.pop() ?? new PixelText(str, { outline: '#000000', ...style }).setOrigin(0.5, 1);
    t.visible = true;
    t.alpha = 1;
    this.root.addChild(t);
    this.live.push({
      obj: t,
      x,
      y,
      vy,
      life,
      maxLife: life,
      scale: 1,
      pop: false,
      keep,
      sx: x,
      sy: y,
      size: () => ({ w: t.textWidth, h: t.textHeight }),
      gy: groundY,
      release: () => {
        this.root.removeChild(t);
        const p = this.textPool.get(key) ?? [];
        if (p.length < 4) {
          p.push(t);
          this.textPool.set(key, p);
        } else t.destroy();
      },
    });
  }

  /**
   * Frees every popup, the pooled texts too: those are out of the display tree, so destroying
   * the scene does not reach them, and each holds a canvas texture on the GPU.
   */
  override destroy(): void {
    for (const pool of this.textPool.values()) for (const t of pool) t.destroy();
    this.textPool.clear();
    this.live.length = 0;
    super.destroy({ children: true });
  }

  update(dt: number): void {
    const clear = this.keepIn ? this.keepClear : null;
    this.placed.length = 0;
    for (let k = this.live.length - 1; k >= 0; k--) {
      const p = this.live[k]!;
      p.life -= dt;
      if (p.life <= 0) {
        p.release();
        this.live.splice(k, 1);
        continue;
      }
      const age = p.maxLife - p.life;
      p.y += p.vy * dt;
      p.vy *= Math.exp(-2.2 * dt);
      let px = p.x;
      let py = p.y + this.ground.dropAt(p.x, p.gy);
      const r = this.keepIn;
      if (p.keep && r && clear) {
        // Placed after this loop, oldest first (placeKept).
        p.sx = px;
        p.sy = py;
      } else if (p.keep && r) {
        // Origin is bottom-centre: keep the whole box between the sides and below the top.
        const half = p.obj.width / 2;
        px = half * 2 >= r.w ? r.x + r.w / 2 : Math.min(Math.max(px, r.x + half), r.x + r.w - half);
        py = Math.max(py, r.y + p.obj.height);
      }
      p.obj.position.set(Math.round(px), Math.round(py));
      if (p.pop) {
        // Pop-in with overshoot, settling on an integer scale.
        const t = Math.min(1, age / 0.18);
        const s = t < 1 ? p.scale * (0.4 + 1.0 * t) : p.scale;
        p.obj.scale.set(t < 1 ? s : p.scale);
      }
      p.obj.visible = p.life > 0.3 || Math.floor(p.life * 20) % 2 === 0;
    }
    if (this.keepIn && clear) {
      const other = this.keepClearOf?.placed;
      this.placeKept(this.keepIn, other?.length ? [...clear, ...other] : clear);
    }
  }

  /** Held sideways: each kept popup, oldest first, off the rects to clear and off the ones before it. */
  private placeKept(area: Rect, clear: readonly Rect[]): void {
    const placed = this.placed;
    for (const p of this.live) {
      if (!p.keep) continue;
      const { w, h } = p.size();
      const at = keptPlace(p.sx, p.sy, w, h, area, clear, placed);
      p.obj.position.set(Math.round(at.x), Math.round(at.y));
      placed.push({ x: at.x - w / 2, y: at.y - h, w, h });
    }
  }

  clear(): void {
    for (const p of this.live) p.release();
    this.live.length = 0;
    this.placed.length = 0;
  }
}
