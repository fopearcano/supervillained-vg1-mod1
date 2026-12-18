/**
 * 7.9's sacks in a walk: the game glue src/story/walk/sackRace.ts (godot/src/story/walk/sack_race.gd, class SackRace;
 * godot/tests/unit/test_sack_race_walk.gd) computed in the harness's Chromium on the booted game, as walk_step.dump.ts
 * and levels_5_6.dump.ts do: a StoryScene made over `__sv.game` with a test chapter of level 7 (its costumes and
 * palette; no bullies at the treats) and one sub-level 'T.1' whose script is the burned quarter's stage
 * (`setStage('burnedQuarter', { at: 'S', face: 'N' })`), the lamp carried (`carry('A LAMP')`, as 7.9's declared lamp)
 * and a plain walk with the race's hooks merged in (`walk({ objective, restartHere: true, ...race.walk() })`, the
 * errand's `restartHere`), over a fresh campaign with the `knight` ability (the SWORD is his), resized to W x H and
 * entered by hand (never pushed). The race is ch7's ASHES_SACKS (written in the fixture: the Godot test builds its def
 * from it). Math.random is the harness's stream seeded with SEED and counted; `game.audio.play`, `scene.say` and
 * `scene.notice` are wrapped to write down what they are asked (sounds with their options; says with their place;
 * notices with their colour).
 *
 * Each case's rows: [k, d, c] where `d` is the discrete record (compared exactly; "=" where it is the same as the
 * previous row's) and `c` the continuous values, in order (compared within 1e-6): the draws so far, his gx and gy, the
 * race's t, next and lock; each sack's x, y and sprintLeft; each runner's actor gx, gy (when it is on the stage); each
 * sack prop's gx, gy, fade, prevX, prevY and prevZ (the Map's order: where it was made shows in prevX/prevY until the
 * next step); each say's place made since the last row; the pointer's place; the pilot hint's target for skill 0.7,
 * then for skill 0 (`PILOT_CHASE * (0.5 + 0.5 * skill)`). `d`: the running step's kind; the race [started, last,
 * declared, lost, placed, doneWhen, kept, heaps, told's keys, before, saved [speed, noRun], the getters declared and
 * lost]; the posts and doors (once placed); the sacks [run, path, where, sprinted]; the runners [name, path, leg, the
 * sack's index (-1: none), on the stage, his behaviour's kind, to, speed, run, its keys in order]; the props [the
 * sack's index, the entity's class (HeadSack, PropEntity), z, depthBias, in the world, its sprite key, no map prop,
 * fadeable, its texture is the sack's variant 0]; `stage`, the sack props in the world (every PropEntity of the sack's
 * sprite: one left behind shows); the carried label [carrying, mouthFull]; his speedMul and noRun; the actors [name,
 * behaviour's kind, its face]; the restarts; the calls (['say', text, colour], ['notice', text, colour, delay]) and the
 * sounds ([name, options]) since the last row; the pointer [label, ring] and the hints [act, run] (null for none);
 * `performed` after a ['perform'] op.
 *
 * Case `race`: the race played whole by scripted inputs (a driver of the dump's own, worked out here from the scene as
 * it stands and written down: the Godot test replays them and works out nothing): each step k (1..steps) applies the
 * ops of step k first (['knock']: the walk's combat knocks him down, `combat.onKnockedDown()`, as after the KNOCKED
 * DOWN card; ['clear']: `race.clear(scene)`), then the stick (`game.input.override = { x, y, run }`, `moves` [k, x, y,
 * run] where it changes), the presses (`game.input.trigger(action)`, `presses` [k, action]), `game.input.update(1/60)`,
 * `scene.update(1/60)`, `scene.render(1, 1/60)`, then the record. A row is written at step 0 (after enter), at every
 * step whose `d` differs from the last row's, and every EVERY steps. The driver: a bark with nothing in reach; run 0
 * touched, carried with his mouth full (bark twice: MMPH and its notice once; SCENE; a swing while carrying), to the
 * pile; run 1 barked at, carried toward the second post, knocked down on the way (THE SACK FALLS, picked up again after
 * REPICK), declared there; run 2 cut with the sword and carried to the first post; Watson's run (3) barked at (OOPS,
 * MAN.) and the others as PLAN says (touched, barked at, or let go to the quay: A SACK GOT AWAY), each carried to the
 * pile; when every run is over (doneWhen), ['clear'] and a few steps more.
 *
 * Cases `direct` and `clear`: ops applied in turn on a scene left still (no stick), a row after each (k: the op's
 * index): ['update', n] (n steps as above), ['at', x, y], ['mark', m, dx, dy] (him on a marker), ['nearSack', i, dx,
 * dy] (him beside the i-th sack), ['set', field, v] (the race's state: next, started), ['fade', actor, v] (an actor's
 * fade), ['sackTo', i] (the i-th sack on its runner's goal: the pilot's ahead with d = 0), ['toLeg', actor] (an actor
 * on its goal: it arrives at its next step), ['blow', kind] (onBlow), ['perform', mode] (onPerform: its answer is
 * `performed`), ['knock'] (onKnockedDown), ['restore'] (the private `restore`), ['clear'], ['player', speedMul, noRun
 * (1 or 0)] (his pace as a walk's `speed` or `noRun` would set it: what a pick-up saves and `restore` gives back),
 * ['remove', actor] (`scene.removeActor`: a runner's actor gone from the stage behind the race's back).
 */
import { ASHES_SACKS } from '../../../src/content/campaign/chapters/ch7';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { textures } from '../../../src/core/assets';
import { ensureCharacters } from '../../../src/core/assets/build';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { spriteName, type CharacterKey } from '../../../src/core/assets/manifest';
import type { Actor, Point } from '../../../src/entities/actor';
import type { Entity } from '../../../src/entities/entity';
import { PropEntity } from '../../../src/entities/prop';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StoryHooks } from '../../../src/story/engine/storyScene';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { carry, carrying, mouthFull } from '../../../src/story/steps/carry';
import { call } from '../../../src/story/steps/control';
import { SackRace, type SackRaceDef } from '../../../src/story/walk/sackRace';
import { walk, type WalkState } from '../../../src/story/walk/walkStep';
import { newCampaign } from '../../../src/systems/campaign/rules';
import type { Sack, SackRaceState } from '../../../src/systems/story/sackRace';
import { C } from '../../../src/ui/widgets/retro';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'sack_race_walk';
const SRC = 'src/story/walk/sackRace.ts';
const DT = 1 / 60;
const W = 216;
const H = 400;
const SEED = 1;
/** A row of the race at least this often (steps), besides every change. */
const EVERY = 30;
/** The race's steps at most (it ends a little after every run is over). */
const MAX_STEPS = 6000;
const OBJECTIVE = 'STOP THE SACKS';
/** The skills the pilot hints are asked for. */
const SKILLS = [0.7, 0];

interface Sv {
  game: Game;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

type Hooks = ReturnType<SackRace['walk']>;

/** The race's private members the dump reads. */
interface RacePriv {
  s: SackRaceState;
  runners: { name: string; path: number; leg: number; sack: Sack | null }[];
  props: Map<Sack, Entity>;
  told: Set<string>;
  heaps: number[];
  posts: Point[];
  starts: Point[];
  placed: boolean;
  before: string | null;
  saved: { speed: number; noRun: boolean };
  restore(ctx: StoryScene): void;
}

interface WalkPriv {
  w: WalkState;
  combat: { onKnockedDown: (() => void) | null };
}

interface ScenePriv {
  runner: { current: Step | null };
}

type Op = [string, ...(number | string)[]];

/** The scene, its race, and what the wrappers write down. */
interface Play {
  scene: StoryScene;
  race: SackRace;
  hooks: Hooks;
  walks: Step[];
  calls: unknown[][];
  sounds: unknown[];
  draws: () => number;
  pilots: Autopilot[];
}

function priv(race: SackRace): RacePriv {
  return race as unknown as RacePriv;
}

/** The running walk (a resumed one's inner step), or null. */
function walkOf(scene: StoryScene): WalkPriv | null {
  let cur = (scene as unknown as ScenePriv).runner.current as unknown as { inner?: Step; constructor: { name: string } } | null;
  if (cur && cur.constructor.name === 'ResumeStep') cur = cur.inner as unknown as typeof cur;
  return cur && cur.constructor.name === 'WalkStep' ? (cur as unknown as WalkPriv) : null;
}

/** A scene over the page's game on the burned quarter, with the race's walk (see the header). */
function makePlay(game: Game, draws: () => number): Play {
  const race = new SackRace(ASHES_SACKS);
  const hooks = race.walk();
  const walks: Step[] = [];
  const script = (): Step[] => {
    const wk = walk({ objective: OBJECTIVE, restartHere: true, ...race.walk() });
    walks.push(wk);
    return [call((ctx) => ctx.setStage('burnedQuarter', { at: 'S', face: 'N' })), carry('A LAMP'), wk];
  };
  const sub: SubLevelDef = { id: 'T.1', title: 'Test scene', happens: 'A TEST.', source: 'ADAPTATION', script };
  const chapter = {
    number: 7, title: 'Test level', intro: 'A TEST.', cast: 'NOBODY', theme: 'constantinople', music: 'level7', subLevels: [sub],
    professor: { text: 'A TEST.' },
  } as unknown as ChapterDef;
  const state = newCampaign();
  state.abilities.push('knight');
  const storyHooks: StoryHooks = { onFinished: () => {}, onMenu: () => {} };
  const scene = new StoryScene(game, state, chapter, sub, storyHooks);
  const calls: unknown[][] = [];
  const sayWas = scene.say.bind(scene);
  scene.say = (text: string, at: Point, color: string = C.white) => {
    calls.push(['say', text, color, at.x, at.y]);
    sayWas(text, at, color);
  };
  const noticeWas = scene.notice.bind(scene);
  scene.notice = (text: string, color: string = C.yellow, delay = 0) => {
    calls.push(['notice', text, color, delay]);
    noticeWas(text, color, delay);
  };
  const pilots = SKILLS.map((skill) => new Autopilot({ choice: 'first', skill, ending: 'knight' }));
  return { scene, race, hooks, walks, calls, sounds: [], draws, pilots };
}

/** The row's discrete record and continuous values (see the header). */
function snapshot(pl: Play, extra: Record<string, unknown>): { d: Record<string, unknown>; c: number[] } {
  const { scene, race, hooks } = pl;
  const r = priv(race);
  const s = r.s;
  const p = scene.player;
  const idx = (k: Sack | null): number => (k ? s.sacks.indexOf(k) : -1);
  const c: number[] = [pl.draws(), p.gx, p.gy, s.t, s.next, s.lock];
  for (const k of s.sacks) c.push(k.x, k.y, k.sprintLeft);
  const runners = r.runners.map((x) => {
    const a = scene.actors.get(x.name);
    if (a) c.push(a.gx, a.gy);
    const b = a ? (a.behavior as { kind: string; to?: Point; speed?: number; run?: boolean }) : null;
    return [x.name, d(x.path), d(x.leg), idx(x.sack), !!a, b ? b.kind : null,
      b && b.to ? [d(b.to.x), d(b.to.y)] : null, b && b.speed !== undefined ? d(b.speed) : null,
      b ? (b.run ?? null) : null, b ? Object.keys(b) : null];
  });
  const entities = scene.world?.entities ?? [];
  const sackTexture = textures.get(spriteName('sack', 0));
  const props = [...r.props].map(([k, e]) => {
    c.push(e.gx, e.gy, e.fade, e.prevX, e.prevY, e.prevZ);
    const pe = e as PropEntity;
    return [idx(k), e.constructor.name, d(e.z), d(e.depthBias), entities.includes(e), pe.kind, pe.mapProp === null,
      e.fadeable, pe.sprite.texture === sackTexture];
  });
  const stage = entities.filter((e) => e instanceof PropEntity && e.kind === 'sack').length;
  const calls = pl.calls.splice(0).map((x) => {
    if (x[0] === 'say') {
      c.push(x[3] as number, x[4] as number);
      return x.slice(0, 3);
    }
    return x;
  });
  const w = walkOf(scene)?.w ?? null;
  const pt = hooks.pointer!(scene, w as WalkState);
  if (pt) c.push(pt.at.x, pt.at.y);
  const hints = pl.pilots.map((ap) => {
    const h = hooks.pilot!(scene, w as WalkState, ap);
    if (!h) return null;
    c.push(h.target!.x, h.target!.y);
    return [h.act ?? null, h.run ?? null];
  });
  const cur = (scene as unknown as ScenePriv).runner.current;
  const out: Record<string, unknown> = {
    kind: cur ? cur.constructor.name : null,
    race: [s.started, s.last, s.declared, s.lost, r.placed, hooks.doneWhen!(scene, w as WalkState), race.kept, r.heaps.slice(),
      [...r.told], r.before, [d(r.saved.speed), r.saved.noRun], race.declared, race.lost],
    posts: r.posts.map((q) => [d(q.x), d(q.y)]),
    starts: r.starts.map((q) => [d(q.x), d(q.y)]),
    sacks: s.sacks.map((k) => [k.run, k.path, k.where, k.sprinted]),
    runners,
    props,
    stage,
    label: [carrying(scene), mouthFull(scene)],
    player: [d(p.speedMul), p.noRun],
    actors: [...scene.actors.entries()].map(([n, a]) => [n, a.behavior.kind, (a.behavior as { face?: string }).face ?? null]),
    restarts: scene.metrics.restarts,
    calls,
    sounds: pl.sounds.splice(0),
    pointer: pt ? [pt.label, pt.ring ?? null] : null,
    hints,
    ...extra,
  };
  return { d: out, c };
}

/** Runs `fn` with the game's audio.play wrapped (sounds written down with their options) and put back after. */
function withSounds<T>(game: Game, sounds: () => unknown[], fn: () => T): T {
  const audio = game.audio;
  const playWas = audio.play;
  audio.play = ((name: string, opts?: Record<string, unknown>) => {
    sounds().push([name, enc(opts ?? {})]);
    return (playWas as (this: unknown, a: string, b?: unknown) => unknown).call(audio, name, opts);
  }) as typeof audio.play;
  try {
    return fn();
  } finally {
    audio.play = playWas;
  }
}

/** Runs a case: a fresh play, counted draws, the sounds written down; `body` steps it and returns its rows. */
function runCase(name: string, body: (pl: Play) => Record<string, unknown>): Record<string, unknown> {
  const game = sv().game;
  return seeded(SEED, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    let pl: Play | null = null;
    try {
      pl = makePlay(game, () => n);
      const play = pl;
      game.input.clearPending();
      game.input.override = null;
      return withSounds(game, () => play.sounds, () => {
        play.scene.resize(W, H);
        play.scene.enter();
        if (play.walks.length !== 1) throw new Error(`sack_race_walk ${name}: ${play.walks.length} walks`);
        const out = body(play);
        play.scene.exit();
        return { name, ...out };
      });
    } finally {
      Math.random = inner;
      game.input.clearPending();
      game.input.override = null;
    }
  });
}

/** The rows' "=" (a `d` the same as the previous row's, by its JSON). */
function rowWriter(): { rows: unknown[]; write: (k: number, snap: { d: Record<string, unknown>; c: number[] }, force: boolean) => boolean } {
  const rows: unknown[] = [];
  let last = '';
  return {
    rows,
    write(k, snap, force) {
      const text = JSON.stringify(snap.d);
      const changed = text !== last;
      if (!changed && !force) return false;
      rows.push([k, changed ? JSON.parse(JSON.stringify(enc(snap.d))) : '=', snap.c.map(d)]);
      last = text;
      return true;
    },
  };
}

// ------------------------------------------------------------------ the race, played whole

/** How each run is met: touched, barked at, cut with the sword or let go; where its sack is carried. */
const PLAN: Record<number, { method: 'touch' | 'bark' | 'sword' | 'let'; post: number; knock?: boolean }> = {
  0: { method: 'touch', post: 0 },
  1: { method: 'bark', post: 2, knock: true },
  2: { method: 'sword', post: 1 },
  3: { method: 'bark', post: 0 },
  4: { method: 'let', post: 0 },
  5: { method: 'touch', post: 0 },
  6: { method: 'let', post: 0 },
  7: { method: 'bark', post: 0 },
};

/** Steers toward targets along findPath's tiles (walk_step.dump.ts's Nav), the stick's angle in 1/128 turns. */
class Nav {
  private readonly finder = new Autopilot();
  private path: number[] = [];
  private key = '';
  private age = 0;
  private lastQ = NaN;
  private lastV: [number, number] = [0, 0];

  steer(scene: StoryScene, target: Point, arrive: number): [number, number] | null {
    const p = scene.player;
    const map = scene.world!.map;
    if (Math.hypot(target.x - p.gx, target.y - p.gy) <= arrive) return null;
    const ti = Math.floor(target.x);
    const tj = Math.floor(target.y);
    const key = `${ti},${tj}`;
    if (key !== this.key || --this.age <= 0 || !this.path.length) {
      this.key = key;
      this.age = 20;
      this.path = this.finder.findPath(scene, Math.floor(p.gx), Math.floor(p.gy), ti, tj);
    }
    let wp: Point = target;
    while (this.path.length) {
      const k = this.path[0]!;
      const i = k % map.width;
      const j = (k - i) / map.width;
      const cc = { x: i + 0.5, y: j + 0.5 };
      if (Math.hypot(cc.x - p.gx, cc.y - p.gy) < 0.45 && this.path.length > 1) {
        this.path.shift();
        continue;
      }
      wp = this.path.length === 1 ? target : cc;
      break;
    }
    const dx = wp.x - p.gx;
    const dy = wp.y - p.gy;
    const sx = dx - dy;
    const sy = (dx + dy) / 2;
    if (Math.hypot(sx, sy) < 1e-6) return null;
    const q = Math.round(Math.atan2(sy, sx) / ((2 * Math.PI) / 128));
    if (q !== this.lastQ) {
      this.lastQ = q;
      const a = (q * 2 * Math.PI) / 128;
      this.lastV = [Math.cos(a), Math.sin(a)];
    }
    return this.lastV;
  }
}

function raceCase(): Record<string, unknown> {
  return runCase('race', (pl) => {
    const { scene, race, hooks } = pl;
    const game = sv().game;
    const r = priv(race);
    const nav = new Nav();
    const out = rowWriter();
    const moves: unknown[] = [];
    const presses: unknown[] = [];
    const ops: unknown[] = [];
    let lastMove = '';
    /** The driver's own state. */
    const st = { mouth: -1, firstPicked: -1, pickedAt: -1, held: -1, knocked: false, lastPress: -100, doneAt: -1 };
    out.write(0, snapshot(pl, {}), true);
    let k = 1;
    for (; k <= MAX_STEPS; k++) {
      const s = r.s;
      const p = scene.player;
      const me = { x: p.gx, y: p.gy };
      const press: string[] = [];
      const stepOps: string[] = [];
      let v: [number, number] | null = null;
      let run = false;
      const dist = (q: Point): number => Math.hypot(q.x - me.x, q.y - me.y);
      const held = s.sacks.find((x) => x.where === 'carried') ?? null;
      const w = walkOf(scene);
      if (st.doneAt < 0 && w && hooks.doneWhen!(scene, w.w)) st.doneAt = k;
      if (st.doneAt >= 0) {
        // Every run is over: the race cleared a little after, then a few steps more.
        if (k === st.doneAt + 60) stepOps.push('clear');
        if (k > st.doneAt + 90) break;
      } else if (k === 120) {
        // A bark with nothing in reach.
        press.push('bark');
      } else if (held) {
        const plan = PLAN[held.run]!;
        if (st.held !== held.run) {
          st.held = held.run;
          st.pickedAt = k;
        }
        if (st.firstPicked < 0) st.firstPicked = k;
        const since = k - st.firstPicked;
        if (held.run === 0 && since <= 60) {
          // His mouth full: bark, bark again, the scene's action, a swing; standing still.
          if (since === 1 || since === 13) press.push('bark');
          if (since === 25) press.push('pee');
          if (since === 37) press.push('strike');
        } else {
          if (plan.knock && !st.knocked && k - st.pickedAt >= 45) {
            st.knocked = true;
            stepOps.push('knock');
          }
          v = nav.steer(scene, r.posts[plan.post]!, 0.3);
        }
      } else {
        const lying = s.sacks.filter((x) => x.where === 'lying').sort((a, b) => dist(a) - dist(b))[0];
        if (lying) {
          v = nav.steer(scene, lying, 0.05);
          run = true;
        } else {
          const chase = s.sacks.filter((x) => x.where === 'running' && PLAN[x.run]!.method !== 'let')[0];
          if (chase) {
            const plan = PLAN[chase.run]!;
            const dd = dist(chase);
            run = true;
            v = nav.steer(scene, chase, 0.05);
            if (plan.method === 'bark' && dd <= 2.4 && k - st.lastPress >= 20) {
              press.push('bark');
              st.lastPress = k;
            }
            if (plan.method === 'sword' && dd <= 1.3 && k - st.lastPress >= 20) {
              press.push('strike');
              st.lastPress = k;
            }
          } else {
            // Nothing to chase: wait by the pile, out of the runners' ways.
            v = nav.steer(scene, r.posts.length ? r.posts[0]! : me, 0.3);
          }
        }
      }
      for (const op of stepOps) {
        ops.push([k, op]);
        if (op === 'knock') walkOf(scene)!.combat.onKnockedDown!();
        if (op === 'clear') race.clear(scene);
      }
      const ov = { x: v ? v[0] : 0, y: v ? v[1] : 0, run };
      const mv = JSON.stringify([d(ov.x), d(ov.y), ov.run]);
      if (mv !== lastMove) {
        moves.push([k, d(ov.x), d(ov.y), ov.run]);
        lastMove = mv;
      }
      game.input.override = ov;
      for (const a of press) {
        presses.push([k, a]);
        game.input.trigger(a as 'bark');
      }
      game.input.update(DT);
      scene.update(DT);
      scene.render(1, DT);
      out.write(k, snapshot(pl, {}), k % EVERY === 0 || stepOps.length > 0);
    }
    if (st.doneAt < 0) throw new Error(`sack_race_walk race: not over after ${MAX_STEPS} steps`);
    return { steps: k - 1, every: EVERY, moves, presses, ops, rows: out.rows };
  });
}

// ------------------------------------------------------------------ ops on a scene left still

function opsCase(name: string, list: Op[]): Record<string, unknown> {
  return runCase(name, (pl) => {
    const { scene, race, hooks } = pl;
    const game = sv().game;
    const r = priv(race);
    const out = rowWriter();
    list.forEach((op, k) => {
      const w = walkOf(scene)?.w ?? null;
      const extra: Record<string, unknown> = {};
      const num = (n: number): number => op[n] as number;
      switch (op[0]) {
        case 'update':
          for (let s = 0; s < num(1); s++) {
            game.input.update(DT);
            scene.update(DT);
            scene.render(1, DT);
          }
          break;
        case 'at':
          scene.player.setPosition(num(1), num(2));
          break;
        case 'mark': {
          const m = scene.marker(op[1] as string);
          scene.player.setPosition(m.x + num(2), m.y + num(3));
          break;
        }
        case 'nearSack': {
          const s = r.s.sacks[num(1)]!;
          scene.player.setPosition(s.x + num(2), s.y + num(3));
          break;
        }
        case 'set':
          (r.s as unknown as Record<string, number>)[op[1] as string] = num(2);
          break;
        case 'fade':
          scene.actor(op[1] as string).fade = num(2);
          break;
        case 'sackTo': {
          const s = r.s.sacks[num(1)]!;
          const rr = r.runners.find((x) => x.sack === s)!;
          const to = (scene.actor(rr.name).behavior as { to: Point }).to;
          s.x = to.x;
          s.y = to.y;
          break;
        }
        case 'toLeg': {
          const a: Actor | undefined = scene.actors.get(op[1] as string);
          const to = a ? (a.behavior as { to?: Point }).to : undefined;
          if (a && to) a.setPosition(to.x, to.y);
          break;
        }
        case 'blow':
          hooks.onBlow!(scene, w as WalkState, op[1] as 'bark');
          break;
        case 'perform':
          extra.performed = hooks.onPerform!(scene, w as WalkState, op[1] as 'bark');
          break;
        case 'knock':
          hooks.onKnockedDown!(scene, w as WalkState);
          break;
        case 'restore':
          r.restore(scene);
          break;
        case 'clear':
          race.clear(scene);
          break;
        case 'player':
          scene.player.speedMul = num(1);
          scene.player.noRun = num(2) !== 0;
          break;
        case 'remove':
          scene.removeActor(op[1] as string);
          break;
        default:
          throw new Error(`sack_race_walk ${name}: unknown op ${op[0]}`);
      }
      out.write(k, snapshot(pl, extra), true);
    });
    return { ops: list.map((o) => o.map((x) => (typeof x === 'number' ? d(x) : x))), rows: out.rows };
  });
}

/**
 * Every event of the glue on its own: the walk placed (pointer and hints null before); run 0 and run 1 started (their
 * head sacks: a 120 px man's z), followed, one's fade taken; the pilot's ahead with d = 0 (the sack on its runner's
 * goal); a sprint; a swing out of reach, a bark in reach (the line); run 1 cut with the sword; two sacks lying, the
 * nearer picked up (the lamp's label kept aside); the pointer and the hints between two posts exactly as far (the first
 * of them); onPerform for each mode (MMPH and its notice once); `restore` by hand
 * (the label back, the sack still carried: declared, the label goes); the second picked up and knocked down (THE SACK
 * FALLS; not picked up again before REPICK), declared at the first post; runs 2 and 3 (Watson, a dog: z 24; OOPS, MAN.)
 * started, run 2 let go to the quay leg by leg (A SACK GOT AWAY), Watson's sack declared at the second post; runs 4 to
 * 7 declared at the pile (the heap's fifth place is its first again; kept from the fifth declared; doneWhen at the
 * last).
 */
const DIRECT: Op[] = [
  ['update', 0],
  ['update', 3],
  ['at', 8.5, 30],
  ['set', 'next', 0],
  ['update', 1],
  ['update', 20],
  ['set', 'next', 0],
  ['update', 1],
  ['fade', 'sackRunner0', 0.5],
  ['update', 1],
  ['sackTo', 0],
  ['nearSack', 0, 0, 0],
  ['update', 1],
  ['nearSack', 0, 2.5, 0],
  ['update', 1],
  ['blow', 'sword'],
  ['nearSack', 0, 1.5, 0],
  ['blow', 'bark'],
  ['update', 1],
  ['nearSack', 1, 1.2, 0],
  ['blow', 'sword'],
  ['update', 1],
  ['nearSack', 0, 0, 0],
  ['update', 1],
  ['at', 22.5, 20.5],
  ['perform', 'bark'],
  ['perform', 'bark'],
  ['perform', 'scene'],
  ['perform', 'sword'],
  ['perform', 'shield'],
  ['perform', 'look'],
  ['restore'],
  ['update', 1],
  ['mark', '0', 0, 0],
  ['update', 1],
  ['perform', 'bark'],
  ['nearSack', 1, 0, 0],
  ['update', 1],
  ['knock'],
  ['update', 30],
  ['update', 31],
  ['at', 22.5, 12],
  ['update', 1],
  ['at', 4.5, 45.5],
  ['set', 'next', 0],
  ['update', 1],
  ['set', 'next', 0],
  ['update', 1],
  ['update', 5],
  ['nearSack', 3, 1, 0],
  ['blow', 'bark'],
  ['toLeg', 'sackRunner2'],
  ['update', 2],
  ['toLeg', 'sackRunner2'],
  ['update', 2],
  ['toLeg', 'sackRunner2'],
  ['update', 2],
  ['nearSack', 3, 0, 0],
  ['update', 1],
  ['at', 22.5, 29.5],
  ['update', 1],
  ['at', 4.5, 45.5],
  ['set', 'next', 0],
  ['update', 1],
  ['nearSack', 4, 1, 0],
  ['blow', 'bark'],
  ['nearSack', 4, 0, 0],
  ['update', 1],
  ['mark', '0', 0, 0],
  ['update', 1],
  ['at', 4.5, 45.5],
  ['set', 'next', 0],
  ['update', 1],
  ['nearSack', 5, 1, 0],
  ['blow', 'bark'],
  ['nearSack', 5, 0, 0],
  ['update', 1],
  ['mark', '0', 0, 0],
  ['update', 1],
  ['at', 4.5, 45.5],
  ['set', 'next', 0],
  ['update', 1],
  ['nearSack', 6, 1, 0],
  ['blow', 'bark'],
  ['nearSack', 6, 0, 0],
  ['update', 1],
  ['mark', '0', 0, 0],
  ['update', 1],
  ['at', 4.5, 45.5],
  ['set', 'next', 0],
  ['update', 1],
  ['nearSack', 7, 1, 0],
  ['blow', 'bark'],
  ['nearSack', 7, 0, 0],
  ['update', 1],
  ['mark', '0', 0, 0],
  ['update', 1],
  ['update', 1],
];

/**
 * `clear()` with a sack running (its runner and head sack), two lying, one carried and the runners who dropped theirs
 * running on: they leave the stage, the lying sacks' props too, his label and pace come back, the heap at the pile
 * stays; then the race goes on without them (the rules' sacks are as they were). On the way: his pace set as a walk's
 * `speed` and `noRun` would (0.8, no running) before the first pick-up, so what it saves and what `restore` gives back
 * are not the defaults; a runner's actor removed behind the race's back (`update` drops the runner, his head sack stays
 * where he was) and his sack, still running for the rules, barked at with no runner to say a line.
 */
const CLEAR: Op[] = [
  ['update', 3],
  ['at', 8.5, 30],
  ['set', 'next', 0],
  ['update', 1],
  ['set', 'next', 0],
  ['update', 1],
  ['nearSack', 0, 1, 0],
  ['blow', 'bark'],
  ['player', 0.8, 1],
  ['nearSack', 0, 0, 0],
  ['update', 1],
  ['mark', '0', 0, 0],
  ['update', 1],
  ['nearSack', 1, 1, 0],
  ['blow', 'bark'],
  ['at', 4.5, 45.5],
  ['set', 'next', 0],
  ['update', 1],
  ['nearSack', 2, 1, 0],
  ['blow', 'bark'],
  ['nearSack', 2, 0, 0],
  ['update', 1],
  ['at', 4.5, 45.5],
  ['set', 'next', 0],
  ['update', 1],
  ['update', 5],
  ['remove', 'sackRunner3'],
  ['update', 1],
  ['set', 'next', 0],
  ['update', 1],
  ['update', 5],
  ['nearSack', 3, 1, 0],
  ['blow', 'bark'],
  ['update', 1],
  ['clear'],
  ['update', 1],
  ['update', 5],
];

export async function dump(): Promise<Fixture[]> {
  const keys = ['pilgrim', 'crowdA', 'knight', 'venetian', 'watson'] as CharacterKey[];
  await ensureCharacters(keys);
  const def: SackRaceDef = ASHES_SACKS;
  const head = { seed: SEED, w: W, h: H, bank: environmentArtBank(), objective: OBJECTIVE, skills: SKILLS.map(d), sacks: enc(def) };
  return [
    fixture(AREA, 'direct', SRC, { ...head, case: opsCase('direct', DIRECT) }),
    fixture(AREA, 'clear', SRC, { ...head, case: opsCase('clear', CLEAR) }),
    fixture(AREA, 'race', SRC, { ...head, case: raceCase() }),
  ];
}
