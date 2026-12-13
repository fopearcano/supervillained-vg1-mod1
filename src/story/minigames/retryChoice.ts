import { STORY } from '../../config';
import type { Input } from '../../core/input';
import type { RetryPick } from '../../systems/story/miniGrade';
import type { Button } from '../../ui/minigames/buttonList';
import { RetryView } from '../../ui/minigames/retryView';
import type { Rect } from '../../ui/minigames/sideways';
import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { ButtonPicker, type ArrowStep } from './buttonPicker';

/** The two buttons' labels. */
export const RETRY_LABELS: Readonly<Record<RetryPick, string>> = { retry: 'TRY AGAIN', on: 'GO ON' };

/** Any arrow moves the highlight to the other button. */
const TOGGLE: ArrowStep = (k, n, dir) => (k + (dir === 'up' || dir === 'left' ? n - 1 : 1)) % n;

/**
 * TRY AGAIN or GO ON, under the banner of a lost game that offers a retry (MiniGame.retry: the
 * beat games; MiniGameStep runs it). For STORY.MINI.RETRY_DELAY s the banner stands alone and every
 * press, tap and key is dropped; then the buttons show and take one pick by a tap (tapHit, as a
 * menu) or by the keys (ButtonPicker: with nothing lit, the first Space / Enter / J / X only lights
 * TRY AGAIN; an arrow shows the highlight, then moves it). A finger already down when they show
 * picks nothing when it lifts: taps count once a finger has gone down after they showed.
 */
export class RetryChoice {
  /** The buttons (hidden while the banner stands alone). */
  readonly view = new RetryView();
  /** Taps and keys over the buttons (scripts/story-smoke.mjs reads its cursor). */
  readonly picker = new ButtonPicker();
  /** Seconds since the game was lost. */
  t = 0;
  /** A finger went down since the buttons showed: its tap may pick one. */
  private armed = false;
  /** The autopilot tapped its button (once). */
  private tapped = false;

  constructor() {
    this.view.visible = false;
    this.picker.arrows = TOGGLE;
  }

  /** The buttons show and take a pick (with a hair's slack: `t` is a sum of fixed steps). */
  get live(): boolean {
    return this.t >= STORY.MINI.RETRY_DELAY - 1e-9;
  }

  /** TRY AGAIN and GO ON (ids 'retry' and 'on'), as laid out. */
  get buttons(): readonly Button[] {
    return this.view.buttons;
  }

  /** Lays the buttons out for a screen `w` x `h`, under (or above) `banner`, the end's plate. */
  layout(w: number, h: number, banner: Rect): void {
    this.view.layout(w, h, banner, RETRY_LABELS);
    this.view.draw(this.picker.cursor, this.t);
  }

  /** One step: the button picked, or null. */
  update(dt: number, input: Input): RetryPick | null {
    this.t += dt;
    if (!this.live) {
      input.clearPending();
      return null;
    }
    this.view.visible = true;
    if (input.peekPresses().length > 0) this.armed = true;
    // A lift whose finger went down before the buttons showed: dropped.
    if (!this.armed) input.consumeTaps();
    const p = this.picker.pick(input, this.buttons, { first: 'retry' });
    // The presses after the taps were read (draining them drops the taps too).
    input.consumePresses();
    this.view.draw(this.picker.cursor, this.t);
    return p ? (p.id as RetryPick) : null;
  }

  /** Autopilot: taps `want` once, STORY.PILOT.RETRY_READ s after the buttons show (no random draw). */
  pilot(ctx: StoryScene, p: Autopilot, want: RetryPick): void {
    if (this.tapped || this.t < STORY.MINI.RETRY_DELAY + STORY.PILOT.RETRY_READ) return;
    const b = this.buttons.find((q) => q.id === want);
    if (!b) return;
    this.tapped = true;
    p.tap(ctx, b.x + b.w / 2, b.y + b.h / 2);
  }

  destroy(): void {
    this.view.destroy({ children: true });
  }
}
