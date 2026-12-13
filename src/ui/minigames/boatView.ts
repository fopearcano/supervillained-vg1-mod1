import { Container, Graphics, Sprite } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { textures, tryLoadTexture } from '../../core/assets';
import { ensureCharacters } from '../../core/assets/build';
import { animationFrame } from '../../core/assets/animationTiming';
import { CHARACTERS, textureName, type AnimName, type CharacterKey } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect, retroBox } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { BOAT_BAR_NAMES, boatCaption } from './actionHints';
import { BOAT_DOOR, BOAT_ROPE_X, boatSideways, boatUpright, SKIFF_W, type BoatScene, type Rect } from './sideways';

/** How much lower (px) the skiff rides with a boatful of water in it. */
const SINK = 5;
/** Seconds an oar stroke lasts on the board (drawing only). */
const OAR_STROKE = 0.34;
/** The sea's colours: under the sky, its ripples, and its line in front of the skiff. */
const SEA = 0x163a5a;
const RIPPLE = 0x24557a;
const RIPPLE_DARK = 0x112e49;

/** What the view reads from the game (story/minigames/action.ts BoatGame.redraw). */
export interface BoatFrame {
  w: number;
  h: number;
  /** The way to the transport and the water to draw (0..1; while bailing, what is left to bail). */
  progress: number;
  water: number;
  /** Bailing out after a swamp: strokes do not count meanwhile. */
  bailing: boolean;
  /** A stroke now would count (the distance bar's frame lights up). */
  ready: boolean;
  /** Seconds since the last stroke (the oar's swing). */
  sinceStroke: number;
  time: number;
  /** The caption speaks to a touch player (else it names the keys). */
  touch: boolean;
}

/**
 * The boat's scene (4.2, story/minigames/action.ts BoatGame), drawn in code in place of the stage: a
 * dusk sea with the fleet far off, the horse transport's hull with its door on the right, and the
 * skiff loaded with hay and a cask of water closing on it as the strokes add up, riding lower as
 * water comes in: Zampanò (or the dog played) rowing in the stern, the mate (Watson) minding the
 * bucket in the bow, and bailing with it after a swamp. Under it the caption and the two bars, each
 * named. public/minigame-art/golden-horn-skiff.png is the skiff when it loads (a drawn one until
 * then). Drawn from the game's state at the end of each update and when the screen turns.
 */
export class BoatView extends Container {
  private readonly backing = new Graphics();
  private readonly hull = new Graphics();
  private readonly skiff = new Sprite({ visible: false });
  private readonly g = new Graphics();
  private readonly hero: Sprite;
  private readonly mate: Sprite | null;
  /** The sea in front of the skiff: as it rides lower, its bottom goes under. */
  private readonly front = new Graphics();
  private readonly bars = new Graphics();
  private readonly caption = new PixelText('', { color: C.cyan, shadow: '#000000', align: 'center' }).setOrigin(0.5);
  private readonly names: [PixelText, PixelText];
  private sceneW = 0;
  private sceneH = 0;
  /** The caption's wrap width, set when the width changes (setStyle redraws the text). */
  private captionW = -1;

  /** `skin`: the dog rowing; `mateKey`: who minds the bucket in the bow (null: nobody). */
  constructor(
    private readonly skin: CharacterKey,
    private readonly mateKey: CharacterKey | null,
  ) {
    super();
    void ensureCharacters(mateKey ? [skin, mateKey] : [skin]);
    this.hero = new Sprite(textures.get(textureName(skin, 'sit', 'E', 0)));
    this.hero.anchor.set(0.5, 0.9);
    this.mate = mateKey ? new Sprite(textures.get(textureName(mateKey, this.mateAnim(), 'W', 0))) : null;
    this.mate?.anchor.set(0.5, 0.9);
    const name = (text: string) => new PixelText(text, { color: C.white, shadow: '#000000' });
    this.names = [name(BOAT_BAR_NAMES[0]), name(BOAT_BAR_NAMES[1])];
    this.addChild(this.backing, this.hull, this.skiff, this.g, this.hero);
    if (this.mate) this.addChild(this.mate);
    this.addChild(this.front, this.bars, this.caption, ...this.names);
    void tryLoadTexture('minigame-art/golden-horn-skiff.png').then((art) => {
      if (!art || this.destroyed) return;
      art.source.scaleMode = 'nearest';
      this.skiff.texture = art;
      this.skiff.visible = true;
    });
  }

  /** The mate sits in the bow if his sheet can (the cast's full set), else he stands. */
  private mateAnim(): AnimName {
    return this.mateKey && CHARACTERS[this.mateKey].anims.sit ? 'sit' : 'idle';
  }

  draw(f: BoatFrame): void {
    const { w, h } = f;
    const sideways = isLandscape(w, h);
    const L = sideways ? boatSideways(w, h) : boatUpright(w, h);
    const S = L.scene;
    // Sideways the bars sit in a box, named on one line over both; upright each is named just over it.
    const panel = 'panel' in L ? L.panel : null;
    const labelY = 'labelY' in L ? () => L.labelY : (b: Rect) => b.y - L.labelUp;
    if (w !== this.sceneW || h !== this.sceneH) {
      this.sceneW = w;
      this.sceneH = h;
      this.drawBackdrop(w, h, S);
      this.drawHull(w, S);
      this.captionW = w - 16;
      this.caption.setStyle({ maxWidth: this.captionW });
    }
    this.drawSkiff(f, S);
    this.drawBars(f, L.bars, panel, labelY);
    this.caption.setText(boatCaption(f.touch, sideways, f.bailing, f.progress));
    this.caption.position.set(Math.round(w / 2), L.captionY);
  }

  /** The skiff where the strokes have brought it, its load, the two aboard, the oar, the bailing. */
  private drawSkiff(f: BoatFrame, S: BoatScene): void {
    const g = this.g;
    g.clear();
    const bow = S.fromX + Math.max(0, Math.min(1, f.progress)) * (S.toX - S.fromX);
    const x = Math.round(bow - SKIFF_W);
    // The art's waterline is its row 18: dry, it sits just on the sea; full, SINK px lower.
    const y = S.seaY - 19 + Math.round(Math.max(0, Math.min(1, f.water)) * SINK) + Math.round(Math.sin(f.time * 2));
    if (this.skiff.visible) {
      this.skiff.position.set(x, y);
    } else {
      g.poly([x + 3, y + 10, x + 101, y + 8, x + 94, y + 18, x + 16, y + 18]).fill(0x6a3d32).stroke({ width: 1, color: 0x201321 });
      g.rect(x + 6, y + 11, 92, 2).fill(0xc49356);
      g.rect(x + 14, y + 15, 76, 1).fill(0x9f6844);
    }
    // The load: a bale of hay and a cask of water for the horses.
    g.rect(x + 38, y + 4, 17, 8).fill(0xc9a548);
    g.rect(x + 38, y + 4, 17, 1).fill(0xf0d37a);
    g.rect(x + 43, y + 4, 1, 8).fill(0x8a6a2a);
    g.rect(x + 50, y + 4, 1, 8).fill(0x8a6a2a);
    g.rect(x + 58, y + 2, 10, 10).fill(0x7a4c2e);
    g.rect(x + 58, y + 4, 10, 1).fill(0x3a2a24);
    g.rect(x + 58, y + 9, 10, 1).fill(0x3a2a24);
    g.rect(x + 60, y + 2, 2, 10).fill(0xa06a40);
    const heroX = x + 22;
    this.hero.position.set(heroX, y + 12);
    this.hero.texture = textures.get(textureName(this.skin, 'sit', 'E', animationFrame(CHARACTERS[this.skin].anims.sit!, f.time)));
    // The oar: swung by a stroke, then held ready.
    const stroke = Math.sin(Math.PI * Math.min(1, f.sinceStroke / OAR_STROKE));
    const tipX = Math.round(heroX + 21 + stroke * 23);
    const tipY = Math.round(y + 22 - stroke * 3);
    g.moveTo(heroX + 11, y + 3).lineTo(tipX, tipY).stroke({ width: 3, color: 0x442d37 });
    g.moveTo(heroX + 11, y + 3).lineTo(tipX, tipY).stroke({ width: 1, color: 0xd5a96c });
    if (stroke > 0.2) g.rect(tipX - 2, tipY + 1, 7, 1).fill(0x578e96);
    if (this.mate && this.mateKey) {
      const mx = x + 86;
      this.mate.position.set(mx, y + 12);
      const anim = this.mateAnim();
      this.mate.texture = textures.get(textureName(this.mateKey, anim, 'W', animationFrame(CHARACTERS[this.mateKey].anims[anim]!, f.time)));
      // The bucket he is minding; bailing, he swings it over the side.
      const lift = f.bailing ? Math.round(Math.abs(Math.sin(f.time * 9)) * 8) : 0;
      g.rect(mx + 8, y + 5 - lift, 6, 6).fill(0x8a8f96);
      g.rect(mx + 8, y + 5 - lift, 6, 1).fill(0xc9ced4);
      g.rect(mx + 9, y + 3 - lift, 4, 1).fill(0x55585e);
      if (f.bailing && lift > 4) {
        for (let k = 0; k < 4; k++) g.rect(mx + 15 + k * 2, y + 2 - lift + k * k, 1, 2).fill(0x8fd0ff);
      }
    }
    // The sea in front: the skiff's bottom, and the oar's blade, go under it.
    const fr = this.front;
    fr.clear();
    fr.rect(0, S.seaY, this.sceneW, 6).fill(SEA);
    fr.rect(x + 2, S.seaY + 1, SKIFF_W - 6, 1).fill(RIPPLE);
    fr.rect(x + 14, S.seaY + 3, SKIFF_W - 34, 1).fill(RIPPLE_DARK);
  }

  /** The distance and the water, each named over it (dimmed while bailing: no stroke counts). */
  private drawBars(f: BoatFrame, bars: readonly [Rect, Rect], panel: Rect | null, labelY: (b: Rect) => number): void {
    const g = this.bars;
    g.clear();
    if (panel) retroBox(g, panel.x, panel.y, panel.w, panel.h, C.red, C.yellow, 0.6);
    const fills = [
      [f.progress, 0x5ac8ff, f.ready ? hex(C.yellow) : 0x806a30],
      [f.water, 0x2a6aff, hex(C.yellow)],
    ] as const;
    bars.forEach((b, k) => {
      const [frac, color, frame] = fills[k]!;
      g.rect(b.x, b.y, b.w, b.h).fill({ color: 0x000000, alpha: 0.6 });
      g.rect(b.x + 1, b.y + 1, Math.round((b.w - 2) * Math.max(0, Math.min(1, frac))), b.h - 2).fill({ color, alpha: f.bailing && k === 0 ? 0.45 : 1 });
      frameRect(g, b.x, b.y, b.w, b.h, frame);
      this.names[k]!.position.set(b.x, labelY(b));
    });
  }

  /** The dusk sky, the fleet far off, the sea: drawn when the screen changes. */
  private drawBackdrop(w: number, h: number, S: BoatScene): void {
    const g = this.backing;
    g.clear();
    const sky = [0x141d38, 0x1b2a4a, 0x22365c, 0x2b4470];
    const band = Math.ceil(S.seaY / sky.length);
    sky.forEach((c, k) => g.rect(0, k * band, w, band).fill(c));
    // The rest of the fleet on the horizon, left of the transport.
    for (const fx of [0.12, 0.42]) {
      const sx = Math.round(w * fx);
      if (sx + 20 > S.hullX) continue;
      g.rect(sx, S.seaY - 4, 18, 3).fill(0x0e1428);
      g.rect(sx + 8, S.seaY - 16, 1, 12).fill(0x0e1428);
      g.poly([sx + 9, S.seaY - 15, sx + 15, S.seaY - 10, sx + 9, S.seaY - 6]).fill(0x3a4a6a);
    }
    g.rect(0, S.seaY, w, h - S.seaY).fill(SEA);
    for (let row = 0, y = S.seaY + 9; y < h; row++, y += 11) {
      for (let x = (row & 1) * 23 - 20; x < w; x += 47) {
        const n = (Math.floor(x / 47) * 5 + row * 3) & 7;
        g.rect(x, y, 10 + n * 2, 1).fill(RIPPLE);
        g.rect(x + 6, y + 3, 7 + n, 1).fill(RIPPLE_DARK);
      }
    }
  }

  /** The horse transport: its hull running off the right edge, the curve of its end, the rail, the horses' door, the rope the skiff ties up to. */
  private drawHull(w: number, S: BoatScene): void {
    const g = this.hull;
    g.clear();
    const { hullX, hullTop, seaY } = S;
    const depth = seaY + 4 - hullTop;
    for (let y = hullTop; y < seaY + 4; y++) {
      const t = (y - hullTop) / depth;
      const x0 = hullX + Math.round(8 * t * t);
      g.rect(x0, y, w - x0, 1).fill(y < hullTop + 4 ? 0x7a5236 : (y - hullTop) % 7 === 0 ? 0x5f3f30 : 0x4a3026);
      g.rect(x0, y, 1, 1).fill(0x1d1216);
    }
    g.rect(hullX, hullTop, w - hullX, 1).fill(0xc49356);
    g.rect(hullX + 2, hullTop + 14, w - hullX - 2, 3).fill(0x2e1d1a);
    for (let x = hullX + 6; x < w; x += 14) g.rect(x, hullTop - 6, 2, 6).fill(0x5f3f30);
    g.rect(hullX + 2, hullTop - 7, w - hullX - 2, 2).fill(0x7a5236);
    // The door in the hull the horses go in and out by.
    const doorX = hullX + BOAT_DOOR.X;
    const doorY = hullTop + 22;
    const doorH = Math.max(10, seaY - 10 - doorY);
    g.rect(doorX, doorY, BOAT_DOOR.W, doorH).fill(0x2a1a16);
    frameRect(g, doorX, doorY, BOAT_DOOR.W, doorH, 0x8a6040);
    g.rect(doorX + 3, doorY + 3, 3, 2).fill(0x2e2e34);
    g.rect(doorX + 3, doorY + doorH - 5, 3, 2).fill(0x2e2e34);
    // The rope down to the water, where the skiff comes alongside (upright its bow ties up here).
    for (let y = hullTop; y < seaY - 2; y += 3) g.rect(hullX + BOAT_ROPE_X, y, 1, 2).fill(0xd6ac74);
  }
}
