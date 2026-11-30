/** Zampanò's movement and energy. */

export const PLAYER = {
  WALK_SPEED: 4.4,
  RUN_SPEED: 7.5,
  ACCEL: 16,
  DECEL: 20,
  /** Collision radius in tiles. */
  RADIUS: 0.26,
  /** Squash & stretch amount while moving. */
  BOB_AMOUNT: 0.06,
  /** Seconds of standing before the plain costume sits, then alternates sitting and sniffing. */
  IDLE_PHASE_TIME: 3,
  /** Seconds of invulnerability after losing a life. */
  HURT_INVULN: 2,
  /** Distance to a vertical object (tree/pole/bush/fountain) that turns a pee into a marking. */
  MARK_DISTANCE: 1.05,
  /** Distance to a fountain to drink. */
  DRINK_DISTANCE: 1.0,
  /**
   * Bounced off someone who will not let him pass (Jack in a garden gate): the knockback, as a
   * multiple of the running speed, so he is pushed back however fast he walks or runs.
   */
  BOUNCE: 1.5,
  /**
   * Push-out passes of his collision (GameMap.slideCircle): each pushes him out of the walls and
   * solid props he overlaps; a few settle him in an inner corner or a narrow gap.
   */
  COLLISION_PASSES: 4,
} as const;

/**
 * Running (the RUN button, Shift or K held): it spends ENERGY, which comes back while walking or
 * standing. Once empty, Zampanò can't run until the meter is back to MIN_TO_RUN.
 */
export const ENERGY = {
  MAX: 100,
  /** Spent per second of running (100 / 20 = a 5-second sprint from full). */
  DRAIN_RUN: 20,
  /** Recovered per second when standing / walking. */
  RECOVER_IDLE: 24,
  RECOVER_WALK: 13,
  /** After emptying it, the meter must be back to this before running again. */
  MIN_TO_RUN: 35,
  /** Arcade: recovery multiplier while hungry (hunger at or below HUNGER.LOW_WARNING). */
  HUNGRY_RECOVERY: 0.5,
} as const;
