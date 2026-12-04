import { Container, Graphics, Sprite } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { textures } from '../../core/assets';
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
  private readonly g = new Graphics();
  private readonly caption: PixelText;
  private readonly hero: Sprite;
  private readonly friend: Sprite;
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
    this.addChild(this.g, this.hero, this.friend, this.caption);
  }

  /** `pos`: how far the friend has pulled toward the hole (1: free). */
  draw(w: number, h: number, pos: number, time: number): void {
    if (isLandscape(w, h)) {
      // Sideways: the board in the middle of the room under the HUD, the caption on the board.
      // The band is solid there: on the short screen the stage's people stand where it goes, and
      // the stage's Zampano would show through it next to the board's own.
      const s = tugSideways(w, h);
      this.drawBoard(w, s.cy, pos, time, true);
      this.caption.position.set(Math.round(w / 2), this.man ? s.cy + MAN_CAPTION : s.captionY);
      return;
    }
    this.drawBoard(w, h * 0.5, pos, time, false);
    this.caption.position.set(Math.round(w / 2), Math.round(h * 0.5 + (this.man ? MAN_CAPTION : -52)));
  }

  /** The board around its middle line `cy` (the upright board's, h / 2, moved); `solid`: the stage hidden behind its band. */
  private drawBoard(w: number, cy: number, pos: number, time: number, solid: boolean): void {
    const g = this.g;
    g.clear();
    g.rect(0, cy - 40, w, 80).fill(solid ? { color: 0x1e1410, alpha: 1 } : { color: 0x000000, alpha: 0.5 });
    const holeX = w - 20;
    g.rect(holeX - 6, cy - 30, 26, 50).fill(0x0a0606);
    const fx = Math.round(w * 0.5 + pos * (holeX - w * 0.5 - 10));
    // Behind a man (the prince) Zampanò holds on further back, clear of his cloak and trailing leg.
    const back = this.man ? MAN_BACK : 0;
    this.friend.position.set(fx, cy + 10);
    this.hero.position.set(fx - 34 - back, cy + 12);
    g.rect(fx - 30 - back, cy + 2, 24 + back, 2).fill(0xd8c8a0);
    const bw = w - 40;
    g.rect(20, cy + 40, bw, 6).fill(0x220808);
    g.rect(20, cy + 41, Math.round(bw * Math.max(0, pos)), 4).fill(0xff3030);
    frameRect(g, 20, cy + 40, bw, 6, hex(C.yellow));
    this.hero.texture = textures.get(textureName('zampanoKnight', 'run', 'E', animationFrame(CHARACTERS.zampanoKnight.anims.run!, time)));
    // The authored run timing, as for the hero: the 8-frame cast run keeps pace with Zampanò's.
    this.friend.texture = textures.get(textureName(this.friendKey, 'run', 'E', animationFrame(CHARACTERS[this.friendKey].anims.run!, time)));
  }
}
