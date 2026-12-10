import { INPUT } from '../../config';
import type { Input } from '../../core/input';
import type { Tap } from '../../core/input/types';

/** A button's rectangle on the screen, in logical px (MenuButton, ChoiceButton). */
export interface ButtonBox {
  readonly boxX: number;
  readonly boxY: number;
  readonly boxW: number;
  readonly boxH: number;
}

/** One button of a PickList: its rectangle, and how it paints itself (`sel`: the keyboard's selection, `blink`: its frame's blink). */
export interface ListButton extends ButtonBox {
  draw(sel: boolean, blink: boolean): void;
}

export type ArrowDir = 'up' | 'down' | 'left' | 'right';

/** How the arrows move through a list: the arrows it answers (the others stay for the screen) and where each one takes the selection, `k` of `n`. */
export interface ListNav {
  readonly dirs: readonly ArrowDir[];
  step(k: number, n: number, dir: ArrowDir): number;
}

/**
 * The button a tap lands on, or -1: the one whose box, widened by `margin` on each side, holds the
 * tap. Where two widened boxes hold it (buttons closer than twice the margin, as a menu squeezed
 * onto a short screen or the dialogue's choices are), the button nearer to it; on a tie, the first.
 * Pure (tested).
 */
export function tapHit(buttons: readonly ButtonBox[], tap: Tap, margin: { readonly X: number; readonly Y: number } = INPUT.TAP_MARGIN): number {
  let hit = -1;
  let best = Infinity;
  buttons.forEach((b, k) => {
    const dx = Math.max(b.boxX - tap.x, 0, tap.x - (b.boxX + b.boxW));
    const dy = Math.max(b.boxY - tap.y, 0, tap.y - (b.boxY + b.boxH));
    if (dx > margin.X || dy > margin.Y) return;
    const d = Math.hypot(dx, dy);
    if (d < best) [hit, best] = [k, d];
  });
  return hit;
}

/**
 * A list of buttons picked with keys or taps: what a Menu and the dialogue's choice list share. The
 * arrows move the selection (and show it, blinking, from the first arrow on); a continue key
 * (Input.consumeContinue) picks the selected button; a tap picks, and selects, the button it lands
 * on (tapHit). The buttons are the owner's (it lays them out and may replace them).
 */
export class PickList<B extends ListButton> {
  selected = 0;
  /** Keyboard navigation is active (shows the selection marker). */
  keyboard = false;

  constructor(public buttons: B[] = []) {}

  /**
   * Reads this frame's arrows, continue keys and taps: the index picked (a locked one too: the
   * owner says why it does not work), else -1. A pick by a continue key leaves the buttons as they
   * were drawn; a tap redraws them with the tapped one selected; no pick redraws them. `time`
   * drives the selection's blink.
   */
  pick(input: Input, nav: ListNav, time: number): number {
    const n = this.buttons.length;
    for (const dir of nav.dirs) {
      if (!input.consume(dir)) continue;
      this.keyboard = true;
      this.selected = nav.step(this.selected, n, dir);
    }
    if (input.consumeContinue()) return this.selected;
    for (const tap of input.consumeTaps()) {
      const hit = tapHit(this.buttons, tap);
      if (hit >= 0) {
        this.selected = hit;
        this.draw(time);
        return hit;
      }
    }
    this.draw(time);
    return -1;
  }

  /** Paints every button; the selected one marked while the keyboard is in use, its frame blinking four times a second. */
  draw(time: number): void {
    const blink = Math.floor(time * 4) % 2 === 0;
    this.buttons.forEach((b, k) => b.draw(this.keyboard && k === this.selected, blink));
  }
}

/** Up and down through `n` buttons, wrapping round (a single column). */
export function columnStep(k: number, n: number, dir: ArrowDir): number {
  if (dir === 'up') return (k + n - 1) % n;
  if (dir === 'down') return (k + 1) % n;
  return k;
}
