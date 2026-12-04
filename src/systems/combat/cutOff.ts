import { COMBAT } from '../../config';
import type { GameMap } from '../world/map';
import { Ground } from '../world/tiles';
import type { Foe } from './index';

/**
 * Jack's cut-off, pure (tests/cutOff.test.ts): a foe marked `cutOff` in a story fight
 * (story/walk/combat.ts) does not only close in and swing. Between CUT_OFF.MIN and MAX tiles
 * from Zampanò he stops, a lane fills on the ground from his feet across the place where they
 * would meet if Zampanò kept going, and he dashes down it: Jack blocking the gate (1.2), "NOT THIS WAY, SIGNOR!" (1.3), in arms.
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

/** Can a body of radius BODY go straight from `a` to `b` (clear every LANE_STEP and at `b`)? */
export function clearWay(map: GameMap, a: Point, b: Point): boolean {
  const C = COMBAT.CUT_OFF;
  const d = Math.hypot(b.x - a.x, b.y - a.y);
  for (let s = C.LANE_STEP; s < d; s += C.LANE_STEP) {
    if (!clearAt(map, a.x + ((b.x - a.x) * s) / d, a.y + ((b.y - a.y) * s) / d, C.BODY)) return false;
  }
  return clearAt(map, b.x, b.y, C.BODY);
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
  const full = d + C.OVERSHOOT;
  let clear = 0;
  for (let s = C.LANE_STEP; s <= full + 1e-9; s += C.LANE_STEP) {
    if (!clearAt(map, from.x + ux * s, from.y + uy * s, C.BODY)) break;
    clear = s;
  }
  if (clear < d + C.CONTACT) return null;
  return { from: { x: from.x, y: from.y }, to: { x: from.x + ux * clear, y: from.y + uy * clear } };
}

/**
 * Where he cuts across: through the place where Zampanò (at `p`, heading at `vel` tiles/s: his
 * own way, not a knockback), going on as he goes, would be when the run reaches him: the run-up,
 * then the run to that place (worked out twice, each time from the last guess), at most LEAD tiles
 * ahead of him and never past the line across Jack's feet (beyond it the lane would point away
 * from Zampanò). Straight at him if he stands still, if his way passes within HEAD_ON of Jack (he
 * is coming for him: a charge), or if the way ahead is blocked. Null if neither lane is clear.
 * The charge reads a Zampanò who comes on as one who means to stop and fight: one who walks right
 * past Jack's shoulder instead gets by (the run goes where he was), a trade the game takes over
 * a lane drawn behind Jack's back at every Zampanò who stops in front of him.
 */
export function cutOffLane(map: GameMap, from: Point, p: Point, vel: Point): Lane | null {
  const C = COMBAT.CUT_OFF;
  const speed = Math.hypot(vel.x, vel.y);
  if (speed > 1e-3) {
    const ux = vel.x / speed;
    const uy = vel.y / speed;
    const jx = from.x - p.x;
    const jy = from.y - p.y;
    // Along his way to the point nearest Jack (> 0: still ahead of him), and how near that is.
    const closest = jx * ux + jy * uy;
    const passes = Math.abs(jx * uy - jy * ux);
    if (!(closest > 0 && passes < C.HEAD_ON)) {
      // Past the line across Jack's feet the lane would turn its back on him: no farther.
      const cap = closest > 0 ? Math.min(C.LEAD, (jx * jx + jy * jy) / closest) : C.LEAD;
      let t = C.WINDUP;
      let aim: Point = p;
      for (let k = 0; k < 2; k++) {
        const lead = Math.min(cap, speed * t);
        aim = { x: p.x + ux * lead, y: p.y + uy * lead };
        t = C.WINDUP + Math.hypot(aim.x - from.x, aim.y - from.y) / C.SPEED;
      }
      if (Math.hypot(aim.x - from.x, aim.y - from.y) >= C.CONTACT) {
        const lane = laneThrough(map, from, aim);
        if (lane) return lane;
      }
    }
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
 * Which side of the lane the grid point (gx, gy) is on, as a unit vector across it (the way a run
 * that reaches him shoves him, and the way out of it). Exactly on the line: the lane's left.
 * Grid numbers, not a point: an Entity's own x and y are its place on screen.
 */
export function laneSide(l: Lane, gx: number, gy: number): Point {
  const u = laneDir(l);
  const nx = -u.y;
  const ny = u.x;
  const s = (gx - l.from.x) * nx + (gy - l.from.y) * ny;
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
  const stalled = r.ran > C.STALL_GRACE && s.moved < C.STALL * C.SPEED * s.dt;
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

/**
 * During the run, within CONTACT of him and not behind the runner's back (`ahead`: Zampanò's
 * distance in front of the runner along the lane, negative behind; more than BODY behind is out
 * of the drawn lane): true once per run (the caller blocks it or takes the blow).
 */
export function rushContact(r: Rush, dist: number, ahead: number): boolean {
  const C = COMBAT.CUT_OFF;
  if (r.phase !== 'run' || r.landed || dist > C.CONTACT || ahead < -C.BODY) return false;
  r.landed = true;
  return true;
}

/**
 * Is the grid point (gx, gy) in the lane of a run-up or a run, where it can still reach him: within
 * CONTACT + margin of the stretch from the runner (at `runner`) to the lane's end, and not more than
 * BODY behind the runner's back (the stretch he has run, and the ground behind him, are no threat).
 */
export function inLane(r: Rush, gx: number, gy: number, runner: Point, margin = 0): boolean {
  if (r.phase !== 'windup' && r.phase !== 'run') return false;
  const C = COMBAT.CUT_OFF;
  const u = laneDir(r.lane);
  if ((gx - runner.x) * u.x + (gy - runner.y) * u.y < -C.BODY) return false;
  return distToSegment({ x: gx, y: gy }, runner, r.lane.to) <= C.CONTACT + margin;
}

/**
 * Seconds before a run-up or a run reaches the grid point (gx, gy) in its lane (the rest of the
 * run-up, then the way from the runner at SPEED to within CONTACT of it).
 */
export function rushDue(r: Rush, gx: number, gy: number, runner: Point): number {
  const C = COMBAT.CUT_OFF;
  const u = laneDir(r.lane);
  const along = (gx - runner.x) * u.x + (gy - runner.y) * u.y;
  return (r.phase === 'windup' ? Math.max(0, r.t) : 0) + Math.max(0, along - C.CONTACT) / C.SPEED;
}
