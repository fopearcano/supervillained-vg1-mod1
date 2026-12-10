import { Container, Sprite, type DestroyOptions } from 'pixi.js';
import { TITLE } from '../../../config';
import { TextGlitchFilter } from '../../../core/render/filters/textGlitchFilter';
import { PixelText } from '../../../core/render/text/pixelText';
import { logoTexture, logoWidth, type LogoStyle } from '../../widgets/logo';
import { C } from '../../widgets/retro';

const LOGO_TEXT = 'SUPERVILLAINED';
const LOGO_STYLE: LogoStyle = { colors: ['#f2ffb0', '#d4ff3a', '#9ccc1a'], outline: '#120818', shadow: '#2a4a08', glow: '#d4ff3a' };

/**
 * The title's lettering (SUPERVILLAINED + CRUSADER), glitching now and then: it carries the
 * TextGlitchFilter. It stays at (0, 0); TitleScene places the logo and the edition title.
 */
export class TitleLogo extends Container {
  /** The logo: always one line (see ui/widgets/logo.ts). */
  private readonly title = new Sprite();
  private titleScale = 0;
  /** Edition title under the logo. */
  private readonly edition: PixelText;
  private readonly titleGlitch = new TextGlitchFilter();
  private textBurstLeft = 0;
  private nextTextBurst = 1.2;

  constructor() {
    super();
    // The title overlays' big('CRUSADER', C.hotPink, 1, { letterSpacing: 6, glow: C.hotPink, glowAlpha: 0.5 }).
    this.edition = new PixelText('CRUSADER', {
      color: C.hotPink,
      scale: 1,
      outline: '#120818',
      glow: C.hotPink,
      glowAlpha: 0.5,
      letterSpacing: 6,
    }).setOrigin(0.5, 0.5);
    this.addChild(this.title, this.edition);
    this.filters = [this.titleGlitch];
  }

  /** The logo's scale in `w` px: one line, as big as fits (at most `max`), with 4 px to spare on each side. */
  static scaleFor(w: number, max = 4): number {
    return [4, 3, 2, 1].find((sc) => sc <= max && logoWidth(LOGO_TEXT) * sc + 8 <= w) ?? 1;
  }

  /** One line, as big as fits: triple size on wide screens, double on phones (186 px); at most `max`. */
  fitWidth(w: number, max = 4): void {
    const scale = TitleLogo.scaleFor(w, max);
    if (scale !== this.titleScale) {
      this.titleScale = scale;
      this.title.texture = logoTexture(LOGO_TEXT, scale, LOGO_STYLE);
      this.title.anchor.set(0.5);
    }
  }

  /** The logo's height on screen. */
  get logoHeight(): number {
    return this.title.height;
  }

  /** The logo centred at (cx, titleY), the edition title at (cx, editionY). */
  place(cx: number, titleY: number, editionY: number): void {
    this.title.position.set(cx, titleY);
    this.edition.position.set(cx, editionY);
  }

  /** Glitchy entrance: jitter for the first moments (`time`: the title's clock, `cx`: the lettering's centre). */
  enter(time: number, cx: number): void {
    const jitter = time < 0.9 ? Math.round((Math.random() * 2 - 1) * 4 * (1 - time / 0.9)) : 0;
    this.title.x = cx + jitter;
    this.edition.x = cx - jitter;
    this.edition.visible = time > 0.25;
  }

  /** The title's lettering glitches in short bursts, with a faint shiver in between. */
  animateGlitch(dt: number, time: number): void {
    const f = this.titleGlitch;
    const rnd = (r: readonly number[]) => r[0]! + Math.random() * (r[1]! - r[0]!);
    f.time = time;
    this.nextTextBurst -= dt;
    if (this.nextTextBurst <= 0) {
      this.nextTextBurst = rnd(TITLE.TEXT_GLITCH_EVERY);
      this.textBurstLeft = rnd(TITLE.TEXT_GLITCH_TIME);
    }
    this.textBurstLeft -= dt;
    f.burst = this.textBurstLeft > 0 ? rnd(TITLE.TEXT_GLITCH_BURST) : 0;
    f.idle = TITLE.TEXT_GLITCH_IDLE;
  }

  /** The lettering's glitch goes with it (PIXI leaves a container's filters alone when it is destroyed). */
  override destroy(options?: DestroyOptions): void {
    this.titleGlitch.destroy();
    super.destroy(options);
  }
}
