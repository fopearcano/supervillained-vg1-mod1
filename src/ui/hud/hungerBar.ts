import { Container, Graphics } from 'pixi.js';
import { C, hungerColor } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { HUNGER } from '../../config';
import { isFaint, isHungry } from '../../systems/player/needs';

/** The border's flips per second while he is hungry, and faster while he is faint. */
const BLINK_RATE = 4;
const FAINT_BLINK_RATE = 8;

/**
 * The Green Zone HUD's HUNGER bar: one Graphics, repainted only when the filled width, the
 * hunger blink or the faint changes. Hungry, its border blinks; faint (slower), the fill turns red
 * and the border blinks twice as fast. It stays at 0, 0; its Graphics is placed by the HUD's layout.
 */
export class HungerBar extends Container {
  private readonly g = new Graphics();
  private hungerW = 80;
  private lastHungerPx = -1;
  private lastHungerBlink = false;
  private lastFaint = false;

  constructor() {
    super();
    this.addChild(this.g);
  }

  /** Places the bar (top-left at x, y; `w` px wide); the next draw repaints it. */
  layout(x: number, y: number, w: number): void {
    this.hungerW = w;
    this.g.position.set(x, y);
    this.lastHungerPx = -1;
  }

  /** `f` is the hunger (0..1); `clock` is the HUD's clock (s). */
  draw(f: number, clock: number): void {
    const inner = this.hungerW - 2;
    const px = Math.round(Math.max(0, Math.min(1, f)) * inner);
    const value = f * HUNGER.MAX;
    const faint = isFaint(value);
    const blink = isHungry(value) && Math.floor(clock * (faint ? FAINT_BLINK_RATE : BLINK_RATE)) % 2 === 0;
    if (px === this.lastHungerPx && blink === this.lastHungerBlink && faint === this.lastFaint) return;
    this.lastHungerPx = px;
    this.lastHungerBlink = blink;
    this.lastFaint = faint;
    const g = this.g;
    g.clear();
    g.rect(0, 0, this.hungerW, 7).fill({ color: 0x000000, alpha: 0.4 });
    // The fill runs cyan to red along the bar; faint, it is all red.
    for (let x = 0; x < px; x++) g.rect(1 + x, 1, 1, 5).fill(faint ? hex(C.red) : hungerColor(x / inner));
    // Highlight row
    if (px > 0) g.rect(1, 1, px, 1).fill({ color: 0xffffff, alpha: 0.35 });
    const border = blink ? 0xffffff : hex(C.red);
    g.rect(0, 0, this.hungerW, 1).fill(border);
    g.rect(0, 6, this.hungerW, 1).fill(border);
    g.rect(0, 0, 1, 7).fill(border);
    g.rect(this.hungerW - 1, 0, 1, 7).fill(border);
  }
}
