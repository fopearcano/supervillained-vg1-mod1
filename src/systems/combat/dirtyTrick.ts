import { COMBAT } from '../../config';
import type { GameMap } from '../world/map';
import { clearAt, clearWay, type Point } from './cutOff';
import type { Foe } from './index';

/**
 * Watson's dirty trick, pure (tests/dirtyTrick.test.ts): a foe marked `trick` in a story fight
 * (story/walk/combat.ts; the dream errands 4.3 and 6.3) does not only close in and swing. A few
 * tiles off, he breaks off ("BACK IN A MINUTE, MAN."), trots to a spot beside a store near him on
 * Zampanò's side and squats: his "OOPS, MAN." with the bowl (1.3) and the bucket (4.2), as a fight
 * move. A bark or a blow before the squat is over, a shove off the spot or that store taken first
 * stops it; otherwise one pile is left there. Stepped in, a pile pushes him back out with a flinch
 * (never a heart). Numbers in COMBAT.TRICK (config/combat.ts). Grid numbers only, no randomness.
 */

export type TrickPhase = 'ready' | 'go' | 'squat';

export interface Trick {
  phase: TrickPhase;
  /** Seconds left: before the next trick may start (ready), of the trot (go), of the squat. */
  t: number;
  /** Where he squats, and the store it is beside (set when a trick starts). */
  spot: Point;
  target: Point;
  /**
   * Where his feet were as the squat began: the trot ends up to 0.15 tiles short of the spot (the
   * goto's tolerance), so a shove (SPOT_SLACK) is measured from here, not from the spot.
   */
  at: Point;
  /** Piles he may still leave (until a knockdown re-arms him). */
  left: number;
}

export function newTrick(): Trick {
  const T = COMBAT.TRICK;
  return { phase: 'ready', t: T.FIRST, spot: { x: 0, y: 0 }, target: { x: 0, y: 0 }, at: { x: 0, y: 0 }, left: T.PILES };
}

/**
 * Where he squats: beside a store within REACH of his feet (`from`) and at least TARGET_MIN from
 * Zampanò (`p`), the nearest Zampanò first; BESIDE tiles from it on Zampanò's side, the bearings
 * TURNS tried in turn. A spot is kept only on dry open ground with ROOM round it (never on a
 * gangplank or in a narrow way), BESIDE or more from every store, PILE_GAP or more from every
 * pile, between CLEAR and SEEN from Zampanò (on screen), and on a straight way from his feet.
 * Null: nowhere.
 */
export function trickSpot(map: GameMap, from: Point, p: Point, stores: readonly Point[], piles: readonly Point[]): { spot: Point; target: Point } | null {
  const T = COMBAT.TRICK;
  const near = stores
    .filter((s) => Math.hypot(s.x - from.x, s.y - from.y) <= T.REACH && Math.hypot(s.x - p.x, s.y - p.y) >= T.TARGET_MIN)
    .sort((a, b) => Math.hypot(a.x - p.x, a.y - p.y) - Math.hypot(b.x - p.x, b.y - p.y));
  for (const target of near) {
    const base = Math.atan2(p.y - target.y, p.x - target.x);
    for (const turn of T.TURNS) {
      const a = base + turn;
      const spot = { x: target.x + Math.cos(a) * T.BESIDE, y: target.y + Math.sin(a) * T.BESIDE };
      if (!clearAt(map, spot.x, spot.y, T.ROOM)) continue;
      if (stores.some((s) => Math.hypot(s.x - spot.x, s.y - spot.y) < T.BESIDE - 1e-6)) continue;
      if (piles.some((q) => Math.hypot(q.x - spot.x, q.y - spot.y) < T.PILE_GAP)) continue;
      const dp = Math.hypot(spot.x - p.x, spot.y - p.y);
      if (dp < T.CLEAR || dp > T.SEEN) continue;
      if (!clearWay(map, from, spot)) continue;
      return { spot, target: { x: target.x, y: target.y } };
    }
  }
  return null;
}

/**
 * Another foe of the fight (not `self`, not routed) is already making his move: a cut-off's
 * run-up or run (systems/combat/cutOff.ts), a trick's trot or squat, or a toll's trot or take
 * (toll.ts). One bully move at a time.
 */
export function othersBusy(foes: Iterable<Foe | null | undefined>, self: Foe): boolean {
  for (const f of foes) {
    if (!f || f === self || f.routed) continue;
    if (f.rush && (f.rush.phase === 'windup' || f.rush.phase === 'run')) return true;
    if (f.trick && (f.trick.phase === 'go' || f.trick.phase === 'squat')) return true;
    if (f.toll && (f.toll.phase === 'go' || f.toll.phase === 'take')) return true;
  }
  return false;
}

export interface TrickInput {
  dt: number;
  /** Tiles from Zampanò. */
  dist: number;
  /** He is fighting (Zampanò within his chase radius and leash), not going home. */
  engaged: boolean;
  /** No other foe is making his move (`othersBusy` is false). */
  quiet: boolean;
  /** Where his feet are. */
  at: Point;
  /** Where he would squat now (`trickSpot`); asked only when a trick may start. */
  spot: () => { spot: Point; target: Point } | null;
  /** The store the spot is beside still lies there (not taken, and still wanted). */
  targetThere: boolean;
  /** He reached the spot. */
  arrived: boolean;
}

/**
 * 'go': a trick starts (k.spot and k.target are set; he trots there); 'squat': he is on the spot;
 * 'dropped': the squat is over, a pile is left at k.spot; 'stopped': staggered (a bark, a blow)
 * or shoved off the spot; 'foiled': the store was taken first; 'abort': the trot never got there.
 */
export type TrickEvent = 'none' | 'go' | 'squat' | 'dropped' | 'stopped' | 'foiled' | 'abort';

/**
 * One step of the trick. In 'ready' the foe's own swing (stepFoe) runs first and ticks its
 * timers; this only counts down to the next trick, never over a swing or a stagger. During the
 * trot and the squat the swing waits and this ticks the foe's cooldown itself.
 */
export function stepTrick(k: Trick, f: Foe, s: TrickInput): TrickEvent {
  const T = COMBAT.TRICK;
  if (f.routed) return 'none';
  if (k.phase === 'ready') {
    k.t = Math.max(0, k.t - s.dt);
    if (k.t > 0 || k.left <= 0 || f.stun > 0 || f.windup > 0 || !s.engaged || !s.quiet || s.dist < T.MIN) return 'none';
    const pick = s.spot();
    if (!pick) {
      k.t = T.RETRY;
      return 'none';
    }
    k.phase = 'go';
    k.spot = { ...pick.spot };
    k.target = { ...pick.target };
    k.t = Math.hypot(s.at.x - pick.spot.x, s.at.y - pick.spot.y) / T.SPEED + T.SLACK;
    return 'go';
  }
  f.cooldown = Math.max(0, f.cooldown - s.dt);
  const end = (ev: TrickEvent): TrickEvent => {
    k.phase = 'ready';
    k.t = T.COOLDOWN;
    return ev;
  };
  if (f.stun > 0) return end('stopped');
  if (!s.targetThere) return end('foiled');
  k.t -= s.dt;
  if (k.phase === 'go') {
    if (s.arrived) {
      k.phase = 'squat';
      k.t = T.SQUAT;
      k.at = { x: s.at.x, y: s.at.y };
      return 'squat';
    }
    return k.t <= 0 ? end('abort') : 'none';
  }
  if (Math.hypot(s.at.x - k.at.x, s.at.y - k.at.y) > T.SPOT_SLACK) return end('stopped');
  if (k.t > 0) return 'none';
  k.left--;
  return end('dropped');
}

export interface Pile {
  /** Its grid point (never a PropEntity's x and y: those are its place on screen). */
  at: Point;
  /** His feet were within CONTACT at the last step. */
  inside: boolean;
}

/**
 * One step of a pile under him (gx, gy): true on the step he walks into it under his own steam
 * (`free`: not knocked about, not just hit). Standing in it, getting up in it, a pile left under
 * him or a shove into it never count; walking out and back in counts again.
 */
export function stepPile(pile: Pile, gx: number, gy: number, free: boolean): boolean {
  const inside = Math.hypot(gx - pile.at.x, gy - pile.at.y) < COMBAT.TRICK.CONTACT;
  const entered = inside && !pile.inside && free;
  pile.inside = inside;
  return entered;
}
