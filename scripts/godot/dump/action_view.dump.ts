/**
 * The action games' boards against the TS (godot/src/ui/minigames/boat_view.gd, ladders_view.gd, tug_view.gd;
 * godot/tests/unit/test_action_views.gd), computed in the harness's Chromium on the booted game (its pixel font, the
 * cast's sheets and the painted backdrops of public/minigame-art/: real PIXI, no mocks). Numbers as `d` writes them
 * (safe integers plain, anything else "d:" bits).
 *
 * A drawing is band.dump.ts's tree: the display tree flattened depth first, one record per node: ["c", x, y, scale x,
 * scale y, rotation, alpha, visible, children count] (a container), ["g", x, y, alpha, visible, instructions] (a
 * Graphics: each instruction [action ("fill" | "stroke"), color, alpha, width (a stroke's) or null, shapes], a shape
 * ["rect", x, y, w, h] or ["poly", closed, points]; an instruction with no shape left out; a fill of one rect at alpha 1
 * written short, [color, x, y, w, h]), ["m", texture, x, y, width, height, tilePosition x, tilePosition y, alpha,
 * visible] (a TilingSprite: the ladders' masonry), ["s", texture, x, y, scale x, scale y, rotation, alpha, visible,
 * anchor x, anchor y] (a Sprite), ["t", text, color, scale, maxWidth, lineGap, align, shadow, x, y, pivot x, pivot y,
 * textWidth, textHeight, alpha, visible] (a PixelText). The tug's seat (the prince's mask) is a child of the view, last,
 * as the TS adds it. A texture is
 * named: "EMPTY" and "WHITE" (PIXI's), a registry name ("zampanoKnight_sit_E_3"), "art:<url>" (a painted backdrop as
 * tryLoadTexture gives it), "frame:<url>:x,y,w,h" (a frame of one: the tug's run where the layer is not reduced),
 * "reduced:layer" and "reduced:piece" (the tug's reduced layer and run).
 *
 * A run is { board, args, late, ops, start, out } (the ladders' also `walls`, the masonry palettes its ops index; the
 * tug's also `noread` and `pixels`): the view made with `args` (the boat: [skin, mate | null]; the ladders: [skin]; the
 * tug: [skin, labels, friend]), its tree `start` right after it is made (`late`: before its art
 * has loaded, else once it has), then the ops: ["load"] (the art's loads land: awaited) and ["paint", ...] (the boat:
 * [w, h, progress, water, bailing, ready, sinceStroke, time, touch] as a BoatFrame; the ladders: [w, h, hudBottom (the
 * upright layout's laddersUpright(w, h, hudBottom); null: sideways, laddersSideways(w, h)), wall (an index of `walls`),
 * rung, rungs, height, lane, hitT, stones [[lane, r, warn]], touch, time]; the tug: [w, h, pos, time, sincePull,
 * touch]); out[k] the tree's changes after ops[k]: [the tree's length, [[index, record]]] with the records that changed
 * since the op before (all of them when the length changed); a Graphics that was already a Graphics there is written
 * as ["G", x, y, alpha, visible, instruction count, [[i, instruction]]] with only the instructions that changed.
 * The tug's runs also hold `pixels`: { layer: [w, h, fnv1a of the RGBA], piece: [...] } of its reduced textures (null
 * where not reduced). `noread`: the tug's layer could not be read back (the 2D context refused while its load landed:
 * readPixels gives null), so it is drawn at ART_SCALE from the art itself.
 * The runs: the boat with Watson (every view of VIEWS, then a crossing upright by touch and sideways by keys: strokes, the
 * oar's swing, splashes, a swamp bailed out with the bucket swung and its drops, alongside, the clamps), alone (drawn
 * before the skiff's art lands, then loaded), as Bagnaskiz with the prince in the bow (no `sit`: he stands); the ladders'
 * climb (every view; rungs, ladders changed, stones warning, falling under the band and in view, a hit and its slide,
 * sideways the zones; the edges a mutation check found missing: a stone's foot exactly at the band's foot, the ground's
 * top exactly at the screen's foot), a short wall (the parapet's edge, the top), the wall drawn before the masonry lands;
 * the tug at the breach and on the golden horn (every view, and widths where the run's next piece would start exactly a
 * step left of the screen; pulls by touch and keys), each before its art lands and unreadable. A review's mutation check
 * added more edges: the boat's ripples and rail posts ending exactly at the screen's right edge; the ladders' rung
 * drawn exactly at h + 5, rails exactly empty (past the top), a merlon starting at the right edge, the drawn wall's row
 * starting at the screen's foot, a height and a time under 0 (beyond what the game hands the view: JS's `%` of a
 * negative count); the golden horn's cloud starting at the right edge.
 */
import { Container, Graphics, Sprite, Texture, TilingSprite } from 'pixi.js';
import { isLandscape } from '../../../src/core/app/display';
import { textures, tryLoadTexture } from '../../../src/core/assets';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import { PixelText } from '../../../src/core/render/text/pixelText';
import type { Stone } from '../../../src/systems/story/ladders';
import { BoatView } from '../../../src/ui/minigames/boatView';
import { LaddersView } from '../../../src/ui/minigames/laddersView';
import { laddersRungY, laddersSideways, laddersUpright } from '../../../src/ui/minigames/sideways';
import { TugView } from '../../../src/ui/minigames/tugView';
import { SIZES } from './layout.dump';
import { d, enc, fixture, fnv1a, type Fixture } from './_lib';

const AREA = 'action_view';
const SRC_BOAT = 'src/ui/minigames/boatView.ts';
const SRC_LADDERS = 'src/ui/minigames/laddersView.ts';
const SRC_TUG = 'src/ui/minigames/tugView.ts';

/** layout.dump.ts's views, then odd ones (a half rounded) and negative ones (a negative half rounded). */
const VIEWS: [number, number][] = [...SIZES, [431, 201], [217, 401], [201, 431], [-201, -431], [-431, -201]];
const ART = ['minigame-art/golden-horn-skiff.png', 'minigame-art/zara-masonry.png', 'minigame-art/breach.png', 'minigame-art/golden-horn.png'];
/** The masonry palettes: action.ts PLAIN_WALL, and two stages' (storyMaps.ts). */
const WALLS: string[][] = [['#8a7660', '#4b3630', '#c8ad88'], ['#e0b070', '#b48848', '#f4d098'], ['#f6d4d0', '#dcb0b4', '#fff0ec']];
const LABELS = { breach: { touch: 'MASH TO HOLD HIM BACK!', keys: 'SPACE! HOLD HIM BACK!' }, horn: { touch: 'ROW! (TAP)', keys: 'ROW! (SPACE)' } };

// --- Records ------------------------------------------------------------------------------------------------------------

type Shape = { type: string; x: number; y: number; width: number; height: number; points: number[]; closePath?: boolean };
type Instr = { action: string; data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Shape }[] } } } };

function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape: s }) => {
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      throw new Error(`action_view dump: a ${s.type} shape`);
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
const textOf = (t: PixelText): string => (t as unknown as TextInside).content.map((s) => s.text).join('');

/** The registry reversed (the first name of each texture), and the painted backdrops by url. */
let registryNames = new Map<Texture, string>();
const arts = new Map<Texture, string>();

async function loadNames(): Promise<void> {
  for (const url of ART) {
    const t = await tryLoadTexture(url);
    if (!t) throw new Error(`action_view dump: ${url} did not load`);
    arts.set(t, url);
  }
  registryNames = new Map();
  for (const [name, t] of (textures as unknown as { map: Map<string, Texture> }).map) if (!registryNames.has(t)) registryNames.set(t, name);
}

type Reduced = { reduced?: Texture[] };

function texName(t: Texture, view: Container): string {
  if (t === Texture.EMPTY) return 'EMPTY';
  if (t === Texture.WHITE) return 'WHITE';
  const reg = registryNames.get(t);
  if (reg) return reg;
  const art = arts.get(t);
  if (art) return `art:${art}`;
  const reduced = (view as unknown as Reduced).reduced ?? [];
  if (reduced[0] === t) return 'reduced:layer';
  if (reduced[1] === t) return 'reduced:piece';
  for (const [a, url] of arts) if (t.source === a.source) return `frame:${url}:${t.frame.x},${t.frame.y},${t.frame.width},${t.frame.height}`;
  throw new Error('action_view dump: a texture with no name');
}

function flat(c: Container, view: Container, out: unknown[] = []): unknown[] {
  if (c instanceof PixelText) {
    const st = c.style;
    out.push(['t', textOf(c), st.color, d(st.scale), d(st.maxWidth), d(st.lineGap), st.align, st.shadow, d(c.x), d(c.y), d(c.pivot.x), d(c.pivot.y), d(c.textWidth), d(c.textHeight), d(c.alpha), c.visible]);
    return out;
  }
  if (c instanceof Graphics) {
    out.push(['g', d(c.x), d(c.y), d(c.alpha), c.visible, gfxOf(c)]);
    return out;
  }
  if (c instanceof TilingSprite) {
    out.push(['m', texName(c.texture, view), d(c.x), d(c.y), d(c.width), d(c.height), d(c.tilePosition.x), d(c.tilePosition.y), d(c.alpha), c.visible]);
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
    if (performance.now() - t0 > 20_000) throw new Error(`action_view dump: ${what} did not land in 20 s`);
    await new Promise((r) => setTimeout(r, 5));
  }
}

/** The 2D context refused to readPixels (willReadFrequently) while `fn` runs: the layer cannot be read back. */
async function noRead<T>(fn: () => Promise<T>): Promise<T> {
  const proto = HTMLCanvasElement.prototype as unknown as { getContext: (...a: unknown[]) => unknown };
  const saved = proto.getContext;
  proto.getContext = function (this: HTMLCanvasElement, ...a: unknown[]) {
    const o = a[1] as { willReadFrequently?: boolean } | undefined;
    if (a[0] === '2d' && o?.willReadFrequently) return null;
    return saved.apply(this, a);
  };
  try {
    return await fn();
  } finally {
    proto.getContext = saved;
  }
}

/** A run: the view made, its tree, the ops applied, its tree's changes after each. */
async function play(view: Container, landed: () => boolean, late: boolean, ops: unknown[][], paint: (op: unknown[]) => void): Promise<{ start: unknown; out: unknown[] }> {
  if (!late) await until(landed, 'the art');
  const startTree = flat(view, view) as unknown[][];
  let last = startTree;
  const out: unknown[] = [];
  for (const op of ops) {
    if (op[0] === 'load') await until(landed, 'the art');
    else paint(op);
    const tree = flat(view, view) as unknown[][];
    out.push(changes(tree, last));
    last = tree;
  }
  return { start: startTree, out };
}

const encOps = (ops: unknown[][]): unknown => enc(ops);

// --- The boat -------------------------------------------------------------------------------------------------------------

type BoatInside = Container & { skiff: Sprite };

const STROKES = [0, 0.03, 0.08, 0.12, 0.17, 0.2, 0.26, 0.34, 0.5, Infinity];

/** A crossing: strokes, splashes, a swamp bailed out, alongside (and past it: the clamps). */
function boatScript(w: number, h: number, touch: boolean, n: number, t0: number): unknown[][] {
  const ops: unknown[][] = [];
  for (let k = 0; k < n; k++) {
    const time = t0 + k * 0.0917;
    let progress: number;
    let water: number;
    let bailing = false;
    if (k < 16) {
      progress = k * 0.05;
      water = (k % 6) * 0.2 - 0.1;
    } else if (k < 28) {
      bailing = true;
      progress = 0.4 - (k - 16) * 0.02;
      water = 1 - (k - 16) * 0.08;
    } else {
      progress = 0.6 + (k - 28) * 0.03;
      water = k % 4 === 0 ? 0.5 : 0.1 * (k % 4);
    }
    ops.push(['paint', w, h, progress, water, bailing, k % 3 !== 1, STROKES[k % STROKES.length]!, time, touch]);
  }
  // The edges: exactly 0.75 (still rowing), just past it, a full boat, below 0 and past 1.
  ops.push(['paint', w, h, 0.75, 1, false, true, 0.1, 5.5, touch], ['paint', w, h, 0.7500000000000001, 0, false, false, 0.34, 5.6, touch]);
  ops.push(['paint', w, h, -0.25, 1.5, true, false, 0.2, 5.7, touch], ['paint', w, h, 1.5, -0.5, false, true, Infinity, 5.8, touch]);
  return ops;
}

function boatViews(views: [number, number][], touch: boolean): unknown[][] {
  return views.map(([w, h], k) => ['paint', w, h, 0.4, 0.3, k % 5 === 4, k % 2 === 0, 0.1, 1.3 + k * 0.21, touch]);
}

async function boatRun(name: string, skin: CharacterKey, mate: CharacterKey | null, late: boolean, ops: unknown[][]): Promise<Fixture> {
  await ensureCharacters(mate ? [skin, mate] : [skin]);
  await loadNames();
  const view = new BoatView(skin, mate) as unknown as BoatInside;
  const r = await play(view, () => view.skiff.visible, late, ops, (op) => {
    const [, w, h, progress, water, bailing, ready, sinceStroke, time, touch] = op as [string, number, number, number, number, boolean, boolean, number, number, boolean];
    (view as unknown as BoatView).draw({ w, h, progress, water, bailing, ready, sinceStroke, time, touch });
  });
  view.destroy({ children: true });
  return fixture(AREA, `boat/${name}`, SRC_BOAT, { board: 'boat', args: [skin, mate], late, ops: encOps(ops), start: r.start, out: r.out });
}

async function boats(): Promise<Fixture[]> {
  const few: [number, number][] = [[216, 400], [430, 200], [164, 258], [341, 211], [-201, -431]];
  return [
    await boatRun('mate', 'zampanoKnight', 'watsonKnight', false, [
      ...boatViews(VIEWS, true),
      ...boatScript(216, 400, true, 36, 0.25),
      ...boatScript(430, 200, false, 36, 0.31),
      ...boatViews([[200, 430], [523, 235]], false),
      // (A review's mutation check: the sea's ripples ending exactly at the screen's right edge on 215, the hull's
      // rail posts ending exactly there on 308.)
      ...boatViews([[215, 400], [308, 200]], true),
    ]),
    await boatRun('alone', 'zampanoKnight', null, true, [
      ['paint', 216, 400, 0.3, 0.2, false, true, 0.1, 0.5, true],
      ['paint', 430, 200, 0.35, 0.6, true, false, 0.17, 0.7, false],
      ['load'],
      ...boatViews(few, false),
      ...boatScript(270, 480, false, 30, 0.4),
    ]),
    await boatRun('as', 'bagnaskizEmperor', 'prince', false, [
      ...boatViews(few, true),
      ...boatScript(523, 235, true, 30, 0.15),
    ]),
  ];
}

// --- The ladders ----------------------------------------------------------------------------------------------------------

type LaddersInside = Container & { masonry: TilingSprite };

/** A climb: rungs climbed, a ladder changed, stones warning on the parapet, falling under the band and in view, a hit and its slide. */
function laddersScript(w: number, h: number, hud: number | null, wall: number, rungs: number, touch: boolean, n: number, from: number): unknown[][] {
  const ops: unknown[][] = [];
  let height = from;
  for (let k = 0; k < n; k++) {
    const time = 0.02 + k * 0.05;
    let hitT = 0;
    // Two rungs climbed, a hit and its slide (hitT blinking him), a rung climbed again.
    if (k === 6 || k === 12 || k === 28) height += 1;
    if (k >= 18 && k < 24) {
      hitT = 0.4 - (k - 18) * 0.07;
      if (k < 22) height -= 0.5;
    }
    const lane = k < 9 ? 1 : k < 15 ? 0 : k < 26 ? 2 : 1;
    const stones: number[][] = [];
    // One warning on the parapet (every other frame), one coming down its ladder, one just under the band.
    if (k % 2 === 0) stones.push([(k >> 1) % 3, height + 9, 0.3]);
    stones.push([k % 3, height + 9 - (k % 8) * 0.9, 0]);
    if (k % 5 === 1) stones.push([2 - (k % 3), height + 8.6, 0]);
    const rung = Math.max(0, Math.floor(height));
    ops.push(['paint', w, h, hud, wall, rung, rungs, height, lane, hitT, stones, touch, time]);
  }
  return ops;
}

function laddersViews(views: [number, number][], hud: number, wall: number, touch: boolean, height: number): unknown[][] {
  return views.map(([w, h], k) => [
    'paint', w, h, isLandscape(w, h) ? null : hud + (k % 3) * 8.5, wall, Math.floor(height), 99, height, k % 3, k % 4 === 3 ? 0.25 : 0,
    [[0, height + 9, 0.2], [1, height + 8.7, 0], [2, height + 4, 0]], touch, 0.15 + k * 0.1,
  ]);
}

async function laddersRun(name: string, skin: CharacterKey, late: boolean, ops: unknown[][]): Promise<Fixture> {
  await ensureCharacters([skin]);
  await loadNames();
  const view = new LaddersView(skin) as unknown as LaddersInside;
  const r = await play(view, () => view.masonry.visible, late, ops, (op) => {
    const [, w, h, hud, wall, rung, rungs, height, lane, hitT, stones, touch, time] = op as [
      string, number, number, number | null, number, number, number, number, number, number, number[][], boolean, number,
    ];
    const layout = hud === null ? laddersSideways(w, h) : laddersUpright(w, h, hud);
    const list: Stone[] = stones.map(([l, rr, warn]) => ({ lane: l!, r: rr!, warn: warn! }));
    (view as unknown as LaddersView).draw({ w, h, layout, wall: WALLS[wall]!, rung, rungs, height, lane, hitT, stones: list, touch, time });
  });
  view.destroy({ children: true });
  return fixture(AREA, `ladders/${name}`, SRC_LADDERS, { board: 'ladders', args: [skin], walls: WALLS, late, ops: encOps(ops), start: r.start, out: r.out });
}

/** The height (rungs) at which `y` (the drawn, rounded screen y of height `r` while he is at `height`) is exactly `want`. */
function rungFor(w: number, h: number, hud: number | null, height: number, want: number): number {
  const L = hud === null ? laddersSideways(w, h) : laddersUpright(w, h, hud);
  const r = height + (L.base - want) / L.step;
  if (Math.round(laddersRungY(L, height, r)) !== want) throw new Error(`action_view dump: no rung at y ${want}`);
  return r;
}

/**
 * The edges a mutation check found the runs missing: a stone whose foot (fy + 6) is exactly at the band's foot (it
 * blinks and is drawn) and one a pixel lower (drawn only), with the warnings blinking; the ground's top (rung 0's y + 6)
 * exactly at the screen's foot (no ground), then a pixel over it (one row).
 */
function laddersEdges(w: number, h: number, hud: number | null, wall: number, height: number): unknown[][] {
  const L = hud === null ? laddersSideways(w, h) : laddersUpright(w, h, hud);
  const stones = [[0, rungFor(w, h, hud, height, L.cover - 6), 0], [2, rungFor(w, h, hud, height, L.cover - 5), 0]];
  // The heights at which rung 0 is drawn at h - 6 and h - 7.
  const ground = [h - 6, h - 7].map((y) => -rungFor(w, h, hud, 0, y));
  for (const [k, g] of ground.entries()) if (Math.round(laddersRungY(L, g, 0)) + 6 !== h - k) throw new Error('action_view dump: no ground edge');
  return [
    ['paint', w, h, hud, wall, Math.floor(height), 99, height, 1, 0, stones, true, 0.15],
    ['paint', w, h, hud, wall, Math.floor(height), 99, height, 1, 0, [stones[1]!], true, 0.15],
    ...ground.map((g) => ['paint', w, h, hud, wall, Math.floor(g), 99, g, 1, 0, [], true, 0.25]),
  ];
}

/** The height (rungs) at which rung `r` is drawn exactly at `want` (its rounded screen y). */
function heightFor(w: number, h: number, hud: number | null, r: number, want: number): number {
  const L = hud === null ? laddersSideways(w, h) : laddersUpright(w, h, hud);
  const height = r - (L.base - want) / L.step;
  if (Math.round(laddersRungY(L, height, r)) !== want) throw new Error(`action_view dump: no height for rung ${r} at y ${want}`);
  return height;
}

/**
 * The edges a review's mutation check found missing: a rung drawn exactly at h + 5 (the last one drawn); the ladders'
 * rails exactly as long as nothing (he is past the top: the ladders' top 6 px under the screen's foot); the parapet's
 * merlons on a width that is a multiple of their 24 px; and, beyond what the game hands the view (he never climbs under
 * rung 0, its clock never runs back), a height under 0 (his walk cycle wrapped) and a time under 0 (the warnings blink
 * by JS's `%`, negative for a negative count).
 */
function laddersBounds(w: number, h: number, hud: number | null, wall: number, rungs: number): unknown[][] {
  const L = hud === null ? laddersSideways(w, h) : laddersUpright(w, h, hud);
  const low = heightFor(w, h, hud, 2, h + 5);
  const past = heightFor(w, h, hud, rungs, h + 6);
  const top = Math.round(laddersRungY(L, past, rungs));
  const foot = Math.round(laddersRungY(L, past, 0)) + 6;
  if (Math.max(top - 6, 0) !== Math.min(h, foot)) throw new Error('action_view dump: the rails are not empty');
  const parapet = Math.round(laddersRungY(L, rungs - 6, rungs));
  if (w % 24 !== 0 || parapet <= -10) throw new Error('action_view dump: no merlon at the right edge');
  return [
    ['paint', w, h, hud, wall, Math.floor(low), rungs, low, 1, 0, [], true, 0.15],
    ['paint', w, h, hud, wall, rungs, rungs, past, 2, 0, [], true, 0.2],
    ['paint', w, h, hud, wall, rungs - 6, rungs, rungs - 6, 0, 0, [[2, rungs - 2, 0]], false, 0.3],
    ['paint', w, h, hud, wall, 0, rungs, -1.25, 1, 0, [[1, 3, 0.3], [0, 6, 0]], true, -0.25],
    ['paint', w, h, hud, wall, 0, rungs, -2.75, 0, 0.3, [[2, 1, 0.3]], false, -0.15],
  ];
}

/** The drawn wall (no masonry) scrolled so that a row of its stones starts exactly at the screen's foot (h). */
function drawnRowsEdge(w: number, h: number, hud: number | null, wall: number): unknown[][] {
  const L = hud === null ? laddersSideways(w, h) : laddersUpright(w, h, hud);
  const height = (h % 10) / L.step;
  const scroll = Math.round(Math.round(laddersRungY(L, height, 0)) - L.base);
  if (scroll % 10 !== h % 10) throw new Error('action_view dump: no row at the foot');
  return [['paint', w, h, hud, wall, 0, 99, height, 2, 0, [], false, 0.45]];
}

async function ladders(): Promise<Fixture[]> {
  return [
    await laddersRun('climb', 'zampanoKnight', false, [
      ...laddersViews(VIEWS, 74, 0, true, 0),
      ...laddersScript(216, 400, 74, 0, 99, true, 32, 0),
      ...laddersScript(430, 200, null, 0, 99, false, 32, 40.5),
      ...laddersViews([[200, 430], [192, 420]], 90, 0, false, 12.25),
      ...laddersEdges(216, 400, 74, 0, 7.25),
      ...laddersEdges(430, 200, null, 0, 3),
    ]),
    // A short wall: the parapet comes into view and he reaches the top.
    await laddersRun('top', 'sbrimbrulonKnight', false, [
      ...laddersScript(270, 480, 82, 1, 16, false, 30, 8),
      ...laddersScript(523, 235, null, 1, 16, true, 30, 12),
      ['paint', 523, 235, null, 1, 16, 16, 16, 1, 0, [], true, 9.9],
      ['paint', 270, 480, 82, 1, 20, 16, 17.5, 2, 0, [], false, 10.05],
      // The parapet's edge: its top exactly 10 px over the screen (not drawn), then 9 (drawn).
      ['paint', 270, 480, 82, 1, 2, 16, 54 / 22, 1, 0, [], false, 10.1],
      ['paint', 270, 480, 82, 1, 2, 16, 55 / 22, 1, 0, [], false, 10.2],
      // (216: a merlon starts exactly at the screen's right edge.)
      ...laddersBounds(216, 400, 74, 1, 16),
    ]),
    // The wall drawn while the masonry has not loaded, then loaded.
    await laddersRun('late', 'bagnaskizEmperor', true, [
      ...laddersViews([[164, 258], [320, 198]], 74, 2, true, 0),
      ['paint', 164, 258, 74, 2, 0, 99, 2.4, 0, 0, [[1, 11.4, 0], [2, 5, 0]], true, 0.33],
      // (A row of the drawn wall starting exactly at the screen's foot: scrolled 8 px on a view 258 high.)
      ...drawnRowsEdge(164, 258, 74, 2),
      ['load'],
      ...laddersViews([[164, 258], [320, 198], [216, 400]], 74, 2, false, 3),
      ...laddersScript(320, 198, null, 2, 99, false, 12, 1),
    ]),
  ];
}

// --- The tug ----------------------------------------------------------------------------------------------------------------

type TugInside = Container & { scenery: Sprite; skiff: Sprite; reduced: Texture[] };

/** Pulls against a growing pull: the friend gaining, held back, gone (past 1), the oar's stroke after each pull. */
function tugScript(w: number, h: number, touch: boolean, n: number, t0: number): unknown[][] {
  const ops: unknown[][] = [];
  let lastPull = t0 - 1;
  for (let k = 0; k < n; k++) {
    const t = t0 + k * 0.083;
    if (k % 4 === 0) lastPull = t;
    const pos = k < 6 ? -0.05 + k * 0.04 : 0.2 + (k - 6) * 0.035;
    ops.push(['paint', w, h, pos, t, t - lastPull, touch]);
  }
  ops.push(['paint', w, h, 1, t0 + n * 0.083, Infinity, touch], ['paint', w, h, 1.1, t0 + n * 0.083 + 0.1, 0.17, !touch]);
  return ops;
}

function tugViews(views: [number, number][], touch: boolean): unknown[][] {
  return views.map(([w, h], k) => ['paint', w, h, 0.3 + (k % 4) * 0.1, 1 + k * 0.37, (k % 5) * 0.09, k % 3 === 2 ? !touch : touch]);
}

async function tugRun(name: string, skin: CharacterKey, friend: 'confusioneKnight' | 'prince', late: boolean, noread: boolean, ops: unknown[][]): Promise<Fixture> {
  await ensureCharacters([skin, friend]);
  await loadNames();
  const labels = friend === 'prince' ? LABELS.horn : LABELS.breach;
  const make = async (): Promise<TugInside> => new TugView(skin, labels, friend) as unknown as TugInside;
  const landed = (v: TugInside) => (): boolean => v.scenery.visible && (friend !== 'prince' || v.skiff.visible);
  let view: TugInside;
  let r: { start: unknown; out: unknown[] };
  const paint = (op: unknown[]) => {
    const [, w, h, pos, time, sincePull, touch] = op as [string, number, number, number, number, number, boolean];
    (view as unknown as TugView).draw(w, h, pos, time, sincePull, touch);
  };
  if (noread) {
    view = await noRead(async () => {
      const v = await make();
      await until(landed(v), 'the art');
      return v;
    });
    r = await play(view, landed(view), false, ops, paint);
  } else {
    view = await make();
    r = await play(view, landed(view), late, ops, paint);
  }
  const px = (t: Texture | undefined): unknown => {
    if (!t) return null;
    const c = t.source.resource as HTMLCanvasElement;
    const data = c.getContext('2d')!.getImageData(0, 0, c.width, c.height).data;
    return [c.width, c.height, fnv1a(data)];
  };
  const pixels = { layer: px(view.reduced[0]), piece: px(view.reduced[1]) };
  view.destroy({ children: true });
  return fixture(AREA, `tug/${name}`, SRC_TUG, { board: 'tug', args: [skin, labels, friend], late, noread, ops: encOps(ops), start: r.start, out: r.out, pixels });
}

async function tugs(): Promise<Fixture[]> {
  const few: [number, number][] = [[216, 400], [430, 200], [642, 270], [-201, -431]];
  return [
    await tugRun('breach', 'zampanoKnight', 'confusioneKnight', false, false, [
      // (251 and 322: the run's next piece would start exactly a step left of the screen: not laid.)
      ...tugViews([...VIEWS, [251, 500], [322, 198]], true),
      ...tugScript(216, 400, true, 30, 0.2),
      ...tugScript(430, 200, false, 30, 3.1),
    ]),
    await tugRun('horn', 'zampanoKnight', 'prince', false, false, [
      // (241 and 424: as 251 and 322 at the breach; 227 and 428: a cloud starts exactly at the screen's right edge.)
      ...tugViews([...VIEWS, [241, 500], [424, 200], [227, 400], [428, 200]], false),
      ...tugScript(216, 400, true, 30, 0.45),
      ...tugScript(523, 235, false, 30, 2.2),
    ]),
    await tugRun('breach_late', 'sbrimbrulonKnight', 'confusioneKnight', true, false, [
      ...tugViews([[216, 400], [430, 200]], true), ['load'], ...tugViews([[430, 200], [216, 400]], true), ...tugScript(216, 400, false, 8, 1),
    ]),
    await tugRun('horn_late', 'bagnaskizEmperor', 'prince', true, false, [
      ...tugViews([[216, 400], [430, 200]], false), ['load'], ...tugViews([[430, 200], [216, 400]], false), ...tugScript(430, 200, true, 8, 1),
    ]),
    await tugRun('breach_noread', 'zampanoKnight', 'confusioneKnight', false, true, [...tugViews(few, true), ...tugScript(642, 270, true, 6, 0.5)]),
    await tugRun('horn_noread', 'zampanoKnight', 'prince', false, true, [...tugViews(few, false), ...tugScript(216, 400, false, 6, 0.5)]),
  ];
}

export async function dump(): Promise<Fixture[]> {
  return [...(await boats()), ...(await ladders()), ...(await tugs())];
}

