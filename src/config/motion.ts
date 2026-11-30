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
