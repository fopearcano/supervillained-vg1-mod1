import { Container, Graphics, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import { spriteName } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect, retroBox } from '../widgets/retro';
import { hex } from '../../core/util/color';

/** One beat of a choice-mode round: which side holds the right gesture, and the decoy. */
export interface RhythmBeat {
  correct: string;
  decoy: string;
  side: 0 | 1;
}

/** What the view reads at the end of the game's update (story/minigames/rhythm.ts RhythmGame). */
export interface RhythmFrame {
  w: number;
  h: number;
  dt: number;
  time: number;
  lineY: number;
  speed: number;
  /** Time from the nearest beat. */
  dtBeat: number;
  /** The nearest beat. */
  near: number;
  mode: 'choice' | 'single';
  beats: number;
  hits: number;
  beatAt(k: number): number;
  judged: ReadonlySet<number>;
  layoutBeats: readonly RhythmBeat[];
  /** The status line (feedback, or the order to follow). */
  status: string;
}

/**
 * The beat games' screen: backdrop, hit lane, the cues coming down, the two gesture labels,
 * score, status and the tears (or banners) that fall on every hit.
 */
export class RhythmView extends Container {
  private readonly bg = new Graphics();
  private readonly lane = new Graphics();
  private readonly title: PixelText;
  private readonly status = new PixelText('', { color: C.white, shadow: '#000000', align: 'center' }).setOrigin(0.5);
  private readonly score = new PixelText('', { color: C.yellow, shadow: '#000000' }).setOrigin(0.5, 0);
  private readonly left = new PixelText('', { color: C.cyan, shadow: '#000000' }).setOrigin(0.5);
  private readonly right = new PixelText('', { color: C.cyan, shadow: '#000000' }).setOrigin(0.5);
  private readonly cues: PixelText[] = [];
  private readonly tears: Sprite[] = [];

  /** `cue`: the word on each cue in single mode (RAISE when unset). */
  constructor(title: string, mode: 'choice' | 'single', beats: number, cue: string | undefined) {
    super();
    this.title = new PixelText(title, { color: C.yellow, outline: '#120818', glow: 'self', glowAlpha: 0.3, align: 'center' }).setOrigin(0.5, 0);
    for (let k = 0; k < beats; k++) {
      const t = new PixelText(mode === 'choice' ? '' : (cue ?? 'RAISE'), { color: C.white, outline: '#000000' }).setOrigin(0.5);
      this.cues.push(t);
    }
    for (let k = 0; k < 14; k++) {
      const s = new Sprite(textures.get(spriteName(mode === 'choice' ? 'tear' : 'banner', mode === 'choice' ? 0 : k % 2)));
      s.visible = false;
      this.tears.push(s);
    }
    this.addChild(this.bg, this.lane, ...this.tears, ...this.cues, this.title, this.score, this.status, this.left, this.right);
  }

  /** Places everything for a `w` x `h` screen; the tears go back to their places (their fall starts over). */
  layout(w: number, h: number): void {
    this.bg.clear().rect(0, 0, w, h).fill({ color: 0x000000, alpha: 0.35 });
    retroBox(this.bg, 6, h - 120, w - 12, 100, C.red, C.yellow, 0.6);
    this.title.position.set(Math.round(w / 2), 74);
    this.score.position.set(Math.round(w / 2), h - 114);
    this.status.position.set(Math.round(w / 2), h - 140);
    this.left.position.set(Math.round(w * 0.28), h - 40);
    this.right.position.set(Math.round(w * 0.72), h - 40);
    this.tears.forEach((s, k) => s.position.set(14 + ((k * 37) % (w - 28)), 100 + ((k * 53) % 120)));
  }

  /** A hit: the next tear (or banner) shows, from where it is. */
  showTear(hits: number): void {
    const t = this.tears[hits % this.tears.length]!;
    t.visible = true;
    t.alpha = 1;
  }

  draw(f: RhythmFrame): void {
    const { w, h, dt, lineY, speed, dtBeat, near } = f;
    // Draw lane + cues
    const g = this.lane;
    g.clear();
    g.rect(10, lineY - 1, w - 20, 2).fill(hex(C.yellow));
    const pulse = Math.abs(dtBeat) < 0.08 ? 3 : 0;
    frameRect(g, w / 2 - 12 - pulse, lineY - 12 - pulse, 24 + pulse * 2, 24 + pulse * 2, hex(C.red));
    this.cues.forEach((t, k) => {
      const y = lineY - (f.beatAt(k) - f.time) * speed;
      t.visible = y > 90 && y < h && !f.judged.has(k);
      const b = f.layoutBeats[k]!;
      if (f.mode === 'choice') t.setText(b.side === 0 ? `${b.correct} | ${b.decoy}` : `${b.decoy} | ${b.correct}`);
      t.position.set(Math.round(w / 2), Math.round(y));
    });
    // Current choice labels on the two buttons
    if (f.mode === 'choice') {
      const k = Math.max(0, Math.min(f.beats - 1, near));
      const b = f.layoutBeats[k]!;
      this.left.setText(`< ${b.side === 0 ? b.correct : b.decoy}`);
      this.right.setText(`${b.side === 1 ? b.correct : b.decoy} >`);
    } else {
      this.left.setText('TAP ON THE BEAT');
      this.right.setText('');
    }
    this.score.setText(`${f.hits}/${f.beats}`);
    this.status.setText(f.status);
    this.status.setStyle({ maxWidth: w - 16 });
    for (const s of this.tears) if (s.visible) s.y += dt * 20;
  }
}
