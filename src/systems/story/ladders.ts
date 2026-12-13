/**
 * 5.2, the assault on Zara by ladder (the ladder and the stones are ADAPTATION): the rules of the
 * siege ladders, pure. Three ladders against the wall; Zampanò climbs one rung a press, at most one
 * every CLIMB_GAP s (a press made sooner is kept for when the gap ends: one at most, none during a
 * hit), changes ladder, and the stones thrown down from the parapet slide him down whole rungs. The
 * stones come faster higher up (SPAWN at the foot to SPAWN_TOP at the top). Heights are in rungs
 * (rung 0 at the ladder's foot), never in screen px, and the rules read nothing of the board: a
 * stone starts FALL_FROM rungs over him on every screen and rung, because no layout shows more than
 * FALL_FROM - CLEAR rungs over him (ui/minigames/sideways.ts, LADDER_ROOM), so it takes as long to
 * reach him upright as held sideways, low or high on the wall, and a phone turned mid-climb moves
 * nothing. It cannot be lost; the stones taken are its measure (`hits`: LaddersGame.tally).
 * The game glue: story/minigames/action.ts (LaddersGame); the screen: ui/minigames/laddersView.ts.
 */

/** The ladders against the wall (lanes 0..LADDER_LANES - 1, left to right; he starts on the middle one). */
export const LADDER_LANES = 3;

/** The numbers (STORY.LADDERS, with OPTIONS > DIFFICULTY applied: laddersConfig). */
export interface LaddersConfig {
  readonly FIRST_SPAWN: number;
  /** Seconds between stones at the ladder's foot... */
  readonly SPAWN: number;
  /** ...and at the top (laddersSpawnGap). */
  readonly SPAWN_TOP: number;
  readonly SPAWN_LO: number;
  readonly SPAWN_SPAN: number;
  readonly CLIMB_GAP: number;
  readonly WARN: number;
  readonly FALL_FROM: number;
  readonly STONE_SPEED: number;
  readonly HIT_ABOVE: number;
  readonly HIT_REACH: number;
  readonly HIT_TIME: number;
  readonly SLIDE_TIME: number;
  readonly SLIDE_RUNGS: number;
  /** The most stones a clean climb takes (LaddersGame.tally). */
  readonly CLEAN: number;
}

/** The tuned numbers with a difficulty's spawn factor: the first stone and every next one later (squire) or sooner (crusader). */
export function laddersConfig(base: LaddersConfig, spawn: number): LaddersConfig {
  return { ...base, FIRST_SPAWN: base.FIRST_SPAWN * spawn, SPAWN: base.SPAWN * spawn, SPAWN_TOP: base.SPAWN_TOP * spawn };
}

/** A stone coming down a ladder. */
export interface Stone {
  lane: number;
  /** Its height on the wall (rungs). */
  r: number;
  /** Seconds it still waits on the parapet (its warning blinks over the ladder) before it falls. */
  warn: number;
}

export interface LaddersState {
  /** The rungs to the top. */
  readonly rungs: number;
  lane: number;
  /** The rungs climbed: always whole. */
  rung: number;
  /** Seconds left of a slide after a hit, and the rung it started from (he is drawn on the way down). */
  slide: number;
  slideFrom: number;
  /** Seconds he cannot be hit (or climb) after a hit. */
  hitT: number;
  /** Seconds before he can climb the next rung. */
  climbT: number;
  /** A press made before CLIMB_GAP ran out, kept for when it does (one at most; a hit drops it). */
  queued: boolean;
  /** Seconds to the next stone. */
  spawnT: number;
  stones: Stone[];
  /** The stones taken this climb (the rewards' measure: LaddersGame.tally). */
  hits: number;
}

export function newLadders(rungs: number, cfg: LaddersConfig): LaddersState {
  return { rungs, lane: 1, rung: 0, slide: 0, slideFrom: 0, hitT: 0, climbT: 0, queued: false, spawnT: cfg.FIRST_SPAWN, stones: [], hits: 0 };
}

/** Where he is on the ladder (rungs): his rung, or on the way down from where a stone hit him. */
export function laddersHeight(s: LaddersState, cfg: LaddersConfig): number {
  return s.slide > 0 ? s.rung + (s.slideFrom - s.rung) * (s.slide / cfg.SLIDE_TIME) : s.rung;
}

/**
 * The seconds between stones while he is on rung `s.rung`: SPAWN at the foot to SPAWN_TOP at the top,
 * in step with the whole rungs climbed (a stone that drops him brings them a little slower again).
 */
export function laddersSpawnGap(s: LaddersState, cfg: LaddersConfig): number {
  return cfg.SPAWN + (cfg.SPAWN_TOP - cfg.SPAWN) * Math.min(1, s.rung / s.rungs);
}

/** What the player did this step (the rules take nothing from the board). */
export interface LaddersInput {
  climb: boolean;
  /** Ladders to move over: negative to the left, positive to the right. */
  moves: number;
}

export type LaddersEvent = 'climb' | 'hit';

/** One step: his presses, the stones that come and fall, a hit. Returns what happened (for sounds and notices). */
export function stepLadders(s: LaddersState, input: LaddersInput, dt: number, rnd: () => number, cfg: LaddersConfig): LaddersEvent[] {
  const events: LaddersEvent[] = [];
  // Where he was before this step: a climb lifts him a whole rung, more than a stone's reach, so a
  // stone is checked over the whole way it and he went this step (he never climbs through one).
  const was = laddersHeight(s, cfg);
  if (input.moves) s.lane = Math.max(0, Math.min(LADDER_LANES - 1, s.lane + input.moves));
  s.climbT -= dt;
  // A press counts when he can climb at all (not while a hit reels him); one made before CLIMB_GAP
  // ran out waits for it, so a thumb faster than the pace climbs at the pace, never slower.
  if (input.climb && s.hitT <= 0 && s.slide <= 0) s.queued = true;
  if (s.queued && s.hitT <= 0 && s.slide <= 0 && s.climbT <= 0) {
    s.climbT = cfg.CLIMB_GAP;
    s.rung++;
    s.queued = false;
    events.push('climb');
  }
  if (s.slide > 0) s.slide = Math.max(0, s.slide - dt);
  s.hitT -= dt;
  const height = laddersHeight(s, cfg);

  s.spawnT -= dt;
  if (s.spawnT <= 0) {
    s.spawnT = laddersSpawnGap(s, cfg) * (cfg.SPAWN_LO + rnd() * cfg.SPAWN_SPAN);
    s.stones.push({ lane: Math.floor(rnd() * LADDER_LANES), r: height + cfg.FALL_FROM, warn: cfg.WARN });
  }
  for (let k = s.stones.length - 1; k >= 0; k--) {
    const f = s.stones[k]!;
    if (f.warn > 0) {
      f.warn -= dt;
      continue;
    }
    // How far it is over the place it hits him (HIT_ABOVE over his rung), before and after this step.
    const before = f.r - was - cfg.HIT_ABOVE;
    f.r -= dt * cfg.STONE_SPEED;
    const after = f.r - height - cfg.HIT_ABOVE;
    if (f.lane === s.lane && s.hitT <= 0 && Math.min(before, after) < cfg.HIT_REACH && Math.max(before, after) > -cfg.HIT_REACH) {
      // Hit: down SLIDE_RUNGS whole rungs (drawn sliding over SLIDE_TIME), so he stands on a rung again.
      s.hitT = cfg.HIT_TIME;
      s.slideFrom = height;
      s.rung = Math.max(0, s.rung - cfg.SLIDE_RUNGS);
      s.slide = cfg.SLIDE_TIME;
      s.hits++;
      s.queued = false;
      events.push('hit');
      s.stones.splice(k, 1);
      continue;
    }
    // A stone that missed falls on as far below him as it came from, off every board, and is gone.
    if (f.r < height - cfg.FALL_FROM) s.stones.splice(k, 1);
  }
  return events;
}

export function laddersWon(s: LaddersState): boolean {
  return s.rung >= s.rungs;
}
