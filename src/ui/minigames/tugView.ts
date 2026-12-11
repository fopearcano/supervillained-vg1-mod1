import { Container, Graphics, Sprite } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { textures, tryLoadTexture } from '../../core/assets';
import { ensureCharacters } from '../../core/assets/build';
import { animationFrame } from '../../core/assets/animationTiming';
import { CHARACTERS, textureName } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { tugSideways } from './sideways';

/**
 * Under the board's middle line, the caption's place when the friend is a man of the 120 px cast
 * (the prince): his head rises over the band, where the caption goes for a dog.
 */
const MAN_CAPTION = 28;
/** How much further back Zampanò holds on behind a man (px: the prince's run reaches 44 px behind his feet). */
const MAN_BACK = 30;

/**
 * The tug of war's board (story/minigames/action.ts TugGame): the band, the hole, Zampanò in his
 * mail holding on behind the friend he pulls, the rope, the bar and the caption. Drawn at the end
 * of the game's update.
 */
export class TugView extends Container {
  private readonly backing = new Graphics();
  private readonly scenery = new Sprite();
  private readonly skiff = new Sprite({ visible: false });
  private readonly seat = new Graphics();
  private readonly g = new Graphics();
  private readonly caption: PixelText;
  private readonly hero: Sprite;
  private readonly friend: Sprite;
  private surroundW = 0;
  private surroundH = 0;
  /** The friend is one of the 120 px men (the caption goes under the board). */
  private readonly man: boolean;

  /** `text`: the caption over the board; `friendKey`: who is pulled ahead of Zampanò. */
  constructor(
    text: string,
    private readonly friendKey: 'confusioneKnight' | 'prince',
  ) {
    super();
    this.man = CHARACTERS[friendKey].body !== undefined;
    this.caption = new PixelText(text, { color: C.yellow, shadow: '#000000' }).setOrigin(0.5);
    void ensureCharacters(['zampanoKnight', friendKey]);
    this.hero = new Sprite(textures.get(textureName('zampanoKnight', 'run', 'E', 0)));
    this.friend = new Sprite(textures.get(textureName(friendKey, 'run', 'E', 0)));
    this.hero.anchor.set(0.5, 0.9);
    this.friend.anchor.set(0.5, 0.9);
    this.scenery.visible = false;
    this.addChild(this.backing, this.scenery, this.skiff, this.g, this.hero, this.friend, this.caption);
    const scene = friendKey === 'prince' ? 'golden-horn' : 'breach';
    void tryLoadTexture(`minigame-art/${scene}.png`).then((art) => {
      if (!art || this.destroyed) return;
      art.source.scaleMode = 'nearest';
      this.scenery.texture = art;
      this.scenery.visible = true;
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

  /** `pos`: how far the friend has pulled toward the hole (1: free). */
  draw(w: number, h: number, pos: number, time: number, sincePull: number): void {
    if (isLandscape(w, h)) {
      const s = tugSideways(w, h);
      this.drawBoard(w, h, s.cy, pos, time, sincePull);
      this.caption.position.set(Math.round(w / 2), this.man ? s.cy + MAN_CAPTION : s.captionY);
      return;
    }
    this.drawBoard(w, h, h * 0.5, pos, time, sincePull);
    this.caption.position.set(Math.round(w / 2), Math.round(h * 0.5 + (this.man ? MAN_CAPTION : -52)));
  }

  private drawBoard(w: number, h: number, cy: number, pos: number, time: number, sincePull: number): void {
    const g = this.g;
    g.clear();
    const rowing = this.friendKey === 'prince';
    this.drawSurround(w, h, cy, rowing);
    const art = this.scenery;
    art.position.set(0, cy - 40);
    art.width = w;
    art.height = rowing ? 80 : 59;
    const holeX = w - 20;
    if (!art.visible && !rowing) g.rect(holeX - 6, cy - 30, 26, 50).fill(0x0a0606);
    const fx = Math.round(w * 0.5 + pos * (holeX - w * 0.5 - 10));
    // Behind a man (the prince) Zampanò holds on further back, clear of his cloak and trailing leg.
    const back = this.man ? MAN_BACK : 0;
    const bob = rowing ? Math.round(Math.sin(time * 3)) : 0;
    this.friend.position.set(fx, cy + (rowing ? 26 + bob : 10));
    this.hero.position.set(fx - 34 - back, cy + 12 + bob);
    if (this.skiff.visible) {
      this.skiff.position.set(fx - 85, Math.round(cy) + bob);
    } else if (rowing) {
      const y = Math.round(cy + 11);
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
      const stroke = Math.sin(Math.PI * Math.min(1, sincePull / 0.34));
      const tipX = Math.round(fx - 43 + stroke * 23);
      const tipY = Math.round(cy + 22 + bob - stroke * 3);
      g.moveTo(fx - 53, cy + 3 + bob).lineTo(tipX, tipY).stroke({ width: 3, color: 0x442d37 });
      g.moveTo(fx - 53, cy + 3 + bob).lineTo(tipX, tipY).stroke({ width: 1, color: 0xd5a96c });
      if (stroke > 0.2) g.rect(tipX - 2, tipY + 1, 7, 1).fill(0x578e96);
    }
    const heroAnim = rowing ? 'sit' : 'run';
    const friendAnim = rowing ? 'idle' : 'run';
    this.hero.texture = textures.get(textureName('zampanoKnight', heroAnim, 'E', animationFrame(CHARACTERS.zampanoKnight.anims[heroAnim]!, time)));
    this.friend.texture = textures.get(textureName(this.friendKey, friendAnim, 'E', animationFrame(CHARACTERS[this.friendKey].anims[friendAnim]!, time)));
  }

  private drawSurround(w: number, h: number, cy: number, rowing: boolean): void {
    if (w === this.surroundW && h === this.surroundH) return;
    this.surroundW = w;
    this.surroundH = h;
    const g = this.backing;
    g.clear();
    const bottom = cy + (rowing ? 40 : 18);
    g.rect(0, 0, w, h).fill(rowing ? 0x12102e : 0x1a122b);
    g.rect(0, bottom, w, h - bottom).fill(rowing ? 0x031a29 : 0x251729);
    for (let row = 0, y = bottom + 7; y < h; row++, y += 14) {
      for (let x = (row & 1) * 29 - 24; x < w; x += 59) {
        const n = (Math.floor(x / 59) * 7 + row * 5) & 7;
        g.rect(x, y, 13 + n * 2, 1).fill(rowing ? 0x0a3044 : 0x442734);
        g.rect(x + 5, y + 3, 10 + n, 1).fill(rowing ? 0x092637 : 0x342033);
      }
    }
    if (!rowing) return;
    for (let x = 26, k = 0; x < w; x += 67, k++) {
      const y = Math.round((cy - 40) * (0.33 + ((k * 7) % 9) * 0.05));
      g.rect(x, y, 17, 1).fill(0x19183a);
      g.rect(x + 8, y - 2, 21, 1).fill(0x19183a);
    }
  }
}
