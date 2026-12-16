/**
 * The player's fixtures (godot/src/systems/player/needs.gd, stride.gd; godot/src/entities/entity.gd, zampano.gd,
 * steed.gd; godot/tests/unit/test_needs.gd, test_zampano.gd, test_entity.gd), computed in the harness's Chromium with
 * the real src/systems/player/needs.ts, src/entities/entity.ts, zampano.ts and steed.ts on the booted game (its
 * textures registered, LEVEL_1's map loaded as the Green Zone loads it).
 * - `needs`: the four meters over seeded call sequences. For each meter and seed, a fresh meter and `Rng(seed)`
 *   (core/util/rng.ts) driving NEEDS_STEPS calls, drawn as `needsCall` says (Godot draws the same calls from the same
 *   Rng): one row per call, [meter, seed, step, op, returned ("" for undefined and null), the meter's state after it
 *   (Hunger: value, fraction, hungry; Digestion: meter, warning, warningLeft, due; Bladder: charges, canPee,
 *   regenFraction, canDrink, regen, drinkCooldown; Energy: value, exhausted, canRun, fraction, recovery)]; then rows
 *   ["poopOffset", vx, vy, x, y] and ["isHungry", hunger, result].
 * - `walk` (.json + .bin) and `walk_discrete`: Zampanò's 30-second walk on LEVEL_1's map: `new Zampano(90.5, 90.5)`,
 *   then WALK's segments in order (the .json's `segments`), 1800 steps of 1/60 s in all. A segment's events (`at`) are
 *   applied once before its first step; each of its `n` steps sets speedMul, noRun and guarding, then savePrev(),
 *   setIntent(mx, my, run, analog), updateMovement(1/60, map); a segment with `jitter` adds (r * 2 - 1) * jitter to mx,
 *   then to my, r drawn from one `Rng(WALK_SEED)` for the whole walk (Godot draws the same). Per step the .bin holds
 *   WALK_FIELDS (doubles, step after step) and `walk_discrete` one line: held|facing|state|anim|dir|frame|exhausted|
 *   trembleX|running|energyEvent|blink (booleans as 0/1, frame: animationFrame(definition, time) of the animator,
 *   blink: the body's alpha is not 1).
 * - `rest` (.json + .bin) and `rest_discrete`: the same records for what the walk leaves out, from (86.5, 92.5) through
 *   REST's segments (1400 steps, the walk's Rng and jitter rule): a long rest (every idle phase: idle, sit, sniff, sit,
 *   sniff), the states drink, poop and exit, a clip the skin lacks (STATE_ANIM's then), a fetch from the joystick, and a
 *   skin with no seated idle and no sniff ('cat': idle, then its missing clips falling back to idle).
 * - `ride`: a short mounted ride (mount('zampano'), RIDE's segments, a dismount, a walk on foot) from (86.5, 92.5):
 *   `segments` and, per step, [gx, gy, vx, vy, steed frame (-1 on foot), facingRight, saddle x, saddle y, anim, dir,
 *   body x, body y, cullBox w, shadow visible, mounted, energy].
 * - `animator`: a CharacterAnimator('zampano') through ANIMATOR_OPS: [op, args, then anim, dir, time, speed, frame,
 *   finished after it]; then the same for 'zampanoKnight'.
 * - `entity`: screenPoint, sync and screenRect of an Entity over seeded states: [prevX, prevY, prevZ, gx, gy, z, alpha,
 *   cull x, y, w, h, fade, point x, point y, position x, position y, rect x, y, w, h].
 */
import { COMBAT } from '../../../src/config';
import { LEVEL_1 } from '../../../src/content/levels/level1';
import { animationFrame } from '../../../src/core/assets/animationTiming';
import type { AnimName, CharacterKey } from '../../../src/core/assets/manifest';
import type { Dir8 } from '../../../src/core/math/projection';
import { Rng } from '../../../src/core/util/rng';
import { CharacterAnimator, Entity } from '../../../src/entities/entity';
import type { SteedScheme } from '../../../src/entities/steed';
import { Zampano, type ZState } from '../../../src/entities/zampano';
import { Bladder, Digestion, Energy, Hunger, isHungry, poopOffset, type Activity } from '../../../src/systems/player/needs';
import { loadLevel } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { Ground } from '../../../src/systems/world/tiles';
import { binary, d, enc, fixture, type Fixture } from './_lib';

const AREA = 'player';
const NEEDS_SRC = 'src/systems/player/needs.ts';
const ZAMPANO_SRC = 'src/entities/zampano.ts, src/entities/steed.ts, src/entities/entity.ts, src/systems/player/stride.ts';

// --- needs ------------------------------------------------------------------------------------------------------------

const NEEDS_STEPS = 260;
const NEEDS_SEEDS = [404, 4040];
/** The dt a call draws (rng.pick). */
const DTS = [1 / 60, 1 / 30, 0.1, 0.25, 0.5, 1, 3];
const ACTS: Activity[] = ['idle', 'walk', 'run'];

/** One meter's call drawn from `rng` and made; [op, returned]. Godot's test_needs.gd draws the same way. */
function needsCall(m: Hunger | Digestion | Bladder | Energy, rng: Rng): [string, unknown] {
  const r = rng.next();
  if (m instanceof Hunger) {
    if (r < 0.7) {
      const dt = rng.pick(DTS);
      const act = rng.pick(ACTS);
      return ['update', m.update(dt, act)];
    }
    if (r < 0.85) {
      m.feed(rng.range(0, 40));
      return ['feed', ''];
    }
    return ['lose', m.lose(rng.range(0, 60))];
  }
  if (m instanceof Digestion) {
    if (r < 0.55) return ['update', m.update(rng.pick(DTS)) ?? ''];
    if (r < 0.85) return ['add', m.add(rng.range(0, 45)) ?? ''];
    if (r < 0.93) return ['done', m.done() ?? ''];
    // The story puts a saved meter back, then resumes it (systems/campaign/belly.ts).
    if (rng.chance(0.5)) m.meter = rng.range(0, 250);
    return ['resume', m.resume() ?? ''];
  }
  if (m instanceof Bladder) {
    if (r < 0.6) {
      m.update(rng.pick(DTS));
      return ['update', ''];
    }
    if (r < 0.8) return ['use', m.use()];
    return ['drink', m.drink()];
  }
  const e = m as Energy;
  if (r < 0.85) {
    const dt = rng.pick(DTS);
    const act = rng.pick(ACTS);
    return ['update', e.update(dt, act) ?? ''];
  }
  if (r < 0.92) {
    e.recovery = rng.pick([1, 0.5, 2]);
    return ['recovery', ''];
  }
  e.refill();
  return ['refill', ''];
}

function meterState(m: Hunger | Digestion | Bladder | Energy): unknown[] {
  if (m instanceof Hunger) return [d(m.value), d(m.fraction), m.hungry];
  if (m instanceof Digestion) return [d(m.meter), m.warning, d(m.warningLeft), m.due];
  if (m instanceof Bladder) {
    const inside = m as unknown as { regen: number; drinkCooldown: number };
    return [d(m.charges), m.canPee, d(m.regenFraction), m.canDrink, d(inside.regen), d(inside.drinkCooldown)];
  }
  const e = m as Energy;
  return [d(e.value), e.exhausted, e.canRun, d(e.fraction), d(e.recovery)];
}

function needs(): Fixture {
  const rows: unknown[] = [];
  const makers: Array<[string, () => Hunger | Digestion | Bladder | Energy]> = [
    ['hunger', () => new Hunger()],
    ['digestion', () => new Digestion()],
    ['bladder', () => new Bladder()],
    ['energy', () => new Energy()],
  ];
  for (const [meter, make] of makers) {
    for (const seed of NEEDS_SEEDS) {
      const m = make();
      const rng = new Rng(seed);
      for (let step = 0; step < NEEDS_STEPS; step++) {
        const [op, ret] = needsCall(m, rng);
        rows.push([meter, seed, step, op, ret, ...meterState(m)]);
      }
    }
  }
  const values = [0, -0, NaN, 1, -1, 1e-300, -2.5, 0.0001, -0.0001, Infinity, -Infinity, 3.75];
  for (const vx of values) for (const vy of values) {
    const p = poopOffset(vx, vy);
    rows.push(['poopOffset', d(vx), d(vy), d(p.x), d(p.y)]);
  }
  for (const h of [-1, 0, 49.999, 50, 50.0000001, 100, NaN]) rows.push(['isHungry', d(h), isHungry(h)]);
  return fixture(AREA, 'needs', NEEDS_SRC, rows);
}

// --- the scripted walk ------------------------------------------------------------------------------------------------

const DT = 1 / 60;
const WALK_SEED = 4404;
const WALK_STEPS = 1800;
const A = 2 / Math.sqrt(5);
const B = 1 / Math.sqrt(5);
const H = Math.SQRT1_2;

type Event =
  | ['teleport', number, number]
  | ['knockback', number, number, number]
  | ['bounce', number, number]
  | ['bump', number]
  | ['action', ZState, number, string]
  | ['invulnerable', number]
  | ['push', number, number]
  | ['skin', CharacterKey]
  | ['mount', SteedScheme]
  | ['dismount'];

interface Segment {
  n: number;
  mx: number;
  my: number;
  jitter: number;
  run: boolean | 'scripted';
  analog: boolean;
  speedMul: number;
  noRun: boolean;
  guarding: boolean;
  at: Event[];
}

function seg(n: number, mx: number, my: number, o: Partial<Omit<Segment, 'n' | 'mx' | 'my'>> = {}): Segment {
  return { n, mx, my, jitter: 0, run: false, analog: false, speedMul: 1, noRun: false, guarding: false, at: [], ...o };
}

/** The walk: idle, keyboard and joystick walks (below and above 0.55), water, tall grass, a bush, the forest border run
 * into until he is exhausted, a scripted run, no-run and slow scenes, knockback, bounce, bump, push, the actions, the
 * shield, a tree, the seated idle, the joystick's hysteresis edge, the knight's guard and slash. */
function walkSegments(): Segment[] {
  const s: Segment[] = [
    seg(30, 0, 0),
    seg(40, H, -H),
    seg(40, -0.3, -0.25, { jitter: 0.06, analog: true }),
    seg(40, 0.5, -0.45, { jitter: 0.1, analog: true }),
    seg(10, 0, 0, { analog: true }),
    // Into the pond, north of the start.
    seg(60, 0.9 * A, -0.9 * B, { jitter: 0.04, analog: true, at: [['teleport', 90.5, 86.6]] }),
    // Through the tall grass.
    seg(50, A, -B, { at: [['teleport', 82.5, 88.5]] }),
    // Through the bush east of the start, then running into the forest border until tired.
    seg(30, A, B, { at: [['teleport', 91.2, 90.5]] }),
    seg(440, A, B + 0.12, { run: true }),
    seg(40, 0, 0),
    seg(50, -A, -B, { run: 'scripted' }),
    seg(30, -A, -B, { run: true, noRun: true }),
    seg(30, -A, -B, { speedMul: 0.6 }),
    seg(30, A, -B, { at: [['knockback', 1, -1, 6]] }),
    seg(30, A, B, { at: [['bounce', -1, 0.5]] }),
    seg(30, 0, 0, { at: [['bump', 0.4]] }),
    seg(40, -A, -B, { at: [['action', 'bark', 0.6, '']] }),
    seg(50, A, B, { at: [['action', 'pee', 0.7, '']] }),
    seg(50, 0, 0, { at: [['action', 'fetch', 0.8, '']] }),
    seg(30, -A, -B, { run: true, guarding: true }),
    seg(30, A, -B, { at: [['action', 'hurt', 0.5, ''], ['invulnerable', 1]] }),
    seg(35, 0, 0, { at: [['action', 'scared', 0.6, '']] }),
    seg(20, -A, B, { at: [['push', 2, 0]] }),
    // Into a tree.
    seg(50, 0.8 * A, -0.8 * B, { jitter: 0.03, analog: true, at: [['teleport', 89.62, 79.5]] }),
    seg(30, -A, -B, { at: [['action', 'sniff', 0.6, '']] }),
    seg(20, 0, 0, { at: [['action', 'eat', 0.3, '']] }),
    // At rest: standing, then sitting.
    seg(230, 0, 0),
    // The joystick held on the edge between E and SE (ground plane), wobbling: the facing's hysteresis.
    seg(90, 0.95, 0.1967, { jitter: 0.1, analog: true, at: [['teleport', 86.5, 92.5]] }),
    seg(40, 0.95, 0.1967, { jitter: 0.1 }),
    // The knight: the shield up (guard), a slash (its authored holds fitted to the action's time).
    seg(40, 0, 0, { guarding: true, at: [['skin', 'zampanoKnight']] }),
    seg(30, 0, 0, { at: [['action', 'bark', COMBAT.SWORD.ACTION_TIME, 'slash']] }),
  ];
  const used = s.reduce((a, x) => a + x.n, 0);
  if (used >= WALK_STEPS) throw new Error(`player.dump: the walk's segments take ${used} steps`);
  s.push(seg(WALK_STEPS - used, H, H, { run: true, at: [['skin', 'zampano']] }));
  return s;
}

/** What the walk leaves out (see the header: `rest`). */
function restSegments(): Segment[] {
  return [
    seg(800, 0, 0),
    seg(40, A, B, { at: [['action', 'drink', 0.5, '']] }),
    seg(40, -A, B, { at: [['action', 'poop', 0.5, '']] }),
    seg(30, A, -B, { at: [['action', 'exit', 0.3, '']] }),
    seg(30, -A, -B, { at: [['action', 'eat', 0.4, 'slash']] }),
    seg(30, A, B, { analog: true, at: [['action', 'fetch', 0.4, '']] }),
    seg(400, 0, 0, { at: [['skin', 'cat']] }),
    seg(30, -A, B, { run: true }),
  ];
}

function rideSegments(): Segment[] {
  return [
    seg(30, 0, 0, { at: [['mount', 'zampano']] }),
    seg(90, -A, -B, { run: true }),
    seg(30, 0, 0),
    seg(40, A, B, { run: true }),
    seg(20, A, B, { at: [['action', 'bark', 0.3, '']] }),
    seg(40, 0, 0),
    seg(20, A, -B, { at: [['dismount']] }),
  ];
}

function apply(z: Zampano, ev: Event): void {
  switch (ev[0]) {
    case 'teleport': z.setPosition(ev[1], ev[2]); break;
    case 'knockback': z.knockback(ev[1], ev[2], ev[3]); break;
    case 'bounce': z.bounce(ev[1], ev[2]); break;
    case 'bump': z.bump(ev[1]); break;
    case 'action': z.startAction(ev[1], ev[2], ev[3] ? (ev[3] as AnimName) : undefined); break;
    case 'invulnerable': z.invulnerable = ev[1]; break;
    case 'push': z.pushX = ev[1]; z.pushY = ev[2]; break;
    case 'skin': z.setSkin(ev[1]); break;
    case 'mount': z.mount(ev[1]); break;
    case 'dismount': z.dismount(); break;
  }
}

/** Plays the segments on `z`, calling `record` after each step. */
function play(z: Zampano, map: GameMap, segments: Segment[], rng: Rng, record: () => void): void {
  for (const sg of segments) {
    for (const ev of sg.at) apply(z, ev);
    for (let k = 0; k < sg.n; k++) {
      let mx = sg.mx;
      let my = sg.my;
      if (sg.jitter > 0) {
        mx += (rng.next() * 2 - 1) * sg.jitter;
        my += (rng.next() * 2 - 1) * sg.jitter;
      }
      z.speedMul = sg.speedMul;
      z.noRun = sg.noRun;
      z.guarding = sg.guarding;
      z.savePrev();
      z.setIntent(mx, my, sg.run, sg.analog);
      z.updateMovement(DT, map);
      record();
    }
  }
}

function greenZoneMap(): GameMap {
  const map = new GameMap(loadLevel(LEVEL_1));
  // The places the walk goes to are still what the walk means to reach.
  const want: Array<[string, boolean]> = [
    ['the pond', map.groundAt(90, 84) === Ground.Water],
    ['the tall grass', map.groundAt(82, 87) === Ground.TallGrass],
    ['the bush', map.propAt(92, 90)?.kind === 'bush'],
    ['the forest border', map.isBlockedTile(95, 90)],
    ['the tree', map.propAt(89, 77)?.kind === 'tree'],
  ];
  for (const [what, ok] of want) if (!ok) throw new Error(`player.dump: LEVEL_1 no longer has ${what} where the walk goes`);
  return map;
}

/** WALK_FIELDS, in the .bin's order per step. */
const WALK_FIELDS = ['gx', 'gy', 'vx', 'vy', 'motionX', 'motionY', 'energy', 'squashX', 'squashY', 'animTime', 'animSpeed'];

function frameOf(z: Zampano): number {
  return animationFrame(z.animator.definition, z.animator.time);
}

/** Zampanò from `start` through `segments` on LEVEL_1's map: `<name>` (.json + .bin, WALK_FIELDS per step) and
 * `<name>_discrete` (one line per step). */
function replay(name: string, start: [number, number], segments: Segment[]): Fixture[] {
  const map = greenZoneMap();
  const z = new Zampano(start[0], start[1]);
  const rng = new Rng(WALK_SEED);
  const steps = segments.reduce((a, x) => a + x.n, 0);
  const values: number[] = [];
  const lines: string[] = [];
  const b = (x: boolean) => (x ? '1' : '0');
  play(z, map, segments, rng, () => {
    values.push(z.gx, z.gy, z.vx, z.vy, z.motionX, z.motionY, z.energy.value, z.squashX, z.squashY, z.animator.time, z.animator.speed);
    lines.push([
      b(z.heldBack), z.facing, z.state, z.animator.anim, z.animator.dir, frameOf(z), b(z.energy.exhausted), z.trembleX,
      b(z.running), z.energyEvent ?? '', b(z.animator.sprite.alpha !== 1),
    ].join('|'));
  });
  if (lines.length !== steps) throw new Error(`player.dump: the ${name} took ${lines.length} steps`);
  const layout = { start: [d(start[0]), d(start[1])], seed: WALK_SEED, steps, fields: WALK_FIELDS, segments: enc(segments) };
  return [
    binary(AREA, name, ZAMPANO_SRC, layout, values),
    fixture(AREA, `${name}_discrete`, ZAMPANO_SRC, lines),
  ];
}

function walk(): Fixture[] {
  const segments = walkSegments();
  const steps = segments.reduce((a, x) => a + x.n, 0);
  if (steps !== WALK_STEPS) throw new Error(`player.dump: the walk takes ${steps} steps`);
  return replay('walk', [90.5, 90.5], segments);
}

function rest(): Fixture[] {
  return replay('rest', [86.5, 92.5], restSegments());
}

function ride(): Fixture {
  const map = greenZoneMap();
  const segments = rideSegments();
  const z = new Zampano(86.5, 92.5);
  const rng = new Rng(WALK_SEED);
  const rows: unknown[] = [];
  play(z, map, segments, rng, () => {
    const steed = (z as unknown as { steed: { frame: number; facingRight: boolean; saddle: { x: number; y: number } } | null }).steed;
    rows.push([
      d(z.gx), d(z.gy), d(z.vx), d(z.vy), steed ? steed.frame : -1, steed ? steed.facingRight : false,
      d(steed ? steed.saddle.x : 0), d(steed ? steed.saddle.y : 0), z.animator.anim, z.animator.dir,
      d(z.animator.sprite.x), d(z.animator.sprite.y), d(z.cullBox.w), z.shadow.visible, z.mounted, d(z.energy.value),
    ]);
  });
  return fixture(AREA, 'ride', ZAMPANO_SRC, { segments: enc(segments), steps: rows });
}

// --- the animator -----------------------------------------------------------------------------------------------------

type AnimOp = ['play', string, Dir8 | null, boolean] | ['update', number] | ['speed', number];

const ANIMATOR_OPS: AnimOp[] = [
  ['update', 0],
  ['update', DT],
  ['play', 'walk', 'NE', false],
  ...Array.from({ length: 40 }, (): AnimOp => ['update', DT]),
  ['play', 'walk', 'E', false],
  ['update', 0.3],
  ['speed', 1.7],
  ...Array.from({ length: 12 }, (): AnimOp => ['update', 1 / 30]),
  ['play', 'pee', null, true],
  ['speed', 1],
  ...Array.from({ length: 30 }, (): AnimOp => ['update', 0.05]),
  ['play', 'pee', 'SW', false],
  ['update', 0.5],
  ['play', 'slash', 'W', false],
  ['update', 0.2],
  ['play', 'bark', 'S', false],
  ...Array.from({ length: 15 }, (): AnimOp => ['update', DT]),
  ['play', 'bark', null, true],
  ['update', 0.1],
  ['play', 'tired', 'N', false],
  ['speed', 0.6],
  ...Array.from({ length: 20 }, (): AnimOp => ['update', 0.07]),
  ['play', 'sniff', 'NW', false],
  ['update', 12.345],
  ['play', 'nothing', 'SE', false],
  ['update', DT],
  ['play', 'sit', 'SE', false],
  ['speed', 2.5],
  ...Array.from({ length: 25 }, (): AnimOp => ['update', 0.04]),
  ['play', 'fetch', 'N', true],
  ['update', 1e-9],
  ['update', 7],
];

function animator(): Fixture {
  const rows: unknown[] = [];
  for (const key of ['zampano', 'zampanoKnight'] as CharacterKey[]) {
    const a = new CharacterAnimator(key);
    for (const op of ANIMATOR_OPS) {
      if (op[0] === 'play') {
        if (op[2] === null) a.play(op[1] as AnimName, undefined, op[3]);
        else a.play(op[1] as AnimName, op[2], op[3]);
      } else if (op[0] === 'update') a.update(op[1]);
      else a.speed = op[1];
      rows.push([key, enc(op), a.anim, a.dir, d(a.time), d(a.speed), animationFrame(a.definition, a.time), a.finished]);
    }
  }
  return fixture(AREA, 'animator', 'src/entities/entity.ts', rows);
}

// --- the entity's geometry --------------------------------------------------------------------------------------------

class Plain extends Entity {}

function entity(): Fixture {
  const rows: unknown[] = [];
  const rng = new Rng(4405);
  const e = new Plain();
  const row = (prevX: number, prevY: number, prevZ: number, gx: number, gy: number, z: number, alpha: number, cull: [number, number, number, number], fade: number) => {
    e.prevX = prevX;
    e.prevY = prevY;
    e.prevZ = prevZ;
    e.gx = gx;
    e.gy = gy;
    e.z = z;
    e.cullBox = { x: cull[0], y: cull[1], w: cull[2], h: cull[3] };
    e.fade = fade;
    const p = e.screenPoint(alpha);
    e.sync(alpha);
    const r = e.screenRect();
    rows.push([prevX, prevY, prevZ, gx, gy, z, alpha, ...cull, fade, p.x, p.y, e.position.x, e.position.y, r.x, r.y, r.w, r.h].map(d));
  };
  // Half pixels both ways: (gx - gy) * 16 and (gx + gy) * 8 on .5, positive and negative (Math.round: halves up).
  for (const [gx, gy] of [[0.53125, 0], [0, 0.53125], [-0.53125, 0], [0.0625, 0], [-0.03125, -0.03125], [1.03125, 0.03125], [-2.53125, -0.03125]]) {
    row(gx!, gy!, 0, gx!, gy!, 0, 1, [-16, -32, 32, 32], 1);
    row(gx!, gy!, 0.5, gx!, gy!, 0.5, 0.25, [-15, -32, 30, 35], 0.35);
  }
  for (let k = 0; k < 160; k++) {
    const pick = (lo: number, hi: number) => rng.range(lo, hi);
    const gx = pick(-5, 100);
    const gy = pick(-5, 100);
    row(gx + pick(-0.3, 0.3), gy + pick(-0.3, 0.3), pick(0, 2), gx, gy, pick(0, 3), rng.next(),
      [rng.int(-40, 0), rng.int(-90, 0), rng.int(1, 80), rng.int(1, 100)], rng.next());
  }
  return fixture(AREA, 'entity', 'src/entities/entity.ts', rows);
}

export function dump(): Fixture[] {
  return [needs(), ...walk(), ...rest(), ride(), animator(), entity()];
}
