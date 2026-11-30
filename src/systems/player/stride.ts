import { PLAYER } from '../../config';

/**
 * Where Zampanò actually goes, as against where the stick sends him. Pure logic.
 *
 * His velocity is what the stick (or a script) asks for; a wall can hold part of it back: pushed
 * straight into a hedge he does not move, pressed into it at an angle he slides along it. His legs,
 * his facing and the camera's look-ahead follow where he goes (entities/zampano.ts,
 * core/stage/world.ts); the velocity itself is left as it is, because the scripts and the Green
 * Zone read it.
 */
export interface Travel {
  /** Velocity (grid, tiles/s): what the stick asks for. */
  readonly vx: number;
  readonly vy: number;
  /** What he moved in the last step, per second (grid, tiles/s): velocity, pushes and knockback, less what walls held back. */
  readonly motionX: number;
  readonly motionY: number;
  /** A wall or a solid prop held him back in the last step. */
  readonly heldBack: boolean;
  /** Knockback speed (tiles/s). */
  readonly knock: number;
}

/** The speed his legs show (tiles/s): his velocity, but no more than what a wall let through of it. */
export function strideSpeed(t: Travel): number {
  const v = Math.hypot(t.vx, t.vy);
  return t.heldBack ? Math.min(v, Math.hypot(t.motionX, t.motionY)) : v;
}

/**
 * The vector his facing follows (grid), or null to keep his facing (under PLAYER.FACE_MIN_SPEED):
 * his velocity, or, while a wall holds him back and he still slides along it (not knocked back),
 * the way he slides. Pushed straight into a wall he keeps facing it.
 */
export function facingVector(t: Travel): { x: number; y: number } | null {
  const slide = t.heldBack && t.knock < PLAYER.FACE_SLIDE_MAX_KNOCK && Math.hypot(t.motionX, t.motionY) > PLAYER.FACE_MIN_SPEED;
  const x = slide ? t.motionX : t.vx;
  const y = slide ? t.motionY : t.vy;
  return Math.hypot(x, y) > PLAYER.FACE_MIN_SPEED ? { x, y } : null;
}

/**
 * The way the camera looks ahead (grid, not normalised): his velocity, or, while a wall holds him
 * back, what he does move (nothing under PLAYER.MOVING_SPEED, so the camera does not look into
 * the wall).
 */
export function aheadVector(t: Travel): { x: number; y: number } {
  if (!t.heldBack) return { x: t.vx, y: t.vy };
  return Math.hypot(t.motionX, t.motionY) > PLAYER.MOVING_SPEED ? { x: t.motionX, y: t.motionY } : { x: 0, y: 0 };
}
