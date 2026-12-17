/**
 * The walk's drawings' fixtures (godot/src/entities/markers/sight_cone.gd, goal_markers.gd, flames.gd,
 * godot/src/ui/hud/offscreen_arrow.gd; godot/tests/unit/test_walk_markers.gd), computed in the harness's Chromium with
 * src/entities/markers/sightCone.ts, goalMarkers.ts, flames.ts and src/ui/hud/offscreenArrow.ts on the booted game (its
 * textures, its pixel font: real PIXI, no mocks). Numbers as `d` writes them.
 * - `cones`: a SightCones run: { ops, states, gfx }: ops ["clear"] or ["cone", gx, gy, facingX, facingY, alert, range,
 *   halfAngle] (drawCone of a stand-in actor holding just what it reads); states[k]: the Graphics after ops[k] (an
 *   index into `gfx`). Facings round the compass, unnormalized, zero and signed zeros; alerts on both sides of 0.05;
 *   ranges and half angles from 0 up.
 * - `goal`: a GoalMarkers run: { ops, states, gfx }: ops ["clear"], ["mirage", x, y, time], ["spot", gx, gy, time] (a
 *   stand-in with gx, gy), ["ring", sx, sy, time]; states as above.
 * - `flames`: Flames runs: { frame: [width, height, anchor x, anchor y] of flame_0's texture, the anchor a sprite of it
 *   gets [x, y], probes, runs: [{ ops, states }] }: ops ["light", k, i, j], ["stand", null | "curve" | "dip"],
 *   ["animate", time]; states[k] after ops[k]: [keys (in the TS iterator's order), per flame in that order [k, x, y,
 *   variant (the flame_N its texture is, -1 for another), its index among the children], has(k) for k in PROBES].
 *   "curve" is effects.dump.ts's exact ground, dropAt(x, y) = x * x / 1024 + y * y / 512; "dip" an exact one that
 *   sinks and rises by halves, (x - y) / 8 (a flame's x - y is 8 i - 24 j - 12: Math.round's negative halves). A time
 *   a hair below 0 leaves a remainder that rounds to 3 once 3 is added (frame 0, where a positive modulo gives 3).
 * - `arrow`: an OffscreenArrow run: { ops, states, gfx, geometry }: ops ["new"] (a new arrow), ["caption", text |
 *   null], ["clear"], ["point", sx, sy, camX, camY, w, h, slit [top, bottom] | null, near, top, hudBottom] (targets
 *   round the view and in it, one in view in every view); states[k] after ops[k]: [the Graphics (an index into `gfx`),
 *   the caption: null before one is made, else [content, visible, x, y, textWidth, textHeight, maxWidth, pivot x,
 *   pivot y, align, color, outline], the arrow's children: [the Graphics' index, the caption's (-1 without one), how
 *   many]]; geometry[n]: what the renderer builds for gfx[n]'s strokes (see `outer`).
 * - `outer`: strokes outside their shapes (alignment 0) as the renderer builds them, for the shapes a Graphics strokes:
 *   [shape ["rect", x, y, w, h] | ["circle", x, y, r] | ["poly", closed, points], width, strokes]; strokes (here and in
 *   `arrow`'s geometry): per stroke instruction, its batches (one per shape the builder takes) as [vertices, indices],
 *   the indices from the batch's first vertex.
 * - `lines`: PIXI's buildLine through buildContextBatches (what the renderer draws for a stroke) for polygons stroked
 *   closed and open, at alignments 0, 0.5 and 1, 1 to 6 px wide: the arrow's triangles at angles round the circle, both
 *   ways round, squares, a spike past the miter limit (bevel), points in a line (straight on, and back), a path closed
 *   on its first point, short sides under a wide stroke (the inside miter refused), sharp turns onto a short side (the
 *   outer miter within the limit and past it), two points, a path ending exactly closePointEps from its start, a point
 *   repeated (no direction), points in a line both ways at alignment 0, an inside miter exactly at its limit, a miter
 *   exactly at the miter limit: [points, closed, width, alignment, vertices, indices] (the indices from the stroke's
 *   first vertex).
 * A Graphics is its instructions [action, color, alpha, width (strokes) or null, shapes, alignment (strokes) or null],
 * a shape ["ellipse", x, y, halfWidth, halfHeight] or ["poly", closed, points].
 */
import { buildContextBatches, Graphics, type Container, type Sprite } from 'pixi.js';
import { STORY } from '../../../src/config';
import { textures } from '../../../src/core/assets';
import { spriteName } from '../../../src/core/assets/manifest';
import type { CurvedGround } from '../../../src/core/math/curve';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import type { Actor } from '../../../src/entities/actor';
import { Flames } from '../../../src/entities/markers/flames';
import { GoalMarkers } from '../../../src/entities/markers/goalMarkers';
import { SightCones } from '../../../src/entities/markers/sightCone';
import { OffscreenArrow } from '../../../src/ui/hud/offscreenArrow';
import { d, enc, fixture, inputs, type Fixture } from './_lib';

const AREA = 'walk_markers';
const SRC = (f: string) => `src/entities/markers/${f}.ts`;
const SIZE = STORY.GOAL_POINTER.SIZE;

/** The curved ground of the flames' runs (exact: the same expression in Godot). */
const CURVE: CurvedGround = { dropAt: (x: number, y: number) => (x * x) / 1024 + (y * y) / 512 };
/** A ground that sinks and rises by halves (exact: the same expression in Godot). */
const DIP: CurvedGround = { dropAt: (x: number, y: number) => (x - y) / 8 };

type Op = [string, ...unknown[]];

// --- Graphics ----------------------------------------------------------------------------------------------------------

type Instr = {
  action: string;
  data: {
    style: { color: number; alpha: number; width: number; alignment: number };
    path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } };
  };
};

/** A Graphics' contents as the fixtures write them (see the header). */
function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; halfWidth: number; halfHeight: number; points: number[]; closePath?: boolean };
      if (s.type === 'ellipse') return ['ellipse', d(s.x), d(s.y), d(s.halfWidth), d(s.halfHeight)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      throw new Error(`walk_markers dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    const stroke = ins.action === 'stroke';
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), stroke ? d(ins.data.style.width) : null, shapes, stroke ? d(ins.data.style.alignment) : null]);
  }
  return out;
}

/**
 * A table of distinct Graphics contents: `index(g)` its place in `gfx`; with `strokes`, `geometry[n]` the strokes the
 * renderer builds for gfx[n] (`strokeBatches`).
 */
function gfxTable(strokes = false): { gfx: unknown[]; geometry: unknown[]; index: (g: Graphics) => number } {
  const keys = new Map<string, number>();
  const gfx: unknown[] = [];
  const geometry: unknown[] = [];
  return {
    gfx,
    geometry,
    index(g: Graphics): number {
      const v = gfxOf(g);
      const key = JSON.stringify(v);
      let k = keys.get(key);
      if (k === undefined) {
        k = gfx.length;
        keys.set(key, k);
        gfx.push(v);
        if (strokes) geometry.push(strokeBatches(g));
      }
      return k;
    },
  };
}

type Batch = { attributeOffset: number; attributeSize: number; indexOffset: number; indexSize: number };

/**
 * What the renderer builds (buildContextBatches) for each stroke instruction of a Graphics with a shape (those `gfxOf`
 * writes): its batches, one per shape the builder takes, as [vertices, indices] (the indices from the batch's first
 * vertex).
 */
function strokeBatches(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions) {
    if (ins.action !== 'stroke' || !(ins as unknown as Instr).data.path.shapePath.shapePrimitives.length) continue;
    const geometryData = { vertices: [] as number[], uvs: [] as number[], indices: [] as number[] };
    const gpu = { geometryData, batches: [] as Batch[] };
    buildContextBatches({ instructions: [ins] } as never, gpu as never);
    out.push(
      gpu.batches.map((b) => [
        geometryData.vertices.slice(b.attributeOffset * 2, (b.attributeOffset + b.attributeSize) * 2).map(d),
        geometryData.indices.slice(b.indexOffset, b.indexOffset + b.indexSize).map((i) => i - b.attributeOffset),
      ]),
    );
  }
  return out;
}

const graphicsOf = (o: object): Graphics => (o as unknown as { g: Graphics }).g;

// --- Sight cones -------------------------------------------------------------------------------------------------------

function cones(): Fixture {
  const r = inputs(81);
  const s = Math.SQRT1_2;
  const facings: [number, number][] = [
    [1, 0], [s, s], [0, 1], [-s, s], [-1, 0], [-s, -s], [0, -1], [s, -s],
    [3, -4], [0, 0], [-0, -0], [-0, 0], [0, -0], [-1, -0], [0.6, 0.8],
  ];
  const alerts = [0, 0.05, 0.05 + Number.EPSILON / 16, 0.0500001, 0.3, 1, 1.7, -0.2, 0.049999];
  const ranges = [3, 4.5, 0, 6.25, 2.7];
  const halves = [0.5, 0.35, Math.PI / 2, 0, Math.PI, 1.1, 0.42];
  const ops: Op[] = [];
  let n = 0;
  for (let f = 0; f < facings.length; f++) {
    ops.push(['clear']);
    const count = 1 + (f % 3);
    for (let c = 0; c < count; c++) {
      const [fx, fy] = facings[(f + c * 5) % facings.length]!;
      const gx = Math.round(r() * 400 - 120) / 8 + (c === 1 ? 0.37 : 0);
      const gy = Math.round(r() * 400 - 200) / 8 - (c === 2 ? 0.61 : 0);
      ops.push(['cone', gx, gy, fx, fy, alerts[n % alerts.length]!, ranges[n % ranges.length]!, halves[n % halves.length]!]);
      n++;
    }
  }
  // A cone drawn twice without a clear, and a clear on an empty Graphics.
  ops.push(['cone', 1.5, 2.5, 0, 1, 0.5, 4, 0.5], ['cone', 1.5, 2.5, 0, 1, 0.5, 4, 0.5], ['clear'], ['clear']);
  const cones = new SightCones();
  const g = graphicsOf(cones);
  const table = gfxTable();
  const states: number[] = [];
  for (const op of ops) {
    if (op[0] === 'clear') cones.clear();
    else {
      const [, gx, gy, fx, fy, alert, range, halfAngle] = op as [string, number, number, number, number, number, number, number];
      cones.drawCone({ gx, gy, facing: { x: fx, y: fy }, alert, sight: { range, halfAngle } } as unknown as Actor);
    }
    states.push(table.index(g));
  }
  cones.destroy({ children: true });
  return fixture(AREA, 'cones', SRC('sightCone'), { ops: enc(ops), states, gfx: table.gfx });
}

// --- Goal markers ------------------------------------------------------------------------------------------------------

function goal(): Fixture {
  const r = inputs(82);
  const times = [0, 1 / 60, 0.1, 2.5, 7 / 60, 1000.3, 33.333, 0.5236, 12.75];
  const ops: Op[] = [];
  for (let k = 0; k < 12; k++) {
    ops.push(['clear']);
    const t = times[k % times.length]! + k * 0.013;
    const gx = Math.round(r() * 600 - 300) / 16;
    const gy = Math.round(r() * 600 - 300) / 16;
    if (k % 3 === 0) ops.push(['mirage', gx, gy, t]);
    ops.push(['spot', gx + 0.25, gy - 1.5, t]);
    if (k % 2 === 1) ops.push(['spot', -gx, gy * 0.5, t + 0.2]);
    const s = { x: (gx - gy) * 16, y: (gx + gy) * 8 + (k % 4 === 0 ? 3.7 : 0) };
    ops.push(['ring', s.x, s.y, t]);
  }
  ops.push(['clear'], ['ring', -0.5, 0.5, 0], ['spot', -7.25, 3, 1e-7], ['mirage', 0, 0, 0], ['clear']);
  const markers = new GoalMarkers();
  const g = graphicsOf(markers);
  const table = gfxTable();
  const states: number[] = [];
  for (const op of ops) {
    const [kind, a, b, t] = op as [string, number, number, number];
    if (kind === 'clear') markers.clear();
    else if (kind === 'mirage') markers.drawMirage({ x: a, y: b }, t);
    else if (kind === 'spot') markers.drawSpot({ gx: a, gy: b }, t);
    else markers.drawGoalRing({ x: a, y: b }, t);
    states.push(table.index(g));
  }
  markers.destroy({ children: true });
  return fixture(AREA, 'goal', SRC('goalMarkers'), { ops: enc(ops), states, gfx: table.gfx });
}

// --- Flames ------------------------------------------------------------------------------------------------------------

const PROBES = [0, 1, 2, 5, 7, 12, 40, 41, 99, 1000];

type FlamesInside = { fire: Map<number, Sprite>; children: Container['children'] };

function flamesState(f: Flames): unknown[] {
  const inside = f as unknown as FlamesInside;
  const keys = [...f.keys()];
  const rows = keys.map((k) => {
    const s = inside.fire.get(k)!;
    let variant = -1;
    for (let v = 0; v < 3; v++) if (s.texture === textures.get(spriteName('flame', v))) variant = v;
    return [k, d(s.x), d(s.y), variant, inside.children.indexOf(s)];
  });
  return [keys, rows, PROBES.map((k) => f.has(k))];
}

function flames(): Fixture {
  const runs: Op[][] = [
    [
      ['light', 5, 3, 7], ['animate', 0], ['animate', 0.25], ['light', 12, 0, 1], ['animate', 1.625], ['animate', 0.25],
      ['light', 7, 10, 2], ['animate', 0.125], ['animate', 3.0625], ['stand', 'curve'], ['animate', 1 / 60],
      ['light', 40, -4, 9], ['animate', 100.01], ['stand', null], ['light', 41, -4, 10], ['animate', 2 / 3],
      ['stand', 'curve'], ['stand', 'curve'], ['animate', 7.7], ['stand', null], ['animate', 0],
    ],
    [
      ['stand', 'curve'], ['light', 2, 0.3, -0.45], ['light', 1, -12.5, 30.25], ['light', 99, 40, -3],
      ['animate', 0.333], ['animate', 5.5], ['animate', 12.0625], ['stand', null], ['animate', 0.0001],
      ['light', 0, 0, 0], ['animate', 1.875], ['animate', 2], ['stand', 'curve'], ['animate', 59.99],
    ],
    [
      ['light', 3, 1, 2], ['light', 4, 5, -3], ['light', 8, -2, -1], ['stand', 'dip'], ['light', 9, 0, 3], ['light', 6, 2, 2],
      ['animate', -1e-17], ['stand', 'curve'], ['stand', 'dip'], ['animate', 0.4375], ['stand', null], ['animate', -1e-17],
    ],
  ];
  // Every frame of every flame over a sweep of times, flames right and left of the centre line.
  const sweep: Op[] = [['light', 1, 0, 0], ['light', 2, 0, 1], ['light', 3, 1, 0], ['light', 4, 2, 9], ['light', 5, 9, 2], ['light', 6, 1.7, 3.2]];
  for (let k = 0; k < 40; k++) sweep.push(['animate', k / 16 + (k % 5 === 0 ? 1e-9 : 0)]);
  runs.push(sweep);
  const f0 = textures.get(spriteName('flame', 0));
  const probe = new Flames();
  probe.light(0, 0, 0);
  const sprite = (probe as unknown as FlamesInside).fire.get(0)!;
  const anchor = [d(sprite.anchor.x), d(sprite.anchor.y)];
  probe.destroy({ children: true });
  const cases = runs.map((ops) => {
    const f = new Flames();
    const states = ops.map((op) => {
      if (op[0] === 'light') f.light(op[1] as number, op[2] as number, op[3] as number);
      else if (op[0] === 'stand') f.stand(op[1] === 'curve' ? CURVE : op[1] === 'dip' ? DIP : null);
      else f.animate(op[1] as number);
      return flamesState(f);
    });
    f.destroy({ children: true });
    return { ops: enc(ops), states };
  });
  return fixture(AREA, 'flames', SRC('flames'), {
    frame: [d(f0.width), d(f0.height), d(f0.defaultAnchor!.x * f0.width), d(f0.defaultAnchor!.y * f0.height)],
    anchor,
    probes: PROBES,
    runs: cases,
  });
}

// --- The arrow ---------------------------------------------------------------------------------------------------------

const contentOf = (t: PixelText): string => (t as unknown as { content: { text: string }[] }).content.map((s) => s.text).join('');

function arrow(): Fixture {
  const r = inputs(83);
  const views: [number, number][] = [[216, 400], [200, 430], [215, 467], [430, 200], [523, 235], [341, 211], [300, 300]];
  const cams: [number, number][] = [[0, 0], [100.5, -40.25], [-333.75, 812.5]];
  const captions: (string | null)[] = ['THE ARMOURY', 'THE GREAT CHURCH OF THE HOLY WISDOM BY THE SEA', '', null, 'STILL STANDING', 'THE ARMOURY', 'A'];
  const slits: ([number, number] | null)[] = [null, [120, 260], null, [40, 90], [300, 100], null];
  const ops: Op[] = [['new'], ['point', 10, 10, 0, 0, 216, 400, null, false, 0, 0], ['caption', null], ['clear']];
  let c = 0;
  for (const [w, h] of views) {
    for (const [cx, cy] of cams) {
      ops.push(['clear'], ['caption', captions[c % captions.length]!]);
      const n = 2 + (c % 3);
      for (let k = 0; k < n; k++) {
        // A target inside the view half the time, else round it and well off it.
        const inside = r() < 0.4;
        const vx = inside ? r() * w : (r() * 3 - 1) * w;
        const vy = inside ? r() * h : (r() * 3 - 1) * h;
        const sx = Math.round((cx - w / 2 + vx) * 4) / 4;
        const sy = Math.round((cy - h / 2 + vy) * 4) / 4;
        const slit = slits[(c + k) % slits.length]!;
        const near = (c + k) % 4 === 3;
        const top = [0, 0, 26, 50][(c + 2 * k) % 4]!;
        const hud = w > h ? [0, 50, 65][(c + k) % 3]! : [0, 120][(c + k) % 2]!;
        ops.push(['point', sx, sy, cx, cy, w, h, slit, near, top, hud]);
      }
      c++;
    }
  }
  // A target in view in every view, its name above it: on the ground and standing tall, under the HUD's line or not.
  ops.push(['clear'], ['caption', 'THE GREAT CHURCH OF THE HOLY WISDOM BY THE SEA']);
  views.forEach(([w, h], k) => {
    const [cx, cy] = cams[k % cams.length]!;
    const hud = w > h ? [0, 50, 65][k % 3]! : [0, 120][k % 2]!;
    ops.push(['point', cx + 0.25 - 8 * k, cy + 30.5, cx, cy, w, h, null, false, [0, 26, 50][k % 3]!, hud]);
  });
  // A target in view next to him (no caption), the caption emptied and given back, then a new arrow.
  ops.push(['clear'], ['caption', 'THE ARMOURY'], ['point', 100, 200, 108, 200, 216, 400, null, true, 0, 0]);
  ops.push(['point', 100, 200, 108, 200, 216, 400, null, false, 0, 0], ['caption', ''], ['clear']);
  ops.push(['point', 100, 200, 108, 200, 216, 400, null, false, 0, 0], ['caption', 'THE ARMOURY']);
  ops.push(['point', 100, 200, 108, 200, 216, 400, null, false, 40, 0], ['point', -500, 200, 108, 200, 216, 400, null, true, 0, 0]);
  ops.push(['new'], ['caption', ''], ['point', -500, 200, 108, 200, 216, 400, null, false, 0, 0], ['caption', 'X'], ['clear']);
  let a = new OffscreenArrow();
  const table = gfxTable(true);
  const states: unknown[] = [];
  for (const op of ops) {
    if (op[0] === 'new') {
      a.destroy();
      a = new OffscreenArrow();
    } else if (op[0] === 'caption') a.setCaption(op[1] as string | null);
    else if (op[0] === 'clear') a.clear();
    else {
      const [, sx, sy, cx, cy, w, h, slit, near, top, hud] = op as [string, number, number, number, number, number, number, [number, number] | null, boolean, number, number];
      a.pointAt({ x: sx, y: sy }, { x: cx, y: cy }, w, h, slit ? { top: slit[0], bottom: slit[1] } : null, near, top, hud);
    }
    const t = (a as unknown as { caption: PixelText | null }).caption;
    const caption = t
      ? [contentOf(t), t.visible, d(t.position.x), d(t.position.y), d(t.textWidth), d(t.textHeight), d(t.style.maxWidth), d(t.pivot.x), d(t.pivot.y), t.style.align, t.style.color, t.style.outline]
      : null;
    const children = [a.getChildIndex(graphicsOf(a)), t ? a.getChildIndex(t) : -1, a.children.length];
    states.push([table.index(graphicsOf(a)), caption, children]);
  }
  a.destroy();
  return fixture(AREA, 'arrow', 'src/ui/hud/offscreenArrow.ts', { ops: enc(ops), states, gfx: table.gfx, geometry: table.geometry });
}

// --- Strokes outside their shapes --------------------------------------------------------------------------------------

function outer(): Fixture {
  type Shape = ['rect', number, number, number, number] | ['circle', number, number, number] | ['poly', boolean, number[]];
  const cases: [Shape, number][] = [
    [['rect', 2, 3, 10, 6], 1], [['rect', -4.5, 7.25, 3, 12], 2], [['rect', 0, 0, 0, 5], 1], [['rect', 0, 0, 5, -2], 1],
    [['circle', 0, 0, 4], 1], [['circle', 10.5, -3, 1.5], 2], [['circle', 1, 1, 0], 1],
    [['poly', false, [0, 0, 10, 0, 10, 8]], 1], [['poly', true, [0, 0, 10, 0, 10, 8]], 2], [['poly', false, [3, 1, -6, 2, 4, 9, 0, -5]], 3],
  ];
  const out = cases.map(([shape, width]) => {
    const g = new Graphics();
    if (shape[0] === 'rect') g.rect(shape[1], shape[2], shape[3], shape[4]);
    else if (shape[0] === 'circle') g.circle(shape[1], shape[2], shape[3]);
    else g.poly(shape[2], shape[1]);
    g.stroke({ width, color: 0x120818, alignment: 0 });
    const strokes = strokeBatches(g);
    g.destroy();
    return [enc(shape), d(width), strokes];
  });
  return fixture(AREA, 'outer', 'pixi.js buildLine (buildContextBatches)', out);
}

// --- PIXI's buildLine ---------------------------------------------------------------------------------------------------

/** The stroke of `points` as the renderer builds it: [vertices, indices] (indices from its first vertex). */
function strokeGeometry(points: number[], closed: boolean, width: number, alignment: number): [number[], number[]] {
  const g = new Graphics();
  g.poly(points, closed).stroke({ width, color: 0x120818, alignment });
  const geometryData = { vertices: [] as number[], uvs: [] as number[], indices: [] as number[] };
  const gpu = { geometryData, batches: [] as Batch[] };
  buildContextBatches(g.context, gpu as never);
  if (gpu.batches.length !== 1) throw new Error(`walk_markers dump: ${gpu.batches.length} batches`);
  const b = gpu.batches[0]!;
  const vertices = geometryData.vertices.slice(b.attributeOffset * 2, (b.attributeOffset + b.attributeSize) * 2);
  const indices = geometryData.indices.slice(b.indexOffset, b.indexOffset + b.indexSize).map((i) => i - b.attributeOffset);
  g.destroy();
  return [vertices, indices];
}

function lines(): Fixture {
  const cases: [number[], boolean, number, number][] = [];
  const tri = (x: number, y: number, a: number, turn: 1 | -1): number[] => {
    const at = (t: number) => [x + Math.cos(t) * SIZE, y + Math.sin(t) * SIZE];
    return [...at(a), ...at(a + 2.5 * turn), ...at(a - 2.5 * turn)];
  };
  // The arrow: its triangle at angles round the circle, at whole-px centres (goalPointer's), outer 1 px.
  const angles = [0, Math.PI / 2, -Math.PI / 2, Math.PI, -Math.PI, 2.5, -2.5, 0.64, Math.atan2(-215, -108), Math.atan2(1, 1e-9)];
  for (let k = 0; k < 26; k++) angles.push(-Math.PI + (k * 2 * Math.PI) / 26 + 0.05);
  for (const a of angles) cases.push([tri(14, 80 + Math.round(a * 10), a, 1), true, 1, 0]);
  // Both ways round, every alignment, wider.
  for (const a of [0.3, -1.9, 2.8]) {
    for (const turn of [1, -1] as const) for (const al of [0, 0.5, 1, 0.25]) cases.push([tri(-20.5, 33, a, turn), true, 2, al]);
  }
  // Squares, either way round, closed and open; a path closed on its first point.
  const sq = [0, 0, 10, 0, 10, 10, 0, 10];
  const sqBack = [0, 0, 0, 10, 10, 10, 10, 0];
  for (const p of [sq, sqBack]) for (const closed of [true, false]) for (const al of [0, 0.5, 1]) cases.push([p, closed, 3, al]);
  cases.push([[...sq, 0, 0], true, 1, 0], [[...sq, 0.00005, 0], true, 1, 0], [[...sq, 0, 0], false, 2, 0]);
  // A spike past the miter limit (bevel), either way round.
  cases.push([[0, 0, 10, 0.5, 0, 1], true, 1, 0], [[0, 0, 0, 1, 10, 0.5], true, 1, 0], [[0, 0, 10, 0.5, 0, 1], true, 2, 0.5], [[0, 0, 10, 0.5, 0, 1], false, 1, 1]);
  // Points in a line: straight on, and back on itself.
  cases.push([[0, 0, 5, 0, 10, 0, 10, 10], false, 2, 0], [[0, 0, 10, 0, 5, 0], false, 2, 0.5], [[0, 0, 5, 0.001, 10, 0, 10, 10], true, 1, 0]);
  // Short sides under a wide stroke (the inside miter refused), a concave shape, two points.
  cases.push([[0, 0, 20, 0, 20.5, 0.3, 21, 10, 0, 10], true, 6, 0], [[0, 0, 20, 0, 20.5, 0.3, 21, 10, 0, 10], true, 6, 1]);
  cases.push([[0, 0, 12, 0, 6, 4, 12, 10, 0, 10], true, 2, 0], [[0, 0, 12, 0, 6, 4, 12, 10, 0, 10], false, 4, 0.5]);
  cases.push([[0, 0, 10, 5], true, 1, 0], [[0, 0, 10, 5], false, 1, 0]);
  // Sharp turns onto a short side (the inside miter refused): the outer miter kept within the limit, dropped past it.
  for (const deg of [10, 15, 20, 30]) {
    const a = (deg * Math.PI) / 180;
    const p = [0, 0, 30, 0, 30 - 0.5 * Math.cos(a), 0.5 * Math.sin(a)];
    for (const al of [0, 0.5, 1]) cases.push([p, false, 4, al]);
    cases.push([[p[4]!, p[5]!, 30, 0, 0, 0], false, 4, 0.5]);
  }
  // A path ending exactly closePointEps from its first point (not closed on it), either way.
  cases.push([[...sq, 0.0001, 0], true, 1, 0], [[...sq, 0, 0.0001], true, 1, 0]);
  // A point repeated: a join with no direction (cross and dot both 0), at alignments 0 and 1.
  cases.push([[0, 0, 0, 0, 10, 0], false, 2, 0], [[0, 0, 10, 0, 10, 0, 10, 6], false, 2, 1]);
  // Points in a line at alignment 0 (no area: the orientation's tie), straight on and back.
  cases.push([[0, 0, 10, 0, 5, 0], false, 2, 0], [[0, 0, 5, 0, 10, 0], true, 2, 0]);
  // The inside miter exactly at its limit (pDist equal to the smaller inside diagonal), either way round.
  cases.push([[0, 0, -8, -6, -8, -5], false, 1, 0.5], [[0, 0, -8, 6, -8, 5], false, 1, 0.5], [[0, 0, -12, -9, -12, -8], false, 1, 0.5]);
  // A turn whose miter is exactly at the miter limit (pDist / widthSquared === 100, found by a search), the inside
  // miter accepted (a long side) and refused (a short one): a miter, not a bevel.
  cases.push([[0, 0, 30, 0, 0.60000000000000142, 5.9699246226397182], false, 4, 0.5], [[0, 0, 30, 0, 28.039999999999999, 0.39799497484264784], false, 4, 0.5]);
  const out = cases.map(([points, closed, width, alignment]) => {
    const [v, i] = strokeGeometry(points, closed, width, alignment);
    return [points.map(d), closed, d(width), d(alignment), v.map(d), i];
  });
  return fixture(AREA, 'lines', 'pixi.js buildLine (buildContextBatches)', out);
}

export function dump(): Fixture[] {
  return [cones(), goal(), flames(), arrow(), outer(), lines()];
}
