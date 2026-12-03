import { Graphics } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import type { Game } from '../../core/app/game';
import type { RunMode } from '../../core/state/settings';
import { PixelText, type Span } from '../../core/render/text/pixelText';
import { big, Overlay } from '../widgets/overlay';
import { C, retroBox } from '../widgets/retro';
import { COVER_INSET } from '../hud/greenZoneHudLayout';

const BRIEFING: Span[] = [
  { text: 'MAKE A WALK.\n', color: C.orange },
  { text: 'COLLECT ENOUGH TREATS TO COMPENSATE THE HUNGER.\n', color: C.green },
  {
    text: 'PEE ENOUGH TO COMPENSATE THE POOPS AS TOO MANY POOPS CAN ENDANGER THE ENVIRONMENT OF THE ZONE YOU ARE PLAYING IN.\n',
    color: C.red,
  },
  { text: 'CATS MEAN MONEY.\n', color: C.cyan },
  { text: "DON'T GET DISTRACTED BY THE BALLS.", color: C.yellow },
];

/**
 * The briefing's touch hint: the joystick's side, the buttons there are and how RUN works, as the
 * CONTROLS say (only what works: no RUN button with PUSH STICK). Lines of 23 letters at most.
 * Pure (tested).
 */
export function touchHint(leftHanded: boolean, run: RunMode): string {
  const side = leftHanded ? 'RIGHT' : 'LEFT';
  if (run === 'stick') return `${side}: DRAG TO MOVE\nDRAG FAR TO RUN\nBUTTONS: PEE, BARK`;
  return `${side}: DRAG TO MOVE\nBUTTONS: PEE, BARK, RUN\n${run === 'toggle' ? 'TAP RUN: ON / OFF' : 'HOLD RUN TO RUN'}`;
}

/** Sideways: the room between the panel's edge and the text (its border included), px. */
const PANEL_PAD = 8;

/** The rules, as in the video: big uppercase justified text with colored sentences. */
export class BriefingScene extends Overlay {
  private readonly text = new PixelText(BRIEFING, { align: 'justify', justifyLast: true, outline: '#120818', glow: 'self', glowAlpha: 0.25, lineGap: 3 });
  private readonly prompt: PixelText;
  private readonly hint: PixelText;
  /** The hint is the touch one (its lines are wrapped to the screen's width). */
  private readonly touch: boolean;
  /** Sideways only: a dark panel over the walk's HUD, which would crowd the short screen. */
  private readonly panel = new Graphics();

  constructor(
    game: Game,
    private readonly onGo: () => void,
  ) {
    super(game, 0.42);
    // Like every other hint: touch once a finger has touched the screen (on a phone the title's
    // buttons and the level card were tapped to get here).
    const touch = game.input.usingTouch;
    this.touch = touch;
    this.prompt = big(touch ? 'TAP TO START' : 'PRESS SPACE', C.white, 1, { outline: '#000000' });
    // Touch: the joystick's side (the left-hand layout mirrors it), the buttons, and how RUN works
    // (CONTROLS: no RUN button with PUSH STICK); each line (23 letters at most) fits the narrowest
    // screen (DISPLAY.MIN_WIDTH) whole.
    this.hint = new PixelText(
      touch ? touchHint(game.input.leftHanded, game.input.runMode) : 'WASD MOVE  SHIFT RUN\nSPACE PEE  J BARK  ESC MENU',
      { color: '#c8d0ff', shadow: '#000000', align: 'center', lineGap: 3, maxWidth: 190 },
    ).setOrigin(0.5, 0);
    this.root.addChild(this.panel, this.text, this.prompt, this.hint);
  }


  protected layout(): void {
    const { w, h } = this;
    // Sideways the screen is short and wide: the rules on a panel over the HUD, in a column
    // narrow enough for the lines to stay readable.
    const wide = isLandscape(w, h);
    this.panel.clear();
    // Over the whole view, the HUD's band included (its edge does not cut the HUD's texts).
    if (wide) retroBox(this.panel, COVER_INSET, COVER_INSET, w - COVER_INSET * 2, h - COVER_INSET * 2, C.red, C.yellow, 0.82);
    const top = wide ? 14 : 58;
    const bottom = wide ? h - 22 : h - 64;
    const maxW = wide ? Math.min(w - 24, 320) : w - 16;
    // Prefer the big 2x text like the video; fall back to 1x when it doesn't fit.
    this.text.setStyle({ scale: 2, maxWidth: maxW, lineGap: 2 });
    if (this.text.textHeight > bottom - top - 26) this.text.setStyle({ scale: 1, maxWidth: maxW, lineGap: 5 });
    this.text.setOrigin(0.5, 0);
    // The touch hint's short lines may use all of the screen but 4 px a side (setStyle keeps the
    // other fields; once per layout).
    if (this.touch) this.hint.setStyle({ maxWidth: w - 8 });
    if (wide) {
      this.layoutSideways(w, h);
      return;
    }
    this.text.position.set(Math.round(w / 2), Math.round(top + Math.max(0, (bottom - top - 26 - this.text.textHeight) / 2)));
    this.prompt.position.set(Math.round(w / 2), Math.round(this.text.y + this.text.textHeight + 14));
    this.hint.position.set(Math.round(w / 2), Math.round(this.prompt.y + 10));
    this.hint.visible = this.hint.y + this.hint.textHeight < bottom + 20;
  }

  /**
   * Sideways: the rules, the prompt and the hint as one block in the middle of the panel, all of
   * it inside its border (PANEL_PAD px clear); the hint is left out when the block is too tall.
   */
  private layoutSideways(w: number, h: number): void {
    const inTop = COVER_INSET + PANEL_PAD;
    const inH = h - inTop * 2;
    // The prompt's centre 14 px under the rules, the hint 10 px under it (as upright).
    const withHint = this.text.textHeight + 24 + this.hint.textHeight;
    this.hint.visible = withHint <= inH;
    const block = this.hint.visible ? withHint : this.text.textHeight + 19;
    this.text.position.set(Math.round(w / 2), Math.round(inTop + Math.max(0, (inH - block) / 2)));
    this.prompt.position.set(Math.round(w / 2), Math.round(this.text.y + this.text.textHeight + 14));
    this.hint.position.set(Math.round(w / 2), Math.round(this.prompt.y + 10));
  }

  override update(dt: number): void {
    super.update(dt);
    this.prompt.visible = Math.floor(this.time * 2.5) % 2 === 0;
    const input = this.game.input;
    const taps = input.consumeTaps();
    if (this.time > 0.5 && (taps.length || input.consumeContinue())) this.onGo();
  }
}
