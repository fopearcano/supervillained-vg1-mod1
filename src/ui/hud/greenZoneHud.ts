import { Container, Graphics, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import type { Input } from '../../core/input';
import { spriteName } from '../../core/assets/manifest';
import { formatScore, formatTime } from '../../systems/greenZone/scoring';
import { PixelText } from '../../core/render/text/pixelText';
import { C, retroBox } from '../widgets/retro';
import { FX } from '../../config';
import { hex } from '../../core/util/color';
import { isLandscape } from '../../core/app/display';
import { HungerBar } from './hungerBar';
import { greenZoneHudLandscape, STAR_STEP } from './greenZoneHudLayout';
import { Radar, RADAR_R } from './radar';

export interface RadarDot {
  /** Offset from Zampanò in screen px. */
  dx: number;
  dy: number;
  color: number;
  blink?: boolean;
  size?: number;
}

export interface HudState {
  pees: number;
  poops: number;
  treats: number;
  stars: number;
  lives: number;
  /** 0..1 */
  hunger: number;
  score: number;
  time: number;
  zoneName: string;
  level: number;
  radar: RadarDot[];
  /** Exit offset in screen px. */
  exit: { dx: number; dy: number };
}

const M = 3;

/**
 * The retro neon HUD, laid out like the video (portrait):
 * top-left stats box + stars, top-right lives / HUNGER / MENU,
 * bottom-left radar, bottom SCORE + zone, TIME box + Level box.
 * Held sideways everything goes along the top instead (greenZoneHudLayout.ts).
 */
export class Hud extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  private readonly boxes = new Graphics();
  private readonly pees = new PixelText('', { glow: 'self', glowAlpha: 0.35, shadow: '#120818' });
  private readonly poops = new PixelText('', { glow: 'self', glowAlpha: 0.35, shadow: '#120818' });
  private readonly treats = new PixelText('', { glow: 'self', glowAlpha: 0.35, shadow: '#120818' });
  private readonly stars: Sprite[] = [];
  private readonly lives = new PixelText('', { color: C.paleRose, glow: C.red, glowAlpha: 0.5 });
  private readonly face = new Sprite(textures.get(spriteName('dogFace')));
  private readonly hungerLabel = new PixelText('HUNGER', { color: C.yellow, glow: 'self', glowAlpha: 0.35, shadow: '#120818' }).setOrigin(1, 0);
  private readonly hungerBar = new HungerBar();
  private readonly menu = new Graphics();
  private readonly menuLabel = new PixelText('MENU', { color: C.yellow, glow: 'self', glowAlpha: 0.35, shadow: '#120818' }).setOrigin(1, 0);
  private readonly radar = new Radar();
  private readonly score = new PixelText('', { color: C.cyan, glow: 'self', glowAlpha: 0.35, shadow: '#120818' });
  private readonly zone = new PixelText('', { color: C.green, glow: 'self', glowAlpha: 0.35, shadow: '#120818' }).setOrigin(1, 0);
  private readonly time = new PixelText('', { glow: 'self', glowAlpha: 0.35, shadow: '#120818' });
  private readonly level = new PixelText('', { color: C.hotPink, outline: '#ffe6f6', glow: C.hotPink, glowAlpha: 0.3 }).setOrigin(0.5, 0);
  private clock = 0;
  private lastStars = -1;
  /** Seconds left of the star row's blink (the stars changed). */
  private starFlash = 0;
  /** Remaining flash time per stat (value turns white when it changes). */
  private readonly flash = { pees: 0, poops: 0, treats: 0, lives: 0, score: 0 };
  private readonly last = { pees: -1, poops: -1, treats: -1, lives: -1, score: -1 };

  constructor(private readonly input: Input) {
    super();
    for (let k = 0; k < 5; k++) {
      const s = new Sprite(textures.get(spriteName('star', 0)));
      this.stars.push(s);
    }
    this.root.addChild(
      this.boxes,
      this.radar,
      this.pees,
      this.poops,
      this.treats,
      ...this.stars,
      this.lives,
      this.face,
      this.hungerLabel,
      this.hungerBar,
      this.menu,
      this.menuLabel,
      this.score,
      this.zone,
      this.time,
      this.level,
    );
  }

  layout(w: number, h: number): void {
    this.laidOut = { w, h, leftHanded: this.input.leftHanded };
    // Held sideways (OPTIONS > LANDSCAPE): all along the top (greenZoneHudLayout.ts).
    if (isLandscape(w, h)) {
      this.layoutSideways(w, h);
      return;
    }
    const g = this.boxes;
    g.clear();
    // Stats box
    const statsW = 92;
    retroBox(g, M, M, statsW, 33, C.red, C.yellow);
    this.pees.position.set(M + 4, M + 4);
    this.poops.position.set(M + 4, M + 14);
    this.treats.position.set(M + 4, M + 24);
    this.stars.forEach((s, k) => s.position.set(M + 2 + k * 13, M + 37));
    // Lives box + face
    const faceX = w - M - 17;
    this.face.position.set(faceX, M);
    retroBox(g, faceX - 28, M + 1, 26, 13, C.red, '#a01020', 0.45);
    this.lives.position.set(faceX - 24, M + 4);
    // Hunger
    const hungerW = Math.min(88, Math.floor(w * 0.42));
    this.hungerLabel.position.set(w - M, M + 18);
    this.hungerBar.layout(w - M - hungerW, M + 28, hungerW);
    // Menu
    this.menu.clear();
    const mx = w - M - 14;
    const my = M + 39;
    for (let k = 0; k < 3; k++) this.menu.rect(mx, my + k * 3, 14, 1).fill(hex(C.yellow));
    this.menuLabel.position.set(w - M, my + 10);
    // Keeps its state: a resize must not turn it on under the title or a pause menu.
    this.input.setButton({ id: 'menu', action: 'menu', x: w - M - 16, y: my + 8, r: 16, enabled: this.menuEnabled });
    // Bottom
    const timeY = h - M - 15;
    retroBox(g, M, timeY, 98, 15, C.red, C.yellow);
    this.time.position.set(M + 5, timeY + 4);
    const lvlW = 70;
    retroBox(g, w - M - lvlW, timeY, lvlW, 15, C.yellow, C.red);
    this.level.position.set(w - M - lvlW / 2, timeY + 4);
    this.score.position.set(M + 2, timeY - 12);
    this.zone.position.set(w - M - 1, timeY - 12);
    // Clear of the buttons: bottom left for the right hand, bottom right when they are mirrored
    // to the left (CONTROLS > HAND), where BARK would cover it.
    const radarX = this.input.leftHanded ? w - M - RADAR_R - 2 : M + RADAR_R + 2;
    this.radar.setCenter(radarX, timeY - 16 - RADAR_R);
    this.lastStars = -1;
  }

  /**
   * The view and the hand the layout was made for: the hand can change mid-walk (CONTROLS, from the
   * pause menu) with no resize, and the radar must move off the mirrored buttons.
   */
  private laidOut: { w: number; h: number; leftHanded: boolean } | null = null;

  /** The HUD on a view wider than tall: every piece along the top, the thumbs' corners left free. */
  private layoutSideways(w: number, h: number): void {
    const p = greenZoneHudLandscape(w, h, this.input.leftHanded, RADAR_R);
    const g = this.boxes;
    g.clear();
    retroBox(g, p.stats.x, p.stats.y, p.stats.w, p.stats.h, C.red, C.yellow);
    this.pees.position.set(p.stats.x + 4, p.stats.y + 4);
    this.poops.position.set(p.stats.x + 4, p.stats.y + 14);
    this.treats.position.set(p.stats.x + 4, p.stats.y + 24);
    this.stars.forEach((s, k) => s.position.set(p.stars.x + k * STAR_STEP, p.stars.y));
    this.face.position.set(p.face.x, p.face.y);
    retroBox(g, p.lives.x, p.lives.y, p.lives.w, p.lives.h, C.red, '#a01020', 0.45);
    this.lives.position.set(p.lives.x + 4, p.lives.y + 3);
    this.hungerLabel.position.set(p.hungerLabel.x, p.hungerLabel.y);
    this.hungerBar.layout(p.hunger.x, p.hunger.y, p.hunger.w);
    this.menu.clear();
    for (let k = 0; k < 3; k++) this.menu.rect(p.menuIcon.x, p.menuIcon.y + k * 3, 14, 1).fill(hex(C.yellow));
    this.menuLabel.position.set(p.menuLabel.x, p.menuLabel.y);
    this.input.setButton({ id: 'menu', action: 'menu', x: p.menuButton.x, y: p.menuButton.y, r: p.menuButton.r, enabled: this.menuEnabled });
    retroBox(g, p.time.x, p.time.y, p.time.w, p.time.h, C.red, C.yellow);
    this.time.position.set(p.time.x + 5, p.time.y + 4);
    this.score.position.set(p.score.x, p.score.y);
    retroBox(g, p.level.x, p.level.y, p.level.w, p.level.h, C.yellow, C.red);
    this.level.position.set(p.level.x + p.level.w / 2, p.level.y + 4);
    this.zone.position.set(p.zone.x, p.zone.y);
    this.radar.setCenter(p.radar.x, p.radar.y);
    this.lastStars = -1;
  }

  /** The MENU button (one per game: Input's `menu` button is shared by every HUD). */
  private menuEnabled = true;

  setMenuEnabled(on: boolean): void {
    this.menuEnabled = on;
    const b = this.input.buttons.get('menu');
    if (b) b.enabled = on;
  }

  update(s: HudState, dt: number): void {
    this.clock += dt;
    // The radar keeps clear of the buttons when the hand changes (CONTROLS, from the pause menu).
    const laid = this.laidOut;
    if (laid && laid.leftHanded !== this.input.leftHanded) this.layout(laid.w, laid.h);
    for (const k of ['pees', 'poops', 'treats', 'lives', 'score'] as const) {
      if (this.last[k] !== -1 && this.last[k] !== s[k]) this.flash[k] = 0.35;
      this.last[k] = s[k];
      this.flash[k] = Math.max(0, this.flash[k] - dt);
    }
    const hot = (k: keyof typeof this.flash, color: string) => (this.flash[k] > 0 && Math.floor(this.flash[k] * 16) % 2 === 0 ? C.white : color);
    this.pees.setText([
      { text: 'PEES: ', color: C.yellow },
      { text: String(s.pees), color: hot('pees', C.cyan) },
    ]);
    this.poops.setText([
      { text: 'POOPS: ', color: C.orange },
      { text: String(s.poops), color: hot('poops', C.cyan) },
    ]);
    this.treats.setText([
      { text: 'TREATS: ', color: C.pink },
      { text: String(s.treats), color: hot('treats', C.magenta) },
    ]);
    if (s.stars !== this.lastStars) {
      // Not at a layout (lastStars -1): only a real change blinks.
      if (this.lastStars !== -1) this.starFlash = FX.STAR_FLASH;
      this.lastStars = s.stars;
      this.stars.forEach((sp, k) => {
        const v = s.stars >= k + 1 ? 0 : s.stars >= k + 0.5 ? 1 : 2;
        sp.texture = textures.get(spriteName('star', v));
      });
    }
    // The row blinks like the lives counter (below) when the stars change.
    this.starFlash = Math.max(0, this.starFlash - dt);
    const starsOn = this.starFlash <= 0 || Math.floor(this.starFlash * 16) % 2 === 0;
    for (const sp of this.stars) sp.visible = starsOn;
    this.lives.setText(`${s.lives}x`);
    this.lives.visible = this.flash.lives <= 0 || Math.floor(this.flash.lives * 16) % 2 === 0;
    this.score.setText([
      { text: 'SCORE: ', color: C.cyan },
      { text: formatScore(s.score), color: hot('score', C.cyan) },
    ]);
    this.zone.setText(s.zoneName);
    this.time.setText([
      { text: 'TIME: ', color: C.green },
      { text: formatTime(s.time), color: C.paleRose },
    ]);
    this.level.setText(`Level ${s.level}`);
    this.hungerBar.draw(s.hunger, this.clock);
    this.radar.draw(s, this.clock);
    const menuBtn = this.input.buttons.get('menu');
    this.menu.alpha = menuBtn?.pressed ? 0.5 : 1;
  }
}
