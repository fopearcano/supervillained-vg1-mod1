import { Container, Graphics } from 'pixi.js';
import type { Gesture, GestureAction, Input } from '../../core/input';
import { INPUT } from '../../config';
import { PixelText } from '../../core/render/text/pixelText';
import type { ButtonLayout } from './touchControls';

/** The word a gesture's streak shows. */
const GESTURE_WORD: Record<Exclude<GestureAction, null>, string> = {
  action: 'ACTION',
  bark: 'BARK',
  strike: 'SWORD',
  guard: 'SHIELD',
  switch: 'SWITCH',
  runToggle: 'RUN',
  pee: 'PEE',
  run: 'RUN',
  menu: 'MENU',
  confirm: 'OK',
  back: 'BACK',
  up: 'UP',
  down: 'DOWN',
  left: 'LEFT',
  right: 'RIGHT',
};

/** Whether a gesture's action does something now (the controls decide: no SWORD before the armour...). */
export type GestureUsable = (action: GestureAction) => boolean;

/**
 * The gesture hints over the buttons (touch only, story walks): what each right-hand gesture does
 * now, one row per bound gesture whose action is usable (rows packed), [arrows and dots, three
 * words], at alpha 0.55. Redrawn only when the bound actions, what is usable, the hand or the
 * layout change.
 */
export class GestureHints extends Container {
  private readonly hintG = new Graphics();
  private readonly hintTexts: PixelText[] = [];
  private hintKey = '';
  /** The words of the rows shown, top to bottom (read by tests/touchControls.test.ts). */
  private shown: string[] = [];

  constructor() {
    super();
    for (let k = 0; k < 3; k++) {
      const t = new PixelText('', { color: '#ffffff', shadow: '#000000' }).setOrigin(0, 0.5);
      this.hintTexts.push(t);
      this.addChild(t);
    }
    this.addChildAt(this.hintG, 0);
    this.alpha = 0.55;
    this.visible = false;
  }

  /** The next update redraws the hints (the buttons moved). */
  invalidate(): void {
    this.hintKey = '';
  }

  /** The words of the rows shown now, top to bottom. */
  get words(): readonly string[] {
    return this.shown;
  }

  /** Redraws the hints if the gestures' actions, what is usable or the hand changed (or after invalidate). */
  update(input: Input, mirrored: boolean, l: ButtonLayout, usable: GestureUsable): void {
    const ga = input.gestureActions;
    const rows: Array<[Gesture, GestureAction]> = [
      ['swipeUp', usable(ga.swipeUp) ? ga.swipeUp : null],
      ['swipeDown', usable(ga.swipeDown) ? ga.swipeDown : null],
      ['doubleTap', usable(ga.doubleTap) ? ga.doubleTap : null],
    ];
    const key = `${rows.map(([, act]) => act).join('|')}|${mirrored}`;
    if (key === this.hintKey) return;
    this.hintKey = key;
    this.shown = [];
    const z = input.gestureZone;
    const x0 = Math.round(z.x + 6);
    const y0 = Math.round(Math.min(l.runY - l.runR, l.barkY - l.barkR) - 40);
    const g = this.hintG;
    g.clear();
    let row = 0;
    rows.forEach(([kind, act], k) => {
      const t = this.hintTexts[k]!;
      t.visible = act !== null;
      if (act === null) return;
      const y = y0 + row * 11;
      row++;
      if (kind === 'swipeUp') drawArrow(g, x0 + 3, y, -1);
      else if (kind === 'swipeDown') drawArrow(g, x0 + 3, y, 1);
      else {
        g.circle(x0 + 1, y, 1.5).fill({ color: 0xffffff });
        g.circle(x0 + 5, y, 1.5).fill({ color: 0xffffff });
      }
      t.setText(GESTURE_WORD[act]);
      t.position.set(x0 + 10, y);
      this.shown.push(GESTURE_WORD[act]);
    });
  }
}

/**
 * A short streak and the word where a gesture was made: [streak, word]. It stays at 0, 0 and
 * fades out over INPUT.GESTURE_FLASH; only gestures made after it was created, and whose action
 * is usable now, show.
 */
export class GestureStreak extends Container {
  private readonly streak = new Graphics();
  private readonly word = new PixelText('', { color: '#ffffff', outline: '#120818' }).setOrigin(0.5, 1);
  /** The last gesture already dealt with (Input's `seq`): drawn, or made before these controls. */
  private streakSeq = 0;
  private streakLeft = 0;
  private streakFrom = { x: 0, y: 0 };
  private streakKind: Gesture = 'swipeUp';

  constructor(private readonly input: Input) {
    super();
    // Input keeps the last gesture across scenes: draw only gestures made after these controls.
    this.streakSeq = input.lastGesture?.seq ?? 0;
    this.word.visible = false;
    this.addChild(this.streak, this.word);
  }

  /** The gesture's word: whether it shows (read by tests/touchControls.test.ts). */
  get streakText(): { readonly visible: boolean } {
    return this.word;
  }

  update(dt: number, usable: GestureUsable): void {
    const gst = this.input.lastGesture;
    if (gst && gst.seq !== this.streakSeq) {
      // Dealt with even when nothing is drawn: a gesture that does nothing here leaves no streak.
      this.streakSeq = gst.seq;
      const act = this.input.gestureActions[gst.kind];
      if (act !== null && usable(act)) {
        this.streakLeft = INPUT.GESTURE_FLASH;
        this.streakFrom = { x: gst.x, y: gst.y };
        this.streakKind = gst.kind;
        this.word.setText(GESTURE_WORD[act]);
      }
    }
    this.streak.clear();
    if (this.streakLeft <= 0) {
      this.word.visible = false;
      return;
    }
    this.streakLeft -= dt;
    const a = Math.max(0, this.streakLeft / INPUT.GESTURE_FLASH);
    const { x, y } = this.streakFrom;
    const color = 0xffffff;
    if (this.streakKind === 'doubleTap') {
      const r = 6 + (1 - a) * 10;
      this.streak.circle(x, y, r).stroke({ width: 1, color, alpha: a });
      this.streak.circle(x, y, r * 0.55).stroke({ width: 1, color, alpha: a * 0.7 });
    } else {
      const s = this.streakKind === 'swipeUp' ? -1 : 1;
      const len = 26;
      this.streak.moveTo(x, y).lineTo(x, y + s * len).stroke({ width: 2, color, alpha: a });
      this.streak
        .poly([x, y + s * (len + 5), x - 4, y + s * (len - 1), x + 4, y + s * (len - 1)])
        .fill({ color, alpha: a });
    }
    this.word.visible = true;
    this.word.alpha = a;
    const ty = this.streakKind === 'swipeUp' ? y - 34 : this.streakKind === 'swipeDown' ? y - 6 : y - 16;
    this.word.position.set(Math.round(x), Math.round(ty));
  }
}

/** A vertical arrow (dir -1 up, 1 down) centred at (x, y). */
function drawArrow(g: Graphics, x: number, y: number, dir: number): void {
  g.rect(x, y - 3, 1, 7).fill({ color: 0xffffff });
  g.poly([x + 0.5, y + dir * 5, x - 2.5, y + dir * 1, x + 3.5, y + dir * 1]).fill({ color: 0xffffff });
}
