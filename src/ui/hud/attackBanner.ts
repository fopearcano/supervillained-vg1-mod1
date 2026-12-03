import { Container } from 'pixi.js';
import { ATTACK, FX } from '../../config';
import { PixelText } from '../../core/render/text/pixelText';
import { TipQueue } from '../../systems/greenZone/tipQueue';
import { C } from '../widgets/retro';
import { isLandscape } from '../../core/app/display';
import { BANNER_JITTER, BANNER_LANDSCAPE, bannerTitleBoxes, type Box } from './greenZoneHudLayout';

/**
 * "GREEN ZONE / UNDER ATTACK": a big flashing title when the attack starts, then a small
 * blinking reminder with a hint, and "ZONE SAVED!" when it ends. Outside an attack its hint line
 * shows the walk's one-time tips (`tip`): in turn, each for FX.TIP_TIME, never while the attack
 * has the line (from its title to ZONE SAVED!).
 */
export class AttackBanner extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  private readonly line1 = new PixelText('GREEN ZONE', { color: C.orange, scale: 2, outline: '#2a0a00', glow: 'self', glowAlpha: 0.4 }).setOrigin(0.5);
  private readonly line2 = new PixelText('UNDER ATTACK', { color: C.yellow, scale: 2, outline: '#2a0a00', glow: 'self', glowAlpha: 0.4 }).setOrigin(0.5);
  private readonly small = new PixelText('UNDER ATTACK!', { color: C.red, outline: '#000000', glow: 'self', glowAlpha: 0.4 }).setOrigin(0.5, 0);
  private readonly hint = new PixelText('', { color: C.white, shadow: '#000000' }).setOrigin(0.5, 0);
  private readonly saved = new PixelText('ZONE SAVED!', { color: C.green, scale: 2, outline: '#002a08', glow: 'self', glowAlpha: 0.4 }).setOrigin(0.5);
  private t = 0;
  private savedT = -1;
  private active = false;
  private w = 216;
  /** Held sideways: the big lines' boxes (bannerTitleBoxes); null upright. */
  private sidewaysTitle: Box[] | null = null;
  /** The tips waiting for the hint line, and the one on it. */
  private readonly tips = new TipQueue(FX.TIP_TIME, FX.TIP_GAP);

  constructor() {
    super();
    this.root.addChild(this.line1, this.line2, this.small, this.hint, this.saved);
    this.root.visible = false;
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.sidewaysTitle = null;
    if (isLandscape(w, h)) {
      // Held sideways: under the HUD's top band, above Zampanò (greenZoneHudLayout.ts).
      const b = BANNER_LANDSCAPE;
      const cx = Math.round(w / 2);
      this.line1.position.set(cx, b.LINE1);
      this.line2.position.set(cx, b.LINE2);
      this.small.position.set(cx, b.SMALL);
      this.hint.position.set(cx, b.HINT);
      this.saved.position.set(cx, b.SAVED);
      const size = (t: PixelText) => ({ w: t.textWidth, h: t.textHeight });
      this.sidewaysTitle = bannerTitleBoxes(w, size(this.line1), size(this.line2));
      return;
    }
    this.line1.position.set(Math.round(w / 2), Math.round(h * 0.36));
    this.line2.position.set(Math.round(w / 2), Math.round(h * 0.36 + 20));
    this.small.position.set(Math.round(w / 2), 58);
    this.hint.position.set(Math.round(w / 2), 70);
    this.saved.position.set(Math.round(w / 2), Math.round(h * 0.4));
  }

  start(): void {
    this.active = true;
    this.t = 0;
    this.savedT = -1;
  }

  end(): void {
    this.active = false;
    this.savedT = 0;
  }

  /**
   * Held sideways, while GREEN ZONE / UNDER ATTACK show (the attack's first ATTACK.TITLE_TIME
   * seconds, in their flashes too): their boxes, which the kept popups keep out of; else null.
   */
  titleBoxes(): readonly Box[] | null {
    return this.active && this.t < ATTACK.TITLE_TIME ? this.sidewaysTitle : null;
  }

  /** Queues `text` for the hint line: it shows after the tips before it, once no attack has the line. */
  tip(text: string): void {
    this.tips.push(text);
  }

  update(dt: number, hint: string | null): void {
    this.t += dt;
    if (this.savedT >= 0) this.savedT += dt;
    const showSaved = this.savedT >= 0 && this.savedT < 2;
    const tip = this.tips.update(dt, this.active || showSaved);
    const tipping = tip !== null;
    this.root.visible = this.active || showSaved || tipping;
    this.saved.visible = showSaved && Math.floor(this.savedT * 6) % 2 === 0;
    const big = this.active && this.t < ATTACK.TITLE_TIME;
    const flash = Math.floor(this.t * 7) % 2 === 0;
    this.line1.visible = big && flash;
    this.line2.visible = big && (flash || this.t > ATTACK.TITLE_TIME * 0.5);
    // Jitter like a broken signal.
    const j = big && Math.random() < 0.25 ? Math.round((Math.random() * 2 - 1) * BANNER_JITTER) : 0;
    this.line1.x = Math.round(this.w / 2) + j;
    this.line2.x = Math.round(this.w / 2) - j;
    this.small.visible = this.active && !big && Math.floor(this.t * 3) % 2 === 0;
    this.hint.visible = (this.active && !big && hint !== null) || tipping;
    if (tip !== null) this.hint.setText(tip);
    else if (hint !== null) this.hint.setText(hint);
  }
}
