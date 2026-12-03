import { Container } from 'pixi.js';
import type { GestureAction, Input } from '../../core/input';
import { BLADDER } from '../../config';
import { GestureHints, GestureStreak } from './gestureHints';
import { Joystick, TouchButton } from './touchButtons';
import { ghostJoystickAt, gestureHintsAt, thumbZones } from './touchLayout';

/** Button positions for the right hand (TouchControls mirrors them for the left hand). */
export interface ButtonLayout {
  peeX: number;
  peeY: number;
  peeR: number;
  barkX: number;
  barkY: number;
  barkR: number;
  runX: number;
  runY: number;
  runR: number;
  /** The action button's mode switcher (story walks). */
  switchX?: number;
  switchY?: number;
  switchR?: number;
}

/**
 * What the round action button does now: the scene's own action (LOOK, VOW, CALL...), BARK, or,
 * once he is a knight, the SWORD or the SHIELD. The switcher button (or Q / Tab, or a gesture)
 * cycles through the modes the scene allows.
 */
export type ActionMode = 'scene' | 'bark' | 'sword' | 'shield';

const MODE_STYLE: Record<ActionMode, { ring: number; ring2: number; text: string }> = {
  scene: { ring: 0x3ff0ff, ring2: 0xb040ff, text: '#3ff0ff' },
  bark: { ring: 0x3ff0ff, ring2: 0xb040ff, text: '#3ff0ff' },
  sword: { ring: 0xe8f0ff, ring2: 0xff3b3b, text: '#e8f0ff' },
  shield: { ring: 0xffc23a, ring2: 0x3050c0, text: '#ffc23a' },
};

/**
 * Floating virtual joystick + PEE / action / RUN buttons, with the pee-charge droplets and the
 * energy ring around RUN (held, or switched on, to run; dimmed while Zampanò is tired). With
 * CONTROLS > RUN: PUSH STICK there is no RUN button: a full push of the joystick runs, and the
 * energy ring goes around the joystick (its knob lit green while he runs). In the story: the
 * action button's mode switcher, and the right-hand gesture hints with a streak where a gesture
 * was made. The layout is mirrored for the left hand (CONTROLS).
 */
export class TouchControls extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  private readonly joy = new Joystick();
  private readonly peeBtn = new TouchButton('pee');
  private readonly barkBtn = new TouchButton('action');
  private readonly runBtn = new TouchButton('run');
  private readonly switchBtn = new TouchButton('switch');
  /** Gesture hints (over the buttons) and the streak of the last gesture. */
  private readonly hints = new GestureHints();
  private readonly streak: GestureStreak;
  private layout: ButtonLayout = { peeX: 0, peeY: 0, peeR: 15, barkX: 0, barkY: 0, barkR: 17, runX: 0, runY: 0, runR: 15 };
  /** The layout as given (right hand) and the view it was made for: re-applied when the hand changes. */
  private given: ButtonLayout | null = null;
  private view = { w: 216, h: 400, top: 60 };
  private mirrored = false;
  private charges = 0;
  private maxCharges: number = BLADDER.MAX_CHARGES;
  private regenFrac = 0;
  private barkReady = 1;
  private peeVisible = true;
  /** Running is allowed here (not a walking-pace walk): the RUN button, or the joystick's run cue. */
  private runAllowed = true;
  /** The RUN mode the button's visibility was last set for (CONTROLS can change it mid-walk). */
  private runModeShown: string | null = null;
  private energy = 1;
  private canRun = true;
  private mode: ActionMode = 'bark';
  private modeIndex = 0;
  private modeCount = 1;
  /** Show the switcher and the gesture hints (story walks), not the Green Zone. */
  private storyExtras = false;
  /** He is a knight (armour and arms): the SWORD and SHIELD gestures do something. */
  private knight = false;
  /** Whether a gesture's action does something now: hints and streaks only for those. */
  private readonly usable = (a: GestureAction): boolean =>
    a !== null && ((a !== 'strike' && a !== 'guard') || this.knight) && (a !== 'switch' || this.switchShown) && (a !== 'runToggle' || this.runShown);

  constructor(private readonly input: Input) {
    super();
    // Input keeps the last gesture across scenes: the streak draws only gestures made after these controls.
    this.streak = new GestureStreak(input);
    this.switchBtn.visible = false;
    this.root.addChild(this.joy, this.hints, this.peeBtn, this.barkBtn, this.runBtn, this.switchBtn, this.streak);
  }

  /** The gesture streak's word: whether it shows now (read by tests/touchControls.test.ts). */
  get streakText(): { readonly visible: boolean } {
    return this.streak.streakText;
  }

  /** The gesture hints' words shown now, top to bottom (read by tests/touchControls.test.ts). */
  get hintWords(): readonly string[] {
    return this.hints.visible ? this.hints.words : [];
  }

  /**
   * Places the buttons (given for the right hand; mirrored for the left), the joystick zone
   * (the thumb side, below `top`) and the gesture zone (the button side, below `top`): see
   * touchLayout.ts, which also gives the scenes their layouts, upright and sideways.
   */
  setLayout(given: ButtonLayout, view: { w: number; h: number; top: number }): void {
    this.given = given;
    this.view = view;
    this.mirrored = this.input.leftHanded;
    const { w, h, top } = view;
    const mx = (x: number) => (this.mirrored ? w - x : x);
    const l: ButtonLayout = {
      ...given,
      peeX: mx(given.peeX),
      barkX: mx(given.barkX),
      runX: mx(given.runX),
      switchX: mx(given.switchX ?? given.barkX - 36),
      switchY: given.switchY ?? given.barkY + 10,
      switchR: given.switchR ?? 10,
    };
    this.layout = l;
    // Upright: the joystick on the thumb's side, the gestures over the rest; sideways: the outer parts (touchLayout.ts).
    const zones = thumbZones({ w, h, top }, this.mirrored);
    this.input.joystickZone = zones.joystick;
    this.input.gestureZone = zones.gesture;
    this.peeBtn.position.set(l.peeX, l.peeY);
    this.barkBtn.position.set(l.barkX, l.barkY);
    this.input.setButton({ id: 'pee', action: 'pee', x: l.peeX, y: l.peeY, r: l.peeR + 4, enabled: this.root.visible && this.peeVisible });
    this.input.setButton({ id: 'bark', action: 'action', x: l.barkX, y: l.barkY, r: l.barkR + 4, enabled: this.root.visible });
    this.runBtn.position.set(l.runX, l.runY);
    this.input.setButton({ id: 'run', action: 'run', x: l.runX, y: l.runY, r: l.runR + 4, enabled: this.root.visible && this.runShown });
    this.switchBtn.position.set(l.switchX!, l.switchY!);
    this.input.setButton({ id: 'switch', action: 'switch', x: l.switchX!, y: l.switchY!, r: l.switchR! + 3, enabled: this.root.visible && this.switchShown });
    // Charge droplets on an arc above-left of the PEE button (above-right when mirrored).
    this.peeBtn.placeDrops(l.peeR, this.mirrored);
    this.hints.invalidate();
    this.redrawButtons();
  }

  /** The RUN button is shown: running is allowed here and there is a button to press (not PUSH STICK). */
  private get runShown(): boolean {
    return this.runAllowed && this.input.runMode !== 'stick';
  }

  /** Shows or hides the RUN button (and its touch target) for what is allowed and the RUN mode now. */
  private applyRun(): void {
    this.runModeShown = this.input.runMode;
    this.runBtn.visible = this.runShown;
    const r = this.input.buttons.get('run');
    if (r) {
      r.enabled = this.runShown && this.root.visible;
      if (!r.enabled) r.pressed = false;
    }
  }

  /** The switcher is shown: story walks with more than one mode, if wanted (CONTROLS). */
  private get switchShown(): boolean {
    return this.storyExtras && this.modeCount > 1 && this.input.switcherWanted;
  }

  setEnabled(on: boolean): void {
    this.root.visible = on;
    for (const id of ['pee', 'bark', 'run', 'switch']) {
      const b = this.input.buttons.get(id);
      if (b) b.enabled = on && (id !== 'pee' || this.peeVisible) && (id !== 'run' || this.runShown) && (id !== 'switch' || this.switchShown);
      if (b && !b.enabled) b.pressed = false;
    }
    this.input.joystickEnabled = on;
    this.input.gesturesEnabled = on;
    if (!on) this.input.clearRunLatch();
    this.switchBtn.visible = this.switchShown;
  }

  /**
   * Story mode: hide PEE, relabel the action button (BARK / TALK / SERMON / LOOK...), no running
   * in walking-pace scenes (RUN hidden, no run cue on the joystick). `knight`: the SWORD and the
   * SHIELD are his (their gestures show).
   */
  configure(opts: { pee: boolean; action: string; run?: boolean; story?: boolean; knight?: boolean }): void {
    this.knight = opts.knight ?? false;
    this.peeVisible = opts.pee;
    this.peeBtn.visible = opts.pee;
    this.storyExtras = opts.story ?? !opts.pee;
    const b = this.input.buttons.get('pee');
    if (b) b.enabled = opts.pee && this.root.visible;
    this.runAllowed = opts.run ?? true;
    this.applyRun();
    if (!this.runAllowed) this.input.clearRunLatch();
    this.mode = 'scene';
    this.modeIndex = 0;
    this.modeCount = 1;
    this.barkBtn.setCaption(opts.action);
    this.peeBtn.setCaption('PEE');
    this.applyMode();
  }

  /** The action button's mode (label, colours, icon) and the switcher's dots (index of count). */
  setActionMode(mode: ActionMode, label: string, index: number, count: number): void {
    this.mode = mode;
    this.modeIndex = index;
    this.modeCount = count;
    this.barkBtn.setCaption(label);
    this.applyMode();
  }

  private applyMode(): void {
    const st = MODE_STYLE[this.mode];
    this.barkBtn.setCaptionColor(st.text);
    this.barkBtn.showIcon(this.mode === 'scene' || this.mode === 'bark');
    this.barkBtn.drawModeIcon(this.mode);
    this.switchBtn.visible = this.switchShown;
    const sw = this.input.buttons.get('switch');
    if (sw) sw.enabled = this.root.visible && this.switchShown;
    this.redrawButtons();
  }

  setPeeCharges(charges: number, max: number, regenFrac: number): void {
    if (charges === this.charges && max === this.maxCharges && Math.abs(regenFrac - this.regenFrac) < 0.02) return;
    this.charges = charges;
    this.maxCharges = max;
    this.regenFrac = regenFrac;
    this.peeBtn.setDrops(charges, max);
    this.redrawButtons();
  }

  /** Energy left (0..1) and whether RUN works now (false while tired). */
  setEnergy(frac: number, canRun: boolean): void {
    if (Math.abs(frac - this.energy) < 0.01 && canRun === this.canRun) return;
    this.energy = frac;
    this.canRun = canRun;
    this.redrawButtons();
  }

  setBarkReady(frac: number): void {
    if (Math.abs(frac - this.barkReady) < 0.05) return;
    this.barkReady = frac;
    this.redrawButtons();
  }

  private redrawButtons(): void {
    const l = this.layout;
    const pressedPee = this.input.buttons.get('pee')?.pressed ?? false;
    const pressedBark = this.input.buttons.get('bark')?.pressed ?? false;
    const pressedRun = (this.input.buttons.get('run')?.pressed ?? false) || this.input.runOn;
    const pressedSwitch = this.input.buttons.get('switch')?.pressed ?? false;
    const st = MODE_STYLE[this.mode];
    this.peeBtn.drawRing(l.peeR, 0xffe23a, 0xff3b3b, pressedPee, this.charges > 0 ? 1 : 0.35);
    this.barkBtn.drawRing(l.barkR, st.ring, st.ring2, pressedBark, 0.4 + 0.6 * this.barkReady);
    this.runBtn.drawRing(l.runR, 0x4dff5a, 0x3ff0ff, pressedRun && this.canRun, this.canRun ? 1 : 0.35);
    this.runBtn.alpha = this.canRun ? 1 : 0.6;
    // Energy ring: full circle = full energy; orange while tired (recovering).
    this.runBtn.drawEnergy(l.runR, this.energy, this.canRun);
    this.peeBtn.drawRegen(l.peeR, this.charges, this.maxCharges, this.regenFrac);
    // Switcher: two arrows, and one dot per mode (the current one lit).
    const sr = l.switchR ?? 10;
    this.switchBtn.drawRing(sr, 0xffffff, st.ring, pressedSwitch, 0.9);
    this.switchBtn.drawSwitcher(st.ring, this.modeCount, this.modeIndex);
  }

  private lastPressed = '';

  /** A phone or tablet (a coarse pointer), known from the start, before the first touch. */
  private readonly touchDevice = typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches;

  /** Where the resting joystick shows: on a touch device, while the joystick is enabled. */
  private ghostAt(): { x: number; y: number } | null {
    if (!(this.touchDevice || this.input.usingTouch) || !this.input.joystickEnabled) return null;
    return ghostJoystickAt(this.view.w, this.view.h, this.mirrored);
  }

  /** Called once per frame. */
  update(dt = 1 / 60): void {
    if (this.given && this.mirrored !== this.input.leftHanded) this.setLayout(this.given, this.view);
    if (this.runModeShown !== this.input.runMode) this.applyRun();
    const j = this.input.joystick;
    // PUSH STICK: the energy ring around the joystick, its knob green while the push runs.
    const stick = this.runAllowed && this.input.runMode === 'stick';
    this.joy.draw(j, stick ? { energy: this.energy, canRun: this.canRun, running: this.input.stickRun && this.canRun } : null, this.ghostAt());
    const pressed = ['pee', 'bark', 'run', 'switch'].map((id) => this.input.buttons.get(id)?.pressed).join('|') + (this.input.runOn ? 'R' : '');
    if (pressed !== this.lastPressed) {
      this.lastPressed = pressed;
      this.redrawButtons();
    }
    this.updateHints();
    this.streak.update(dt, this.usable);
  }

  /** Gesture hints over the buttons (touch only, story walks): what each gesture does now. */
  private updateHints(): void {
    const show = this.storyExtras && this.input.usingTouch && this.input.gesturesEnabled;
    this.hints.visible = show;
    if (!show) return;
    this.hints.update(this.input, this.mirrored, gestureHintsAt(this.layout, this.input.gestureZone, this.view, this.mirrored), this.usable);
  }
}
