/**
 * The walk's overlays' fixtures (godot/src/ui/screens/level_end_layout.gd, level_end_scene.gd, briefing_scene.gd,
 * pause_scene.gd, game_over_scene.gd, supervillained_scene.gd; godot/tests/unit/test_level_end_sideways.gd and
 * test_pause_menus.gd), computed in the harness's Chromium with src/ui/screens/levelEndLayout.ts and the real screens
 * built on the booted game (its textures; a fresh Input and a silent audio in place of the game's own).
 * - `level_end_sideways`: levelEndSideways(w, h, subtitleW, subtitleSplitW, starW) over `ws` x `hs` for each of
 *   `subs` ([subtitleW, subtitleSplitW, starW]), width first, then height: [left, top, bw, bh, lx, tx, starStep,
 *   splitSubtitle, leftW, inset] each.
 * - `screens`: each overlay (`name`, how it is built: `build`) resized through `views` in order: every frame
 *   { w, h, parts: { <part>: ... } } with a PixelText as [x, y, visible, text, textWidth, textHeight, scale, maxWidth,
 *   lineGap, align], a star as [x, y, scaleX, variant], a Graphics as its fills (layout.dump.ts's `fillsOf`: [color,
 *   alpha, [[x, y, w, h], ...]]), a menu as [visible, [[boxX, boxY, boxW, boxH, label, color, textX, textY], ...]].
 * - `level_end_runs`: LevelEndScene updated step by step (dt 1/60; the input's update first, as the game steps):
 *   { build, view, confirmAt (the step whose update follows a 'confirm' press, or null), steps: [[linesVisible (a
 *   string of 0/1), [[variant, scaleX] x 5], bonus, total, best, menu (visible)], ...], stars: [[step, k], ...] (the
 *   onStar calls) }.
 * - `game_over_run`: GameOverScene with Math.random the harness's stream seeded `seed`, updated `n` steps: [titleX,
 *   menuVisible] each.
 * - `briefing_run`: BriefingScene (touch) updated `n` steps, a 'confirm' press before the steps of `presses`: [promptVisible,
 *   goes (the onGo calls so far)] each.
 * - `snap_runs`: SupervillainedScene at `view` with Math.random seeded `seed`: the logo's texture size, the stage after
 *   the layout, the burst (each spark's [variant name, tint, x, y, vx, vy, life, spin, index in its container]) and every
 *   step's [stageX, stageY, stageVisible, logoScale, glowScale, glowAlpha, flashAlpha, done], with the sparks' [x, y,
 *   rotation, alpha, visible] every SPARK_EVERY steps; a 'confirm' press before step `confirmAt` (null: none).
 * - `input_runs`: each overlay (`screen`, `build`, at `view`) stepped `n` times with `presses` scripted before the
 *   steps they name ({ step, keys?: actions triggered in order, tap?: [x, y] pushed, back?: the scene's back() }), then
 *   the input's update and the scene's: every step [the calls so far (the actions' counts, comma-separated, in the
 *   order the run's builder lists them), menu.selected, the rows' labels joined by '|', the menu's visibility] (the
 *   pause, Game Over, the Level End) or [the calls so far, the prompt's or the stage's visibility] (the briefing, the
 *   snap).
 */
import type { Container, Graphics, Sprite } from 'pixi.js';
import type { Game } from '../../../src/core/app/game';
import { Input } from '../../../src/core/input';
import type { Action } from '../../../src/core/input/types';
import { textures } from '../../../src/core/assets';
import { spriteName } from '../../../src/core/assets/manifest';
import { loadTitleArt } from '../../../src/core/assets/titleArt';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import type { LevelStats } from '../../../src/systems/greenZone/scoring';
import type { LevelDef } from '../../../src/systems/world/level';
import type { Menu } from '../../../src/ui/widgets/menu';
import { levelEndSideways } from '../../../src/ui/screens/levelEndLayout';
import { LevelEndScene, type LevelResult } from '../../../src/ui/screens/levelEndScene';
import { BriefingScene } from '../../../src/ui/screens/briefingScene';
import { PauseScene } from '../../../src/ui/screens/pauseScene';
import { GameOverScene } from '../../../src/ui/screens/gameOverScene';
import { SupervillainedScene } from '../../../src/ui/screens/supervillainedScene';
import { d, fixture, seeded, type Fixture } from './_lib';

const DT = 1 / 60;
const SPARK_EVERY = 10;

/** The views the overlays are laid out in, in this order (upright, short upright, sideways, then upright again). */
const VIEWS: [number, number][] = [
  [200, 430], [216, 400], [192, 420], [270, 480], [400, 860], [164, 258], [180, 320], [430, 200], [457, 206],
  [470, 212], [480, 216], [523, 235], [341, 211], [337, 209], [320, 198], [642, 270], [216, 400],
];

// --- levelEndSideways over a grid ----------------------------------------------------------------------------------

function sideways(): unknown {
  const ws: number[] = [];
  for (let w = 300; w <= 700; w += 2) ws.push(w);
  ws.push(337, 341, 457, 523, 320.5, 341.25, 523.75);
  const hs = [150, 190, 198, 206, 209, 211, 216, 235, 270, 198.5];
  // LEVEL 1 COMPLETE and its split (the game's), LEVEL 12 COMPLETE, a wide one, and odd widths.
  const subs: [number, number, number][] = [
    [128, 64, 22],
    [136, 64, 22],
    [200, 100, 33],
    [128.5, 64.25, 21.5],
    [90, 64, 40],
  ];
  const cases: unknown[] = [];
  for (const [sw, ssw, starW] of subs) {
    const out: unknown[] = [];
    for (const w of ws)
      for (const h of hs) {
        const L = levelEndSideways(w, h, sw, ssw, starW);
        out.push([d(L.left), d(L.top), d(L.bw), d(L.bh), d(L.lx), d(L.tx), d(L.starStep), L.splitSubtitle, d(L.leftW), d(L.inset)]);
      }
    cases.push({ sub: [d(sw), d(ssw), d(starW)], out });
  }
  return { ws: ws.map(d), hs: hs.map(d), cases };
}

// --- What an overlay shows ----------------------------------------------------------------------------------------

function textOf(t: PixelText): string {
  return (t as unknown as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

function txt(t: PixelText): unknown[] {
  const st = t.style;
  return [d(t.x), d(t.y), t.visible, textOf(t), d(t.textWidth), d(t.textHeight), d(st.scale), d(st.maxWidth), d(st.lineGap), st.align];
}

/** Which star texture a sprite shows (0, 1, 2), -1 for another. */
function starVariant(s: Sprite): number {
  for (let v = 0; v < 3; v++) if (s.texture === textures.get(spriteName('star', v))) return v;
  return -1;
}

function star(s: Sprite): unknown[] {
  return [d(s.x), d(s.y), d(s.scale.x), starVariant(s)];
}

/** What a Graphics holds: its fills in order, each [color, alpha, [[x, y, w, h], ...]] (layout.dump.ts's). */
function fillsOf(g: Graphics): unknown[] {
  type Instr = { action: string; data: { style: { color: number; alpha: number }; path: { instructions: { action: string; data: number[] }[] } } };
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    if (ins.action !== 'fill') throw new Error(`walk_overlays dump: a ${ins.action} instruction`);
    const rects = ins.data.path.instructions.filter((p) => p.action === 'rect').map((p) => p.data.slice(0, 4).map(d));
    if (rects.length !== ins.data.path.instructions.filter((p) => p.action !== 'moveTo').length) throw new Error('walk_overlays dump: a path with more than rects');
    if (rects.length) out.push([d(ins.data.style.color), d(ins.data.style.alpha), rects]);
  }
  return out;
}

function menuOf(menu: Menu): unknown[] {
  const rows = (menu as unknown as { rows: { boxX: number; boxY: number; boxW: number; boxH: number; text: PixelText }[] }).rows;
  return [
    menu.root.visible,
    rows.map((r) => [d(r.boxX), d(r.boxY), d(r.boxW), d(r.boxH), textOf(r.text), r.text.style.color, d(r.text.x), d(r.text.y)]),
  ];
}

const noop = (): void => {};

/** The booted game with a fresh Input (its touch fields set) and a silent audio. */
function gameWith(input: Input): Game {
  const live = (window as unknown as { __sv: { game: Game } }).__sv.game;
  return Object.create(live, { input: { value: input }, audio: { value: { play: noop } } }) as Game;
}

function stats(score: number, extra: Partial<LevelStats> = {}): LevelStats {
  return { score, pees: 7, poops: 5, treats: 23, coins: 4, marks: 0, lives: 3, time: 187.6, barkHits: 2, ...extra };
}

/** The Level End's results the fixtures use (`build` names them; the Godot test builds the same). */
const RESULTS: Record<string, { level: number; r: LevelResult }> = {
  alone: {
    level: 1,
    r: { stats: stats(1234.5), health: 0.874, stars: 3.5, timeBonus: 120, starBonus: 350, total: 1704, newBest: true, coinsTotal: null, hasNext: false, nextLabel: 'CONTINUE' },
  },
  story: {
    level: 1,
    r: { stats: stats(87, { coins: 12, time: 59.99 }), health: 0.335, stars: 1, timeBonus: 0, starBonus: 100, total: 187, newBest: false, coinsTotal: 41, hasNext: true, nextLabel: 'CONTINUE' },
  },
  next: {
    level: 12,
    r: { stats: stats(0, { pees: 0, poops: 0, treats: 0, coins: 0, time: 3600 }), health: 1, stars: 5, timeBonus: 99999, starBonus: 500, total: 100499, newBest: true, coinsTotal: 0, hasNext: true },
  },
  none: {
    level: 3,
    r: { stats: stats(5), health: 0, stars: 0, timeBonus: 3, starBonus: 0, total: 8, newBest: false, coinsTotal: null, hasNext: false },
  },
};

function levelEnd(game: Game, build: string): LevelEndScene {
  const { level, r } = RESULTS[build]!;
  return new LevelEndScene(game, { number: level } as LevelDef, r, { next: noop, retry: noop, quit: noop });
}

type Inside = Record<string, unknown> & { root: Container; resize(w: number, h: number): void };

/** An overlay's parts as the fixture writes them. */
function partsOf(kind: string, s: Inside): Record<string, unknown> {
  const t = (k: string) => txt(s[k] as PixelText);
  switch (kind) {
    case 'briefing':
      return { panel: fillsOf(s.panel as Graphics), text: t('text'), prompt: t('prompt'), hint: t('hint') };
    case 'pause':
      return { box: fillsOf(s.box as Graphics), title: t('title'), menu: menuOf(s.menu as Menu) };
    case 'game_over':
      return { title: t('title'), msg: t('msg'), score: t('score'), menu: menuOf(s.menu as Menu) };
    case 'level_end':
      return {
        box: fillsOf(s.box as Graphics),
        title: t('title'),
        subtitle: t('subtitle'),
        lines: (s.lines as PixelText[]).map(txt),
        stars: (s.stars as Sprite[]).map(star),
        bonus: t('bonus'),
        total: t('total'),
        best: t('best'),
        menu: menuOf(s.menu as Menu),
      };
    default:
      throw new Error(`walk_overlays dump: ${kind}`);
  }
}

/** The screens the fixture lays out: [name, kind, build, the scene]. */
function built(): [string, string, string, Inside][] {
  const touch = (left: boolean, run: 'stick' | 'hold' | 'toggle'): Input => {
    const input = new Input();
    input.usingTouch = true;
    input.leftHanded = left;
    input.runMode = run;
    return input;
  };
  const sound = { toggleSound: noop, muted: () => false, music: () => 0.7, cycleMusic: noop, sounds: () => 0.4, cycleSounds: noop };
  const pause = (skip: boolean) =>
    new PauseScene(gameWith(new Input()), { ...sound, resume: noop, restart: noop, controls: noop, quit: noop, skip: skip ? noop : undefined });
  const out: [string, string, string, Inside][] = [
    ['briefing-keys', 'briefing', 'keys', new BriefingScene(gameWith(new Input()), noop) as unknown as Inside],
    ['briefing-stick', 'briefing', 'stick', new BriefingScene(gameWith(touch(false, 'stick')), noop) as unknown as Inside],
    ['briefing-left-toggle', 'briefing', 'left-toggle', new BriefingScene(gameWith(touch(true, 'toggle')), noop) as unknown as Inside],
    ['briefing-hold', 'briefing', 'hold', new BriefingScene(gameWith(touch(false, 'hold')), noop) as unknown as Inside],
    ['pause', 'pause', 'plain', pause(false) as unknown as Inside],
    ['pause-skip', 'pause', 'skip', pause(true) as unknown as Inside],
    ['game_over', 'game_over', 'plain', new GameOverScene(gameWith(new Input()), stats(4321.9), { retry: noop, quit: noop }) as unknown as Inside],
  ];
  for (const build of Object.keys(RESULTS)) out.push([`level_end-${build}`, 'level_end', build, levelEnd(gameWith(new Input()), build) as unknown as Inside]);
  return out;
}

function screens(): unknown[] {
  const out: unknown[] = [];
  for (const [name, kind, build, scene] of built()) {
    const frames = VIEWS.map(([w, h]) => {
      scene.resize(w, h);
      return { w, h, parts: partsOf(kind, scene) };
    });
    out.push({ name, kind, build, frames });
    scene.root.destroy({ children: true });
  }
  return out;
}

// --- Runs ------------------------------------------------------------------------------------------------------------

function levelEndRuns(): unknown[] {
  const out: unknown[] = [];
  for (const [build, view, confirmAt, n] of [
    ['alone', [216, 400], null, 260],
    ['story', [430, 200], null, 200],
    ['next', [216, 400], 30, 90],
    ['none', [341, 211], 100, 140],
  ] as [string, [number, number], number | null, number][]) {
    const input = new Input();
    const scene = levelEnd(gameWith(input), build);
    const stars: unknown[] = [];
    let step = 0;
    scene.onStar = (k) => stars.push([step, k]);
    scene.resize(view[0], view[1]);
    const inside = scene as unknown as Inside;
    const steps: unknown[] = [];
    for (step = 0; step < n; step++) {
      if (step === confirmAt) input.trigger('confirm');
      input.update(DT);
      scene.update(DT);
      steps.push([
        (inside.lines as PixelText[]).map((l) => (l.visible ? '1' : '0')).join(''),
        (inside.stars as Sprite[]).map((s) => [starVariant(s), d(s.scale.x)]),
        (inside.bonus as PixelText).visible,
        (inside.total as PixelText).visible,
        (inside.best as PixelText).visible,
        (inside.menu as Menu).root.visible,
      ]);
    }
    scene.root.destroy({ children: true });
    out.push({ build, view, confirmAt, steps, stars });
  }
  return out;
}

function gameOverRun(): unknown {
  const seed = 4242;
  const n = 75;
  const steps = seeded(seed, () => {
    const input = new Input();
    const scene = new GameOverScene(gameWith(input), stats(10), { retry: noop, quit: noop });
    scene.resize(216, 400);
    const inside = scene as unknown as Inside;
    const rows: unknown[] = [];
    for (let k = 0; k < n; k++) {
      input.update(DT);
      scene.update(DT);
      rows.push([d((inside.title as PixelText).x), (inside.menu as Menu).root.visible]);
    }
    scene.root.destroy({ children: true });
    return rows;
  });
  return { seed, n, steps };
}

function briefingRun(): unknown {
  const n = 60;
  const presses = [5, 40];
  const input = new Input();
  input.usingTouch = true;
  let goes = 0;
  const scene = new BriefingScene(gameWith(input), () => goes++);
  scene.resize(216, 400);
  const inside = scene as unknown as Inside;
  const steps: unknown[] = [];
  for (let k = 0; k < n; k++) {
    if (presses.includes(k)) input.trigger('confirm');
    input.update(DT);
    scene.update(DT);
    steps.push([(inside.prompt as PixelText).visible, goes]);
  }
  scene.root.destroy({ children: true });
  return { n, presses, steps };
}

async function snapRuns(): Promise<unknown[]> {
  const art = await loadTitleArt();
  if (!art) throw new Error('walk_overlays dump: the logo did not load');
  const variants = [spriteName('star', 0), spriteName('star', 1), spriteName('star', 2), spriteName('sparkle')];
  const out: unknown[] = [];
  for (const [view, seed, n, confirmAt] of [
    [[216, 400], 7, 160, null],
    [[430, 200], 99, 60, 40],
    [[341, 211], 3, 30, 10],
  ] as [[number, number], number, number, number | null][]) {
    const input = new Input();
    let done = 0;
    const scene = new SupervillainedScene(gameWith(input), () => done++);
    scene.resize(view[0], view[1]);
    // The art arrives through the constructor's then (registered first, so it runs before this await's).
    await loadTitleArt();
    const inside = scene as unknown as Record<string, unknown>;
    const logo = inside.logo as Sprite;
    const glow = inside.glow as Sprite;
    const stage = inside.stage as Container;
    const flash = inside.flash as Graphics;
    const sparksBox = inside.sparks as Container;
    const sparkList = () => (sparksBox as unknown as { sparks: { s: Sprite; vx: number; vy: number; life: number; spin: number }[] }).sparks;
    const record = seeded(seed, () => {
      const steps: unknown[] = [];
      const sparks: unknown[] = [];
      let burst: unknown[] = [];
      for (let k = 0; k < n; k++) {
        if (k === confirmAt) input.trigger('confirm');
        input.update(DT);
        scene.update(DT);
        if (k === 0)
          burst = sparkList().map((p) => [
            variants.findIndex((v) => textures.get(v) === p.s.texture),
            d(p.s.tint),
            d(p.s.x),
            d(p.s.y),
            d(p.vx),
            d(p.vy),
            d(p.life),
            d(p.spin),
            sparksBox.children.indexOf(p.s),
          ]);
        steps.push([d(stage.x), d(stage.y), stage.visible, d(logo.scale.x), d(glow.scale.x), d(glow.alpha), d(flash.alpha), done]);
        if (k % SPARK_EVERY === 0) sparks.push([k, sparkList().map((p) => [d(p.s.x), d(p.s.y), d(p.s.rotation), d(p.s.alpha), p.s.visible])]);
      }
      return { steps, sparks, burst };
    });
    out.push({
      view,
      seed,
      n,
      confirmAt,
      logo: [logo.texture.width, logo.texture.height],
      ...record,
    });
    scene.exit();
    scene.root.destroy({ children: true });
  }
  return out;
}

// --- Input runs: what each overlay does with presses, taps and the Back button --------------------------------------

/** A scripted input before the update of step `step`: the actions triggered in order (`keys`), a tap at `tap`, back(). */
type Press = { step: number; keys?: Action[]; tap?: [number, number]; back?: true };

/** The centre of a menu's row `k` (a tap there picks it). */
function rowCentre(menu: Menu, k: number): [number, number] {
  const r = (menu as unknown as { rows: { boxX: number; boxY: number; boxW: number; boxH: number }[] }).rows[k]!;
  return [r.boxX + r.boxW / 2, r.boxY + r.boxH / 2];
}

function labelsOf(menu: Menu): string {
  return (menu as unknown as { rows: { text: PixelText }[] }).rows.map((r) => textOf(r.text)).join('|');
}

/** The presses as the fixture writes them (only the keys a press has; a tap's place as `d` numbers). */
function encPresses(presses: Press[]): unknown[] {
  return presses.map((p) => ({
    step: p.step,
    ...(p.keys ? { keys: p.keys } : {}),
    ...(p.tap ? { tap: [d(p.tap[0]), d(p.tap[1])] } : {}),
    ...(p.back ? { back: true } : {}),
  }));
}

/** Steps a scene `n` times (the input's update first, as Game steps), each step's presses before it; `row` each step. */
function runPresses(input: Input, scene: { update(dt: number): void; back?(): void }, presses: Press[], n: number, row: () => unknown): unknown[] {
  const steps: unknown[] = [];
  for (let k = 0; k < n; k++) {
    for (const p of presses) {
      if (p.step !== k) continue;
      for (const a of p.keys ?? []) input.trigger(a);
      if (p.tap) input.pushTap(p.tap[0], p.tap[1]);
      if (p.back) scene.back!();
    }
    input.update(DT);
    scene.update(DT);
    steps.push(row());
  }
  return steps;
}

/** Calls counted per action, written in this key order. */
function counter(keys: string[]): { calls: Record<string, number>; count: (k: string) => () => void; text: () => string } {
  const calls: Record<string, number> = {};
  for (const k of keys) calls[k] = 0;
  return { calls, count: (k) => () => void calls[k]!++, text: () => keys.map((k) => calls[k]).join(',') };
}

const PAUSE_CALLS = ['resume', 'restart', 'skip', 'controls', 'quit', 'toggleSound', 'cycleMusic', 'cycleSounds'];
const MUSIC_LEVELS = [0.7, 1, 0];
const SOUNDS_LEVELS = [0.4, 0, 1];

function pauseInputs(skip: boolean, view: [number, number], n: number, plan: (menu: Menu) => Press[]): unknown {
  const input = new Input();
  const c = counter(PAUSE_CALLS);
  const scene = new PauseScene(gameWith(input), {
    toggleSound: c.count('toggleSound'),
    muted: () => c.calls.toggleSound! % 2 === 1,
    music: () => MUSIC_LEVELS[c.calls.cycleMusic! % 3]!,
    cycleMusic: c.count('cycleMusic'),
    sounds: () => SOUNDS_LEVELS[c.calls.cycleSounds! % 3]!,
    cycleSounds: c.count('cycleSounds'),
    resume: c.count('resume'),
    restart: c.count('restart'),
    controls: c.count('controls'),
    quit: c.count('quit'),
    skip: skip ? c.count('skip') : undefined,
  });
  scene.resize(view[0], view[1]);
  const menu = (scene as unknown as Inside).menu as Menu;
  const presses = plan(menu);
  const steps = runPresses(input, scene, presses, n, () => [c.text(), menu.selected, labelsOf(menu), menu.root.visible]);
  scene.root.destroy({ children: true });
  return { screen: 'pause', build: skip ? 'skip' : 'plain', view, n, presses: encPresses(presses), steps };
}

function gameOverInputs(n: number, plan: (menu: Menu) => Press[]): unknown {
  const input = new Input();
  const c = counter(['retry', 'quit']);
  const scene = new GameOverScene(gameWith(input), stats(10), { retry: c.count('retry'), quit: c.count('quit') });
  scene.resize(216, 400);
  const menu = (scene as unknown as Inside).menu as Menu;
  const presses = plan(menu);
  // The title's jitter draws (Math.random): seeded so the run is the same each time; nothing here reads it.
  const steps = seeded(11, () => runPresses(input, scene, presses, n, () => [c.text(), menu.selected, labelsOf(menu), menu.root.visible]));
  scene.root.destroy({ children: true });
  return { screen: 'game_over', build: 'plain', view: [216, 400], n, presses: encPresses(presses), steps };
}

function levelEndInputs(build: string, view: [number, number], n: number, plan: (menu: Menu) => Press[]): unknown {
  const input = new Input();
  const c = counter(['next', 'retry', 'quit']);
  const { level, r } = RESULTS[build]!;
  const scene = new LevelEndScene(gameWith(input), { number: level } as LevelDef, r, { next: c.count('next'), retry: c.count('retry'), quit: c.count('quit') });
  scene.resize(view[0], view[1]);
  const menu = (scene as unknown as Inside).menu as Menu;
  const presses = plan(menu);
  const steps = runPresses(input, scene, presses, n, () => [c.text(), menu.selected, labelsOf(menu), menu.root.visible]);
  scene.root.destroy({ children: true });
  return { screen: 'level_end', build, view, n, presses: encPresses(presses), steps };
}

function briefingInputs(touch: boolean, n: number, presses: Press[]): unknown {
  const input = new Input();
  input.usingTouch = touch;
  let goes = 0;
  const scene = new BriefingScene(gameWith(input), () => goes++);
  scene.resize(216, 400);
  const prompt = (scene as unknown as Inside).prompt as PixelText;
  const steps = runPresses(input, scene, presses, n, () => [`${goes}`, prompt.visible]);
  scene.root.destroy({ children: true });
  return { screen: 'briefing', build: touch ? 'touch' : 'keys', view: [216, 400], n, presses: encPresses(presses), steps };
}

async function snapInputs(n: number, presses: Press[]): Promise<unknown> {
  const input = new Input();
  let done = 0;
  const scene = new SupervillainedScene(gameWith(input), () => done++);
  scene.resize(216, 400);
  await loadTitleArt();
  const stage = (scene as unknown as Record<string, unknown>).stage as Container;
  const steps = seeded(12, () => runPresses(input, scene, presses, n, () => [`${done}`, stage.visible]));
  scene.exit();
  scene.root.destroy({ children: true });
  return { screen: 'snap', build: 'plain', view: [216, 400], n, presses: encPresses(presses), steps };
}

/**
 * Each overlay stepped with keys, taps and the Back button scripted step by step: which inputs it reads, when, and
 * what they run (the pause: MENU, Escape and Back resume, the rows by arrows, confirm and taps, a confirm left over
 * after MENU, SOUND's label redrawn; the pause held sideways in columns; Game Over and the Level End before and after
 * their menu shows, a tap or confirm skipping the Level End ahead; the briefing's early tap and a confirm that waits in
 * the queue; the snap's early tap and confirm).
 */
async function inputRuns(): Promise<unknown[]> {
  return [
    pauseInputs(true, [216, 400], 36, (m) => [
      { step: 2, keys: ['menu'] },
      { step: 4, keys: ['back'] },
      { step: 6, back: true },
      { step: 8, keys: ['down'] },
      { step: 9, keys: ['confirm'] },
      { step: 11, keys: ['down'] },
      { step: 12, keys: ['down'] },
      { step: 13, keys: ['confirm'] },
      { step: 15, keys: ['up'] },
      { step: 16, keys: ['up'] },
      { step: 17, keys: ['up'] },
      { step: 18, keys: ['up'] },
      { step: 20, keys: ['confirm'] },
      { step: 22, keys: ['menu', 'confirm'] },
      { step: 25, tap: rowCentre(m, 6) },
      { step: 27, tap: [2, 2] },
      { step: 29, keys: ['confirm'] },
      { step: 31, tap: rowCentre(m, 2) },
      { step: 33, keys: ['down'], tap: rowCentre(m, 4) },
      { step: 34, keys: ['confirm'] },
    ]),
    pauseInputs(false, [430, 200], 16, (m) => [
      { step: 2, keys: ['right'] },
      { step: 3, keys: ['confirm'] },
      { step: 5, keys: ['down'] },
      { step: 6, keys: ['left'] },
      { step: 7, keys: ['confirm'] },
      { step: 9, keys: ['up'] },
      { step: 10, keys: ['confirm'] },
      { step: 12, tap: rowCentre(m, 5) },
      { step: 14, keys: ['back'] },
    ]),
    gameOverInputs(68, (m) => [
      { step: 10, keys: ['confirm'] },
      { step: 20, tap: rowCentre(m, 1) },
      { step: 40, keys: ['confirm'] },
      { step: 60, keys: ['down'] },
      { step: 61, keys: ['confirm'] },
      { step: 64, tap: rowCentre(m, 0) },
    ]),
    levelEndInputs('alone', [216, 400], 34, (m) => [
      { step: 20, tap: [108, 200] },
      { step: 25, keys: ['confirm'] },
      { step: 27, keys: ['down'] },
      { step: 28, keys: ['confirm'] },
      { step: 30, tap: rowCentre(m, 0) },
      { step: 32, keys: ['back'] },
    ]),
    levelEndInputs('story', [430, 200], 18, (m) => [
      { step: 10, keys: ['confirm'] },
      { step: 12, keys: ['confirm'] },
      { step: 14, keys: ['down'] },
      { step: 15, keys: ['confirm'] },
      { step: 16, tap: rowCentre(m, 0) },
    ]),
    briefingInputs(true, 45, [
      { step: 10, tap: [100, 100] },
      { step: 20, keys: ['confirm'] },
      { step: 40, tap: [5, 390] },
    ]),
    briefingInputs(false, 40, [
      { step: 25, keys: ['pee'] },
      { step: 32, keys: ['action'] },
      { step: 36, keys: ['menu'] },
    ]),
    await snapInputs(40, [
      { step: 8, tap: [100, 100] },
      { step: 12, keys: ['confirm'] },
      { step: 36, tap: [5, 5] },
    ]),
  ];
}

export async function dump(): Promise<Fixture[]> {
  return [
    fixture('walk_overlays', 'level_end_sideways', 'src/ui/screens/levelEndLayout.ts', sideways()),
    fixture('walk_overlays', 'screens', 'src/ui/screens/{briefing,pause,gameOver,levelEnd}Scene.ts', { views: VIEWS, screens: screens() }),
    fixture('walk_overlays', 'level_end_runs', 'src/ui/screens/levelEndScene.ts', levelEndRuns()),
    fixture('walk_overlays', 'game_over_run', 'src/ui/screens/gameOverScene.ts', gameOverRun()),
    fixture('walk_overlays', 'briefing_run', 'src/ui/screens/briefingScene.ts', briefingRun()),
    fixture('walk_overlays', 'snap_runs', 'src/ui/screens/supervillainedScene.ts', await snapRuns()),
    fixture('walk_overlays', 'input_runs', 'src/ui/screens/{briefing,pause,gameOver,levelEnd,supervillained}Scene.ts', await inputRuns()),
  ];
}
