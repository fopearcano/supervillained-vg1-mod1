import { Container, Graphics } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { PixelText } from '../../core/render/text/pixelText';
import { hex } from '../../core/util/color';
import { C, frameRect } from '../widgets/retro';
import { SIDEWAYS_TOP, type Rect } from './sideways';

/** The banner's padding around its line, and the room kept free either side of it (px). */
const PAD = 6;
const MARGIN = 12;

/** The banner's height for a line `textH` tall (what a game's bannerTop is asked to make room for). */
export function bannerHeight(textH: number): number {
  return textH + PAD * 2;
}

/**
 * Where the end of a mini-game shows its line (pure: tests/minigameFrame.test.ts): a plate across
 * the board's middle, under the HUD's band sideways, or with its top at `at` when the game asks
 * (MiniGame.bannerTop), kept on the screen. `textW` / `textH` are the line's measured size.
 */
export function bannerRect(w: number, h: number, textW: number, textH: number, at: number | null = null): Rect {
  const bw = Math.min(w - MARGIN * 2, textW + PAD * 2);
  const bh = bannerHeight(textH);
  const top = isLandscape(w, h) ? SIDEWAYS_TOP : 0;
  const y = at === null ? Math.round(top + (h - top) * 0.45 - bh / 2) : Math.round(Math.max(top, Math.min(at, h - bh)));
  return { x: Math.round((w - bw) / 2), y, w: bw, h: bh };
}

/** The widest a banner's line may run (px), so the plate keeps MARGIN either side of it. */
export function bannerTextWidth(w: number): number {
  return w - MARGIN * 2 - PAD * 2;
}

/** The gap between the banner's line and its sub-lines (px). */
const SUB_GAP = 3;

/** How the game ended: won (a green frame), won roughly (yellow: a smaller reward) or lost (orange). */
export type BannerTone = 'won' | 'rough' | 'lost';

/** The size of the banner's text: its line, and under it SUB_GAP apart its sub-lines if any (pure). */
export function bannerBlock(line: { w: number; h: number }, sub: { w: number; h: number } | null): { w: number; h: number } {
  return { w: Math.max(line.w, sub?.w ?? 0), h: line.h + (sub ? SUB_GAP + sub.h : 0) };
}

/**
 * The end of a mini-game held on its board (story/minigames/miniGame.ts, MiniGameStep): its line
 * on a plate, bordered green when it was won, yellow when it was won roughly (with what went wrong
 * and A SMALLER REWARD under the line, in yellow, unless the game words its rough end itself) and
 * orange when it was lost.
 */
export class ResultBanner extends Container {
  private readonly plate = new Graphics();
  private readonly line: PixelText;
  private readonly sub: PixelText;
  /** How it ended (the frame's colour). */
  tone: BannerTone = 'won';
  /** The lines under the main one ('': none). */
  subText = '';
  /** The plate as last laid out (the retry buttons stand under it; the tests read it). */
  rect: Rect = { x: 0, y: 0, w: 0, h: 0 };
  private shownW = -1;
  /** Where the game wants the plate's top for a banner `bh` tall (null: the board's middle), asked at every layout. */
  private place: (bh: number) => number | null = () => null;

  constructor() {
    super();
    this.line = new PixelText('', { color: C.white, shadow: '#000000', align: 'center' }).setOrigin(0.5);
    this.sub = new PixelText('', { color: C.yellow, shadow: '#000000', align: 'center' }).setOrigin(0.5);
    this.addChild(this.plate, this.line, this.sub);
  }

  show(text: string, tone: BannerTone, w: number, h: number, place?: (bh: number) => number | null, sub = ''): void {
    this.tone = tone;
    this.subText = sub;
    if (place) this.place = place;
    this.line.setText(text);
    this.sub.setText(sub);
    this.sub.visible = sub !== '';
    this.shownW = -1;
    this.layout(w, h);
  }

  layout(w: number, h: number): void {
    if (w !== this.shownW) {
      this.shownW = w;
      this.line.setStyle({ maxWidth: bannerTextWidth(w) });
      this.sub.setStyle({ maxWidth: bannerTextWidth(w) });
    }
    const line = { w: this.line.textWidth, h: this.line.textHeight };
    const block = bannerBlock(line, this.subText ? { w: this.sub.textWidth, h: this.sub.textHeight } : null);
    const r = bannerRect(w, h, block.w, block.h, this.place(bannerHeight(block.h)));
    this.rect = r;
    this.plate.clear();
    this.plate.rect(r.x, r.y, r.w, r.h).fill({ color: 0x000000, alpha: 0.82 });
    frameRect(this.plate, r.x, r.y, r.w, r.h, hex(this.tone === 'won' ? C.green : this.tone === 'rough' ? C.yellow : C.orange));
    const cx = Math.round(r.x + r.w / 2);
    this.line.position.set(cx, Math.round(r.y + PAD + line.h / 2));
    if (this.subText) this.sub.position.set(cx, Math.round(r.y + PAD + line.h + SUB_GAP + this.sub.textHeight / 2));
  }
}
