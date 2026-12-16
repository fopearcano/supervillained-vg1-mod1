/**
 * The critters' and items' fixtures (godot/src/entities/critters.gd, items.gd; godot/tests/unit/test_critters.gd,
 * test_items.gd), computed in the harness's Chromium with the real src/entities/critters.ts and items.ts on the booted
 * game (its textures registered), on LEVEL_1's map loaded as the Green Zone loads it and on SMALL, a small open map
 * parsed with parseAsciiMap (rows in the fixture). Math.random is the harness's stream seeded per case (`seeded`), with
 * a counter of its draws (`draws`, what SvRandom.draws counts in Godot). Each step is made as the walk makes it:
 * savePrev(), the case's events, the critter's step (or update), then sync(alpha) with alpha = (k % 5) / 4.
 * - `cat`: cases { map, start, tint, age (set before the first step), events [[step, 'startle']], steps }, each step
 *   [px, py (the point it flees from: a chaser moving towards it, or standing), returned, gx, gy, z, fade, state, age,
 *   stateTime, think, dir x, dir y, caught, anim, animator dir, animator time, frame, tint, position x, y, alpha,
 *   draws]. The cases: chased on LEVEL_1 (idle, alerted, fleeing, relaxing when far), startled twice with the point far
 *   (the hop, then fleeing), cornered on SMALL, and leaving (age set near CAT.LIFETIME: the fade and the despawn, a
 *   startle refused while it leaves); a case ends when step returns false (the walk removes it) or after its steps.
 * - `ball`: cases { map, start, age, events [[step, 'take']], steps }, each step [returned, gx, gy, age, t, sprite y,
 *   fade, taken, position x, y, alpha]: bouncing then taken; past BALL.LIFETIME (the fade, the end).
 * - `pug`: cases { map, start, events [[step, 'hit']] (hit from the point, before the step, as the bark's pending hits),
 *   picks (what pickTarget returned, in order: listed spots, every third the point itself: a chase), steps }, each step
 *   [px, py, returned ('bump' or ''), gx, gy, state, hits, target x, y, retarget, trail, stateTime, kx, ky,
 *   bumpCooldown, lastDir x, y, fade, active, anim, animator dir, time, frame, tint, position x, y, alpha, dirt, health,
 *   draws]. `dirt` is the FNV-1a of the tiles the map marked changed in the step (as map.dump writes them: index i32,
 *   dirt f32, in the Set's order; then `changed` is cleared, as the renderer does), and each case ends with `dirtAll`,
 *   the FNV-1a of the whole dirt field's bytes. The cases: LEVEL_1 (approach, chase, bumps, three barks: stunned,
 *   stunned, fleeing, a bark while fleeing refused, gone), SMALL (walls, the tree, a flee hemmed in) and still on SMALL
 *   (every pick his own spot, `chaseEvery` 0: idle, knocked off it, back, bumped while idle).
 * - `treat`: Treats made with the default phase (one draw each) and with a given phase (none), then updated: [phase,
 *   draws after construction, rows [t, sprite y, position x, y]].
 * - `poop`: piles dropped with dropPile on LEVEL_1 at points of grass, tall grass, a bush and the path (and a pair side
 *   by side): the drop [surface, baseRadius, strength, radius, alpha, dirt, health, depthBias], then each step
 *   [returned, age, tick, radius, sprite alpha, sprite scale, dirt, health, position x, y]; a pile is cleaned at its
 *   case's `cleanAt` and stepped until step returns false.
 * - `hidden`: a HiddenItem('kitPennon') through REVEAL's on/off spans: each step [t, shown, sprite visible, shadow
 *   visible, sprite alpha, shadow alpha, tint].
 */
import { animationFrame } from '../../../src/core/assets/animationTiming';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { Bagnaskiz, Ball, Cat } from '../../../src/entities/critters';
import type { Entity } from '../../../src/entities/entity';
import { dropPile, HiddenItem, type PoopPile, Treat } from '../../../src/entities/items';
import { loadLevel, parseAsciiMap } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { Ground } from '../../../src/systems/world/tiles';
import { d, fixture, fnv1a, seeded, type Fixture } from './_lib';

const AREA = 'critters';
const CRITTERS_SRC = 'src/entities/critters.ts, src/entities/entity.ts, src/systems/greenZone/threatLogic.ts';
const ITEMS_SRC = 'src/entities/items.ts, src/entities/entity.ts';
const DT = 1 / 60;

/** A small open map: a forest border, grass, a tree, a bush, tall grass, a pond and the path to the exit. */
const SMALL = [
  '##############',
  '#S...........#',
  '#............#',
  '#...T....,,,.#',
  '#........,,,.#',
  '#..B.........#',
  '#.....WWW....#',
  '#.....WWW..==#',
  '#..........==#',
  '#....T.....==#',
  '#...........E#',
  '##############',
];

type MapKey = 'level1' | 'small';

function makeMap(key: MapKey): GameMap {
  return new GameMap(key === 'level1' ? loadLevel(LEVEL_1) : parseAsciiMap(SMALL));
}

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

/** Bytes appended little-endian, hashed with fnv1a (map.dump.ts's Bytes, the part used here). */
class Bytes {
  private buf = new Uint8Array(1 << 12);
  private view = new DataView(this.buf.buffer);
  private n = 0;
  private room(k: number): void {
    if (this.n + k <= this.buf.length) return;
    const next = new Uint8Array(Math.max(this.buf.length * 2, this.n + k));
    next.set(this.buf.subarray(0, this.n));
    this.buf = next;
    this.view = new DataView(next.buffer);
  }
  i32(x: number): void {
    this.room(4);
    this.view.setInt32(this.n, x, true);
    this.n += 4;
  }
  f32(x: number): void {
    this.room(4);
    this.view.setFloat32(this.n, x, true);
    this.n += 4;
  }
  hash(): number {
    return fnv1a(this.buf.subarray(0, this.n));
  }
}

/** The tiles the map marked changed since the last call (index, dirt), hashed; then forgotten. */
function changedDirt(map: GameMap): number {
  const b = new Bytes();
  for (const k of map.changed) {
    b.i32(k);
    b.f32(map.dirt[k]!);
  }
  map.changed.clear();
  return b.hash();
}

function dirtAll(map: GameMap): number {
  return fnv1a(new Uint8Array(map.dirt.buffer, map.dirt.byteOffset, map.dirt.byteLength));
}

function alphaAt(k: number): number {
  return (k % 5) / 4;
}

function tintOf(s: { tint: number }): number {
  return s.tint;
}

/** A point moving towards (tx, ty) at `speed` tiles/s on the map (a circle of 0.25), stopping 0.3 short. */
function chase(map: GameMap, p: { x: number; y: number }, tx: number, ty: number, speed: number): void {
  const dx = tx - p.x;
  const dy = ty - p.y;
  const len = Math.hypot(dx, dy);
  if (len <= 0.3 || speed <= 0) return;
  const r = map.moveCircle(p.x, p.y, (dx / len) * speed * DT, (dy / len) * speed * DT, 0.25);
  p.x = r.x;
  p.y = r.y;
}

function mustBeOpen(map: GameMap, what: string, x: number, y: number, r: number): void {
  if (map.circleBlocked(x, y, r)) throw new Error(`critters.dump: ${what} at (${x}, ${y}) is blocked`);
}

// --- cats -------------------------------------------------------------------------------------------------------------

interface CatCase {
  name: string;
  map: MapKey;
  seed: number;
  start: [number, number];
  tint: number;
  age: number;
  /** The point: where it starts, and its speed towards the cat (0: it stands). */
  from: [number, number];
  speed: number;
  events: Array<[number, 'startle']>;
  steps: number;
}

const CAT_CASES: CatCase[] = [
  { name: 'chased', map: 'level1', seed: 501, start: [86.5, 86.5], tint: 0xd8d8d8, age: 0, from: [90.5, 90.5], speed: 3.3, events: [], steps: 700 },
  { name: 'startled', map: 'level1', seed: 502, start: [86.5, 86.5], tint: 0xfff0c0, age: 0, from: [80.5, 92.5], speed: 0, events: [[40, 'startle'], [150, 'startle']], steps: 320 },
  { name: 'cornered', map: 'small', seed: 503, start: [1.6, 1.6], tint: 0xffffff, age: 0, from: [5.5, 5.0], speed: 2.4, events: [], steps: 420 },
  { name: 'leaving', map: 'small', seed: 504, start: [7.0, 5.0], tint: 0xffffff, age: 15, from: [9.5, 5.0], speed: 0, events: [[80, 'startle']], steps: 400 },
];

function catCase(c: CatCase): unknown {
  const map = makeMap(c.map);
  mustBeOpen(map, `${c.name}: the cat`, c.start[0], c.start[1], 0.22);
  const p = { x: c.from[0], y: c.from[1] };
  const rows: unknown[] = [];
  counted(c.seed, (draws) => {
    const cat = new Cat(c.start[0], c.start[1], c.tint);
    cat.age = c.age;
    const inside = cat as unknown as { stateTime: number; think: number; dir: { x: number; y: number } };
    for (let k = 0; k < c.steps; k++) {
      cat.savePrev();
      chase(map, p, cat.gx, cat.gy, c.speed);
      for (const [at, ev] of c.events) if (at === k && ev === 'startle') cat.startle();
      const alive = cat.step(DT, map, p.x, p.y);
      cat.sync(alphaAt(k));
      const a = cat.animator;
      rows.push([
        d(p.x), d(p.y), alive, d(cat.gx), d(cat.gy), d(cat.z), d(cat.fade), cat.state, d(cat.age), d(inside.stateTime),
        d(inside.think), d(inside.dir.x), d(inside.dir.y), cat.caught, a.anim, a.dir, d(a.time),
        animationFrame(a.definition, a.time), tintOf(a.sprite), d(cat.position.x), d(cat.position.y), d(cat.alpha), draws(),
      ]);
      if (!alive) break;
    }
    cat.destroy();
  });
  return { name: c.name, map: c.map, seed: c.seed, start: c.start.map(d), tint: c.tint, age: d(c.age), events: c.events, steps: rows };
}

// --- balls ------------------------------------------------------------------------------------------------------------

interface BallCase {
  name: string;
  map: MapKey;
  start: [number, number];
  age: number;
  events: Array<[number, 'take']>;
  steps: number;
}

const BALL_CASES: BallCase[] = [
  { name: 'taken', map: 'level1', start: [88.5, 88.5], age: 0, events: [[260, 'take']], steps: 400 },
  { name: 'lifetime', map: 'small', start: [5.5, 4.5], age: 21, events: [], steps: 200 },
];

function ballCase(c: BallCase): unknown {
  const rows: unknown[] = [];
  const ball = new Ball(c.start[0], c.start[1]);
  ball.age = c.age;
  const inside = ball as unknown as { t: number };
  for (let k = 0; k < c.steps; k++) {
    ball.savePrev();
    for (const [at, ev] of c.events) if (at === k && ev === 'take') ball.taken = true;
    const alive = ball.step(DT);
    ball.sync(alphaAt(k));
    rows.push([alive, d(ball.gx), d(ball.gy), d(ball.age), d(inside.t), d(ball.sprite.y), d(ball.fade), ball.taken, d(ball.position.x), d(ball.position.y), d(ball.alpha)]);
    if (!alive) break;
  }
  ball.destroy();
  return { name: c.name, map: c.map, start: c.start.map(d), age: d(c.age), events: c.events, steps: rows };
}

// --- Bagnaskiz --------------------------------------------------------------------------------------------------------

interface PugCase {
  name: string;
  map: MapKey;
  seed: number;
  start: [number, number];
  /** The point: where it starts, when it starts to move (step) and its speed towards him. */
  from: [number, number];
  moveFrom: number;
  speed: number;
  /** The spots pickTarget gives in turn (every `chaseEvery`-th pick is the point itself; 0: never). */
  spots: Array<[number, number]>;
  chaseEvery: number;
  events: Array<[number, 'hit']>;
  steps: number;
}

const PUG_CASES: PugCase[] = [
  {
    name: 'level1', map: 'level1', seed: 601, start: [84.5, 84.5], from: [90.5, 90.5], moveFrom: 150, speed: 2.0,
    spots: [[88.5, 86.5], [86.5, 90.5], [91.5, 88.5], [85.5, 87.5]], chaseEvery: 3,
    events: [[420, 'hit'], [470, 'hit'], [540, 'hit'], [560, 'hit']], steps: 900,
  },
  {
    name: 'small', map: 'small', seed: 602, start: [3.5, 8.5], from: [10.5, 2.5], moveFrom: 60, speed: 1.5,
    spots: [[1.5, 1.5], [12.5, 1.5], [5.5, 3.2], [1.5, 10.5], [12.5, 10.5]], chaseEvery: 3,
    events: [[300, 'hit'], [380, 'hit'], [420, 'hit']], steps: 900,
  },
  {
    // Standing still: every pick is his own spot (len 0: no velocity, the idle clip, his facing kept, no move while
    // no knockback is left); a bark from afar knocks him off it, he walks back and idles again; the point comes up to
    // bump him as he idles and barks from close by.
    name: 'still', map: 'small', seed: 603, start: [7.5, 2.5], from: [11.5, 2.5], moveFrom: 200, speed: 1.5,
    spots: [[7.5, 2.5]], chaseEvery: 0,
    events: [[60, 'hit'], [330, 'hit']], steps: 500,
  },
];

function pugCase(c: PugCase): unknown {
  const map = makeMap(c.map);
  mustBeOpen(map, `${c.name}: the pug`, c.start[0], c.start[1], 0.3);
  map.changed.clear();
  const p = { x: c.from[0], y: c.from[1] };
  const rows: unknown[] = [];
  const picks: unknown[] = [];
  let all = 0;
  counted(c.seed, (draws) => {
    const pug = new Bagnaskiz(c.start[0], c.start[1]);
    let n = 0;
    const pick = (): { x: number; y: number } => {
      const s = c.spots[n % c.spots.length]!;
      const t = c.chaseEvery > 0 && n % c.chaseEvery === c.chaseEvery - 1 ? { x: p.x, y: p.y } : { x: s[0], y: s[1] };
      n++;
      picks.push([d(t.x), d(t.y)]);
      return t;
    };
    const inside = pug as unknown as {
      retarget: number; trail: number; stateTime: number; kx: number; ky: number; bumpCooldown: number;
      lastDir: { x: number; y: number };
    };
    for (let k = 0; k < c.steps; k++) {
      pug.savePrev();
      if (k >= c.moveFrom) chase(map, p, pug.gx, pug.gy, c.speed);
      for (const [at, ev] of c.events) if (at === k && ev === 'hit') pug.hit(p.x, p.y);
      const r = pug.step(DT, map, p.x, p.y, pick);
      pug.sync(alphaAt(k));
      const a = pug.animator;
      rows.push([
        d(p.x), d(p.y), r ?? '', d(pug.gx), d(pug.gy), pug.state, d(pug.hits), d(pug.target.x), d(pug.target.y),
        d(inside.retarget), d(inside.trail), d(inside.stateTime), d(inside.kx), d(inside.ky), d(inside.bumpCooldown),
        d(inside.lastDir.x), d(inside.lastDir.y), d(pug.fade), pug.active, a.anim, a.dir, d(a.time),
        animationFrame(a.definition, a.time), tintOf(a.sprite), d(pug.position.x), d(pug.position.y), d(pug.alpha),
        changedDirt(map), d(map.health()), draws(),
      ]);
      if (pug.state === 'gone') break;
    }
    pug.destroy();
    all = dirtAll(map);
  });
  return {
    name: c.name, map: c.map, seed: c.seed, start: c.start.map(d), events: c.events, picks, steps: rows, dirtAll: all,
  };
}

// --- treats -----------------------------------------------------------------------------------------------------------

function treats(): Fixture {
  const cases: unknown[] = [];
  const TREAT_STEPS = 300;
  counted(701, (draws) => {
    const made: Array<[Treat, number]> = [];
    for (const [x, y, phase] of [[88.5, 88.5, null], [3.25, 7.75, null], [10.5, 2.5, 0], [61.2, 40.7, 4.75], [0.5, 0.5, null]] as Array<[number, number, number | null]>) {
      const t = phase === null ? new Treat(x, y) : new Treat(x, y, phase);
      made.push([t, draws()]);
    }
    for (const [t, drawn] of made) {
      const inside = t as unknown as { t: number };
      const rows: unknown[] = [];
      for (let k = 0; k < TREAT_STEPS; k++) {
        t.savePrev();
        t.update(DT);
        t.sync(alphaAt(k));
        rows.push([d(inside.t), d(t.sprite.y), d(t.position.x), d(t.position.y)]);
      }
      cases.push({ start: [d(t.gx), d(t.gy)], phase: d(t.phase), draws: drawn, steps: rows });
      t.destroy();
    }
  });
  return fixture(AREA, 'treat', ITEMS_SRC, cases);
}

// --- poop piles -------------------------------------------------------------------------------------------------------

/** The first tile (by distance from the start, then scan order) whose ground (and prop) is what `want` asks. */
function findTile(map: GameMap, want: (i: number, j: number) => boolean): [number, number] {
  let best: [number, number] | null = null;
  let bestD = Infinity;
  for (let j = 0; j < map.height; j++) {
    for (let i = 0; i < map.width; i++) {
      if (!want(i, j)) continue;
      const dd = Math.hypot(i + 0.5 - map.start.x, j + 0.5 - map.start.y);
      if (dd < bestD) {
        bestD = dd;
        best = [i, j];
      }
    }
  }
  if (!best) throw new Error('critters.dump: no such tile on LEVEL_1');
  return best;
}

interface PoopCase {
  name: string;
  /** Where each pile lands (tile + offset), and the surface it must find there. */
  piles: Array<{ tile: (m: GameMap) => [number, number]; dx: number; dy: number; surface: string }>;
  cleanAt: number;
  steps: number;
}

const plain = (m: GameMap, i: number, j: number) => !m.propAt(i, j);
const POOP_CASES: PoopCase[] = [
  { name: 'grass', piles: [{ tile: (m) => findTile(m, (i, j) => m.groundAt(i, j) === Ground.Grass && plain(m, i, j)), dx: 0.3, dy: 0.6, surface: 'medium' }], cleanAt: 2160, steps: 2400 },
  { name: 'tallGrass', piles: [{ tile: (m) => findTile(m, (i, j) => m.groundAt(i, j) === Ground.TallGrass && plain(m, i, j)), dx: 0.5, dy: 0.5, surface: 'low' }], cleanAt: 400, steps: 600 },
  { name: 'bush', piles: [{ tile: (m) => findTile(m, (i, j) => m.propAt(i, j)?.kind === 'bush'), dx: 0.7, dy: 0.2, surface: 'low' }], cleanAt: 400, steps: 600 },
  { name: 'path', piles: [{ tile: (m) => findTile(m, (i, j) => m.groundAt(i, j) === Ground.Path && plain(m, i, j)), dx: 0.45, dy: 0.55, surface: 'heavy' }], cleanAt: 400, steps: 600 },
  {
    name: 'pair',
    piles: [
      { tile: (m) => findTile(m, (i, j) => m.groundAt(i, j) === Ground.Grass && plain(m, i, j)), dx: 0.3, dy: 0.6, surface: 'medium' },
      { tile: (m) => findTile(m, (i, j) => m.groundAt(i, j) === Ground.Grass && plain(m, i, j)), dx: 1.9, dy: 0.1, surface: '' },
    ],
    cleanAt: 600, steps: 800,
  },
];

function poops(): Fixture {
  const cases: unknown[] = [];
  for (const c of POOP_CASES) {
    const map = new GameMap(loadLevel(LEVEL_1));
    map.changed.clear();
    const entities: Entity[] = [];
    const stage = { map, addEntity: (e: Entity) => entities.push(e) };
    const drops: unknown[] = [];
    const piles: PoopPile[] = [];
    for (const spec of c.piles) {
      const [i, j] = spec.tile(map);
      const x = i + spec.dx;
      const y = j + spec.dy;
      const pile = dropPile(stage, x, y);
      if (spec.surface && pile.surface !== spec.surface) throw new Error(`critters.dump: ${c.name}: ${pile.surface} at (${x}, ${y})`);
      drops.push([d(x), d(y), pile.surface, d(pile.baseRadius), d(pile.strength), d(pile.radius), d(pile.sprite.alpha), changedDirt(map), d(map.health()), d(pile.depthBias)]);
      piles.push(pile);
    }
    if (entities.length !== piles.length) throw new Error('critters.dump: dropPile adds each pile once');
    const rows: unknown[] = [];
    let live = piles.slice();
    for (let k = 0; k < c.steps && live.length > 0; k++) {
      if (k === c.cleanAt) for (const p of live) p.cleaned = true;
      const row: unknown[] = [];
      const next: PoopPile[] = [];
      for (const p of live) {
        p.savePrev();
        const alive = p.step(DT, map);
        p.sync(alphaAt(k));
        const inside = p as unknown as { tick: number };
        row.push([alive, d(p.age), d(inside.tick), d(p.radius), d(p.sprite.alpha), d(p.sprite.scale.x), d(p.position.x), d(p.position.y)]);
        if (alive) next.push(p);
      }
      rows.push([row, changedDirt(map), d(map.health())]);
      live = next;
    }
    cases.push({ name: c.name, drops, cleanAt: c.cleanAt, steps: rows, dirtAll: dirtAll(map) });
    for (const p of piles) p.destroy();
  }
  return fixture(AREA, 'poop', ITEMS_SRC + ', src/systems/world/map.ts', cases);
}

// --- hidden items -----------------------------------------------------------------------------------------------------

/** [steps, reveal]. */
const REVEAL: Array<[number, boolean]> = [[30, false], [60, true], [20, false], [260, true], [45, false], [10, true]];

function hidden(): Fixture {
  const item = new HiddenItem('kitPennon', 44.5, 12.5);
  const inside = item as unknown as { t: number; shown: number; shadow: { visible: boolean; alpha: number } };
  const rows: unknown[] = [[item.sprite.visible, inside.shadow.visible, d(item.depthBias)]];
  for (const [n, on] of REVEAL) {
    item.reveal = on;
    for (let k = 0; k < n; k++) {
      item.update(DT);
      rows.push([d(inside.t), d(inside.shown), item.sprite.visible, inside.shadow.visible, d(item.sprite.alpha), d(inside.shadow.alpha), tintOf(item.sprite)]);
    }
  }
  item.destroy();
  return fixture(AREA, 'hidden', ITEMS_SRC, { reveal: REVEAL, steps: rows });
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'small', 'scripts/godot/dump/critters.dump.ts', SMALL),
    fixture(AREA, 'cat', CRITTERS_SRC, CAT_CASES.map(catCase)),
    fixture(AREA, 'ball', CRITTERS_SRC, BALL_CASES.map(ballCase)),
    fixture(AREA, 'pug', CRITTERS_SRC + ', src/systems/world/map.ts', PUG_CASES.map(pugCase)),
    treats(),
    poops(),
    hidden(),
  ];
}
