/**
 * Following someone past a guard, pure (content/campaign/chapters/helpers.ts `followLeader`: 3.4's
 * bread seller past the guard's beat to the council awning). Three rules:
 * - the checkpoints: one every `every` tiles of the leader's path, slid to where no guard's beat
 *   overlooks the leader or the dog put back behind him (`behind` tiles back along the path), and
 *   one at the edge of every stretch a beat overlooks. A catch puts them back at the last one the
 *   leader passed, not at the start;
 * - the gates: before a stretch of the path a guard's beat overlooks (within his sight range plus a
 *   margin of any point of it), the leader waits at its edge;
 * - and goes on across it, to a step past its end (`hurry`: at the crossing's pace), only with the
 *   dog close behind him and every guard who overlooks it having just turned his back on it (at
 *   most `fresh` s ago, so the crossing has the whole of his turned back), or once the dog has
 *   stood close `maxWait` s, whatever the guards do (a guard who never turns cannot hold him for
 *   ever; a dog hanging back further does not use that wait up, `atGate`).
 * Points are grid tiles; the watchers, their beats and facings are given (the glue reads actors).
 */
import { gridToScreen } from '../../core/math/projection';

export interface Pt {
  readonly x: number;
  readonly y: number;
}

/** A figure's screen box, px from its feet. */
export interface Box {
  readonly x: number;
  readonly y: number;
  readonly w: number;
  readonly h: number;
}

/**
 * Whether a figure of `box` standing at `p` and one of `other` at `q` cover each other on screen
 * by `share` of the first's box or more, whichever is drawn in front: the dog or the leader put
 * back is never drawn against a guard standing at a point of his beat.
 */
export function screenOverlap(p: Pt, box: Box, q: Pt, other: Box, share: number): boolean {
  const a = gridToScreen(p.x, p.y);
  const b = gridToScreen(q.x, q.y);
  const w = Math.min(a.x + box.x + box.w, b.x + other.x + other.w) - Math.max(a.x + box.x, b.x + other.x);
  const h = Math.min(a.y + box.y + box.h, b.y + other.y + other.h) - Math.max(a.y + box.y, b.y + other.y);
  return w > 0 && h > 0 && w * h >= share * box.w * box.h;
}

/** Someone who watches the way: the points his beat runs through (one: he stands) and how far he sees, margin included. */
export interface Watcher {
  readonly beat: readonly Pt[];
  readonly reach: number;
}

/** Distance from `p` to a polyline (a single point: to that point). */
export function distToBeat(p: Pt, beat: readonly Pt[]): number {
  if (beat.length === 1) return Math.hypot(p.x - beat[0]!.x, p.y - beat[0]!.y);
  let best = Infinity;
  for (let k = 1; k < beat.length; k++) {
    const a = beat[k - 1]!;
    const b = beat[k]!;
    const dx = b.x - a.x;
    const dy = b.y - a.y;
    const l2 = dx * dx + dy * dy;
    const t = l2 > 0 ? Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2)) : 0;
    best = Math.min(best, Math.hypot(p.x - (a.x + dx * t), p.y - (a.y + dy * t)));
  }
  return best;
}

/** The watchers whose beat overlooks `p` (indices into `watchers`). */
export function overlookedBy(p: Pt, watchers: readonly Watcher[]): number[] {
  const out: number[] = [];
  watchers.forEach((w, k) => {
    if (distToBeat(p, w.beat) <= w.reach) out.push(k);
  });
  return out;
}

/** Cumulative lengths of a polyline: `lengths[k]` is the way from its first point to point k. */
export function pathLengths(path: readonly Pt[]): number[] {
  const out = [0];
  for (let k = 1; k < path.length; k++) out.push(out[k - 1]! + Math.hypot(path[k]!.x - path[k - 1]!.x, path[k]!.y - path[k - 1]!.y));
  return out;
}

/** The point `s` tiles along a polyline (clamped to its ends). */
export function pointAlong(path: readonly Pt[], lengths: readonly number[], s: number): Pt {
  if (s <= 0 || path.length === 1) return { x: path[0]!.x, y: path[0]!.y };
  for (let k = 1; k < path.length; k++) {
    if (s > lengths[k]! && k < path.length - 1) continue;
    const a = path[k - 1]!;
    const b = path[k]!;
    const l = lengths[k]! - lengths[k - 1]!;
    const t = l > 0 ? Math.min(1, (s - lengths[k - 1]!) / l) : 1;
    return { x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t };
  }
  const last = path[path.length - 1]!;
  return { x: last.x, y: last.y };
}

/** One point the leader walks to: a point of his path, a checkpoint or a gate the plan put on it. */
export interface FollowWaypoint {
  readonly at: Pt;
  /** Tiles along the path from where the leader starts. */
  readonly along: number;
  /** Its index in the path given (without the start); null: a point the plan put in. */
  readonly src: number | null;
  /** Where the dog is put back, a catch after the leader passed it (null: not a checkpoint). */
  readonly back: Pt | null;
  /** A gate: the stretch just after it that a beat overlooks (its points) and who overlooks it. */
  readonly gate: { readonly stretch: readonly Pt[]; readonly watchers: readonly number[] } | null;
  /** The end of a stretch a beat overlooks: the leader walks to it from the gate at the crossing's pace. */
  readonly hurry: boolean;
}

export interface FollowPlanOptions {
  /** A checkpoint every this many tiles of the path (0: none). */
  readonly every: number;
  /** The dog is put back this far behind a checkpoint, along the path. */
  readonly behind: number;
  /** The path is tried every this many tiles. */
  readonly step: number;
  readonly watchers: readonly Watcher[];
  /** Gates before the stretches a beat overlooks. */
  readonly gates: boolean;
  /** Where the leader, or the dog, may be put (room enough, not hidden): none given, everywhere. */
  readonly fits?: (p: Pt, who: 'leader' | 'dog') => boolean;
}

/**
 * The leader's waypoints: `path[0]` is where he starts (not a waypoint), the others his path's
 * points in order (`src` k - 1), with the checkpoints and gates of the options put in at their
 * place along it. With neither checkpoints nor gates, the path's own points alone, unchanged.
 */
export function planFollow(path: readonly Pt[], o: FollowPlanOptions): FollowWaypoint[] {
  const lengths = pathLengths(path);
  const total = lengths[lengths.length - 1]!;
  const own: FollowWaypoint[] = path.slice(1).map((at, k) => ({ at: { x: at.x, y: at.y }, along: lengths[k + 1]!, src: k, back: null, gate: null, hurry: false }));
  if (o.every <= 0 && !o.gates) return own;
  const n = Math.floor(total / o.step);
  const at = (k: number): Pt => pointAlong(path, lengths, k * o.step);
  const watched = Array.from({ length: n + 1 }, (_, k) => overlookedBy(at(k), o.watchers));
  const backK = (k: number) => Math.max(0, k - Math.round(o.behind / o.step));
  /**
   * A checkpoint can be at sample k: no beat overlooks the leader there, the dog behind him or the
   * way between, and both fit where they are put.
   */
  const safe = (k: number): boolean => {
    for (let j = backK(k); j <= k; j++) if (watched[j]!.length > 0) return false;
    return (o.fits?.(at(k), 'leader') ?? true) && (o.fits?.(at(backK(k)), 'dog') ?? true);
  };
  const extra: FollowWaypoint[] = [];
  const checkpoint = (k: number, gate: FollowWaypoint['gate']): FollowWaypoint => ({ at: at(k), along: k * o.step, src: null, back: at(backK(k)), gate, hurry: false });
  /** Samples taken by the start, a gate or a checkpoint: no checkpoint within half the spacing of one. */
  const taken: number[] = [0];
  const gap = Math.max(1, Math.round(o.every / 2 / o.step));
  // A gate at the edge of every overlooked stretch the leader walks into from free ground, and its
  // end, a step past the stretch, that he hurries to from it.
  if (o.gates) {
    for (let k = 1; k <= n; k++) {
      if (watched[k]!.length === 0 || watched[k - 1]!.length > 0) continue;
      let end = k;
      while (end + 1 <= n && watched[end + 1]!.length > 0) end++;
      const who = [...new Set(watched.slice(k, end + 1).flat())].sort((a, b) => a - b);
      const stretch = Array.from({ length: end - k + 1 }, (_, j) => at(k + j));
      let edge = k - 1;
      while (edge > 0 && !safe(edge)) edge--;
      if (edge > 0) {
        extra.push(checkpoint(edge, { stretch, watchers: who }));
        taken.push(edge);
        const out = Math.min(n, end + 1);
        extra.push({ at: at(out), along: out * o.step, src: null, back: null, gate: null, hurry: true });
      }
    }
  }
  // The checkpoints every `every` tiles, slid back (else forward, less than the spacing) to a safe place.
  if (o.every > 0) {
    const each = Math.round(o.every / o.step);
    for (let c = each; c <= n - gap; c += each) {
      const near = (k: number) => taken.some((t) => Math.abs(t - k) < gap);
      let pick = -1;
      for (let k = c; k > 0 && pick < 0; k--) if (!near(k) && safe(k)) pick = k;
      for (let k = c + 1; k <= Math.min(n - gap, c + each - 1) && pick < 0; k++) if (!near(k) && safe(k)) pick = k;
      if (pick < 0 || near(pick)) continue;
      extra.push(checkpoint(pick, null));
      taken.push(pick);
    }
  }
  // In order along the path; a point the plan put in comes before a path point at the same place.
  return [...own, ...extra].sort((a, b) => a.along - b.along || (a.src === null ? -1 : 0) - (b.src === null ? -1 : 0));
}

/** Whether a watcher has his back to a stretch: every point of it behind him or beyond his reach. */
export function backTurned(at: Pt, facing: Pt, stretch: readonly Pt[], reach: number): boolean {
  return stretch.every((q) => {
    const dx = q.x - at.x;
    const dy = q.y - at.y;
    return Math.hypot(dx, dy) > reach || dx * facing.x + dy * facing.y <= 0;
  });
}

/** A watcher's back, as the leader saw it: turned or not, and since when (Infinity: never seen turning). */
export interface Turn {
  readonly away: boolean;
  readonly awayFor: number;
}

/** The turn after `dt` s more (`away`: his back is turned now). */
export function nextTurn(prev: Turn | undefined, away: boolean, dt: number): Turn {
  if (!prev) return { away, awayFor: Infinity };
  if (!away) return { away: false, awayFor: 0 };
  return { away: true, awayFor: prev.away ? prev.awayFor + dt : 0 };
}

/**
 * Whether the leader, waiting `waited` s at a gate, goes on across it: every watcher of the
 * stretch has his back turned, the last of them at most `fresh` s ago; or he has waited `maxWait` s.
 */
export function gateOpen(turns: readonly Turn[], waited: number, fresh: number, maxWait: number): boolean {
  if (waited >= maxWait) return true;
  return turns.every((t) => t.away && t.awayFor <= fresh);
}

/**
 * The leader at a gate, `dt` s on: whether he goes on now, and the seconds he has waited there with
 * the dog close behind him (`close`). He goes only with the dog close, when `gateOpen` says so. The
 * longest wait counts only the time the dog has stood close since he last came: a dog hanging back
 * further starts it again, else a wait used up while he hung back would send the leader across the
 * moment he came, whatever the guard was doing.
 */
export function atGate(waited: number, turns: readonly Turn[], close: boolean, dt: number, fresh: number, maxWait: number): { go: boolean; waited: number } {
  if (!close) return { go: false, waited: 0 };
  if (gateOpen(turns, waited, fresh, maxWait)) return { go: true, waited };
  return { go: false, waited: waited + dt };
}

/**
 * The last checkpoint the leader has passed (index into the waypoints, -1: none), `reached`
 * waypoints reached so far: the one he stands at counts (a gate he waits at, announced as he
 * reached it, is where a catch puts him back).
 */
export function lastCheckpoint(waypoints: readonly FollowWaypoint[], reached: number): number {
  for (let k = Math.min(reached, waypoints.length) - 1; k >= 0; k--) if (waypoints[k]!.back) return k;
  return -1;
}
