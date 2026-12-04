import { COMBAT } from '../../config';
import type { GameMap } from '../world/map';
import { Ground } from '../world/tiles';
import type { Foe } from './index';

/**
 * Jack's cut-off, pure (tests/cutOff.test.ts): a foe marked `cutOff` in a story fight
 * (story/walk/combat.ts) does not only close in and swing. Between CUT_OFF.MIN and MAX tiles
 * from Zampanò he stops, a lane fills on the ground from his feet across where Zampanò is going,
 * and he dashes down it: Jack blocking the gate (1.2), "NOT THIS WAY, SIGNOR!" (1.3), in arms.
 * Out of the lane he misses and stands winded (an opening); in it, one blow per run unless the
 * shield faces him (the run breaks on it). A bark or a blow during the run-up stops it.
 * Numbers in COMBAT.CUT_OFF (config/combat.ts).
 */

export interface Point {
  x: number;
  y: number;
}

/** The straight run: from where he stood to where it ends. */
export interface Lane {
  from: Point;
  to: Point;
}

export type RushPhase = 'ready' | 'windup' | 'run' | 'winded';

export interface Rush {
  phase: RushPhase;
  /** Seconds left: before the next run-up may start (ready), of the run-up, of the run, of being winded. */
  t: number;
  /** The lane of the run-up and the run (set when a run-up starts). */
  lane: Lane;
  /** This run has reached him (one blow, or one block, per run). */
  landed: boolean;
  /** Seconds this run has gone. */
  ran: number;
}

export function newRush(): Rush {
  return { phase: 'ready', t: COMBAT.CUT_OFF.FIRST, lane: { from: { x: 0, y: 0 }, to: { x: 0, y: 0 } }, landed: false, ran: 0 };
}

/** Solid dry ground, a body of radius r clear of walls, props and water (actors go in straight lines). */
export function clearAt(map: GameMap, x: number, y: number, r: number): boolean {
  const i = Math.floor(x);
  const j = Math.floor(y);
  return map.isWalkable(i, j) && map.groundAt(i, j) !== Ground.Water && !map.circleBlocked(x, y, r);
}

/**
 * The lane from `from` through `aim`, on past it by OVERSHOOT, cut short where the ground stops
 * being clear for his body. Null unless it reaches CONTACT past the aim (he could not get there).
 */
export function laneThrough(map: GameMap, from: Point, aim: Point): Lane | null {
  const C = COMBAT.CUT_OFF;
  const dx = aim.x - from.x;
  const dy = aim.y - from.y;
  const d = Math.hypot(dx, dy);
  if (d < 1e-3) return null;
  const ux = dx / d;
  const uy = dy / d;
  const STEP = 0.25;
  const full = d + C.OVERSHOOT;
  let clear = 0;
  for (let s = STEP; s <= full + 1e-9; s += STEP) {
    if (!clearAt(map, from.x + ux * s, from.y + uy * s, C.BODY)) break;
    clear = s;
  }
  if (clear < d + C.CONTACT) return null;
  return { from: { x: from.x, y: from.y }, to: { x: from.x + ux * clear, y: from.y + uy * clear } };
}

/**
 * Where he cuts across: through the point Zampanò (at `p`, moving at `vel` tiles/s) will reach
 * when the run-up is over, at most LEAD tiles ahead of him; if that way is blocked, straight at
 * him. Null if neither lane is clear.
 */
export function cutOffLane(map: GameMap, from: Point, p: Point, vel: Point): Lane | null {
  const C = COMBAT.CUT_OFF;
  let lx = vel.x * C.WINDUP;
  let ly = vel.y * C.WINDUP;
  const ll = Math.hypot(lx, ly);
  if (ll > C.LEAD) {
    lx *= C.LEAD / ll;
    ly *= C.LEAD / ll;
  }
  if (ll > 1e-3) {
    const lane = laneThrough(map, from, { x: p.x + lx, y: p.y + ly });
    if (lane) return lane;
  }
  return laneThrough(map, from, p);
}

/** Distance from p to the segment a-b. */
export function distToSegment(p: Point, a: Point, b: Point): number {
  const dx = b.x - a.x;
  const dy = b.y - a.y;
  const l2 = dx * dx + dy * dy;
  const t = l2 > 1e-9 ? Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2)) : 0;
  return Math.hypot(p.x - (a.x + dx * t), p.y - (a.y + dy * t));
}

/** The lane's unit direction and its length. */
export function laneDir(l: Lane): { x: number; y: number; length: number } {
  const dx = l.to.x - l.from.x;
  const dy = l.to.y - l.from.y;
  const length = Math.hypot(dx, dy);
  return length > 1e-9 ? { x: dx / length, y: dy / length, length } : { x: 0, y: 0, length: 0 };
}

/**
 * Which side of the lane p is on, as a unit vector across it (the way a run that reaches him
 * shoves him, and the way out of it). Exactly on the line: the lane's left.
 */
export function laneSide(l: Lane, p: Point): Point {
  const u = laneDir(l);
  const nx = -u.y;
  const ny = u.x;
  const s = (p.x - l.from.x) * nx + (p.y - l.from.y) * ny;
  return s < 0 ? { x: -nx, y: -ny } : { x: nx, y: ny };
}

export interface RushInput {
  dt: number;
  /** Tiles from Zampanò. */
  dist: number;
  /** He is fighting (Zampanò within his chase radius and leash), not going home. */
  engaged: boolean;
  /** The lane he would take now; asked only when a run-up may start. */
  lane: () => Lane | null;
  /** Tiles he moved in his last step (a run that makes no way has hit something). */
  moved: number;
  /** He reached the lane's end. */
  arrived: boolean;
}

/**
 * 'windup': a run-up starts (r.lane is set); 'run': he dashes; 'missed': a run that never reached
 * him (he stands winded); 'done': a run that did (he turns back to the fight); 'recovered': no
 * longer winded; 'cancel': staggered (a bark, a blow, the shield) during the run-up or the run.
 */
export type RushEvent = 'none' | 'windup' | 'run' | 'missed' | 'done' | 'recovered' | 'cancel';

/**
 * One step of the cut-off. In 'ready' the foe's own swing (stepFoe) runs first and ticks its
 * timers; this only counts down to the next run-up, never over a swing or a stagger. In the
 * other phases the swing waits and this ticks the foe's timers itself.
 */
export function stepRush(r: Rush, f: Foe, s: RushInput): RushEvent {
  const C = COMBAT.CUT_OFF;
  if (f.routed) return 'none';
  if (r.phase === 'ready') {
    r.t = Math.max(0, r.t - s.dt);
    if (r.t > 0 || f.stun > 0 || f.windup > 0 || !s.engaged) return 'none';
    if (s.dist < C.MIN || s.dist > C.MAX) return 'none';
    const lane = s.lane();
    if (!lane) {
      r.t = C.RETRY;
      return 'none';
    }
    r.phase = 'windup';
    r.t = C.WINDUP;
    r.lane = lane;
    r.landed = false;
    r.ran = 0;
    return 'windup';
  }
  f.cooldown = Math.max(0, f.cooldown - s.dt);
  if (r.phase === 'winded') {
    f.stun = Math.max(0, f.stun - s.dt);
    r.t -= s.dt;
    if (r.t > 0) return 'none';
    r.phase = 'ready';
    r.t = C.COOLDOWN;
    return 'recovered';
  }
  if (f.stun > 0) {
    r.phase = 'ready';
    r.t = C.COOLDOWN;
    return 'cancel';
  }
  r.t -= s.dt;
  if (r.phase === 'windup') {
    if (r.t > 0) return 'none';
    r.phase = 'run';
    r.ran = 0;
    r.t = laneDir(r.lane).length / C.SPEED + C.RUN_SLACK;
    return 'run';
  }
  // The run: on until the lane's end, a wall (a step that makes no way), or out of time.
  r.ran += s.dt;
  const stalled = r.ran > 3 * s.dt && s.moved < C.STALL * C.SPEED * s.dt;
  if (!s.arrived && !stalled && r.t > 0) return 'none';
  if (r.landed) {
    r.phase = 'ready';
    r.t = C.COOLDOWN;
    return 'done';
  }
  r.phase = 'winded';
  r.t = C.WINDED;
  return 'missed';
}

/** During the run, within CONTACT of him: true once per run (the caller blocks it or takes the blow). */
export function rushContact(r: Rush, dist: number): boolean {
  if (r.phase !== 'run' || r.landed || dist > COMBAT.CUT_OFF.CONTACT) return false;
  r.landed = true;
  return true;
}

/** Is p in the lane of a run-up or a run (within CONTACT + margin of it)? */
export function inLane(r: Rush, p: Point, margin = 0): boolean {
  if (r.phase !== 'windup' && r.phase !== 'run') return false;
  return distToSegment(p, r.lane.from, r.lane.to) <= COMBAT.CUT_OFF.CONTACT + margin;
}
