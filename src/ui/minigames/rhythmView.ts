import { Container, Graphics, Sprite } from 'pixi.js';
import { STORY } from '../../config';
import { isLandscape } from '../../core/app/display';
import { textures } from '../../core/assets';
import { spriteName } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { hex } from '../../core/util/color';
import type { BeatMark } from '../../systems/story/rhythm';
import type { CharacterKey } from '../../core/assets/manifest';
import { C, frameRect, retroBox } from '../widgets/retro';
import { BeatFigure, type BeatPose } from './beatFigure';
import { RHYTHM_BANNER, RHYTHM_CUE_HALF, RHYTHM_FRAME_HALF, RHYTHM_RAIL, rhythmSideways, rhythmTitleClear, rhythmUpright, type RhythmLayout } from './sideways';

/** What the view draws (story/minigames/rhythm.ts RhythmGame, from its state: RhythmGame.redraw). */
export interface RhythmFrame {
  /** Seconds from beat 0 (negative before it). */
  time: number;
  /** Seconds from one beat to the next. */
  interval: number;
  /** Clicks before beat 0 (the hit frame pulses on them too). */
  countIn: number;
  need: number;
  hits: number;
  /** Each beat's mark once judged (its cue gone), null while it comes. */
  marks: readonly (BeatMark | null)[];
  /** When each beat struck was struck (s): its banner rises then. */
  hitAt: readonly number[];
  /** The status line (a beat's feedback while it shows, else ''). */
  status: string;
  /** The player plays by touch: the hint says where to tap, else it names the key. */
  touch: boolean;
  /** Upright, the bottom of the story's notices over the board (0: none): the title steps aside under them. */
  noticesBottom: number;
}

/** The hint under the track: by touch, by keys. */
export const RHYTHM_HINT = { touch: 'TAP ON THE BEAT', keys: 'SPACE ON THE BEAT' } as const;

/** The hit frame pulses this close to a beat (s). */
const PULSE = 0.08;
/** A cue fades in over its first px down the track. */
const CUE_FADE = 12;
/** The banners shown at once, at most (each lives STORY.RHYTHM.BANNER.LIFE s, a beat apart). */
const BANNER_POOL = 4;

/** The score as it reads: struck of all, and the beats a win needs. */
export function rhythmScore(hits: number, beats: number, need: number): string {
  return `${hits}/${beats}  NEED ${need}`;
}

/**
 * The beat games' screen (ui/minigames/sideways.ts lays it out: rhythmUpright, rhythmSideways):
 * a dark veil over the stage, the box, the title, the hit frame and the track the cues come down,
 * Zampanò at the box's left (setFigure: ui/minigames/beatFigure.ts), the status, the score with
 * what it needs, the hint, and a banner rising beside the track on every beat struck, falling a
 * little and fading. Upright, the title steps aside while a notice is over it.
 */
export class RhythmView extends Container {
  private readonly bg = new Graphics();
  private readonly lane = new Graphics();
  private readonly title: PixelText;
  private readonly status = new PixelText('', { color: C.white, shadow: '#000000', align: 'center' }).setOrigin(0.5);
  private readonly score = new PixelText('', { color: C.yellow, shadow: '#000000' }).setOrigin(0.5, 0);
  private readonly hint = new PixelText('', { color: C.cyan, shadow: '#000000' }).setOrigin(0.5);
  private readonly cues: PixelText[] = [];
  private readonly banners: Sprite[] = [];
  private L: RhythmLayout = rhythmUpright(216, 400);
  /** The score is drawn in the colour of a win (enough beats struck). */
  private scoreWon = false;
  /** Zampanò on the board (null until the game sets him: setFigure). */
  private figure: BeatFigure | null = null;

  /** `cue`: the word on each cue (RAISE, ROW). */
  constructor(title: string, beats: number, cue: string) {
    super();
    this.title = new PixelText(title, { color: C.yellow, outline: '#120818', glow: 'self', glowAlpha: 0.3, align: 'center' }).setOrigin(0.5, 0);
    for (let k = 0; k < beats; k++) this.cues.push(new PixelText(cue, { color: C.white, outline: '#000000' }).setOrigin(0.5));
    for (let k = 0; k < BANNER_POOL; k++) {
      const s = new Sprite(textures.get(spriteName('banner', (k >> 1) % 2)));
      // Placed by its top-left corner, as the layout's zones are, not by the world prop's foot (its texture's anchor).
      s.anchor.set(0);
      s.visible = false;
      this.banners.push(s);
    }
    this.addChild(this.bg, this.lane, ...this.banners, ...this.cues, this.title, this.score, this.status, this.hint);
  }

  /** Zampanò on the board, dressed as `skin`, marching or rowing (RhythmGame.start). */
  setFigure(skin: CharacterKey, pose: BeatPose): void {
    this.figure?.destroy({ children: true });
    this.figure = new BeatFigure(skin, pose);
    // Over the veil, the box and the lane; under the banners, the cues and the texts.
    this.addChildAt(this.figure, 2);
    this.figure.position.set(this.L.figureX, this.L.figureY);
  }

  /** Places everything for a `w` x `h` screen (the track, the box and the texts; the moving parts are drawn by draw). */
  layout(w: number, h: number): void {
    const L = isLandscape(w, h) ? rhythmSideways(w, h) : rhythmUpright(w, h);
    this.L = L;
    this.figure?.position.set(L.figureX, L.figureY);
    this.bg.clear().rect(0, 0, w, h).fill({ color: 0x000000, alpha: 0.35 });
    retroBox(this.bg, L.box.x, L.box.y, L.box.w, L.box.h, C.red, C.yellow, 0.6);
    const cx = Math.round(w / 2);
    this.title.position.set(cx, L.titleY);
    this.score.position.set(cx, L.scoreY);
    this.status.position.set(cx, L.statusY);
    this.status.setStyle({ maxWidth: L.statusW });
    this.hint.position.set(cx, L.hintY);
  }

  draw(f: RhythmFrame): void {
    const L = this.L;
    const g = this.lane;
    g.clear();
    const y = L.hitY;
    const x = L.hitX;
    if (L.dy) {
      // Upright: the hit line across the box from right of Zampanò, the rails up the track.
      g.rect(L.lineX0, y - 1, L.box.x + L.box.w - 4 - L.lineX0, 2).fill(hex(C.yellow));
      const far = y - L.track - 4;
      for (const rx of [x - RHYTHM_RAIL, x + RHYTHM_RAIL]) g.rect(rx, far, 1, Math.max(0, y - RHYTHM_FRAME_HALF - 2 - far)).fill({ color: hex(C.yellow), alpha: 0.3 });
    } else {
      // Sideways: the track along the box from the frame to where the cues come in, the bar at the frame.
      g.rect(x + RHYTHM_FRAME_HALF, y + 10, L.track + RHYTHM_CUE_HALF - RHYTHM_FRAME_HALF, 1).fill({ color: hex(C.yellow), alpha: 0.4 });
      g.rect(x - 1, y - 18, 2, 36).fill(hex(C.yellow));
    }
    // The frame pulses on the beats, the count-in's too.
    const near = Math.round(f.time / f.interval);
    const onBeat = near >= -f.countIn && near < f.marks.length && Math.abs(f.time - near * f.interval) < PULSE;
    const pulse = onBeat ? RHYTHM_FRAME_HALF - 12 : 0;
    frameRect(g, x - 12 - pulse, y - 12 - pulse, 24 + pulse * 2, 24 + pulse * 2, hex(C.red));
    // The cues still to judge, down the track.
    const speed = STORY.RHYTHM.CUE_SPEED;
    this.cues.forEach((t, k) => {
      const d = (k * f.interval - f.time) * speed;
      t.visible = f.marks[k] === null && d <= L.track;
      if (!t.visible) return;
      t.alpha = Math.min(1, (L.track - d) / CUE_FADE);
      t.position.set(Math.round(x + L.dx * d), Math.round(y + L.dy * d));
    });
    this.hint.setText(f.touch ? RHYTHM_HINT.touch : RHYTHM_HINT.keys);
    this.score.setText(rhythmScore(f.hits, f.marks.length, f.need));
    const won = f.hits >= f.need;
    if (won !== this.scoreWon) {
      this.scoreWon = won;
      this.score.setStyle({ color: won ? C.green : C.yellow });
    }
    this.status.setText(f.status);
    this.title.visible = rhythmTitleClear(L, f.noticesBottom);
    this.figure?.draw(f.time, f.hitAt[f.hitAt.length - 1] ?? -Infinity, f.hits);
    this.drawBanners(f);
  }

  /** The banners of the last beats struck: each where its beat put it, fallen a little, fading, never below the floor. */
  private drawBanners(f: RhythmFrame): void {
    const L = this.L;
    const B = STORY.RHYTHM.BANNER;
    for (const s of this.banners) s.visible = false;
    for (let i = Math.max(0, f.hitAt.length - BANNER_POOL); i < f.hitAt.length; i++) {
      const age = f.time - f.hitAt[i]!;
      if (age < 0 || age >= B.LIFE) continue;
      const s = this.banners[i % BANNER_POOL]!;
      const zone = L.tearZones[i % 2]!;
      const top = L.tearTop + ((i * 53) % (L.tearBand + 1));
      s.visible = true;
      s.alpha = 1 - age / B.LIFE;
      s.position.set(zone.x + ((i * 37) % (Math.max(0, zone.w) + 1)), Math.round(Math.min(top + age * B.FALL, L.tearFloor - RHYTHM_BANNER.H)));
    }
  }
}
