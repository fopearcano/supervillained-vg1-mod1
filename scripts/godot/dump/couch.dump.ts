/**
 * COUCH against the TS (godot/src/ui/screens/couch_scene.gd; godot/tests/unit/test_summary.gd), computed in the
 * harness's Chromium with src/ui/screens/couchScene.ts built on the booted game (its pixel font: real PIXI, no mocks),
 * over saves written into the page's localStorage (every item the page held is put back after). The page's Date.now()
 * is the harness's FIXED_NOW (1 January 2026 12:00 UTC) and it runs in UTC (scripts/harness.mjs, timezoneId): the
 * Godot test sets CampaignSave.clock to that time and Format.time_zone_bias to 0. The game the scene gets is the
 * page's with an Input of its own and an audio whose `play` writes "sound:<name>" into the run's log. Numbers as `d`
 * writes them (safe integers plain, anything else "d:" bits); every one comes from + - * /, Math.round, Math.floor,
 * Math.min and Math.max: exact.
 * - `screens`: [{ name, story (the saved story's text, localStorage 'supervillained:story', null for none), records
 *   (the 'supervillained:records' text, null for none), pausesBelow, root (the root's children in order: 'dim',
 *   'card', 'body'), frames }]: a CouchScene over each save (`new`: nothing saved;
 *   `half`: thirteen scenes, fractional and negative meters, the mail, a Green Zone best; `knight` and `witness`: the
 *   story finished, each ending, one with a best (negative half stars) and one without; `odd`: a damaged version-3
 *   save, meters and counts of other types, a record with fields of other types; `falsy` and `strange`: damaged
 *   version-3 saves whose counts, coins and meters are booleans, strings, arrays with holes, objects, NaN, -0 and
 *   1e+21 as text, with a falsy record (0) and a record that is a string), built once and resized through
 *   VIEWS (`half`) or SHORT (the others) in order. A frame after `resize(w, h)`: { w, h, dim (fills), card (fills),
 *   body [x, y], cardRect [x, y, w, h], closeRect [x, y, w, h], children } where `children` are the body's in order:
 *   ["g", fills] (the scene's graphics), ["c", caption x, caption y, captionWidth, box fills] (CLOSE), ["t", T] (a
 *   PixelText), ["b", x, y, textW, textH, [T, T]] (a BoldText and its two texts) with T [spans [[text, color | null]],
 *   color, maxWidth, lineGap, scale, x, y, textWidth, textHeight]; fills as layout.dump.ts writes them: [[color, alpha,
 *   [[x, y, w, h], ...]], ...]; node positions plus 0 (-0 read as 0: PIXI keeps +0 where a Godot node keeps -0).
 * - `runs`: [{ save, ops, states }]: a CouchScene over a save of `screens` played through ops ["resize", w, h], ["key",
 *   action] (input.trigger), ["update"] (input.update(1/60), then the scene's update(1/60)), ["tap", x, y]
 *   (input.pushTap: taps on the card's and CLOSE's edges and margins, computed from cardRect and closeRect when the op
 *   comes), ["back"] (the scene's back()), ["reopen"] (the private `closed` set back to false: a sweep of taps on one
 *   scene); states[k] after ops[k]: [calls since the op before ("close", "sound:<name>"), time, cardRect, closeRect].
 */
import type { Container, Graphics } from 'pixi.js';
import type { Game } from '../../../src/core/app/game';
import { CHAPTERS } from '../../../src/content/campaign/chapters';
import { saveCampaign } from '../../../src/core/state/campaignSave';
import { Input } from '../../../src/core/input';
import { PixelText } from '../../../src/core/render/text/pixelText';
import { markComplete, newCampaign } from '../../../src/systems/campaign/rules';
import type { CampaignState } from '../../../src/systems/campaign/model';
import { CouchScene } from '../../../src/ui/screens/couchScene';
import { BoldText, CardButton, textH, textW } from '../../../src/ui/widgets/paperCard';
import { SIZES } from './layout.dump';
import { d, fixture, type Fixture } from './_lib';

const AREA = 'couch';
const SRC = 'src/ui/screens/couchScene.ts';
const DT = 1 / 60;
const P = 'supervillained:';
/** scripts/harness.mjs FIXED_NOW. */
const FIXED_NOW = Date.UTC(2026, 0, 1, 12, 0, 0);

/** layout.dump.ts's views, then odd ones (a half rounded), negative ones (a negative half rounded), and back. */
const VIEWS: [number, number][] = [
  ...SIZES,
  [431, 201], [201, 431], [217, 401], [433, 203], [345, 213], [800, 360], [300, 220], [397, 211], [398, 211],
  [-201, -431], [-431, -201], [-430, -200], [-203, -437], [216, 400],
];
/** The views of the saves not laid out through them all (upright, roomy and narrow sideways, negative). */
const SHORT: [number, number][] = [[216, 400], [523, 235], [341, 211], [431, 201], [-201, -431], [-430, -200], [164, 258], [217, 401]];

// --- The saves -----------------------------------------------------------------------------------------------------------

const ALL = CHAPTERS.flatMap((c) => c.subLevels.map((s) => s.id));

interface Save {
  name: string;
  story: string | null;
  records: string | null;
}

/** The text saveCampaign writes for `state` saved at `at`. */
function saved(state: CampaignState, at: number): string {
  saveCampaign(state, at);
  return localStorage.getItem(P + 'story')!;
}

function saves(): Save[] {
  const half = newCampaign();
  for (const id of ALL.slice(0, 13)) markComplete(half, id);
  half.meters = { sentiment: 37.5, supervillained: 120, grace: -0.3, standing: -2.5 };
  half.book.values = ['A', 'B', 'C'];
  half.book.marvels = ['M1', 'M2'];
  half.book.items = ['I1', 'I2', 'I3', 'I4', 'I5'];
  half.book.shards = ['S1', 'S2', 'S3', 'S4'];
  half.coins = 17;
  half.playTime = 3725.4;

  const knight = newCampaign();
  for (const id of ALL) markComplete(knight, id);
  knight.flags.oath = 'enforced';
  knight.abilities = ['knight'];
  knight.meters = { sentiment: 100, supervillained: 91, grace: 64, standing: 12 };
  knight.book.values = Array.from({ length: 23 }, (_, k) => `V${k}`);
  knight.coins = 1234;
  knight.playTime = 45 * 3600 + 7 * 60 + 59;

  const witness = newCampaign();
  for (const id of ALL) markComplete(witness, id);
  witness.meters = { sentiment: 0, supervillained: 99.5, grace: 100, standing: 0.49 };
  witness.playTime = 45;
  witness.coins = 2.5;

  const odd = JSON.stringify({
    version: 3,
    meters: { sentiment: '45', supervillained: null, grace: true, standing: [7] },
    flags: {},
    book: { values: 'ABC', marvels: { length: 2 }, items: [1, 2], shards: 5 },
    completed: ['1.0', '1.1', '2.1'],
    abilities: [],
    coins: null,
    playTime: 59.9,
    savedAt: Date.UTC(2025, 11, 31, 23, 59, 30),
  });

  // Damaged version-3 saves whose counts, coins and meters read as text of every kind (String of a boolean, a string,
  // an array with holes and nested arrays, an object; NaN, -0 and 1e+21 meters), with a falsy record (0: NOT WALKED
  // YET) and a truthy record that is no object (a string: its fields undefined).
  const falsy = JSON.stringify({
    version: 3,
    meters: { sentiment: '', supervillained: [], grace: [1, 2], standing: {} },
    flags: {},
    book: { values: true, marvels: { length: true }, items: { length: 'seven' }, shards: 'A\u00c4\ud834\udd1e' },
    completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1'],
    abilities: [],
    coins: [1, [2, null], 'x', true, { a: 1 }, 2.5],
    playTime: 360000.5,
    savedAt: -1,
  });
  const strange = JSON.stringify({
    version: 3,
    meters: { sentiment: 100.5, supervillained: -0.5, grace: 1e21, standing: 49.5 },
    flags: {},
    book: { values: { length: [3] }, marvels: { length: {} }, items: 'abc', shards: { length: false } },
    completed: ['1.0', '2.1'],
    abilities: ['knight'],
    coins: { n: 1 },
    playTime: 0.4,
    savedAt: Date.UTC(2026, 11, 31, 23, 59, 59),
  });

  return [
    { name: 'new', story: null, records: null },
    {
      name: 'half',
      story: saved(half, FIXED_NOW - 2 * 3600000 - 35 * 60000),
      records: JSON.stringify({ level1: { score: 1234.7, stars: 2.5, time: 95.3 } }),
    },
    {
      name: 'knight',
      story: saved(knight, Date.UTC(2025, 6, 4, 9, 5)),
      records: JSON.stringify({ level1: { score: 98765.4, stars: -2.5, time: 3599.9 } }),
    },
    { name: 'witness', story: saved(witness, FIXED_NOW), records: JSON.stringify({ level2: { score: 5, stars: 1, time: 3 } }) },
    { name: 'odd', story: odd, records: JSON.stringify({ level1: { score: '12', time: null } }) },
    { name: 'falsy', story: falsy, records: JSON.stringify({ level1: 0 }) },
    { name: 'strange', story: strange, records: JSON.stringify({ level1: 'abc' }) },
  ];
}

/** Puts a save's items into localStorage (null removes). */
function put(save: Save): void {
  for (const [key, text] of [
    ['story', save.story],
    ['records', save.records],
  ] as const) {
    if (text === null) localStorage.removeItem(P + key);
    else localStorage.setItem(P + key, text);
  }
}

// --- What the scene shows --------------------------------------------------------------------------------------------------

/** A Graphics' fills: [[color, alpha, [[x, y, w, h], ...]], ...] (layout.dump.ts's `fillsOf`). */
function fillsOf(g: Graphics): unknown[] {
  type Instr = { action: string; data: { style: { color: number; alpha: number }; path: { instructions: { action: string; data: number[] }[] } } };
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    if (ins.action !== 'fill') throw new Error(`couch dump: a ${ins.action} instruction`);
    const rects = ins.data.path.instructions.filter((p) => p.action === 'rect').map((p) => p.data.slice(0, 4).map(d));
    if (rects.length !== ins.data.path.instructions.filter((p) => p.action !== 'moveTo').length) throw new Error('couch dump: a path with more than rects');
    if (rects.length) out.push([d(ins.data.style.color), d(ins.data.style.alpha), rects]);
  }
  return out;
}

function textState(t: PixelText): unknown[] {
  const spans = (t as unknown as { content: { text: string; color?: string }[] }).content;
  const st = t.style;
  return [
    spans.map((s) => [s.text, s.color ?? null]),
    st.color,
    d(st.maxWidth),
    d(st.lineGap),
    d(st.scale),
    d(t.position.x + 0),
    d(t.position.y + 0),
    d(t.textWidth),
    d(t.textHeight),
  ];
}

type Inside = {
  dim: Graphics;
  card: Graphics;
  body: Container;
  gfx: Graphics;
  closeButton: CardButton;
  cardRect: { x: number; y: number; w: number; h: number };
  closeRect: { x: number; y: number; w: number; h: number };
  time: number;
  closed: boolean;
};

const rect = (r: { x: number; y: number; w: number; h: number }): unknown[] => [d(r.x), d(r.y), d(r.w), d(r.h)];

function frame(scene: CouchScene, w: number, h: number): unknown {
  scene.resize(w, h);
  const s = scene as unknown as Inside;
  const children = s.body.children.map((c) => {
    if (c === s.gfx) return ['g', fillsOf(s.gfx)];
    if (c === s.closeButton) {
      const caption = s.closeButton.children[1] as PixelText;
      return ['c', d(caption.x + 0), d(caption.y + 0), d(s.closeButton.captionWidth), fillsOf(s.closeButton.children[0] as Graphics)];
    }
    if (c instanceof PixelText) return ['t', textState(c)];
    if (c instanceof BoldText) return ['b', d(c.x + 0), d(c.y + 0), d(textW(c)), d(textH(c)), c.children.map((t) => textState(t as PixelText))];
    throw new Error('couch dump: an unknown child');
  });
  return {
    w,
    h,
    dim: fillsOf(s.dim),
    card: fillsOf(s.card),
    body: [d(s.body.x + 0), d(s.body.y + 0)],
    cardRect: rect(s.cardRect),
    closeRect: rect(s.closeRect),
    children,
  };
}

/** The page's game with an Input of its own and an audio writing what it plays into `log`. */
function fakeGame(log: string[]): Game {
  const live = (window as unknown as { __sv: { game: Game } }).__sv.game;
  const audio = { play: (name: string) => void log.push(`sound:${name}`) };
  return Object.create(live, { input: { value: new Input() }, audio: { value: audio } }) as Game;
}

function screens(all: Save[]): unknown[] {
  const out: unknown[] = [];
  for (const save of all) {
    put(save);
    const scene = new CouchScene(fakeGame([]), () => {});
    const views = save.name === 'half' ? VIEWS : SHORT;
    const s = scene as unknown as Inside;
    const root = scene.root.children.map((c) => (c === s.dim ? 'dim' : c === s.card ? 'card' : c === s.body ? 'body' : '?'));
    out.push({
      name: save.name,
      story: save.story,
      records: save.records,
      pausesBelow: scene.pausesBelow,
      root,
      frames: views.map(([w, h]) => frame(scene, w, h)),
    });
    scene.root.destroy({ children: true });
  }
  return out;
}

// --- The closing rules -------------------------------------------------------------------------------------------------------

type Op = (string | number)[];

/** Taps round the card's edges (half a pixel in and out, the middle) and CLOSE's margins (6 px across, 5 px down). */
function edgeTaps(s: Inside): Op[] {
  const r = s.cardRect;
  const c = s.closeRect;
  const out: Op[] = [];
  const cardXs = [r.x - 0.5, r.x, r.x + 0.5, r.x + r.w / 2, r.x + r.w - 0.5, r.x + r.w, r.x + r.w + 0.5];
  const cardYs = [r.y - 0.5, r.y, r.y + r.h / 2, r.y + r.h, r.y + r.h + 0.5];
  for (const y of cardYs) for (const x of cardXs) out.push(['tap', x, y]);
  const closeXs = [c.x - 6.5, c.x - 6, c.x + c.w / 2, c.x + c.w + 6, c.x + c.w + 6.5];
  const closeYs = [c.y - 5.5, c.y - 5, c.y + c.h / 2, c.y + c.h + 5, c.y + c.h + 5.5];
  for (const y of closeYs) for (const x of closeXs) out.push(['tap', x, y]);
  return out;
}

/** A run: the ops (a function computes taps from the scene when it comes), played and recorded. */
function run(save: Save, script: (Op | ((s: Inside) => Op[]))[]): unknown {
  put(save);
  const log: string[] = [];
  const game = fakeGame(log);
  const scene = new CouchScene(game, () => void log.push('close'));
  const s = scene as unknown as Inside;
  const ops: Op[] = [];
  const states: unknown[] = [];
  const play = (op: Op): void => {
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
      case 'reopen':
        s.closed = false;
        break;
      default:
        throw new Error(`couch dump: op ${String(op[0])}`);
    }
    ops.push(op.map((x) => (typeof x === 'number' ? d(x) : x)));
    states.push([[...log], d(s.time), rect(s.cardRect), rect(s.closeRect)]);
  };
  for (const item of script) {
    if (typeof item === 'function') for (const op of item(s)) play(op);
    else play(item);
  }
  scene.root.destroy({ children: true });
  return { save: save.name, ops, states };
}

const updates = (n: number): Op[] => Array.from({ length: n }, () => ['update']);

/** After every tap of the sweep, an update reads it; a tap that closed the card opens it again. */
function sweep(s: Inside): Op[] {
  const out: Op[] = [];
  for (const tap of edgeTaps(s)) out.push(tap, ['update'], ['reopen']);
  return out;
}

function runs(all: Save[]): unknown[] {
  const by = (name: string) => all.find((s) => s.name === name)!;
  const out: unknown[] = [];
  // Escape closes at once, before the quarter second; a second Escape and Back do nothing more.
  out.push(run(by('half'), [['resize', 216, 400], ['update'], ['key', 'back'], ['update'], ['key', 'back'], ['update'], ['back']]));
  // Back (the scene's back()) closes at once, once.
  out.push(run(by('new'), [['resize', 523, 235], ['back'], ['back'], ['update']]));
  // A continue key before the quarter second is not read (and expires); one after it closes.
  out.push(run(by('half'), [['resize', 216, 400], ['key', 'confirm'], ...updates(20), ['key', 'action'], ['update'], ['key', 'pee'], ['update']]));
  // A continue key pressed just before the quarter second is read when it comes, if it is still pending.
  out.push(run(by('knight'), [['resize', 216, 400], ...updates(10), ['key', 'confirm'], ...updates(8)]));
  out.push(run(by('knight'), [['resize', 216, 400], ...updates(14), ['key', 'pee'], ...updates(3)]));
  // A tap before the quarter second stays queued and closes the card at the first update after it.
  out.push(run(by('witness'), [['resize', 216, 400], ['tap', 2, 2], ...updates(18)]));
  // Taps inside the card (not on CLOSE) do nothing; then one outside it closes; taps after it in the same update are dropped.
  out.push(
    run(by('half'), [
      ['resize', 216, 400],
      ...updates(16),
      (s) => [['tap', s.cardRect.x + 20, s.cardRect.y + 20]],
      ['update'],
      (s) => [['tap', s.cardRect.x + 30, s.cardRect.y + 40], ['tap', s.cardRect.x - 3, s.cardRect.y], ['tap', s.closeRect.x + 1, s.closeRect.y + 1]],
      ['update'],
      ['update'],
    ]),
  );
  // The sweeps: the card's edges and CLOSE's margins, upright, sideways roomy and narrow, a narrow upright view.
  for (const [name, w, h] of [
    ['half', 216, 400],
    ['half', 523, 235],
    ['half', 341, 211],
    ['new', 164, 258],
    ['knight', 431, 201],
    ['odd', 217, 401],
  ] as const) {
    out.push(run(by(name), [['resize', w, h], ...updates(16), sweep]));
  }
  // A turn of the phone moves the card: the taps follow the new rectangles.
  out.push(run(by('witness'), [['resize', 216, 400], ...updates(16), ['resize', 523, 235], sweep, ['resize', 341, 211], sweep]));
  return out;
}

export function dump(): Fixture[] {
  const keep: [string, string][] = [];
  for (let k = 0; k < localStorage.length; k++) {
    const key = localStorage.key(k)!;
    keep.push([key, localStorage.getItem(key)!]);
  }
  try {
    const all = saves();
    return [fixture(AREA, 'screens', SRC, screens(all)), fixture(AREA, 'runs', SRC, runs(all))];
  } finally {
    localStorage.clear();
    for (const [key, value] of keep) localStorage.setItem(key, value);
  }
}
