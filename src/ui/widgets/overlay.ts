/** A full-screen overlay scene over the game (the title's and the walk's menus) and its big title text. */
import type { Game } from '../../core/app/game';
import { PixelText } from '../../core/render/text/pixelText';
import type { Scene } from '../../core/scene/scene';
import { Container, Graphics } from 'pixi.js';

/** Shared bits for the menu-like overlays. */
export abstract class Overlay implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  protected readonly dim = new Graphics();
  protected w = 216;
  protected h = 400;
  protected time = 0;

  constructor(
    protected readonly game: Game,
    protected readonly dimAlpha: number,
  ) {
    this.root.addChild(this.dim);
  }

  resize(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.dim.clear().rect(0, 0, w, h).fill({ color: 0x000000, alpha: this.dimAlpha });
    this.layout();
  }

  protected abstract layout(): void;

  update(dt: number): void {
    this.time += dt;
  }
}

export const big = (text: string, color: string, scale: number, extra: Partial<ConstructorParameters<typeof PixelText>[1]> = {}) =>
  new PixelText(text, { color, scale, outline: '#120818', glow: 'self', glowAlpha: 0.3, ...extra }).setOrigin(0.5, 0.5);
