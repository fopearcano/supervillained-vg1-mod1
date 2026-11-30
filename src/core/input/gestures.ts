import { INPUT } from '../../config';
import type { GestureBinding } from '../state/settings';
import type { GestureAction } from './types';

/** The right-hand gestures: what a CONTROLS setting stands for, and the swipe and double-tap rules. Pure (tested). */

/** The input action a gesture setting stands for. */
export function bindingAction(b: GestureBinding): GestureAction {
  switch (b) {
    case 'off':
      return null;
    case 'action':
      return 'action';
    case 'bark':
      return 'bark';
    case 'sword':
      return 'strike';
    case 'shield':
      return 'guard';
    case 'switch':
      return 'switch';
    case 'run':
      return 'runToggle';
  }
}

/** A swipe? Mostly vertical, long enough and quick enough. Pure (tested). */
export function classifySwipe(dx: number, dy: number, seconds: number): 'swipeUp' | 'swipeDown' | null {
  if (seconds > INPUT.SWIPE_MAX_TIME) return null;
  if (Math.abs(dy) < INPUT.SWIPE_MIN) return null;
  if (Math.abs(dy) < Math.abs(dx) * INPUT.SWIPE_RATIO) return null;
  return dy < 0 ? 'swipeUp' : 'swipeDown';
}

/** Is a press at (x, y, time) the second tap of a double tap after `prev` (the last tap)? Pure (tested). */
export function isDoubleTap(prev: { x: number; y: number; at: number } | null, x: number, y: number, at: number): boolean {
  if (!prev) return false;
  const dt = at - prev.at;
  return dt >= 0 && dt <= INPUT.DOUBLE_TAP_TIME && Math.hypot(x - prev.x, y - prev.y) <= INPUT.DOUBLE_TAP_DIST;
}
