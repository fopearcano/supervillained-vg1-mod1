/**
 * The story menu, a level's screen and the story pause against the TS (godot/src/ui/screens/story/
 * story_menu_scene.gd, story_chapter_scene.gd, story_pause_scene.gd; godot/tests/unit/test_story_menus.gd and
 * test_sideways_text.gd), computed in the harness's Chromium with src/ui/screens/story/storyMenuScene.ts,
 * storyChapterScene.ts and storyPauseScene.ts built on the booted game (its pixel font: real PIXI, no mocks). The game
 * the screens get is the page's with its own Input (a new one) and an audio whose `play` writes "sound:<name>" into
 * the run's log. Numbers as `d` writes them (safe integers plain, anything else "d:" bits); every one comes from
 * + - * /, %, Math.round, Math.floor, Math.ceil, Math.min and Math.max: exact.
 * A text T is [content, x, y, pivot x, pivot y, textWidth, textHeight, canvas w, canvas h, style], content its spans
 * [[text, color | null], ...], style [color, scale, maxWidth, align, lineGap, outline, shadow, glow, glowAlpha]. A
 * row is [boxX, boxY, boxW, boxH, label, color, label x, label y]. A Graphics is an index into the fixture's `gfx`:
 * its fills in order, each [color, alpha, [[x, y, w, h], ...]] (layout.dump.ts's `fillsOf`).
 * - `sideways_meters`: { rows: [[[name, value], ...], ...], cases: [[rows index, maxChars, result]] } for maxChars
 *   -1, 0, 0.5, 1 to 40, Infinity and NaN; result the String or the spans [[text, color | null], ...].
 * - `menu`: { views, states: [{ name, completed, meters [sentiment, grace, supervillained], coins }], screens: [{
 *   state, order, frames: [{ w, h, title T, sub T, meters T, rows, columns, bg }] }] }: StoryMenuScene over the eight
 *   CHAPTERS with each state, `unlocked` as StoryFlow's (level 1 always, a later one when the previous is complete),
 *   built once and resized through `views` in order; `order` names the root's children in drawing order.
 * - `chapter`: { views, short, synthetic: { number, title, subLevels: [[id, title], ...] }, states: [{ name, rule }],
 *   screens: [{ chapter, state, completed, order, frames: [{ w, h, title T, note T, rows, columns, bg }] }] }:
 *   StoryChapterScene for every chapter of CHAPTERS and the synthetic level 9 (cuts at 24 characters at a space, at
 *   spaces, after white space, at a no-break space, in a word with no space; a long word in its title), each with the
 *   states `new` (nothing done), `half` (every other scene done, from the first) and `done` (all), resized through
 *   `views` (levels 1, 7 and 9) or `short` (the others).
 * - `pause`: { views, configs: [[skip, muted, label]], screens: [{ config, order, frames: [{ w, h, title T, rows,
 *   columns, dim, box }] }] }.
 * - `runs`: [{ screen ("menu" | "chapter" | "pause"), setup, ops, states }]: ops ["resize", w, h], ["key", action]
 *   (input.trigger), ["update"] (input.update(1/60), then the scene's update(1/60)), ["tap", x, y] (input.pushTap),
 *   ["back"] (the scene's back()); states[k] after ops[k]: [calls since the op before (the actions' names: "play:<level
 *   number or sub-level id>", "cont", "book", "back", "resume", "restart", "skip", "sound", "textSpeed", "controls",
 *   "menu", and "sound:<name>" for what the audio played), menu.selected, the rows' labels]. The pause's actions
 *   answer `muted` (it flips on `sound`) and a text speed label stepped through SLOW, NORMAL, FAST, INSTANT on
 *   `textSpeed` (from setup.label).
 * - `gfx`: the distinct Graphics contents.
 */
import type { Graphics } from 'pixi.js';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import { CHAPTERS } from '../../../src/content/campaign/chapters';
import type { Game } from '../../../src/core/app/game';
import { Input } from '../../../src/core/input';
import type { PixelText } from '../../../src/core/render/text/pixelText';
import { isComplete, newCampaign } from '../../../src/systems/campaign/rules';
import type { CampaignState } from '../../../src/systems/campaign/model';
import { StoryChapterScene } from '../../../src/ui/screens/story/storyChapterScene';
import { sidewaysMeters, StoryMenuScene } from '../../../src/ui/screens/story/storyMenuScene';
import { StoryPauseScene } from '../../../src/ui/screens/story/storyPauseScene';
import type { Menu } from '../../../src/ui/widgets/menu';
import { SIZES } from './layout.dump';
import { d, fixture, type Fixture } from './_lib';

const AREA = 'story_menus';
const SRC_MENU = 'src/ui/screens/story/storyMenuScene.ts';
const SRC_CHAPTER = 'src/ui/screens/story/storyChapterScene.ts';
const SRC_PAUSE = 'src/ui/screens/story/storyPauseScene.ts';
const DT = 1 / 60;
const noop = (): void => {};

/**
 * layout.dump.ts's views, then more held sideways (columns of buttons on the short ones), odd and negative ones, and
 * the thresholds of a one-column left room (w - 224): 410 (the story menu's room 23.25 glyphs: floor 23, ceil 24, SUB
 * is 24), 416 (exactly 24: SUB on one line), 355 (16.375 glyphs: a 17-glyph meter line), 368, 448 and 464 (level 1's,
 * 7's and 9's longest word times 16 exactly: the doubled title).
 */
const VIEWS: [number, number][] = [
  ...SIZES,
  [400, 200], [360, 200], [300, 220], [400, 170], [380, 150], [642, 120], [800, 360], [201, 431], [431, 201],
  [345, 213], [-431, -201], [-201, -431], [410, 200], [416, 200], [355, 200], [368, 200], [448, 200], [464, 200],
  [216, 400],
];
/**
 * The views of the levels whose screens are not laid out through them all; 300 and 304 wide: a left room of 76 and 80,
 * where LEVEL (5 glyphs, 80 px doubled) is the longest word of levels 4 and 5.
 */
const SHORT: [number, number][] = [[216, 400], [523, 235], [341, 211], [300, 220], [304, 220], [-201, -431]];

// --- Readers -----------------------------------------------------------------------------------------------------------

type TextInside = { content: { text: string; color?: string }[]; canvas: HTMLCanvasElement };

function textOf(t: PixelText): unknown[] {
  const inside = t as unknown as TextInside;
  const st = t.style;
  return [
    inside.content.map((s) => [s.text, s.color ?? null]),
    d(t.position.x), d(t.position.y), d(t.pivot.x), d(t.pivot.y), d(t.textWidth), d(t.textHeight),
    inside.canvas.width, inside.canvas.height,
    [st.color, d(st.scale), d(st.maxWidth), st.align, d(st.lineGap), st.outline, st.shadow, st.glow, d(st.glowAlpha)],
  ];
}

type RowInside = { boxX: number; boxY: number; boxW: number; boxH: number; text: PixelText };
const rowsIn = (menu: Menu): RowInside[] => (menu as unknown as { rows: RowInside[] }).rows;

function rowsOf(menu: Menu): unknown[] {
  return rowsIn(menu).map((r) => [
    d(r.boxX), d(r.boxY), d(r.boxW), d(r.boxH),
    (r.text as unknown as TextInside).content.map((s) => s.text).join(''), r.text.style.color, d(r.text.x), d(r.text.y),
  ]);
}

function labelsOf(menu: Menu): string[] {
  return rowsIn(menu).map((r) => (r.text as unknown as TextInside).content.map((s) => s.text).join(''));
}

type Instr = { action: string; data: { style: { color: number; alpha: number }; path: { instructions: { action: string; data: number[] }[] } } };

/** layout.dump.ts's fillsOf: a Graphics' fills, [color, alpha, rects] each (an empty path's fill left out). */
function fillsOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    if (ins.action !== 'fill') throw new Error(`story_menus dump: a ${ins.action} instruction`);
    const rects = ins.data.path.instructions.filter((p) => p.action === 'rect').map((p) => p.data.slice(0, 4).map(d));
    if (rects.length !== ins.data.path.instructions.filter((p) => p.action !== 'moveTo').length) throw new Error('story_menus dump: a path with more than rects');
    if (rects.length) out.push([d(ins.data.style.color), d(ins.data.style.alpha), rects]);
  }
  return out;
}

/** The root's children in drawing order, each by the name of the scene's member it is (`menu` for the menu's root). */
function orderOf(root: { children: unknown[] }, parts: Record<string, unknown>): string[] {
  return root.children.map((c) => Object.keys(parts).find((k) => parts[k] === c) ?? '?');
}

const gfxKeys: string[] = [];
const gfx: unknown[] = [];
function gfxIndex(g: Graphics): number {
  const v = fillsOf(g);
  const key = JSON.stringify(v);
  let k = gfxKeys.indexOf(key);
  if (k < 0) {
    k = gfxKeys.length;
    gfxKeys.push(key);
    gfx.push(v);
  }
  return k;
}

/** The page's game with an Input of its own and an audio writing what it plays into `log`. */
function fakeGame(log: string[]): Game {
  const live = (window as unknown as { __sv: { game: Game } }).__sv.game;
  const audio = { play: (name: string) => void log.push(`sound:${name}`) };
  return Object.create(live, { input: { value: new Input() }, audio: { value: audio } }) as Game;
}

// --- sidewaysMeters ----------------------------------------------------------------------------------------------------

function meters(): unknown {
  const sets: [string, number][][] = [
    [['SENTIMENT', 40], ['GRACE', 75], ['SUPERVILLAINED', 30], ['COINS', 12]],
    [['SENTIMENT', 20], ['GRACE', 70], ['SUPERVILLAINED', 10], ['COINS', 0]],
    [['SENTIMENT', 7], ['GRACE', 100], ['SUPERVILLAINED', 99], ['COINS', 1234567]],
    [['SENTIMENT', 12.5], ['GRACE', -3], ['SUPERVILLAINED', 0.1], ['COINS', 2.5]],
    [['GRACE', 75]],
    [],
  ];
  const widths = [-1, 0, 0.5];
  for (let k = 1; k <= 40; k++) widths.push(k);
  widths.push(Infinity, NaN);
  const cases: unknown[] = [];
  sets.forEach((rows, i) => {
    for (const w of widths) {
      const got = sidewaysMeters(rows, w);
      cases.push([i, d(w), typeof got === 'string' ? got : got.map((s) => [s.text, s.color ?? null])]);
    }
  });
  return { rows: sets.map((rows) => rows.map(([name, value]) => [name, d(value)])), cases };
}

// --- The story menu ----------------------------------------------------------------------------------------------------

/** Level 1 is always open; a later level opens when the previous one is complete (StoryFlow.unlocked). */
function unlockedIn(state: CampaignState): (ch: ChapterDef) => boolean {
  return (ch) => {
    if (ch.number === 1) return true;
    const prev = CHAPTERS.find((c) => c.number === ch.number - 1);
    return !!prev && prev.subLevels.every((s) => isComplete(state, s.id));
  };
}

const ids = (n: number): string[] => CHAPTERS.find((c) => c.number === n)!.subLevels.map((s) => s.id);
const allIds = (): string[] => CHAPTERS.flatMap((c) => c.subLevels.map((s) => s.id));

interface MenuState {
  name: string;
  completed: string[];
  meters: [number, number, number];
  coins: number;
}

function menuStates(): MenuState[] {
  const start = newCampaign();
  return [
    { name: 'new', completed: [], meters: [start.meters.sentiment, start.meters.grace, start.meters.supervillained], coins: start.coins },
    { name: 'one', completed: ['1.0'], meters: [start.meters.sentiment, start.meters.grace, start.meters.supervillained], coins: start.coins },
    { name: 'half', completed: [...ids(1), '2.1', '2.2'], meters: [40, 75, 30], coins: 12 },
    { name: 'patchy', completed: [...ids(1), '3.1', '3.2'], meters: [7, 100, 99], coins: 1234567 },
    { name: 'four', completed: [...ids(1), ...ids(2), ...ids(3), ...ids(4), '5.1'], meters: [55, 61, 47], coins: 340 },
    { name: 'done', completed: allIds(), meters: [12.5, 0, 90], coins: 2.5 },
  ];
}

function stateOf(s: MenuState): CampaignState {
  const state = newCampaign();
  state.completed = [...s.completed];
  state.meters.sentiment = s.meters[0];
  state.meters.grace = s.meters[1];
  state.meters.supervillained = s.meters[2];
  state.coins = s.coins;
  return state;
}

type MenuInside = { title: PixelText; sub: PixelText; meters: PixelText; menu: Menu; bg: Graphics; root: { children: unknown[]; destroy(o: { children: boolean }): void } };

function menuActions(state: CampaignState, log: string[]) {
  return {
    play: (ch: ChapterDef) => void log.push(`play:${ch.number}`),
    cont: () => void log.push('cont'),
    book: () => void log.push('book'),
    back: () => void log.push('back'),
    unlocked: unlockedIn(state),
  };
}

function menuScreens(): unknown {
  const states = menuStates();
  const screens: unknown[] = [];
  for (const s of states) {
    const state = stateOf(s);
    const scene = new StoryMenuScene(fakeGame([]), state, CHAPTERS, menuActions(state, []));
    const inside = scene as unknown as MenuInside;
    const order = orderOf(inside.root, { bg: inside.bg, title: inside.title, sub: inside.sub, meters: inside.meters, menu: inside.menu.root });
    const frames = VIEWS.map(([w, h]) => {
      scene.resize(w, h);
      return {
        w, h,
        title: textOf(inside.title), sub: textOf(inside.sub), meters: textOf(inside.meters),
        rows: rowsOf(inside.menu), columns: inside.menu.columns, bg: gfxIndex(inside.bg),
      };
    });
    inside.root.destroy({ children: true });
    screens.push({ state: s.name, order, frames });
  }
  return {
    views: VIEWS,
    states: states.map((s) => ({ name: s.name, completed: s.completed, meters: s.meters.map(d), coins: d(s.coins) })),
    screens,
  };
}

// --- A level's screen --------------------------------------------------------------------------------------------------

/** Level 9, made up: its scenes' titles reach every way StoryChapterScene cuts a label; its title has a long word. */
const SYNTHETIC = {
  number: 9,
  title: 'An  extraordinarily\u00a0long word',
  subLevels: [
    ['9.1', 'Short'],
    ['9.2', 'abcdefghijklmnopqr stuvw'],
    ['9.3', 'abcdefghijklmnop   qrstuvwxyz'],
    ['9.4', 'abcdefghijklmnop  qrstuvwxyz'],
    ['9.5', 'abcdefgh\u00a0ijklmnopqrstuvwxyz'],
    ['9.LONGIDWITHOUTANYSPACE', 'x'],
    ['9.7', 'abcdefghijklmnopqrst'],
    ['9.8', 'abcdefghijklmnopq rst'],
    ['9.9', 'a b c d e f g h i j k l m n o p'],
  ] as [string, string][],
};

function syntheticChapter(): ChapterDef {
  return {
    ...CHAPTERS[0]!,
    number: SYNTHETIC.number,
    title: SYNTHETIC.title,
    menuTitle: undefined,
    subLevels: SYNTHETIC.subLevels.map(([id, title]) => ({ id, title, happens: '', source: 'ADAPTATION', script: () => [] }) as SubLevelDef),
  };
}

const CHAPTER_STATES: { name: string; rule: string; done: (k: number) => boolean }[] = [
  { name: 'new', rule: 'nothing done', done: () => false },
  { name: 'half', rule: 'every other scene done, from the first', done: (k) => k % 2 === 0 },
  { name: 'done', rule: 'all done', done: () => true },
];

type ChapterInside = { title: PixelText; note: PixelText; menu: Menu; bg: Graphics; root: { children: unknown[]; destroy(o: { children: boolean }): void } };

function chapterScreens(): unknown {
  const all = [...CHAPTERS, syntheticChapter()];
  const screens: unknown[] = [];
  for (const ch of all) {
    for (const st of CHAPTER_STATES) {
      const state = newCampaign();
      state.completed = ch.subLevels.filter((_, k) => st.done(k)).map((s) => s.id);
      const scene = new StoryChapterScene(fakeGame([]), state, ch, { play: noop, back: noop });
      const inside = scene as unknown as ChapterInside;
      const order = orderOf(inside.root, { bg: inside.bg, title: inside.title, note: inside.note, menu: inside.menu.root });
      const views = [1, 7, 9].includes(ch.number) ? VIEWS : SHORT;
      const frames = views.map(([w, h]) => {
        scene.resize(w, h);
        return { w, h, title: textOf(inside.title), note: textOf(inside.note), rows: rowsOf(inside.menu), columns: inside.menu.columns, bg: gfxIndex(inside.bg) };
      });
      inside.root.destroy({ children: true });
      screens.push({ chapter: ch.number, state: st.name, completed: state.completed, order, frames });
    }
  }
  return {
    views: VIEWS,
    short: SHORT,
    synthetic: SYNTHETIC,
    states: CHAPTER_STATES.map((s) => ({ name: s.name, rule: s.rule })),
    screens,
  };
}

// --- The story pause ---------------------------------------------------------------------------------------------------

const SPEEDS = ['SLOW', 'NORMAL', 'FAST', 'INSTANT'];

/** The pause's actions: names into `log`, `muted` flipped by `sound`, the label stepped by `textSpeed`. */
function pauseActions(log: string[], skip: boolean, muted: boolean, label: string) {
  const s = { muted, speed: SPEEDS.indexOf(label) };
  return {
    resume: () => void log.push('resume'),
    restart: () => void log.push('restart'),
    book: () => void log.push('book'),
    sound: () => {
      log.push('sound');
      s.muted = !s.muted;
    },
    muted: () => s.muted,
    textSpeed: () => {
      log.push('textSpeed');
      s.speed = (s.speed + 1) % SPEEDS.length;
    },
    textSpeedLabel: () => SPEEDS[s.speed]!,
    controls: () => void log.push('controls'),
    skip: skip ? () => void log.push('skip') : undefined,
    menu: () => void log.push('menu'),
  };
}

const PAUSE_CONFIGS: [boolean, boolean, string][] = [
  [true, false, 'NORMAL'],
  [false, false, 'NORMAL'],
  [true, true, 'FAST'],
  [false, true, 'INSTANT'],
  [true, false, 'SLOW'],
];

type PauseInside = { title: PixelText; menu: Menu; dim: Graphics; box: Graphics; root: { children: unknown[]; destroy(o: { children: boolean }): void } };

function pauseScreens(): unknown {
  const screens: unknown[] = [];
  PAUSE_CONFIGS.forEach(([skip, muted, label], k) => {
    const scene = new StoryPauseScene(fakeGame([]), pauseActions([], skip, muted, label));
    const inside = scene as unknown as PauseInside;
    const order = orderOf(inside.root, { dim: inside.dim, box: inside.box, title: inside.title, menu: inside.menu.root });
    const frames = VIEWS.map(([w, h]) => {
      scene.resize(w, h);
      return { w, h, title: textOf(inside.title), rows: rowsOf(inside.menu), columns: inside.menu.columns, dim: gfxIndex(inside.dim), box: gfxIndex(inside.box) };
    });
    inside.root.destroy({ children: true });
    screens.push({ config: k, order, frames });
  });
  return { views: VIEWS, configs: PAUSE_CONFIGS, screens };
}

// --- Scripted runs -----------------------------------------------------------------------------------------------------

type Op = [string, ...(string | number)[]];
interface Runnable {
  resize(w: number, h: number): void;
  update(dt: number): void;
  back(): void;
}

/** The centre of row `k` (after the last resize). */
function rowCentre(menu: Menu, k: number): [number, number] {
  const r = rowsIn(menu)[k]!;
  return [r.boxX + r.boxW / 2, r.boxY + r.boxH / 2];
}

/**
 * Plays `script` on `scene`: each entry an op, or a function giving one (a tap at a row as laid out then). After each
 * op: [calls, selected, labels].
 */
function play(scene: Runnable, game: Game, menu: Menu, log: string[], script: (Op | (() => Op))[]): { ops: unknown[]; states: unknown[] } {
  const ops: unknown[] = [];
  const states: unknown[] = [];
  for (const entry of script) {
    const op = typeof entry === 'function' ? entry() : entry;
    log.length = 0;
    switch (op[0]) {
      case 'resize':
        scene.resize(op[1] as number, op[2] as number);
        break;
      case 'key':
        game.input.trigger(op[1] as never);
        break;
      case 'update':
        game.input.update(DT);
        scene.update(DT);
        break;
      case 'tap':
        game.input.pushTap(op[1] as number, op[2] as number);
        break;
      case 'back':
        scene.back();
        break;
      default:
        throw new Error(`story_menus dump: op ${op[0]}`);
    }
    ops.push(op.map((x) => (typeof x === 'number' ? d(x) : x)));
    states.push([[...log], d(menu.selected), labelsOf(menu)]);
  }
  return { ops, states };
}

const updates = (n: number): Op[] => Array.from({ length: n }, (): Op => ['update']);

function runs(): unknown[] {
  const out: unknown[] = [];
  // The story menu, half way (CONTINUE, level 1 done, level 2 open, level 3 on locked), upright.
  {
    const log: string[] = [];
    const s = menuStates().find((x) => x.name === 'half')!;
    const state = stateOf(s);
    const game = fakeGame(log);
    const scene = new StoryMenuScene(game, state, CHAPTERS, menuActions(state, log));
    const menu = (scene as unknown as MenuInside).menu;
    const tapRow = (k: number) => (): Op => ['tap', ...rowCentre(menu, k)];
    const r = play(scene, game, menu, log, [
      ['resize', 216, 400],
      ['key', 'confirm'],
      ...updates(20),
      ['key', 'down'], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'down'], ['key', 'down'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'confirm'], ['update'],
      tapRow(4), ['update'],
      tapRow(9), ['update'],
      tapRow(0), ['update'],
      ['key', 'up'], ['update'],
      ['key', 'up'], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'confirm'], ['key', 'back'], ['update'],
      ['update'],
      ['key', 'menu'], ['update'],
      ['key', 'back'], ['update'],
      ['back'],
      ['resize', 380, 150],
      tapRow(10), ['update'],
      ['key', 'right'], ['update'],
      ['key', 'confirm'], ['update'],
    ]);
    (scene as unknown as MenuInside).root.destroy({ children: true });
    out.push({ screen: 'menu', setup: { state: s.name }, ...r });
  }
  // The story menu, a new story (no CONTINUE: level 1 the first row), sideways; Back before the menu takes input.
  {
    const log: string[] = [];
    const s = menuStates().find((x) => x.name === 'new')!;
    const state = stateOf(s);
    const game = fakeGame(log);
    const scene = new StoryMenuScene(game, state, CHAPTERS, menuActions(state, log));
    const menu = (scene as unknown as MenuInside).menu;
    const tapRow = (k: number) => (): Op => ['tap', ...rowCentre(menu, k)];
    const r = play(scene, game, menu, log, [
      ['resize', 430, 200],
      ['key', 'back'], ['update'],
      tapRow(0), ['update'],
      ...updates(18),
      tapRow(0), ['update'],
      tapRow(1), ['update'],
      ['key', 'confirm'], ['update'],
    ]);
    (scene as unknown as MenuInside).root.destroy({ children: true });
    out.push({ screen: 'menu', setup: { state: s.name }, ...r });
  }
  // Level 1's screen, every other scene done (1.1 the first open one), sideways then upright.
  {
    const log: string[] = [];
    const ch = CHAPTERS.find((c) => c.number === 1)!;
    const state = newCampaign();
    state.completed = ch.subLevels.filter((_, k) => k % 2 === 0).map((s) => s.id);
    const game = fakeGame(log);
    const scene = new StoryChapterScene(game, state, ch, { play: (sub) => void log.push(`play:${sub.id}`), back: () => void log.push('back') });
    const menu = (scene as unknown as ChapterInside).menu;
    const tapRow = (k: number) => (): Op => ['tap', ...rowCentre(menu, k)];
    const r = play(scene, game, menu, log, [
      ['resize', 430, 200],
      ['key', 'confirm'],
      ...updates(20),
      ['key', 'down'], ['update'],
      ['key', 'confirm'], ['update'],
      tapRow(3), ['update'],
      tapRow(2), ['update'],
      ['key', 'menu'], ['update'],
      ['key', 'back'], ['update'],
      ['key', 'menu'], ['key', 'back'], ['update'],
      ['update'],
      ['key', 'confirm'], ['key', 'back'], ['update'],
      ['update'],
      ['back'],
      ['resize', 216, 400],
      tapRow(6), ['update'],
      ['key', 'up'], ['update'],
      ['key', 'confirm'], ['update'],
    ]);
    (scene as unknown as ChapterInside).root.destroy({ children: true });
    out.push({ screen: 'chapter', setup: { chapter: 1, completed: state.completed }, ...r });
  }
  // Level 2's screen, nothing done, sideways: a tap waiting for the 0.3 s, a locked scene, a pick with Back.
  {
    const log: string[] = [];
    const ch = CHAPTERS.find((c) => c.number === 2)!;
    const state = newCampaign();
    const game = fakeGame(log);
    const scene = new StoryChapterScene(game, state, ch, { play: (sub) => void log.push(`play:${sub.id}`), back: () => void log.push('back') });
    const menu = (scene as unknown as ChapterInside).menu;
    const tapRow = (k: number) => (): Op => ['tap', ...rowCentre(menu, k)];
    const r = play(scene, game, menu, log, [
      ['resize', 341, 211],
      tapRow(0),
      ...updates(20),
      tapRow(1), ['update'],
      ['key', 'down'], ['update'],
      ['key', 'confirm'], ['key', 'back'], ['update'],
      ['update'],
      ['key', 'confirm'], ['update'],
    ]);
    (scene as unknown as ChapterInside).root.destroy({ children: true });
    out.push({ screen: 'chapter', setup: { chapter: 2, completed: state.completed }, ...r });
  }
  // The story pause with SKIP SCENE, sound on, NORMAL: every row, Escape, MENU and Back.
  {
    const log: string[] = [];
    const game = fakeGame(log);
    const setup = { skip: true, muted: false, label: 'NORMAL' };
    const scene = new StoryPauseScene(game, pauseActions(log, setup.skip, setup.muted, setup.label));
    const menu = (scene as unknown as PauseInside).menu;
    const tapRow = (k: number) => (): Op => ['tap', ...rowCentre(menu, k)];
    const r = play(scene, game, menu, log, [
      ['resize', 216, 400],
      ['key', 'confirm'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'confirm'], ['update'],
      tapRow(2), ['update'],
      tapRow(3), ['update'],
      tapRow(6), ['update'],
      ['key', 'menu'], ['update'],
      ['key', 'back'], ['update'],
      ['key', 'confirm'], ['key', 'menu'], ['update'],
      ['update'],
      ['back'],
      ['resize', 430, 200],
      tapRow(7), ['update'],
      ['key', 'left'], ['update'],
      ['key', 'confirm'], ['update'],
    ]);
    (scene as unknown as PauseInside).root.destroy({ children: true });
    out.push({ screen: 'pause', setup, ...r });
  }
  return out;
}

export function dump(): Fixture[] {
  gfxKeys.length = 0;
  gfx.length = 0;
  const sideways = meters();
  const menu = menuScreens();
  const chapter = chapterScreens();
  const pause = pauseScreens();
  const scripted = runs();
  return [
    fixture(AREA, 'sideways_meters', SRC_MENU, sideways),
    fixture(AREA, 'menu', SRC_MENU, menu),
    fixture(AREA, 'chapter', SRC_CHAPTER, chapter),
    fixture(AREA, 'pause', SRC_PAUSE, pause),
    fixture(AREA, 'runs', `${SRC_MENU}, ${SRC_CHAPTER}, ${SRC_PAUSE}`, scripted),
    fixture(AREA, 'gfx', `${SRC_MENU}, ${SRC_CHAPTER}, ${SRC_PAUSE}`, gfx),
  ];
}
