import { Container, Graphics, Sprite, TilingSprite } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { textures, tryLoadTexture } from '../../core/assets';
import { ensureCharacters } from '../../core/assets/build';
import { CHARACTERS, textureName, type AnimName, type CharacterKey } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { LADDER_LANES, type Stone } from '../../systems/story/ladders';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { LADDER_ZONE_NAMES, laddersClimbZone, laddersInfo } from './actionHints';
import { LADDER_WARN_H, ladderX, laddersRungY, type LaddersLayout, type LaddersSideways } from './sideways';

/** The ground at the wall's foot, under rung 0: earth, and its lit edge. */
const GROUND = [0x5a4632, 0x7a6244] as const;

/** Frame `k` of a looping cycle, wrapped to the frames this character's sheet has for `anim`. */
function cycleFrame(key: CharacterKey, anim: AnimName, k: number): number {
  const n = CHARACTERS[key].anims[anim]?.frames ?? 1;
  return ((Math.floor(k) % n) + n) % n;
}

/** What the view reads from the game (story/minigames/action.ts LaddersGame.redraw). */
export interface LaddersFrame {
  w: number;
  h: number;
  /** Upright or sideways (ui/minigames/sideways.ts: laddersUpright, laddersSideways). */
  layout: LaddersLayout;
  /** The masonry palette: base, ink, light. */
  wall: readonly string[];
  /** The rungs climbed (whole), and to the top. */
  rung: number;
  rungs: number;
  /** Where he is drawn (rungs: between two while he slides after a hit). */
  height: number;
  lane: number;
  hitT: number;
  stones: readonly Stone[];
  /** The hints speak to a touch player (else they name the keys). */
  touch: boolean;
  /** The game's clock (s): the warnings blink by it. */
  time: number;
}

/**
 * The siege ladders' screen (5.2): the wall (in the chapter's masonry) on the ground at its foot,
 * three ladders, the stones coming down them, Zampanò climbing (in the costume of the dog played),
 * the band under the HUD the parapet and the stones come down from under (a stone still under it,
 * or still on the parapet, blinks over its ladder in the band's foot) and the count with its hint.
 * Drawn from the game's state at the end of each update, and again when the screen turns.
 */
export class LaddersView extends Container {
  private readonly masonry = new TilingSprite({ visible: false });
  private readonly g = new Graphics();
  private readonly hero: Sprite;
  private readonly info = new PixelText('', { color: C.white, shadow: '#000000', align: 'center' }).setOrigin(0.5, 0);
  /** The band under the HUD the wall comes down from under, with the warnings in its foot. */
  private readonly cover = new Graphics();
  /** Sideways, the bar's side zones' names (made on the first sideways frame); `info` names the middle. */
  private sides: [PixelText, PixelText] | null = null;
  /** The upright info line's width, set when the screen changes, not every frame (setStyle redraws the text). */
  private infoW = -1;

  /** `skin`: the dog climbing (ctx.costume(dreamSkin()): Zampanò, or the dog played with `?as=`). */
  constructor(private readonly skin: CharacterKey) {
    super();
    void ensureCharacters([skin]);
    this.hero = new Sprite(textures.get(textureName(skin, 'walk', 'N', 0)));
    this.hero.anchor.set(0.5, 0.9);
    this.addChild(this.masonry, this.g, this.hero, this.cover, this.info);
    void tryLoadTexture('minigame-art/zara-masonry.png').then((art) => {
      if (!art || this.destroyed) return;
      art.source.scaleMode = 'nearest';
      this.masonry.texture = art;
      this.masonry.visible = true;
    });
  }

  draw(s: LaddersFrame): void {
    const { w, h, layout: L } = s;
    // Whole pixels, so the rungs stay crisp while he slides between two of them.
    const y = (r: number) => Math.round(laddersRungY(L, s.height, r));
    const top = y(s.rungs);
    const g = this.g;
    g.clear();
    const [wallBase, wallInk, wallLight] = s.wall.map(hex);
    const scroll = Math.round(y(0) - L.base);
    if (this.masonry.visible) {
      this.masonry.setSize(w, h);
      this.masonry.tilePosition.y = scroll;
    } else {
      g.rect(0, 0, w, h).fill(wallInk!);
      const off = scroll % 10;
      for (let yy = off - 10, row = Math.floor(scroll / 10); yy < h; yy += 10, row++) {
        for (let x = -(row & 1) * 10; x < w; x += 20) {
          g.rect(x, yy, 19, 9).fill(wallBase!);
          g.rect(x + 1, yy, 17, 1).fill(wallLight!);
        }
      }
    }
    if (top > -10) {
      g.rect(0, top - 30, w, 26).fill(wallBase!);
      g.rect(0, top - 30, w, 2).fill(wallLight!);
      g.rect(0, top - 16, w, 3).fill(wallInk!);
      g.rect(0, top - 13, w, 1).fill(wallLight!);
      for (let x = 0; x < w; x += 24) {
        g.rect(x, top - 40, 14, 12).fill(wallBase!);
        g.rect(x + 1, top - 40, 12, 1).fill(wallLight!);
        g.rect(x + 4, top - 37, 5, 8).fill(wallInk!);
        g.rect(x + 5, top - 29, 4, 1).fill(wallLight!);
      }
    }
    // The ground at the wall's foot, under rung 0: just under him at the start, then scrolled down
    // and off as he climbs. The ladders stand on it.
    const foot = y(0) + 6;
    if (foot < h) {
      g.rect(0, foot, w, h - foot).fill(GROUND[0]);
      g.rect(0, foot, w, 2).fill(GROUND[1]);
    }
    for (let l = 0; l < LADDER_LANES; l++) {
      const x = ladderX(w, l);
      const start = Math.max(top - 6, 0);
      const end = Math.min(h, foot);
      if (end > start) {
        for (const rail of [x - 11, x + 7]) {
          g.rect(rail, start, 4, end - start).fill(0x3d292b);
          g.rect(rail + 1, start, 2, end - start).fill(0xa67247);
          g.rect(rail + 1, start, 1, end - start).fill(0xd0975c);
        }
      }
      for (let r = 0; r <= s.rungs; r++) {
        const ry = y(r);
        if (ry < -5 || ry > h + 5) continue;
        g.rect(x - 10, ry, 20, 4).fill(0x38252b);
        g.rect(x - 9, ry, 18, 2).fill(0xc08a53);
        g.rect(x - 9, ry, 2, 2).fill(0xead095);
        g.rect(x + 7, ry, 2, 2).fill(0xead095);
      }
    }
    // The band under the HUD: the parapet and the stones come down from under it.
    const cover = this.cover;
    cover.clear();
    cover.rect(0, 0, w, L.cover).fill(wallInk!);
    cover.rect(0, L.cover - 2, w, 2).fill(wallLight!);
    for (const f of s.stones) {
      const x = ladderX(w, f.lane);
      const fy = y(f.r);
      // On the parapet, or still falling under the band: its warning blinks over its ladder.
      if (f.warn > 0 || fy + 6 <= L.cover) {
        if (Math.floor(s.time * 10) % 2) cover.rect(x - 6, L.warnY, 12, LADDER_WARN_H).fill(0xff3030);
        if (f.warn > 0) continue;
      }
      g.poly([x - 5, fy - 2, x - 2, fy - 6, x + 4, fy - 5, x + 6, fy, x + 3, fy + 5, x - 3, fy + 5])
        .fill(0xa39683).stroke({ width: 1, color: 0x3a2932 });
      g.rect(x - 2, fy - 4, 4, 2).fill(0xdfcca8);
      g.rect(x, fy + 2, 4, 2).fill(0x6a5560);
    }
    this.hero.position.set(ladderX(w, s.lane), y(s.height));
    // One walk cycle every four rungs, whatever the sheet's frame count.
    const skin = this.skin;
    const walkFrames = CHARACTERS[skin].anims.walk?.frames ?? 4;
    this.hero.texture = textures.get(textureName(skin, 'walk', 'N', cycleFrame(skin, 'walk', (s.height * walkFrames) / 4)));
    this.hero.alpha = s.hitT > 0 && Math.floor(s.hitT * 12) % 2 ? 0.4 : 1;
    if (isLandscape(w, h)) {
      this.drawZones(s, L as LaddersSideways);
      return;
    }
    if (this.sides) for (const t of this.sides) t.visible = false;
    this.info.setText(laddersInfo(s.touch, s.rung, s.rungs, Math.floor((w - 16) / 8)));
    if (this.infoW !== w - 16) {
      this.infoW = w - 16;
      this.info.setStyle({ maxWidth: this.infoW });
    }
    this.info.position.set(Math.round(w / 2), L.bar.y + 4);
    frameRect(g, L.bar.x, L.bar.y, L.bar.w, L.bar.h, hex(C.yellow));
  }

  /**
   * Sideways: the bar at the bottom cut into the three tap zones it names (ladder left, climb with
   * the rung count, ladder right), so a thumb on either side knows what it does.
   */
  private drawZones(s: LaddersFrame, L: LaddersSideways): void {
    if (!this.sides) {
      const side = (text: string) => new PixelText(text, { color: C.white, shadow: '#000000' }).setOrigin(0.5);
      this.sides = [side(LADDER_ZONE_NAMES[0]), side(LADDER_ZONE_NAMES[1])];
      this.addChild(...this.sides);
    }
    for (const z of L.zones) {
      this.g.rect(z.x, z.y, z.w, z.h).fill({ color: 0x000000, alpha: 0.45 });
      frameRect(this.g, z.x, z.y, z.w, z.h, hex(C.yellow));
    }
    const mid = (z: { x: number; y: number; w: number; h: number }) => [Math.round(z.x + z.w / 2), Math.round(z.y + z.h / 2)] as const;
    const [left, middle, right] = L.zones;
    this.sides[0].visible = this.sides[1].visible = true;
    this.sides[0].position.set(...mid(left));
    this.sides[1].position.set(...mid(right));
    this.info.setText(laddersClimbZone(s.touch, s.rung, s.rungs));
    const [mx, my] = mid(middle);
    // The info line's origin is its top middle.
    this.info.position.set(mx, my - Math.round(this.info.textHeight / 2));
  }
}
