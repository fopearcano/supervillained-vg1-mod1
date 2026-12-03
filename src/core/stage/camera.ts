import { CAMERA, FX } from '../../config';
import type { Rect } from '../math/depth';

/**
 * 2D camera in screen space. Follows a target with exponential smoothing (a slight lag, like
 * the handheld camera in the video), adds a gentle sway and a decaying shake, and is clamped
 * to the map's screen bounds.
 */
export class Camera {
  x = 0;
  y = 0;
  prevX = 0;
  prevY = 0;
  viewW = 216;
  viewH = 400;
  /** World-space screen bounds of the map; null = unbounded. */
  bounds: Rect | null = null;
  private lookX = 0;
  private lookY = 0;
  private time = 0;
  private shakeAmp = 0;
  shakeX = 0;
  shakeY = 0;
  /** Whether the map's bounds held the camera back on that axis at the last update or snap. */
  clampedX = false;
  clampedY = false;

  setView(w: number, h: number): void {
    this.viewW = w;
    this.viewH = h;
  }

  snapTo(x: number, y: number): void {
    const ny = y + CAMERA.BIAS_Y;
    const c = this.clamp(x, ny);
    this.clampedX = c.x !== x;
    this.clampedY = c.y !== ny;
    this.x = this.prevX = c.x;
    this.y = this.prevY = c.y;
    this.lookX = this.lookY = 0;
  }

  shake(amount: number): void {
    this.shakeAmp = Math.max(this.shakeAmp, amount);
  }

  /**
   * @param tx target x/y (screen space, e.g. Zampanò's feet)
   * @param vx velocity direction in screen space (unnormalized; used for look-ahead)
   */
  update(dt: number, tx: number, ty: number, vx: number, vy: number): void {
    this.prevX = this.x;
    this.prevY = this.y;
    this.time += dt;

    const len = Math.hypot(vx, vy);
    // A view held sideways (wider than tall) leads further: CAMERA.LANDSCAPE_LOOK_AHEAD_*.
    const sideways = this.viewW > this.viewH;
    const aheadX = sideways ? CAMERA.LANDSCAPE_LOOK_AHEAD_X : CAMERA.LOOK_AHEAD_X;
    const aheadY = sideways ? CAMERA.LANDSCAPE_LOOK_AHEAD_Y : CAMERA.LOOK_AHEAD_Y;
    const lx = len > 1e-6 ? (vx / len) * aheadX : 0;
    const ly = len > 1e-6 ? (vy / len) * aheadY : 0;
    const lk = 1 - Math.exp(-CAMERA.LOOK_AHEAD_RATE * dt);
    this.lookX += (lx - this.lookX) * lk;
    this.lookY += (ly - this.lookY) * lk;

    const swayX = Math.sin(this.time * CAMERA.SWAY_SPEED * 2.1) * CAMERA.SWAY_AMPLITUDE;
    const swayY = Math.sin(this.time * CAMERA.SWAY_SPEED * 1.3 + 1.7) * CAMERA.SWAY_AMPLITUDE;

    const goalX = tx + this.lookX + swayX;
    const goalY = ty + this.lookY + CAMERA.BIAS_Y + swayY;
    const k = 1 - Math.exp(-CAMERA.FOLLOW_RATE * dt);
    const nx = this.x + (goalX - this.x) * k;
    const ny = this.y + (goalY - this.y) * k;
    const c = this.clamp(nx, ny);
    this.clampedX = c.x !== nx;
    this.clampedY = c.y !== ny;
    this.x = c.x;
    this.y = c.y;

    this.shakeAmp *= Math.exp(-dt * FX.SHAKE_DECAY);
    if (this.shakeAmp < 0.05) this.shakeAmp = 0;
    this.shakeX = (Math.random() * 2 - 1) * this.shakeAmp;
    this.shakeY = (Math.random() * 2 - 1) * this.shakeAmp;
  }

  clamp(x: number, y: number): { x: number; y: number } {
    const b = this.bounds;
    if (!b) return { x, y };
    return {
      x: clampAxis(x, b.x - CAMERA.BOUNDS_MARGIN, b.x + b.w + CAMERA.BOUNDS_MARGIN, this.viewW),
      y: clampAxis(y, b.y - CAMERA.BOUNDS_MARGIN, b.y + b.h + CAMERA.BOUNDS_MARGIN, this.viewH),
    };
  }

  /**
   * Interpolated top-left corner of the view, rounded to whole pixels.
   *
   * `anchor` is the unrounded screen point of the character the camera follows (where his sprite
   * is drawn before rounding). Rounding the view on its own and the sprite on its own makes him
   * jitter by a pixel on screen while both move; rounding the view relative to him keeps him
   * still on screen (his offset from the view is what gets rounded). An axis the map's bounds
   * hold back is rounded on its own, so the ground stays still there.
   */
  viewOrigin(alpha: number, anchor?: { readonly x: number; readonly y: number }): { x: number; y: number } {
    const cx = this.prevX + (this.x - this.prevX) * alpha + this.shakeX;
    const cy = this.prevY + (this.y - this.prevY) * alpha + this.shakeY;
    const ox = cx - this.viewW / 2;
    const oy = cy - this.viewH / 2;
    return {
      x: anchor && !this.clampedX ? Math.round(anchor.x) + Math.round(ox - anchor.x) : Math.round(ox),
      y: anchor && !this.clampedY ? Math.round(anchor.y) + Math.round(oy - anchor.y) : Math.round(oy),
    };
  }

  /** Current view rectangle in world screen space (not interpolated). */
  viewRect(margin = 0): Rect {
    return {
      x: this.x - this.viewW / 2 - margin,
      y: this.y - this.viewH / 2 - margin,
      w: this.viewW + margin * 2,
      h: this.viewH + margin * 2,
    };
  }
}

/** Clamps a camera center so that a view of size `view` stays within [min, max]. */
export function clampAxis(c: number, min: number, max: number, view: number): number {
  const span = max - min;
  if (span <= view) return min + span / 2;
  return Math.min(max - view / 2, Math.max(min + view / 2, c));
}
