/**
 * The effects' fixtures (godot/src/entities/effects/*.gd; godot/tests/unit/test_effects.gd), computed in the harness's
 * Chromium with the real src/entities/effects/ on the booted game (its textures, its pixel font: real PIXI, no mocks).
 * Each case is a script of ops replayed by Godot, with what shows after each op. Math.random is the harness's stream
 * seeded per case (`seeded`) and counted (`draws`: SvRandom.draws in Godot). `ground` is 'flat' (FLAT_GROUND) or 'curve'
 * (CURVE below: an exact drop, x * x / 1024 + y * y / 512, the same expression in Godot). DT is 1 / 60.
 * - `particles`: cases { name, seed, ground, ops, states }: ops ["burst", x, y, options] (the TS BurstOptions as
 *   written, undefined keys left out), ["update", dt], ["clear"]; states[k] after ops[k]: [draws, children, pooled,
 *   order (each child's index in `live`), rows], a row a live particle [x, y, vx, vy, gravity, drag, life, maxLife,
 *   fade, spin, position x, position y, alpha, visible, tint, texture key, raw x, raw y] (raw: the values rounded into
 *   the position, p.x and p.y + drop).
 * - `popups`: cases { name, ground, ops, states } over two Popups, "a" and "b" (b.keepClearOf = a, as GameFx's voices
 *   and popups): ops ["icon", who, key, x, y, scale, life, vy, tag | null, groundY | null, keep], ["text", who, str, x, y,
 *   style (the TS PixelTextStyle's keys), life, vy, keep, groundY | null], ["update", who, dt], ["keepIn", who, [x, y,
 *   w, h] | null], ["keepClear", who, [[x, y, w, h], ...] | null], ["clear", who]; states[k] after ops[k]: for a then
 *   b, [children, order, rows, placed, pools], a row [what (the icon's key or the text), x, y, vy, life, maxLife, scale,
 *   pop, keep, sx, sy, gy, tag ("" for none), position x, y, scale x, visible, alpha, width, height, size w, size h],
 *   `placed` the kept boxes [x, y, w, h], `pools` the text pool's [key, length] in the Map's order.
 * - `rings`: RingLayer, cases { name, ops, states }: ops ["add", x, y, radius, t, dur, color], ["update", dt]; states
 *   after each op: [rings [t, ...] in order, gfx].
 * - `waves`: BarkWaves, cases { name, ground, ops, states }: ops ["spawn", dir, sx, sy, ex, ey], ["update", dt]; states:
 *   [children, rows [t, life, ox, oy, dx, dy, visible, position x, y, scale x, alpha, tint, wave variant]].
 * - `bubble`: DigestionBubble, cases { name, ground, steps: [[w, gx, gy, time]], states: [[visible, x, y, scale]] }.
 * - `hide`: HideMarker, cases { name, ground, steps: [[dt, spot [x, y] | null, on]], states: [[timer, pulses [[x, y,
 *   t]], gfx]] }.
 * - `magnet`: MagnetRings, cases { name, balls [[gx, gy, age]], player [gx, gy], times, gfx (one a time) }.
 * - `exit`: ExitMarker on LEVEL_1's map with a host (world { decalLayer, fxLayer, curve }, map, addEntity): cases
 *   { name, ground, ring [x, y, decal index, fx index], landmark [[variant, gx, gy, depthBias, fadeable, position x, y,
 *   added index]], label [text, color, outline, glow, origin pivot x, y], frames [[time, ring alpha, label x, label
 *   y]] }.
 * - `forage`: forageFx's treatFx and poopFx, cases { name, seed, ops: ["treat", x, y] | ["poop", x, y, surface] |
 *   ["update", dt], states: [draws, particles state, popups state] } (the states as above).
 * - `ellipse`: PIXI's buildCircle for an Ellipse (what RingLayer.EllipseGraphics.ellipse_points ports): [[x, y, rx, ry,
 *   [points...]]].
 * A gfx is the Graphics' instructions [action, color, alpha, width (strokes) or null, shapes], a shape ["ellipse", x, y,
 * halfWidth, halfHeight] (or touch.dump.ts's rect, circle, poly), read from PIXI's GraphicsContext.
 */
import { Container, Ellipse, buildCircle, type Graphics, type Sprite } from 'pixi.js';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { textures } from '../../../src/core/assets';
import { exitLandmarkVariant } from '../../../src/core/assets/environmentLandmarks';
import { spriteName, type SpriteKey } from '../../../src/core/assets/manifest';
import { DIRS8, type Dir8 } from '../../../src/core/math/projection';
import { FLAT_GROUND, type CurvedGround } from '../../../src/core/math/curve';
import type { Rect } from '../../../src/core/math/depth';
import type { PixelText, PixelTextStyle } from '../../../src/core/render/text/pixelText';
import { Ball } from '../../../src/entities/critters';
import { BarkWaves } from '../../../src/entities/effects/barkWaves';
import { DigestionBubble } from '../../../src/entities/effects/digestionBubble';
import { ExitMarker } from '../../../src/entities/effects/exitMarker';
import { poopFx, treatFx } from '../../../src/entities/effects/forageFx';
import { HideMarker } from '../../../src/entities/effects/hideMarker';
import { MagnetRings } from '../../../src/entities/effects/magnetRings';
import { Particles, type BurstOptions } from '../../../src/entities/effects/particles';
import { Popups } from '../../../src/entities/effects/popups';
import { RingLayer } from '../../../src/entities/effects/ringLayer';
import type { Entity } from '../../../src/entities/entity';
import type { PropEntity } from '../../../src/entities/prop';
import type { Zampano } from '../../../src/entities/zampano';
import { loadLevel } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import type { PoopSurface } from '../../../src/systems/world/tiles';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'effects';
const DT = 1 / 60;
const SRC = (f: string) => `src/entities/effects/${f}.ts`;

/** The curved ground of the cases (exact: the same expression in Godot). */
const CURVE: CurvedGround = { dropAt: (x: number, y: number) => (x * x) / 1024 + (y * y) / 512 };
const groundOf = (g: 'flat' | 'curve'): CurvedGround => (g === 'curve' ? CURVE : FLAT_GROUND);

/** Runs `fn` with Math.random seeded (`seeded`) and counted: `draws()` is the number of draws so far. */
function counted<T>(seed: number, fn: (draws: () => number) => T): T {
  return seeded(seed, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    try {
      return fn(() => n);
    } finally {
      Math.random = inner;
    }
  });
}

// --- Graphics --------------------------------------------------------------------------------------------------------

type Instr = {
  action: string;
  data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } } };
};

/** A Graphics' contents as the fixture writes them (see the header). */
function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; width: number; height: number; radius: number; halfWidth: number; halfHeight: number; points: number[]; closePath?: boolean };
      if (s.type === 'ellipse') return ['ellipse', d(s.x), d(s.y), d(s.halfWidth), d(s.halfHeight)];
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'circle') return ['circle', d(s.x), d(s.y), d(s.radius)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      throw new Error(`effects dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), ins.action === 'stroke' ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

// --- Particles -------------------------------------------------------------------------------------------------------

type Particle = { sprite: Sprite; x: number; y: number; vx: number; vy: number; gravity: number; drag: number; life: number; maxLife: number; fade: boolean; spin: number };
/** Particles' private members, read by the dump (an intersection with the class's private names would be `never`). */
type ParticlesInside = { live: Particle[]; pool: Sprite[] };

const PARTICLE_KEYS: SpriteKey[] = ['tri', 'cross', 'ring', 'pixel', 'sparkle', 'coin'];

function texKey(sprite: Sprite, keys: readonly SpriteKey[]): string {
  for (const k of keys) if (textures.get(spriteName(k)) === sprite.texture) return k;
  throw new Error('effects dump: a texture not among the keys');
}

function particlesState(p: Particles, draws: number): unknown[] {
  const inside = p as unknown as ParticlesInside;
  const ground = p.ground;
  const rows = inside.live.map((q) => [
    d(q.x), d(q.y), d(q.vx), d(q.vy), d(q.gravity), d(q.drag), d(q.life), d(q.maxLife), q.fade, d(q.spin),
    d(q.sprite.position.x), d(q.sprite.position.y), d(q.sprite.alpha), q.sprite.visible, q.sprite.tint,
    texKey(q.sprite, PARTICLE_KEYS), d(q.x), d(q.y + ground.dropAt(q.x, q.y)),
  ]);
  const order = p.children.map((c) => inside.live.findIndex((q) => q.sprite === c));
  return [draws, p.children.length, inside.pool.length, order, rows];
}

type POp = ['burst', number, number, BurstOptions] | ['update', number] | ['clear'];

interface ParticlesCase {
  name: string;
  seed: number;
  ground: 'flat' | 'curve';
  ops: POp[];
}

const ups = (n: number, dt = DT): POp[] => Array.from({ length: n }, () => ['update', dt] as POp);

const TREAT: BurstOptions = { count: 14, textures: ['tri', 'cross', 'ring', 'pixel'], colors: [0xff9a1f, 0xb040ff, 0x6ad8ff, 0xff4fa8, 0xffe23a], speed: [40, 90], life: [0.5, 0.9], drag: 3, spread: 6 };
const DIRT: BurstOptions = { count: 10, textures: ['pixel'], colors: [0x6e4a1c, 0x8f6a30, 0x4a2e0e], speed: [20, 50], life: [0.4, 0.7], gravity: 120, angle: [-Math.PI * 0.95, -Math.PI * 0.05] };
const COINS: BurstOptions = { count: 8, textures: ['coin'], colors: [0xffffff], speed: [40, 80], life: [0.5, 0.8], gravity: 160, angle: [-Math.PI * 0.9, -Math.PI * 0.1], fade: true };
const DUST: BurstOptions = { count: 1, textures: ['pixel'], colors: [0xe8dcc0, 0xc8b894], speed: [5, 15], life: [0.25, 0.4], gravity: -20, drag: 4 };
const SPARKS: BurstOptions = { count: 6, textures: ['sparkle', 'cross'], colors: [0xffffff, 0x3ff0ff], speed: [30, 60], life: [0.25, 0.45], drag: 4 };
const STILL: BurstOptions = { count: 5, textures: ['ring', 'sparkle', 'tri'], colors: [0x8fd0ff, 0x3b8cff], speed: [0, 0], life: [1.2, 1.2], fade: false, spread: 9.5 };

const PARTICLE_CASES: ParticlesCase[] = [
  { name: 'treat', seed: 701, ground: 'flat', ops: [['burst', 100.5, 200.25, TREAT], ...ups(60)] },
  { name: 'dirt on the curve', seed: 702, ground: 'curve', ops: [['burst', -37.75, 61.5, DIRT], ...ups(20), ['burst', 12, -8, COINS], ...ups(50)] },
  {
    name: 'pooled',
    seed: 703,
    ground: 'flat',
    ops: [
      ['burst', 10, 20, SPARKS], ...ups(20), ['burst', 11, 21, DUST], ['burst', 30.25, 40.5, TREAT], ...ups(10),
      ['burst', -5, 5, STILL], ...ups(25), ['clear'], ['burst', 0.5, 0.5, SPARKS], ['burst', 3, 4, DUST], ...ups(30),
    ],
  },
  {
    name: 'uneven steps',
    seed: 704,
    ground: 'curve',
    ops: [['burst', 64, 32, STILL], ['burst', 64, 32, COINS], ['update', 0.05], ['update', 0.3], ['update', 0.013], ['update', 0.25], ['update', 0.2], ['update', 0.017], ['update', 0.4], ['update', 0.1]],
  },
  // A life that is NaN (never <= 0, t NaN): the flicker's `NaN % 2` is falsy in JS, so the alpha is 0.2.
  { name: 'no life', seed: 705, ground: 'flat', ops: [['burst', 5, 5, { count: 2, textures: ['pixel'], colors: [0xffffff], speed: [10, 20], life: [Number.NaN, Number.NaN] }], ...ups(3)] },
];

function particlesCase(c: ParticlesCase): unknown {
  return counted(c.seed, (draws) => {
    const p = new Particles();
    p.ground = groundOf(c.ground);
    const states: unknown[] = [];
    for (const op of c.ops) {
      if (op[0] === 'burst') p.burst(op[1], op[2], op[3]);
      else if (op[0] === 'update') p.update(op[1]);
      else p.clear();
      states.push(particlesState(p, draws()));
    }
    p.destroy({ children: true });
    return { name: c.name, seed: c.seed, ground: c.ground, ops: enc(c.ops), states };
  });
}

// --- Popups ----------------------------------------------------------------------------------------------------------

type PopupRec = {
  obj: Container & { width: number; height: number };
  x: number; y: number; vy: number; life: number; maxLife: number; scale: number; pop: boolean; keep: boolean;
  sx: number; sy: number; size: () => { w: number; h: number }; tag?: string; gy: number;
};
/** Popups' private members, read by the dump (as ParticlesInside). */
type PopupsInside = { live: PopupRec[]; placed: Rect[]; textPool: Map<string, PixelText[]> };

const ICON_KEYS: SpriteKey[] = ['treat', 'poop', 'rainbow', 'ball'];

function popupWhat(p: PopupRec): string {
  const content = (p.obj as unknown as { content?: { text: string }[] }).content;
  if (content) return content.map((s) => s.text).join('');
  return texKey(p.obj as unknown as Sprite, ICON_KEYS);
}

const rect = (r: Rect): unknown[] => [d(r.x), d(r.y), d(r.w), d(r.h)];

function popupsState(p: Popups): unknown[] {
  const inside = p as unknown as PopupsInside;
  const rows = inside.live.map((q) => {
    const sz = q.size();
    return [
      popupWhat(q), d(q.x), d(q.y), d(q.vy), d(q.life), d(q.maxLife), d(q.scale), q.pop, q.keep, d(q.sx), d(q.sy), d(q.gy),
      q.tag ?? '', d(q.obj.position.x), d(q.obj.position.y), d(q.obj.scale.x), q.obj.visible, d(q.obj.alpha), d(q.obj.width),
      d(q.obj.height), d(sz.w), d(sz.h),
    ];
  });
  const order = p.children.map((c) => inside.live.findIndex((q) => q.obj === c));
  const pools = [...inside.textPool.entries()].map(([k, v]) => [k, v.length]);
  return [p.children.length, order, rows, inside.placed.map(rect), pools];
}

type Who = 'a' | 'b';
type QOp =
  | ['icon', Who, SpriteKey, number, number, number, number, number, string | null, number | null, boolean]
  | ['text', Who, string, number, number, Partial<PixelTextStyle>, number, number, boolean, number | null]
  | ['update', Who, number]
  | ['keepIn', Who, [number, number, number, number] | null]
  | ['keepClear', Who, [number, number, number, number][] | null]
  | ['clear', Who];

interface PopupsCase {
  name: string;
  ground: 'flat' | 'curve';
  ops: QOp[];
}

/** `n` steps of both, a then b (GameFx updates the voices first). */
const both = (n: number, dt = DT): QOp[] => {
  const out: QOp[] = [];
  for (let k = 0; k < n; k++) out.push(['update', 'a', dt], ['update', 'b', dt]);
  return out;
};
const onlyB = (n: number, dt = DT): QOp[] => Array.from({ length: n }, () => ['update', 'b', dt] as QOp);

const ORANGE = '#ff9a1f';
const VIEW: [number, number, number, number] = [6, 60, 418, 140];

const POPUP_CASES: PopupsCase[] = [
  {
    name: 'icons and texts',
    ground: 'flat',
    ops: [
      ['icon', 'b', 'treat', 100, 80, 3, 1.1, -10, 'treat', 106, false],
      ['text', 'b', 'WOOF!', 100.5, 60.25, { color: '#ffffff', glow: '#3ff0ff', glowAlpha: 0.5 }, 0.5, -30, false, 120],
      ...onlyB(10),
      ['icon', 'b', 'treat', 140, 90, 3, 1.1, -10, 'treat', 116, false],
      ['icon', 'b', 'rainbow', 120, 70, 2, 1.1, -10, null, 100, false],
      ['text', 'b', 'SCORE +10', 90, 40, { color: '#3ff0ff', glow: 'self', glowAlpha: 0.3 }, 0.9, -22, false, 102],
      ['text', 'b', '!!', 70, 50, { color: '#ffffff', glow: 'self', scale: 2 }, 1.3, -18, false, null],
      ...onlyB(40),
      ['text', 'b', 'WOOF!', 30, 30, { color: '#ffffff', glow: '#3ff0ff', glowAlpha: 0.5 }, 0.5, -30, false, null],
      ...onlyB(40),
      ['icon', 'b', 'poop', 60, 60, 2, 1.1, -8, null, null, false],
      ['clear', 'b'],
      ['text', 'b', 'SCORE +10', 91, 41, { color: '#3ff0ff', glow: 'self', glowAlpha: 0.3 }, 0.9, -22, false, 103],
      ...onlyB(60),
    ],
  },
  {
    name: 'the pool keeps four',
    ground: 'flat',
    ops: [
      ...Array.from({ length: 6 }, (_v, k) => ['text', 'b', 'OUCH!', 10 + k * 7, 50, { color: '#ff3b3b', glow: 'self' }, 0.8, -16, false, null] as QOp),
      ['text', 'b', 'OUCH!', 10, 50, { color: '#ff3b3b', glow: 'self', outline: '#202020' }, 0.8, -16, false, null],
      ...onlyB(50),
      ...Array.from({ length: 5 }, (_v, k) => ['text', 'b', 'OUCH!', 200 - k * 3, 70, { color: '#ff3b3b', glow: 'self' }, 0.4 + k * 0.1, -16, false, null] as QOp),
      ...onlyB(60),
    ],
  },
  {
    name: 'kept upright',
    ground: 'curve',
    ops: [
      ['keepIn', 'b', [0, 40, 120, 200]],
      ['text', 'b', 'POLLUTION SURGE!', 300, 50, { color: ORANGE, glow: 'self' }, 1.2, -10, true, 80],
      ['text', 'b', 'EMPTY!', -40, 10, { color: ORANGE, glow: 'self' }, 0.8, -14, true, 50],
      ['icon', 'b', 'ball', 115.5, 300, 3, 1.1, -10, null, 320, true],
      ['icon', 'b', 'ball', 2, 30, 3, 1.1, -10, null, null, true],
      ['text', 'b', 'DISTRACTED! +4s', 60, 100, { color: ORANGE, glow: 'self' }, 1.4, -10, false, 130],
      ...onlyB(30),
      ['keepIn', 'b', [-20.5, 10.25, 90, 60]],
      ...onlyB(20),
      ['keepIn', 'b', null],
      ...onlyB(40),
    ],
  },
  {
    name: 'kept sideways, clear of the voices',
    ground: 'flat',
    ops: [
      ['keepIn', 'a', VIEW],
      ['keepIn', 'b', VIEW],
      ['keepClear', 'a', [[6, 150, 90, 50], [334, 140, 90, 60]]],
      ['keepClear', 'b', [[6, 150, 90, 50], [334, 140, 90, 60]]],
      ['text', 'a', "HE'S COMING!", 200, 120, { color: '#ffffff', glow: 'self', glowAlpha: 0.2, align: 'center', maxWidth: 150 }, 1.6, -12, true, 120],
      ['text', 'a', 'OI, BALL OF FLUFF!', 10, 190, { color: ORANGE, glow: 'self', glowAlpha: 0.6, align: 'center', maxWidth: 150 }, 1.3, -12, true, 190],
      ['text', 'b', 'POLLUTION SURGE!', 210, 122, { color: ORANGE, glow: 'self' }, 1.2, 0, true, null],
      ['icon', 'b', 'ball', 50, 180, 3, 1.1, -10, null, 200, true],
      ['text', 'b', 'DISTRACTED! +4s', 50, 158, { color: ORANGE, glow: 'self' }, 1.4, -10, true, 200],
      ['text', 'b', 'OUCH!', 380, 100, { color: '#ff3b3b', glow: 'self' }, 0.8, -16, false, null],
      ...both(30),
      ['keepClear', 'a', []],
      ...both(20),
      ['clear', 'a'],
      ...both(10),
      ['keepClear', 'b', null],
      ...both(30),
    ],
  },
];

function popupsCase(c: PopupsCase): unknown {
  const a = new Popups();
  const b = new Popups();
  b.keepClearOf = a;
  a.ground = groundOf(c.ground);
  b.ground = groundOf(c.ground);
  const states: unknown[] = [];
  const toRect = (r: [number, number, number, number]): Rect => ({ x: r[0], y: r[1], w: r[2], h: r[3] });
  for (const op of c.ops) {
    const p = op[1] === 'a' ? a : b;
    switch (op[0]) {
      case 'icon':
        p.icon(op[2], op[3], op[4], op[5], op[6], op[7], op[8] ?? undefined, op[9] ?? undefined, op[10]);
        break;
      case 'text':
        p.text(op[2], op[3], op[4], op[5], op[6], op[7], op[8], op[9] ?? undefined);
        break;
      case 'update':
        p.update(op[2]);
        break;
      case 'keepIn':
        p.keepIn = op[2] ? toRect(op[2]) : null;
        break;
      case 'keepClear':
        p.keepClear = op[2] ? op[2].map(toRect) : null;
        break;
      case 'clear':
        p.clear();
        break;
    }
    states.push([popupsState(a), popupsState(b)]);
  }
  a.destroy();
  b.destroy();
  return { name: c.name, ground: c.ground, ops: enc(c.ops), states };
}

// --- RingLayer -------------------------------------------------------------------------------------------------------

type ROp = ['add', number, number, number, number, number, number] | ['update', number];

function rings(): Fixture {
  const cases: { name: string; ops: ROp[] }[] = [
    {
      name: 'pee and marking',
      ops: [
        ['add', 100.5, 50.25, 2.2, 0, 0.9, 0xfff36a], ['add', 100.5, 50.25, 2.2 * 0.6, -0.15, 0.8, 0x7aff4a],
        ...Array.from({ length: 20 }, () => ['update', DT] as ROp),
        ['add', -33.5, 12.5, 1.6, 0, 0.7, 0xfff36a],
        ...Array.from({ length: 45 }, () => ['update', DT] as ROp),
      ],
    },
    {
      name: 'surge and tiny',
      ops: [
        ['add', 7.4999, -3.5, 3.25, 0, 0.9, 0x8f6a30], ['add', 0, 0, 0.01, 0, 0.5, 0xffffff], ['add', 10, 10, 1, -0.5, 0.3, 0x123456],
        ['update', 0.2], ['update', 0.25], ['update', 0.1], ['update', 0.3], ['update', 0.05], ['update', 0.2],
      ],
    },
  ];
  const out = cases.map((c) => {
    const layer = new RingLayer();
    const inside = layer as unknown as { rings: { t: number }[]; ringG: Graphics };
    const states = c.ops.map((op) => {
      if (op[0] === 'add') layer.add({ x: op[1], y: op[2], radius: op[3], t: op[4], dur: op[5], color: op[6] });
      else layer.update(op[1]);
      return [inside.rings.map((r) => d(r.t)), gfxOf(inside.ringG)];
    });
    layer.destroy({ children: true });
    return { name: c.name, ops: enc(c.ops), states };
  });
  return fixture(AREA, 'rings', SRC('ringLayer'), out);
}

// --- BarkWaves -------------------------------------------------------------------------------------------------------

type WOp = ['spawn', Dir8, number, number, number, number] | ['update', number];
type Wave = { sprite: Sprite; ox: number; oy: number; dx: number; dy: number; t: number; life: number };

function waves(): Fixture {
  const cases: { name: string; ground: 'flat' | 'curve'; ops: WOp[] }[] = [];
  for (const [k, dir] of DIRS8.entries()) {
    const a = (k * Math.PI) / 4;
    const ops: WOp[] = [['spawn', dir, 40 + k * 3.25, 80.5 - k, 40 + Math.cos(a) * 64, 80 + Math.sin(a) * 32]];
    for (let s = 0; s < 32; s++) {
      ops.push(['update', DT]);
      if (k === 3 && s === 9) ops.push(['spawn', 'W', 0, 0, -48.5, 12.25]);
    }
    cases.push({ name: dir, ground: k % 2 ? 'curve' : 'flat', ops });
  }
  cases.push({ name: 'uneven', ground: 'curve', ops: [['spawn', 'SE', 3, 4, 50, 30], ['update', 0.05], ['update', 0.1], ['update', 0.2], ['update', 0.07], ['update', 0.3]] });
  const out = cases.map((c) => {
    const w = new BarkWaves();
    w.ground = groundOf(c.ground);
    const list = (w as unknown as { waves: Wave[] }).waves;
    const variant = (s: Sprite): number => {
      for (let v = 0; v < 8; v++) if (textures.get(spriteName('wave', v)) === s.texture) return v;
      throw new Error('effects dump: a wave texture');
    };
    const states = c.ops.map((op) => {
      if (op[0] === 'spawn') w.spawn(op[1], { x: op[2], y: op[3] }, { x: op[4], y: op[5] });
      else w.update(op[1]);
      return [w.children.length, list.map((v) => [d(v.t), d(v.life), d(v.ox), d(v.oy), d(v.dx), d(v.dy), v.sprite.visible, d(v.sprite.position.x), d(v.sprite.position.y), d(v.sprite.scale.x), d(v.sprite.alpha), v.sprite.tint, variant(v.sprite)])];
    });
    w.destroy({ children: true });
    return { name: c.name, ground: c.ground, ops: enc(c.ops), states };
  });
  return fixture(AREA, 'waves', SRC('barkWaves'), out);
}

// --- DigestionBubble -------------------------------------------------------------------------------------------------

function bubble(): Fixture {
  const cases = (['flat', 'curve'] as const).map((ground) => {
    const steps: number[][] = [];
    let time = 0;
    for (let k = 0; k < 150; k++) {
      time += DT;
      const w = k < 10 ? -1 : k < 70 ? (k - 10) / 60 : k < 100 ? 1 + (k - 70) / 30 : k < 110 ? -0.5 : 0.25;
      steps.push([w, 30.5 + k * 0.07, 40.25 - k * 0.03, time]);
    }
    steps.push([0.5, 3, 4, 1.0625], [0.5, 3, 4, 1.125], [2, -10, 5, 123.4567], [Number.NaN, 0, 0, 2]);
    const b = new DigestionBubble();
    b.ground = groundOf(ground);
    const sprite = (b as unknown as { bubble: Sprite }).bubble;
    const states = steps.map(([w, gx, gy, t]) => {
      b.update(w!, { gx, gy } as Zampano, t!);
      return [sprite.visible, d(sprite.position.x), d(sprite.position.y), d(sprite.scale.x)];
    });
    b.destroy({ children: true });
    return { name: ground, ground, steps: enc(steps), states };
  });
  return fixture(AREA, 'bubble', SRC('digestionBubble'), cases);
}

// --- HideMarker ------------------------------------------------------------------------------------------------------

function hide(): Fixture {
  const cases = (['flat', 'curve'] as const).map((ground) => {
    const steps: [number, [number, number] | null, boolean][] = [];
    for (let k = 0; k < 80; k++) steps.push([DT, [62.5, 40.5], true]);
    for (let k = 0; k < 20; k++) steps.push([DT, [62.5, 40.5], false]);
    for (let k = 0; k < 40; k++) steps.push([DT, [3.25, 7.75], true]);
    for (let k = 0; k < 10; k++) steps.push([DT, null, true]);
    steps.push([0.5, [10, 11], true], [0.3, [10, 11], true], [0.2, [10, 11], true], [0.45, [10, 11], true], [0.7, null, false]);
    const m = new HideMarker();
    m.ground = groundOf(ground);
    const inside = m as unknown as { g: Graphics; pulses: { x: number; y: number; t: number }[]; timer: number };
    const states = steps.map(([dt, spot, on]) => {
      m.update(dt, spot ? { x: spot[0], y: spot[1] } : null, on);
      return [d(inside.timer), inside.pulses.map((p) => [d(p.x), d(p.y), d(p.t)]), gfxOf(inside.g)];
    });
    m.destroy({ children: true });
    return { name: ground, ground, steps: enc(steps), states };
  });
  return fixture(AREA, 'hide', SRC('hideMarker'), cases);
}

// --- MagnetRings -----------------------------------------------------------------------------------------------------

function magnet(): Fixture {
  const setups: { name: string; balls: [number, number, number][]; player: [number, number] }[] = [
    { name: 'near and far', balls: [[10, 10, 0], [12.5, 11.25, 3.5], [17, 10, 1], [10, 16.47, 21.9], [10, 16.49, 2], [9, 9, 22.5]], player: [10, 10] },
    { name: 'one', balls: [[40.75, 33.5, 10]], player: [38.5, 35] },
    { name: 'none', balls: [], player: [0, 0] },
  ];
  const times: number[] = [];
  for (let k = 0; k <= 40; k++) times.push(k * 0.0625);
  times.push(0.625, 1.25, 1.875, 3.1, 7.77, 100.03);
  const cases = setups.map((s) => {
    const rings = new MagnetRings();
    const balls = s.balls.map(([gx, gy, age]) => {
      const b = new Ball(gx, gy);
      b.age = age;
      return b;
    });
    const player = { gx: s.player[0], gy: s.player[1] } as Zampano;
    const gfx = times.map((t) => {
      rings.draw(balls, player, t);
      return gfxOf((rings as unknown as { magnetG: Graphics }).magnetG);
    });
    for (const b of balls) b.destroy();
    rings.destroy({ children: true });
    return { name: s.name, balls: enc(s.balls), player: enc(s.player), times: enc(times), gfx };
  });
  return fixture(AREA, 'magnet', SRC('magnetRings'), cases);
}

// --- ExitMarker ------------------------------------------------------------------------------------------------------

function exit(): Fixture {
  const cases = (['flat', 'curve'] as const).map((ground) => {
    const map = new GameMap(loadLevel(LEVEL_1));
    const decalLayer = new Container();
    const fxLayer = new Container();
    // Something there already: the ring and the label go after it.
    decalLayer.addChild(new Container());
    fxLayer.addChild(new Container(), new Container());
    const added: Entity[] = [];
    const marker = new ExitMarker({ world: { decalLayer, fxLayer, curve: groundOf(ground) }, map, addEntity: (e) => void added.push(e) });
    const ringSprite = (marker.ring as unknown as { ring: Sprite }).ring;
    if (ringSprite.texture !== textures.get('exitRing_0')) throw new Error('effects dump: the exit ring texture');
    const landmark = marker.landmark.map((p: PropEntity, k) => {
      const v = exitLandmarkVariant('park', 'NW', k === 0 ? 'back' : 'front');
      if (p.sprite.texture !== textures.get(spriteName('exitLandmark', v))) throw new Error('effects dump: a landmark texture');
      return [v, d(p.gx), d(p.gy), d(p.depthBias), p.fadeable, d(p.position.x), d(p.position.y), added.indexOf(p)];
    });
    const text = (marker.label as unknown as { text: PixelText }).text;
    const content = (text as unknown as { content: { text: string }[] }).content.map((s) => s.text).join('');
    const frames: unknown[] = [];
    for (let k = 0; k < 90; k++) {
      const t = k * 0.07 + (ground === 'curve' ? 0.013 : 0);
      marker.render(t);
      frames.push([d(t), d(ringSprite.alpha), d(text.position.x), d(text.position.y)]);
    }
    const out = {
      name: ground,
      ground,
      ring: [d(ringSprite.position.x), d(ringSprite.position.y), decalLayer.children.indexOf(marker.ring), fxLayer.children.indexOf(marker.label)],
      landmark,
      label: [content, text.style.color, text.style.outline, text.style.glow, d(text.pivot.x), d(text.pivot.y)],
      frames,
    };
    for (const e of added) e.destroy();
    decalLayer.destroy({ children: true });
    fxLayer.destroy({ children: true });
    return out;
  });
  return fixture(AREA, 'exit', SRC('exitMarker') + ', src/entities/prop.ts', cases);
}

// --- forageFx --------------------------------------------------------------------------------------------------------

type FOp = ['treat', number, number] | ['poop', number, number, PoopSurface] | ['update', number];

function forage(): Fixture {
  const cases: { name: string; seed: number; ops: FOp[] }[] = [
    { name: 'treats', seed: 801, ops: [['treat', 60.5, 70.5], ['update', DT], ['update', DT], ['treat', 61.25, 70.5], ...Array.from({ length: 70 }, () => ['update', DT] as FOp)] },
    {
      name: 'poops',
      seed: 802,
      ops: [
        ['poop', 30.5, 40.5, 'low'], ['update', DT], ['poop', 31.5, 40.5, 'medium'], ['update', DT], ['poop', 32.5, 41.5, 'heavy'],
        ['treat', 33, 42], ...Array.from({ length: 80 }, () => ['update', DT] as FOp),
      ],
    },
  ];
  const out = cases.map((c) =>
    counted(c.seed, (draws) => {
      const popups = new Popups();
      const particles = new Particles();
      const states = c.ops.map((op) => {
        if (op[0] === 'treat') treatFx(popups, particles, op[1], op[2]);
        else if (op[0] === 'poop') poopFx(popups, particles, op[1], op[2], op[3]);
        else {
          particles.update(op[1]);
          popups.update(op[1]);
        }
        return [draws(), particlesState(particles, draws()), popupsState(popups)];
      });
      popups.destroy();
      particles.destroy({ children: true });
      return { name: c.name, seed: c.seed, ops: enc(c.ops), states };
    }),
  );
  return fixture(AREA, 'forage', SRC('forageFx'), out);
}

// --- PIXI's ellipse points -------------------------------------------------------------------------------------------

function ellipse(): Fixture {
  const list: [number, number, number, number][] = [
    [0, 0, 1, 1], [10, 20, 1, 1], [100, 50, 49.78, 24.89], [-3.5, 7.25, 3.125, 1.0625], [0.5, 0.5, 81.4587, 40.72935],
    [7, 7, 22.627416997969522, 11.313708498984761], [1, 2, 0.4, 0.3], [-40, -60, 140, 2], [0, 0, 0, 5], [0, 0, 5, -1],
  ];
  for (let k = 1; k <= 12; k++) list.push([k * 3.3, -k * 1.7, 1.1 * 16 * Math.SQRT2 * (k / 12), 1.1 * 8 * Math.SQRT2 * (k / 12)]);
  const cases = list.map(([x, y, rx, ry]) => {
    const points: number[] = [];
    const built = buildCircle.build(new Ellipse(x, y, rx, ry), points);
    return [d(x), d(y), d(rx), d(ry), built, points.map(d)];
  });
  return fixture(AREA, 'ellipse', 'pixi.js buildCircle (an Ellipse)', cases);
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'particles', SRC('particles'), PARTICLE_CASES.map(particlesCase)),
    fixture(AREA, 'popups', SRC('popups') + ', src/core/math/keptPlace.ts', POPUP_CASES.map(popupsCase)),
    rings(),
    waves(),
    bubble(),
    hide(),
    magnet(),
    exit(),
    forage(),
    ellipse(),
  ];
}
