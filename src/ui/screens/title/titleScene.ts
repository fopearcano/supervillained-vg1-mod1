import { TITLE } from '../../../config';
import type { Game } from '../../../core/app/game';
import { isLandscape } from '../../../core/app/display';
import { destroyBlur } from '../../../core/render/filters/blur';
import type { TitleGlitchFilter } from '../../../core/render/filters/titleGlitchFilter';
import { pixelFont } from '../../../core/render/text/pixelFont';
import { PixelText } from '../../../core/render/text/pixelText';
import { nextLives } from '../../../systems/greenZone/lives';
import { DiscoLights } from '../../effects/discoLights';
import { Menu, type MenuItem } from '../../widgets/menu';
import { Overlay } from '../../widgets/overlay';
import { C } from '../../widgets/retro';
import { fitLine } from '../../text/format';
import { LivesCounter } from './livesCounter';
import { MenuShine } from './menuShine';
import { TitleLogo } from './titleLogo';
import { TitlePortrait } from './titlePortrait';
import { BlurFilter } from 'pixi.js';

/**
 * The rows a title has besides OPTIONS and QUIT: an omitted action means no row. The full game
 * gives NEW GAME, CONTINUE, COUCH and GLOSSARY; the Green Zone test edition PLAY and its tag.
 */
export interface TitleRows {
  newGame?: () => void;
  /** PLAY: the Green Zone walk alone (the test edition). */
  play?: () => void;
  cont?: () => void;
  /** The saved story at a glance (Zampanò's "account"). */
  couch?: () => void;
  glossary?: () => void;
  /** Where Continue goes ("LEVEL 3: 3.2 ..."), or null (or omitted) when there is no saved story. */
  continueLabel?: string | null;
  /**
   * A short line under the title, longest first: the first that fits the screen is shown (the test
   * edition's "TEST: THE GREEN ZONE", "TEST: GREEN ZONE" on the narrowest); none without it.
   */
  tag?: readonly string[];
}

export interface TitleActions extends TitleRows {
  options: () => void;
  quit: () => void;
  /** SUPERVOID.CODE tapped (the publisher's site). */
  publisher: () => void;
  /** The background's glitch filter, animated by the title (mostly vertical bursts). */
  glitch?: TitleGlitchFilter;
}

/**
 * Title page over the blurred, glitching Green Zone: the SUPERVILLAINED logo and CRUSADER at the
 * top (and the test edition's tag under them), Zampanò's portrait, the rows (NEW GAME / CONTINUE /
 * COUCH / OPTIONS / GLOSSARY / QUIT in the full game), SUPERVOID.CODE at the bottom.
 * (The "You've been supervillained" logo is kept for the end of each level: SupervillainedScene.)
 */
export class TitleScene extends Overlay {
  /** Disco lights on the title music's beat, over the backdrop and under everything else. */
  private readonly lights = new DiscoLights();
  /** Zampanò's animated portrait over the buttons. */
  private readonly portrait = new TitlePortrait();
  private burstLeft = 0;
  private nextBurst = 1;
  /** The title's lettering (SUPERVILLAINED + CRUSADER), glitching now and then. */
  private readonly logo: TitleLogo;
  /** Where Continue goes. */
  private readonly best: PixelText;
  /** The lives counter right of INSERT BRAIN (tap, or LEFT/RIGHT): more lives, less speed. */
  private readonly livesCounter = new LivesCounter();
  /** A slow glint crossing one button now and then (masked to that button). */
  private readonly menuShine = new MenuShine();
  /** Under INSERT BRAIN, blinking with it. */
  private readonly speedText = new PixelText('LIFE FOR SPEED', { color: '#8ad4ff', shadow: '#000000', letterSpacing: 1 }).setOrigin(0.5, 0);
  private readonly menu: Menu;
  /** The test edition's line under CRUSADER ("TEST: THE GREEN ZONE"), or null (the full game). */
  private readonly tag: PixelText | null;
  /** Its spacing between letters when it fits (none, or a shorter text, on narrow screens: fitTag). */
  private static readonly TAG_SPACING = 1;
  /** Publisher line (a link to its site): the smallest crisp size of the pixel font. */
  private readonly footer = new PixelText('SUPERVOID.CODE', { color: C.green, shadow: '#000000', letterSpacing: 1 }).setOrigin(0.5, 1);
  /** Its slow glow: a blurred pale copy behind it, breathing. */
  private readonly footerGlow = new PixelText('SUPERVOID.CODE', {
    color: TITLE.FOOTER_GLOW_COLOR,
    outline: TITLE.FOOTER_GLOW_COLOR,
    outlineWidth: 2,
    letterSpacing: 1,
  }).setOrigin(0.5, 1);
  /** The glow's blur (destroyed in exit). */
  private readonly footerBlur: BlurFilter;
  /** Seconds left of the footer's flash after a tap. */
  private footerFlash = 0;
  /** Where the lettering is centred (the middle; sideways, the middle of the left side). */
  private logoCx = 0;

  constructor(
    game: Game,
    private readonly actions: TitleActions,
  ) {
    super(game, 0.15);
    this.logo = new TitleLogo();
    const canContinue = actions.continueLabel != null;
    // Under the buttons, blinking like an arcade cabinet's INSERT COIN.
    this.best = new PixelText('INSERT BRAIN', { color: C.white, shadow: '#000000', letterSpacing: 1 }).setOrigin(0.5, 0);
    const rows: Array<[label: string, action: (() => void) | undefined, color: string]> = [
      ['NEW GAME', actions.newGame, C.red],
      ['PLAY', actions.play, C.red],
      // Always yellow: with no saved story, CONTINUE simply starts it (see Flow.toTitle).
      ['CONTINUE', actions.cont, C.yellow],
      ['COUCH', actions.couch, C.orange],
      ['OPTIONS', actions.options, C.cyan],
      ['GLOSSARY', actions.glossary, C.violet],
      ['QUIT', actions.quit, C.pink],
    ];
    const items: MenuItem[] = rows.flatMap(([label, action, color]) => (action ? [{ label, action, color }] : []));
    this.menu = new Menu(items, 150, 18, 6);
    const cont = items.findIndex((item) => item.label === 'CONTINUE');
    if (canContinue && cont >= 0) this.menu.selected = cont;
    const tag = actions.tag?.[0];
    this.tag = tag ? new PixelText(tag, { color: C.yellow, outline: '#000000', letterSpacing: TitleScene.TAG_SPACING }).setOrigin(0.5, 0) : null;
    this.footerBlur = new BlurFilter({ strength: TITLE.FOOTER_GLOW_BLUR, quality: 3, resolution: 1 });
    this.footerGlow.filters = [this.footerBlur];
    this.best.setOrigin(0, 0);
    this.root.addChild(
      this.logo,
      this.portrait,
      this.best,
      this.livesCounter,
      this.speedText,
      this.menu.root,
      this.menuShine,
      this.footerGlow,
      this.footer,
    );
    if (this.tag) this.root.addChild(this.tag);
    // Right over the dim (index 0): the backdrop is lit, the lettering and buttons are not.
    this.root.addChildAt(this.lights.root, 1);
    this.showLives();
  }

  protected layout(): void {
    const { w, h } = this;
    this.lights.resize(w, h);
    if (isLandscape(w, h)) {
      this.layoutSideways(w, h);
      return;
    }
    this.logo.fitWidth(w);
    const cx = Math.round(w / 2);
    this.logoCx = cx;
    // The title near the top (TITLE.TOP). Under it, one block (the portrait, the buttons, INSERT
    // BRAIN with its lives counter, LIFE FOR SPEED) centered between CRUSADER and the publisher
    // line: the same space above and below it.
    const halfTitle = Math.round(this.logo.logoHeight / 2);
    const titleY = Math.round(h * TITLE.TOP) + halfTitle;
    const editionY = titleY + halfTitle + 10;
    // The test edition's tag right under CRUSADER, inside the header, fitted to the width.
    const tagY = editionY + 11;
    this.fitTag(w);
    const headerBottom = this.tag ? tagY + this.tag.textHeight + 2 : editionY + 5;
    this.tag?.position.set(cx, tagY);
    const footerTop = h - 6 - this.footer.textHeight;
    const rowH = 12;
    const below = TITLE.DOG_MENU_GAP + this.menu.contentHeight + TITLE.INSERT_BRAIN_GAP + rowH + 5 + this.speedText.textHeight;
    const space = footerTop - headerBottom;
    // The portrait takes DOG_WIDTH of the screen, smaller if the block would not fit (short screens).
    const maxDogH = space - below - 2 * TITLE.BLOCK_MIN_MARGIN;
    const dogW = Math.max(24, Math.min(Math.round(w * TITLE.DOG_WIDTH), Math.floor(maxDogH / TITLE.DOG_ASPECT)));
    const dogH = this.portrait.layoutDog(dogW);
    // The animated portrait's frame has a sliver of transparent space over the dog's head (the
    // crop margin): center what is seen, not the frame.
    const my = TITLE.DOG_CROP_MARGIN[1];
    const topPad = Math.round((dogH * my) / (1 + 2 * my));
    const margin = Math.max(0, Math.round((space - (dogH - topPad) - below) / 2));
    const dogY = headerBottom + margin - topPad;
    const menuY = dogY + dogH + TITLE.DOG_MENU_GAP;
    const bestY = menuY + this.menu.contentHeight + TITLE.INSERT_BRAIN_GAP;
    const speedY = bestY + rowH + 5;
    this.logo.place(cx, titleY, editionY);
    this.portrait.placeDog(cx, dogY);
    this.menu.layout(w / 2, menuY);
    this.layoutLives(cx, bestY, rowH);
    this.speedText.position.set(cx, speedY);
    this.footer.position.set(cx, h - 6);
    this.footerGlow.position.set(cx, h - 6);
  }

  /**
   * A phone held sideways (OPTIONS > LANDSCAPE): the lettering, the portrait and the publisher
   * line on the left; the buttons, INSERT BRAIN and LIFE FOR SPEED on the right, centred top to
   * bottom (their gaps close up on the shortest screens). On a view whose left side is too narrow
   * for the lettering at double size (a 4:3 tablet: it would be smaller than CRUSADER under it),
   * the lettering goes across the top, at double size, and both sides start under it.
   */
  private layoutSideways(w: number, h: number): void {
    const M = 10;
    const menuW = 150;
    const menuCx = Math.round(w - M - menuW / 2);
    const leftW = w - menuW - 3 * M;
    const cx = Math.round(M + leftW / 2);
    const banner = TitleLogo.scaleFor(leftW) < 2 && TitleLogo.scaleFor(w - 2 * M) >= 2;
    const headCx = banner ? Math.round(w / 2) : cx;
    this.logoCx = headCx;
    if (banner) this.logo.fitWidth(w - 2 * M, 2);
    else this.logo.fitWidth(leftW);
    const halfTitle = Math.round(this.logo.logoHeight / 2);
    const titleY = (banner ? 2 : Math.round(h * TITLE.TOP)) + halfTitle;
    const editionY = titleY + halfTitle + 10;
    const tagY = editionY + 11;
    this.fitTag(banner ? w - 2 * M : leftW);
    const headerBottom = this.tag ? tagY + this.tag.textHeight + 2 : editionY + 5;
    this.tag?.position.set(headCx, tagY);
    // The portrait between the header and the publisher line, as big as fits.
    const footerTop = h - 6 - this.footer.textHeight;
    const space = footerTop - headerBottom - 2 * 4;
    const dogW = Math.max(24, Math.min(Math.round(leftW * 0.5), Math.floor(space / TITLE.DOG_ASPECT)));
    const dogH = this.portrait.layoutDog(dogW);
    const my = TITLE.DOG_CROP_MARGIN[1];
    const topPad = Math.round((dogH * my) / (1 + 2 * my));
    const dogY = headerBottom + Math.max(0, Math.round((footerTop - headerBottom - (dogH - topPad)) / 2)) - topPad;
    this.logo.place(headCx, titleY, editionY);
    this.portrait.placeDog(cx, dogY);
    this.footer.position.set(cx, h - 6);
    this.footerGlow.position.set(cx, h - 6);
    // The buttons with INSERT BRAIN and LIFE FOR SPEED under them, centred top to bottom (under
    // the lettering when it goes across the top).
    const rowH = 12;
    const tail = TITLE.INSERT_BRAIN_GAP + rowH + 5 + this.speedText.textHeight;
    const colTop = banner ? headerBottom + 2 : M;
    const room = h - colTop - (banner ? 4 : M) - tail;
    const menuH = this.menu.heightWithin(room);
    const menuY = banner ? colTop + Math.max(0, Math.round((room - menuH) / 2)) : Math.max(M, Math.round((h - menuH - tail) / 2));
    this.menu.layout(menuCx, menuY, room);
    const bestY = menuY + menuH + TITLE.INSERT_BRAIN_GAP;
    this.layoutLives(menuCx, bestY, rowH);
    this.speedText.position.set(menuCx, bestY + rowH + 5);
  }

  /** The tag's text and letter spacing that fit `w` with 2 px to spare on each side (fitLine). */
  private fitTag(w: number): void {
    const tag = this.tag;
    if (!tag) return;
    const fit = fitLine(this.actions.tag ?? [], w - 4, pixelFont().advance, TitleScene.TAG_SPACING);
    tag.setText(fit.text);
    if (tag.style.letterSpacing !== fit.letterSpacing) tag.setStyle({ letterSpacing: fit.letterSpacing });
  }

  /** Android Back on the title: QUIT (closes the app on Android). */
  back(): void {
    this.actions.quit();
  }

  /**
   * Off the stack: the footer's blur (and its two passes) goes with the title (PIXI leaves a
   * container's filters alone when it is destroyed). The backdrop's glitch is the park's
   * (WalkFlow.showTitle).
   */
  exit(): void {
    destroyBlur(this.footerBlur);
  }

  override update(dt: number): void {
    super.update(dt);
    const music = this.game.audio.musicPosition();
    this.lights.update(dt, music?.track === 'intro' ? music.seconds : null);
    if (this.portrait.playing) {
      // The first frame has arrived: lay out with its real size.
      if (this.portrait.firstFrameArrived) this.layout();
      this.portrait.play(dt);
    }
    // INSERT BRAIN blinks (on 0.6 s, off 0.4 s).
    const on = this.time > 0.6 && this.time % TITLE.INSERT_BRAIN_BLINK < TITLE.INSERT_BRAIN_BLINK * 0.6;
    this.best.visible = on;
    this.speedText.visible = on;
    // The counter itself stays visible (it is a control).
    const showCounter = this.time > 0.5;
    this.livesCounter.showCounter(showCounter);
    // Glitchy entrance: jitter for the first moments.
    this.logo.enter(this.time, this.logoCx);
    if (this.tag) this.tag.visible = this.time > 0.25;
    this.portrait.showDog(this.time > 0.35);
    this.menu.root.visible = this.time > 0.5;
    this.animateGlitch(dt);
    this.logo.animateGlitch(dt, this.time);
    this.menuShine.update(dt, this.menu);
    this.footerFlash = Math.max(0, this.footerFlash - dt);
    this.footer.alpha = this.footerFlash > 0 ? 0.55 : 1;
    const [fa, fb] = TITLE.FOOTER_GLOW_ALPHA;
    this.footerGlow.alpha = fa + (fb - fa) * (0.5 - 0.5 * Math.cos(this.time * TITLE.FOOTER_GLOW_SPEED));
    // Covered by the glossary card: it keeps animating, but the card has the input.
    if (this.game.scenes.top !== this) return;
    if (this.time > 0.6) {
      // SUPERVOID.CODE opens the publisher's site.
      const f = this.footer;
      const input = this.game.input;
      const hit = input
        .peekTaps()
        .some((t) => Math.abs(t.x - f.x) <= f.textWidth / 2 + 6 && t.y >= f.y - f.textHeight - 8 && t.y <= f.y + 6);
      if (hit) {
        input.consumeTaps();
        this.footerFlash = 0.25;
        this.actions.publisher();
      }
      // The lives counter: a tap adds a life (back to the start after the most); LEFT/RIGHT too.
      const r = this.livesCounter.tapRect;
      const onLives = input.peekTaps().some((t) => t.x >= r.x - 6 && t.x <= r.x + r.w + 6 && t.y >= r.y - 5 && t.y <= r.y + r.h + 5);
      if (onLives) {
        input.consumeTaps();
        this.changeLives(1);
      }
      if (input.consume('right')) this.changeLives(1);
      if (input.consume('left')) this.changeLives(-1);
      this.menu.update(dt, input);
    }
  }

  private changeLives(step: number): void {
    this.game.updateSettings((s) => (s.lives = nextLives(s.lives, step)));
    this.game.audio.play('click');
    this.showLives();
    this.layout();
  }

  /** The counter's text: the lives, then the dog's face (as in the walk's HUD). */
  private showLives(): void {
    this.livesCounter.setLives(this.game.settings.lives);
  }

  /** INSERT BRAIN and the counter, centered together on one row at `y`. */
  private layoutLives(cx: number, y: number, rowH: number): void {
    const textW = this.best.textWidth;
    const boxW = this.livesCounter.boxWidth;
    const gap = 8;
    const x0 = Math.round(cx - (textW + gap + boxW) / 2);
    this.best.position.set(x0, y + Math.round((rowH - this.best.textHeight) / 2));
    const bx = x0 + textW + gap;
    this.livesCounter.place(bx, y, boxW, rowH);
  }

  /** The background: an old dirty film that glitches now and then, mostly vertically. */
  private animateGlitch(dt: number): void {
    const f = this.actions.glitch;
    if (!f) return;
    const rnd = (r: readonly number[]) => r[0]! + Math.random() * (r[1]! - r[0]!);
    f.time = this.time;
    this.nextBurst -= dt;
    if (this.nextBurst <= 0) {
      this.nextBurst = rnd(TITLE.GLITCH_EVERY);
      this.burstLeft = rnd(TITLE.GLITCH_TIME);
    }
    this.burstLeft -= dt;
    // A burst flickers: its strength jumps around while it lasts.
    f.burst = this.burstLeft > 0 ? rnd(TITLE.GLITCH_BURST) : 0;
    f.idle = TITLE.GLITCH_IDLE;
    f.film = TITLE.FILM;
  }
}
