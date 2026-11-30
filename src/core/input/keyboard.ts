import { INPUT } from '../../config';
import type { Action } from './types';

/** What a key press drives: the action queue. Input satisfies it. */
export interface KeySink {
  trigger(action: Action): void;
}

const KEY_ACTIONS: Record<string, Action[]> = {
  Space: ['pee', 'confirm'],
  Enter: ['confirm'],
  NumpadEnter: ['confirm'],
  KeyJ: ['action'],
  KeyX: ['action'],
  KeyB: ['bark'],
  KeyU: ['strike'],
  KeyI: ['guard'],
  KeyQ: ['switch'],
  Tab: ['switch'],
  KeyK: ['run'],
  Escape: ['menu', 'back'],
  KeyP: ['menu'],
  ArrowUp: ['up'],
  KeyW: ['up'],
  ArrowDown: ['down'],
  KeyS: ['down'],
  ArrowLeft: ['left'],
  KeyA: ['left'],
  ArrowRight: ['right'],
  KeyD: ['right'],
};

/** The keyboard: the keys held down, the actions a press queues (KEY_ACTIONS), the arrows / WASD as a stick. */
export class KeyboardDevice {
  /** The keys held down (KeyboardEvent.code). */
  readonly keys = new Set<string>();

  private readonly sink: KeySink;

  constructor(sink: KeySink) {
    this.sink = sink;
  }

  onKey(e: KeyboardEvent, down: boolean): void {
    const code = e.code;
    if (code.startsWith('Arrow') || code === 'Space' || code === 'Tab') e.preventDefault();
    if (down) {
      if (!e.repeat) for (const a of KEY_ACTIONS[code] ?? []) this.sink.trigger(a);
      this.keys.add(code);
    } else {
      this.keys.delete(code);
    }
  }

  /** The keyboard movement vector into `move`; false (and `move` untouched) when no direction key is down. */
  vector(move: { x: number; y: number }): boolean {
    let kx = 0;
    let ky = 0;
    if (this.keys.has('ArrowLeft') || this.keys.has('KeyA')) kx -= 1;
    if (this.keys.has('ArrowRight') || this.keys.has('KeyD')) kx += 1;
    if (this.keys.has('ArrowUp') || this.keys.has('KeyW')) ky -= 1;
    if (this.keys.has('ArrowDown') || this.keys.has('KeyS')) ky += 1;
    if (kx !== 0 || ky !== 0) {
      const len = Math.hypot(kx, ky);
      const mag = this.keys.has('ShiftLeft') || this.keys.has('ShiftRight') ? 1 : INPUT.KEYBOARD_WALK_MAG;
      move.x = (kx / len) * mag;
      move.y = (ky / len) * mag;
      return true;
    }
    return false;
  }

  /** Every key up (the window lost the focus). */
  release(): void {
    this.keys.clear();
  }
}
