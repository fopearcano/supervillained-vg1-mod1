import { Container, Graphics, Rectangle, Sprite, Texture, type DestroyOptions } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { textures, tryLoadTexture } from '../../core/assets';
import { ensureCharacters } from '../../core/assets/build';
import { readPixels, reducedTexture } from '../../core/assets/downscale';
import { cropRGBA } from '../../core/util/resample';
import { animationFrame } from '../../core/assets/animationTiming';
import { CHARACTERS, textureName, type CharacterKey } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { TUG_ART_TOP, TUG_ART_W, tugSideways } from './sideways';

/**
 * Under the board's middle line, the caption's place when the friend is a man of the 120 px cast
 * (the prince): his head rises over the band, where the caption goes for a dog.
 */
const MAN_CAPTION = 28;
/** How much further back Zampanò holds on behind a man (px: the prince's run reaches 44 px behind his feet). */
const MAN_BACK = 30;
/** Upright, the caption's place over the board's middle line for a dog (above the painted layer). */
const DOG_CAPTION = -52;
/**
 * The painted layers are painted at twice the logical resolution and drawn at half size: reduced
 * once by area to that size and drawn 1:1 (core/assets/downscale.ts, as the bridge's sky), or,
 * where the image cannot be read back, drawn at ART_SCALE with nearest sampling (one pixel of four).
 */
const ART_SCALE = TUG_ART_W / 360;
/**
 * The plain run of each layer (x and width in the art's px) repeated to its left, where the view is
 * wider than the layer: the breach's battlements, wall and rubble; the golden horn's tower, wall
 * and roofs. Cut where the run joins itself without a seam (the hole and the moon stay single).
 */
const FILL = { breach: { x: 58, w: 142 }, 'golden-horn': { x: 13, w: 122 } } as const;
/** Seconds an oar stroke lasts on the board (drawing only). */
const OAR_STROKE = 0.34;

export type TugScene = keyof typeof FILL;

/**
 * The tug of war's board (story/minigames/action.ts TugGame): the band, the hole or the walls,
 * Zampanò (or the dog played) in his mail holding on behind the friend he pulls, or rowing him, the
 * rope or the oar, the bar and the caption. The painted layer is anchored on the right (the hole
 * lines up with where the friend goes in) at a uniform half scale, and a seamless run of it fills
 * the rest to the left. Drawn from the game's state at the end of each update and when the screen turns.
 */
export class TugView extends Container {
  private readonly backing = new Graphics();
  /** The painted layer, and the run of it repeated to its left (rebuilt when the width changes). */
  private readonly scenery = new Sprite();
  private readonly fill = new Container();
  /** The layer's plain run (FILL), cut from it once it has loaded. */
  private piece: Texture | null = null;
  /** The scale the layer and its run are drawn at: 1 once reduced, ART_SCALE where they could not be. */
  private artScale = ART_SCALE;
  /** The reduced layer and run (their own canvases, freed with the view); null where not reduced. */
  private reduced: Texture[] = [];
  private readonly skiff = new Sprite({ visible: false });
  private readonly seat = new Graphics();
  private readonly g = new Graphics();
  private readonly caption: PixelText;
  private readonly hero: Sprite;
  private readonly friend: Sprite;
  private surroundW = 0;
  private surroundH = 0;
  /** The caption's wrap width, set when the width changes (setStyle redraws the text). */
  private captionW = -1;
  /** The friend is one of the 120 px men (the caption goes under the board). */
  private readonly man: boolean;
  private readonly scene: TugScene;

  /**
   * `skin`: the dog holding on (ctx.costume(dreamSkin()): Zampanò, or the dog played with `?as=`);
   * `labels`: the caption over the board for a touch player and for the keys; `friendKey`: who is
   * pulled ahead of him.
   */
  constructor(
    private readonly skin: CharacterKey,
    private readonly labels: { touch: string; keys: string },
    private readonly friendKey: 'confusioneKnight' | 'prince',
  ) {
    super();
    this.man = CHARACTERS[friendKey].body !== undefined;
    this.caption = new PixelText(labels.touch, { color: C.yellow, shadow: '#000000', align: 'center' }).setOrigin(0.5);
    void ensureCharacters([skin, friendKey]);
    this.hero = new Sprite(textures.get(textureName(skin, 'run', 'E', 0)));
    this.friend = new Sprite(textures.get(textureName(friendKey, 'run', 'E', 0)));
    this.hero.anchor.set(0.5, 0.9);
    this.friend.anchor.set(0.5, 0.9);
    this.scenery.visible = false;
    this.addChild(this.backing, this.fill, this.scenery, this.skiff, this.g, this.hero, this.friend, this.caption);
    this.scene = friendKey === 'prince' ? 'golden-horn' : 'breach';
    void tryLoadTexture(`minigame-art/${this.scene}.png`).then((art) => {
      if (!art || this.destroyed) return;
      const run = FILL[this.scene];
      if (!this.reduce(art, run)) {
        art.source.scaleMode = 'nearest';
        this.piece = new Texture({ source: art.source, frame: new Rectangle(run.x, 0, run.w, art.height) });
        this.scenery.texture = art;
      }
      this.scenery.scale.set(this.artScale);
      this.scenery.visible = true;
      // Laid out again with the art at the next frame (drawSurround builds the fill once it has it).
      this.surroundW = 0;
    });
    if (friendKey === 'prince') {
      this.addChild(this.seat);
      this.friend.mask = this.seat;
      this.friend.scale.set(0.55);
      void tryLoadTexture('minigame-art/golden-horn-skiff.png').then((art) => {
        if (!art || this.destroyed) return;
        art.source.scaleMode = 'nearest';
        this.skiff.texture = art;
        this.skiff.visible = true;
      });
    }
  }

  /**
   * The layer and its plain run reduced by area to the size they are drawn at (half), drawn 1:1;
   * false where the image cannot be read back (no 2D canvas).
   */
  private reduce(art: Texture, run: { x: number; w: number }): boolean {
    const px = readPixels(art);
    if (!px) return false;
    const dh = Math.round(px.height * ART_SCALE);
    const layer = reducedTexture(px, TUG_ART_W, dh, { x: 0, y: 0, w: TUG_ART_W, h: dh });
    const cut = { data: cropRGBA(px.data, px.width, { x: run.x, y: 0, w: run.w, h: px.height }), width: run.w, height: px.height };
    const rw = Math.round(run.w * ART_SCALE);
    const piece = reducedTexture(cut, rw, dh, { x: 0, y: 0, w: rw, h: dh });
    if (!layer || !piece) {
      layer?.destroy(true);
      piece?.destroy(true);
      return false;
    }
    this.reduced = [layer, piece];
    this.scenery.texture = layer;
    this.piece = piece;
    this.artScale = 1;
    return true;
  }

  override destroy(options?: DestroyOptions): void {
    this.scenery.texture = Texture.EMPTY;
    for (const c of this.fill.removeChildren()) c.destroy();
    for (const t of this.reduced) t.destroy(true);
    this.reduced = [];
    this.piece = null;
    super.destroy(options);
  }

  /** `pos`: how far the friend has pulled toward the hole (1: free); `touch`: the caption for a touch player, else for the keys. */
  draw(w: number, h: number, pos: number, time: number, sincePull: number, touch: boolean): void {
    this.caption.setText(touch ? this.labels.touch : this.labels.keys);
    if (this.captionW !== w - 16) {
      this.captionW = w - 16;
      this.caption.setStyle({ maxWidth: this.captionW });
    }
    if (isLandscape(w, h)) {
      const s = tugSideways(w, h);
      this.drawBoard(w, h, s.cy, pos, time, sincePull);
      this.caption.position.set(Math.round(w / 2), this.man ? s.cy + MAN_CAPTION : s.captionY);
      return;
    }
    const cy = Math.round(h * 0.5);
    this.drawBoard(w, h, cy, pos, time, sincePull);
    this.caption.position.set(Math.round(w / 2), cy + (this.man ? MAN_CAPTION : DOG_CAPTION));
  }

  private drawBoard(w: number, h: number, cy: number, pos: number, time: number, sincePull: number): void {
    const g = this.g;
    g.clear();
    const rowing = this.friendKey === 'prince';
    this.drawSurround(w, h, cy, rowing);
    const holeX = w - 20;
    if (!this.scenery.visible && !rowing) g.rect(holeX - 6, cy - 30, 26, 50).fill(0x0a0606);
    const fx = Math.round(w * 0.5 + pos * (holeX - w * 0.5 - 10));
    // Behind a man (the prince) Zampanò holds on further back, clear of his cloak and trailing leg.
    const back = this.man ? MAN_BACK : 0;
    const bob = rowing ? Math.round(Math.sin(time * 3)) : 0;
    this.friend.position.set(fx, cy + (rowing ? 26 + bob : 10));
    this.hero.position.set(fx - 34 - back, cy + 12 + bob);
    if (this.skiff.visible) {
      this.skiff.position.set(fx - 85, cy + bob);
    } else if (rowing) {
      const y = cy + 11;
      g.rect(fx - 87, y + 9, 94, 1).fill(0x174d61);
      g.rect(fx - 71, y + 12, 72, 1).fill(0x226578);
      g.poly([fx - 83, y - 2, fx + 16, y - 2, fx + 8, y + 8, fx - 74, y + 8])
        .fill(0x6a3d32).stroke({ width: 1, color: 0x201321 });
      g.rect(fx - 80, y - 2, 93, 2).fill(0xc49356);
      g.rect(fx - 71, y + 4, 77, 1).fill(0x9f6844);
    } else {
      g.rect(fx - 30, cy + 2, 24, 3).fill(0x6f4a35);
      g.rect(fx - 30, cy + 2, 24, 1).fill(0xd6ac74);
      for (let x = fx - 29; x < fx - 6; x += 4) g.rect(x, cy + 3, 1, 1).fill(0xbe905b);
    }
    const bw = w - 40;
    g.rect(20, cy + 40, bw, 6).fill(0x220808);
    g.rect(20, cy + 41, Math.round(bw * Math.max(0, pos)), 4).fill(0xff3030);
    frameRect(g, 20, cy + 40, bw, 6, hex(C.yellow));
    if (rowing) {
      this.seat.clear().rect(0, 0, w, cy + 13 + bob).fill(0xffffff);
      const stroke = Math.sin(Math.PI * Math.min(1, sincePull / OAR_STROKE));
      const tipX = Math.round(fx - 43 + stroke * 23);
      const tipY = Math.round(cy + 22 + bob - stroke * 3);
      g.moveTo(fx - 53, cy + 3 + bob).lineTo(tipX, tipY).stroke({ width: 3, color: 0x442d37 });
      g.moveTo(fx - 53, cy + 3 + bob).lineTo(tipX, tipY).stroke({ width: 1, color: 0xd5a96c });
      if (stroke > 0.2) g.rect(tipX - 2, tipY + 1, 7, 1).fill(0x578e96);
    }
    const heroAnim = rowing ? 'sit' : 'run';
    const friendAnim = rowing ? 'idle' : 'run';
    // The played dogs' armoured sheets have Zampanò's twelve actions, 'sit' and 'run' among them.
    this.hero.texture = textures.get(textureName(this.skin, heroAnim, 'E', animationFrame(CHARACTERS[this.skin].anims[heroAnim]!, time)));
    this.friend.texture = textures.get(textureName(this.friendKey, friendAnim, 'E', animationFrame(CHARACTERS[this.friendKey].anims[friendAnim]!, time)));
  }

  /** The sky and the ground or the sea, the painted layer and its run to the left: laid out when the screen changes. */
  private drawSurround(w: number, h: number, cy: number, rowing: boolean): void {
    if (w === this.surroundW && h === this.surroundH) return;
    this.surroundW = w;
    this.surroundH = h;
    const artX = w - TUG_ART_W;
    const artY = cy + TUG_ART_TOP[this.scene];
    this.scenery.position.set(artX, artY);
    this.layFill(artX, artY);
    const g = this.backing;
    g.clear();
    // The ground under the breach's rubble; the sea from the golden horn's waterline.
    const bottom = cy + (rowing ? 8 : 18);
    g.rect(0, 0, w, h).fill(rowing ? 0x110d2f : 0x1a122b);
    g.rect(0, bottom, w, h - bottom).fill(rowing ? 0x001a2d : 0x251729);
    for (let row = 0, y = bottom + 7; y < h; row++, y += 14) {
      for (let x = (row & 1) * 29 - 24; x < w; x += 59) {
        const n = (Math.floor(x / 59) * 7 + row * 5) & 7;
        g.rect(x, y, 13 + n * 2, 1).fill(rowing ? 0x0a3044 : 0x442734);
        g.rect(x + 5, y + 3, 10 + n, 1).fill(rowing ? 0x092637 : 0x342033);
      }
    }
    if (!rowing) return;
    for (let x = 26, k = 0; x < w; x += 67, k++) {
      const y = Math.round(artY * (0.33 + ((k * 7) % 9) * 0.05));
      g.rect(x, y, 17, 1).fill(0x19183a);
      g.rect(x + 8, y - 2, 21, 1).fill(0x19183a);
    }
  }

  /** The layer's plain run, repeated from its left edge to the screen's (whole pixels at half scale). */
  private layFill(artX: number, artY: number): void {
    for (const c of this.fill.removeChildren()) c.destroy();
    const piece = this.piece;
    if (!piece) return;
    const step = FILL[this.scene].w * ART_SCALE;
    for (let x = artX - step; x > -step; x -= step) {
      const s = new Sprite(piece);
      s.scale.set(this.artScale);
      s.position.set(x, artY);
      this.fill.addChild(s);
    }
  }
}
