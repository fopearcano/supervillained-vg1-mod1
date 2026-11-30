/** The input vocabulary: actions, gestures, the on-screen buttons, the joystick, taps. */

/**
 * - `action`: the round action button (J / X): BARK in the Green Zone; in the story whatever its
 *   mode is (the scene's own action, BARK, SWORD or SHIELD; see StoryScene.actionMode).
 * - `bark`, `strike` (sword), `guard` (shield): those three directly (B, U, I).
 * - `switch`: the next mode of the action button (Q / Tab, the small switcher button).
 */
export type Action =
  | 'pee'
  | 'action'
  | 'bark'
  | 'strike'
  | 'guard'
  | 'switch'
  | 'run'
  | 'menu'
  | 'confirm'
  | 'back'
  | 'up'
  | 'down'
  | 'left'
  | 'right';

export type Gesture = 'swipeUp' | 'swipeDown' | 'doubleTap';

/** What a gesture does: an action, or 'runToggle' (RUN on / off). */
export type GestureAction = Action | 'runToggle' | null;

export interface GestureEvent {
  kind: Gesture;
  /** Where it happened (logical px): the start of a swipe, the second tap. */
  x: number;
  y: number;
  /** Increases with every gesture (so a view can tell a new one from the last). */
  seq: number;
}

export interface VirtualButton {
  id: string;
  action: Action;
  /** Circle hit area in logical px. */
  x: number;
  y: number;
  r: number;
  enabled: boolean;
  /** Visual pressed state (held). */
  pressed: boolean;
}

export interface JoystickState {
  active: boolean;
  baseX: number;
  baseY: number;
  knobX: number;
  knobY: number;
}

export interface Tap {
  x: number;
  y: number;
}

/** A rectangle of the screen in logical px: where the joystick may appear, where gestures are read. */
export interface Zone {
  readonly x: number;
  readonly y: number;
  readonly w: number;
  readonly h: number;
}
