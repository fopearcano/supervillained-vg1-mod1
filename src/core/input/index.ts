/**
 * Unified input (keyboard + mouse + multi-touch), behind one path: '../core/input'.
 * - types.ts: the vocabulary (actions, gestures, buttons, the joystick, taps);
 * - gestures.ts: the right-hand gesture rules (pure);
 * - keyboard.ts and pointer.ts: the devices, which read the DOM events;
 * - input.ts: Input, the queue and the state the game reads.
 */
export type { Action, Gesture, GestureAction, GestureEvent, VirtualButton, JoystickState, Tap } from './types';
export { bindingAction, classifySwipe, isDoubleTap } from './gestures';
export { Input } from './input';
export { joystickPush } from './pointer';
