/**
 * 7.9, the sacks, pure. In the burned quarter, looters run for the ships with sacks along the
 * streets (their paths, door to quay: level data in content/campaign/chapters/ch7.ts), one every
 * EVERY s, never more than AT_ONCE at a time, each from the door nearest Zampanò but not on top of
 * him. A touch, a bark or a swing makes one drop his sack, and run on empty-handed; Zampanò picks
 * it up and carries it, slowly, to the common pile or to one of the posts. A runner who reaches
 * the quay gets away with his. The game glue (actors, props, the label, the pilot):
 * story/walk/sackRace.ts; the numbers: STORY.SACKS. ADAPTATION: the oath to bring everything in
 * (Clari 68), the things kept back (Villehardouin pp. 65-66), played as a chase.
 *
 * The runners move as actors (straight segments, the map's collision); the glue copies their
 * positions into the sacks before each step, and moves a runner on to the next point of his path.
 */

export interface SackConfig {
  readonly RUNS: number;
  readonly FIRST: number;
  readonly EVERY: number;
  readonly AT_ONCE: number;
  readonly MIN_START: number;
  readonly SPEED: number;
  readonly SPRINT: number;
  readonly SPRINT_TIME: number;
  readonly SPRINT_NEAR: number;
  readonly TOUCH: number;
  readonly BARK_RANGE: number;
  readonly SWORD_RANGE: number;
  readonly PICKUP: number;
  readonly CARRY_SPEED: number;
  readonly DELIVER: number;
  readonly REPICK: number;
  readonly GOOD: number;
  readonly PILOT_CHASE: number;
  readonly PILOT_LEAD: number;
}

export interface Pt {
  x: number;
  y: number;
}

/** Running (a looter has it), lying in the street, carried by him, declared at a post, got away. */
export type SackWhere = 'running' | 'lying' | 'carried' | 'declared' | 'lost';

export interface Sack {
  /** Which run (0, 1...): who runs it and what he says are level data by run. */
  run: number;
  /** Which path the runner takes. */
  path: number;
  where: SackWhere;
  x: number;
  y: number;
  /** The runner's sprint: seconds left of it, and whether he has had it (once each). */
  sprintLeft: number;
  sprinted: boolean;
}

export interface SackRaceState {
  /** The race's clock (s). */
  t: number;
  /** When the next run starts (it waits for a free slot past it). */
  next: number;
  started: number;
  /** The last run's path (-1: none yet): two runs never take the same one in a row. */
  last: number;
  sacks: Sack[];
  /** After a fall, seconds before a sack can be picked up again. */
  lock: number;
  declared: number;
  lost: number;
}

export type SackEvent =
  | { kind: 'start'; sack: Sack }
  | { kind: 'sprint'; sack: Sack }
  | { kind: 'stopped'; sack: Sack; by: 'touch' | 'bark' | 'sword' }
  | { kind: 'picked'; sack: Sack }
  | { kind: 'declared'; sack: Sack; post: number }
  | { kind: 'lost'; sack: Sack }
  | { kind: 'fell'; sack: Sack };

export function newSackRace(cfg: SackConfig): SackRaceState {
  return { t: 0, next: cfg.FIRST, started: 0, last: -1, sacks: [], lock: 0, declared: 0, lost: 0 };
}

const dist = (a: Pt, b: Pt): number => Math.hypot(a.x - b.x, a.y - b.y);

/**
 * The path for the next run: the one whose door is nearest him, at least `minStart` away and not
 * the last one taken; if every door is too near, the farthest (not the last, when there is another).
 */
export function choosePath(starts: readonly Pt[], me: Pt, last: number, minStart: number): number {
  let best = -1;
  let bd = Infinity;
  for (let k = 0; k < starts.length; k++) {
    if (k === last && starts.length > 1) continue;
    const d = dist(starts[k]!, me);
    if (d >= minStart && d < bd) [best, bd] = [k, d];
  }
  if (best >= 0) return best;
  let far = -Infinity;
  for (let k = 0; k < starts.length; k++) {
    if (k === last && starts.length > 1) continue;
    const d = dist(starts[k]!, me);
    if (d > far) [best, far] = [k, d];
  }
  return best;
}

export function runningCount(s: SackRaceState): number {
  return s.sacks.filter((k) => k.where === 'running').length;
}

export function carriedSack(s: SackRaceState): Sack | null {
  return s.sacks.find((k) => k.where === 'carried') ?? null;
}

/** How fast a runner goes now (tiles/s). */
export function runnerSpeed(k: Sack, cfg: SackConfig): number {
  return k.sprintLeft > 0 ? cfg.SPRINT : cfg.SPEED;
}

/**
 * One step: the clock and a new run, the runners' sprints, a touch, a sack picked up, a sack
 * carried to a post. `me`: where he stands; `starts`: each path's door; `posts`: the pile and the
 * posts. Runners' positions are the glue's (copied in before the step).
 */
export function stepSackRace(s: SackRaceState, me: Pt, starts: readonly Pt[], posts: readonly Pt[], dt: number, cfg: SackConfig): SackEvent[] {
  const ev: SackEvent[] = [];
  s.t += dt;
  s.lock = Math.max(0, s.lock - dt);
  if (s.started < cfg.RUNS && s.t >= s.next && runningCount(s) < cfg.AT_ONCE && starts.length) {
    const path = choosePath(starts, me, s.last, cfg.MIN_START);
    const at = starts[path]!;
    const sack: Sack = { run: s.started, path, where: 'running', x: at.x, y: at.y, sprintLeft: 0, sprinted: false };
    s.sacks.push(sack);
    s.started++;
    s.last = path;
    s.next = s.t + cfg.EVERY;
    ev.push({ kind: 'start', sack });
  }
  for (const k of s.sacks) {
    if (k.where !== 'running') continue;
    const d = dist(k, me);
    k.sprintLeft = Math.max(0, k.sprintLeft - dt);
    if (!k.sprinted && d < cfg.SPRINT_NEAR) {
      k.sprinted = true;
      k.sprintLeft = cfg.SPRINT_TIME;
      ev.push({ kind: 'sprint', sack: k });
    }
    if (d < cfg.TOUCH) {
      k.where = 'lying';
      ev.push({ kind: 'stopped', sack: k, by: 'touch' });
    }
  }
  let held = carriedSack(s);
  if (!held && s.lock <= 0) {
    let best: Sack | null = null;
    for (const k of s.sacks) if (k.where === 'lying' && dist(k, me) <= cfg.PICKUP && (!best || dist(k, me) < dist(best, me))) best = k;
    if (best) {
      best.where = 'carried';
      held = best;
      ev.push({ kind: 'picked', sack: best });
    }
  }
  if (held) {
    held.x = me.x;
    held.y = me.y;
    for (let p = 0; p < posts.length; p++) {
      if (dist(posts[p]!, me) > cfg.DELIVER) continue;
      held.where = 'declared';
      s.declared++;
      ev.push({ kind: 'declared', sack: held, post: p });
      break;
    }
  }
  return ev;
}

/** A bark or a swing: every runner within its reach drops his sack. */
export function blowAt(s: SackRaceState, me: Pt, kind: 'bark' | 'sword', cfg: SackConfig): SackEvent[] {
  const reach = kind === 'bark' ? cfg.BARK_RANGE : cfg.SWORD_RANGE;
  const ev: SackEvent[] = [];
  for (const k of s.sacks) {
    if (k.where !== 'running' || dist(k, me) > reach) continue;
    k.where = 'lying';
    ev.push({ kind: 'stopped', sack: k, by: kind });
  }
  return ev;
}

/** A runner reached the quay with his sack: it got away. */
export function escaped(s: SackRaceState, k: Sack): SackEvent[] {
  if (k.where !== 'running') return [];
  k.where = 'lost';
  s.lost++;
  return [{ kind: 'lost', sack: k }];
}

/** Knocked down: the sack he carries lies where he fell, not to be picked up for REPICK s. */
export function fall(s: SackRaceState, me: Pt, cfg: SackConfig): SackEvent[] {
  const k = carriedSack(s);
  if (!k) return [];
  k.where = 'lying';
  k.x = me.x;
  k.y = me.y;
  s.lock = cfg.REPICK;
  return [{ kind: 'fell', sack: k }];
}

/** Every run started, and every sack declared or got away. */
export function sackRaceDone(s: SackRaceState, cfg: SackConfig): boolean {
  return s.started >= cfg.RUNS && s.sacks.every((k) => k.where === 'declared' || k.where === 'lost');
}

/** The oath kept: GOOD sacks or more declared. */
export function oathKept(s: SackRaceState, cfg: SackConfig): boolean {
  return s.declared >= cfg.GOOD;
}

export interface SackAim {
  target: Pt;
  /** Bark now (a runner in reach). */
  act: boolean;
  run: boolean;
}

/**
 * Autopilot: carrying, to the nearest post; a sack lying in the street, to it; a runner within
 * `chase`, to where he will be PILOT_LEAD s on (`ahead`: his position then), barking when he is
 * within reach; otherwise nothing (the errand's own business).
 */
export function pilotAim(s: SackRaceState, me: Pt, posts: readonly Pt[], ahead: (k: Sack) => Pt, chase: number, cfg: SackConfig): SackAim | null {
  const nearest = <T extends Pt>(xs: readonly T[]): T | null => {
    let best: T | null = null;
    for (const x of xs) if (!best || dist(x, me) < dist(best, me)) best = x;
    return best;
  };
  if (carriedSack(s)) {
    const p = nearest(posts);
    return p ? { target: { x: p.x, y: p.y }, act: false, run: false } : null;
  }
  const lying = nearest(s.sacks.filter((k) => k.where === 'lying'));
  if (lying) return { target: { x: lying.x, y: lying.y }, act: false, run: true };
  const runner = nearest(s.sacks.filter((k) => k.where === 'running' && dist(k, me) <= chase));
  if (!runner) return null;
  return { target: ahead(runner), act: dist(runner, me) <= cfg.BARK_RANGE * 0.9, run: true };
}
