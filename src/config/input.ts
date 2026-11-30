/** Keyboard, joystick, buttons and gestures. */

export const INPUT = {
  /** Virtual joystick radius in logical px. */
  JOYSTICK_RADIUS: 22,
  JOYSTICK_DEADZONE: 0.18,
  /** Fraction of screen width (from the left) where the floating joystick may spawn. */
  JOYSTICK_ZONE: 0.62,
  /** Pending keyboard/touch actions older than this are dropped (s). */
  ACTION_TTL: 0.25,
  /** Max movement (px) for a pointer press/release to count as a tap. */
  TAP_SLOP: 10,
  /**
   * Stick magnitude of keyboard walking: full walking speed, but below the story's "charging"
   * threshold (STORY.PACE.CHARGE_MAG). Holding Shift pushes it to 1 (and runs).
   */
  KEYBOARD_WALK_MAG: 0.8,
  /**
   * Gestures on the right-hand side, over the action buttons (not on them): a swipe up / down
   * (at least SWIPE_MIN px, mostly vertical, within SWIPE_MAX_TIME s) or a double tap (two taps
   * within DOUBLE_TAP_TIME s and DOUBLE_TAP_DIST px). What each one does is a CONTROLS setting.
   */
  SWIPE_MIN: 16,
  SWIPE_MAX_TIME: 0.45,
  /** |dy| must be at least this many times |dx|. */
  SWIPE_RATIO: 1.2,
  DOUBLE_TAP_TIME: 0.32,
  DOUBLE_TAP_DIST: 18,
  /** A press longer than this is not a tap for the double tap. */
  TAP_MAX_TIME: 0.3,
  /** Seconds the gesture's streak and label stay on screen. */
  GESTURE_FLASH: 0.5,
} as const;
