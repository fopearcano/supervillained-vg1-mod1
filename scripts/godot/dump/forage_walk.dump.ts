/**
 * The story walk's forage (src/story/walk/forage.ts; godot/src/story/walk/forage.gd, class Forage;
 * godot/tests/unit/test_forage_walk.gd), recorded in the harness's Chromium with the real Forage on real StoryScenes
 * made over the booted game (never pushed, never entered: `new StoryScene(game, newCampaign(), chapter, sub, hooks)`,
 * resized 216 x 400, `setStage(key, {})`: the player at the stage's S marker), Math.random the harness's stream seeded
 * and counted (`counted`). Nothing here changes src/.
 *
 * - `laid`: the treats each walking sub-level lays on each stage its scripts set, so the seed
 *   (forageSeed(sub.id, mapKey)) and the Green Zone's placement agree end to end. The sub-levels and their stages are
 *   read from the chapters' sources (Vite's `?raw`): every sub-level whose block in src/content/campaign/chapters/chN.ts
 *   calls walk, errand, followLeader, lullWalk or bandWalk (1.0, the Green Zone walk, and 5.4 do not), with the stages
 *   its `stage('key'` and `setStage('key'` calls name, in order of first mention. One scene per sub-level, over its real
 *   chapter; each stage set in turn (the stage before is left: Forage.of makes a new layer), then the first walk's
 *   `begin` from S with no goal and no things: { sub, level, stages: [{ key, start: [x, y], count (treatCount of the
 *   ground reachable from S), treats: [[x, y, phase]...] }] }.
 * - `run_digest`, `run_raid`, `run_kit`: scripted runs driving a Forage as WalkStep does (`begin`, `update` each step
 *   with squat true, `barked`, `end`), the scene's world stepped as StoryScene.update steps it (world.beginStep, the
 *   script's action, forage.update, player.updateMovement, every actor's step, world.endStep), the player moved by
 *   world.teleport. Each run's actions are rules over its own state (the nearest treat, the raider's place), written the
 *   same way in the Godot test, so both sides act alike while they agree. Recorded: `rows` (every EVERY-th step, and
 *   after each loop of steps, k then the number of steps done): [k, treats, piles, digestion, warning, player gx, gy, state, draws so far, raider (null or [gx, gy,
 *   fled (null or seconds), barks, held, best, target index (-1 none), jeer, line]), kit (null or [gx, gy, reveal,
 *   scented, follow (null or bool), chase]), the hiding place (null or [x, y]), advice (pilotAdvice: [target x, y
 *   (null), bark])]; `events`: [k, kind,
 *   ...] for each notice (text, colour, delay), sayOver (who's name, text, colour), sound played, showcase (sprite,
 *   caption), in order; `marks`: [k, what, value] snapshots (the treats and piles at a stage change, the kit's place,
 *   the debugState at the run's end).
 *   - digest: 1.2 (level 1); belly.digestion set to MAX - 1.5 treats; on 'neighborhood' he is teleported onto the
 *     nearest treat every EAT_EVERY steps while free (eats, the warning, the hiding place and its tip, the squat and the
 *     pile, piles stepped); the walk ends; the meter set to MAX + 5 (a warning carried over) and 'study' set (the
 *     neighborhood left: its treats and piles kept), a walk there (the warning resumed, no tip again); then
 *     'neighborhood' again (as left: no treats laid again, the piles at their age; the meter set to MAX + 5 again: the
 *     warning resumed by a bush, no tip again) with a goal and a thing on its treats (clearAround), and a walk.
 *     Before the first stage is left he eats EAT_LIMIT treats only (the rest stay for the visit again).
 *   - raid: 2.2 (level 2, Jack at the treats) on 'fair', raiders on: the bully comes after AFTER s, aims, eats, jeers;
 *     a bark from afar; then the player teleported beside him barks twice (BARKS): YELP, he runs home and fades; dismissed,
 *     the next comes AGAIN s later and is left at it; the walk ends (he goes).
 *   - kit: 2.2 on 'tourney' with the kit piece 'pennon': hidden; the player walked toward it in STRIDE steps (eating
 *     what lies on the way): shown, scented (the sniff, the notice, the wisps), the autopilot's follow roll, found (the
 *     star, the showcase); then a replay (a new scene with 'pennon' found): nothing hidden.
 */
import { DIGESTION, TREAT } from '../../../src/config';
import { CHAPTERS } from '../../../src/content/campaign/chapters';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import type { Actor } from '../../../src/entities/actor';
import type { HiddenItem, PoopPile, Treat } from '../../../src/entities/items';
import type { StoryHooks } from '../../../src/story/engine/context';
import { StoryScene } from '../../../src/story/engine/storyScene';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { Forage, type ForageWalk } from '../../../src/story/walk/forage';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { reachableTiles, treatCount } from '../../../src/systems/story/forage';
import type { CampaignState } from '../../../src/systems/campaign/model';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'forage_walk';
const SRC = 'src/story/walk/forage.ts';
const DT = 1 / 60;
const W = 216;
const H = 400;
/** A run's rows: every EVERY-th step. */
const EVERY = 6;
/** The digest run: a treat every EAT_EVERY steps while he is free. */
const EAT_EVERY = 24;
/** The digest run: treats eaten on the neighborhood before he leaves it (some stay for the visit again). */
const EAT_LIMIT = 8;
/** The kit run: tiles walked toward the piece each step. */
const STRIDE = 0.05;

interface Sv {
  game: Game;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

/** The chapters' sources (Vite's ?raw), by path. */
const SOURCES = import.meta.glob('/src/content/campaign/chapters/ch*.ts', { query: '?raw', import: 'default', eager: true }) as Record<
  string,
  string
>;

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

const hooks: StoryHooks = { onFinished: () => undefined, onMenu: () => undefined };

/** The Forage's private members the records read. */
interface Inside {
  treats: Treat[];
  piles: PoopPile[];
  raider: {
    actor: Actor;
    fled: number | null;
    barks: number;
    held: number;
    best: number;
    target: Treat | null;
    jeer: number;
    line: number;
  } | null;
  kit: { item: HiddenItem; scented: boolean; follow: boolean | null; chase: number } | null;
  hideSpot: { x: number; y: number } | null;
}
const inside = (f: Forage) => f as unknown as Inside;

function subOf(id: string): { chapter: ChapterDef; sub: SubLevelDef } {
  for (const chapter of CHAPTERS) for (const sub of chapter.subLevels) if (sub.id === id) return { chapter, sub };
  throw new Error(`no sub-level ${id}`);
}

function sceneOf(id: string, state: CampaignState = newCampaign()): StoryScene {
  const { chapter, sub } = subOf(id);
  const scene = new StoryScene(sv().game, state, chapter, sub, hooks);
  scene.resize(W, H);
  return scene;
}

function walkOf(o: Partial<ForageWalk> = {}): ForageWalk {
  return { lay: true, goal: null, things: [], raiders: false, ...o };
}

// ------------------------------------------------------------------ laid

/** The walking sub-levels and the stages their scripts set (the header). */
function pairs(): Array<{ id: string; keys: string[] }> {
  const out: Array<{ id: string; keys: string[] }> = [];
  for (let n = 1; n <= CHAPTERS.length; n++) {
    const src = SOURCES[`/src/content/campaign/chapters/ch${n}.ts`];
    if (src === undefined) throw new Error(`no source for ch${n}.ts`);
    const ids = [...src.matchAll(/^\s*id: '(\d\.\d+)'/gm)];
    for (let k = 0; k < ids.length; k++) {
      const block = src.slice(ids[k]!.index, k + 1 < ids.length ? ids[k + 1]!.index : src.length);
      if (!/\b(walk|errand|followLeader|lullWalk|bandWalk)\(/.test(block)) continue;
      const keys = [...new Set([...block.matchAll(/\b(?:stage|setStage)\(\s*'(\w+)'/g)].map((m) => m[1]!))];
      if (keys.length) out.push({ id: ids[k]![1]!, keys });
    }
  }
  return out;
}

function laid(): Fixture {
  return counted(1, () => {
    const cases = pairs().map(({ id, keys }) => {
      const scene = sceneOf(id);
      const stages = keys.map((key) => {
        scene.setStage(key as never, {});
        const p = scene.player;
        const count = treatCount(reachableTiles(scene.world!.map, Math.floor(p.gx), Math.floor(p.gy)));
        const f = Forage.of(scene)!;
        f.begin(scene, walkOf());
        const treats = inside(f).treats.map((t) => [d(t.gx), d(t.gy), d(t.phase)]);
        f.end(scene);
        return { key, start: [d(p.gx), d(p.gy)], count, treats };
      });
      return { sub: id, level: subOf(id).chapter.number, stages };
    });
    return fixture(AREA, 'laid', SRC, cases);
  });
}

// ------------------------------------------------------------------ runs

interface Log {
  rows: unknown[];
  events: unknown[];
  marks: unknown[];
}

/** A scene whose notices, says and showcase are written into `log` (the Godot test's LogScene). */
function logged(scene: StoryScene, log: Log, at: () => number): void {
  const notice = scene.notice.bind(scene);
  scene.notice = (text: string, color?: string, delay?: number) => {
    log.events.push([at(), 'notice', text, color ?? null, delay ?? 0]);
    notice(text, color, delay);
  };
  const sayOver = scene.sayOver.bind(scene);
  scene.sayOver = (a: Actor, text: string, color?: string) => {
    log.events.push([at(), 'say', text, color ?? null]);
    sayOver(a, text, color);
  };
  const show = scene.showcase.show.bind(scene.showcase);
  scene.showcase.show = (key, caption, opts) => {
    log.events.push([at(), 'showcase', key, caption]);
    show(key, caption, opts);
  };
}

function row(k: number, scene: StoryScene, f: Forage, pl: Autopilot, draws: number): unknown[] {
  const p = scene.player;
  const x = inside(f);
  const r = x.raider;
  const kit = x.kit;
  const dbg = f.debugState() as { digestion: number; warning: number };
  const advice = f.pilotAdvice(scene, pl);
  return [
    k,
    x.treats.length,
    x.piles.length,
    d(dbg.digestion),
    d(dbg.warning),
    d(p.gx),
    d(p.gy),
    p.state,
    draws,
    r
      ? [d(r.actor.gx), d(r.actor.gy), r.fled === null ? null : d(r.fled), r.barks, d(r.held), d(r.best), r.target ? x.treats.indexOf(r.target) : -1, d(r.jeer), r.line]
      : null,
    kit ? [d(kit.item.gx), d(kit.item.gy), kit.item.reveal, kit.scented, kit.follow, d(kit.chase)] : null,
    x.hideSpot ? [d(x.hideSpot.x), d(x.hideSpot.y)] : null,
    [advice.target ? d(advice.target.x) : null, advice.target ? d(advice.target.y) : null, advice.bark],
  ];
}

function lying(f: Forage): unknown {
  const x = inside(f);
  return {
    treats: x.treats.map((t) => [d(t.gx), d(t.gy), d(t.phase)]),
    piles: x.piles.map((q) => [d(q.gx), d(q.gy), d(q.age), q.surface]),
  };
}

/** One step as StoryScene.update steps the world, with the run's action before the forage's update. */
function step(scene: StoryScene, f: Forage, act: () => void): void {
  const world = scene.world!;
  world.beginStep();
  act();
  f.update(DT, scene, true);
  world.player.updateMovement(DT, world.map);
  for (const a of scene.actors.values()) a.step(DT, world.map, world.player);
  world.endStep(DT);
}

/** The treat nearest the player (squared distance; the first of equals), or null. */
function nearestTreat(scene: StoryScene, f: Forage): Treat | null {
  const p = scene.player;
  let best: Treat | null = null;
  let bd = Infinity;
  for (const t of inside(f).treats) {
    const q = (t.gx - p.gx) * (t.gx - p.gx) + (t.gy - p.gy) * (t.gy - p.gy);
    if (q < bd) {
      bd = q;
      best = t;
    }
  }
  return best;
}

/** Runs `fn` with the game's audio.play written into `log` (restored after). */
function withSounds<T>(game: Game, log: Log, at: () => number, fn: () => T): T {
  const audio = game.audio;
  const playWas = audio.play;
  audio.play = ((name: string, opts?: unknown) => {
    log.events.push([at(), 'sound', name]);
    return (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
  }) as typeof audio.play;
  try {
    return fn();
  } finally {
    audio.play = playWas;
  }
}

const policy = { choice: 'first' as const, skill: 0.7, ending: 'knight' as const, seed: 1 };

function runDigest(): Fixture {
  const game = sv().game;
  return counted(1, (draws) => {
    const log: Log = { rows: [], events: [], marks: [] };
    let k = 0;
    return withSounds(game, log, () => k, () => {
      const pl = new Autopilot(policy);
      const state = newCampaign();
      state.belly.digestion = DIGESTION.MAX - TREAT.DIGESTION * 1.5;
      const scene = sceneOf('1.2', state);
      logged(scene, log, () => k);
      const eat = (f: Forage, limit = Infinity) => () => {
        if (k % EAT_EVERY !== 0 || scene.player.state !== 'free' || scene.state.belly.treats >= limit) return;
        const t = nearestTreat(scene, f);
        if (t) scene.world!.teleport(t.gx, t.gy);
      };
      const run = (f: Forage, steps: number, act: () => void) => {
        for (let n = 0; n < steps; n++, k++) {
          step(scene, f, act);
          if (k % EVERY === 0) log.rows.push(row(k, scene, f, pl, draws()));
        }
        log.rows.push(row(k, scene, f, pl, draws()));
      };
      // The neighborhood: laid, eaten, the warnings and the piles.
      scene.setStage('neighborhood', {});
      let f = Forage.of(scene)!;
      f.begin(scene, walkOf());
      log.marks.push([k, 'neighborhood', lying(f)]);
      run(f, 1500, eat(f, EAT_LIMIT));
      f.end(scene);
      log.marks.push([k, 'left', lying(f)]);
      // A warning carried over to the study.
      state.belly.digestion = DIGESTION.MAX + 5;
      scene.setStage('study', {});
      f = Forage.of(scene)!;
      f.begin(scene, walkOf());
      log.marks.push([k, 'study', lying(f)]);
      run(f, 400, eat(f));
      f.end(scene);
      // The neighborhood again, as he left it (a warning carried over again: no tip again); a goal and a thing on
      // its treats.
      state.belly.digestion = DIGESTION.MAX + 5;
      scene.setStage('neighborhood', {});
      f = Forage.of(scene)!;
      log.marks.push([k, 'again', lying(f)]);
      const t0 = inside(f).treats[0];
      const t1 = inside(f).treats[1];
      const goal = t0 ? { x: t0.gx + 0.3, y: t0.gy } : null;
      const things = t1 ? [{ x: t1.gx, y: t1.gy + 0.5 }] : [];
      log.marks.push([k, 'walk', { goal: goal ? [d(goal.x), d(goal.y)] : null, things: things.map((q) => [d(q.x), d(q.y)]) }]);
      f.begin(scene, walkOf({ goal, things }));
      log.marks.push([k, 'cleared', lying(f)]);
      run(f, 300, eat(f));
      f.end(scene);
      log.marks.push([k, 'debug', enc(f.debugState())]);
      log.marks.push([k, 'belly', enc({ ...scene.state.belly })]);
      return fixture(AREA, 'run_digest', SRC, { bank: environmentArtBank(), seed: 1, ...log });
    });
  });
}

function runRaid(): Fixture {
  const game = sv().game;
  return counted(1, (draws) => {
    const log: Log = { rows: [], events: [], marks: [] };
    let k = 0;
    return withSounds(game, log, () => k, () => {
      const pl = new Autopilot(policy);
      const state = newCampaign();
      const scene = sceneOf('2.2', state);
      logged(scene, log, () => k);
      scene.setStage('fair', {});
      const f = Forage.of(scene)!;
      f.begin(scene, walkOf({ raiders: true }));
      log.marks.push([k, 'fair', lying(f)]);
      let raids = 0;
      let since = -1;
      let wasRaider = false;
      const act = () => {
        const r = inside(f).raider;
        if (r && !wasRaider) {
          raids++;
          since = 0;
        }
        wasRaider = r !== null;
        if (!r) return;
        since++;
        if (raids !== 1 || r.fled !== null) return;
        if (since === 120) f.barked(scene);
        if (since === 240) {
          scene.world!.teleport(r.actor.gx + 0.5, r.actor.gy);
          f.barked(scene);
        }
        if (since === 270) f.barked(scene);
      };
      for (let n = 0; n < 3000; n++, k++) {
        step(scene, f, act);
        if (k % EVERY === 0) log.rows.push(row(k, scene, f, pl, draws()));
      }
      log.rows.push(row(k, scene, f, pl, draws()));
      f.end(scene);
      log.marks.push([k, 'end', { actors: [...scene.actors.keys()], debug: enc(f.debugState()) }]);
      log.marks.push([k, 'belly', enc({ ...scene.state.belly })]);
      const ch = subOf('2.2').chapter;
      return fixture(AREA, 'run_raid', SRC, {
        bank: environmentArtBank(),
        seed: 1,
        raiders: (ch.raiders ?? []).map((r) => ({ who: r.who, speaker: r.speaker, lines: [...r.lines] })),
        ...log,
      });
    });
  });
}

function runKit(): Fixture {
  const game = sv().game;
  return counted(1, (draws) => {
    const log: Log = { rows: [], events: [], marks: [] };
    let k = 0;
    return withSounds(game, log, () => k, () => {
      const pl = new Autopilot(policy);
      const state = newCampaign();
      const scene = sceneOf('2.2', state);
      logged(scene, log, () => k);
      scene.setStage('tourney', {});
      const f = Forage.of(scene)!;
      f.begin(scene, walkOf({ kit: 'pennon' }));
      log.marks.push([k, 'tourney', lying(f)]);
      log.marks.push([k, 'kit', enc(f.debugState())]);
      let after = 0;
      const act = () => {
        const kit = inside(f).kit;
        if (!kit) {
          after++;
          return;
        }
        const p = scene.player;
        const dx = kit.item.gx - p.gx;
        const dy = kit.item.gy - p.gy;
        const len = Math.hypot(dx, dy);
        if (len > STRIDE) scene.world!.teleport(p.gx + (dx / len) * STRIDE, p.gy + (dy / len) * STRIDE);
      };
      for (let n = 0; n < 2000 && after < 60; n++, k++) {
        step(scene, f, act);
        if (k % EVERY === 0) log.rows.push(row(k, scene, f, pl, draws()));
      }
      log.rows.push(row(k, scene, f, pl, draws()));
      f.end(scene);
      log.marks.push([k, 'found', enc([...scene.state.kit.found])]);
      log.marks.push([k, 'belly', enc({ ...scene.state.belly })]);
      // A replay: the piece is his already.
      const again = newCampaign();
      again.kit.found = ['pennon'];
      const replay = sceneOf('2.2', again);
      replay.setStage('tourney', {});
      const g = Forage.of(replay)!;
      g.begin(replay, walkOf({ kit: 'pennon' }));
      log.marks.push([k, 'replay', enc(g.debugState())]);
      return fixture(AREA, 'run_kit', SRC, { bank: environmentArtBank(), seed: 1, ...log });
    });
  });
}

export function dump(): Fixture[] {
  return [laid(), runDigest(), runRaid(), runKit()];
}
