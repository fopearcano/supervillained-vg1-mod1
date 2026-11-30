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
  /** Above this speed (tiles/s) he is moving: walk animation, no resting (`moving`, the idle timer). */
  MOVING_SPEED: 0.25,
  /** The run animation plays above WALK_SPEED x this. */
  RUN_ANIM_RATIO: 1.15,
  /** The slowest walk-cycle rate (x the authored speed), however slowly his legs go. */
  WALK_ANIM_MIN_RATE: 0.6,
  /** Eating or barking on the move keeps the legs going: above this speed (tiles/s), this long (s) into the action. */
  ACTION_LEGS_SPEED: 0.4,
  ACTION_LEGS_AFTER: 0.2,
  /** He turns to where he goes above this speed (tiles/s). */
  FACE_MIN_SPEED: 0.3,
  /**
   * Held back by a wall, he faces the way he slides along it (systems/player/stride.ts), unless
   * he is knocked back faster than this (tiles/s).
   */
  FACE_SLIDE_MAX_KNOCK: 0.5,
  /**
   * Facing hysteresis for the thumb (the joystick only: keys, the autopilot and scripts turn him
   * exactly as before). Near the edge between two facings he keeps his facing until the stick is
   * BAND radians past the edge, measured on the stick's own angle, so a wobbling thumb does not flip
   * the sprite; on the side of an exact diagonal or axis the band stops EXACT_CLEAR short of it, so
   * a stick held on a diagonal still turns him to it (core/math/projection.ts,
   * dirFromGridVectorSticky).
   */
  FACING_HYSTERESIS: { BAND: (6 * Math.PI) / 180, EXACT_CLEAR: (1 * Math.PI) / 180 },
} as const;

/**
 * Running (the RUN button, Shift or K held, or a full push of the stick): it spends ENERGY, which
 * comes back while walking or standing. Once empty, Zampanò can't run until the meter is back to
 * MIN_TO_RUN. The same meter in the Green Zone and in the story's walks. ENERGY's rates are
 * derived from these seconds.
 */
const ENERGY_TIMES = {
  MAX: 100,
  /** Seconds of running from full to empty. */
  SPRINT_TIME: 7,
  /** Seconds of walking from empty to full. */
  RECHARGE_TIME: 3,
  /** Standing still recovers this many times faster than walking (24 to 13 a second, as it was). */
  IDLE_RECOVERY_RATIO: 24 / 13,
} as const;

const ENERGY_RECOVER_WALK = ENERGY_TIMES.MAX / ENERGY_TIMES.RECHARGE_TIME;

export const ENERGY = {
  ...ENERGY_TIMES,
  /** Spent per second of running: 14.3 (100 / 7). */
  DRAIN_RUN: ENERGY_TIMES.MAX / ENERGY_TIMES.SPRINT_TIME,
  /** Recovered per second when standing / walking: 61.5 / 33.3 (full in 1.6 s standing, 3 s walking). */
  RECOVER_IDLE: ENERGY_RECOVER_WALK * ENERGY_TIMES.IDLE_RECOVERY_RATIO,
  RECOVER_WALK: ENERGY_RECOVER_WALK,
  /** After emptying it, the meter must be back to this before running again. */
  MIN_TO_RUN: 35,
  /** Arcade: recovery multiplier while hungry (hunger at or below HUNGER.LOW_WARNING). */
  HUNGRY_RECOVERY: 0.5,
} as const;
