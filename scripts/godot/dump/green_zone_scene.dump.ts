/**
 * The Green Zone's scene (godot/src/core/flow/green_zone/green_zone_scene.gd, green_zone_fx.gd, green_zone_audio.gd;
 * godot/tests/unit/test_green_zone_scene.gd), computed in the harness's Chromium on the booted game (its textures, its
 * Input, its 200 x 430 view, flat, the art bank "new"): each run plays the walk as `?skip=game` plays it,
 * `flow.play(1)` (WalkFlow.play: the loops stopped, `new GameScene(game, LEVEL_1)`, bindGameAudio, the flow's hooks,
 * the stack replaced, startPlaying), with Math.random the harness's stream seeded with the run's seed and counted from
 * just before (`draws`: SvRandom.draws in Godot). The scene's hooks are then replaced by recorders (nothing else
 * changes: the flow's would open the pause, the level end), and each step is `game.loop.stepNow(1)` (one logic step,
 * one frame), the input events applied just before the step they name as scripts/godot/ts_trace.mjs applies them
 * (`input.override = {x, y}` or null, `input.trigger(action)`).
 *
 * - `construction` (seed SEED): `draws` the play made, the World's entities in order [constructor name, a PropEntity's
 *   kind or "", gx, gy, depthBias], the treats [gx, gy, phase], debugState(), the tips given, the scene's `active`, the
 *   HUD's and the controls' `visible`, the Input's joystickEnabled, and the camera [x, y] and the world root's position
 *   after one `stepNow(0)` (a frame alone).
 * - `walk` (seed SEED): `inputs` (scripts/godot/inputs/greenzone-walk.json's events up to WALK_STEPS), then WALK_STEPS
 *   steps; per step `discrete` [draws, facing, player state, rules state, world root x, y, score, pees, poops, treats,
 *   coins, marks, lives, barkHits, charges, treats left, cats, balls, attack, ambush phase, world glitched (0/1)] and
 *   `continuous` [gx, gy, camera x, y, hunger, health, attackFx] (the bits); after the last, debugState(), the tips,
 *   the hooks fired.
 * - `end` (seed SEED + 1): MENU pressed while playing (onMenu fires), then `teleport(TO)` (the player and the camera
 *   right after it), then END_STEPS steps; per step [rules state, endedFor, Input's joystickEnabled (0/1)], the hooks
 *   fired [name, step] (MENU pressed again after the exit: nothing), debugState() at the end.
 * - `gameover` (seed SEED + 2): `rules.loseLife()` until the game is over (the draws after), then END_STEPS steps; the
 *   hooks fired [name, step], debugState() at the end.
 * - `tips` (seed SEED + 3): the walk's one-time tips: step 1 PEE with no charge left (`bladder.charges = 0`: EMPTY!,
 *   DRINK...), step 2 hungry (`hunger.value = HUNGRY`: EAT TREATS!), before step 3 a digestion warning emitted (the
 *   hide spot, POOP IN A BUSH!), before step 4 a pollution surge emitted (PEE TO CLEAN IT!), before step 5 the same
 *   events again (no tip twice); then up to TIPS_STEPS steps; per step [the tips given joined with "|", the banner's
 *   hint line (its text, visible 0/1), draws], the hide spot [x, y] after step 3, debugState() at the end.
 * - `attack` (seed SEED + 4): the attack's effects (updateAttackFx: its two Math.random draws, the glitch on the world's
 *   root, the banner): dirt stamped on every tile, the director's state set to 'attack' and `attackStart` emitted
 *   before step 1 (the band holds Bagnaskiz's own attack while it waits: forced here, no pug), the stick pushed fully
 *   (running: footstep particles), PEE and BARK now and then (the pee stream's particles), every tile cleaned before
 *   step ATTACK_CLEAN (the director ends the attack), then on to ATTACK_STEPS (the intensity fades, the glitch goes
 *   off); per step `discrete` [draws, world glitched (0/1), director state, the banner's GREEN ZONE, UNDER ATTACK,
 *   UNDER ATTACK!, ZONE SAVED! visible (0/1), its hint line's text and visible (0/1)] and `continuous` [attackFx, burst,
 *   the filter's uSepia, uScanlines, uGlitch, uRgb, uTime]; the hooks fired, debugState() at the end.
 */
import { LEVEL_1 } from '../../../src/content/levels/level1';
import type { Game } from '../../../src/core/app/game';
import type { GameScene } from '../../../src/core/flow/greenZone/greenZoneScene';
import { environmentArtBank } from '../../../src/core/assets/environment';
import type { Entity } from '../../../src/entities/entity';
import WALK_INPUTS from '../inputs/greenzone-walk.json';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'green_zone_scene';
const SRC = 'src/core/flow/greenZone/greenZoneScene.ts (src/core/flow/walkFlow.ts play, greenZoneFx.ts, greenZoneAudio.ts)';
const SEED = 7;
const WALK_STEPS = 600;
const END_STEPS = 90;
const TIPS_STEPS = 900;
const HUNGRY = 40;
const ATTACK_STEPS = 760;
const ATTACK_CLEAN = 300;
/** The `attack` run's inputs, applied before the step they name (as `apply` does). */
const ATTACK_INPUTS: InputEvent[] = [
  { step: 1, override: { x: 1, y: 0 } },
  { step: 20, trigger: 'pee' },
  { step: 60, trigger: 'bark' },
  { step: 120, override: { x: -1, y: 0 } },
  { step: 140, trigger: 'pee' },
  { step: 200, trigger: 'bark' },
  { step: 240, override: { x: 0, y: 1 } },
  { step: 260, trigger: 'pee' },
  { step: ATTACK_CLEAN, override: null },
  { step: 330, trigger: 'bark' },
];

interface Sv {
  game: Game;
  flow: { play(level: number): void; current: GameScene | null };
}

interface InputEvent {
  step: number;
  override?: { x: number; y: number } | null;
  trigger?: string;
}

/** The scene's private members the dump reads (read at run time: it only reads them). */
interface ScenePrivate {
  tipsGiven: Set<string>;
  attackFx: number;
  burst: number;
  attackFilter: { u: { uniforms: Record<'uSepia' | 'uScanlines' | 'uGlitch' | 'uRgb' | 'uTime', number> } };
  banner: {
    hint: { content: { text: string }[]; visible: boolean };
    line1: { visible: boolean };
    line2: { visible: boolean };
    small: { visible: boolean };
    saved: { visible: boolean };
  };
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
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

/** The walk as `?skip=game` plays it; its hooks replaced by recorders writing [name, step()] into `fired`. */
function play(fired: unknown[][], step: () => number): GameScene {
  const { game, flow } = sv();
  flow.play(1);
  const scene = game.scenes.top as unknown as GameScene;
  if (scene.constructor.name !== 'GameScene' || scene !== flow.current) throw new Error('green_zone_scene dump: no walk');
  scene.hooks = {
    onComplete: (s) => fired.push(['complete', step(), s === scene]),
    onGameOver: (s) => fired.push(['gameover', step(), s === scene]),
    onMenu: (s) => fired.push(['menu', step(), s === scene]),
  };
  return scene;
}

function apply(game: Game, e: InputEvent): void {
  if ('override' in e) game.input.override = e.override ? { x: e.override.x, y: e.override.y } : null;
  if (e.trigger) game.input.trigger(e.trigger as Parameters<Game['input']['trigger']>[0]);
}

function entityRow(e: Entity): unknown[] {
  const kind = (e as unknown as { kind?: unknown }).kind;
  return [e.constructor.name, typeof kind === 'string' ? kind : '', d(e.gx), d(e.gy), d(e.depthBias)];
}

function tips(scene: GameScene): string[] {
  return [...(scene as unknown as ScenePrivate).tipsGiven];
}

/** The page as it was for the dumps after this one: no override, the walk off the stack. */
function leave(game: Game): void {
  game.input.override = null;
  while (game.scenes.top) game.scenes.remove(game.scenes.top);
}

function construction(): Fixture {
  const { game } = sv();
  return counted(SEED, (draws) => {
    const fired: unknown[][] = [];
    const scene = play(fired, () => 0);
    const made = draws();
    const w = scene.world;
    const out = {
      seed: SEED,
      draws: made,
      entities: w.entities.map(entityRow),
      treats: scene.rules.treats.map((t) => [d(t.gx), d(t.gy), d(t.phase)]),
      debug: enc(scene.debugState()),
      tips: tips(scene),
      shown: [scene.active, scene.hud.root.visible, scene.controls.root.visible, game.input.joystickEnabled],
      frame: null as unknown,
    };
    game.loop.stepNow(0);
    if (draws() !== made) throw new Error('green_zone_scene dump: a frame alone drew');
    out.frame = [d(scene.camera.x), d(scene.camera.y), d(w.root.position.x), d(w.root.position.y)];
    leave(game);
    return fixture(AREA, 'construction', SRC, out);
  });
}

function walk(): Fixture {
  const { game } = sv();
  const events = (WALK_INPUTS as InputEvent[]).filter((e) => e.step <= WALK_STEPS);
  return counted(SEED, (draws) => {
    const fired: unknown[][] = [];
    let at = 0;
    const scene = play(fired, () => at);
    const p = scene.player;
    const discrete: unknown[] = [];
    const continuous: unknown[] = [];
    for (at = 1; at <= WALK_STEPS; at++) {
      for (const e of events) if (e.step === at) apply(game, e);
      game.loop.stepNow(1);
      const st = scene.rules.stats;
      const glitched = (scene.worldRoot.filters?.length ?? 0) > 0 ? 1 : 0;
      discrete.push([
        draws(), p.facing, p.state, scene.rules.state, d(scene.world.root.position.x), d(scene.world.root.position.y),
        d(st.score), d(st.pees), d(st.poops), d(st.treats), d(st.coins), d(st.marks), d(st.lives), d(st.barkHits),
        d(scene.rules.bladder.charges), scene.rules.treats.length, scene.threats.cats.length, scene.threats.balls.length,
        scene.threats.director.state, scene.ambush ? scene.ambush.director.phase : null, glitched,
      ]);
      continuous.push([p.gx, p.gy, scene.camera.x, scene.camera.y, scene.rules.hunger.value, scene.map.health(),
        (scene as unknown as ScenePrivate).attackFx].map(d));
    }
    const out = {
      seed: SEED,
      steps: WALK_STEPS,
      inputs: events,
      discrete,
      continuous,
      debug: enc(scene.debugState()),
      tips: tips(scene),
      fired,
    };
    leave(game);
    return fixture(AREA, 'walk', SRC, out);
  });
}

/** Where `end` puts him: half a tile from the exit (the rules end the walk within 0.8 of it). */
function exitTarget(scene: GameScene): { x: number; y: number } {
  return { x: scene.map.exit.x + 0.5, y: scene.map.exit.y };
}

function end(): Fixture {
  const { game } = sv();
  return counted(SEED + 1, (draws) => {
    const fired: unknown[][] = [];
    let at = 0;
    const scene = play(fired, () => at);
    // MENU while playing: the hook (the flow's pause) once.
    game.input.trigger('menu');
    at = 1;
    game.loop.stepNow(1);
    const to = exitTarget(scene);
    scene.teleport(to.x, to.y);
    const teleported = [d(scene.player.gx), d(scene.player.gy), d(scene.camera.x), d(scene.camera.y)];
    const steps: unknown[] = [];
    for (at = 2; at <= END_STEPS; at++) {
      // MENU again once the walk is over: nothing (the rules are no longer playing).
      if (at === 10) game.input.trigger('menu');
      game.loop.stepNow(1);
      steps.push([scene.rules.state, d(scene.rules.endedFor), game.input.joystickEnabled ? 1 : 0]);
    }
    const out = { seed: SEED + 1, to: [d(to.x), d(to.y)], teleported, steps, fired, draws: draws(), debug: enc(scene.debugState()) };
    leave(game);
    return fixture(AREA, 'end', SRC, out);
  });
}

function gameover(): Fixture {
  const { game } = sv();
  return counted(SEED + 2, (draws) => {
    const fired: unknown[][] = [];
    let at = 0;
    const scene = play(fired, () => at);
    let lost = 0;
    while (scene.rules.state === 'playing') {
      scene.rules.loseLife();
      lost++;
    }
    const after = draws();
    const steps: unknown[] = [];
    for (at = 1; at <= END_STEPS; at++) {
      game.loop.stepNow(1);
      steps.push([scene.rules.state, d(scene.rules.endedFor)]);
    }
    const out = { seed: SEED + 2, lost, after, steps, fired, draws: draws(), debug: enc(scene.debugState()) };
    leave(game);
    return fixture(AREA, 'gameover', SRC, out);
  });
}

function tipsRun(): Fixture {
  const { game } = sv();
  return counted(SEED + 3, (draws) => {
    const fired: unknown[][] = [];
    let at = 0;
    const scene = play(fired, () => at);
    const priv = scene as unknown as ScenePrivate;
    const p = scene.player;
    const steps: unknown[] = [];
    let spot: unknown = null;
    for (at = 1; at <= TIPS_STEPS; at++) {
      if (at === 1) {
        scene.rules.bladder.charges = 0;
        game.input.trigger('pee');
      }
      if (at === 2) scene.rules.hunger.value = HUNGRY;
      if (at === 3 || at === 5) scene.events.emit('digestWarning', { x: p.gx, y: p.gy });
      if (at === 4 || at === 5) scene.events.emit('pollutionSurge', { x: p.gx + 2, y: p.gy, radius: 2, tiles: 5 });
      game.loop.stepNow(1);
      if (at === 3) {
        const h = scene.fx.hideSpot;
        spot = h ? [d(h.x), d(h.y)] : null;
      }
      const hint = priv.banner.hint;
      steps.push([[...priv.tipsGiven].join('|'), hint.content.map((x) => x.text).join(''), hint.visible ? 1 : 0, draws()]);
    }
    const out = { seed: SEED + 3, hungry: HUNGRY, spot, steps, fired, debug: enc(scene.debugState()) };
    leave(game);
    return fixture(AREA, 'tips', SRC, out);
  });
}

function attackRun(): Fixture {
  const { game } = sv();
  return counted(SEED + 4, (draws) => {
    const fired: unknown[][] = [];
    let at = 0;
    const scene = play(fired, () => at);
    const priv = scene as unknown as ScenePrivate;
    const m = scene.map;
    for (let j = 0; j < m.height; j++) for (let i = 0; i < m.width; i++) m.stampDirt(i + 0.5, j + 0.5, 1, 1);
    scene.threats.director.state = 'attack';
    scene.events.emit('attackStart', { intensity: 1 });
    const discrete: unknown[] = [];
    const continuous: unknown[] = [];
    for (at = 1; at <= ATTACK_STEPS; at++) {
      if (at === ATTACK_CLEAN) for (let j = 0; j < m.height; j++) for (let i = 0; i < m.width; i++) m.clean(i + 0.5, j + 0.5, 1);
      for (const e of ATTACK_INPUTS) if (e.step === at) apply(game, e);
      game.loop.stepNow(1);
      const b = priv.banner;
      const u = priv.attackFilter.u.uniforms;
      const glitched = (scene.worldRoot.filters?.length ?? 0) > 0 ? 1 : 0;
      discrete.push([
        draws(), glitched, scene.threats.director.state, b.line1.visible ? 1 : 0, b.line2.visible ? 1 : 0, b.small.visible ? 1 : 0,
        b.saved.visible ? 1 : 0, b.hint.content.map((x) => x.text).join(''), b.hint.visible ? 1 : 0,
      ]);
      continuous.push([priv.attackFx, priv.burst, u.uSepia, u.uScanlines, u.uGlitch, u.uRgb, u.uTime].map(d));
    }
    const out = {
      seed: SEED + 4,
      steps: ATTACK_STEPS,
      clean: ATTACK_CLEAN,
      inputs: ATTACK_INPUTS,
      discrete,
      continuous,
      fired,
      draws: draws(),
      debug: enc(scene.debugState()),
    };
    leave(game);
    return fixture(AREA, 'attack', SRC, out);
  });
}

export function dump(): Fixture[] {
  const bank = environmentArtBank();
  if (bank !== 'new') throw new Error(`green_zone_scene dump: the page's art bank is ${bank}, not "new"`);
  const { game } = sv();
  if (game.width !== 200 || game.height !== 430) throw new Error(`green_zone_scene dump: the view is ${game.width}x${game.height}`);
  if (game.worldLook !== 'flat') throw new Error(`green_zone_scene dump: the WORLD look is ${game.worldLook}`);
  if (LEVEL_1.number !== 1) throw new Error('green_zone_scene dump: LEVEL_1 is not level 1');
  return [construction(), walk(), end(), gameover(), tipsRun(), attackRun()];
}
