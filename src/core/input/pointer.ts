import { INPUT } from '../../config';
import { classifySwipe, isDoubleTap } from './gestures';
import type { Action, Gesture, JoystickState, VirtualButton, Zone } from './types';

/**
 * What the pointer device reads and drives on Input (Input satisfies it): the on-screen buttons
 * (their Map order is the hit priority), the zones the scene's touch layout sets, the joystick
 * state the views read, and the action queue, the gestures, the RUN latch and the taps.
 */
export interface PointerHost {
  /** Set once a finger or a stylus is seen. */
  usingTouch: boolean;
  readonly buttons: ReadonlyMap<string, VirtualButton>;
  readonly joystick: JoystickState;
  readonly joystickZone: Zone;
  readonly joystickEnabled: boolean;
  readonly gestureZone: Zone;
  readonly gesturesEnabled: boolean;
  trigger(action: Action): void;
  /** The RUN button went down. */
  pressRunButton(): void;
  fireGesture(kind: Gesture, x: number, y: number): void;
  /** A finger went down on no button, stick or gesture zone: a press (the action mini-games act on it). */
  pushPress(x: number, y: number): void;
  /** That finger came up without much movement: a tap (menus, dialogue, the word games pick on it). */
  pushRelease(x: number, y: number): void;
}

interface PointerTrack {
  kind: 'button' | 'joystick' | 'tap' | 'gesture';
  buttonId?: string;
  startX: number;
  startY: number;
  x: number;
  y: number;
  /** Seconds (event clock) when it went down. */
  startAt: number;
  /** A gesture pointer that already fired (a swipe, or the second tap of a double tap). */
  fired?: boolean;
}

/**
 * Mouse and multi-touch: a press goes to the first enabled button under it (in the order of
 * `buttons`), else to the gesture zone, else to the joystick zone (the floating joystick), else it
 * may become a tap.
 */
export class PointerDevice {
  /** Client px (the canvas) to logical px; set by Input.attach. */
  toLogical: (cx: number, cy: number) => { x: number; y: number } = (x, y) => ({ x, y });

  private readonly host: PointerHost;
  private readonly pointers = new Map<number, PointerTrack>();
  private joystickPointer: number | null = null;
  /** The last tap in the gesture zone (for the double tap), event clock. */
  private lastTap: { x: number; y: number; at: number } | null = null;

  constructor(host: PointerHost) {
    this.host = host;
  }

  /** Forget the last tap, so the next one cannot complete a double tap (scene changes). */
  forgetTap(): void {
    this.lastTap = null;
  }

  private inGestureZone(x: number, y: number): boolean {
    const z = this.host.gestureZone;
    return this.host.gesturesEnabled && x >= z.x && x <= z.x + z.w && y >= z.y && y <= z.y + z.h;
  }

  onPointerDown(e: PointerEvent): void {
    e.preventDefault();
    // A stylus on a phone plays with the on-screen buttons too: touch hints for it as well.
    if (e.pointerType === 'touch' || e.pointerType === 'pen') this.host.usingTouch = true;
    const p = this.toLogical(e.clientX, e.clientY);
    const at = e.timeStamp / 1000;
    try {
      (e.target as HTMLElement).setPointerCapture(e.pointerId);
    } catch {
      /* ignore */
    }
    for (const b of this.host.buttons.values()) {
      if (!b.enabled) continue;
      if (Math.hypot(p.x - b.x, p.y - b.y) <= b.r) {
        b.pressed = true;
        // Toggle mode: a tap on RUN switches running on or off; hold mode: held (runHeld). (No RUN button in the stick mode.)
        if (b.action === 'run') this.host.pressRunButton();
        this.host.trigger(b.action);
        this.pointers.set(e.pointerId, { kind: 'button', buttonId: b.id, startX: p.x, startY: p.y, x: p.x, y: p.y, startAt: at });
        return;
      }
    }
    // Right-hand side, over the buttons: gestures (the second tap of a double tap fires on press).
    if (this.inGestureZone(p.x, p.y)) {
      const second = isDoubleTap(this.lastTap, p.x, p.y, at);
      if (second) {
        this.lastTap = null;
        this.host.fireGesture('doubleTap', p.x, p.y);
      }
      this.pointers.set(e.pointerId, { kind: 'gesture', startX: p.x, startY: p.y, x: p.x, y: p.y, startAt: at, fired: second });
      return;
    }
    const z = this.host.joystickZone;
    if (
      this.host.joystickEnabled &&
      this.joystickPointer === null &&
      p.x >= z.x &&
      p.x <= z.x + z.w &&
      p.y >= z.y &&
      p.y <= z.y + z.h
    ) {
      this.joystickPointer = e.pointerId;
      Object.assign(this.host.joystick, { active: true, baseX: p.x, baseY: p.y, knobX: p.x, knobY: p.y });
      this.pointers.set(e.pointerId, { kind: 'joystick', startX: p.x, startY: p.y, x: p.x, y: p.y, startAt: at });
      return;
    }
    this.pointers.set(e.pointerId, { kind: 'tap', startX: p.x, startY: p.y, x: p.x, y: p.y, startAt: at });
    this.host.pushPress(p.x, p.y);
  }

  onPointerMove(e: PointerEvent): void {
    const t = this.pointers.get(e.pointerId);
    if (!t) return;
    const p = this.toLogical(e.clientX, e.clientY);
    t.x = p.x;
    t.y = p.y;
    if (t.kind === 'gesture' && !t.fired) {
      // A swipe fires as soon as it is one (no waiting for the finger to lift).
      const swipe = classifySwipe(p.x - t.startX, p.y - t.startY, e.timeStamp / 1000 - t.startAt);
      if (swipe) {
        t.fired = true;
        this.lastTap = null;
        this.host.fireGesture(swipe, t.startX, t.startY);
      }
      return;
    }
    if (t.kind === 'joystick') {
      const j = this.host.joystick;
      j.knobX = p.x;
      j.knobY = p.y;
      // The base follows the thumb when dragged beyond the radius.
      const dx = j.knobX - j.baseX;
      const dy = j.knobY - j.baseY;
      const len = Math.hypot(dx, dy);
      const R = INPUT.JOYSTICK_RADIUS;
      if (len > R) {
        j.baseX = j.knobX - (dx / len) * R;
        j.baseY = j.knobY - (dy / len) * R;
      }
    }
  }

  onPointerUp(e: PointerEvent, cancelled: boolean): void {
    const t = this.pointers.get(e.pointerId);
    if (!t) return;
    this.pointers.delete(e.pointerId);
    if (t.kind === 'button' && t.buttonId) {
      const b = this.host.buttons.get(t.buttonId);
      if (b) b.pressed = false;
    } else if (t.kind === 'joystick') {
      this.joystickPointer = null;
      this.host.joystick.active = false;
    } else if (t.kind === 'gesture') {
      if (cancelled || t.fired) return;
      const at = e.timeStamp / 1000;
      if (Math.hypot(t.x - t.startX, t.y - t.startY) <= INPUT.TAP_SLOP) {
        // A plain tap: still a tap (dialogue, menus), and maybe the first of a double tap.
        this.host.pushRelease(t.x, t.y);
        this.lastTap = at - t.startAt <= INPUT.TAP_MAX_TIME ? { x: t.x, y: t.y, at } : null;
      }
    } else if (!cancelled && Math.hypot(t.x - t.startX, t.y - t.startY) <= INPUT.TAP_SLOP) {
      this.host.pushRelease(t.x, t.y);
    }
  }

  /**
   * A thumb still held on the joystick after the joystick was switched off (a card or a line cut
   * in, then the walk handed the controls back): it drives again at once. The base and the knob
   * kept following the thumb meanwhile (onPointerMove), so the push carries on where it is.
   */
  resumeHeld(): void {
    if (this.joystickPointer !== null && this.host.joystickEnabled && !this.host.joystick.active) this.host.joystick.active = true;
  }

  /** Every pointer lifted (the window lost the focus): the joystick off, no button pressed. */
  release(): void {
    this.pointers.clear();
    this.lastTap = null;
    this.joystickPointer = null;
    this.host.joystick.active = false;
    for (const b of this.host.buttons.values()) b.pressed = false;
  }
}

/** The joystick's movement vector into `move` (dead zone remapped); false (and `move` untouched) when it is not active. */
export function joystickVector(joystick: JoystickState, move: { x: number; y: number }): boolean {
  if (joystick.active) {
    const dx = joystick.knobX - joystick.baseX;
    const dy = joystick.knobY - joystick.baseY;
    const len = Math.hypot(dx, dy);
    let mag = Math.min(1, len / INPUT.JOYSTICK_RADIUS);
    mag = mag < INPUT.JOYSTICK_DEADZONE ? 0 : (mag - INPUT.JOYSTICK_DEADZONE) / (1 - INPUT.JOYSTICK_DEADZONE);
    move.x = len > 0 ? (dx / len) * mag : 0;
    move.y = len > 0 ? (dy / len) * mag : 0;
    return true;
  }
  return false;
}

/**
 * How far the thumb pushes the joystick, as a fraction of its radius (0..1, before the dead zone):
 * the RUN mode PUSH STICK runs from INPUT.STICK_RUN_AT. 0 when it is not active. Pure (tested).
 */
export function joystickPush(joystick: JoystickState): number {
  if (!joystick.active) return 0;
  return Math.min(1, Math.hypot(joystick.knobX - joystick.baseX, joystick.knobY - joystick.baseY) / INPUT.JOYSTICK_RADIUS);
}
