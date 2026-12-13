/**
 * 4.2, easing a skiff of hay and water alongside a horse transport (an invented connective scene),
 * pure: every stroke brings it closer, strokes too close together slosh water in, and a full boat
 * swamps (part of the way lost, and a while bailing before a stroke counts again). It cannot be
 * lost; a crossing that swamped earns less (its tally: `swamps`). The game glue:
 * story/minigames/action.ts (BoatGame); the screen: ui/minigames/boatView.ts.
 */

/** The numbers (STORY.BOAT, with OPTIONS > DIFFICULTY applied: boatConfig). */
export interface BoatConfig {
  readonly STROKE: number;
  readonly MIN_GAP: number;
  readonly SPLASH: number;
  readonly DRAIN: number;
  readonly SWAMP_LOSS: number;
  readonly SWAMP_TIME: number;
}

/** The tuned numbers with a difficulty's splash factor: less water a stroke too soon (squire), more (crusader). */
export function boatConfig(base: BoatConfig, splash: number): BoatConfig {
  return { ...base, SPLASH: base.SPLASH * splash };
}

export interface BoatState {
  /** Seconds since it started. */
  t: number;
  /** The way to the transport (0..1: alongside). */
  progress: number;
  /** The water in the boat (0..1: it swamps). */
  water: number;
  /** When the last stroke was (s). */
  lastStroke: number;
  /** Seconds of bailing left after a swamp (strokes do not count meanwhile). */
  swampedT: number;
  /** Times it swamped: the crossing's tally (more than STORY.BOAT.CLEAN is a rough crossing: BoatGame.tally). */
  swamps: number;
}

export function newBoat(): BoatState {
  return { t: 0, progress: 0, water: 0, lastStroke: -9, swampedT: 0, swamps: 0 };
}

/** stroke: closer; splash: too soon, water in; swamped: a full boat; afloat: bailed out, strokes count again. */
export type BoatEvent = 'stroke' | 'splash' | 'swamped' | 'afloat';

/** One step with `strokes` presses (several in one step count once). Returns what happened. */
export function stepBoat(s: BoatState, strokes: number, dt: number, cfg: BoatConfig): BoatEvent[] {
  const events: BoatEvent[] = [];
  s.t += dt;
  const bailing = s.swampedT > 0;
  s.swampedT -= dt;
  if (bailing && s.swampedT <= 0) events.push('afloat');
  if (strokes > 0 && s.swampedT <= 0) {
    if (s.t - s.lastStroke < cfg.MIN_GAP) {
      s.water += cfg.SPLASH;
      events.push('splash');
    } else {
      s.progress = Math.min(1, s.progress + cfg.STROKE);
      events.push('stroke');
    }
    s.lastStroke = s.t;
  }
  s.water = Math.max(0, s.water - cfg.DRAIN * dt);
  if (s.water >= 1) {
    s.water = 0;
    s.progress = Math.max(0, s.progress - cfg.SWAMP_LOSS);
    s.swampedT = cfg.SWAMP_TIME;
    s.swamps++;
    events.push('swamped');
  }
  return events;
}

export function boatWon(s: BoatState): boolean {
  return s.progress >= 1;
}

/** A stroke now would count (not bailing, and MIN_GAP since the last one): the board shows the oar ready. */
export function boatReady(s: BoatState, cfg: BoatConfig): boolean {
  return s.swampedT <= 0 && s.t - s.lastStroke >= cfg.MIN_GAP;
}

/** The water to draw: while bailing, what is left of the boatful being bailed out; else the water in it. */
export function boatWaterShown(s: BoatState, cfg: BoatConfig): number {
  return s.swampedT > 0 ? s.swampedT / cfg.SWAMP_TIME : s.water;
}
