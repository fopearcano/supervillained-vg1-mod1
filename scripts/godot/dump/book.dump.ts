/**
 * The Wonders Book against the TS (godot/src/ui/screens/story/book_scene.gd and the band page as the Book holds it,
 * godot/src/ui/story/band/band_page.gd; godot/tests/unit/test_book_scene.gd), computed in the harness's Chromium with
 * src/ui/screens/story/bookScene.ts and src/ui/story/band/bandPage.ts built on the booted game (its pixel font and
 * textures: real PIXI, no mocks). The game the Book gets is the page's with its own Input (a new one) and an audio whose
 * `play` writes "sound:<name>" into the run's log (the band's LoopPlayer never plays: no instrument found). Numbers as
 * `d` writes them (safe integers plain, anything else "d:" bits); every one comes from + - * /, Math.round, Math.ceil,
 * Math.floor, Math.min and Math.max: exact.
 * - `book`: { views, short, states: [{ name, meters {sentiment, supervillained, grace, standing}, items, marvels,
 *   values, shards, remembered, kit, belly {treats, poops, shooed} }], screens: [{ state, rows: [[text, head, icon |
 *   null]], frames }] }: a BookScene for each state over `newCampaign()` with those fields set, built once and resized
 *   through `views` (the rich state) or `short` (the others) in order. Each frame, after `resize(w, h)`: { w, h, wide,
 *   page, spreads, last (lastSpreads), pages (the rows' indices on each page), heights (rowHeight of every row), bg (the
 *   Graphics' fills: [color, alpha, [[x, y, w, h], ...]]), title [x, y], foot [text, x, y, pivot x, pivot y, visible],
 *   tab [x, y, w, h, visible] (BAND >), band [visible, heading [text, x, y, pivot x, pivot y], prev B, close B] with B
 *   [x, y, w, h, focused, word, fills], shown: for every page but the band's, set as `page` and shown (`show()`): [p,
 *   foot text, children of the page root in order: ["t", row index, text, color, maxWidth, x, y, textWidth, textHeight] |
 *   ["i", sprite name, x, y, anchor x, anchor y, texture w, texture h]], pick: the page set and shown after them (the
 *   reader's place the next resize keeps), after: [band visible, tab visible, foot visible, foot text, children] }; and
 *   each screen's `look` after its last frame: { title, foot, heading (the band page's), tab, prev, close (the
 *   PaperButtons' words) } each [text, pivot x, pivot y, textWidth, textHeight, style] with style the PixelText's whole
 *   style in DEFAULT_TEXT_STYLE's key order (STYLE_KEYS; numbers by `d`, absent null).
 * - `paginate`: [{ state, w, h0, from, to, changes }]: the rich and the full Book resized to w x h0 (the texts built for
 *   that width), `page` set to 1000, then for every whole h from `from` to `to` its `h` set and `paginate()` run (what
 *   resize does to cut the pages, the texts kept); `changes` lists [h, "page:first+count,first+count,..."] where that
 *   text differs from the h before (each page by its first row's index and its row count, `page` as paginate clamps it).
 * - `paper_button`: { words: [{ word, plain: P, focused: P, again (the fills after a second draw), reworded: P (setWord
 *   "OK", still focused), unfocused: P }] with P [w, h, word x, word y, pivot x, pivot y, textWidth, fills], grids: [{
 *   word, x, y, visible, w, h, x0, y0, step, nx, ny, hits }] }: PaperButton alone; `hits` its contains(x0 + i * step,
 *   y0 + j * step) for j < ny, i < nx, row by row, as "0"/"1".
 * - `runs`: [{ state, ops, states }]: a BookScene over a state of `book` played through ops ["resize", w, h], ["key",
 *   action] (input.trigger), ["update"] (input.update(1/60), then the scene's update(1/60)), ["tap", x, y]
 *   (input.pushTap; the tab's, < BACK's and CLOSE's centres are computed when the op comes: written as taps), ["back"]
 *   (the scene's back()), ["exit"]; states[k] after ops[k]: [calls since the op before ("close", "sound:<name>", "stop":
 *   the band page's stop()), page,
 *   spreads, onBand, foot text, foot visible, tab visible, band visible, prev focused, close focused, time, children of
 *   the page root, texts held, tab x, tab y].
 */
import type { Container, Graphics, Sprite, Texture } from 'pixi.js';
import type { Game } from '../../../src/core/app/game';
import { textures } from '../../../src/core/assets';
import { spriteName, type SpriteKey } from '../../../src/core/assets/manifest';
import { Input } from '../../../src/core/input';
import { PixelText } from '../../../src/core/render/text/pixelText';
import { KIT_IDS, KIT_PIECES } from '../../../src/systems/campaign/kit';
import type { CampaignState } from '../../../src/systems/campaign/model';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { BookScene } from '../../../src/ui/screens/story/bookScene';
import { PaperButton } from '../../../src/ui/story/band/bandPage';
import { SIZES } from './layout.dump';
import { d, fixture, type Fixture } from './_lib';

const AREA = 'book';
const SRC = 'src/ui/screens/story/bookScene.ts';
const SRC_PAGE = 'src/ui/story/band/bandPage.ts';
const DT = 1 / 60;

/** layout.dump.ts's views, then odd ones (a half rounded) and negative ones (a negative half rounded), and back. */
const VIEWS: [number, number][] = [
  ...SIZES,
  [431, 201], [201, 431], [345, 213], [800, 360], [300, 220], [-201, -431], [-431, -201], [-203, -437], [216, 400],
];
/** The views of the states not laid out through them all. */
const SHORT: [number, number][] = [[216, 400], [523, 235], [431, 201], [-201, -431], [164, 258], [192, 420], [216, 400]];

// --- The states ----------------------------------------------------------------------------------------------------------

interface BookState {
  name: string;
  meters: { sentiment: number; supervillained: number; grace: number; standing: number };
  items: string[];
  marvels: string[];
  values: string[];
  shards: string[];
  remembered: string[];
  kit: string[];
  belly: { treats: number; poops: number; shooed: number };
}

function bookStates(): BookState[] {
  const start = newCampaign();
  const fresh: BookState = {
    name: 'new',
    meters: { ...start.meters },
    items: [], marvels: [], values: [], shards: [], remembered: [], kit: [],
    belly: { treats: start.belly.treats, poops: start.belly.poops, shooed: start.belly.shooed },
  };
  return [
    fresh,
    {
      name: 'rich',
      meters: { sentiment: 37, supervillained: 64, grace: 12.5, standing: -3 },
      items: ['A DRAWING OF THE BOWL', 'A drawing of the ships', 'THE WONDERS BOOK'],
      marvels: ['THE GOLDEN DOMES', 'THE GREAT CHURCH', 'The bronze Hercules', 'THE HIPPODROME', 'THE FLEET LEAVING VENICE', 'THE GREAT WALLS', 'A LAMP IN A COURTYARD'],
      values: ['Comradeship', 'Physical courage', 'Kept oaths', 'An honest share', 'Resistance'],
      shards: ['A GREAT HEART: SIZE DOES NOT COUNT', 'COURAGE: GO ON, EVEN TREMBLING', 'HONOUR: DO NOT TURN BACK', 'SELF-RESPECT: A POOR KNIGHT IS STILL A KNIGHT', 'WISDOM: ASK IF IT IS PRUDENT'],
      remembered: ['THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.', 'And a dog dreams lectures.', 'THERE WAS A GATE, AND IT WAS A CHIHUAHUA.', 'THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.', 'THERE WAS A BALL, AND IT WAS STRONGER THAN ME.'],
      // Out of the kit's order: the Book lists them in KIT_PIECES' order.
      kit: ['horn', 'pennon', 'seal', 'lance', 'mittens', 'surcoat'],
      belly: { treats: 23, poops: 4, shooed: 7 },
    },
    {
      name: 'full',
      meters: { sentiment: 0, supervillained: 100, grace: 100, standing: 0 },
      items: ['THE WONDERS BOOK'], marvels: [], values: ['Resistance'], shards: [], remembered: ['IT MADE NO SENSE'],
      kit: [...KIT_IDS],
      belly: { treats: 1, poops: 0, shooed: 0 },
    },
    {
      name: 'brink',
      meters: { sentiment: 99.5, supervillained: 99.75, grace: 0.1, standing: 1234567 },
      items: [], marvels: ['THE CARVED COLUMN'], values: [], shards: ['WISDOM: ASK IF IT IS PRUDENT'], remembered: [],
      kit: ['spurs'],
      belly: { treats: 0, poops: 2, shooed: 1 },
    },
  ];
}

function stateOf(s: BookState): CampaignState {
  const state = newCampaign();
  state.meters.sentiment = s.meters.sentiment;
  state.meters.supervillained = s.meters.supervillained;
  state.meters.grace = s.meters.grace;
  state.meters.standing = s.meters.standing;
  state.book.items = [...s.items];
  state.book.marvels = [...s.marvels];
  state.book.values = [...s.values];
  state.book.shards = [...s.shards];
  state.book.remembered = [...s.remembered];
  state.kit.found = [...s.kit] as CampaignState['kit']['found'];
  state.belly.treats = s.belly.treats;
  state.belly.poops = s.belly.poops;
  state.belly.shooed = s.belly.shooed;
  return state;
}

function stateJson(s: BookState): unknown {
  return {
    name: s.name,
    meters: { sentiment: d(s.meters.sentiment), supervillained: d(s.meters.supervillained), grace: d(s.meters.grace), standing: d(s.meters.standing) },
    items: s.items, marvels: s.marvels, values: s.values, shards: s.shards, remembered: s.remembered, kit: s.kit,
    belly: { treats: d(s.belly.treats), poops: d(s.belly.poops), shooed: d(s.belly.shooed) },
  };
}

// --- Readers -------------------------------------------------------------------------------------------------------------

type TextInside = { content: { text: string; color?: string }[] };
const textOf = (t: PixelText): string => (t as unknown as TextInside).content.map((s) => s.text).join('');

type Instr = { action: string; data: { style: { color: number; alpha: number }; path: { instructions: { action: string; data: number[] }[] } } };

/** layout.dump.ts's fillsOf: a Graphics' fills, [color, alpha, rects] each (an empty path's fill left out). */
function fillsOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    if (ins.action !== 'fill') throw new Error(`book dump: a ${ins.action} instruction`);
    const rects = ins.data.path.instructions.filter((p) => p.action === 'rect').map((p) => p.data.slice(0, 4).map(d));
    if (rects.length !== ins.data.path.instructions.filter((p) => p.action !== 'moveTo').length) throw new Error('book dump: a path with more than rects');
    if (rects.length) out.push([d(ins.data.style.color), d(ins.data.style.alpha), rects]);
  }
  return out;
}

/** A PaperButton's private box and word, read by the dump (TS refuses them on an intersection with the class). */
type ButtonInside = { box: Graphics; word: PixelText };

function buttonOf(b: PaperButton): unknown[] {
  const inside = b as unknown as ButtonInside;
  return [d(b.x), d(b.y), d(b.w), d(b.h), b.focused, textOf(inside.word), fillsOf(inside.box)];
}

function buttonLook(b: PaperButton): unknown[] {
  const inside = b as unknown as ButtonInside;
  const word = inside.word;
  return [d(b.w), d(b.h), d(word.x), d(word.y), d(word.pivot.x), d(word.pivot.y), d(word.textWidth), fillsOf(inside.box)];
}

/** Every icon the Book can draw, by its texture (the registry gives the same Texture for a name). */
const ICON_KEYS: SpriteKey[] = ['tear', 'tri', 'cross', 'coin', 'relic', 'sparkle', 'shard', 'treat', 'poop', 'barkIcon', 'thought', ...KIT_PIECES.map((k) => k.sprite)];

function iconName(tex: Texture): string {
  const hits = ICON_KEYS.map((k) => spriteName(k)).filter((n) => textures.get(n) === tex);
  if (hits.length !== 1) throw new Error(`book dump: an icon's texture matches ${hits.length} names`);
  return hits[0]!;
}

interface BookRowInside {
  text: string;
  head?: boolean;
  icon?: SpriteKey;
}

type BandInside = Container & { heading: PixelText; prevButton: PaperButton; closeButton: PaperButton; stop(): void };

type BookInside = {
  root: Container;
  bg: Graphics;
  title: PixelText;
  pageRoot: Container;
  foot: PixelText;
  band: BandInside;
  bandTab: PaperButton;
  rows: BookRowInside[];
  pages: BookRowInside[][];
  texts: Map<BookRowInside, PixelText>;
  page: number;
  time: number;
  wide: boolean;
  lastSpreads: number;
  spreads: number;
  onBand: boolean;
  h: number;
  rowHeight(r: BookRowInside): number;
  show(): void;
  paginate(): void;
};

const inside = (s: BookScene): BookInside => s as unknown as BookInside;

function headingOf(t: PixelText): unknown[] {
  return [textOf(t), d(t.x), d(t.y), d(t.pivot.x), d(t.pivot.y)];
}

/** PixelTextStyle's keys in DEFAULT_TEXT_STYLE's order (the Godot style's keys are their snake_case). */
const STYLE_KEYS = ['color', 'scale', 'outline', 'outlineWidth', 'glow', 'glowAlpha', 'shadow', 'align', 'maxWidth', 'lineGap', 'letterSpacing', 'justifyLast'] as const;

function styleOf(t: PixelText): unknown[] {
  const st = t.style as unknown as Record<string, unknown>;
  return STYLE_KEYS.map((k) => {
    const v = st[k];
    return typeof v === 'number' ? d(v) : (v ?? null);
  });
}

/** A text's look: [text, pivot x, pivot y, textWidth, textHeight, style]. */
function textLook(t: PixelText): unknown[] {
  return [textOf(t), d(t.pivot.x), d(t.pivot.y), d(t.textWidth), d(t.textHeight), styleOf(t)];
}

function lookOf(b: BookInside): unknown {
  const word = (p: PaperButton): PixelText => (p as unknown as ButtonInside).word;
  return {
    title: textLook(b.title), foot: textLook(b.foot), heading: textLook(b.band.heading), tab: textLook(word(b.bandTab)),
    prev: textLook(word(b.band.prevButton)), close: textLook(word(b.band.closeButton)),
  };
}

/** The page root's children, in order. */
function childrenOf(b: BookInside): unknown[] {
  const rowOf = new Map<PixelText, number>();
  for (const [r, t] of b.texts) rowOf.set(t, b.rows.indexOf(r));
  return b.pageRoot.children.map((c) => {
    if (c instanceof PixelText) {
      const row = rowOf.get(c);
      if (row === undefined) throw new Error('book dump: a text no row owns');
      return ['t', row, textOf(c), c.style.color, d(c.style.maxWidth), d(c.x), d(c.y), d(c.textWidth), d(c.textHeight)];
    }
    const s = c as Sprite;
    return ['i', iconName(s.texture), d(s.x), d(s.y), d(s.anchor.x), d(s.anchor.y), d(s.texture.width), d(s.texture.height)];
  });
}

/** The page's game with an Input of its own and an audio writing what it plays into `log`. */
function fakeGame(log: string[]): Game {
  const live = (window as unknown as { __sv: { game: Game } }).__sv.game;
  const audio = { play: (name: string) => void log.push(`sound:${name}`) };
  return Object.create(live, { input: { value: new Input() }, audio: { value: audio } }) as Game;
}

// --- The Book through the views ------------------------------------------------------------------------------------------

function frameOf(scene: BookScene, w: number, h: number, k: number): unknown {
  const b = inside(scene);
  scene.resize(w, h);
  const out: Record<string, unknown> = {
    w, h, wide: b.wide, page: b.page, spreads: b.spreads, last: b.lastSpreads,
    pages: b.pages.map((p) => p.map((r) => b.rows.indexOf(r))),
    heights: b.rows.map((r) => d(b.rowHeight(r))),
    bg: fillsOf(b.bg),
    title: [d(b.title.x), d(b.title.y)],
    foot: [textOf(b.foot), d(b.foot.x), d(b.foot.y), d(b.foot.pivot.x), d(b.foot.pivot.y), b.foot.visible],
    tab: [d(b.bandTab.x), d(b.bandTab.y), d(b.bandTab.w), d(b.bandTab.h), b.bandTab.visible],
    band: [b.band.visible, headingOf(b.band.heading), buttonOf(b.band.prevButton), buttonOf(b.band.closeButton)],
  };
  const shown: unknown[] = [];
  for (let p = 0; p < b.spreads - 1; p++) {
    b.page = p;
    b.show();
    shown.push([p, textOf(b.foot), childrenOf(b)]);
  }
  out.shown = shown;
  const pick = (k * 7 + 3) % b.spreads;
  b.page = pick;
  b.show();
  out.pick = pick;
  out.after = [b.band.visible, b.bandTab.visible, b.foot.visible, textOf(b.foot), childrenOf(b)];
  return out;
}

function bookScreens(): unknown {
  const states = bookStates();
  const screens: unknown[] = [];
  for (const s of states) {
    const scene = new BookScene(fakeGame([]), stateOf(s), () => {});
    const views = s.name === 'rich' ? VIEWS : SHORT;
    const frames = views.map(([w, h], k) => frameOf(scene, w, h, k));
    const rows = inside(scene).rows.map((r) => [r.text, !!r.head, r.icon ?? null]);
    const look = lookOf(inside(scene));
    scene.exit();
    inside(scene).root.destroy({ children: true });
    screens.push({ state: s.name, rows, frames, look });
  }
  return { views: VIEWS, short: SHORT, states: states.map(stateJson), screens };
}

// --- Pagination over every height ---------------------------------------------------------------------------------------

/** [w, h0, from, to]: upright at two widths (the narrowest wraps more), and sideways (h kept under w). */
const SWEEPS: [number, number, number, number][] = [[216, 400, 60, 700], [164, 300, 60, 600], [700, 300, 60, 699]];

function paginations(): unknown[] {
  const states = bookStates();
  const out: unknown[] = [];
  for (const name of ['rich', 'full']) {
    const s = states.find((x) => x.name === name)!;
    const scene = new BookScene(fakeGame([]), stateOf(s), () => {});
    const b = inside(scene);
    for (const [w, h0, from, to] of SWEEPS) {
      scene.resize(w, h0);
      b.page = 1000;
      const changes: [number, string][] = [];
      let last = '';
      for (let h = from; h <= to; h++) {
        b.h = h;
        b.paginate();
        const text = `${b.page}:${b.pages.map((p) => `${b.rows.indexOf(p[0]!)}+${p.length}`).join(',')}`;
        if (text !== last) changes.push([h, text]);
        last = text;
      }
      out.push({ state: name, w, h0, from, to, changes });
    }
    scene.exit();
    b.root.destroy({ children: true });
  }
  return out;
}

// --- PaperButton -----------------------------------------------------------------------------------------------------------

const WORDS = ['BAND >', '< BACK', 'CLOSE', 'PLAY', 'STOP', '', 'A', 'W', 'THE WHOLE BAND, THE RADIATOR KEEPING TIME'];

function paperButtons(): unknown {
  const words = WORDS.map((word) => {
    const b = new PaperButton(word);
    const plain = buttonLook(b);
    b.focused = true;
    b.draw();
    const focused = buttonLook(b);
    b.draw();
    const again = fillsOf((b as unknown as ButtonInside).box);
    b.setWord('OK');
    const reworded = buttonLook(b);
    b.focused = false;
    b.draw();
    const unfocused = buttonLook(b);
    b.destroy({ children: true });
    return { word, plain, focused, again, reworded, unfocused };
  });
  const grids: unknown[] = [];
  const step = 0.5;
  for (const word of ['BAND >', 'CLOSE', '']) {
    for (const [x, y] of [[20, 30], [-13, 7], [5.5, -2.5]] as [number, number][]) {
      for (const visible of [true, false]) {
        const b = new PaperButton(word);
        b.position.set(x, y);
        b.visible = visible;
        const x0 = x - 5;
        const y0 = y - 6;
        const nx = (b.w + 10) / step + 1;
        const ny = (b.h + 12) / step + 1;
        let hits = '';
        for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) hits += b.contains(x0 + i * step, y0 + j * step) ? '1' : '0';
        grids.push({ word, x: d(x), y: d(y), visible, w: d(b.w), h: d(b.h), x0: d(x0), y0: d(y0), step: d(step), nx, ny, hits });
        b.destroy({ children: true });
      }
    }
  }
  return { words, grids };
}

// --- Scripted runs ---------------------------------------------------------------------------------------------------------

type Op = [string, ...(string | number)[]];

const centre = (b: PaperButton): Op => ['tap', b.x + b.w / 2, b.y + b.h / 2];

function play(state: BookState, script: (Op | ((b: BookInside) => Op))[]): unknown {
  const log: string[] = [];
  const game = fakeGame(log);
  const scene = new BookScene(game, stateOf(state), () => void log.push('close'));
  const b = inside(scene);
  // The band page's stop() calls, into the log ("stop").
  const stop = b.band.stop.bind(b.band);
  b.band.stop = () => {
    log.push('stop');
    stop();
  };
  const ops: unknown[] = [];
  const states: unknown[] = [];
  for (const entry of script) {
    const op = typeof entry === 'function' ? entry(b) : entry;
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
      case 'exit':
        scene.exit();
        break;
      default:
        throw new Error(`book dump: op ${op[0]}`);
    }
    ops.push(op.map((x) => (typeof x === 'number' ? d(x) : x)));
    states.push([
      [...log], b.page, b.spreads, b.onBand, textOf(b.foot), b.foot.visible, b.bandTab.visible, b.band.visible,
      b.band.prevButton.focused, b.band.closeButton.focused, d(b.time), b.pageRoot.children.length, b.texts.size,
      d(b.bandTab.x), d(b.bandTab.y),
    ]);
  }
  b.root.destroy({ children: true });
  return { state: state.name, ops, states };
}

const updates = (n: number): Op[] => Array.from({ length: n }, (): Op => ['update']);
const tab = (b: BookInside): Op => centre(b.bandTab);
const prev = (b: BookInside): Op => centre(b.band.prevButton);
const close = (b: BookInside): Op => centre(b.band.closeButton);

function runs(): unknown[] {
  const states = bookStates();
  const st = (name: string): BookState => states.find((s) => s.name === name)!;
  return [
    // The rich Book upright: nothing before 0.3 s (taps, continue, the tab), then taps, continue and arrows turn,
    // a tap with continue in one frame (the continue waits for the next), BAND >, the band's page (continue on a
    // locked pad, a tap on its heading, < BACK, continue on < BACK, CLOSE), MENU, Escape, Back, turns of the phone.
    play(st('rich'), [
      ['resize', 216, 400],
      ['tap', 108, 200], ['update'],
      ['key', 'confirm'], ['update'],
      tab, ['update'],
      ...updates(14),
      ['tap', 108, 200], ['update'],
      ['tap', 108, 200], ['update'],
      ['key', 'confirm'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'left'], ['update'],
      ['key', 'up'], ['update'],
      ['key', 'up'], ['update'],
      ['key', 'left'], ['update'],
      ['key', 'right'], ['update'],
      ['tap', 5, 5], ['key', 'confirm'], ['update'],
      ['update'],
      tab, ['update'],
      ['key', 'confirm'], ['update'],
      ['tap', 108, 32], ['update'],
      prev, ['update'],
      ['key', 'right'], ['update'],
      ['key', 'confirm'], ['update'],
      tab, ['update'],
      close, ['update'],
      ['key', 'menu'], ['update'],
      ['key', 'back'], ['update'],
      ['back'],
      ['resize', 430, 200],
      prev, ['update'],
      ['key', 'left'], ['update'],
      ['resize', 216, 400],
      ['resize', 470, 212],
      ['key', 'left'], ['update'],
      ['resize', 200, 430],
      ['resize', -201, -431],
      ['resize', 216, 400],
      ['exit'],
    ]),
    // A new Book sideways: spreads of two, the band's page by turning, an arrow, continue and a tap on a locked pad
    // there (they do nothing), < BACK, turns of the phone on the band's page, Back.
    play(st('new'), [
      ['resize', 430, 200],
      ...updates(19),
      ['key', 'down'], ['update'],
      ['key', 'right'], ['update'],
      ['key', 'right'], ['update'],
      ['key', 'confirm'], ['update'],
      ['tap', 60, 80], ['update'],
      prev, ['update'],
      ['resize', 216, 400],
      ['resize', 431, 201],
      tab, ['update'],
      ['resize', -201, -431],
      // (At 164 x 258 the drummer's pad reaches down over < BACK and takes its taps: no tap on < BACK there.)
      ['resize', 164, 258],
      ['resize', 192, 420],
      prev, ['update'],
      ['back'],
      ['exit'],
    ]),
    // The full Book: the reader's place kept across turns of the phone, a tap just off the tab's edge (a tap: the
    // next page), then on its edge (the band's page).
    play(st('full'), [
      ['resize', 216, 400],
      ...updates(19),
      ['key', 'down'], ['update'],
      ['key', 'down'], ['update'],
      ['resize', 430, 200],
      ['resize', 216, 400],
      ['key', 'left'], ['update'],
      ['resize', 523, 235],
      ['resize', 192, 420],
      ['resize', 345, 213],
      (b) => ['tap', b.bandTab.x - 4, b.bandTab.y + 2], ['update'],
      (b) => ['tap', b.bandTab.x - 3, b.bandTab.y - 4], ['update'],
      ['exit'],
    ]),
    // The Book on the brink: BAND > tapped at each update around 0.3 s (the 16th and 17th under it, the 18th exactly
    // 0.3, not past it: nothing; the 19th turns to the band's page).
    play(st('brink'), [
      ['resize', 216, 400],
      ...updates(15),
      tab, ['update'],
      tab, ['update'],
      tab, ['update'],
      tab, ['update'],
      ['exit'],
    ]),
  ];
}

export function dump(): Fixture[] {
  const book = bookScreens();
  const cuts = paginations();
  const buttons = paperButtons();
  const scripted = runs();
  return [
    fixture(AREA, 'book', SRC, book),
    fixture(AREA, 'paginate', SRC, cuts),
    fixture(AREA, 'paper_button', SRC_PAGE, buttons),
    fixture(AREA, 'runs', `${SRC}, ${SRC_PAGE}`, scripted),
  ];
}
