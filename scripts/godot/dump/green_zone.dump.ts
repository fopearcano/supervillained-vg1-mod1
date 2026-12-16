/**
 * The Green Zone walk's controllers at work together (godot/src/systems/green_zone/rules.gd, threats.gd, ambush.gd;
 * godot/tests/unit/test_green_zone_replay.gd): a scripted 120-second run computed in the harness's Chromium with the
 * real src/systems/greenZone/rules.ts, threats.ts and ambush.ts on the booted game (its textures registered), as the
 * Green Zone's scene builds them (src/core/flow/greenZone/greenZoneScene.ts): LEVEL_1's map (`loadLevel`), a real
 * Zampano at the map's start (speedMul livesSpeed(LIVES.START)), then `new Rules(world, LEVEL_1, LIVES.START)`,
 * `new Threats(world, rules, LEVEL_1)`, `new Ambush(world, rules, LEVEL_1.events.ambush, LEVEL_1.seed, view)` with the
 * view VIEW (w x h, logical px), `threats.attackHeld = () => ambush.holdsAttack`, `threats.band = ambush`. The world is
 * a fake WorldAccess: the map, the player, an Emitter whose every emit is logged, and the entities added and removed in
 * a list (nothing is drawn: no World, no render, no endStep). Math.random is the harness's stream seeded with SEED
 * (`seeded`) and counted (`draws`, SvRandom.draws in Godot), from before the player is made.
 *
 * STEPS steps of 1/60 s, each in the Green Zone's order (GameScene.update): `rules.update(dt, input)`, then, while
 * `rules.state` is 'playing', `threats.update(dt, input)` and `ambush.update(dt)`. The input is a scripted stand-in for
 * Input: `move` {x, y} (screen space), `runHeld`, `moveAnalog` (always false), and the presses ('pee', 'bark') kept
 * until consumed (`consume`, `consumeAny` as Input's, no ACTION_TTL: a press waits until the walk takes it). The
 * script that sets it, before each step (`drive`), looks at the run (it is not replayed: Godot reads the inputs it
 * chose from the fixture): up the park along GREEN_ZONE_ROAD towards the exit (8 keyboard directions, with hysteresis),
 * turning aside for a treat ahead within TREAT_SEEK tiles (given up after SEEK_GIVE_UP steps) and for a cat within
 * CAT_CHASE tiles (running, for at most CAT_CHASE_STEPS steps each), at the pug while he attacks (barking every
 * BARK_EVERY steps once he is within BARK_REACH), barking every BARK_EVERY steps while the band rushes and frightens
 * him; back down the road (running) from BACK_AT to FORWARD_AT; then up again to the exit, reached a little before
 * the end. PEE is pressed every PEE_EVERY steps from PEE_FIRST, otherwise when he is free by a tree or a pole (a mark:
 * MARK_GAP steps after the last press at least, while he has a charge), and on the first step he is free after a poop
 * (to clean it); BARK every BARK_FIXED steps besides. Two teleports (`player.setPosition`): onto the first cat there
 * is (not leaving) from CAT_TELEPORT on (touched at once: its coins), and into the pond at POND_TELEPORT (a splash and
 * a drink). The run so has treats, two digestion warnings and poops, a pile cleaned by a pee, pees and marks, pees with
 * an empty bladder, drinks, tiredness, cats caught, balls and a fetch, the three pollution waves, the band's whole
 * ambush (voices, NOW!, the rush, the fright cut short by his barks, their piles, the leave), Bagnaskiz's attack (the
 * bump, three hits, his flight) and the exit (`counts`).
 *
 * A second run, `starve` (STARVE_STEPS steps, the same build and the same records), has the script lap round the start
 * (LAP, where no treat is laid), running the first 240 steps of every STARVE_RUN_EVERY, PEE and BARK at the same fixed
 * steps: he eats next to nothing, loses both lives to hunger (lifeLost, the refill, the flinch and its invulnerability)
 * and the walk ends in gameOver, after which only Rules steps (its `exitTime`, his legs idle).
 *
 * Fixtures (`<name>` is `replay` or `starve`):
 * - `<name>` (.json + .bin): the layout (the constants above, `inputs`: the stick's change points [step, mx, my, run],
 *   `presses`: [step, action] (pressed before that step), `teleports`: [step, x, y] (before that step's presses and
 *   stick), `setupDraws`: the draws when the controllers are made, `counts`: how many of each event the run emitted,
 *   `fields` and `discrete`: the names below) and, per step after it, the doubles FIELDS (the pug's NaN when there is
 *   none).
 * - `<name>_log`: the rest, in step order, one row per change: ["s", step, line] the discrete line (DISCRETE joined
 *   with "|"; written when it differs from the step before's), ["r", step, draws] (when the count moved), ["m", step,
 *   hash] (the FNV-1a of the tiles the map marked changed in the step: index i32, dirt f32, in the Set's order; then
 *   `changed` is cleared, as the renderer does; only for a step that changed some), ["M", step, hash] (the FNV-1a of
 *   the whole dirt field's bytes, every 600 steps and after the last), ["e", step, type, payload] (every event emitted,
 *   in order; the payload's numbers through `d`, an undefined value as "").
 * - `bark_back` (.json + .bin): tests/barkBack.test.ts's own walks, traced (godot/tests/unit/test_bark_back.gd; see
 *   `barkBack` below).
 */
import { AMBUSH, BARK, INPUT, LIVES, PLAYER } from '../../../src/config';
import { GREEN_ZONE_ROAD, LEVEL_1 } from '../../../src/content/levels/level1';
import { Emitter } from '../../../src/core/util/emitter';
import { dirFromGridVector, dirToGridVector } from '../../../src/core/math/projection';
import { Bagnaskiz } from '../../../src/entities/critters';
import type { Entity } from '../../../src/entities/entity';
import { Zampano } from '../../../src/entities/zampano';
import { Ambush } from '../../../src/systems/greenZone/ambush';
import type { GameEvents } from '../../../src/systems/greenZone/events';
import { livesSpeed } from '../../../src/systems/greenZone/lives';
import { Rules, type WorldAccess } from '../../../src/systems/greenZone/rules';
import { Threats } from '../../../src/systems/greenZone/threats';
import type { Input } from '../../../src/core/input';
import { loadLevel, parseAsciiMap, type AmbushSettings, type LevelDef } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { binary, d, fixture, fnv1a, seeded, type Fixture } from './_lib';

const AREA = 'green_zone';
const SRC = 'src/systems/greenZone/rules.ts, src/systems/greenZone/threats.ts, src/systems/greenZone/ambush.ts';
const DT = 1 / 60;
const SEED = 1;
const STEPS = 7200;
const VIEW = { w: 216, h: 400 };

const TREAT_SEEK = 3.5;
const SEEK_GIVE_UP = 120;
const CAT_CHASE = 5;
const CAT_CHASE_STEPS = 150;
const BARK_EVERY = 30;
const BARK_REACH = 2.4;
const BARK_FIXED = 420;
const PEE_FIRST = 200;
const PEE_EVERY = 300;
const MARK_GAP = 120;
const BACK_AT = 3000;
const FORWARD_AT = 4500;
/** A step from which he is put on the first cat there is (it is touched at once: coins); and into the pond. */
const CAT_TELEPORT = 3300;
const POND_TELEPORT = 4000;
const POND = { x: 72.5, y: 68.5 };

const FIELDS = ['gx', 'gy', 'invulnerable', 'health', 'hunger', 'time', 'pug gx', 'pug gy'];
const DISCRETE = [
  'facing', 'state', 'score', 'pees', 'poops', 'treats', 'coins', 'marks', 'lives', 'barkHits', 'charges', 'runState',
  'attack', 'ambush', 'treats left', 'piles', 'cats', 'balls', 'entities', 'pug state', 'pug hits',
];

/** The scripted Input: what Rules and Threats read of it. */
class Script {
  move = { x: 0, y: 0 };
  runHeld = false;
  moveAnalog = false;
  readonly pending = new Set<string>();
  consume(action: string): boolean {
    if (!this.pending.has(action)) return false;
    this.pending.delete(action);
    return true;
  }
  consumeAny(actions: readonly string[]): boolean {
    let hit = false;
    for (const a of actions) if (this.consume(a)) hit = true;
    return hit;
  }
}

const K = Math.SQRT1_2;
/** The eight keyboard directions (screen space, y down), by angle k * 45 degrees. */
const DIRS: ReadonlyArray<readonly [number, number]> = [
  [1, 0], [K, K], [0, 1], [-K, K], [-1, 0], [-K, -K], [0, -1], [K, -K],
];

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

/** The payload as the log holds it: its keys in order, numbers through `d`, undefined as "". */
function payload(p: unknown): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const [k, v] of Object.entries((p ?? {}) as Record<string, unknown>)) {
    out[k] = v === undefined ? '' : typeof v === 'number' ? d(v) : v;
  }
  return out;
}

/** A grid direction as a screen one (gridVecToScreen's shape, without the tile size). */
function screenOf(dgx: number, dgy: number): { x: number; y: number } {
  return { x: dgx - dgy, y: (dgx + dgy) / 2 };
}

/** The starving walk's laps round the start (tile centres): no treat lies so near the start. */
const LAP = [{ x: 90.5, y: 90.5 }, { x: 87.5, y: 90.5 }, { x: 87.5, y: 87.5 }, { x: 90.5, y: 87.5 }];
const STARVE_STEPS = 4200;
const STARVE_RUN_EVERY = 900;

function replay(name: string, kind: 'walk' | 'starve', steps: number): Fixture[] {
  return counted(SEED, (draws) => {
    const map = new GameMap(loadLevel(LEVEL_1));
    const player = new Zampano(map.start.x, map.start.y);
    player.speedMul = livesSpeed(LIVES.START);
    const events = new Emitter<GameEvents>();
    const entities: Entity[] = [];
    const world: WorldAccess = {
      map,
      player,
      events,
      addEntity: (e: Entity) => {
        entities.push(e);
      },
      removeEntity: (e: Entity) => {
        const k = entities.indexOf(e);
        if (k >= 0) entities.splice(k, 1);
      },
    };
    let step = 0;
    const log: unknown[] = [];
    const counts: Record<string, number> = {};
    const emit = events.emit.bind(events);
    events.emit = ((type: string, p: unknown) => {
      counts[type] = (counts[type] ?? 0) + 1;
      log.push(['e', step, type, payload(p)]);
      (emit as (t: string, q: unknown) => void)(type, p);
    }) as typeof events.emit;

    const rules = new Rules(world, LEVEL_1, LIVES.START);
    const threats = new Threats(world, rules, LEVEL_1);
    const ambush = new Ambush(world, rules, LEVEL_1.events.ambush!, LEVEL_1.seed, () => ({ w: VIEW.w, h: VIEW.h }));
    threats.attackHeld = () => ambush.holdsAttack;
    threats.band = ambush;
    const setupDraws = draws();
    const input = new Script();

    // The script's own state.
    let mode: 'forward' | 'back' = 'forward';
    let wp = 1;
    let dir = -1;
    let run = false;
    let seek: { t: object; since: number } | null = null;
    const given: Set<object> = new Set();
    let chase: { cat: object; since: number } | null = null;
    const chased: Set<object> = new Set();
    let lastBark = -1000;
    let poopSeen = false;
    let lastPee = -1000;
    let catTeleported = false;
    const inputs: unknown[] = [];
    const presses: unknown[] = [];
    const teleports: unknown[] = [];
    let last = '';

    const press = (a: 'pee' | 'bark') => {
      input.pending.add(a);
      presses.push([step, a]);
      if (a === 'pee') lastPee = step;
    };
    const teleport = (x: number, y: number) => {
      player.setPosition(x, y);
      teleports.push([step, d(x), d(y)]);
    };
    if (!map.isWaterAt(POND.x, POND.y)) throw new Error('green_zone.dump: LEVEL_1 has no pond at POND');
    const steer = (tx: number, ty: number) => {
      const s = screenOf(tx - player.gx, ty - player.gy);
      if (Math.hypot(s.x, s.y) < 1e-9) return;
      const angle = Math.atan2(s.y, s.x);
      if (dir >= 0) {
        let diff = Math.abs(angle - (dir * Math.PI) / 4);
        if (diff > Math.PI) diff = 2 * Math.PI - diff;
        if (diff < Math.PI / 8 + 0.25) return;
      }
      dir = (((Math.round(angle / (Math.PI / 4)) % 8) + 8) % 8);
    };
    const here = () => map.exitDistance[map.index(Math.floor(player.gx), Math.floor(player.gy))] ?? -1;

    /** The starving walk: laps round the start, running now and then, PEE and BARK at fixed steps. */
    const lap = () => {
      if (Math.hypot(LAP[wp % LAP.length]!.x - player.gx, LAP[wp % LAP.length]!.y - player.gy) < 0.6) wp++;
      run = step % STARVE_RUN_EVERY < 240;
      if (step >= PEE_FIRST && (step - PEE_FIRST) % PEE_EVERY === 0) press('pee');
      if (step > 0 && step % BARK_FIXED === 0) press('bark');
      const t = LAP[wp % LAP.length]!;
      steer(t.x, t.y);
    };

    /** Before each step: the stick, RUN and the presses. */
    const drive = () => {
      if (kind === 'starve') {
        lap();
        return;
      }
      if (!catTeleported && step >= CAT_TELEPORT) {
        const cat = threats.cats.find((c) => c.state !== 'leave');
        if (cat) {
          teleport(cat.gx, cat.gy);
          catTeleported = true;
        }
      }
      if (step === POND_TELEPORT) teleport(POND.x, POND.y);
      if (step === BACK_AT) {
        mode = 'back';
        wp = Math.max(0, wp - 1);
      }
      if (step === FORWARD_AT) {
        mode = 'forward';
        wp = Math.min(GREEN_ZONE_ROAD.length - 1, wp + 1);
      }
      run = mode === 'back';
      // The road's next point.
      let target = { x: GREEN_ZONE_ROAD[wp]!.x + 0.5, y: GREEN_ZONE_ROAD[wp]!.y + 0.5 };
      if (Math.hypot(target.x - player.gx, target.y - player.gy) < 1.5) {
        wp = mode === 'forward' ? Math.min(GREEN_ZONE_ROAD.length - 1, wp + 1) : Math.max(0, wp - 1);
        target = { x: GREEN_ZONE_ROAD[wp]!.x + 0.5, y: GREEN_ZONE_ROAD[wp]!.y + 0.5 };
      }
      // A treat ahead.
      if (seek && (!rules.treats.includes(seek.t as never) || step - seek.since > SEEK_GIVE_UP)) {
        if (rules.treats.includes(seek.t as never)) given.add(seek.t);
        seek = null;
      }
      if (!seek && mode === 'forward') {
        const h = here();
        let best: { t: object; dist: number } | null = null;
        for (const t of rules.treats) {
          if (given.has(t)) continue;
          const dist = Math.hypot(t.gx - player.gx, t.gy - player.gy);
          if (dist > TREAT_SEEK) continue;
          const td = map.exitDistance[map.index(Math.floor(t.gx), Math.floor(t.gy))] ?? -1;
          if (h >= 0 && (td < 0 || td > h + 2)) continue;
          if (!best || dist < best.dist) best = { t, dist };
        }
        if (best) seek = { t: best.t, since: step };
      }
      if (seek) {
        const t = seek.t as { gx: number; gy: number };
        target = { x: t.gx, y: t.gy };
      }
      // A cat close by.
      if (chase && (!threats.cats.includes(chase.cat as never) || step - chase.since > CAT_CHASE_STEPS)) {
        chased.add(chase.cat);
        chase = null;
      }
      if (!chase) {
        for (const c of threats.cats) {
          if (chased.has(c) || Math.hypot(c.gx - player.gx, c.gy - player.gy) > CAT_CHASE) continue;
          chase = { cat: c, since: step };
          break;
        }
      }
      if (chase) {
        const c = chase.cat as { gx: number; gy: number };
        target = { x: c.gx, y: c.gy };
        run = true;
      }
      // The pug: at him, barking when near.
      const pug = threats.pug;
      if (pug && pug.active && pug.state !== 'flee') {
        target = { x: pug.gx, y: pug.gy };
        run = false;
        if (Math.hypot(pug.gx - player.gx, pug.gy - player.gy) < BARK_REACH && step - lastBark >= BARK_EVERY) {
          press('bark');
          lastBark = step;
        }
      }
      // The band in its rush and its fright.
      const phase = ambush.director.phase;
      if ((phase === 'jump' || phase === 'scare') && step - lastBark >= BARK_EVERY) {
        press('bark');
        lastBark = step;
      }
      if (step >= PEE_FIRST && (step - PEE_FIRST) % PEE_EVERY === 0) press('pee');
      else if (step - lastPee >= MARK_GAP && rules.bladder.charges > 0 && player.state === 'free' &&
        map.nearestProp(player.gx, player.gy, PLAYER.MARK_DISTANCE, (p) => p.info.vertical)) press('pee');
      if (step > 0 && step % BARK_FIXED === 0 && step - lastBark >= BARK_EVERY) {
        press('bark');
        lastBark = step;
      }
      // After a poop: pee on it as soon as he is free.
      if (poopSeen && player.state === 'free') {
        press('pee');
        poopSeen = false;
      }
      steer(target.x, target.y);
    };
    /** The stick and RUN the script chose, set and recorded when they change. */
    const stick = () => {
      const mx = dir >= 0 ? DIRS[dir]![0] : 0;
      const my = dir >= 0 ? DIRS[dir]![1] : 0;
      if (mx !== input.move.x || my !== input.move.y || run !== input.runHeld || step === 0) {
        input.move = { x: mx, y: my };
        input.runHeld = run;
        inputs.push([step, d(mx), d(my), run]);
      }
    };
    events.on('poop', () => {
      poopSeen = true;
    });

    const values: number[] = [];
    const changed = (): number => {
      const b = new Bytes();
      for (const k of map.changed) {
        b.i32(k);
        b.f32(map.dirt[k]!);
      }
      map.changed.clear();
      return b.hash();
    };
    const dirtAll = () => fnv1a(new Uint8Array(map.dirt.buffer, map.dirt.byteOffset, map.dirt.byteLength));
    let lastDraws = setupDraws;
    // The map's construction marks nothing; whatever the rules' setup marked is the first step's.
    for (step = 0; step < steps; step++) {
      drive();
      stick();
      rules.update(DT, input as unknown as Input);
      if (rules.state === 'playing') {
        threats.update(DT, input as unknown as Input);
        ambush.update(DT);
      }
      const pug = threats.pug;
      values.push(player.gx, player.gy, player.invulnerable, rules.health, rules.hunger.value, rules.stats.time,
        pug ? pug.gx : NaN, pug ? pug.gy : NaN);
      const s = rules.stats;
      const line = [
        player.facing, player.state, s.score, s.pees, s.poops, s.treats, s.coins, s.marks, s.lives, s.barkHits,
        rules.bladder.charges, rules.state, threats.director.state, ambush.director.phase, rules.treats.length,
        rules.poops.length, threats.cats.length, threats.balls.length, entities.length, pug ? pug.state : '-',
        pug ? pug.hits : '-',
      ].map(String).join('|');
      if (line !== last) {
        log.push(['s', step, line]);
        last = line;
      }
      if (draws() !== lastDraws) {
        lastDraws = draws();
        log.push(['r', step, lastDraws]);
      }
      if (map.changed.size > 0) log.push(['m', step, changed()]);
      if ((step + 1) % 600 === 0) log.push(['M', step, dirtAll()]);
    }
    if (steps % 600 !== 0) log.push(['M', steps - 1, dirtAll()]);
    const layout = {
      kind, seed: SEED, steps, dt: d(DT), view: VIEW, lives: LIVES.START, setupDraws, counts,
      fields: FIELDS, discrete: DISCRETE, inputs, presses, teleports,
    };
    return [binary(AREA, name, SRC, layout, values), fixture(AREA, `${name}_log`, SRC, log)];
  });
}

// --- tests/barkBack.test.ts's walks, traced ----------------------------------------------------------------------

/** The test's open park, 30 x 30, the start in one corner and the exit in the other. */
function park(): GameMap {
  const rows: string[] = [];
  for (let j = 0; j < 32; j++) {
    let row = '';
    for (let i = 0; i < 32; i++) {
      if (i === 0 || j === 0 || i === 31 || j === 31) row += '#';
      else if (i === 29 && j === 29) row += 'S';
      else if (i === 2 && j === 2) row += 'E';
      else row += '.';
    }
    rows.push(row);
  }
  return new GameMap({ def: { id: 't' } as LevelDef, ...parseAsciiMap(rows) });
}

/** The test's press of BARK, kept until the walk takes it. */
class Presses {
  pending = false;
  taken = 0;
  press(): void {
    this.pending = true;
  }
  consumeAny(_actions: readonly string[]): boolean {
    if (!this.pending) return false;
    this.pending = false;
    this.taken++;
    return true;
  }
}

const BB_LEVEL = {
  id: 't',
  seed: 11,
  events: { underAttack: { threshold: 0.95, scriptedProgress: null }, pollutionWaves: [] },
  spawns: { cats: { first: 1e9, interval: [1e9, 1e9], max: 0 }, balls: { first: 1e9, interval: [1e9, 1e9], max: 0 } },
} as unknown as LevelDef;

const BAND: AmbushSettings = {
  warnFrom: 0.25,
  at: 0.5,
  until: 0.62,
  band: ['bagnaskiz', 'jack', 'watson'],
  voices: [{ who: 'jack', text: "HE'S COMING!" }],
  now: 'NOW!',
};

const BB_FIELDS = [
  'gx', 'gy', 'stateDuration', 'cutBy', 'band 0 gx', 'band 0 gy', 'band 1 gx', 'band 1 gy', 'band 2 gx', 'band 2 gy',
  'pug gx', 'pug gy',
];
const BB_DISCRETE = ['facing', 'state', 'controllable', 'phase', 'bark', 'barkHit', 'bump', 'bandFlinch', 'bandPoop',
  'ambushScare', 'ambushLeave', 'piles', 'pending', 'taken', 'draws', 'pug state', 'pug hits', 'band'];
const HEARD = ['bark', 'barkHit', 'bump', 'bandFlinch', 'bandPoop', 'ambushScare', 'ambushLeave'] as const;

/** The test's walk(), each inner step recorded (`rec`); the pug a walk is given is `pug`. */
function bbWalk(opts: { band?: boolean }, rec: (w: BbWalk) => void) {
  const map = park();
  let spot = { x: 15.5, y: 15.5 };
  for (let j = 1; j < 31; j++) {
    for (let i = 1; i < 31; i++) {
      if (Math.abs(map.progressAt(i + 0.5, j + 0.5) - 0.52) < Math.abs(map.progressAt(spot.x, spot.y) - 0.52)) {
        spot = { x: i + 0.5, y: j + 0.5 };
      }
    }
  }
  const player = new Zampano(spot.x, spot.y);
  const events = new Emitter<GameEvents>();
  const heard: Record<string, number> = {};
  for (const k of HEARD) {
    heard[k] = 0;
    events.on(k, () => heard[k]!++);
  }
  const world: WorldAccess = { map, player, events, addEntity: (_e: Entity) => {}, removeEntity: (_e: Entity) => {} };
  const piles: Array<{ x: number; y: number }> = [];
  const rules = {
    stats: { barkHits: 0, coins: 0, time: 0 },
    addScore: () => {},
    hunger: { lose: () => false },
    loseLife: () => {},
    dropPoop: (x: number, y: number) => piles.push({ x, y }),
  } as unknown as Rules;
  const threats = new Threats(world, rules, BB_LEVEL);
  const ambush = opts.band ? new Ambush(world, rules, BAND, BB_LEVEL.seed, () => ({ w: 216, h: 400 })) : null;
  threats.band = ambush;
  const input = new Presses();
  const w = { map, player, heard, threats, ambush, input, piles, step: (_n?: number) => {} };
  w.step = (n = 1) => {
    for (let k = 0; k < n; k++) {
      player.setIntent(0, 0);
      player.updateMovement(DT, map);
      threats.update(DT, input as unknown as Input);
      ambush?.update(DT);
      rec(w);
    }
  };
  return w;
}
type BbWalk = ReturnType<typeof bbWalk>;

/** The it()s' scripts (their actions, none of their expectations), in the test's order. */
const BB_CASES: Array<[string, (walk: (band: boolean) => BbWalk) => BbWalk]> = [
  ['bump', (walk) => {
    const w = walk(false);
    w.player.face('N');
    const back = dirToGridVector('S');
    const pug = new Bagnaskiz(w.player.gx + back.x * 0.5, w.player.gy + back.y * 0.5);
    pug.target = { x: w.player.gx, y: w.player.gy };
    w.threats.pug = pug;
    w.step();
    w.input.press();
    w.step();
    w.step(20);
    return w;
  }],
  ['missed', (walk) => {
    const w = walk(false);
    w.player.face('N');
    const back = dirToGridVector('S');
    const pug = new Bagnaskiz(w.player.gx + back.x * 2, w.player.gy + back.y * 2);
    pug.target = { x: pug.gx, y: pug.gy };
    w.threats.pug = pug;
    w.input.press();
    w.step();
    w.step(30);
    return w;
  }],
  ['pee', (walk) => {
    const w = walk(false);
    w.player.startAction('pee', 0.2);
    w.input.press();
    w.step(3);
    w.step(12);
    return w;
  }],
  ['cooldown', (walk) => {
    const w = walk(false);
    w.input.press();
    w.step();
    w.step(Math.ceil((BARK.COOLDOWN - INPUT.ACTION_TTL) / DT) + 1);
    w.input.press();
    w.step();
    w.step(Math.ceil(INPUT.ACTION_TTL / DT));
    return w;
  }],
  ['fright_never', (walk) => {
    const w = toTheFright(walk);
    fright(w);
    return w;
  }],
  ['fright_once', (walk) => {
    const w = toTheFright(walk);
    w.input.press();
    w.step();
    w.step(Math.ceil(BARK.ANIM_TIME / DT) + 1);
    w.player.setIntent(0, -1);
    for (let k = 0; k < 10; k++) w.player.updateMovement(DT, w.map);
    return w;
  }],
  ['fright_all', (walk) => {
    const w = toTheFright(walk);
    fright(w, BARK.COOLDOWN + 2 * DT);
    return w;
  }],
  ['rush', (walk) => {
    const w = walk(true);
    w.step();
    let barked = false;
    for (let k = 0; k < 200 && w.ambush!.director.phase === 'jump'; k++) {
      const near = w.ambush!.band.find(
        (m) => Math.hypot(m.actor.gx - w.player.gx, m.actor.gy - w.player.gy) < AMBUSH.BARK_BACK_RANGE - 0.3,
      );
      if (!barked && near) {
        w.player.face(dirFromGridVector(near.actor.gx - w.player.gx, near.actor.gy - w.player.gy));
        w.input.press();
        barked = true;
      }
      w.step();
    }
    return w;
  }],
];

function toTheFright(walk: (band: boolean) => BbWalk): BbWalk {
  const w = walk(true);
  w.step();
  for (let k = 0; k < 200 && w.ambush!.director.phase !== 'scare'; k++) w.step();
  return w;
}

function fright(w: BbWalk, barkEvery = 0): number {
  let t = 0;
  while (w.ambush!.director.phase === 'scare' && t < 10) {
    if (barkEvery > 0 && Math.round(t / DT) % Math.round(barkEvery / DT) === 0) w.input.press();
    w.step();
    t += DT;
  }
  return t;
}

/**
 * `bark_back` (.json + .bin): tests/barkBack.test.ts's walks (its park, its Zampano, its fake rules and world,
 * BB_LEVEL, BAND, Threats, Ambush, Presses) scripted as its it()s script them (BB_CASES: the actions, not the
 * expectations), each with Math.random the harness's stream seeded with 1 (the test leaves it unseeded) and counted.
 * A record after every inner step of `step(n)` and one more at the end of the case (after what it does outside a step:
 * the fright_once walk): the .bin holds BB_FIELDS per record (NaN for a band member or a pug there is not, cutBy 0 with
 * no band), the layout { fields, discrete, cases: [{ name, records, lines }] } the discrete line of each record
 * (BB_DISCRETE joined with "|").
 */
function barkBack(): Fixture {
  const values: number[] = [];
  const cases: unknown[] = [];
  for (const [name, script] of BB_CASES) {
    counted(1, (draws) => {
      const lines: string[] = [];
      const rec = (w: BbWalk) => {
        const p = w.player;
        const a = w.ambush;
        const pug = w.threats.pug;
        const m = (k: number) => a?.band[k]?.actor ?? null;
        values.push(p.gx, p.gy, p.stateDuration, a ? a.director.cutBy : 0, m(0)?.gx ?? NaN, m(0)?.gy ?? NaN,
          m(1)?.gx ?? NaN, m(1)?.gy ?? NaN, m(2)?.gx ?? NaN, m(2)?.gy ?? NaN, pug ? pug.gx : NaN, pug ? pug.gy : NaN);
        lines.push([
          p.facing, p.state, p.controllable, a ? a.director.phase : '-', ...HEARD.map((k) => w.heard[k]),
          w.piles.length, w.input.pending, w.input.taken, draws(), pug ? pug.state : '-', pug ? pug.hits : '-',
          a ? a.band.length : '-',
        ].map(String).join('|'));
      };
      const w = script((band) => bbWalk({ band }, rec));
      rec(w);
      cases.push({ name, records: lines.length, lines });
    });
  }
  const layout = { fields: BB_FIELDS, discrete: BB_DISCRETE, cases };
  return binary(AREA, 'bark_back', 'tests/barkBack.test.ts, ' + SRC, layout, values);
}

export function dump(): Fixture[] {
  return [...replay('replay', 'walk', STEPS), ...replay('starve', 'starve', STARVE_STEPS), barkBack()];
}
