/**
 * The flying bridge's board against the TS (godot/src/ui/minigames/bridge_view.gd; godot/tests/unit/test_bridge_view.gd),
 * computed in the harness's Chromium on the booted game (its pixel font, the cast's sheets and the delivered dawn sky,
 * public/minigame-art/flying-bridge-dawn.png: real PIXI, no mocks). Numbers as `d` writes them (safe integers plain,
 * anything else "d:" bits).
 *
 * `functions`: the module's pure functions over grids of views, upright and sideways, odd and negative ones (a half
 * rounded, a negative half rounded), and views, notices' bottoms, text heights and widths that are NaN or infinite
 * (Math.max and Math.min over a NaN):
 * - `layouts`: [[w, h, upright, layout, hillX, rooms]]: bridgeUpright(w, h) and bridgeLayout(w, h) each as [openY,
 *   storeyTop, faceX0, faceX1, seaY, cx, deckY, mastTopY, lowY, bar [x, y, w, h], zones [[x, y, w, h] x 3]],
 *   bridgeHillX(layout) and barRoom of each zone;
 * - `shoutY`: [[w, h, clearTop, textH, y]] (bridgeShoutY on bridgeLayout(w, h); NAN_SHOUTS: a NaN notices' bottom or text
 *   height);
 * - `shoutX`: [[w, h, y, textW, x]] (bridgeShoutX on bridgeLayout(w, h)): y the shout's own (bridgeShoutY's) and the
 *   edge where it stops standing over the hillock (storeyTop - 18 and a pixel either side);
 * - `waits`: [[cause, streak, label]] (bridgeWaitLabel: null or { text, color });
 * - `labels`: [[w, h, hold, touch, crossed, crossers, wait, [three labels]]] (bridgeBarLabels on bridgeLayout(w, h));
 * - `emperors`: [[skin, face]] (bridgeEmperor);
 * - `skies`: [[w, seaY, artW, artH, dw, dh, [win x, y, w, h]]] (bridgeSky);
 * - `constants`: { BRIDGE_WAIT, BRIDGE_EMPEROR }.
 *
 * The runs (`run/<name>`): a BridgeView made (its art landed or not, see below), then painted through scripted
 * BridgeFrames. A drawing is band.dump.ts's tree (as action_view.dump.ts writes it): the display tree flattened depth
 * first, one record per node: ["c", x, y, scale x, scale y, rotation, alpha, visible, children count] (a container),
 * ["g", x, y, alpha, visible, instructions] (a Graphics: each instruction [action ("fill" | "stroke"), color, alpha,
 * width (a stroke's) or null, shapes], a shape ["rect", x, y, w, h], ["poly", closed, points] or ["ellipse", x, y,
 * halfWidth, halfHeight]; an instruction with no shape left out; a fill of one rect at alpha 1 written short, [color, x,
 * y, w, h]), ["s", texture, x, y, scale x, scale y, rotation, alpha, visible, anchor x, anchor y] (a Sprite), ["t",
 * spans [[text, color or null]], color, scale, maxWidth, lineGap, align, shadow, x, y, pivot x, pivot y, textWidth,
 * textHeight, alpha, visible] (a PixelText). A texture is named: "EMPTY" and "WHITE" (PIXI's), a registry name
 * ("zampanoKnight_idle_N_2"), or "sky:<w>x<h>:<fnv1a of its RGBA>" (the reduced dawn sky, read back from its canvas).
 *
 * A run is { skin (the one worn: wear), art ("landed": the sky read back before the first paint; "late": painted before
 * the load lands, then ["load"]; "none": the 2D context refused to read it back, the drawn sky throughout), ops, start,
 * out }: the view's tree `start` once made (and worn), then the ops: ["load"] (the sky's load lands: awaited),
 * ["drop", name] and ["put", name] (a texture taken out of the registry and put back: Mourtzouphlos's face before its
 * sheet is in, hidden) and ["paint", frame] (a BridgeFrame, its keys in the interface's order); out[k] the tree's
 * changes after ops[k]: [the
 * tree's length, [[index, record]]] with the records that changed since the op before (all of them when the length
 * changed); a Graphics that was already a Graphics there is written as ["G", x, y, alpha, visible, instruction count,
 * [[i, instruction]]] with only the instructions that changed.
 * The runs: `views` (the drawn sky over every view of VIEWS, the three dogs, the palettes, both phases, touch and keys),
 * `game` (a game scripted upright by touch and sideways by keys: the swing and the swell from tipAt, the drops that
 * missed and their waits (each cause, a mashed streak, a tear), the bite, the ropes' needle to the tear marks and past,
 * the men going over, the lean both ways, the shout under no notice and under notices, openings named by no index),
 * `sky` (the delivered sky reduced per view and kept while the view and the sea stay), `late` (the drawn sky until the
 * load lands, then reduced), `as` (Bagnaskiz played: Mourtzouphlos wears the king's face; hidden while the king's
 * sheet is out of the registry, before he ever showed it and after, his face kept).
 */
import { Container, Graphics, Sprite, Texture } from 'pixi.js';
import { STORY } from '../../../src/config';
import { textures, tryLoadTexture } from '../../../src/core/assets';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import { PixelText } from '../../../src/core/render/text/pixelText';
import { bridgeConfig, tipAt, type BridgeCause } from '../../../src/systems/story/flyingBridge';
import {
  barRoom,
  BRIDGE_EMPEROR,
  BRIDGE_WAIT,
  bridgeBarLabels,
  bridgeEmperor,
  bridgeHillX,
  bridgeLayout,
  bridgeShoutX,
  bridgeShoutY,
  bridgeSky,
  bridgeUpright,
  bridgeWaitLabel,
  BridgeView,
  type BridgeFrame,
} from '../../../src/ui/minigames/bridgeView';
import type { BridgeLayout, Rect } from '../../../src/ui/minigames/sideways';
import { SIZES } from './layout.dump';
import { d, enc, fixture, fnv1a, type Fixture } from './_lib';

const AREA = 'bridge_view';
const SRC = 'src/ui/minigames/bridgeView.ts';
const SKY_ART = 'minigame-art/flying-bridge-dawn.png';

/** The views of tests/bridgeScreen.test.ts (upright, sideways, the narrowest), layout.dump.ts's, odd and negative ones. */
const UPRIGHT: [number, number][] = [[192, 310], [216, 348], [216, 464], [270, 435], [270, 437], [270, 643]];
const SIDEWAYS: [number, number][] = [[430, 200], [480, 216], [523, 235], [341, 211], [320, 198], [642, 270]];
const ODD: [number, number][] = [[431, 201], [217, 401], [201, 431], [215, 465], [193, 311], [-201, -431], [-431, -201], [-217, 401], [217, -401], [180, 291], [187, 302]];
const VIEWS: [number, number][] = [...UPRIGHT, ...SIDEWAYS, ...SIZES, ...ODD];
/** Views no screen gives (NaN and the infinities): JS's Math.max and Math.min over a NaN (the port's JsMath, not maxf). */
const NAN_VIEWS: [number, number][] = [[NaN, 310], [216, NaN], [Infinity, 464], [216, Infinity], [-Infinity, 310]];
/** The views the board is painted at (the drawn sky): each kind of view once, the narrowest and the odd and negative. */
const DRAWN: [number, number][] = [[192, 310], [270, 437], [430, 200], [320, 198], [642, 270], [164, 258], [217, 401], [431, 201], [-201, -431], [-431, -201], [-217, 401], [217, -401], [180, 291], [523, 235]];
/** The masonry palettes: bridge.ts's default, and two stages'. */
const WALLS: string[][] = [['#8a7660', '#4b3630', '#c8ad88'], ['#e0b070', '#b48848', '#f4d098'], ['#f6d4d0', '#dcb0b4', '#fff0ec']];
const SKINS: CharacterKey[] = ['zampanoKnight', 'sbrimbrulonKnight', 'bagnaskizEmperor'];

const L9 = (L: BridgeLayout): unknown[] => [
  L.openY, L.storeyTop, L.faceX0, L.faceX1, L.seaY, L.cx, L.deckY, L.mastTopY, L.lowY,
  [L.bar.x, L.bar.y, L.bar.w, L.bar.h], L.zones.map((z: Rect) => [z.x, z.y, z.w, z.h]),
];

// --- The pure functions ---------------------------------------------------------------------------------------------------

/** A grid of views: widths and heights, both sides of the upright/sideways line, odd, negative, zero. */
function grid(): [number, number][] {
  const ws = [-431, -201, -1, 0, 1, 99, 179, 193, 201, 251, 271, 341, 431, 523, 643];
  const hs = [-643, -401, -1, 0, 1, 199, 201, 211, 291, 311, 349, 437, 465, 860];
  const out: [number, number][] = [];
  for (const w of ws) for (const h of hs) out.push([w, h]);
  return out;
}

function layouts(views: [number, number][]): unknown[] {
  return views.map(([w, h]) => {
    const L = bridgeLayout(w, h);
    return [w, h, L9(bridgeUpright(w, h)), L9(L), bridgeHillX(L), L.zones.map(barRoom)];
  });
}

const CLEAR_TOPS = [-30, 0, 84, 105, 106, 107, 128, 172, 300];
const TEXT_HS = [0, 8, 17];
const TEXT_WS = [0, 1, 15, 96, 97, 200, NaN];
/** A NaN notices' bottom or text height (Math.max over a NaN), on one view each way. */
const NAN_SHOUTS: [number, number, number, number][] = [[216, 464, NaN, 8], [216, 464, 0, NaN], [216, 464, 128, NaN], [430, 200, NaN, 8], [430, 200, 0, NaN]];

function shouts(views: [number, number][]): { shoutY: unknown[]; shoutX: unknown[] } {
  const shoutY: unknown[] = [];
  const shoutX: unknown[] = [];
  for (const [w, h] of views) {
    const L = bridgeLayout(w, h);
    const ys = new Set<number>();
    for (const clearTop of CLEAR_TOPS) {
      for (const textH of TEXT_HS) {
        const y = bridgeShoutY(L, w, h, clearTop, textH);
        shoutY.push([w, h, clearTop, textH, y]);
        ys.add(y);
      }
    }
    // The edge where it stops standing over the hillock.
    const edge = L.storeyTop - 18;
    for (const y of [edge - 1, edge, edge + 1, edge + 0.5]) ys.add(y);
    for (const y of ys) for (const textW of TEXT_WS) shoutX.push([w, h, y, textW, bridgeShoutX(L, w, y, textW)]);
  }
  for (const [w, h, clearTop, textH] of NAN_SHOUTS) shoutY.push([w, h, clearTop, textH, bridgeShoutY(bridgeLayout(w, h), w, h, clearTop, textH)]);
  return { shoutY, shoutX };
}

const CAUSES: BridgeCause[] = ['', 'air', 'stone', 'axe', 'tore'];
const STREAKS = [-1, 0, 1, 1.5, 1.9999999999999998, 2, 2.5, 3, 7, Infinity, NaN];

function waits(): unknown[] {
  const out: unknown[] = [];
  for (const cause of CAUSES) for (const streak of STREAKS) out.push([cause, streak, bridgeWaitLabel(cause, streak)]);
  return out;
}

const COUNTS: [number, number][] = [[0, 6], [6, 6], [10, 12], [1.5, 6], [NaN, -Infinity]];
const WAIT_WORDS = ['', ...Object.values(BRIDGE_WAIT)];

function labels(views: [number, number][]): unknown[] {
  const out: unknown[] = [];
  for (const [w, h] of views) {
    const L = bridgeLayout(w, h);
    for (const hold of [false, true]) {
      for (const touch of [false, true]) {
        for (const [crossed, crossers] of COUNTS) {
          for (const wait of hold || touch ? ['', 'TORN!'] : WAIT_WORDS) out.push([w, h, hold, touch, crossed, crossers, wait, bridgeBarLabels(L, hold, touch, crossed, crossers, wait)]);
        }
      }
    }
  }
  // The keys before the drop where the count stops fitting (the middle zone's width), every width from 150 to 270.
  for (let w = 150; w <= 270; w++) {
    const L = bridgeLayout(w, 464);
    for (const [crossed, crossers] of [[0, 6], [10, 12]] as [number, number][]) {
      out.push([w, 464, false, false, crossed, crossers, '', bridgeBarLabels(L, false, false, crossed, crossers)]);
    }
  }
  return out;
}

function emperors(): unknown[] {
  return ['zampanoKnight', 'sbrimbrulonKnight', 'bagnaskizEmperor', 'bagnaskiz', 'king', 'zampano', ''].map((skin) => [skin, bridgeEmperor(skin as CharacterKey)]);
}

function skies(): unknown[] {
  const out: unknown[] = [];
  const ws = [-201, -1, 0, 1, 180, 192, 215, 216, 217, 341, 430, 431, 642, 2172, 3001];
  const seas = [-100, -1, 0, 1, 14, 129, 143, 179, 269, 270, 373, 724, 1001];
  const arts: [number, number][] = [[2172, 724], [2171, 723], [1, 1], [3, 2]];
  for (const [artW, artH] of arts) {
    for (const w of ws) {
      for (const seaY of seas) {
        const s = bridgeSky(w, seaY, artW, artH);
        out.push([w, seaY, artW, artH, s.dw, s.dh, [s.win.x, s.win.y, s.win.w, s.win.h]]);
      }
    }
  }
  return out;
}

function functions(): Fixture {
  const views = [...VIEWS, ...grid(), ...NAN_VIEWS];
  // The shouts and the labels over fewer views (each a table of its own).
  const some: [number, number][] = [...UPRIGHT, ...SIDEWAYS, ...ODD, ...NAN_VIEWS];
  const { shoutY, shoutX } = shouts(some);
  const few: [number, number][] = [...UPRIGHT, ...SIDEWAYS, [180, 291], [187, 302], [-201, -431], [431, 201]];
  return fixture(AREA, 'functions', SRC, enc({
    layouts: layouts(views),
    shoutY,
    shoutX,
    waits: waits(),
    labels: labels(few),
    emperors: emperors(),
    skies: skies(),
    constants: { BRIDGE_WAIT, BRIDGE_EMPEROR },
  }));
}

// --- Records ----------------------------------------------------------------------------------------------------------------

type Shape = { type: string; x: number; y: number; width: number; height: number; halfWidth: number; halfHeight: number; points: number[]; closePath?: boolean };
type Instr = { action: string; data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Shape }[] } } } };

function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape: s }) => {
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      if (s.type === 'ellipse') return ['ellipse', d(s.x), d(s.y), d(s.halfWidth), d(s.halfHeight)];
      throw new Error(`bridge_view dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    const stroke = ins.action === 'stroke';
    const one = shapes[0]!;
    // A fill of one rect at alpha 1, the common case: [color, x, y, w, h].
    if (!stroke && shapes.length === 1 && one[0] === 'rect' && ins.data.style.alpha === 1) out.push([d(ins.data.style.color), ...one.slice(1)]);
    else out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), stroke ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

type TextInside = { content: { text: string; color?: string }[] };
const spansOf = (t: PixelText): unknown[] => (t as unknown as TextInside).content.map((s) => [s.text, s.color ?? null]);

/** The registry reversed (the first name of each texture), and the reduced skies' names. */
let registryNames = new Map<Texture, string>();
const skyNames = new Map<Texture, string>();

function loadNames(): void {
  registryNames = new Map();
  for (const [name, t] of (textures as unknown as { map: Map<string, Texture> }).map) if (!registryNames.has(t)) registryNames.set(t, name);
}

type Inside = Container & { sky: Sprite; skyArt: unknown; skyTex: Texture | null };

function texName(t: Texture, view: Inside): string {
  if (t === Texture.EMPTY) return 'EMPTY';
  if (t === Texture.WHITE) return 'WHITE';
  const reg = registryNames.get(t);
  if (reg) return reg;
  if (t === view.skyTex) {
    let name = skyNames.get(t);
    if (!name) {
      const c = t.source.resource as HTMLCanvasElement;
      const data = c.getContext('2d')!.getImageData(0, 0, c.width, c.height).data;
      name = `sky:${c.width}x${c.height}:${fnv1a(data)}`;
      skyNames.set(t, name);
    }
    return name;
  }
  throw new Error('bridge_view dump: a texture with no name');
}

function flat(c: Container, view: Inside, out: unknown[] = []): unknown[] {
  if (c instanceof PixelText) {
    const st = c.style;
    out.push(['t', spansOf(c), st.color, d(st.scale), d(st.maxWidth), d(st.lineGap), st.align, st.shadow, d(c.x), d(c.y), d(c.pivot.x), d(c.pivot.y), d(c.textWidth), d(c.textHeight), d(c.alpha), c.visible]);
    return out;
  }
  if (c instanceof Graphics) {
    out.push(['g', d(c.x), d(c.y), d(c.alpha), c.visible, gfxOf(c)]);
    return out;
  }
  if (c instanceof Sprite) {
    out.push(['s', texName(c.texture, view), d(c.x), d(c.y), d(c.scale.x), d(c.scale.y), d(c.rotation), d(c.alpha), c.visible, d(c.anchor.x), d(c.anchor.y)]);
    return out;
  }
  out.push(['c', d(c.x), d(c.y), d(c.scale.x), d(c.scale.y), d(c.rotation), d(c.alpha), c.visible, c.children.length]);
  for (const k of c.children) flat(k as Container, view, out);
  return out;
}

/** The tree's changes since `last` (see the header): [length, [[index, record]]]. */
function changes(tree: unknown[][], last: unknown[][]): unknown[] {
  const out: unknown[] = [];
  const same = tree.length === last.length;
  tree.forEach((rec, k) => {
    if (!same) {
      out.push([k, rec]);
      return;
    }
    const prev = last[k]!;
    if (JSON.stringify(prev) === JSON.stringify(rec)) return;
    if (rec[0] === 'g' && prev[0] === 'g') {
      const a = (prev[5] as unknown[]).map((x) => JSON.stringify(x));
      const b = rec[5] as unknown[];
      const diff: unknown[] = [];
      b.forEach((ins, i) => {
        if (a[i] !== JSON.stringify(ins)) diff.push([i, ins]);
      });
      out.push([k, ['G', rec[1], rec[2], rec[3], rec[4], b.length, diff]]);
      return;
    }
    out.push([k, rec]);
  });
  return [tree.length, out];
}

/** Waits (on the page's real timers: the harness stops only requestAnimationFrame) until `done()`. */
async function until(done: () => boolean, what: string): Promise<void> {
  const t0 = performance.now();
  while (!done()) {
    if (performance.now() - t0 > 20_000) throw new Error(`bridge_view dump: ${what} did not land in 20 s`);
    await new Promise((r) => setTimeout(r, 5));
  }
}

// --- Frames -----------------------------------------------------------------------------------------------------------------

const CFG = bridgeConfig(STORY.BRIDGE, 1);
const LOCK_MAX = CFG.AXE_RECOIL + CFG.MASH_MAX;

type Frame = { -readonly [K in keyof BridgeFrame]: BridgeFrame[K] };

/** A frame as BridgeGame.redraw hands it at sea time `t` (tipAt), with `over` on top (the interface's key order kept). */
function frame(w: number, h: number, t: number, over: Partial<Frame> = {}): Frame {
  const tip = tipAt(t, CFG);
  const f: Frame = {
    w,
    h,
    wall: WALLS[0]!,
    skin: 'zampanoKnight',
    touch: true,
    phase: 'drop',
    t,
    tipX: tip.x,
    lift: tip.lift,
    atTower: tip.atTower,
    openings: CFG.OPENINGS,
    axe: 1,
    bit: -1,
    lock: 0,
    cause: '',
    streak: 0,
    lockMax: LOCK_MAX,
    needle: 0,
    needleMax: CFG.NEEDLE_MAX,
    band: CFG.BAND,
    tear: CFG.TEAR,
    crossed: 0,
    crossers: CFG.CROSSERS,
    crossing: 0,
    lean: 0,
    shout: '',
    shoutT: 0,
    clearTop: 0,
  };
  return { ...f, ...over };
}

const paint = (f: Frame): unknown[] => ['paint', f];
/** Mourtzouphlos's face when Bagnaskiz is played (bridgeEmperor): the texture the `as` run takes out and puts back. */
const KING_FACE = 'king_idle_S_0';

/** Every view of VIEWS once: the three dogs, the palettes, both phases, touch and keys, waits and shouts in turn. */
function viewOps(views: [number, number][]): unknown[][] {
  return views.map(([w, h], k) => {
    const hold = k % 3 === 1;
    return paint(frame(w, h, 0.4 + k * 0.53, {
      wall: WALLS[k % WALLS.length]!,
      skin: SKINS[k % SKINS.length]!,
      touch: k % 2 === 0,
      phase: hold ? 'hold' : 'drop',
      axe: k % 3,
      bit: hold ? (k >> 1) % 3 : -1,
      lock: k % 4 === 2 ? 0.9 : 0,
      cause: k % 4 === 2 ? (['air', 'stone', 'axe', 'tore'] as const)[(k >> 2) % 4]! : '',
      streak: k % 8 === 6 ? 2 : 1,
      needle: hold ? ((k % 5) - 2) * 0.35 : 0,
      crossed: k % 7,
      crossing: hold ? (k % 4) * 0.3 : 0,
      lean: (k % 3) - 1,
      shout: k % 5 === 0 ? 'COME HITHER!' : 'HOLD!',
      shoutT: k % 5 < 2 ? 0.6 : 0,
      clearTop: k % 5 === 1 ? 128 : 0,
    }));
  });
}

/**
 * A game upright by touch or sideways by keys: the drop and its misses, the bite, the hold, the men over. The sea's
 * clock moves a hundredth of a second a frame (the shake of a wait moves; the waves mostly keep still: rows written
 * only where they change), the swing and the swell given in each frame, but in three frames of the sea moving on.
 */
function gameOps(w: number, h: number, touch: boolean, t0: number): unknown[][] {
  const ops: unknown[][] = [];
  const step = 0.011;
  let t = t0;
  const at = (over: Partial<Frame>) => {
    ops.push(paint(frame(w, h, t, { touch, ...over })));
    t += step;
  };
  // The swing and the swell (the sea moving on), nothing held.
  for (let k = 0; k < 3; k++) {
    at({ axe: k % 3 });
    t += 0.61;
  }
  for (const [tipX, lift, atTower] of [[-0.85, 0, false], [-0.3, 0.69, false], [0.17, 0.7, true], [0.85, 1, true]] as [number, number, boolean][]) {
    at({ tipX, lift, atTower, axe: 2 });
  }
  // Misses: short of the tower, on the stone, on the axe-man, a mashed streak; each wait running out (the shake).
  const misses: [BridgeCause, number][] = [['air', 1], ['stone', 1], ['axe', 1], ['air', 2], ['stone', 3], ['', 0]];
  for (const [cause, streak] of misses) {
    for (const lock of [3.9, LOCK_MAX, 1.3, 0.62, 0.004]) at({ lock, cause, streak, atTower: true, lift: 0.8, tipX: 0.2 });
  }
  // Waits with the tip low (no frame on it), and a lock run out with a cause left over (nothing said).
  at({ lock: 0.5, cause: 'air', streak: 1, atTower: false, lift: 0.1 });
  at({ lock: 0, cause: 'axe', streak: 1, atTower: true, lift: 0.9 });
  // At the tower, nothing waiting (the yellow frame); openings named by no index (0: the middle of the face).
  at({ atTower: true, lift: 1, tipX: -0.55 });
  at({ axe: 3, atTower: true, lift: 0.75, tipX: 0.61 });
  at({ axe: 0.5 });
  at({ axe: -1 });
  // The bite: held at each opening, the needle across the band to the tear marks and past, the men going over.
  const needles = [0, 0.2, 0.38, 0.39, -0.38, -0.6, 0.9, -0.9, 1.2, -1.3, 2.5];
  needles.forEach((needle, k) => at({ phase: 'hold', bit: k % 3, needle, crossed: k % 7, crossing: (k % 6) * 0.25, lean: (k % 3) - 1 }));
  // Held with a wait left over from a tear (the bar says nothing of it), with no opening bitten (none, or a gap).
  at({ phase: 'hold', bit: 1, lock: 0.8, cause: 'tore', streak: 3, needle: 0.1, crossing: 1.6 });
  at({ phase: 'hold', bit: -1, needle: -0.2 });
  at({ phase: 'hold', bit: 4, needle: 0.3 });
  at({ phase: 'hold', bit: 1.5, needle: 0.3, crossed: 6 });
  // The tear's wait back at the drop.
  at({ lock: 1.1, cause: 'tore', streak: 0, crossed: 3 });
  at({ lock: 2.2, cause: 'tore', streak: 4, crossed: 3 });
  // His shout: by the tents with no notice, under notices reaching down, gone.
  for (const [shoutT, clearTop, shout] of [[1.1, 0, 'COME HITHER!'], [0.8, 106, 'COME HITHER!'], [0.5, 150, 'HOLD!'], [0.2, 172, 'AXES TO THE BRIDGE!'], [0, 172, 'HOLD!']] as [number, number, string][]) {
    at({ shout, shoutT, clearTop, phase: 'hold', bit: 2, needle: -0.1, crossed: 4, crossing: 0.5 });
  }
  // The lean: hauled left, right, let go (the man going over walks on: his frame changes every eighth of a second).
  for (const lean of [-1, 1, 0, -0.5]) at({ phase: 'hold', bit: 0, needle: lean * 0.3, lean, crossed: 5, crossing: 0.9 });
  // Everyone over.
  at({ phase: 'hold', bit: 0, crossed: 6, crossing: 0 });
  return ops;
}

// --- The runs -----------------------------------------------------------------------------------------------------------------

/** The 2D context refused to read the sky back (readPixels gives null) while `fn` runs; `asked` set when it was asked. */
async function noRead<T>(art: Texture, fn: (asked: () => boolean) => Promise<T>): Promise<T> {
  const proto = HTMLCanvasElement.prototype as unknown as { getContext: (...a: unknown[]) => unknown };
  const saved = proto.getContext;
  let asked = false;
  proto.getContext = function (this: HTMLCanvasElement, ...a: unknown[]) {
    const o = a[1] as { willReadFrequently?: boolean } | undefined;
    if (a[0] === '2d' && o?.willReadFrequently && this.width === art.source.pixelWidth && this.height === art.source.pixelHeight) {
      asked = true;
      return null;
    }
    return saved.apply(this, a);
  };
  try {
    return await fn(() => asked);
  } finally {
    proto.getContext = saved;
  }
}

async function run(name: string, skin: CharacterKey, art: 'landed' | 'late' | 'none', ops: unknown[][]): Promise<Fixture> {
  const sky = await tryLoadTexture(SKY_ART);
  if (!sky) throw new Error(`bridge_view dump: ${SKY_ART} did not load`);
  const all = new Set<CharacterKey>(['varangian', 'knight', BRIDGE_EMPEROR, 'king', skin]);
  for (const op of ops) if (op[0] === 'paint') all.add((op[1] as Frame).skin);
  await ensureCharacters([...all]);
  loadNames();
  let view: Inside;
  if (art === 'none') {
    view = await noRead(sky, async (asked) => {
      const v = new BridgeView() as unknown as Inside;
      await until(asked, 'the sky');
      return v;
    });
    if (view.skyArt !== null) throw new Error('bridge_view dump: the sky was read back');
  } else {
    view = new BridgeView() as unknown as Inside;
    if (art === 'landed') await until(() => view.skyArt !== null, 'the sky');
  }
  (view as unknown as BridgeView).wear(skin);
  loadNames();
  const start = flat(view, view) as unknown[][];
  let last = start;
  const out: unknown[] = [];
  const map = (textures as unknown as { map: Map<string, Texture> }).map;
  const dropped = new Map<string, Texture>();
  for (const op of ops) {
    if (op[0] === 'load') await until(() => view.skyArt !== null, 'the sky');
    else if (op[0] === 'drop') {
      const name = op[1] as string;
      if (!map.has(name)) throw new Error(`bridge_view dump: no texture ${name} to drop`);
      dropped.set(name, map.get(name)!);
      map.delete(name);
    } else if (op[0] === 'put') {
      const name = op[1] as string;
      map.set(name, dropped.get(name)!);
      dropped.delete(name);
    } else (view as unknown as BridgeView).draw(op[1] as BridgeFrame);
    const tree = flat(view, view) as unknown[][];
    out.push(changes(tree, last));
    last = tree;
  }
  if (dropped.size) throw new Error('bridge_view dump: a texture left out of the registry');
  view.destroy({ children: true });
  return fixture(AREA, `run/${name}`, SRC, { skin, art, ops: enc(ops), start, out });
}

export async function dump(): Promise<Fixture[]> {
  return [
    functions(),
    await run('views', 'zampanoKnight', 'none', viewOps(DRAWN)),
    await run('game', 'zampanoKnight', 'none', [...gameOps(216, 400, true, 0.3), ...gameOps(430, 200, false, 5.1)]),
    await run('sky', 'zampanoKnight', 'landed', [
      paint(frame(192, 310, 1.2)),
      // The same view and sea: kept, not reduced again.
      paint(frame(192, 310, 1.3, { phase: 'hold', bit: 0, needle: 0.2, crossing: 0.4, crossed: 2 })),
      paint(frame(320, 198, 1.4, { touch: false })),
      paint(frame(320, 198, 1.5, { touch: false, lock: 1, cause: 'axe', streak: 1, atTower: true, lift: 0.8 })),
      // Back upright: reduced again.
      paint(frame(192, 310, 1.6, { shout: 'COME HITHER!', shoutT: 1 })),
      // Another height, the same width (the sea lower).
      paint(frame(192, 348, 1.7)),
    ]),
    await run('late', 'sbrimbrulonKnight', 'late', [
      paint(frame(193, 311, 0.2, { skin: 'sbrimbrulonKnight' })),
      paint(frame(341, 211, 0.3, { skin: 'sbrimbrulonKnight', touch: false })),
      ['load'],
      paint(frame(341, 211, 0.4, { skin: 'sbrimbrulonKnight', touch: false })),
      paint(frame(193, 311, 0.5, { skin: 'sbrimbrulonKnight', phase: 'hold', bit: 2, needle: -0.5, crossing: 0.7, crossed: 1 })),
    ]),
    await run('as', 'bagnaskizEmperor', 'none', [
      // The king's sheet not in yet: Mourtzouphlos hidden, with no face.
      ['drop', KING_FACE],
      paint(frame(216, 348, 2.1, { skin: 'bagnaskizEmperor', wall: WALLS[1]! })),
      ['put', KING_FACE],
      paint(frame(216, 348, 2.2, { skin: 'bagnaskizEmperor', wall: WALLS[1]!, phase: 'hold', bit: 1, lean: -1, crossing: 0.5, shout: 'COME HITHER!', shoutT: 0.4 })),
      paint(frame(480, 216, 2.3, { skin: 'bagnaskizEmperor', wall: WALLS[2]!, phase: 'hold', bit: 2, lean: 1, crossing: 1, touch: false, shout: 'HOLD!', shoutT: 0.4 })),
      // Out again: hidden, the face he showed kept.
      ['drop', KING_FACE],
      paint(frame(480, 216, 2.31, { skin: 'bagnaskizEmperor', wall: WALLS[2]!, touch: false, lock: 0.3, cause: 'stone', streak: 1 })),
      ['put', KING_FACE],
      paint(frame(480, 216, 2.32, { skin: 'bagnaskizEmperor', wall: WALLS[2]!, touch: false, lock: 0.2, cause: 'stone', streak: 1 })),
    ]),
  ];
}
