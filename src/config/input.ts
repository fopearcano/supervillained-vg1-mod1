/** Keyboard, joystick, buttons and gestures. */

export const INPUT = {
  /** Virtual joystick radius in logical px. */
  JOYSTICK_RADIUS: 22,
  JOYSTICK_DEADZONE: 0.18,
  /**
   * CONTROLS > RUN: PUSH STICK (the default): he runs while the thumb pushes the joystick at least
   * this fraction of JOYSTICK_RADIUS from its base (about 18 of 22 px): a light push walks, a full
   * push (to the rim; the base follows a thumb dragged farther) runs. He walks at full speed from
   * about 0.63 (the dead zone, then PLAYER.WALK_SPEED at a 0.55 stick), so between the two he
   * walks at full speed without running.
   */
  STICK_RUN_AT: 0.8,
  /** Fraction of screen width (from the left) where the floating joystick may spawn. */
  JOYSTICK_ZONE: 0.62,
  /**
   * The resting joystick: on a touch device, while no thumb is down, a faint ring and knob where
   * the thumb usually lands (INSET_X from the screen's outer edge on the joystick's side, INSET_Y
   * above the bottom), so a new player sees where to put it. It takes no taps.
   */
  GHOST_JOYSTICK: { ALPHA: 0.3, INSET_X: 58, INSET_Y: 96 },
  /**
   * Held sideways (OPTIONS > LANDSCAPE; ui/touch/touchLayout.ts): the joystick takes the outer JOY
   * of the width on its side, the gestures the outer GESTURE on the buttons' side; the strip
   * between them (where he walks) only takes taps.
   */
  LANDSCAPE_ZONES: { JOY: 0.42, GESTURE: 0.42 },
  /** Held sideways: the resting joystick, INSET_X from the outer edge and INSET_Y above the bottom (the left thumb's place). */
  LANDSCAPE_GHOST: { INSET_X: 64, INSET_Y: 68 },
  /** Pending keyboard/touch actions older than this are dropped (s). */
  ACTION_TTL: 0.25,
  /** Max movement (px) for a pointer press/release to count as a tap. */
  TAP_SLOP: 10,
  /**
   * How far beside (X) and above or below (Y) a button a tap still lands on it (px): a menu's
   * rows and the dialogue's choices alike (ui/widgets/pickList.ts, tapHit). Where two buttons
   * are closer than twice that, their margins overlap: the tap goes to the nearer one.
   */
  TAP_MARGIN: { X: 4, Y: 3 },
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
