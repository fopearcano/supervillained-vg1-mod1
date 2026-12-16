/**
 * The story HUD's fixtures (godot/src/ui/hud/notice_stack.gd, godot/src/ui/story/story_hud.gd,
 * godot/src/ui/effects/screen_overlay.gd, visor_overlay.gd; godot/tests/unit/test_story_hud.gd), computed in the
 * harness's Chromium with src/ui/hud/noticeStack.ts, src/ui/story/storyHud.ts, src/ui/effects/screenOverlay.ts and
 * visorOverlay.ts on the booted game (its textures, its pixel font: real PIXI, no mocks). Numbers as `d` writes them.
 * - `consts`: UPRIGHT_NOTICE_TOP, NOTICE_LANDSCAPE (noticeStack's re-export) and the HUD's METERS_BOTTOM.
 * - `cover`: [w, h, cover, max, visorCover(cover, max, w, h)] over views upright, sideways, square, degenerate and
 *   negative, covers and maxima (+ - * /, min, max: exact).
 * - `visor`: a scripted VisorOverlay run: { ops, states, gfx }: ops ["new"], ["update", w, h, playerY, visor, style];
 *   states[k]: [slit top, slit bottom, the bands' Graphics (an index into `gfx`)].
 * - `overlay`: a scripted ScreenOverlay run in a tree like the story scene's (root > stage > world > layer > player;
 *   root > ui > overlay): { ops, states, gfx }: ops ["new"], ["place", node, x, y] (node: root, stage, world, layer,
 *   player, ui), ["visor", v], ["style", s], ["fog", f], ["flash", color, alpha], ["update", dt], ["draw", w, h,
 *   withPlayer]; states[k]: [slit top, slit bottom, the visor's Graphics, the fog and flash Graphics (indexes into
 *   `gfx`), overlayShown, flashAlpha].
 * - `fog`: the fog drawn over views, player places and fog values (a ScreenOverlay in a tree, the player at (x, y) on
 *   the screen): [w, h, x, y, fog, the fog and flash Graphics' geometry as PIXI's renderer builds it (`geometryOf`),
 *   sampled]: `sampled` (null unless the fog's hole is kept) is [samples, differing]: at the centres of every other
 *   pixel of the view, how many samples the fog's triangles cover otherwise than the view minus the hole's polygon
 *   (covered twice counts as differing): 0 where earcut fills exactly the view round the hole.
 * - `cuts`: Graphics built with PIXI's `cut()` (ops ["rect", x, y, w, h], ["circle", x, y, r], ["poly", points],
 *   ["fill", color, alpha], ["stroke", width, color, alpha], ["cut"]): { ops, gfx (as below, with holes), geometry
 *   (`geometryOf`) }.
 * - `notices`: scripted NoticeStack runs: { ops, states, gfx }: ops ["new", bottom, textBandBottom] (a new layer, HUD
 *   and stack), ["hud", bottom, textBandBottom], ["layout", w, h], ["board", on], ["push", text, color, w, delay],
 *   ["update", dt]; states[k]: { items: per notice [words, color, life, held, band, plated, lowerEdge, its index in the
 *   layer, text [content, visible, x, y, alpha, maxWidth, textWidth, textHeight], plate [visible, x, y, alpha,
 *   Graphics]], clearBelow, uprightBottom, children (the layer's) }.
 * - `hud`: scripted StoryHud runs: { ops, states, gfx }: ops ["new"] (a new Input and StoryHud), ["layout", w, h],
 *   ["title", id, title], ["objective", text], ["menu", on], ["mode", [label, value, color] | null], ["update", dt,
 *   [sentiment, supervillained, grace]]; states[k]: { title, objective (each [content, visible, x, y, textWidth,
 *   textHeight, maxWidth]), menuLabel [x, y, visible], modeLabel [content, visible, x, y, textWidth], icons [[x, y]],
 *   menuVisible, bottom, textBandBottom, gfx { plates, meters, menu, mode }, button [id, action, x, y, r, enabled,
 *   pressed] or null }.
 * Graphics contents as scripts/godot/dump/hud.dump.ts writes them, plus each instruction's hole (PIXI's `data.hole`, its
 * shapes; null without one): [action, color, alpha, width | null, shapes, hole | null].
 * A Graphics' geometry (`geometryOf`: buildContextBatches, what PIXI's renderer triangulates), per instruction that
 * paints: null for a stroke; for a fill [the area its triangles cover, null without a hole, else per hole of its last
 * shape whether earcut kept it (a triangle uses one of the hole's points: earcut leaves out a hole it finds no bridge
 * to)].
 */
import { buildContextBatches, Container, Graphics, shapeBuilders } from 'pixi.js';
import { STORY } from '../../../src/config';
import { Input } from '../../../src/core/input';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import { ScreenOverlay } from '../../../src/ui/effects/screenOverlay';
import { visorCover, VisorOverlay } from '../../../src/ui/effects/visorOverlay';
import { NOTICE_LANDSCAPE, NoticeStack, UPRIGHT_NOTICE_TOP, type Notice } from '../../../src/ui/hud/noticeStack';
import { StoryHud } from '../../../src/ui/story/storyHud';
import { SIDEWAYS_HUD } from '../../../src/ui/story/storyHudLayout';
import { d, enc, fixture, type Fixture } from './_lib';

const AREA = 'story_hud';
const DT = 1 / 60;

type Op = [string, ...unknown[]];

function consts(): Fixture {
  return fixture(AREA, 'consts', 'src/ui/hud/noticeStack.ts, src/ui/story/storyHud.ts', {
    UPRIGHT_NOTICE_TOP: d(UPRIGHT_NOTICE_TOP),
    NOTICE_LANDSCAPE: enc({ ...NOTICE_LANDSCAPE }),
    METERS_BOTTOM: d(SIDEWAYS_HUD.METERS_BOTTOM),
  });
}

// --- visorCover -------------------------------------------------------------------------------------------------------

function cover(): Fixture {
  const views: [number, number][] = [];
  for (let w = 192; w <= 270; w += 13) for (let h = 310; h <= 600; h += 41) views.push([w, h]);
  for (let w = 320; w <= 642; w += 23) for (let h = 198; h <= 270; h += 9) views.push([w, h]);
  views.push([430, 200], [457, 206], [480, 216], [523, 235], [341, 211], [216, 400], [300, 300], [301, 300], [0, 0], [5, 0], [-3, 5], [5, -3], [430.5, 200.25]);
  const covers = [STORY.VISOR_SLIT.COVER, 0, 0.5, 1.2, -0.3, 1 / STORY.VISOR.MAX, 2.5];
  const maxes = [STORY.VISOR.MAX, 0, 1, 2, -1];
  const out: unknown[] = [];
  for (const [w, h] of views) for (const c of covers) for (const m of maxes) out.push([d(w), d(h), d(c), d(m), d(visorCover(c, m, w, h))]);
  return fixture(AREA, 'cover', 'src/ui/effects/visorOverlay.ts', out);
}

// --- Graphics contents (hud.dump.ts's, with holes) ------------------------------------------------------------------

type Prim = { shape: Record<string, unknown> };
type Instr = {
  action: string;
  data: {
    style: { color: number; alpha: number; width: number };
    path: { shapePath: { shapePrimitives: Prim[] } };
    hole?: { shapePath: { shapePrimitives: Prim[] } };
  };
};

function shapesOf(prims: Prim[]): unknown[] {
  return prims.map(({ shape }) => {
    const s = shape as { type: string; x: number; y: number; width: number; height: number; radius: number; points: number[]; closePath?: boolean };
    if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
    if (s.type === 'circle') return ['circle', d(s.x), d(s.y), d(s.radius)];
    if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
    throw new Error(`story_hud dump: a ${s.type} shape`);
  });
}

function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = shapesOf(ins.data.path.shapePath.shapePrimitives);
    if (!shapes.length) continue;
    const hole = ins.data.hole ? shapesOf(ins.data.hole.shapePath.shapePrimitives) : null;
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), ins.action === 'stroke' ? d(ins.data.style.width) : null, shapes, hole]);
  }
  return out;
}

type Batch = { indexOffset: number; indexSize: number; attributeOffset: number };

/** How many points PIXI's builder gives a shape (0: refused, nothing drawn). */
function builtCount(shape: unknown): number {
  const points: number[] = [];
  const builder = (shapeBuilders as Record<string, { build(s: unknown, p: number[]): boolean }>)[(shape as { type: string }).type]!;
  return builder.build(shape, points) ? points.length / 2 : 0;
}

/**
 * The geometry PIXI's renderer builds from a Graphics (buildContextBatches: one batch per shape built, a stroke's hole
 * stroked first), per instruction that paints (as gfxOf lists them): null for a stroke; for a fill [the area its
 * triangles cover, and for its last shape's holes (null without) whether a triangle uses one of each hole's points].
 */
function geometryOf(g: Graphics): unknown[] {
  const geometryData = { vertices: [] as number[], uvs: [] as number[], indices: [] as number[] };
  const gpu = { geometryData, batches: [] as Batch[] };
  buildContextBatches(g.context, gpu as never);
  const { vertices: v, indices } = geometryData;
  const area = (b: Batch): number => {
    let sum = 0;
    for (let i = b.indexOffset; i < b.indexOffset + b.indexSize; i += 3) {
      const a = indices[i]! * 2;
      const c = indices[i + 1]! * 2;
      const e = indices[i + 2]! * 2;
      sum += Math.abs((v[c]! - v[a]!) * (v[e + 1]! - v[a + 1]!) - (v[e]! - v[a]!) * (v[c + 1]! - v[a + 1]!)) / 2;
    }
    return sum;
  };
  let next = 0;
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const prims = ins.data.path.shapePath.shapePrimitives;
    const holePrims = ins.data.hole ? ins.data.hole.shapePath.shapePrimitives : null;
    if (ins.action === 'stroke') {
      if (holePrims) for (const h of holePrims) if (builtCount(h.shape)) next++;
      for (const p of prims) if (builtCount(p.shape)) next++;
      if (prims.length) out.push(null);
      continue;
    }
    if (!prims.length) continue;
    let total = 0;
    let kept: boolean[] | null = null;
    prims.forEach((p, j) => {
      const n = builtCount(p.shape);
      if (!n) return;
      const b = gpu.batches[next++]!;
      total += area(b);
      if (!holePrims || j !== prims.length - 1) return;
      kept = [];
      let start = b.attributeOffset + n;
      for (const h of holePrims) {
        const m = builtCount(h.shape);
        let used = false;
        for (let i = b.indexOffset; i < b.indexOffset + b.indexSize; i++) if (indices[i]! >= start && indices[i]! < start + m) used = true;
        kept.push(used);
        start += m;
      }
    });
    out.push([d(total), kept]);
  }
  return out;
}

/** A table of distinct Graphics contents: `index(g)` its place in `gfx`. */
function gfxTable(): { gfx: unknown[]; index: (g: Graphics) => number } {
  const keys: string[] = [];
  const gfx: unknown[] = [];
  return {
    gfx,
    index(g: Graphics): number {
      const v = gfxOf(g);
      const key = JSON.stringify(v);
      let k = keys.indexOf(key);
      if (k < 0) {
        k = keys.length;
        keys.push(key);
        gfx.push(v);
      }
      return k;
    },
  };
}

const contentOf = (t: PixelText): string => (t as unknown as { content: { text: string }[] }).content.map((s) => s.text).join('');

// --- VisorOverlay ------------------------------------------------------------------------------------------------------

function visor(): Fixture {
  const MAX = STORY.VISOR.MAX;
  const ops: Op[] = [['new']];
  const up = (w: number, h: number, y: number, v: number, s: string) => ops.push(['update', w, h, y, v, s]);
  // Up: nothing drawn; then down a step at a time, the bucket then the helm; the same frame twice (no redraw).
  up(216, 400, 230, 0, 'bucket');
  for (let v = 0; v <= MAX + 0.1; v += 0.07) up(216, 400, 230, v, 'bucket');
  up(216, 400, 230, MAX, 'bucket');
  up(216, 400, 230, MAX, 'helmet');
  for (let v = MAX; v >= -0.05; v -= 0.09) up(216, 400, 230.5, v, 'helmet');
  // Back down on other views, the player high, low, off the view; a tiny visor; sideways.
  for (const [w, h, y] of [
    [192, 400, 30],
    [192, 400, 390],
    [192, 400, -40],
    [192, 400, 460],
    [270, 480, 264.25],
    [430, 200, 110],
    [341, 211, 116],
    [523, 235, 129.5],
    [480, 216, 0],
    [216, 12, 6],
    [216, 30, 20],
    [216, 9, 40],
  ] as const) {
    for (const v of [0.2, 0.5, MAX, 1.3]) {
      up(w, h, y, v, 'helmet');
      up(w, h, y, v, 'bucket');
    }
  }
  up(216, 400, 230, 0.005, 'bucket');
  up(216, 400, 230, 0.4, 'bucket');
  up(216, 400, 230, 0.011, 'bucket');
  up(216, 400, 230, 0, 'helmet');
  up(216, 400, 230, 0, 'helmet');
  // Boundaries: a visor under 0.01 taken as 0 on a tall view (else bands of a few px); his feet near the bottom, so
  // the bottom band is 9 px high (its rivets' row just fits) and 2 px (its bevel's second row just does not).
  up(216, 600, 590, 0.009, 'helmet');
  up(216, 600, 590, 0.009, 'bucket');
  for (let y = 360; y <= 400; y++) up(216, 400, y, 0.4, 'helmet');
  for (let y = 0; y <= 60; y += 3) up(216, 400, y, 0.6, 'helmet');
  ops.push(['new']);
  up(430, 200, 110, MAX, 'helmet');
  up(431, 200, 110, MAX, 'helmet');
  up(431, 201, 110, MAX, 'helmet');
  const table = gfxTable();
  const states: unknown[] = [];
  let o: VisorOverlay | null = null;
  const made: VisorOverlay[] = [];
  for (const op of ops) {
    const a = op.slice(1) as never[];
    if (op[0] === 'new') {
      o = new VisorOverlay();
      made.push(o);
    } else o!.update(a[0], a[1], a[2], a[3], a[4]);
    const g = (o as unknown as { g: Graphics }).g;
    states.push([d(o!.slit.top), d(o!.slit.bottom), table.index(g)]);
  }
  for (const m of made) m.destroy({ children: true });
  return fixture(AREA, 'visor', 'src/ui/effects/visorOverlay.ts', { ops: enc(ops), states, gfx: table.gfx });
}

// --- ScreenOverlay -----------------------------------------------------------------------------------------------------

function overlay(): Fixture {
  const MAX = STORY.VISOR.MAX;
  const ops: Op[] = [['new'], ['place', 'world', -1500, -700], ['place', 'player', 1608, 930]];
  const draw = (w: number, h: number, p = true) => ops.push(['draw', w, h, p]);
  // Nothing shows; the visor without a player; then with him, coming down.
  draw(216, 400);
  ops.push(['visor', 0.5]);
  draw(216, 400, false);
  for (let k = 0; k < 8; k++) {
    ops.push(['visor', k * 0.12], ['update', DT]);
    draw(216, 400);
  }
  // He walks (the world and his place move together: he stays put on the screen, then he moves on it).
  ops.push(['place', 'world', -1512, -706], ['place', 'player', 1620, 936]);
  draw(216, 400);
  ops.push(['place', 'player', 1624, 941]);
  draw(216, 400);
  ops.push(['style', 'bucket']);
  draw(216, 400);
  ops.push(['place', 'ui', 0, 3], ['place', 'stage', 2, -5]);
  draw(216, 400);
  ops.push(['place', 'root', 7, 9]);
  draw(216, 400);
  // The flash: set, fading, then gone (cleared once).
  ops.push(['flash', 0xffffff, 0.8]);
  for (let k = 0; k < 24; k++) {
    ops.push(['update', DT]);
    draw(216, 400);
  }
  ops.push(['flash', 0xff3030, 0.35], ['update', 0.05]);
  draw(430, 200);
  ops.push(['update', 0.2]);
  draw(430, 200);
  draw(430, 200);
  // The fog: thin, thick, with the flash; without a player; gone.
  ops.push(['visor', 0]);
  for (const f of [0.005, 0.02, 0.3, 0.7, 1, 1.4]) {
    ops.push(['fog', f]);
    draw(216, 400);
    draw(430, 200);
  }
  ops.push(['flash', 0xffffff, 0.5]);
  draw(216, 400);
  draw(216, 400, false);
  ops.push(['update', 0.4]);
  draw(341, 211);
  ops.push(['fog', 0]);
  draw(341, 211);
  draw(341, 211);
  // The fog and the visor at once, the player off the screen.
  ops.push(['fog', 0.6], ['visor', MAX], ['style', 'helmet'], ['place', 'player', 1400, 600]);
  draw(216, 400);
  draw(523, 235);
  ops.push(['visor', 0.3], ['fog', 0.2]);
  draw(523, 235, false);
  draw(523, 235);
  const table = gfxTable();
  const states: unknown[] = [];
  let o: ScreenOverlay | null = null;
  let nodes: Record<string, Container> = {};
  const made: Container[] = [];
  for (const op of ops) {
    const a = op.slice(1) as never[];
    switch (op[0]) {
      case 'new': {
        o = new ScreenOverlay();
        nodes = { root: new Container(), stage: new Container(), world: new Container(), layer: new Container(), player: new Container(), ui: new Container() };
        nodes.root!.addChild(nodes.stage!, nodes.ui!);
        nodes.stage!.addChild(nodes.world!);
        nodes.world!.addChild(nodes.layer!);
        nodes.layer!.addChild(nodes.player!);
        nodes.ui!.addChild(o);
        made.push(nodes.root!);
        break;
      }
      case 'place':
        nodes[a[0] as string]!.position.set(a[1], a[2]);
        break;
      case 'visor':
        o!.visor = a[0];
        break;
      case 'style':
        o!.visorStyle = a[0];
        break;
      case 'fog':
        o!.fog = a[0];
        break;
      case 'flash':
        o!.flash(a[0], a[1]);
        break;
      case 'update':
        o!.update(a[0]);
        break;
      case 'draw':
        o!.draw(a[0], a[1], a[2] ? nodes.player! : null);
        break;
      default:
        throw new Error(`story_hud dump: overlay op ${op[0]}`);
    }
    const O = o as unknown as { visorOverlay: { g: Graphics }; overlayG: Graphics; overlayShown: boolean; flashAlpha: number };
    states.push([d(o!.slit.top), d(o!.slit.bottom), table.index(O.visorOverlay.g), table.index(O.overlayG), O.overlayShown, d(O.flashAlpha)]);
  }
  for (const m of made) m.destroy({ children: true });
  return fixture(AREA, 'overlay', 'src/ui/effects/screenOverlay.ts, src/ui/effects/visorOverlay.ts', { ops: enc(ops), states, gfx: table.gfx });
}

// --- The fog's hole as PIXI's renderer triangulates it ---------------------------------------------------------------

/** `fog`'s `sampled`: the fog's triangles (its Graphics' first batch) against the view minus its hole's polygon. */
function fogSampled(g: Graphics, w: number, h: number): [number, number] {
  const geometryData = { vertices: [] as number[], uvs: [] as number[], indices: [] as number[] };
  buildContextBatches(g.context, { geometryData, batches: [] } as never);
  const { vertices: v, indices } = geometryData;
  const ins = (g.context.instructions as unknown as Instr[])[0]!;
  const hp: number[] = [];
  const builder = (shapeBuilders as Record<string, { build(s: unknown, p: number[]): boolean }>).circle!;
  builder.build(ins.data.hole!.shapePath.shapePrimitives[0]!.shape, hp);
  const STEP = 2;
  const cols = Math.ceil(w / STEP);
  const rows = Math.ceil(h / STEP);
  const cover = new Uint8Array(cols * rows);
  // The fog's own vertices are the first batch's: the first 4 + the hole's (nothing else is drawn in these rows).
  for (let i = 0; i < indices.length; i += 3) {
    const ax = v[indices[i]! * 2]!, ay = v[indices[i]! * 2 + 1]!;
    const bx = v[indices[i + 1]! * 2]!, by = v[indices[i + 1]! * 2 + 1]!;
    const cx = v[indices[i + 2]! * 2]!, cy = v[indices[i + 2]! * 2 + 1]!;
    const c0 = Math.max(0, Math.floor((Math.min(ax, bx, cx) - 0.5) / STEP));
    const c1 = Math.min(cols - 1, Math.ceil((Math.max(ax, bx, cx) - 0.5) / STEP));
    const r0 = Math.max(0, Math.floor((Math.min(ay, by, cy) - 0.5) / STEP));
    const r1 = Math.min(rows - 1, Math.ceil((Math.max(ay, by, cy) - 0.5) / STEP));
    for (let r = r0; r <= r1; r++) {
      const py = r * STEP + 0.5;
      for (let c = c0; c <= c1; c++) {
        const px = c * STEP + 0.5;
        const d1 = (bx - ax) * (py - ay) - (by - ay) * (px - ax);
        const d2 = (cx - bx) * (py - by) - (cy - by) * (px - bx);
        const d3 = (ax - cx) * (py - cy) - (ay - cy) * (px - cx);
        if ((d1 >= 0 && d2 >= 0 && d3 >= 0) || (d1 <= 0 && d2 <= 0 && d3 <= 0)) cover[r * cols + c]!++;
      }
    }
  }
  let differing = 0;
  for (let r = 0; r < rows; r++) {
    const py = r * STEP + 0.5;
    for (let c = 0; c < cols; c++) {
      const px = c * STEP + 0.5;
      let inside = false;
      for (let i = 0, j = hp.length - 2; i < hp.length; j = i, i += 2) {
        if (hp[i + 1]! > py !== hp[j + 1]! > py && px < ((hp[j]! - hp[i]!) * (py - hp[i + 1]!)) / (hp[j + 1]! - hp[i + 1]!) + hp[i]!) inside = !inside;
      }
      if (cover[r * cols + c] !== (inside ? 0 : 1)) differing++;
    }
  }
  return [cols * rows, differing];
}

function fog(): Fixture {
  const rows: unknown[] = [];
  const views: [number, number][] = [[216, 400], [192, 400], [270, 480], [200, 430], [430, 200], [523, 235], [341, 211], [480, 216]];
  for (const [w, h] of views) {
    const places: [number, number][] = [
      [Math.round(w / 2), Math.round(h / 2) + 24],
      [Math.round(w / 2), Math.round(h * 0.55)],
      [30, Math.round(h / 2)],
      [w - 30, Math.round(h / 2)],
      [Math.round(w / 2), 8],
      [Math.round(w / 2), h - 4],
      [Math.round(w / 2), h + 40],
      [-60, Math.round(h / 2)],
      [Math.round(w / 2), -30],
    ];
    for (const [x, y] of places) {
      for (const f of [0.02, 0.3, 0.55, 0.6, 0.7, 0.8, 0.85, 0.9, 0.95, 1, 1.4]) {
        const root = new Container();
        const ui = new Container();
        const layer = new Container();
        const player = new Container();
        const o = new ScreenOverlay();
        root.addChild(layer, ui);
        layer.addChild(player);
        ui.addChild(o);
        player.position.set(x, y);
        o.fog = f;
        o.draw(w, h, player);
        const g = (o as unknown as { overlayG: Graphics }).overlayG;
        const geometry = geometryOf(g);
        const kept = (geometry[0] as [unknown, boolean[] | null] | undefined)?.[1]?.[0] === true;
        rows.push([d(w), d(h), d(x), d(y), d(f), geometry, kept ? fogSampled(g, w, h) : null]);
        root.destroy({ children: true });
      }
    }
  }
  return fixture(AREA, 'fog', 'src/ui/effects/screenOverlay.ts', rows);
}

function cuts(): Fixture {
  const seqs: Op[][] = [
    // A hole inside; one reaching left of the shape (left out); one touching its left edge (kept).
    [['rect', 0, 0, 100, 80], ['fill', 0x2a2228, 0.92], ['circle', 50, 40, 20], ['cut']],
    [['rect', 0, 0, 100, 80], ['fill', 0x2a2228, 0.92], ['circle', 10, 40, 20], ['cut']],
    [['rect', 0, 0, 100, 80], ['fill', 0x2a2228, 0.92], ['circle', 20, 40, 20], ['cut']],
    // Its leftmost point above or below the shape (left out); on its lower edge (kept).
    [['rect', 0, 0, 100, 80], ['fill', 0x2a2228, 0.92], ['circle', 50, -30, 20], ['cut']],
    [['rect', 0, 0, 100, 80], ['fill', 0x2a2228, 0.92], ['circle', 50, 95, 20], ['cut']],
    [['rect', 0, 0, 100, 80], ['fill', 0x2a2228, 0.92], ['circle', 50, 80, 20], ['cut']],
    // Two cuts: the second joins the first's hole.
    [['rect', 0, 0, 100, 80], ['fill', 0xffffff, 1], ['circle', 30, 30, 15], ['cut'], ['circle', 75, 50, 10], ['cut']],
    // The hole goes to the path's last shape only.
    [['rect', 0, 0, 50, 50], ['rect', 60, 0, 50, 50], ['fill', 0xff0000, 0.5], ['circle', 85, 25, 10], ['cut']],
    [['rect', 0, 0, 50, 50], ['rect', 60, 0, 50, 50], ['fill', 0xff0000, 0.5], ['circle', 25, 25, 10], ['cut']],
    // The loop of two: the last instruction holds a hole already, the one before gets the next.
    [['rect', 0, 0, 100, 80], ['fill', 0x000000, 0.6], ['rect', 10, 10, 40, 40], ['fill', 0xffffff, 1], ['circle', 30, 30, 5], ['cut'],
      ['circle', 70, 40, 10], ['cut'], ['circle', 85, 60, 5], ['cut']],
    // A stroke cut: its hole's outline is stroked too.
    [['rect', 0, 0, 100, 80], ['stroke', 2, 0xffd040, 1], ['circle', 50, 40, 20], ['cut']],
    // Nothing to cut; a fill after a cut has no hole.
    [['circle', 50, 40, 20], ['cut'], ['rect', 0, 0, 100, 80], ['fill', 0xffffff, 1]],
    [['rect', 0, 0, 100, 80], ['fill', 0x2a2228, 0.92], ['circle', 50, 40, 20], ['cut'], ['rect', 0, 0, 100, 80], ['fill', 0xffffff, 0.5]],
    // Polygons, either way round (earcut's ring takes one winding), and a slanted edge the hole's ray meets or misses.
    [['poly', [0, 0, 100, 0, 100, 80, 0, 80]], ['fill', 0xffffff, 1], ['circle', 50, 40, 20], ['cut']],
    [['poly', [0, 80, 100, 80, 100, 0, 0, 0]], ['fill', 0xffffff, 1], ['circle', 50, 40, 20], ['cut']],
    [['poly', [0, 80, 100, 80, 100, 0, 0, 0]], ['fill', 0xffffff, 1], ['circle', 10, 40, 20], ['cut']],
    [['poly', [0, 0, 100, 40, 0, 80]], ['fill', 0xffffff, 1], ['circle', 30, 40, 10], ['cut']],
    [['poly', [0, 0, 100, 40, 0, 80]], ['fill', 0xffffff, 1], ['circle', 30, 10, 8], ['cut']],
    [['poly', [100, 0, 100, 80, 0, 40]], ['fill', 0xffffff, 1], ['circle', 70, 40, 10], ['cut']],
    [['poly', [100, 0, 100, 80, 0, 40]], ['fill', 0xffffff, 1], ['circle', 30, 40, 5], ['cut']],
    [['poly', [100, 0, 100, 80, 0, 40]], ['fill', 0xffffff, 1], ['circle', 40, 25, 5], ['cut']],
  ];
  const out: unknown[] = [];
  for (const ops of seqs) {
    const g = new Graphics();
    for (const op of ops) {
      const a = op.slice(1) as number[];
      if (op[0] === 'rect') g.rect(a[0]!, a[1]!, a[2]!, a[3]!);
      else if (op[0] === 'circle') g.circle(a[0]!, a[1]!, a[2]!);
      else if (op[0] === 'poly') g.poly(op[1] as number[]);
      else if (op[0] === 'fill') g.fill({ color: a[0]!, alpha: a[1]! });
      else if (op[0] === 'stroke') g.stroke({ width: a[0]!, color: a[1]!, alpha: a[2]! });
      else if (op[0] === 'cut') g.cut();
      else throw new Error(`story_hud dump: cuts op ${op[0]}`);
    }
    out.push({ ops: enc(ops), gfx: gfxOf(g), geometry: geometryOf(g) });
    g.destroy();
  }
  return fixture(AREA, 'cuts', 'pixi.js 8 GraphicsContext.cut, buildContextBatches (earcut)', out);
}

// --- NoticeStack -------------------------------------------------------------------------------------------------------

function noticesScript(): Op[] {
  const ops: Op[] = [];
  const steps = (n: number, dt = DT) => {
    for (let k = 0; k < n; k++) ops.push(['update', dt]);
  };
  // Upright: pushes with delays, rising and fading under the HUD; the HUD's line moving down.
  ops.push(['new', 26, 26], ['layout', 216, 400]);
  ops.push(['push', '+1 SENTIMENT', '#5aff5a', 216, 0], ['push', '-2 SENTIMENT: THE FEELING FADES', '#9aa4c0', 216, 0.5]);
  steps(20);
  ops.push(['push', 'THE CONTROLS SCRAMBLE AND THE CROWD GOES ON PUSHING HIM ROUND THE SQUARE', '#b070ff', 216, 0]);
  steps(40);
  ops.push(['hud', 92, 92]);
  steps(60);
  ops.push(['push', '+5 GRACE', '#ffd040', 216, 1.2]);
  steps(130, 1 / 30);
  ops.push(['layout', 192, 400], ['push', 'A NOTICE', '#ffffff', 192, 0]);
  steps(30);
  // Turned sideways while they show (430 x 200, a title and a one-line objective: plates to 29).
  ops.push(['hud', 50, 29], ['layout', 430, 200]);
  steps(20);
  ops.push(['push', '-2 SENTIMENT', '#ff3030', 430, 0], ['push', 'THE DOGE HEARS THEM OUT AND SAYS NOTHING AT ALL', '#ffffff', 430, 0]);
  steps(10);
  ops.push(['push', 'FLANDERS COMES ROUND AND REJOINS THEM', '#ffffff', 430, 0.3]);
  steps(140);
  // A mini-game's board: the second waits (its life frozen), counted hits join it, other colours wait apart.
  ops.push(['new', 50, 39], ['layout', 341, 211], ['board', true]);
  ops.push(['push', '-2 SENTIMENT: THE FEELING FADES', '#9aa4c0', 341, 0], ['push', '+1 SENTIMENT', '#5aff5a', 341, 0]);
  steps(5);
  ops.push(['push', '+1 SENTIMENT', '#5aff5a', 341, 0], ['push', '+2 SENTIMENT', '#5aff5a', 341, 0], ['push', '-1 SENTIMENT', '#5aff5a', 341, 0]);
  ops.push(['push', 'GARBLED: THAT CAME LATER', '#ff3030', 341, 0], ['push', 'GARBLED: THAT CAME LATER', '#ff3030', 341, 0]);
  ops.push(['push', 'THE DOGE HEARS THEM OUT AND SAYS NOTHING AT ALL', '#ffffff', 341, 0]);
  steps(70, 1 / 30);
  ops.push(['board', false]);
  steps(80, 1 / 30);
  ops.push(['board', true], ['push', 'THE DOGE HEARS THEM OUT AND SAYS NOTHING AT ALL', '#ffffff', 341, 0]);
  steps(20);
  ops.push(['board', false]);
  steps(70, 1 / 30);
  // A mode meter takes the room beside the meters: under the whole HUD, two lines on the tablet.
  ops.push(['new', 55, 57], ['layout', 341, 211]);
  ops.push(['push', 'HE PARRIES: BLOCK HIS BLOW, OR CATCH HIM MID-SWING, THEN STRIKE', '#9ad8ff', 341, 0]);
  ops.push(['push', 'FLANDERS COMES ROUND AND REJOINS THEM', '#ffffff', 341, 0]);
  ops.push(['push', 'THE CONTROLS SCRAMBLE', '#b070ff', 341, 0.1]);
  steps(30);
  ops.push(['hud', 50, 29]);
  steps(100, 1 / 30);
  // In a walk: one beside the meters, the next under the whole HUD; then the room beside frees.
  ops.push(['new', 50, 29], ['layout', 430, 200], ['push', '-2 SENTIMENT: THE FEELING FADES', '#9aa4c0', 430, 0]);
  steps(60);
  ops.push(['push', 'THE CONTROLS SCRAMBLE', '#b070ff', 430, 0], ['push', '+1 SENTIMENT', '#5aff5a', 430, 0.25]);
  steps(90);
  ops.push(['push', 'ANOTHER LINE THAT WRAPS ROUND TO A SECOND ROW ON THE WIDE PHONE TOO, AND A THIRD', '#ffffff', 523, 0]);
  ops.push(['layout', 523, 235]);
  steps(40);
  // Turned upright, then sideways again on a Pixel 7; notices never wait or join upright.
  ops.push(['hud', 26, 26], ['layout', 216, 400], ['push', '+1 SENTIMENT', '#5aff5a', 216, 0], ['push', '+1 SENTIMENT', '#5aff5a', 216, 0]);
  steps(30);
  ops.push(['hud', 50, 41], ['layout', 480, 216], ['push', '+1 GRACE', '#ffd040', 480, 0]);
  steps(140);
  // Speech's clear line coming back up gently (large steps), the view turned with nothing showing.
  ops.push(['new', 50, 29], ['layout', 457, 206], ['push', 'A', '#ffffff', 457, 0], ['push', 'B', '#ffffff', 457, 0]);
  steps(3, 0.7);
  steps(10, 0.25);
  ops.push(['layout', 200, 430]);
  steps(3);
  // Boundaries. Upright on a view of odd width: a life run out to exactly 0 (gone), one at exactly 2 s (its delay just
  // over: not shown yet), the HUD's line at a half pixel.
  ops.push(['new', 26, 26], ['layout', 215, 400], ['push', '+1 SENTIMENT', '#5aff5a', 215, 0], ['push', '+2 GRACE', '#ffd040', 215, 0.5]);
  steps(5, 0.25);
  ops.push(['hud', 91.5, 91.5]);
  steps(4, 0.25);
  // Sideways, a notice at exactly 2 s after one showing beside the meters: placed (under the HUD, counted) but not
  // shown, its plate's edge 0 below the first's.
  ops.push(['new', 50, 29], ['layout', 430, 200], ['push', '-2 SENTIMENT', '#ff3030', 430, 0]);
  steps(2, 0.25);
  ops.push(['push', '+1 SENTIMENT', '#5aff5a', 430, 0.5]);
  steps(4, 0.25);
  // The tablet, the text's plates ending at 40: one line beside the meters ends exactly on the board's line (it fits).
  ops.push(['new', 50, 40], ['layout', 341, 211], ['board', true], ['push', '+1 SENTIMENT', '#5aff5a', 341, 0]);
  steps(5);
  ops.push(['board', false], ['push', '-1 SENTIMENT', '#ff3030', 341, 0]);
  steps(5);
  // A board up and no room beside the meters (a mode meter): the first shows under the HUD, the next waits.
  ops.push(['new', 55, 57], ['layout', 341, 211], ['board', true]);
  ops.push(['push', 'FLANDERS COMES ROUND AND REJOINS THEM', '#ffffff', 341, 0], ['push', '+1 SENTIMENT', '#5aff5a', 341, 0]);
  steps(20);
  ops.push(['board', false]);
  steps(10);
  // Under the whole HUD down to its floor: the third of three two-line notices would cross it and waits.
  ops.push(['new', 55, 57], ['layout', 341, 211]);
  for (const color of ['#9ad8ff', '#ffffff', '#ffd040', '#5aff5a']) ops.push(['push', 'HE PARRIES: BLOCK HIS BLOW, OR CATCH HIM MID-SWING, THEN STRIKE', color, 341, 0]);
  steps(20);
  // A plate redrawn for a new height at the same width (a long word alone on its line, the rest wrapping narrower).
  ops.push(['new', 50, 29], ['layout', 341, 211], ['push', 'AAAAAAAAAABBBBBBBBBBCCCCCCCCCCDDDDDDDDDD B C D E F G H I J K L M N O P Q R S', '#ffffff', 341, 0]);
  steps(5);
  ops.push(['layout', 260, 200]);
  steps(5);
  return ops;
}

function notices(): Fixture {
  const ops = noticesScript();
  const table = gfxTable();
  const states: unknown[] = [];
  let stack: NoticeStack | null = null;
  let layer: Container | null = null;
  let hud = { bottom: 0, textBandBottom: 0 };
  const made: Container[] = [];
  for (const op of ops) {
    const a = op.slice(1) as never[];
    switch (op[0]) {
      case 'new':
        layer = new Container();
        made.push(layer);
        hud = { bottom: a[0], textBandBottom: a[1] };
        stack = new NoticeStack(layer, hud);
        break;
      case 'hud':
        Object.assign(hud, { bottom: a[0], textBandBottom: a[1] });
        break;
      case 'layout':
        stack!.layout(a[0], a[1]);
        break;
      case 'board':
        stack!.board = a[0];
        break;
      case 'push':
        stack!.push(a[0], a[1], a[2], a[3]);
        break;
      case 'update':
        stack!.update(a[0]);
        break;
      default:
        throw new Error(`story_hud dump: notices op ${op[0]}`);
    }
    const items = stack!.items.map((n: Notice) => {
      const N = n as unknown as { text: PixelText; plate: Graphics };
      const t = N.text;
      const p = N.plate;
      return [
        n.words,
        n.color,
        d(n.life),
        n.held,
        n.band,
        n.plated,
        d(n.lowerEdge),
        layer!.children.indexOf(n),
        [contentOf(t), t.visible, d(t.position.x), d(t.position.y), d(t.alpha), d(t.style.maxWidth), d(t.textWidth), d(t.textHeight)],
        [p.visible, d(p.position.x), d(p.position.y), d(p.alpha), table.index(p)],
      ];
    });
    states.push({ items, clearBelow: d(stack!.clearBelow), uprightBottom: d(stack!.uprightBottom), children: layer!.children.length });
  }
  for (const m of made) m.destroy({ children: true });
  return fixture(AREA, 'notices', 'src/ui/hud/noticeStack.ts', { ops: enc(ops), states, gfx: table.gfx });
}

// --- StoryHud ----------------------------------------------------------------------------------------------------------

function hudScript(): Op[] {
  const ops: Op[] = [];
  const meters = (s: number, v: number, g: number, n = 1, dt = DT) => {
    for (let k = 0; k < n; k++) ops.push(['update', dt, [s, v, g]]);
  };
  // As StoryScene: the title before the first layout, the menu off, then laid out.
  ops.push(['new'], ['title', '1.1', 'The Bucket'], ['menu', false], ['layout', 216, 400]);
  meters(10, 0, 0, 2);
  ops.push(['objective', 'FIND THE BUCKET IN THE SANDPIT'], ['menu', true]);
  meters(33.3, 12.5, 7, 3);
  // Supervillained full: the bar's frame blinks at 4 Hz.
  meters(50, 100, 99.5, 40);
  meters(120, 150, -5, 2);
  // A mode meter (nerve), out of range and NaN.
  ops.push(['mode', ['NERVE', 0.62, 0xff7a1f]]);
  meters(50, 40, 20, 2);
  ops.push(['mode', ['NERVE (UNSHAKEABLE)', 1.7, 0xff7a1f]]);
  meters(50, 40, 20);
  ops.push(['mode', ['THIRST', -0.4, 0x5ac8ff]]);
  meters(50, 40, 20);
  ops.push(['mode', ['HEALTH  ROUTED 1/3', NaN, 0xff4a4a]]);
  meters(50, 40, 20);
  // A long objective (two, three lines); an empty one.
  ops.push(['mode', ['HEALTH', 0.5, 0xff4a4a]], ['objective', 'REACH THE BOAT BEFORE THE TIDE TURNS, AND KEEP CLEAR OF THE GUARDS ON THE QUAY']);
  meters(50, 40, 20);
  ops.push(['layout', 192, 400]);
  meters(50, 40, 20);
  ops.push(['objective', '']);
  meters(50, 40, 20);
  ops.push(['mode', null]);
  meters(50, 40, 20);
  // Sideways: the plates, the mode meter under the text.
  ops.push(['layout', 430, 200], ['objective', 'FIND THE BUCKET']);
  meters(60, 70, 80);
  ops.push(['mode', ['NERVE', 0.3, 0xff7a1f]]);
  meters(60, 70, 80, 2);
  ops.push(['menu', false]);
  meters(60, 70, 80);
  ops.push(['menu', true], ['objective', 'REACH THE BOAT BEFORE THE TIDE TURNS, AND KEEP CLEAR OF THE GUARDS ON THE QUAY']);
  meters(60, 70, 80);
  ops.push(['layout', 341, 211]);
  meters(60, 100, 80, 20);
  ops.push(['mode', null]);
  meters(60, 70, 80);
  ops.push(['objective', '']);
  meters(60, 70, 80);
  ops.push(['title', '7.3', 'The Charge of the Knights at the Walls of the City, by the Gate of Blachernae']);
  meters(60, 70, 80);
  ops.push(['layout', 523, 235], ['objective', 'HOLD THE LINE']);
  meters(60, 70, 80);
  ops.push(['mode', ['THIRST', 0.81, 0x5ac8ff]]);
  meters(60, 70, 80);
  // The same objective set every frame (the plates kept), then upright again.
  for (let k = 0; k < 3; k++) {
    ops.push(['objective', 'HOLD THE LINE']);
    meters(60, 70, 80);
  }
  ops.push(['layout', 270, 480]);
  meters(60, 70, 80, 2, 0.13);
  // A second HUD on the same Input (the menu button shared), on a fractional view.
  ops.push(['new'], ['layout', 430.5, 200.25], ['title', '2.1', 'Champagne'], ['objective', 'TALK TO THE MARSHAL']);
  meters(0, 0, 0);
  ops.push(['mode', ['NERVE', 0.5, 0xff7a1f]], ['layout', 215.5, 399.5]);
  meters(1, 2, 3);
  // Sideways, a mode meter under the title alone, then under an objective; its label wider than its bar.
  ops.push(['new'], ['title', '3.3', 'The Beat'], ['layout', 341, 211], ['mode', ['HEALTH  ROUTED 1/3', 0.4, 0xff4a4a]]);
  meters(10, 20, 30);
  ops.push(['objective', 'KEEP THE BEAT']);
  meters(10, 20, 30);
  ops.push(['layout', 523, 235]);
  meters(10, 20, 30);
  return ops;
}

function storyHud(): Fixture {
  const ops = hudScript();
  const table = gfxTable();
  const states: unknown[] = [];
  const input = new Input();
  let h: StoryHud | null = null;
  const made: StoryHud[] = [];
  for (const op of ops) {
    const a = op.slice(1) as never[];
    switch (op[0]) {
      case 'new':
        h = new StoryHud(input);
        made.push(h);
        break;
      case 'layout':
        h!.layout(a[0], a[1]);
        break;
      case 'title':
        h!.setTitle(a[0], a[1]);
        break;
      case 'objective':
        h!.setObjective(a[0]);
        break;
      case 'menu':
        h!.setMenuEnabled(a[0]);
        break;
      case 'mode': {
        const m = a[0] as [string, number, number] | null;
        h!.setMode(m ? { label: m[0], value: m[1], color: m[2] } : null);
        break;
      }
      case 'update': {
        const v = a[1] as number[];
        const state = { meters: { sentiment: v[0]!, supervillained: v[1]!, grace: v[2]!, standing: 0 } };
        h!.update(a[0], state as never);
        break;
      }
      default:
        throw new Error(`story_hud dump: hud op ${op[0]}`);
    }
    const H = h as unknown as Record<string, unknown>;
    const text = (t: PixelText) => [contentOf(t), t.visible, d(t.position.x), d(t.position.y), d(t.textWidth), d(t.textHeight), d(t.style.maxWidth)];
    const label = H.menuLabel as PixelText;
    const mode = H.modeLabel as PixelText;
    const btn = input.buttons.get('menu');
    states.push({
      title: text(H.title as PixelText),
      objective: text(H.objective as PixelText),
      menuLabel: [d(label.position.x), d(label.position.y), label.visible],
      modeLabel: [contentOf(mode), mode.visible, d(mode.position.x), d(mode.position.y), d(mode.textWidth)],
      icons: (H.icons as Container[]).map((s) => [d(s.position.x), d(s.position.y)]),
      menuVisible: (H.menu as Graphics).visible,
      bottom: d(h!.bottom),
      textBandBottom: d(h!.textBandBottom),
      gfx: {
        plates: table.index(H.plates as Graphics),
        meters: table.index(H.meters as Graphics),
        menu: table.index(H.menu as Graphics),
        mode: table.index(H.modeBar as Graphics),
      },
      button: btn ? [btn.id, btn.action, d(btn.x), d(btn.y), d(btn.r), btn.enabled, btn.pressed] : null,
    });
  }
  for (const m of made) m.destroy({ children: true });
  return fixture(AREA, 'hud', 'src/ui/story/storyHud.ts', { ops: enc(ops), states, gfx: table.gfx });
}

export function dump(): Fixture[] {
  return [consts(), cover(), visor(), overlay(), fog(), cuts(), notices(), storyHud()];
}
