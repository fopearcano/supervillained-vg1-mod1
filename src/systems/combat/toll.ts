import { COMBAT, STORY } from '../../config';
import { gridToScreen } from '../../core/math/projection';
import type { GameMap } from '../world/map';
import { clearAt, clearWay, type Point } from './cutOff';
import type { Foe } from './index';

/**
 * Bagnaskiz's toll, pure (tests/toll.test.ts): a foe marked `toll` in a story fight
 * (story/walk/combat.ts; the dream errands 2.2, 3.2, 5.2, 6.1, 7.9) breaks off a few tiles from
 * Zampanò ("SIGNOR VILLANO. YOU KNOW THE TOLL."), trots to a store near him and puts his paw over
 * it: the 1.3 bowl's toll, as a fight move. A bark or a blow before the take is over, a shove off
 * his spot or that store taken first stops it; otherwise the store is gone, not counted. He takes
 * only spare stores (more than KEEP over the quota) and at most TAKES per walk, so the quota is
 * always within reach. Numbers in COMBAT.TOLL (config/combat.ts). Grid numbers (and the view's
 * screen px in `storesInView`), no randomness.
 */

export type TollPhase = 'ready' | 'go' | 'take';

export interface Toll {
  phase: TollPhase;
  /** Seconds left: before the next toll may start (ready), of the trot (go), of the take. */
  t: number;
  /** The store he goes for, and where he stands over it (set when a toll starts). */
  target: Point;
  stand: Point;
  /**
   * Where his feet were as the take began: the trot ends up to 0.15 tiles short of the stand (the
   * goto's tolerance), so a shove (SPOT_SLACK) is measured from here, not from the stand.
   */
  at: Point;
}

export function newToll(): Toll {
  return { phase: 'ready', t: COMBAT.TOLL.FIRST, target: { x: 0, y: 0 }, stand: { x: 0, y: 0 }, at: { x: 0, y: 0 } };
}

/** Stores over the quota still to find (`remaining` lying, `need` to find, `collected` found): 0 once it is met, or with no quota. */
export function spareFor(remaining: number, need: number, collected: number): number {
  return need > 0 && collected < need ? remaining - (need - collected) : 0;
}

/** He may take one more: more than KEEP spare stores, and fewer than TAKES taken this walk. */
export function tollAllowed(spare: number, taken: number): boolean {
  return spare > COMBAT.TOLL.KEEP && taken < COMBAT.TOLL.TAKES;
}

/** Screen-up in grid space (sx = (gx - gy) * 16, sy = (gx + gy) * 8): the way (-1, -1). */
const UP = Math.atan2(-1, -1);

/**
 * The store he goes for: within REACH of his feet (`from`), between TARGET_MIN and SEEN from
 * Zampanò (`p`: not one he is about to take, and on screen), the nearest Zampanò first (a stable
 * sort: ties keep the walk's order). He stands STAND tiles from it, behind it (the store drawn in
 * front of his paws), the bearings TURNS tried in turn; the stand must be clear for his body
 * (CUT_OFF.BODY) and on a straight way from his feet. Null: none. The walk passes only the stores
 * in the view (`storesInView`).
 */
export function tollTarget(map: GameMap, from: Point, p: Point, stores: readonly Point[]): { target: Point; stand: Point } | null {
  const T = COMBAT.TOLL;
  const near = stores
    .filter((s) => {
      const dp = Math.hypot(s.x - p.x, s.y - p.y);
      return Math.hypot(s.x - from.x, s.y - from.y) <= T.REACH && dp >= T.TARGET_MIN && dp <= T.SEEN;
    })
    .sort((a, b) => Math.hypot(a.x - p.x, a.y - p.y) - Math.hypot(b.x - p.x, b.y - p.y));
  for (const target of near) {
    for (const turn of T.TURNS) {
      const a = UP + turn;
      const stand = { x: target.x + Math.cos(a) * T.STAND, y: target.y + Math.sin(a) * T.STAND };
      if (!clearAt(map, stand.x, stand.y, COMBAT.CUT_OFF.BODY)) continue;
      if (!clearWay(map, from, stand)) continue;
      return { target: { x: target.x, y: target.y }, stand };
    }
  }
  return null;
}

/** A rectangle in world screen px (the camera's view: Camera.viewRect). */
export interface ViewRect {
  x: number;
  y: number;
  w: number;
  h: number;
}

/**
 * The stores whose point on screen (the flat world's: the curved world only bends the drawing) lies
 * VIEW_INSET px or more inside `view`: only those may start a toll. The camera leads Zampanò as he
 * walks, so a store SEEN tiles from him can be just off screen.
 */
export function storesInView(stores: readonly Point[], view: ViewRect): Point[] {
  const k = COMBAT.TOLL.VIEW_INSET;
  return stores.filter((q) => {
    const s = gridToScreen(q.x, q.y);
    return s.x >= view.x + k && s.x <= view.x + view.w - k && s.y >= view.y + k && s.y <= view.y + view.h - k;
  });
}

/** The target as the walk sees it: still his to take, gone (taken by someone), or no longer spare. */
export type TollStore = 'there' | 'gone' | 'closed';

export interface TollInput {
  dt: number;
  /** Tiles from Zampanò. */
  dist: number;
  /** Zampanò within RANGE and the fight's leash. */
  engaged: boolean;
  /** No other foe is making his move (`othersBusy` is false). */
  quiet: boolean;
  /** His feet, and Zampanò's. */
  at: Point;
  player: Point;
  /** `tollTarget` now; asked only when a toll may start. */
  pick: () => { target: Point; stand: Point } | null;
  /** The target's state (read in go and take; 'there' in ready). */
  store: TollStore;
  /** He reached the stand. */
  arrived: boolean;
}

/**
 * 'go': a toll starts (target and stand set); 'take': on the stand, paw over the store; 'taken':
 * the take is over (the walk removes the store); 'stopped': staggered or shoved off; 'foiled':
 * Zampanò took it first (or it is gone); 'abort': no longer spare, or the trot never got there.
 */
export type TollEvent = 'none' | 'go' | 'take' | 'taken' | 'stopped' | 'foiled' | 'abort';

/**
 * One step. In 'ready' the foe's swing (stepFoe) runs first; this only counts down, never over a
 * swing or a stagger, and RETRY applies only when no store was found. In 'go' and 'take' the swing
 * waits and this ticks his cooldown. Order of checks: stagger, shove, foiled (Zampanò on the store
 * wins the tie: the fight runs before the walk collects), closed, then the clock.
 */
export function stepToll(k: Toll, f: Foe, s: TollInput): TollEvent {
  const T = COMBAT.TOLL;
  if (f.routed) return 'none';
  if (k.phase === 'ready') {
    k.t = Math.max(0, k.t - s.dt);
    if (k.t > 0 || f.stun > 0 || f.windup > 0 || !s.engaged || !s.quiet || s.dist < T.MIN) return 'none';
    const pick = s.pick();
    if (!pick) {
      k.t = T.RETRY;
      return 'none';
    }
    k.phase = 'go';
    k.target = { ...pick.target };
    k.stand = { ...pick.stand };
    k.t = Math.hypot(s.at.x - pick.stand.x, s.at.y - pick.stand.y) / T.SPEED + T.SLACK;
    return 'go';
  }
  f.cooldown = Math.max(0, f.cooldown - s.dt);
  const end = (ev: TollEvent, wait: number): TollEvent => {
    k.phase = 'ready';
    k.t = wait;
    return ev;
  };
  if (f.stun > 0) return end('stopped', T.COOLDOWN);
  if (k.phase === 'take' && Math.hypot(s.at.x - k.at.x, s.at.y - k.at.y) > T.SPOT_SLACK) return end('stopped', T.COOLDOWN);
  if (s.store === 'gone' || Math.hypot(s.player.x - k.target.x, s.player.y - k.target.y) <= STORY.PICKUP_RADIUS) return end('foiled', T.COOLDOWN);
  if (s.store === 'closed') return end('abort', T.AGAIN);
  k.t -= s.dt;
  if (k.phase === 'go') {
    if (s.arrived) {
      k.phase = 'take';
      k.t = T.TAKE;
      k.at = { x: s.at.x, y: s.at.y };
      return 'take';
    }
    return k.t <= 0 ? end('abort', T.AGAIN) : 'none';
  }
  return k.t > 0 ? 'none' : end('taken', T.AGAIN);
}
