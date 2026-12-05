import { STORY } from '../../../config';
import { PixelText } from '../../../core/render/text/pixelText';
import type { LoopPart } from '../../../systems/story/funkLoop';
import { BAND_ART, PART_REST } from './bandArt';
import { Container, Graphics, Sprite, type Texture } from 'pixi.js';

/** The Book's paper colours (ui/screens/story/bookScene.ts). */
export const PAPER = {
  ink: '#3a2410',
  head: '#8a2a10',
  faint: '#a07840',
  pad: 0xe8d0a0,
  padOn: 0xd4e4a8,
  padOut: 0xdcc8a0,
  edge: 0xa07840,
  focus: 0x8a2a10,
} as const;

/** A pad's state in the funk loop: not playing, playing, dropped out; `asked`: changing on the next beat. */
export type PadLoop = { on: boolean; asked: boolean } | null;

/**
 * One instrument on the band's page: its drawing, which moves when it is struck (sound or none),
 * and its short name; locked, a question mark and the level it waits in. The page lays it out,
 * hit-tests it and strikes it.
 */
export class BandPad extends Container {
  /** Size (logical px), set by layout. */
  w = 60;
  h = 60;
  private readonly frame = new Graphics();
  private readonly art = new Container();
  private readonly streak = new Graphics();
  private readonly main: Sprite;
  /** The moving part: the pulley's wheel frames, the pestle, the chalk stub, the rings' frames. */
  private readonly part: Sprite | null;
  private readonly nameText: PixelText;
  private readonly lockMark = new PixelText('?', { color: PAPER.faint, scale: 2 }).setOrigin(0.5);
  private readonly tag = new PixelText('', { color: PAPER.head }).setOrigin(0, 0);
  private anim = 0;
  private time = 0;
  private artScale = 1;
  focused = false;
  loop: PadLoop = null;
  /** The radiator's beat pulse (0-1), set by the page while the loop plays. */
  pulse = 0;

  constructor(
    readonly kind: LoopPart,
    readonly unlocked: boolean,
    short: string,
    /** The locked pad's line ("LEVEL 3"). */
    lockedLabel: string,
  ) {
    super();
    this.nameText = new PixelText(unlocked ? short : lockedLabel, { color: unlocked ? PAPER.ink : PAPER.faint }).setOrigin(0.5, 0);
    this.main = new Sprite(this.mainTexture());
    this.main.anchor.set(0.5);
    this.part = unlocked ? this.makePart() : null;
    this.art.addChild(this.streak, this.main);
    if (this.part) this.art.addChild(this.part);
    this.addChild(this.frame, this.art, this.lockMark, this.nameText, this.tag);
    this.art.visible = unlocked;
    this.lockMark.visible = !unlocked;
  }

  private mainTexture(): Texture {
    switch (this.kind) {
      case 'echo-bucket':
        return BAND_ART.bucket();
      case 'squeak-pulley':
        return BAND_ART.pulley(0);
      case 'silver-trumpet':
        return BAND_ART.trumpet();
      case 'last-chalk':
        return BAND_ART.board();
      case 'campaign-pot':
        return BAND_ART.pot();
      case 'mail-rings':
        return BAND_ART.mail(0);
      case 'radiator':
        return BAND_ART.radiator();
    }
  }

  private makePart(): Sprite | null {
    const tex = this.kind === 'last-chalk' ? BAND_ART.stub() : this.kind === 'campaign-pot' ? BAND_ART.pestle() : null;
    if (!tex) return null;
    const s = new Sprite(tex);
    s.anchor.set(0.5);
    return s;
  }

  /** Lays the pad out at its size: the drawing as big as it fits (1x or 2x), the name under it. */
  layout(w: number, h: number): void {
    this.w = Math.round(w);
    this.h = Math.round(h);
    const labelH = 10;
    const areaW = this.w - 6;
    const areaH = this.h - labelH - 6;
    const tw = this.main.texture.width;
    const th = this.main.texture.height;
    this.artScale = Math.max(1, Math.min(2, Math.floor(Math.min(areaW / tw, areaH / th))));
    this.art.scale.set(this.artScale);
    this.art.position.set(Math.round(this.w / 2), Math.round(3 + areaH / 2));
    this.lockMark.position.set(Math.round(this.w / 2), Math.round(3 + areaH / 2));
    this.nameText.position.set(Math.round(this.w / 2), this.h - labelH);
    // A name too wide for the pad is left to the page's caption.
    this.nameText.visible = this.nameText.textWidth <= this.w - 4;
    this.tag.position.set(3, 3);
    this.placeParts(0);
    this.draw();
  }

  /** Inside the pad (the page's coordinates). */
  contains(x: number, y: number): boolean {
    return x >= this.x && x < this.x + this.w && y >= this.y && y < this.y + this.h;
  }

  /** Struck: it moves (even with the sound off). */
  hit(): void {
    if (!this.unlocked) return;
    this.anim = STORY.BAND.PAD_ANIM;
  }

  private drawn = '';

  /** The frame, the loop's colour and tag: redrawn only when they change. */
  private draw(): void {
    const l = this.loop;
    const blink = !!l?.asked && Math.floor(this.time * 6) % 2 === 0;
    const key = `${this.w}x${this.h}|${this.focused}|${l ? `${l.on}${l.asked}` : '-'}|${blink}`;
    if (key === this.drawn) return;
    this.drawn = key;
    const g = this.frame.clear();
    const fill = l ? (l.on ? PAPER.padOn : PAPER.padOut) : PAPER.pad;
    g.rect(0, 0, this.w, this.h).fill(fill);
    const edge = this.focused || blink ? PAPER.focus : PAPER.edge;
    const width = this.focused ? 2 : 1;
    g.rect(0, 0, this.w, width).fill(edge);
    g.rect(0, this.h - width, this.w, width).fill(edge);
    g.rect(0, 0, width, this.h).fill(edge);
    g.rect(this.w - width, 0, width, this.h).fill(edge);
    this.art.alpha = l && !l.on ? 0.35 : 1;
    this.tag.setText(l && this.unlocked ? (l.on ? 'ON' : 'OUT') : '');
  }

  /** The moving parts at progress `p` (0 rest, 0-1 struck). */
  private placeParts(p: number): void {
    const s = Math.sin(Math.PI * Math.min(1, p));
    this.main.position.set(0, 0);
    this.main.scale.set(1);
    this.main.rotation = 0;
    this.streak.clear();
    switch (this.kind) {
      case 'echo-bucket': {
        // It jumps, and squashes as it lands.
        this.main.position.y = -Math.round(6 * s);
        const land = p > 0.75 ? (p - 0.75) / 0.25 : 0;
        this.main.scale.set(1 + 0.12 * Math.sin(Math.PI * land), 1 - 0.14 * Math.sin(Math.PI * land));
        break;
      }
      case 'squeak-pulley':
        this.main.texture = BAND_ART.pulley(p > 0 ? Math.floor(p * 8) : 0);
        break;
      case 'silver-trumpet':
        // The bell comes up and flares.
        this.main.rotation = -0.18 * s;
        this.main.scale.set(1 + 0.1 * s);
        break;
      case 'last-chalk': {
        // The stub scrapes across the board and leaves a stroke.
        const x0 = PART_REST['last-chalk'].x;
        const x = Math.round(x0 + 12 * Math.min(1, p * 1.6));
        if (this.part) this.part.position.set(x, PART_REST['last-chalk'].y - (p > 0.62 ? 1 : 0));
        if (p > 0) this.streak.rect(x0 - 3, 7, x - x0 + 2, 1).fill({ color: 0xe8e4d8, alpha: 1 - p * 0.6 });
        break;
      }
      case 'campaign-pot': {
        // The pestle comes down on the dent; the pot shudders.
        const down = p > 0 && p < 0.3 ? p / 0.3 : p >= 0.3 ? Math.max(0, 1 - (p - 0.3) / 0.5) : 0;
        if (this.part) {
          const rest = PART_REST['campaign-pot'];
          this.part.position.set(rest.x - Math.round(4 * down), rest.y + Math.round(10 * down));
          this.part.rotation = 0.5 * down;
        }
        this.main.position.x = p > 0.25 && p < 0.9 ? (Math.floor(this.time * 30) % 2 ? 1 : -1) : 0;
        break;
      }
      case 'mail-rings':
        this.main.texture = BAND_ART.mail(p > 0 ? Math.floor(p * 10) % 2 : 0);
        this.main.position.x = p > 0 ? (Math.floor(p * 10) % 2 ? 1 : -1) : 0;
        break;
      case 'radiator':
        this.main.position.x = p > 0 && p < 0.5 ? (Math.floor(p * 16) % 2 ? 1 : -1) : 0;
        this.main.scale.set(1 + 0.04 * this.pulse);
        break;
    }
  }

  update(dt: number): void {
    this.time += dt;
    if (this.anim > 0) this.anim = Math.max(0, this.anim - dt);
    const p = this.anim > 0 ? 1 - this.anim / STORY.BAND.PAD_ANIM : 0;
    if (this.unlocked) this.placeParts(p);
    this.draw();
  }
}
