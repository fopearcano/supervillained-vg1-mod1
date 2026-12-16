/**
 * The map's fixtures (godot/src/systems/world/map.gd; godot/tests/unit/test_map.gd), computed in the harness's Chromium
 * with src/systems/world/map.ts over three of the game's maps: LEVEL_1 (`loadLevel`), the story stages `city` and
 * `venice` (`parseAsciiMap(rows, { base, requireExit: false })`, as story/engine/stage.ts parses them). Only + - * /,
 * the comparisons, Math.floor/ceil/max/min, Math.hypot (V8's rule, JsMath.hypot its exact port) and Math.sqrt
 * (correctly rounded by IEEE) make them: every result is compared exactly.
 *
 * The inputs are not stored: both sides make them from `Rng` (src/core/util/rng.ts, ported bit-exact) with the generator
 * below (test_map.gd holds its twin), and the fixtures hold the outputs (plain where small, else FNV-1a hashes of their
 * little-endian bytes, `_lib.ts` fnv1a) and a hash of the inputs (so a generator that drifts is told from a port that
 * does). The generator, per map:
 * - `edges`: the map's tiles (row by row) that are blocked (`isBlockedTile`) with a 4-neighbour inside the map that is
 *   not; `solids`: the map's props whose info is solid, in their order.
 * - point(rng): c = next(); c < 0.25 (or no edges): anywhere in the map and 1.5 tiles round it,
 *   (-1.5 + next() * (w + 3), -1.5 + next() * (h + 3)); else c < 0.7 (or no solids): by a blocked tile t of `edges`
 *   (next() picks it: edges[floor(next() * n)]), k = next(): k < 0.2 one of its corners exactly
 *   (ti + floor(next() * 2), tj + floor(next() * 2)); k < 0.4 a hair off one of its sides
 *   (ti + floor(next() * 2) + (next() - 0.5) * 0.02, tj - 0.5 + next() * 2); else round it
 *   (ti - 0.75 + next() * 2.5, tj - 0.75 + next() * 2.5); else by a solid prop p (picked the same way):
 *   (p.x - 1.2 + next() * 2.4, p.y - 1.2 + next() * 2.4). x is drawn before y everywhere.
 * - radius(rng): next() < 0.4 ? PLAYER.RADIUS : 0.05 + next() * 0.6.
 * - delta(rng): c = next(); c < 0.05: (0, 0); else s = c < 0.5 ? PLAYER.WALK_SPEED / 60 : c < 0.75 ?
 *   PLAYER.RUN_SPEED / 60 : next() * 0.6, then (dx, dy) = ((next() * 2 - 1) * s, (next() * 2 - 1) * s).
 *
 * Fixtures:
 * - `collision`: per map { key, edges, solids, then per function { seed, inputs: hash, ... } } for 10,000 calls each:
 *   `circleBlocked` (point, radius): `out` a string of 0/1; `lineClear` (point, L = next() * 3, x1 = x0 + (next() * 2
 *   - 1) * L, y1 likewise, radius, then next() < 0.75 ? the default step : 0.1 + next() * 0.4): `out` a string of 0/1;
 *   `moveCircle` and `slideCircle` (point, delta, radius): `chunks` the hashes of [x f64, y f64, blocked u8] per 500
 *   calls, `blocked` how many were, `first` the first 8 calls plain ([x, y, dx, dy, r] -> [x, y, blocked]). The inputs'
 *   hash is over every input double (f64) in call order, a default step written as -1.
 * - `queries`: per map, isWalkable over the map and 2 tiles round it (a string of 0/1, row by row), propAt there (the
 *   hash of each prop's id as i32, -1 for none, and the count), then 2,000 points each: nearestProp (point,
 *   maxDist = next() * 4, pred by floor(next() * 3): any, solid, not solid): the ids (-1 for null); poopSurfaceAt:
 *   a string of l/m/h; isWaterAt: a string of 0/1; progressAt: the hash of the f64s and the first 12 plain.
 * - `bfs`: every map of godot/data/maps/ (STORY_MAPS's in order, then the Green Zone, as world.dump.ts parses them):
 *   bfs from the start and from 3 walkable tiles picked by Rng(7301 + its index) (walkable[floor(next() * n)], the
 *   walkable tiles row by row): [i, j, hash of the Int32Array's bytes, reachable tiles].
 * - `dirt`: LEVEL_1 and venice: a fresh GameMap ({ playableCount, cleanCount, health, fresh, changed }), then 400 calls
 *   made by Rng(7401 + its index) around a focus (a walkable tile, walkable[floor(next() * n)], picked again now and then):
 *   c = next(); c < 0.45 stampDirt(fi + 0.5 + (next() * 2 - 1) * 4, fj + 0.5 + (next() * 2 - 1) * 4, 0.5 + next() * 3,
 *   next() * 1.1); c < 0.75 clean(the same centre, 0.5 + next() * 3); else update(next() < 0.6 ? 1 / 60 : next() * 0.8),
 *   then next() < 0.2 picks a new focus. After each: [op, returned (null for update), cleanCount, health() bits,
 *   fresh.size, hash of fresh's entries (key i32, value f64, in order), changed.size, hash of changed's tiles in order
 *   (k i32 and dirt[k] as the f32 it holds)]; then `changed` is cleared (as the renderer does every frame). At the end
 *   the hash of the whole dirt field's bytes (Float32Array) and dirtAt at 200 points (point()) as f32 values' doubles.
 */
import { PLAYER } from '../../../src/config';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { STORY_MAPS, type StoryMap } from '../../../src/content/maps/storyMaps';
import { Rng } from '../../../src/core/util/rng';
import { loadLevel, parseAsciiMap, type LevelData } from '../../../src/systems/world/level';
import { GameMap, type MapProp } from '../../../src/systems/world/map';
import { d, fixture, fnv1a, type Fixture } from './_lib';

const AREA = 'map';
const SOURCE = 'src/systems/world/map.ts';
const CALLS = 10000;
const QUERIES = 2000;
const CHUNK = 500;

type Parsed = Omit<LevelData, 'def'>;

/** Bytes appended little-endian (what Godot's PackedByteArray encode_* write), hashed with fnv1a. */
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
  u8(x: number): void {
    this.room(1);
    this.buf[this.n++] = x & 255;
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
  f64(x: number): void {
    this.room(8);
    this.view.setFloat64(this.n, x, true);
    this.n += 8;
  }
  hash(): number {
    return fnv1a(this.buf.subarray(0, this.n));
  }
  clear(): void {
    this.n = 0;
  }
}

/** The generator's lists (see the header). */
class Gen {
  readonly edges: number[] = [];
  readonly solids: MapProp[] = [];
  constructor(readonly m: GameMap) {
    for (let j = 0; j < m.height; j++) {
      for (let i = 0; i < m.width; i++) {
        if (!m.isBlockedTile(i, j)) continue;
        const nbs = [
          [i + 1, j],
          [i - 1, j],
          [i, j + 1],
          [i, j - 1],
        ] as const;
        if (nbs.some(([a, b]) => m.inBounds(a, b) && !m.isBlockedTile(a, b))) this.edges.push(m.index(i, j));
      }
    }
    for (const p of m.props) if (p.info.solid) this.solids.push(p);
  }

  point(rng: Rng): [number, number] {
    const m = this.m;
    const c = rng.next();
    if (c < 0.25 || this.edges.length === 0) {
      const x = -1.5 + rng.next() * (m.width + 3);
      const y = -1.5 + rng.next() * (m.height + 3);
      return [x, y];
    }
    if (c < 0.7 || this.solids.length === 0) {
      const t = this.edges[Math.floor(rng.next() * this.edges.length)]!;
      const ti = t % m.width;
      const tj = (t - ti) / m.width;
      const k = rng.next();
      if (k < 0.2) {
        const x = ti + Math.floor(rng.next() * 2);
        const y = tj + Math.floor(rng.next() * 2);
        return [x, y];
      }
      if (k < 0.4) {
        const side = Math.floor(rng.next() * 2);
        const x = ti + side + (rng.next() - 0.5) * 0.02;
        const y = tj - 0.5 + rng.next() * 2;
        return [x, y];
      }
      const x = ti - 0.75 + rng.next() * 2.5;
      const y = tj - 0.75 + rng.next() * 2.5;
      return [x, y];
    }
    const p = this.solids[Math.floor(rng.next() * this.solids.length)]!;
    const x = p.x - 1.2 + rng.next() * 2.4;
    const y = p.y - 1.2 + rng.next() * 2.4;
    return [x, y];
  }
}

function radius(rng: Rng): number {
  return rng.next() < 0.4 ? PLAYER.RADIUS : 0.05 + rng.next() * 0.6;
}

function delta(rng: Rng): [number, number] {
  const c = rng.next();
  if (c < 0.05) return [0, 0];
  const s = c < 0.5 ? PLAYER.WALK_SPEED / 60 : c < 0.75 ? PLAYER.RUN_SPEED / 60 : rng.next() * 0.6;
  const dx = (rng.next() * 2 - 1) * s;
  const dy = (rng.next() * 2 - 1) * s;
  return [dx, dy];
}

/** The three maps: key, parsed level. */
function threeMaps(): Array<[string, Parsed]> {
  const story = (key: 'city' | 'venice'): Parsed => {
    const def: StoryMap = STORY_MAPS[key];
    return parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  };
  return [
    ['greenzone', loadLevel(LEVEL_1)],
    ['city', story('city')],
    ['venice', story('venice')],
  ];
}

function collision(): Fixture {
  const cases = threeMaps().map(([key, level], mi) => {
    const m = new GameMap(level);
    const gen = new Gen(m);
    const ins = new Bytes();
    const seed = (f: number) => 7001 + 100 * mi + f;

    // circleBlocked
    let rng = new Rng(seed(0));
    let bits = '';
    for (let n = 0; n < CALLS; n++) {
      const [x, y] = gen.point(rng);
      const r = radius(rng);
      ins.f64(x);
      ins.f64(y);
      ins.f64(r);
      bits += m.circleBlocked(x, y, r) ? '1' : '0';
    }
    const circleBlocked = { seed: seed(0), inputs: ins.hash(), out: bits };

    // lineClear
    ins.clear();
    rng = new Rng(seed(1));
    bits = '';
    for (let n = 0; n < CALLS; n++) {
      const [x0, y0] = gen.point(rng);
      const len = rng.next() * 3;
      const x1 = x0 + (rng.next() * 2 - 1) * len;
      const y1 = y0 + (rng.next() * 2 - 1) * len;
      const r = radius(rng);
      const step = rng.next() < 0.75 ? undefined : 0.1 + rng.next() * 0.4;
      for (const v of [x0, y0, x1, y1, r, step ?? -1]) ins.f64(v);
      bits += (step === undefined ? m.lineClear(x0, y0, x1, y1, r) : m.lineClear(x0, y0, x1, y1, r, step)) ? '1' : '0';
    }
    const lineClear = { seed: seed(1), inputs: ins.hash(), out: bits };

    const moves = (f: number, move: (x: number, y: number, dx: number, dy: number, r: number) => { x: number; y: number; blocked: boolean }) => {
      ins.clear();
      const rng = new Rng(seed(f));
      const out = new Bytes();
      const chunks: number[] = [];
      const first: unknown[] = [];
      let blocked = 0;
      for (let n = 0; n < CALLS; n++) {
        const [x, y] = gen.point(rng);
        const [dx, dy] = delta(rng);
        const r = radius(rng);
        for (const v of [x, y, dx, dy, r]) ins.f64(v);
        const res = move(x, y, dx, dy, r);
        out.f64(res.x);
        out.f64(res.y);
        out.u8(res.blocked ? 1 : 0);
        if (res.blocked) blocked++;
        if (first.length < 8) first.push([[d(x), d(y), d(dx), d(dy), d(r)], [d(res.x), d(res.y), res.blocked]]);
        if ((n + 1) % CHUNK === 0) {
          chunks.push(out.hash());
          out.clear();
        }
      }
      return { seed: seed(f), inputs: ins.hash(), chunks, blocked, first };
    };
    const moveCircle = moves(2, (x, y, dx, dy, r) => m.moveCircle(x, y, dx, dy, r));
    const slideCircle = moves(3, (x, y, dx, dy, r) => m.slideCircle(x, y, dx, dy, r));
    return { key, edges: gen.edges.length, solids: gen.solids.length, circleBlocked, lineClear, moveCircle, slideCircle };
  });
  return fixture(AREA, 'collision', SOURCE, cases);
}

function queries(): Fixture {
  const cases = threeMaps().map(([key, level], mi) => {
    const m = new GameMap(level);
    const gen = new Gen(m);
    let walkable = '';
    const props = new Bytes();
    let propCount = 0;
    for (let j = -2; j < m.height + 2; j++) {
      for (let i = -2; i < m.width + 2; i++) {
        walkable += m.isWalkable(i, j) ? '1' : '0';
        const p = m.propAt(i, j);
        props.i32(p ? p.id : -1);
        if (p) propCount++;
      }
    }
    const seed = 7051 + 100 * mi;
    let rng = new Rng(seed);
    const nearest: number[] = [];
    const preds: Array<(p: MapProp) => boolean> = [() => true, (p) => p.info.solid, (p) => !p.info.solid];
    for (let n = 0; n < QUERIES; n++) {
      const [x, y] = gen.point(rng);
      const maxDist = rng.next() * 4;
      const pred = preds[Math.floor(rng.next() * 3)]!;
      nearest.push(m.nearestProp(x, y, maxDist, pred)?.id ?? -1);
    }
    rng = new Rng(seed + 1);
    let poop = '';
    for (let n = 0; n < QUERIES; n++) {
      const [x, y] = gen.point(rng);
      poop += { low: 'l', medium: 'm', heavy: 'h' }[m.poopSurfaceAt(x, y)];
    }
    rng = new Rng(seed + 2);
    let water = '';
    for (let n = 0; n < QUERIES; n++) {
      const [x, y] = gen.point(rng);
      water += m.isWaterAt(x, y) ? '1' : '0';
    }
    rng = new Rng(seed + 3);
    const progress = new Bytes();
    const progressFirst: unknown[] = [];
    for (let n = 0; n < QUERIES; n++) {
      const [x, y] = gen.point(rng);
      const p = m.progressAt(x, y);
      progress.f64(p);
      if (progressFirst.length < 12) progressFirst.push([d(x), d(y), d(p)]);
    }
    return {
      key,
      seed,
      walkable,
      props: props.hash(),
      propCount,
      nearest,
      poop,
      water,
      progress: progress.hash(),
      progressFirst,
    };
  });
  return fixture(AREA, 'queries', SOURCE, cases);
}

/** Every map of godot/data/maps/, as world.dump.ts parses them. */
function everyMap(): Array<[string, Parsed]> {
  const out: Array<[string, Parsed]> = [];
  for (const [key, def] of Object.entries(STORY_MAPS as Record<string, StoryMap>)) {
    out.push([key, parseAsciiMap(def.rows, { base: def.base, requireExit: false })]);
  }
  out.push(['greenzone', loadLevel(LEVEL_1)]);
  return out;
}

function walkableTiles(m: GameMap): number[] {
  const out: number[] = [];
  for (let j = 0; j < m.height; j++) for (let i = 0; i < m.width; i++) if (m.isWalkable(i, j)) out.push(m.index(i, j));
  return out;
}

function bfsShape(m: GameMap, i: number, j: number): unknown[] {
  const dist = m.bfs(i, j);
  return [i, j, fnv1a(new Uint8Array(dist.buffer, dist.byteOffset, dist.byteLength)), dist.filter((x) => x >= 0).length];
}

function bfs(): Fixture {
  const cases = everyMap().map(([key, level], mi) => {
    const m = new GameMap(level);
    const walk = walkableTiles(m);
    const rng = new Rng(7301 + mi);
    const runs = [bfsShape(m, level.start.i, level.start.j)];
    for (let n = 0; n < 3; n++) {
      const k = walk[Math.floor(rng.next() * walk.length)]!;
      const i = k % m.width;
      runs.push(bfsShape(m, i, (k - i) / m.width));
    }
    return { key, walkable: walk.length, runs };
  });
  return fixture(AREA, 'bfs', SOURCE, cases);
}

function dirt(): Fixture {
  const maps = threeMaps().filter(([key]) => key !== 'city');
  const cases = maps.map(([key, level], mi) => {
    const m = new GameMap(level);
    const gen = new Gen(m);
    const walk = walkableTiles(m);
    const rng = new Rng(7401 + mi);
    const fresh = new Bytes();
    const changed = new Bytes();
    const state = (): unknown[] => {
      fresh.clear();
      for (const [k, t] of m.fresh) {
        fresh.i32(k);
        fresh.f64(t);
      }
      changed.clear();
      for (const k of m.changed) {
        changed.i32(k);
        changed.f32(m.dirt[k]!);
      }
      const out = [m.cleanCount, d(m.health()), m.fresh.size, fresh.hash(), m.changed.size, changed.hash()];
      m.changed.clear();
      return out;
    };
    const start = { playableCount: m.playableCount, cleanCount: m.cleanCount, health: d(m.health()), fresh: m.fresh.size, changed: m.changed.size };
    let f = walk[Math.floor(rng.next() * walk.length)]!;
    const steps: unknown[] = [];
    for (let n = 0; n < 400; n++) {
      const fi = f % m.width;
      const fj = (f - fi) / m.width;
      const c = rng.next();
      if (c < 0.75) {
        const cx = fi + 0.5 + (rng.next() * 2 - 1) * 4;
        const cy = fj + 0.5 + (rng.next() * 2 - 1) * 4;
        if (c < 0.45) {
          const r = 0.5 + rng.next() * 3;
          const strength = rng.next() * 1.1;
          steps.push(['s', m.stampDirt(cx, cy, r, strength), ...state()]);
        } else {
          const r = 0.5 + rng.next() * 3;
          steps.push(['c', m.clean(cx, cy, r), ...state()]);
        }
      } else {
        const dt = rng.next() < 0.6 ? 1 / 60 : rng.next() * 0.8;
        m.update(dt);
        steps.push(['u', null, ...state()]);
        if (rng.next() < 0.2) f = walk[Math.floor(rng.next() * walk.length)]!;
      }
    }
    const all = fnv1a(new Uint8Array(m.dirt.buffer, m.dirt.byteOffset, m.dirt.byteLength));
    const at: unknown[] = [];
    const prng = new Rng(7451 + mi);
    for (let n = 0; n < 200; n++) {
      const [x, y] = gen.point(prng);
      at.push(d(m.dirtAt(x, y)));
    }
    return { key, start, steps, dirt: all, dirtAt: at };
  });
  return fixture(AREA, 'dirt', SOURCE, cases);
}

export function dump(): Fixture[] {
  return [collision(), queries(), bfs(), dirt()];
}
