import { INPUT } from '../../config';
import type { ControlSettings, RunMode } from '../state/settings';
import { bindingAction } from './gestures';
import { KeyboardDevice, type KeySink } from './keyboard';
import { PointerDevice, joystickPush, joystickVector, type PointerHost } from './pointer';
import type { Action, Gesture, GestureAction, GestureEvent, JoystickState, Tap, VirtualButton } from './types';

/**
 * Unified input: keyboard + mouse + multi-touch.
 * - Movement is a screen-space vector (x right, y down) with magnitude 0..1.
 * - Discrete actions (pee, action, bark, strike, menu, confirm, ...) are queued until consumed.
 * - RUN is held, not queued: `runHeld` (Shift or K, and as CONTROLS > RUN says: the joystick
 *   pushed to its rim, the RUN button held, or RUN latched on by a tap).
 *   The shield is held too: `guardHeld` (I, or the action button while it is in SHIELD mode).
 * - Touch: a floating virtual joystick (appears under the thumb), on-screen buttons, and
 *   gestures on the right-hand side over the buttons (swipe up, swipe down, double tap), bound
 *   to actions by the CONTROLS settings (`gestureActions`).
 * The devices (`keyboard.ts`, `pointer.ts`) read the events; Input owns the queue, the state the
 * scenes and the views read, and the automation hooks.
 */
export class Input implements KeySink, PointerHost {
  readonly move = { x: 0, y: 0 };
  /** `move` came from the joystick (a thumb, analog) at the last update, not from keys or the autopilot. */
  moveAnalog = false;
  readonly joystick: JoystickState = { active: false, baseX: 0, baseY: 0, knobX: 0, knobY: 0 };
  /** Where the floating joystick may appear (logical px). */
  joystickZone = { x: 0, y: 0, w: 0, h: 0 };
  joystickEnabled = false;
  /** True once a touch was seen: show touch controls. */
  usingTouch = false;
  readonly buttons = new Map<string, VirtualButton>();
  /** Where the right-hand gestures are read (logical px), while `gesturesEnabled`. */
  gestureZone = { x: 0, y: 0, w: 0, h: 0 };
  gesturesEnabled = false;
  /** What each gesture does (CONTROLS settings). */
  gestureActions: Record<Gesture, GestureAction> = { swipeUp: 'strike', swipeDown: 'guard', doubleTap: 'bark' };
  /**
   * How he runs (CONTROLS > RUN): 'stick', a full push of the joystick (no RUN button); 'hold',
   * the RUN button held; 'toggle', RUN tapped on and off. Shift and K run in every mode.
   */
  runMode: RunMode = 'stick';
  /** The thumb pushes the joystick to its rim (INPUT.STICK_RUN_AT) in the 'stick' mode, at the last update. */
  stickRun = false;
  /** The last gesture (for its on-screen streak), or null. */
  lastGesture: GestureEvent | null = null;
  /** Buttons for the left hand: the layout is mirrored (joystick on the right). */
  leftHanded = false;
  /** The switcher button is wanted (CONTROLS). */
  switcherWanted = true;

  /** The keys held down, and the actions a key press queues. */
  private readonly keyboard = new KeyboardDevice(this);
  private readonly pending = new Map<Action, number>();
  private taps: Tap[] = [];
  /** Fingers that went down (on no button, stick or gesture zone), queued until read: the action mini-games act on them. */
  private presses: Tap[] = [];
  /** The pointers down (buttons, gestures, the joystick, taps) and the last tap. */
  private readonly pointer = new PointerDevice(this);
  private now = 0;
  /** RUN switched on (toggle mode, or a gesture bound to RUN; never in the 'stick' mode). */
  private runLatched = false;
  private gestureSeq = 0;

  attach(el: HTMLElement, toLogical: (clientX: number, clientY: number) => { x: number; y: number }): void {
    this.pointer.toLogical = toLogical;
    window.addEventListener('keydown', (e) => this.keyboard.onKey(e, true));
    window.addEventListener('keyup', (e) => this.keyboard.onKey(e, false));
    window.addEventListener('blur', () => this.releaseAll());
    el.addEventListener('pointerdown', (e) => this.pointer.onPointerDown(e));
    el.addEventListener('pointermove', (e) => this.pointer.onPointerMove(e));
    el.addEventListener('pointerup', (e) => this.pointer.onPointerUp(e, false));
    el.addEventListener('pointercancel', (e) => this.pointer.onPointerUp(e, true));
    el.addEventListener('lostpointercapture', (e) => this.pointer.onPointerUp(e, true));
    // No zoom, no scrolling, no long-press menu.
    const prevent = (e: Event) => e.preventDefault();
    el.addEventListener('contextmenu', prevent);
    document.addEventListener('contextmenu', prevent);
    document.addEventListener('touchstart', prevent, { passive: false });
    document.addEventListener('touchmove', prevent, { passive: false });
    document.addEventListener('gesturestart', prevent);
    document.addEventListener('dblclick', prevent);
  }

  /** Automation (story autopilot): when set, replaces keyboard and joystick movement, RUN and the shield. */
  override: { x: number; y: number; run?: boolean; guard?: boolean } | null = null;

  /**
   * RUN is wanted: Shift or K, the joystick pushed to its rim ('stick'), the touch button held
   * ('hold') or switched on ('toggle', or a gesture), or the autopilot asks for it. Whether he can
   * run (not tired, not a walking-pace walk) is Zampanò's to say.
   */
  get runHeld(): boolean {
    if (this.override) return !!this.override.run;
    return (
      this.runLatched ||
      this.stickRun ||
      this.keyboard.keys.has('ShiftLeft') ||
      this.keyboard.keys.has('ShiftRight') ||
      this.keyboard.keys.has('KeyK') ||
      (this.runMode === 'hold' && (this.buttons.get('run')?.pressed ?? false))
    );
  }

  /** RUN switched on by a tap (toggle mode) or a gesture. */
  get runOn(): boolean {
    return this.runLatched;
  }

  /** Switch RUN off (controls hidden, scene change). */
  clearRunLatch(): void {
    this.runLatched = false;
  }

  /** The shield is held up: I, or the autopilot. (The action button in SHIELD mode: `actionHeld`.) */
  get guardHeld(): boolean {
    if (this.override) return !!this.override.guard;
    return this.keyboard.keys.has('KeyI');
  }

  /** The action button (or J / X) is being held down. */
  get actionHeld(): boolean {
    if (this.override) return false;
    return this.keyboard.keys.has('KeyJ') || this.keyboard.keys.has('KeyX') || (this.buttons.get('bark')?.pressed ?? false);
  }

  /** Called once per logic step. */
  update(dt: number): void {
    this.now += dt;
    for (const [a, t] of this.pending) if (this.now - t > INPUT.ACTION_TTL) this.pending.delete(a);
    this.moveAnalog = false;
    this.stickRun = false;
    if (this.override) {
      this.move.x = this.override.x;
      this.move.y = this.override.y;
      return;
    }
    // A thumb held through a cut-in drives him again once the controls are back.
    if (this.joystickEnabled && !this.joystick.active) this.pointer.resumeHeld();
    // Keyboard vector
    if (this.keyboard.vector(this.move)) return;
    // Joystick vector
    if (joystickVector(this.joystick, this.move)) {
      this.moveAnalog = true;
      this.stickRun = this.runMode === 'stick' && joystickPush(this.joystick) >= INPUT.STICK_RUN_AT;
      return;
    }
    this.move.x = 0;
    this.move.y = 0;
  }

  /** Returns true (once) if the action was triggered recently. */
  consume(action: Action): boolean {
    if (!this.pending.has(action)) return false;
    this.pending.delete(action);
    return true;
  }

  /** The queued taps, left in the queue. */
  peekTaps(): readonly Tap[] {
    return this.taps;
  }

  /** Returns and clears the taps (pointer press+release without much movement). */
  consumeTaps(): Tap[] {
    const t = this.taps;
    this.taps = [];
    return t;
  }

  /** The queued presses, left in the queue (a lost game's TRY AGAIN / GO ON: a finger went down since they showed). */
  peekPresses(): readonly Tap[] {
    return this.presses;
  }

  /**
   * Returns and clears the presses: where fingers went down, at the step they went down (the
   * action mini-games: a beat, a stroke, a pull, a drop is played on the press, like a game
   * button, not when the finger lifts). The taps those fingers make on lifting are dropped too, so
   * a screen that reads presses never sees them a second time.
   */
  consumePresses(): Tap[] {
    const p = this.presses;
    this.presses = [];
    this.taps = [];
    return p;
  }

  /** Forget queued actions/taps (call on scene changes so a key press doesn't leak). */
  clearPending(): void {
    this.pending.clear();
    this.taps = [];
    this.presses = [];
    this.pointer.forgetTap();
  }

  /** Applies the CONTROLS settings. */
  applyControls(c: ControlSettings): void {
    this.gestureActions = { swipeUp: bindingAction(c.swipeUp), swipeDown: bindingAction(c.swipeDown), doubleTap: bindingAction(c.doubleTap) };
    // Out of TAP ON/OFF running switched on by a tap stops; PUSH STICK has no latch at all.
    if ((this.runMode === 'toggle' && c.run !== 'toggle') || c.run === 'stick') this.runLatched = false;
    this.runMode = c.run;
    this.leftHanded = c.hand === 'left';
    this.switcherWanted = c.switcher;
  }

  /** True (once) if any of the actions was triggered recently; consumes all of them. */
  consumeAny(actions: readonly Action[]): boolean {
    let hit = false;
    for (const a of actions) if (this.consume(a)) hit = true;
    return hit;
  }

  /**
   * The one rule for "continue / confirm / pick" on every screen (dialogue, cards, menus, the
   * choice wheel, the book, the title's cards): Space, Enter, J / X, the PEE or the action button.
   * True (once) if any was pressed recently; consumes all of them, so one Space (pee + confirm)
   * counts once. Taps are read by each screen itself.
   */
  consumeContinue(): boolean {
    return this.consumeAny(['confirm', 'action', 'pee']);
  }

  /** A gesture was made: do what it is bound to, and remember it for its on-screen streak. */
  fireGesture(kind: Gesture, x: number, y: number): void {
    const a = this.gestureActions[kind];
    // PUSH STICK: the stick runs, a RUN gesture does nothing (its hint is not shown either).
    if (a === 'runToggle') this.runLatched = this.runMode !== 'stick' && !this.runLatched;
    else if (a) this.trigger(a);
    this.lastGesture = { kind, x, y, seq: ++this.gestureSeq };
  }

  /** The RUN button went down. Toggle mode: running switches on or off; hold mode: held (runHeld), the latch off. (PUSH STICK has no RUN button.) */
  pressRunButton(): void {
    this.runLatched = this.runMode === 'toggle' ? !this.runLatched : false;
  }

  trigger(action: Action): void {
    this.pending.set(action, this.now);
  }

  /**
   * A tap at a logical position, as if a finger pressed and released there in the same step
   * (automation: the autopilot, the scripts): a press and a tap.
   */
  pushTap(x: number, y: number): void {
    this.presses.push({ x, y });
    this.taps.push({ x, y });
  }

  /** The pointer device: a finger went down (see consumePresses). */
  pushPress(x: number, y: number): void {
    this.presses.push({ x, y });
  }

  /** The pointer device: a finger lifted without much movement (see consumeTaps). */
  pushRelease(x: number, y: number): void {
    this.taps.push({ x, y });
  }

  setButton(b: Omit<VirtualButton, 'pressed'>): void {
    const old = this.buttons.get(b.id);
    this.buttons.set(b.id, { ...b, pressed: old?.pressed ?? false });
  }

  isKeyDown(code: string): boolean {
    return this.keyboard.keys.has(code);
  }

  private releaseAll(): void {
    this.keyboard.release();
    this.pointer.release();
  }
}
