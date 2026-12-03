import { Container, Graphics, Sprite } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { textures } from '../../core/assets';
import { ensureCharacters } from '../../core/assets/build';
import { CHARACTERS, textureName, type AnimName, type CharacterKey } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { LADDER_WARN_H, laddersSideways } from './sideways';

/** Frame `k` of a looping cycle, wrapped to the frames this character's sheet has for `anim`. */
function cycleFrame(key: CharacterKey, anim: AnimName, k: number): number {
  const n = CHARACTERS[key].anims[anim]?.frames ?? 1;
  return ((Math.floor(k) % n) + n) % n;
}

/** A stone or pitch coming down a ladder. */
export interface FallingThing {
  lane: number;
  y: number;
  kind: 'stone' | 'pitch';
  warn: number;
}

/** What the view reads at the end of the game's update (story/minigames/action.ts LaddersGame). */
export interface LaddersFrame {
  w: number;
  h: number;
  /** The masonry palette: base, ink, light. */
  wall: readonly string[];
  rung: number;
  rungs: number;
  lane: number;
  hitT: number;
  /** Screen y of the top rung. */
  top: number;
  heroY: number;
  falling: readonly FallingThing[];
  skin: CharacterKey;
  laneX(l: number): number;
  rungY(r: number): number;
  /** How far the wall has scrolled (px), when the game says (sideways); else after six rungs. */
  scroll?: number;
}

/**
 * The siege ladders' screen: the wall (in the chapter's masonry), three ladders, what comes down
 * them, Zampanò climbing, the axe-men on the parapet and the rung count. Redrawn in full at the
 * end of the game's update.
 */
export class LaddersView extends Container {
  private readonly g = new Graphics();
  private readonly hero: Sprite;
  private readonly info = new PixelText('', { color: C.white, shadow: '#000000', align: 'center' }).setOrigin(0.5, 0);
  private readonly axemen: Sprite[] = [];
  /** Sideways, the band under the HUD the wall comes down from under (over the axe-men); empty upright. */
  private readonly cover = new Graphics();
  /** Sideways, the bar's side zones' names (made on the first sideways frame); `info` names the middle. */
  private sides: [PixelText, PixelText] | null = null;
  /** The upright info line's width, set when the screen changes, not every frame (setStyle redraws the text). */
  private infoW = -1;

  /** `hard`: the axe-men hold the parapet. */
  constructor(skin: string, hard: boolean) {
    super();
    void ensureCharacters([skin, 'varangian']);
    this.hero = new Sprite(textures.get(textureName(skin as 'zampano', 'walk', 'N', 0)));
    this.hero.anchor.set(0.5, 0.9);
    this.addChild(this.g, this.hero, this.info);
    if (hard) {
      for (let k = 0; k < 2; k++) {
        const s = new Sprite(textures.get(textureName('varangian', 'idle', 'S', 0)));
        s.anchor.set(0.5, 0.9);
        this.axemen.push(s);
        this.addChild(s);
      }
    }
    this.addChild(this.cover);
  }

  /** How many axe-men hold the parapet (none in the rehearsal). */
  get axemanCount(): number {
    return this.axemen.length;
  }

  placeAxeman(k: number, x: number, y: number): void {
    this.axemen[k]!.position.set(x, y);
  }

  draw(s: LaddersFrame): void {
    const { w, h, top, heroY } = s;
    // Draw: wall, ladders, falling things.
    const g = this.g;
    g.clear();
    const [wallBase, wallInk, wallLight] = s.wall.map(hex);
    g.rect(0, 0, w, h).fill(wallInk!);
    // Bricks scroll down as he climbs.
    const scroll = s.scroll ?? Math.max(0, s.rung - 6) * 22;
    const off = scroll % 10;
    const base = Math.floor(scroll / 10);
    for (let row = -2; row < h / 10 + 2; row++) {
      const y = Math.round(row * 10 + off);
      const shift = ((row - base) & 1) * 10;
      for (let x = -shift; x < w; x += 20) {
        const tone = ((Math.floor(x / 20) * 7 + row - base) & 3) === 0 ? wallInk! : wallBase!;
        g.rect(x, y, 19, 9).fill(tone);
        g.rect(x + 1, y, 17, 1).fill(wallLight!);
        g.rect(x, y + 1, 1, 7).fill(wallLight!);
        if (((Math.floor(x / 20) + row - base) & 1) === 0) {
          for (let k = 0; k < 3; k++) g.rect(x + 10 + k * 2, y + 5 - k, 3, 1).fill(wallInk!);
        }
      }
    }
    if (top > -10) {
      g.rect(0, top - 30, w, 26).fill(wallBase!);
      g.rect(0, top - 30, w, 2).fill(wallLight!);
      for (let x = 0; x < w; x += 24) {
        g.rect(x, top - 40, 14, 12).fill(wallBase!);
        g.rect(x + 1, top - 40, 12, 1).fill(wallLight!);
      }
    }
    for (let l = 0; l < 3; l++) {
      const x = s.laneX(l);
      g.rect(x - 10, Math.max(top - 6, 0), 2, h).fill(0x5a3a1c);
      g.rect(x + 8, Math.max(top - 6, 0), 2, h).fill(0x5a3a1c);
      for (let r = 0; r <= s.rungs; r++) {
        const y = s.rungY(r);
        if (y > -5 && y < h + 5) g.rect(x - 10, y, 20, 2).fill(0x7a5430);
      }
    }
    // Sideways the warning shows in the foot of the band the wall comes down from under, under the
    // HUD's notices (drawZones draws it over the band).
    const sideways = isLandscape(w, h);
    for (const f of s.falling) {
      const x = s.laneX(f.lane);
      if (f.warn > 0) {
        if (!sideways && Math.floor(f.warn * 10) % 2) g.rect(x - 6, 2, 12, LADDER_WARN_H).fill(0xff3030);
        continue;
      }
      if (f.kind === 'stone') g.circle(x, f.y, 6).fill(0x9a9a9a).stroke({ width: 1, color: 0x3a3a3a });
      else g.ellipse(x, f.y, 5, 9).fill(0x1a1410);
    }
    this.hero.position.set(s.laneX(s.lane), heroY);
    // One walk cycle every four rungs, whatever the sheet's frame count.
    const skin = s.skin;
    const walkFrames = CHARACTERS[skin].anims.walk?.frames ?? 4;
    this.hero.texture = textures.get(textureName(skin, 'walk', 'N', cycleFrame(skin, 'walk', (s.rung * walkFrames) / 4)));
    this.hero.alpha = s.hitT > 0 && Math.floor(s.hitT * 12) % 2 ? 0.4 : 1;
    this.cover.clear();
    if (sideways) {
      this.drawZones(s);
      return;
    }
    if (this.sides) for (const t of this.sides) t.visible = false;
    this.info.setText(`${Math.min(s.rungs, Math.floor(s.rung))}/${s.rungs}  TAP MIDDLE: CLIMB  SIDES: LADDER`);
    if (this.infoW !== w - 16) {
      this.infoW = w - 16;
      this.info.setStyle({ maxWidth: this.infoW });
    }
    this.info.position.set(Math.round(w / 2), h - 28);
    frameRect(g, 4, h - 32, w - 8, 22, hex(C.yellow));
  }

  /**
   * Sideways: the band under the HUD, and the bar at the bottom cut into the three tap zones it
   * names (ladder left, climb with the rung count, ladder right), so a thumb on either side knows
   * what it does.
   */
  private drawZones(s: LaddersFrame): void {
    const L = laddersSideways(s.w, s.h);
    // The band under the HUD: the parapet, its axe-men and what falls come down from under it,
    // never behind the scene's title, the objective or the meters.
    const [, ink, light] = s.wall.map(hex);
    this.cover.rect(0, 0, s.w, L.cover).fill(ink!);
    this.cover.rect(0, L.cover - 2, s.w, 2).fill(light!);
    // What is about to fall: a blinking bar over its ladder, in the band's foot under the notices.
    for (const f of s.falling) {
      if (f.warn > 0 && Math.floor(f.warn * 10) % 2) this.cover.rect(s.laneX(f.lane) - 6, L.warnY, 12, LADDER_WARN_H).fill(0xff3030);
    }
    if (!this.sides) {
      const side = (text: string) => new PixelText(text, { color: C.white, shadow: '#000000' }).setOrigin(0.5);
      this.sides = [side('< LADDER'), side('LADDER >')];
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
    this.info.setText(`CLIMB ${Math.min(s.rungs, Math.floor(s.rung))}/${s.rungs}`);
    const [mx, my] = mid(middle);
    // The info line's origin is its top middle.
    this.info.position.set(mx, my - Math.round(this.info.textHeight / 2));
  }
}
