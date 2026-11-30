import type { Game } from '../../../core/app/game';
import { textures } from '../../../core/assets';
import { spriteName } from '../../../core/assets/manifest';
import { PixelText, type Span } from '../../../core/render/text/pixelText';
import type { Scene } from '../../../core/scene/scene';
import { C } from '../../widgets/retro';
import { Container, Graphics, Sprite } from 'pixi.js';

/** Full-screen card with stacked texts; tap to continue. */
export class StoryCardScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  private readonly bg = new Graphics();
  private readonly items: Array<{ t: PixelText | Sprite; gap: number }> = [];
  private readonly tap = new PixelText('TAP TO CONTINUE', { color: C.yellow, shadow: '#000000' }).setOrigin(0.5);
  private time = 0;

  constructor(
    private readonly game: Game,
    private readonly bgColor: number,
    lines: Array<{ text: string | Span[]; color?: string; scale?: number; gap?: number; align?: 'center' | 'justify' | 'left'; portrait?: boolean }>,
    private readonly onDone: () => void,
  ) {
    this.root.addChild(this.bg);
    for (const l of lines) {
      if (l.portrait) {
        const s = new Sprite(textures.get(spriteName('professorFace')));
        s.scale.set(2);
        s.anchor.set(0.5, 0);
        this.items.push({ t: s, gap: l.gap ?? 8 });
        this.root.addChild(s);
        continue;
      }
      const t = new PixelText(l.text, {
        color: l.color ?? C.white,
        scale: l.scale ?? 1,
        outline: (l.scale ?? 1) > 1 ? '#120818' : null,
        shadow: (l.scale ?? 1) > 1 ? null : '#000000',
        glow: (l.scale ?? 1) > 1 ? 'self' : null,
        glowAlpha: 0.3,
        align: l.align ?? 'center',
        lineGap: 4,
      }).setOrigin(0.5, 0);
      this.items.push({ t, gap: l.gap ?? 8 });
      this.root.addChild(t);
    }
    this.root.addChild(this.tap);
  }

  resize(w: number, h: number): void {
    this.bg.clear().rect(0, 0, w, h).fill(this.bgColor);
    let total = 0;
    for (const it of this.items) {
      if (it.t instanceof PixelText) it.t.setStyle({ maxWidth: w - 20 });
      total += (it.t instanceof PixelText ? it.t.textHeight : it.t.height) + it.gap;
    }
    let y = Math.max(16, Math.round(h * 0.45 - total / 2));
    for (const it of this.items) {
      it.t.position.set(Math.round(w / 2), y);
      y += (it.t instanceof PixelText ? it.t.textHeight : it.t.height) + it.gap;
    }
    this.tap.position.set(Math.round(w / 2), h - 24);
  }

  update(dt: number): void {
    this.time += dt;
    this.tap.visible = this.time > 0.8 && Math.floor(this.time * 2.5) % 2 === 0;
    const input = this.game.input;
    const taps = input.consumeTaps().length > 0;
    if (this.time > 0.6 && (taps || input.consumeContinue())) this.onDone();
  }
}
