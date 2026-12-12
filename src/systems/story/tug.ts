/**
 * The tug (7.1 rowing the young Alexios along the walls, 7.7 Aleaume's foot at the breach), pure:
 * a pull that grows every second against presses that each win a little back. Meant to be lost
 * (7.1: the shouting sends the boat back; 7.7: Aleaume wriggles free, the deed is his).
 * The game glue: story/minigames/action.ts (TugGame); the screen: ui/minigames/tugView.ts.
 */

/** The numbers (STORY.TUG). */
export interface TugConfig {
  readonly BASE: number;
  readonly GROW: number;
  readonly PULL: number;
  readonly MIN: number;
}

export interface TugState {
  /** Seconds since it started. */
  t: number;
  /** How far the friend has pulled away (1: free, the game lost; down to MIN held back). */
  pos: number;
  /** When the last press was (s; -1: none yet). */
  lastPull: number;
}

export function newTug(): TugState {
  return { t: 0, pos: 0, lastPull: -1 };
}

/** One step with `pulls` presses: the pull against him grows (BASE + GROW a second), each press wins PULL back. */
export function stepTug(s: TugState, pulls: number, dt: number, cfg: TugConfig): void {
  s.t += dt;
  const force = cfg.BASE + s.t * cfg.GROW;
  s.pos += force * dt - pulls * cfg.PULL;
  s.pos = Math.max(cfg.MIN, Math.min(1, s.pos));
  if (pulls) s.lastPull = s.t;
}

export function tugLost(s: TugState): boolean {
  return s.pos >= 1;
}
