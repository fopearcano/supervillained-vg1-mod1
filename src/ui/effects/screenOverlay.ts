import { Container, Graphics, Point as PixiPoint } from 'pixi.js';
import type { Slit, VisorStyle } from '../../systems/story/visorSlit';
import { VisorOverlay } from './visorOverlay';

/**
 * What covers the story's whole screen, first in its uiLayer (under the touch controls, the HUD,
 * the dialogue and the cards): the visor's bands, then the fog and the flash. It stays at (0, 0),
 * so its children draw in uiLayer px. StoryScene keeps `visor`, `visorStyle`, `fog` and `flash()`
 * for the scripts, and forwards them here.
 */
export class ScreenOverlay extends Container {
  /** The fog (7.4) and the flash, cleared and redrawn only while they show (or just stopped). */
  private readonly overlayG = new Graphics();
  /** The visor's bands (1.1's bucket, 2.1's helm), under the fog and flash overlay. */
  private readonly visorOverlay = new VisorOverlay();
  private flashColor = 0xffffff;
  private flashAlpha = 0;
  /**
   * 1.1's bucket, 2.1's great helm slipping over his eyes (0 = up, STORY.VISOR.MAX = down to a
   * slit round him). `visorStyle`: what the bands look like (entities/headGear.ts sets it).
   */
  visor = 0;
  visorStyle: VisorStyle = 'helmet';
  /** 7.4: smoke (0 = clear, 1 = only a small circle around Zampanò is visible). */
  fog = 0;
  private overlayShown = false;
  private readonly screenPoint = new PixiPoint();

  constructor() {
    super();
    this.addChild(this.visorOverlay, this.overlayG);
  }

  /**
   * The visor's slit as last drawn (uiLayer px; top 0 and bottom h while the visor is up): the
   * walk's goal pointer reads it to tell a target behind a band.
   */
  get slit(): Readonly<Slit> {
    return this.visorOverlay.slit;
  }

  flash(color: number, alpha: number): void {
    this.flashColor = color;
    this.flashAlpha = alpha;
  }

  /** One logic step: the flash fades. */
  update(dt: number): void {
    this.flashAlpha = Math.max(0, this.flashAlpha - dt * 2.5);
  }

  /**
   * Draws the frame: `w` × `h` is the view; `player` is Zampanò on the stage (null without a
   * stage).
   */
  draw(w: number, h: number, player: Container | null): void {
    // The visor: the bands close in toward him, the slit stays round him (redrawn on change only).
    const visor = player && this.visor > 0.01 ? this.visor : 0;
    this.visorOverlay.update(w, h, visor > 0 ? this.playerOnScreen(player!).y : 0, visor, this.visorStyle);
    const fog = this.fog > 0.01 && !!player;
    const flash = this.flashAlpha > 0;
    // Cleared only when it shows something now or did last frame.
    if (!fog && !flash && !this.overlayShown) return;
    const g = this.overlayG;
    g.clear();
    this.overlayShown = fog || flash;
    if (fog) {
      const p = this.playerOnScreen(player!);
      const r = Math.max(w, h) * (1 - this.fog) + 34 * this.fog;
      g.rect(0, 0, w, h).fill({ color: 0x2a2228, alpha: 0.92 }).circle(p.x, p.y - 12, r).cut();
    }
    if (flash) g.rect(0, 0, w, h).fill({ color: this.flashColor, alpha: this.flashAlpha });
  }

  /** Zampanò's feet in screen (uiLayer, this overlay's parent) px, as last rendered. */
  private playerOnScreen(player: Container): PixiPoint {
    player.getGlobalPosition(this.screenPoint);
    return this.parent!.toLocal(this.screenPoint, undefined, this.screenPoint);
  }
}
