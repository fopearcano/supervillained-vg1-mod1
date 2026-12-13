import { Container, Graphics, Sprite, Texture, type DestroyOptions } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { textures, tryLoadTexture } from '../../core/assets';
import { animationFrame } from '../../core/assets/animationTiming';
import { ensureCharacters } from '../../core/assets/build';
import { readPixels, reducedTexture, type Pixels } from '../../core/assets/downscale';
import { CHARACTERS, textureName, type CharacterKey } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { hex } from '../../core/util/color';
import type { PixelWindow } from '../../core/util/resample';
import type { BridgeCause } from '../../systems/story/flyingBridge';
import { UPRIGHT_NOTICE_TOP } from '../hud/noticeStack';
import { C, frameRect } from '../widgets/retro';
import { BRIDGE_HILL_TOP, BRIDGE_STOREY, bridgeBar, bridgeSideways, SIDEWAYS_TOP, type BridgeLayout, type Rect } from './sideways';

/**
 * Upright, the room the story's first notice takes under UPRIGHT_NOTICE_TOP: two 8-px lines 2 px
 * apart and the 4 px the next keeps under it (NoticeStack). Mourtzouphlos's hillock stands under it.
 */
const UPRIGHT_NOTICE_ROOM = 22;

/**
 * The upright layout: the tower in the upper middle (never so high that the first notice under
 * the HUD covers Mourtzouphlos and his tents), the sea under it, the ship at the bottom.
 */
export function bridgeUpright(w: number, h: number): BridgeLayout {
  const lowest = UPRIGHT_NOTICE_TOP + UPRIGHT_NOTICE_ROOM + BRIDGE_HILL_TOP.EMPEROR + BRIDGE_STOREY;
  const openY = Math.max(Math.round(h * 0.33), lowest);
  const faceX0 = Math.round(w * 0.1);
  const deckY = h - 62;
  const mastTopY = deckY - 46;
  return {
    openY,
    storeyTop: openY - BRIDGE_STOREY,
    faceX0,
    faceX1: w - faceX0,
    seaY: Math.round(h * 0.58),
    cx: Math.round(w / 2),
    deckY,
    mastTopY,
    lowY: mastTopY - 12,
    ...bridgeBar(w, h),
  };
}

export function bridgeLayout(w: number, h: number): BridgeLayout {
  return isLandscape(w, h) ? bridgeSideways(w, h) : bridgeUpright(w, h);
}

/** The shout's lower edge over his hillock: this many px over the storey's top (3 px into his head). */
const SHOUT_OVER = 18;
/**
 * Mourtzouphlos's hillock from its middle (bridgeHillX): the left tent's skirt 21 px left of it
 * (the tent 14 px left, 7 px wide either way); he stands 2 px left of it, 10 px wide either way.
 */
const HILL_LEFT = 21;

/** The middle of Mourtzouphlos's hillock across (his tents 14 px left and 8 px right of it). */
export function bridgeHillX(L: Pick<BridgeLayout, 'faceX0' | 'faceX1'>): number {
  return Math.round(L.faceX1 - (L.faceX1 - L.faceX0) * 0.12);
}

/**
 * Where Mourtzouphlos's shout stands (its lower edge: the text hangs over it, `textH` high): over
 * his hillock; upright, under the story's notices showing (`clearTop`: below them, 0 with none);
 * held sideways, under the HUD's band (SIDEWAYS_TOP), where the notices and the meters would cover it.
 */
export function bridgeShoutY(L: BridgeLayout, w: number, h: number, clearTop: number, textH: number): number {
  const over = L.storeyTop - SHOUT_OVER;
  return isLandscape(w, h) ? Math.max(over, SIDEWAYS_TOP + 2 + textH) : Math.max(over, clearTop + textH);
}

/**
 * The shout's middle across, its lower edge at `y` (bridgeShoutY), `textW` wide, inside the view:
 * over his hillock while it stands over it; pushed down onto him (under the notices, or under the
 * HUD's band held sideways), beside it on the left instead, clear of his tents and his face.
 */
export function bridgeShoutX(L: BridgeLayout, w: number, y: number, textW: number): number {
  const half = Math.ceil(textW / 2) + 2;
  const hillX = bridgeHillX(L);
  const x = y <= L.storeyTop - SHOUT_OVER ? hillX : hillX - HILL_LEFT - 2 - half;
  return Math.max(half, Math.min(w - half, x));
}

/** The pixel font's advance (px a letter). */
const GLYPH = 8;

/** The most a label of the bar may run in its zone: a pixel of frame and one of air either side. */
export function barRoom(z: Rect): number {
  return z.w - 4;
}

/**
 * What the bar's middle says while a missed drop waits (BridgeFrame.cause): short of the tower, on
 * the stone, on the axe-man, torn loose; a miss in a row (the drop mashed) says STEADY! instead.
 * Each at most 8 letters: the middle zone has 64 px at its narrowest (180 x 291; a test checks).
 */
export const BRIDGE_WAIT = { air: 'TOO LOW', stone: 'ON STONE', axe: 'AXES!', tore: 'TORN!', mash: 'STEADY!' } as const;

/** The wait's word and colour (orange: the sea's timing; red: the axe-man, a tear or a mashed drop); null with none. */
export function bridgeWaitLabel(cause: BridgeCause, streak: number): { text: string; color: string } | null {
  if (!cause) return null;
  if (cause !== 'tore' && streak >= 2) return { text: BRIDGE_WAIT.mash, color: C.red };
  return { text: BRIDGE_WAIT[cause], color: cause === 'air' || cause === 'stone' ? C.orange : C.red };
}

/**
 * The bar's three labels (haul left, the middle, haul right) for the phase and the input in use.
 * Held, the sides haul (their arrows name the keys too) and the middle counts the men over. Before
 * the drop, a touch player taps anywhere (DROP on all three); a keyboard player reads the key in
 * the middle (with the count where it fits) and nothing on the sides, whose keys do not drop.
 * While a missed drop waits (`wait`: bridgeWaitLabel's word), the middle says why and the sides
 * nothing: a press drops nothing then.
 */
export function bridgeBarLabels(
  L: Pick<BridgeLayout, 'zones'>,
  hold: boolean,
  touch: boolean,
  crossed: number,
  crossers: number,
  wait = '',
): [string, string, string] {
  const count = `${crossed}/${crossers}`;
  if (hold) return ['< HAUL', `OVER ${count}`, 'HAUL >'];
  if (wait) return ['', wait, ''];
  if (touch) return ['DROP', `DROP ${count}`, 'DROP'];
  const key = `SPACE ${count}`;
  return ['', key.length * GLYPH <= barRoom(L.zones[1]) ? key : 'SPACE', ''];
}

/** Mourtzouphlos's face: Bagnaskiz in the Byzantine armour (he is the emperors' face). */
export const BRIDGE_EMPEROR: CharacterKey = 'bagnaskizEmperor';

/**
 * Mourtzouphlos's face for the dog at the ropes (`skin`): Bagnaskiz's crowned one; when the dog at
 * the ropes already wears it (?as=bagnaskiz), the crowned king's, so he is never a second copy of
 * the player (the same 40-px cell and anchor: his head as high over the hillock).
 */
export function bridgeEmperor(skin: CharacterKey): CharacterKey {
  return skin === BRIDGE_EMPEROR ? 'king' : BRIDGE_EMPEROR;
}

/** The delivered dawn sky (its size and proportion are read from the file). */
const SKY_ART = 'minigame-art/flying-bridge-dawn.png';

/**
 * The sky painting (artW x artH) as drawn on a board `w` wide with the sea at `seaY`: reduced to
 * dw x dh (at least as wide as the view and down to the sea, the art's proportions kept), and the
 * window of it the view shows, from the left edge (its middle behind the board's) down to the sea.
 */
export function bridgeSky(w: number, seaY: number, artW: number, artH: number): { dw: number; dh: number; win: PixelWindow } {
  const scale = Math.max(w / artW, seaY / artH);
  const dw = Math.max(w, Math.round(artW * scale));
  const dh = Math.max(seaY, Math.round(artH * scale));
  // Where the scaled sprite stood before (its left at round(spare / 2)); `|| 0`: never -0.
  return { dw, dh, win: { x: -Math.round((w - dw) / 2) || 0, y: dh - seaY, w, h: seaY } };
}

/** What the view reads (story/minigames/bridge.ts BridgeGame, at the end of its update and in redraw). */
export interface BridgeFrame {
  w: number;
  h: number;
  /** The masonry palette: base, ink, light. */
  wall: readonly string[];
  /** Who is at the ropes (Zampano's dream costume, for whoever is played). */
  skin: CharacterKey;
  /** The player plays by touch: the bar says where to tap; otherwise it names the keys. */
  touch: boolean;
  phase: 'drop' | 'hold';
  /** The sea's clock (the waves, his idle). */
  t: number;
  /** The bridge's end: across the face (-1..1) and up with the swell (0..1). */
  tipX: number;
  lift: number;
  atTower: boolean;
  openings: readonly number[];
  /** The opening the axe-man holds (drop), the one the bridge bit (hold). */
  axe: number;
  bit: number;
  /** Seconds before the next drop (a miss shakes the bridge). */
  lock: number;
  /** What the wait is for (the bar's middle says it while `lock` runs), the misses in a row, and the longest wait (its strip's full length). */
  cause: BridgeCause;
  streak: number;
  lockMax: number;
  /** The ropes' needle (-needleMax..needleMax), the band the men go over in, the tear marks. */
  needle: number;
  needleMax: number;
  band: number;
  tear: number;
  crossed: number;
  crossers: number;
  /** The man going over now, 0..1 of the way. */
  crossing: number;
  /** He turns toward the rope he hauled a moment ago: -1 the left, 1 the right, 0 none. */
  lean: number;
  /** Mourtzouphlos's shout by his tents, and how long it still shows. */
  shout: string;
  shoutT: number;
  /** Upright, the story's notices end above this line (0: none showing): the shout keeps under it. */
  clearTop: number;
}

const WOOD = 0x724934;
const HIDE = 0xb9895d;
const HIDE_INK = 0x422832;
const SEA = 0x194462;
const SEA_LIGHT = 0x3b8890;
const SKY = 0x4d557e;
const SKY_LOW = 0x827993;
const PLANK = 0xaf7541;
const PLANK_INK = 0x482c34;
const ROPE = 0xd8bc80;
const SCARLET = 0xb63846;

/**
 * 7.7's flying bridge: the tower (a wooden storey hung with hides over the masonry, its openings),
 * the sea, the Bishop of Soissons' ship covered with timber and vine-cuttings, its bridge from the
 * masthead to the tower, Zampanò at the ropes, the axe-man, the man going over, Mourtzouphlos's
 * scarlet tents on his hillock behind, and the bar of three tap zones. Redrawn in full from a
 * BridgeFrame (BridgeGame.redraw: at the end of its update, and after a turn under the pause).
 */
export class BridgeView extends Container {
  /** The dawn sky, reduced to the size it is drawn at (bridgeSky) for the view's width and sea: `skyFor`. */
  private readonly sky = new Sprite({ visible: false });
  private skyArt: Pixels | null = null;
  private skyFor = '';
  private skyTex: Texture | null = null;
  private readonly g = new Graphics();
  private readonly front = new Graphics();
  private readonly hero: Sprite;
  private readonly axeman: Sprite;
  private readonly crosser: Sprite;
  private readonly emperor: Sprite;
  private readonly shout = new PixelText('', { color: '#c070f0', shadow: '#000000', align: 'center' }).setOrigin(0.5, 1);
  private readonly labels: [PixelText, PixelText, PixelText];

  constructor() {
    super();
    void ensureCharacters(['varangian', 'knight', BRIDGE_EMPEROR]);
    const sprite = (key: string, dir: 'N' | 'S') => {
      const s = new Sprite(textures.get(textureName(key as 'zampano', 'idle', dir, 0)));
      s.anchor.set(0.5, 0.9);
      return s;
    };
    // Dressed when the game starts (wear): his texture is set at every draw.
    this.hero = new Sprite();
    this.hero.anchor.set(0.5, 0.9);
    this.axeman = sprite('varangian', 'S');
    this.crosser = sprite('knight', 'N');
    // His face is set at every draw (bridgeEmperor: never the one at the ropes).
    this.emperor = new Sprite();
    this.emperor.anchor.set(0.5, 0.9);
    this.emperor.scale.set(0.5);
    const label = () => new PixelText('', { color: C.white, shadow: '#000000' }).setOrigin(0.5);
    this.labels = [label(), label(), label()];
    this.addChild(this.sky, this.g, this.emperor, this.axeman, this.front, this.crosser, this.hero, this.shout, ...this.labels);
    // Read back once: draw reduces it to the size it is shown at (the code-drawn sky until then,
    // and where it cannot be read).
    void tryLoadTexture(SKY_ART).then((art) => {
      if (!art || this.destroyed) return;
      this.skyArt = readPixels(art);
    });
  }

  /** Who is at the ropes, and Mourtzouphlos's face for him (their sheets loaded if they are not yet). */
  wear(skin: CharacterKey): void {
    void ensureCharacters([skin, bridgeEmperor(skin)]);
  }

  /** The sky for a board `w` wide with the sea at `seaY`: reduced again only when either changed (a turn). */
  private fitSky(w: number, seaY: number): void {
    const art = this.skyArt;
    if (!art) return;
    const key = `${w}x${seaY}`;
    if (key === this.skyFor) return;
    const S = bridgeSky(w, seaY, art.width, art.height);
    const tex = reducedTexture(art, S.dw, S.dh, S.win);
    this.sky.texture = tex ?? Texture.EMPTY;
    this.sky.position.set(0, 0);
    this.sky.visible = tex !== null;
    this.skyTex?.destroy(true);
    this.skyTex = tex;
    this.skyFor = key;
  }

  override destroy(options?: DestroyOptions): void {
    this.sky.texture = Texture.EMPTY;
    this.skyTex?.destroy(true);
    this.skyTex = null;
    this.skyArt = null;
    super.destroy(options);
  }

  draw(s: BridgeFrame): void {
    const L = bridgeLayout(s.w, s.h);
    const g = this.g;
    const f = this.front;
    g.clear();
    f.clear();
    const { w, h } = s;
    // The sky (at least as wide as the view and down to the sea, its middle behind the tower's,
    // both edges covered: bridgeSky, drawn 1:1), and Mourtzouphlos's hillock behind the tower with
    // his scarlet tents.
    this.fitSky(w, L.seaY);
    if (!this.sky.visible) {
      g.rect(0, 0, w, L.seaY).fill(SKY);
      const horizon = Math.round(L.storeyTop * 0.6);
      g.rect(0, horizon, w, L.seaY - horizon).fill(SKY_LOW);
    }
    // Over the storey's top: the tents' finials 16 px, his head 21 (BRIDGE_HILL_TOP: keep in step).
    const hillX = bridgeHillX(L);
    g.ellipse(hillX, L.storeyTop + 4, Math.round(w * 0.2), 12).fill(0x4a5a30);
    for (const dx of [-14, 8]) {
      const x = hillX + dx;
      const y = L.storeyTop - 4;
      g.poly([x - 7, y, x, y - 10, x + 7, y]).fill(SCARLET);
      g.poly([x, y - 10, x + 7, y, x + 2, y]).fill(0x682d49);
      g.rect(x - 1, y - 12, 1, 3).fill(0xe8c040);
    }
    // Never a second copy of the one at the ropes; shown once his sheet is in (no 'missing texture').
    const face = textureName(bridgeEmperor(s.skin), 'idle', 'S', 0);
    this.emperor.visible = textures.has(face);
    if (this.emperor.visible) this.emperor.texture = textures.get(face);
    this.emperor.position.set(hillX - 2, L.storeyTop - 3);
    this.shout.visible = s.shoutT > 0;
    if (this.shout.visible) {
      this.shout.setText(s.shout);
      // Over his hillock (or beside it), inside the view, clear of the notices and the HUD.
      const y = bridgeShoutY(L, w, h, s.clearTop, this.shout.textHeight);
      this.shout.position.set(bridgeShoutX(L, w, y, this.shout.textWidth), y);
    }
    // The tower: the wooden storey hung with hides, its openings, the masonry down to the sea.
    const [wallBase, wallInk, wallLight] = s.wall.map(hex);
    const fw = L.faceX1 - L.faceX0;
    g.rect(L.faceX0, L.storeyTop, fw, L.openY + 12 - L.storeyTop).fill(WOOD);
    for (let x = L.faceX0 + 2; x < L.faceX1 - 8; x += 14) {
      g.rect(x, L.storeyTop + 3, 11, 6).fill(HIDE);
      g.rect(x, L.storeyTop + 9, 11, 1).fill(HIDE_INK);
      g.rect(x + 1, L.storeyTop + 4, 9, 1).fill(0xd8ac75);
      g.rect(x + 2, L.storeyTop + 7, 1, 1).fill(0xeee0a1);
      g.rect(x + 8, L.storeyTop + 7, 1, 1).fill(0xeee0a1);
    }
    g.rect(L.faceX0, L.storeyTop, fw, 2).fill(HIDE_INK);
    for (let x = L.faceX0; x < L.faceX1; x += 10) g.rect(x, L.storeyTop - 5, 6, 5).fill(WOOD);
    g.rect(L.faceX0, L.openY + 12, fw, L.seaY - L.openY - 12).fill(wallBase!);
    for (let y = L.openY + 12, row = 0; y < L.seaY; y += 8, row++) {
      g.rect(L.faceX0, y, fw, 1).fill(wallInk!);
      for (let x = L.faceX0 + (row & 1) * 8; x < L.faceX1; x += 16) {
        g.rect(x, y + 1, 1, 7).fill(wallInk!);
        if (x + 13 < L.faceX1) g.rect(x + 4, y + 5, 6 + (row % 4), 1).fill({ color: wallInk!, alpha: 0.25 });
      }
      g.rect(L.faceX0, y + 1, fw, 1).fill({ color: wallLight!, alpha: 0.35 });
    }
    const ox = (o: number) => Math.round(L.cx + o * (fw / 2));
    s.openings.forEach((o, k) => {
      const x = ox(o);
      const y = L.openY;
      g.poly([x - 10, y + 10, x - 10, y - 6, x - 5, y - 11, x + 5, y - 11, x + 10, y - 6, x + 10, y + 10])
        .fill(k === s.bit ? 0xe9c361 : 0x9a6d4e).stroke({ width: 1, color: HIDE_INK });
      g.poly([x - 8, y + 8, x - 8, y - 5, x - 4, y - 9, x + 4, y - 9, x + 8, y - 5, x + 8, y + 8])
        .fill(0x1a1424);
      g.rect(x - 9, y + 8, 18, 2).fill(k === s.bit ? 0xfcdd79 : 0xc49863);
    });
    this.axeman.visible = s.phase === 'drop';
    this.axeman.position.set(ox(s.openings[s.axe] ?? 0), L.openY + 9);
    // The sea, never quiet.
    g.rect(0, L.seaY, w, h - L.seaY).fill(SEA);
    g.rect(0, L.seaY, w, 2).fill(0x376b81);
    for (let y = L.seaY + 6, k = 0; y < h; y += 9, k++) {
      const shift = Math.round(Math.sin(s.t * 1.3 + k) * 6);
      for (let x = (k % 2) * 12 - 24 + shift; x < w; x += 24) {
        g.rect(x, y, 10, 1).fill(SEA_LIGHT);
        g.rect(x + 3, y + 1, 12, 1).fill(0x235975);
        if (((Math.floor(x / 24) + k) & 3) === 0) g.rect(x + 1, y - 1, 4, 1).fill(0x6ea5a2);
      }
    }
    // The bridge's end: across the face, from the trough up to the openings.
    let tx: number;
    let ty: number;
    if (s.phase === 'hold') {
      tx = ox(s.openings[s.bit] ?? 0) + Math.round(s.needle * 12);
      ty = L.openY + 6;
    } else {
      const shake = s.lock > 0 ? Math.round(Math.sin(s.t * 60) * 2 * Math.min(1, s.lock)) : 0;
      tx = Math.round(L.cx + s.tipX * (fw / 2)) + shake;
      ty = Math.round(L.lowY + (L.openY + 6 - L.lowY) * s.lift);
    }
    // The ship: the hull covered with timber and vine-cuttings, the mast, the bridge, its ropes.
    const hullW = Math.round(w * 0.5);
    f.poly([L.cx - hullW / 2, L.deckY, L.cx + hullW / 2, L.deckY, L.cx + hullW / 2 - 10, L.deckY + 16, L.cx - hullW / 2 + 10, L.deckY + 16]).fill(0x4a2e18);
    f.rect(L.cx - hullW / 2 + 4, L.deckY + 3, hullW - 8, 2).fill(0xc0864e);
    f.rect(L.cx - hullW / 2 + 7, L.deckY + 8, hullW - 14, 2).fill(0x855239);
    f.rect(L.cx - hullW / 2, L.deckY - 3, hullW, 4).fill(0x48664a);
    for (let x = L.cx - hullW / 2 + 2; x < L.cx + hullW / 2 - 2; x += 5) f.rect(x, L.deckY - 4 + ((x >> 2) & 1), 3, 1).fill(0x83935b);
    f.rect(L.cx - 2, L.mastTopY - 14, 4, L.deckY - L.mastTopY + 14).fill(0x70412d);
    f.rect(L.cx - 1, L.mastTopY - 14, 1, L.deckY - L.mastTopY + 14).fill(0xbe845a);
    const bx = L.cx;
    const by = L.mastTopY;
    f.poly([bx - 6, by, bx + 6, by, tx + 4, ty, tx - 4, ty]).fill(PLANK).stroke({ width: 1, color: PLANK_INK });
    for (let k = 1; k < 6; k++) {
      const t = k / 6;
      const x = bx + (tx - bx) * t;
      const y = by + (ty - by) * t;
      const half = 6 - 2 * t;
      f.rect(Math.round(x - half), Math.round(y), Math.round(half * 2), 1).fill(PLANK_INK);
    }
    f.moveTo(L.cx, L.mastTopY - 14).lineTo(tx - 4, ty - 6).stroke({ width: 1, color: ROPE });
    f.moveTo(L.cx, L.mastTopY - 14).lineTo(tx + 4, ty - 6).stroke({ width: 1, color: ROPE });
    f.moveTo(tx, ty).lineTo(L.cx - 10, L.deckY - 10).stroke({ width: 1, color: ROPE, alpha: 0.8 });
    if (s.phase === 'drop' && s.atTower) frameRect(f, tx - 6, ty - 3, 12, 6, hex(s.lock > 0 ? C.red : C.yellow));
    // Zampanò at the ropes (idle, turned a moment toward the rope he hauled); the man going over.
    this.hero.position.set(L.cx - 12, L.deckY + 2);
    const idle = CHARACTERS[s.skin].anims.idle;
    const dir = s.lean < 0 ? 'NW' : s.lean > 0 ? 'NE' : 'N';
    this.hero.texture = textures.get(textureName(s.skin, 'idle', dir, idle ? animationFrame(idle, s.t) : 0));
    this.crosser.visible = s.phase === 'hold';
    if (this.crosser.visible) {
      const k = Math.min(1, s.crossing);
      this.crosser.position.set(Math.round(bx + (tx - bx) * k), Math.round(by + (ty - by) * k));
      const frames = CHARACTERS.knight.anims.walk?.frames ?? 1;
      this.crosser.texture = textures.get(textureName('knight', 'walk', 'N', Math.floor(s.t * 8) % frames));
      // A man of the 120 px cast goes over at the 40 px men's size: the bridge, the tower's opening
      // and the axe-man are drawn for them.
      this.crosser.scale.set((1 - 0.35 * k) * Math.min(1, 40 / CHARACTERS.knight.frameW));
    }
    this.drawBar(s, L);
  }

  /** The bar: three zones (haul left, drop / the count and the ropes' needle, haul right). */
  private drawBar(s: BridgeFrame, L: BridgeLayout): void {
    const f = this.front;
    for (const z of L.zones) {
      f.rect(z.x, z.y, z.w, z.h).fill({ color: 0x000000, alpha: 0.55 });
      frameRect(f, z.x, z.y, z.w, z.h, hex(C.yellow));
    }
    const mid = (z: Rect) => [Math.round(z.x + z.w / 2), Math.round(z.y + z.h / 2)] as const;
    const [left, middle, right] = L.zones;
    const hold = s.phase === 'hold';
    // A missed drop's wait: why, in the middle, over a strip that empties as it runs out.
    const wait = !hold && s.lock > 0 ? bridgeWaitLabel(s.cause, s.streak) : null;
    const texts = bridgeBarLabels(L, hold, s.touch, s.crossed, s.crossers, wait?.text ?? '');
    this.labels.forEach((label, k) => label.setText(k === 1 && wait ? [{ text: wait.text, color: wait.color }] : texts[k]!));
    this.labels[0].position.set(...mid(left));
    this.labels[2].position.set(...mid(right));
    const [mx, my] = mid(middle);
    if (!hold && !wait) {
      this.labels[1].position.set(mx, my);
      return;
    }
    this.labels[1].position.set(mx, my - 4);
    const gx = middle.x + 6;
    const gw = middle.w - 12;
    const gy = middle.y + middle.h - 7;
    if (wait) {
      // The longer the wait (a mashed drop), the longer the strip; it shrinks to the middle.
      const len = Math.max(1, Math.round(gw * Math.min(1, s.lock / s.lockMax)));
      f.rect(gx + Math.floor((gw - len) / 2), gy, len, 4).fill(hex(wait.color));
      return;
    }
    // The ropes' needle: the band the men go over in, the tear marks, the needle.
    const at = (v: number) => Math.round(gx + gw / 2 + (v / s.needleMax) * (gw / 2));
    f.rect(gx, gy, gw, 4).fill(0x3a1a1a);
    f.rect(at(-s.band), gy, at(s.band) - at(-s.band), 4).fill(0x2a7a3a);
    f.rect(at(-s.tear), gy - 1, 1, 6).fill(hex(C.red));
    f.rect(at(s.tear), gy - 1, 1, 6).fill(hex(C.red));
    f.rect(at(s.needle) - 1, gy - 2, 3, 8).fill(hex(C.yellow));
  }
}
