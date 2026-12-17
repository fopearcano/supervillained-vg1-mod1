/**
 * The mini-games' frame UI against the TS (godot/src/ui/minigames/result_banner.gd, button_list.gd, retry_view.gd,
 * action_hints.gd, godot/src/story/minigames/button_picker.gd, retry_choice.gd; godot/tests/unit/test_minigame_ui.gd),
 * computed in the harness's Chromium on the booted game (its pixel font: real PIXI, no mocks). Numbers as `d` writes
 * them (safe integers plain, anything else "d:" bits). A drawing is band.dump.ts's tree: the display tree flattened depth
 * first, one record per node: ["c", x, y, scale x, scale y, rotation, alpha, visible, children count] (a container),
 * ["g", x, y, alpha, visible, fills] (a Graphics: [color, alpha, [[x, y, w, h], ...]] each), ["t", text, color, scale,
 * maxWidth, lineGap, align, shadow, x, y, pivot x, pivot y, textWidth, textHeight, alpha, visible] (a PixelText).
 * "Tree changes" are [the tree's length, [[index, record]]: the records that changed since the op before (all of them
 * when the length changed)].
 * - `banner/geometry`: { heights: [[textH, bannerHeight]], widths: [[w, bannerTextWidth]], blocks: [[line w, line h,
 *   sub (null | [w, h]), w, h]], views: [{ w, h, byText: [[textW, x, y, w, h]] (textH 8, no `at`), byAt: [[textH, at
 *   (null | n), x, y, w, h]] (textW 100) }] } over upright, sideways, odd, tiny, zero, negative and NaN views.
 * - `banner/runs/<view>`: { view, ops, out }: a ResultBanner shown in each tone with lines of one, two and three wrapped
 *   lines, with and without a sub-line, with a place callback (named: "p250" returns 250, "pnull" null, "pneg" -5,
 *   "phalf" 123.5, "pbig" 1e6; each logs the height it is asked), laid out again at other views. ops ["show", text,
 *   tone, w, h, place | null, sub | null (omitted)] | ["layout", w, h]; out[k] after ops[k]: [rect [x, y, w, h], tone,
 *   subText, asked (the heights asked since the op before), tree changes].
 * - `list/runs`: { ops, out }: a ButtonList: ops ["add", id, label, x, y, w, color | null, even | null] (null:
 *   omitted) | ["row", id, label, y, color, w] (returns its height) | ["place", index, y, h] | ["clear"] | ["hl", k, time]
 *   (drawHighlight into a fresh Graphics with a cursor that answers k); out[k]: [buttons [[id, x, y, w, h]], the row's
 *   height or null, the highlight's fills or null, tree changes].
 * - `retry_view`: [{ w, h, textH, banner [x, y, w, h], labels, paints: [[cursor (-1 hidden | k: a KeyCursor shown on
 *   k), time, tree changes]] }]: a RetryView laid out under the banner of `textH`-tall text at each view, then painted.
 * - `picker/cursor`: [{ name, ops, out }]: a KeyCursor: ops ["move", dir, count, step ("column" | "toggle" | "grid2" |
 *   "grid3" | null: the default)] | ["select", i] | ["clamp", n] | ["show", n]; out[k]: [shown, index, current(c) for c
 *   in -1..6].
 * - `picker/runs`: [{ name, ops, out }]: a ButtonPicker over its own Input: ops ["buttons", [[id, x, y, w, h]]] |
 *   ["arrows", step name] | ["tap", x, y] | ["press", x, y] | ["release", x, y] | ["key", action] | ["update"] (the input
 *   stepped 1/60) | ["pick", { first?, guard?, steps? (the ids that step) }]; out[k] after a pick: [picked (null | [id,
 *   back]), shown, index, taps left, presses left, pending actions (in order)], else null.
 * - `picker/taps`: [{ name, buttons, steps (ids), xs, ys, hits }]: one tap at each (x, y) of the grid xs x ys (edges
 *   +- the tap margin and a half, thirds) on a fresh picker; hits[iy][ix]: the button picked (its index, -1 none) and
 *   +100 when picked backwards.
 * - `retry/<name>`: { view [w, h, textH], ops, out }: a RetryChoice laid out under a banner, over its own Input, stepped
 *   at 1/60: ops ["layout", w, h, textH] | ["update"] (input.update(1/60), then choice.update(1/60, input)) | ["tap",
 *   x, y] | ["press", x, y] | ["release", x, y] | ["key", action] | ["pilot", want] (choice.pilot with a fake autopilot
 *   whose tap logs and pushes a tap); out[k]: [result (an update's, else null), t (bits), live, view visible, armed,
 *   tapped, shown, index, current(2), taps left, presses left, pending actions, pilot taps [[x, y]], tree changes];
 *   `start` the view's records as first laid out, `wait` the updates up to the one that shows the buttons. Taps on
 *   buttons are computed when the op comes (a button's middle or a point beside it), written as taps.
 * - `retry/thresholds`: `live` and the autopilot's tap with `t` set at their thresholds and an ulp either side.
 * - `hints`: { info: [[touch, rung, rungs, maxChars, text]], zone: [[touch, rung, rungs, text]], boat: [[touch,
 *   sideways, bailing, progress, text]], ladderNames, boatNames }.
 */
import { Container, Graphics } from 'pixi.js';
import { INPUT, STORY } from '../../../src/config';
import { Input } from '../../../src/core/input';
import { PixelText } from '../../../src/core/render/text/pixelText';
import { ButtonPicker, KeyCursor, type Picked } from '../../../src/story/minigames/buttonPicker';
import { RETRY_LABELS, RetryChoice } from '../../../src/story/minigames/retryChoice';
import type { Autopilot } from '../../../src/story/pilot/autopilot';
import type { StoryScene } from '../../../src/story/engine/storyScene';
import { BOAT_BAR_NAMES, boatCaption, LADDER_ZONE_NAMES, laddersClimbZone, laddersInfo } from '../../../src/ui/minigames/actionHints';
import { ButtonList, drawHighlight, type Button } from '../../../src/ui/minigames/buttonList';
import { bannerBlock, bannerHeight, bannerRect, bannerTextWidth, ResultBanner, type BannerTone } from '../../../src/ui/minigames/resultBanner';
import { RetryView } from '../../../src/ui/minigames/retryView';
import { gridStep } from '../../../src/ui/story/storyLayout';
import { columnStep, type ArrowDir } from '../../../src/ui/widgets/pickList';
import { SIZES } from './layout.dump';
import { d, fixture, type Fixture } from './_lib';

const AREA = 'minigame_ui';
const SRC_BANNER = 'src/ui/minigames/resultBanner.ts';
const SRC_LIST = 'src/ui/minigames/buttonList.ts';
const SRC_VIEW = 'src/ui/minigames/retryView.ts';
const SRC_HINTS = 'src/ui/minigames/actionHints.ts';
const SRC_PICKER = 'src/story/minigames/buttonPicker.ts';
const SRC_CHOICE = 'src/story/minigames/retryChoice.ts';
const DT = 1 / 60;

/** layout.dump.ts's views, then the TS tests' others, odd ones (a half rounded), tiny and negative ones (a negative half). */
const VIEWS: [number, number][] = [
  ...SIZES,
  [192, 310], [480, 216], [480, 270], [270, 437], [270, 643], [180, 291], [187, 302],
  [431, 201], [201, 431], [345, 213], [217, 401], [99, 151], [800, 360], [37, 51], [36, 49], [1, 1], [0, 0],
  [-201, -431], [-431, -201], [-203, -437], [-37, 51],
];

const num = (x: number | null): unknown => (x === null ? null : d(x));
const rectOf = (r: { x: number; y: number; w: number; h: number }): unknown[] => [d(r.x), d(r.y), d(r.w), d(r.h)];
const json = (v: unknown): string => JSON.stringify(v);

// --- The drawing as records (band.dump.ts's) ---------------------------------------------------------------------------

type TextInside = { content: { text: string; color?: string }[] };
const textOf = (t: PixelText): string => (t as unknown as TextInside).content.map((s) => s.text).join('');

type Instr = { action: string; data: { style: { color: number; alpha: number }; path: { instructions: { action: string; data: number[] }[] } } };

/** A Graphics' fills, [color, alpha, rects] each (an empty path's fill left out). */
function fillsOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    if (ins.action !== 'fill') throw new Error(`minigame_ui dump: a ${ins.action} instruction`);
    const rects = ins.data.path.instructions.filter((p) => p.action === 'rect').map((p) => p.data.slice(0, 4).map(d));
    if (rects.length !== ins.data.path.instructions.filter((p) => p.action !== 'moveTo').length) throw new Error('minigame_ui dump: a path with more than rects');
    if (rects.length) out.push([d(ins.data.style.color), d(ins.data.style.alpha), rects]);
  }
  return out;
}

/** The display tree under `c` (itself first), depth first, a record a node. */
function flat(c: Container, out: unknown[] = []): unknown[] {
  if (c instanceof PixelText) {
    const st = c.style;
    out.push(['t', textOf(c), st.color, d(st.scale), d(st.maxWidth), d(st.lineGap), st.align, st.shadow, d(c.x), d(c.y), d(c.pivot.x), d(c.pivot.y), d(c.textWidth), d(c.textHeight), d(c.alpha), c.visible]);
    return out;
  }
  if (c instanceof Graphics) {
    out.push(['g', d(c.x), d(c.y), d(c.alpha), c.visible, fillsOf(c)]);
    return out;
  }
  out.push(['c', d(c.x), d(c.y), d(c.scale.x), d(c.scale.y), d(c.rotation), d(c.alpha), c.visible, c.children.length]);
  for (const k of c.children) flat(k as Container, out);
  return out;
}

/** [the tree's length, the records of `tree` that differ from `last` ([[index, record]]): all when its length changed]. */
function changes(tree: string[], last: string[]): unknown[] {
  const out: unknown[] = [];
  tree.forEach((s, k) => {
    if (tree.length !== last.length || s !== last[k]) out.push([k, JSON.parse(s)]);
  });
  return [tree.length, out];
}

// --- The banner's geometry -----------------------------------------------------------------------------------------------

function geometry(): Fixture {
  const heights = [8, 18, 28, 0, -3, 7.5, 19.5, -0.5, Number.NaN].map((th) => [d(th), d(bannerHeight(th))]);
  const ws = [...new Set([...VIEWS.map(([w]) => w), 36, 35.5, Number.NaN, Infinity])];
  const widths = ws.map((w) => [d(w), d(bannerTextWidth(w))]);
  const sizes: [number, number][] = [[80, 8], [128, 18], [160, 18], [0, 0], [-5, 8], [7.5, 3.5], [Number.NaN, 8], [80, Number.NaN]];
  const blocks: unknown[] = [];
  for (const line of sizes) {
    const l = { w: line[0], h: line[1] };
    blocks.push([d(l.w), d(l.h), null, ...Object.values(bannerBlock(l, null)).map(d)]);
    for (const sub of sizes) {
      const s = { w: sub[0], h: sub[1] };
      const b = bannerBlock(l, s);
      blocks.push([d(l.w), d(l.h), [d(s.w), d(s.h)], d(b.w), d(b.h)]);
    }
  }
  const views: unknown[] = [];
  // (Views whose middle lands on a negative half: [0, 0] and [-30, -20] with an odd plate (textH 7 or 9).)
  for (const [w, h] of [...VIEWS, [-30, -20], [-31, -40], [Number.NaN, 400], [216, Number.NaN]] as [number, number][]) {
    const tw = bannerTextWidth(w);
    const byText = [0, 8, 72, 100, 9.5, -8, 232, 1000, tw - 0.5, tw, tw + 1, Math.min(232, tw)].map((textW) => {
      const r = bannerRect(w, h, textW, 8);
      return [d(textW), ...rectOf(r)];
    });
    const byAt: unknown[] = [];
    for (const textH of [8, 18, 28, 0, 7.5, 7, 9]) {
      const bh = bannerHeight(textH);
      for (const at of [null, 0, -5, 10, 52, 52.5, 60.5, -0.5, 1.5, 300, h - bh, h - bh + 0.5, h - bh - 0.5, h, Number.NaN]) {
        const r = at === null ? bannerRect(w, h, 100, textH) : bannerRect(w, h, 100, textH, at);
        byAt.push([d(textH), num(at), ...rectOf(r)]);
      }
    }
    views.push({ w: d(w), h: d(h), byText, byAt });
  }
  return fixture(AREA, 'banner/geometry', SRC_BANNER, { heights, widths, blocks, views });
}

// --- The banner drawn ----------------------------------------------------------------------------------------------------

/** One, two and three lines upright (22 letters a line at 216 px), and five. */
const ONE = 'IN STEP!';
const TWO = 'THE PARADE MARCHED ON IN STEP';
const THREE = 'THE CROSS WENT DOWN THE STREET AND THE CROWD WENT WITH IT';
const FIVE = 'THE CROSS WENT DOWN THE STREET AND THE CROWD WENT WITH IT, SINGING, ALL THE WAY TO THE HARBOUR';
const ROUGH_SUB = `TWO SLIPS\n${'A SMALLER REWARD'}`;
const LONG_SUB = 'THREE SLIPS AND A FALL ON THE QUAY, AND THE DRUM LOST ITS SKIN\nA SMALLER REWARD';

type BannerOp = ['show', string, BannerTone, number, number, string | null, string | null] | ['layout', number, number];

function bannerRun(name: string, view: [number, number], other: [number, number]): Fixture {
  const [w, h] = view;
  const [w2, h2] = other;
  const ops: BannerOp[] = [
    ['show', ONE, 'won', w, h, null, null],
    ['layout', w2, h2],
    ['layout', w, h],
    ['show', TWO, 'lost', w, h, null, null],
    ['show', THREE, 'rough', w, h, null, ROUGH_SUB],
    ['layout', w2, h2],
    ['show', ONE, 'rough', w, h, null, LONG_SUB],
    ['show', TWO, 'won', w, h, 'p250', ''],
    ['layout', w2, h2],
    ['show', FIVE, 'lost', w, h, null, null],
    ['show', ONE, 'rough', w, h, 'pnull', ROUGH_SUB],
    ['show', ONE, 'won', w, h, 'pneg', null],
    ['layout', w2, h2],
    ['show', TWO, 'rough', w, h, 'phalf', ROUGH_SUB],
    ['show', ONE, 'lost', w, h, 'pbig', null],
    ['layout', w, h],
    ['show', '', 'won', w2, h2, null, ''],
    ['show', 'IN ORDER, AT LAST', 'rough', w, h, null, null],
    ['show', THREE, 'won', w, h, null, null],
  ];
  const banner = new ResultBanner();
  const asked: number[] = [];
  const places: Record<string, (bh: number) => number | null> = {
    p250: (bh) => (asked.push(bh), 250),
    pnull: (bh) => (asked.push(bh), null),
    pneg: (bh) => (asked.push(bh), -5),
    phalf: (bh) => (asked.push(bh), 123.5),
    pbig: (bh) => (asked.push(bh), 1e6),
  };
  let last: string[] = [];
  const out = ops.map((op) => {
    asked.length = 0;
    if (op[0] === 'show') {
      const [, text, tone, sw, sh, place, sub] = op;
      const p = place === null ? undefined : places[place];
      if (sub === null) banner.show(text, tone, sw, sh, p);
      else banner.show(text, tone, sw, sh, p, sub);
    } else banner.layout(op[1], op[2]);
    const tree = flat(banner).map(json);
    const changed = changes(tree, last);
    last = tree;
    return [rectOf(banner.rect), banner.tone, banner.subText, asked.map(d), changed];
  });
  banner.destroy({ children: true });
  const opsOut = ops.map((op) => op.map((x) => (typeof x === 'number' ? d(x) : x)));
  return fixture(AREA, `banner/runs/${name}`, SRC_BANNER, { view: [d(w), d(h)], other: [d(w2), d(h2)], ops: opsOut, out });
}

function bannerRuns(): Fixture[] {
  return [
    bannerRun('upright', [216, 400], [430, 200]),
    bannerRun('narrow', [192, 310], [523, 235]),
    bannerRun('sideways', [430, 200], [216, 400]),
    bannerRun('tablet', [341, 211], [217, 401]),
    bannerRun('odd', [217, 401], [345, 213]),
    bannerRun('tiny', [37, 51], [99, 151]),
    bannerRun('negative', [-201, -431], [-431, -201]),
  ];
}

// --- The button list ------------------------------------------------------------------------------------------------------

type ListOp =
  | ['add', string, string, number, number, number, string | null, boolean | null]
  | ['row', string, string, number, string, number]
  | ['place', number, number, number]
  | ['clear']
  | ['hl', number, number];

function listRun(): Fixture {
  const ops: ListOp[] = [
    ['add', 'retry', 'TRY AGAIN', 52, 220, 112, '#ffe23a', null],
    ['add', 'on', 'GO ON', 52, 242, 112, null, null],
    ['hl', -1, 0],
    ['hl', 0, 0],
    ['hl', 0, 0.25],
    ['hl', 1, 0.2499],
    ['hl', 1, 0.5],
    ['hl', 0, 0.75],
    ['hl', 0, -0.1],
    ['hl', 1, -0.25],
    ['hl', 1, -0.3],
    ['hl', 0, Number.NaN],
    ['hl', 1, 1e9 + 0.25],
    ['add', 'slot0', 'READ IT ALOUD AND SEND IT', 16, 100, 184, '#ffffff', true],
    ['add', 'slot1', 'READ IT ALOUD AND SEND IT', 16.5, 130.5, 120.5, '#ffffff', false],
    ['add', 'slot2', 'WERE COMPELLED BY OUR DEBT TO VENICE', 7, -3.5, 99.5, null, true],
    ['add', 'w1', 'A', 0, 0, 8, null, null],
    ['add', 'w2', 'NARROW ONE', -10, 5, 33, null, true],
    ['add', 'w3', 'ZERO', 3, 3, 0, null, true],
    ['add', 'w4', 'NEGATIVE WIDTH', 3, 3, -10, null, null],
    ['add', 'w5', 'TWO\nLINES', 40, 300, 60, null, true],
    ['add', 'w6', 'AN EVEN LONGER LABEL TO BALANCE OVER THREE OR FOUR LINES AT LEAST', 10, 10, 97, null, true],
    ['hl', 2, 0.1],
    ['hl', 4, 0.3],
    ['row', 'line0', 'OUR DEBT TO VENICE COMPELLED US', 60, '#ffe23a', 216],
    ['row', 'line1', 'PENITENT', 77.5, '#3ff0ff', 430],
    ['row', 'line2', 'A ROW ON A SCREEN TOO NARROW FOR IT', 3, '#ffffff', 41],
    ['row', 'line3', 'X', -7, '#ffffff', 39],
    ['row', 'line4', '', 0, '#ffffff', 217],
    ['place', 0, 150, 20],
    ['place', 3, 47.5, 31],
    ['place', 12, -4, 0],
    ['place', 1, 10.5, 15],
    ['hl', 0, 0.1],
    ['hl', 12, 0.9],
    ['clear'],
    ['hl', -1, 0.1],
    ['add', 'again', 'TRY AGAIN', 129, 80, 112, '#ffe23a', null],
    ['add', 'on', 'GO ON', 247, 80, 112, '#3ff0ff', null],
    ['hl', 1, 0.3],
    // Labels whose middle lands on a negative half (JS rounds -13.5 to -13): add's x and y, a row's x and y, place's.
    ['add', 'nh0', 'HALF', -20, -20.5, 13, null, null],
    ['add', 'nh1', 'TWO\nHALVES', -31, -100.5, 21, '#ffffff', null],
    ['row', 'nrow0', 'NEG', -12.5, '#ffffff', -41],
    ['row', 'nrow1', 'NEG', -30.5, '#ffffff', -27],
    ['place', 2, -12.5, 0],
    ['place', 3, -20, 15],
    ['place', 4, -9, -7],
    ['hl', 2, 0.1],
    ['clear'],
    ['clear'],
  ];
  const list = new ButtonList();
  let last: string[] = [];
  const out = ops.map((op) => {
    let row: unknown = null;
    let hl: unknown = null;
    switch (op[0]) {
      case 'add': {
        const [, id, label, x, y, w, color, even] = op;
        if (color === null && even === null) list.add(id, label, x, y, w);
        else if (even === null) list.add(id, label, x, y, w, color!);
        else if (color === null) list.add(id, label, x, y, w, undefined, even);
        else list.add(id, label, x, y, w, color, even);
        break;
      }
      case 'row':
        row = d(list.addRow(op[1], op[2], op[3], op[4], op[5]));
        break;
      case 'place':
        list.place(list.buttons[op[1]]!, op[2], op[3]);
        break;
      case 'clear':
        list.clear();
        break;
      case 'hl': {
        const g = new Graphics();
        const k = op[1];
        drawHighlight(g, list.buttons, { current: () => k }, op[2]);
        hl = fillsOf(g);
        g.destroy();
        break;
      }
    }
    const tree = flat(list).map(json);
    const changed = changes(tree, last);
    last = tree;
    return [list.buttons.map((b) => [b.id, d(b.x), d(b.y), d(b.w), d(b.h)]), row, hl, changed];
  });
  list.destroy({ children: true });
  return fixture(AREA, 'list/runs', SRC_LIST, { ops: ops.map((op) => op.map((x) => (typeof x === 'number' ? d(x) : x))), out });
}

// --- The retry view ------------------------------------------------------------------------------------------------------

function retryViews(): Fixture {
  const out: unknown[] = [];
  const views: [number, number][] = [
    [430, 200], [480, 216], [523, 235], [341, 211], [320, 198], [480, 270], [642, 270], [192, 310], [200, 430],
    [216, 400], [270, 437], [270, 643], [180, 291], [187, 302], [217, 401], [431, 201], [99, 151], [-201, -431], [-431, -201],
  ];
  const paints: [number, number][] = [[-1, 0], [0, 0], [0, 0.25], [1, 0.3], [1, 0.5], [-1, 1]];
  for (const [w, h] of views) {
    for (const textH of [8, 18, 28]) {
      const labels = textH === 28 && w === 216 ? { retry: 'TRY AGAIN, AND AGAIN, AND AGAIN', on: 'GO ON' } : RETRY_LABELS;
      const banner = bannerRect(w, h, Math.min(232, bannerTextWidth(w)), textH);
      const view = new RetryView();
      view.layout(w, h, banner, labels);
      let last: string[] = [];
      const ps = paints.map(([k, time]) => {
        const c = new KeyCursor();
        if (k >= 0) {
          c.select(k);
          c.show(2);
        }
        view.draw(c, time);
        const tree = flat(view).map(json);
        const changed = changes(tree, last);
        last = tree;
        return [k, d(time), changed];
      });
      view.destroy({ children: true });
      out.push({ w, h, textH, banner: rectOf(banner), labels, paints: ps });
    }
  }
  return fixture(AREA, 'retry_view', SRC_VIEW, out);
}

// --- The key cursor ------------------------------------------------------------------------------------------------------

type StepName = 'column' | 'toggle' | 'grid2' | 'grid3' | null;
type CursorOp = ['move', ArrowDir, number, StepName] | ['select', number] | ['clamp', number] | ['show', number];

/** RetryChoice's TOGGLE (private there): the picker's arrows once a choice is made (read once, the choice dropped). */
let toggle: ((k: number, n: number, dir: ArrowDir) => number) | null = null;
function TOGGLE(): (k: number, n: number, dir: ArrowDir) => number {
  if (!toggle) {
    const c = new RetryChoice();
    toggle = c.picker.arrows;
    c.destroy();
  }
  return toggle;
}

function stepOf(name: StepName): ((k: number, n: number, dir: ArrowDir) => number) | undefined {
  if (name === null) return undefined;
  if (name === 'column') return columnStep;
  if (name === 'toggle') return TOGGLE();
  const cols = name === 'grid2' ? 2 : 3;
  return (k, n, dir) => gridStep(k, n, cols, dir);
}

type CursorInside = { shown: boolean; index: number };

function cursorRuns(): Fixture {
  const dirs: ArrowDir[] = ['up', 'down', 'left', 'right'];
  const runs: { name: string; ops: CursorOp[] }[] = [
    { name: 'shows-first', ops: [['move', 'down', 4, null], ['move', 'down', 4, null]] },
    { name: 'wraps', ops: [['move', 'up', 3, null], ['move', 'up', 3, null], ['move', 'down', 3, null], ['move', 'right', 3, null], ['move', 'left', 3, null]] },
    { name: 'grid', ops: [['move', 'down', 5, 'grid2'], ['move', 'down', 5, 'grid2'], ['move', 'right', 5, 'grid2'], ['move', 'down', 5, 'grid2'], ['move', 'up', 5, 'grid2'], ['move', 'left', 5, 'grid2']] },
    { name: 'shrinks', ops: [['move', 'down', 4, null], ['move', 'up', 4, null], ['move', 'up', 2, null], ['move', 'down', 0, null], ['move', 'down', -1, null], ['move', 'up', 1, null]] },
    { name: 'clamp', ops: [['move', 'down', 4, null], ['move', 'up', 4, null], ['clamp', 2], ['clamp', 0], ['clamp', -2], ['clamp', 6], ['select', 5], ['clamp', 5], ['clamp', 1]] },
    { name: 'show', ops: [['select', 2], ['show', 4], ['select', 7], ['show', 0], ['show', -1], ['show', 3]] },
    { name: 'empty-show', ops: [['show', 0], ['move', 'up', 0, null], ['select', -1], ['show', 2]] },
    { name: 'tap-hidden', ops: [['select', 2], ['move', 'down', 4, null], ['move', 'down', 4, 'column']] },
    { name: 'toggle', ops: [['move', 'right', 2, 'toggle'], ['move', 'right', 2, 'toggle'], ['move', 'up', 2, 'toggle'], ['move', 'down', 2, 'toggle'], ['move', 'left', 2, 'toggle'], ['move', 'left', 2, 'toggle'], ['move', 'down', 1, 'toggle'], ['move', 'up', 3, 'toggle']] },
    // An index below -1 (select's only way there): current(0) stays -1 while shown, current(n) reads it as it is.
    { name: 'negative-index', ops: [['select', -3], ['show', 2], ['move', 'down', 3, null], ['select', -3], ['move', 'up', 4, null], ['clamp', 0], ['select', -2], ['clamp', 3]] },
    { name: 'grid3', ops: [['select', 4], ['move', 'up', 7, 'grid3'], ['move', 'up', 7, 'grid3'], ['move', 'up', 7, 'grid3'], ['move', 'right', 7, 'grid3'], ['move', 'down', 7, 'grid3'], ['move', 'down', 7, 'grid3'], ['move', 'left', 7, 'grid3'], ['move', 'down', 2, 'grid3']] },
  ];
  // A long mixed run from a fixed pattern: every dir, counts 0..6, every step.
  const mixed: CursorOp[] = [];
  const steps: StepName[] = [null, 'column', 'toggle', 'grid2', 'grid3'];
  for (let k = 0; k < 120; k++) {
    const kind = (k * 7) % 11;
    if (kind < 7) mixed.push(['move', dirs[(k * 3) % 4]!, (k * 5) % 7, steps[(k * 2) % 5]!]);
    else if (kind === 7) mixed.push(['select', (k * 3) % 8]);
    else if (kind === 8) mixed.push(['clamp', (k % 7) - 1]);
    else mixed.push(['show', (k % 6) - 1]);
  }
  runs.push({ name: 'mixed', ops: mixed });
  const out = runs.map(({ name, ops }) => {
    const c = new KeyCursor();
    const inside = c as unknown as CursorInside;
    const res = ops.map((op) => {
      if (op[0] === 'move') {
        const s = stepOf(op[3]);
        if (s) c.move(op[1], op[2], s);
        else c.move(op[1], op[2]);
      } else if (op[0] === 'select') c.select(op[1]);
      else if (op[0] === 'clamp') c.clamp(op[1]);
      else c.show(op[1]);
      const cur: number[] = [];
      for (let n = -1; n <= 6; n++) cur.push(c.current(n));
      return [inside.shown, inside.index, cur];
    });
    return { name, ops, out: res };
  });
  return fixture(AREA, 'picker/cursor', SRC_PICKER, out);
}

// --- The picker ------------------------------------------------------------------------------------------------------------

type BoxSpec = [string, number, number, number, number];
type PickSpec = { first?: string; guard?: boolean; steps?: string[] };
type PickerOp =
  | ['buttons', BoxSpec[]]
  | ['arrows', StepName]
  | ['tap', number, number]
  | ['press', number, number]
  | ['release', number, number]
  | ['key', string]
  | ['update']
  | ['pick', PickSpec];

const buttonsOf = (spec: BoxSpec[]): Button[] =>
  spec.map(([id, x, y, w, h]) => ({ id, x, y, w, h, t: null as unknown as PixelText }));

type InputInside = { pending: Map<string, number>; taps: unknown[]; presses: unknown[] };

const pickedOf = (p: Picked | null): unknown => (p ? [p.id, p.back] : null);

/** The letter's rows (4 px apart), as upright. */
const LETTER: BoxSpec[] = [
  ['slot0', 16, 100, 184, 24], ['slot1', 16, 128, 184, 24], ['slot2', 16, 156, 184, 24], ['send', 16, 184, 184, 16],
];
/** Two columns 6 px apart (the rumour sideways). */
const COLUMNS: BoxSpec[] = [['a', 20, 80, 120, 20], ['b', 146, 80, 120, 20], ['c', 20, 106, 120, 20], ['d', 146, 106, 120, 20], ['e', 20, 132, 120, 20]];
/** TRY AGAIN over GO ON (upright) and side by side (sideways). */
const RETRY_UP: BoxSpec[] = [['retry', 52, 226, 112, 16], ['on', 52, 248, 112, 16]];
const RETRY_SIDE: BoxSpec[] = [['retry', 100, 140, 112, 16], ['on', 218, 140, 112, 16]];
/** Overlapping, zero, negative and odd boxes. */
const ODD: BoxSpec[] = [['p', 10, 10, 40, 20], ['q', 30, 15, 40, 20], ['z', 100, 100, 0, 0], ['n', 200, 50, -20, -10], ['h', 60.5, 70.5, 17.5, 9.5]];
/** Two buttons with one id (`first` names the first of them), one between, one after. */
const DUP: BoxSpec[] = [['b', 10, 10, 40, 16], ['a', 10, 30, 40, 16], ['b', 10, 50, 40, 16], ['a', 10, 70, 40, 16], ['c', 10, 90, 40, 16]];

function pickerRun(name: string, ops: PickerOp[]): unknown {
  const picker = new ButtonPicker();
  const input = new Input();
  const inside = input as unknown as InputInside;
  const cur = picker.cursor as unknown as CursorInside;
  let buttons: Button[] = [];
  const out = ops.map((op) => {
    switch (op[0]) {
      case 'buttons':
        buttons = buttonsOf(op[1]);
        return null;
      case 'arrows': {
        const s = stepOf(op[1]);
        picker.arrows = s ?? columnStep;
        return null;
      }
      case 'tap':
        input.pushTap(op[1], op[2]);
        return null;
      case 'press':
        input.pushPress(op[1], op[2]);
        return null;
      case 'release':
        input.pushRelease(op[1], op[2]);
        return null;
      case 'key':
        input.trigger(op[1] as never);
        return null;
      case 'update':
        input.update(DT);
        return null;
      case 'pick': {
        const spec = op[1];
        const o: { first?: string; guard?: boolean; steps?: (id: string) => boolean } = {};
        if (spec.first !== undefined) o.first = spec.first;
        if (spec.guard !== undefined) o.guard = spec.guard;
        if (spec.steps !== undefined) {
          const ids = spec.steps;
          o.steps = (id) => ids.includes(id);
        }
        const p = picker.pick(input, buttons, o);
        return [pickedOf(p), cur.shown, cur.index, inside.taps.length, inside.presses.length, [...inside.pending.keys()]];
      }
    }
  });
  return { name, ops: ops.map((op) => op.map((x) => (typeof x === 'number' ? d(x) : x))), out };
}

const mid = (b: BoxSpec, dx = 0, dy = 0): ['tap', number, number] => ['tap', b[1] + b[3] / 2 + dx, b[2] + b[4] / 2 + dy];

function pickerRuns(): Fixture {
  const P: PickerOp = ['pick', {}];
  const runs = [
    // Taps: on each button, beside it within the margin and past it, between two (the nearer), two in a step (the first).
    pickerRun('taps', [
      ['buttons', LETTER],
      mid(LETTER[0]!), P, mid(LETTER[3]!), P,
      ['tap', 16 - INPUT.TAP_MARGIN.X, 112], P, ['tap', 16 - INPUT.TAP_MARGIN.X - 1, 112], P,
      ['tap', 200 + INPUT.TAP_MARGIN.X, 140], P, ['tap', 200 + INPUT.TAP_MARGIN.X + 0.5, 140], P,
      ['tap', 60, 100 - INPUT.TAP_MARGIN.Y], P, ['tap', 60, 100 - INPUT.TAP_MARGIN.Y - 1], P,
      ['tap', 60, 125], P, ['tap', 60, 127], P, ['tap', 60, 126], P,
      mid(LETTER[1]!), mid(LETTER[2]!), P,
      ['tap', 5, 5], mid(LETTER[2]!), P,
      ['tap', 300, 300], P,
      P,
    ]),
    // Keys: the first confirm only shows the highlight (on `first`), arrows show then move it, confirm picks, action and
    // pee pick too, a confirm and an arrow in one step, keys left over between picks.
    pickerRun('keys', [
      ['buttons', LETTER],
      ['key', 'confirm'], P,
      ['key', 'confirm'], P,
      ['key', 'down'], P, ['key', 'down'], P, ['key', 'up'], ['key', 'up'], P,
      ['key', 'action'], P, ['key', 'pee'], P,
      ['key', 'left'], ['key', 'right'], P,
      ['key', 'down'], ['key', 'confirm'], P,
      ['key', 'back'], ['key', 'confirm'], P,
    ]),
    pickerRun('first', [
      ['buttons', LETTER],
      ['key', 'confirm'], ['pick', { first: 'send' }],
      ['key', 'confirm'], ['pick', { first: 'send' }],
      ['buttons', RETRY_UP],
      ['key', 'confirm'], ['pick', { first: 'nothing' }],
    ]),
    pickerRun('first-fresh', [
      ['buttons', RETRY_UP],
      ['key', 'confirm'], ['pick', { first: 'on' }], ['key', 'action'], ['pick', { first: 'on' }],
    ]),
    pickerRun('first-missing', [
      ['buttons', RETRY_UP],
      ['key', 'confirm'], ['pick', { first: 'nothing' }], ['key', 'confirm'], ['pick', { first: 'nothing' }],
    ]),
    // Two buttons with the same id: `first` lights the first of them (findIndex).
    pickerRun('first-dup', [
      ['buttons', DUP],
      ['key', 'confirm'], ['pick', { first: 'a' }], ['key', 'confirm'], P,
    ]),
    pickerRun('first-dup-2', [
      ['buttons', DUP],
      ['key', 'confirm'], ['pick', { first: 'b' }], ['key', 'down'], P, ['key', 'confirm'], P,
    ]),
    // The guard: taps and confirm keys dropped (and consumed), arrows still move.
    pickerRun('guard', [
      ['buttons', LETTER],
      mid(LETTER[1]!), ['key', 'confirm'], ['pick', { guard: true }],
      ['key', 'down'], ['key', 'confirm'], ['pick', { guard: true }],
      ['key', 'down'], ['pick', { guard: true }],
      ['key', 'confirm'], ['pick', { guard: false }],
      mid(LETTER[0]!), ['pick', { guard: false }],
    ]),
    // Steps: < > on a word pick it backwards and forwards; a tap on its left third picks it backwards; on SEND they move.
    pickerRun('steps', [
      ['buttons', LETTER],
      ['key', 'down'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['key', 'right'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['key', 'left'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['key', 'left'], ['key', 'right'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['key', 'up'], ['key', 'left'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['key', 'right'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['tap', 16 + 184 / 3 - 0.5, 140], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['tap', 16 + 184 / 3, 140], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['tap', 10, 168], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['tap', 10, 190], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['tap', 10, 112], ['pick', { steps: [] }],
      ['key', 'left'], ['key', 'confirm'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      mid(LETTER[0]!), ['key', 'right'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
    ]),
    // A list that shrinks under the highlight (the rumour's pieces placed), then grows again.
    pickerRun('shrinks', [
      ['buttons', COLUMNS], ['arrows', 'grid2'],
      ['key', 'down'], P, ['key', 'down'], P, ['key', 'down'], P, ['key', 'right'], P,
      ['buttons', COLUMNS.slice(0, 2)], P, ['key', 'right'], P,
      ['buttons', COLUMNS], P, ['key', 'down'], P,
      ['buttons', []], ['key', 'down'], ['key', 'confirm'], P,
      ['buttons', COLUMNS.slice(0, 3)], ['key', 'confirm'], P,
      ['buttons', COLUMNS], ['tap', 143, 90], P, ['tap', 144, 90], P, ['tap', 142, 90], P,
    ]),
    // RetryChoice's arrows: any arrow toggles.
    pickerRun('toggle', [
      ['buttons', RETRY_SIDE], ['arrows', 'toggle'],
      ['key', 'right'], P, ['key', 'right'], P, ['key', 'right'], P, ['key', 'up'], P, ['key', 'left'], ['key', 'down'], P,
      ['key', 'confirm'], ['pick', { first: 'retry' }],
      ['tap', 215, 148], P, ['tap', 214.9, 148], P, ['tap', 215.1, 148], P,
    ]),
    // Several arrows in one step: read up, left, down, right (on a word, < picks it before v moves on; on a grid, the
    // moves add up in that order).
    pickerRun('arrow-order', [
      ['buttons', LETTER],
      ['key', 'down'], P, ['key', 'down'], P,
      ['key', 'right'], ['key', 'down'], ['key', 'left'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['key', 'down'], ['key', 'up'], ['key', 'left'], ['pick', { steps: ['slot0', 'slot1', 'slot2'] }],
      ['buttons', COLUMNS], ['arrows', 'grid2'],
      ['key', 'down'], P, ['key', 'right'], ['key', 'down'], P, ['key', 'left'], ['key', 'down'], ['key', 'up'], P,
      ['key', 'right'], ['key', 'down'], ['key', 'left'], ['key', 'up'], P,
    ]),
    // Presses are never read (left in the queue), releases are taps; an update expires old keys.
    pickerRun('presses', [
      ['buttons', ODD],
      ['press', 20, 20], P, ['release', 20, 20], P, ['release', 50, 25], P, ['release', 101, 101], P, ['release', 100, 100], P,
      ['release', 190, 45], P, ['release', 69, 75], P,
      ['key', 'down'], ...Array.from({ length: 40 }, (): PickerOp => ['update']), P,
      ['key', 'down'], ['update'], P,
    ]),
  ];
  return fixture(AREA, 'picker/runs', SRC_PICKER, runs);
}

/** The values either side of each edge (and the thirds) of the boxes: where a tap's answer can change. */
function around(edges: number[], margin: number): number[] {
  const out = new Set<number>();
  for (const e of edges) for (const k of [0, 0.5, 1, margin - 0.5, margin, margin + 0.5, margin + 1, 2 * margin, 2 * margin + 1]) {
    out.add(e - k);
    out.add(e + k);
  }
  return [...out].sort((a, b) => a - b);
}

function pickerTaps(): Fixture {
  const sets: { name: string; buttons: BoxSpec[]; steps: string[] }[] = [
    { name: 'letter', buttons: LETTER, steps: ['slot0', 'slot1', 'slot2'] },
    { name: 'columns', buttons: COLUMNS, steps: ['b', 'c'] },
    { name: 'retry-up', buttons: RETRY_UP, steps: [] },
    { name: 'retry-side', buttons: RETRY_SIDE, steps: ['on'] },
    { name: 'odd', buttons: ODD, steps: ['p', 'q', 'h', 'n'] },
  ];
  const out = sets.map(({ name, buttons, steps }) => {
    const xe: number[] = [];
    const ye: number[] = [];
    for (const [, x, y, w, h] of buttons) {
      xe.push(x, x + w, x + w / 3, x + w / 2);
      ye.push(y, y + h, y + h / 2);
    }
    const xs = around(xe, INPUT.TAP_MARGIN.X);
    const ys = around(ye, INPUT.TAP_MARGIN.Y);
    const list = buttonsOf(buttons);
    const hits = ys.map((y) =>
      xs.map((x) => {
        const input = new Input();
        input.pushTap(x, y);
        const p = new ButtonPicker().pick(input, list, { steps: (id) => steps.includes(id) });
        if (!p) return -1;
        return list.findIndex((b) => b.id === p.id) + (p.back ? 100 : 0);
      }),
    );
    return { name, buttons: buttons.map(([id, ...r]) => [id, ...r.map(d)]), steps, xs: xs.map(d), ys: ys.map(d), hits };
  });
  return fixture(AREA, 'picker/taps', SRC_PICKER, out);
}

// --- TRY AGAIN / GO ON ------------------------------------------------------------------------------------------------------

type ChoiceInside = { t: number; armed: boolean; tapped: boolean; view: RetryView; picker: ButtonPicker };
type RetryOp =
  | ['layout', number, number, number]
  | ['update']
  | ['tap', number, number]
  | ['press', number, number]
  | ['release', number, number]
  | ['key', string]
  | ['pilot', string];
type RetryEntry = RetryOp | ((c: RetryChoice) => RetryOp);

const tapOn = (k: number, dx = 0, dy = 0) => (c: RetryChoice): RetryOp => {
  const b = c.buttons[k]!;
  return ['tap', b.x + b.w / 2 + dx, b.y + b.h / 2 + dy];
};
const pressOn = (k: number) => (c: RetryChoice): RetryOp => {
  const b = c.buttons[k]!;
  return ['press', b.x + b.w / 2, b.y + b.h / 2];
};
const releaseOn = (k: number) => (c: RetryChoice): RetryOp => {
  const b = c.buttons[k]!;
  return ['release', b.x + b.w / 2, b.y + b.h / 2];
};
const ups = (n: number): RetryOp[] => Array.from({ length: n }, (): RetryOp => ['update']);
/** The updates up to the one that shows the buttons (`t` summed step by step, as the choice sums it). */
const WAIT = ((): number => {
  let t = 0;
  let k = 0;
  do {
    t += DT;
    k++;
  } while (t < STORY.MINI.RETRY_DELAY - 1e-9);
  return k;
})();

function retryRun(name: string, view: [number, number, number], script: RetryEntry[]): Fixture {
  const input = new Input();
  const inside = input as unknown as InputInside;
  const c = new RetryChoice();
  const ci = c as unknown as ChoiceInside;
  const pilotLog: unknown[] = [];
  const fake = {
    tap(_ctx: StoryScene, x: number, y: number): void {
      pilotLog.push([d(x), d(y)]);
      input.pushTap(x, y);
    },
  } as unknown as Autopilot;
  const lay = (w: number, h: number, textH: number): void => c.layout(w, h, bannerRect(w, h, Math.min(232, bannerTextWidth(w)), textH));
  lay(view[0], view[1], view[2]);
  const start = flat(c.view);
  let last = start.map(json);
  const ops: unknown[] = [];
  const out: unknown[] = [];
  for (const entry of script) {
    const op = typeof entry === 'function' ? entry(c) : entry;
    pilotLog.length = 0;
    let result: unknown = null;
    switch (op[0]) {
      case 'layout':
        lay(op[1], op[2], op[3]);
        break;
      case 'update':
        input.update(DT);
        result = c.update(DT, input);
        break;
      case 'tap':
        input.pushTap(op[1], op[2]);
        break;
      case 'press':
        input.pushPress(op[1], op[2]);
        break;
      case 'release':
        input.pushRelease(op[1], op[2]);
        break;
      case 'key':
        input.trigger(op[1] as never);
        break;
      case 'pilot':
        c.pilot(null as unknown as StoryScene, fake, op[1] as 'retry' | 'on');
        break;
    }
    ops.push(op.map((x) => (typeof x === 'number' ? d(x) : x)));
    const cur = ci.picker.cursor as unknown as CursorInside;
    const tree = flat(c.view).map(json);
    const changed = changes(tree, last);
    last = tree;
    out.push([
      result, d(ci.t), c.live, ci.view.visible, ci.armed, ci.tapped, cur.shown, cur.index, ci.picker.cursor.current(2),
      inside.taps.length, inside.presses.length, [...inside.pending.keys()], [...pilotLog], changed,
    ]);
  }
  c.destroy();
  return fixture(AREA, `retry/${name}`, SRC_CHOICE, { view, wait: WAIT, start, ops, out });
}

/** Before every update of the wait (the buttons not shown yet) a confirm, a tap on one button or the other and an arrow: all dropped. */
function waitNoise(): RetryEntry[] {
  const out: RetryEntry[] = [];
  for (let k = 1; k < WAIT; k++) {
    out.push(['key', 'confirm'], tapOn(k % 2), ['key', k % 3 ? 'down' : 'right'], ['update']);
  }
  return out;
}

function retryRuns(): Fixture[] {
  return [
    // Every press dropped through the wait; once the buttons show, nothing left over; then the first confirm lights
    // TRY AGAIN and the second picks it.
    retryRun('wait-then-retry-keys', [216, 400, 8], [
      ...waitNoise(), ['update'], ['update'],
      ['key', 'confirm'], ['update'], ['update'], ['key', 'confirm'], ['update'], ['update'],
    ]),
    // GO ON by the keys: an arrow shows the highlight on TRY AGAIN, the next moves it, up and down toggle, action picks.
    retryRun('on-keys', [216, 400, 18], [
      ['update'], ...ups(WAIT), ['key', 'right'], ['update'], ['key', 'right'], ['update'], ['key', 'up'], ['update'],
      ['key', 'down'], ['update'], ['key', 'left'], ['update'], ['key', 'left'], ['update'], ['key', 'action'], ['update'],
    ]),
    // GO ON and TRY AGAIN by taps (a finger down after they showed): the middle, beside within the margin, past it.
    retryRun('on-tap', [216, 400, 8], [...ups(WAIT), tapOn(1), ['update']]),
    retryRun('retry-tap', [192, 310, 28], [...ups(WAIT), tapOn(0, -56 - INPUT.TAP_MARGIN.X - 1, 0), ['update'], tapOn(0, 0, -8 - INPUT.TAP_MARGIN.Y), ['update']]),
    retryRun('between-taps', [430, 200, 8], [
      ...ups(WAIT), tapOn(0, 0, 8 + INPUT.TAP_MARGIN.Y + 0.5), ['update'], tapOn(0, 56 + 2.9, 0), ['update'],
      tapOn(1, -56 - 3.1, 0), ['update'],
    ]),
    retryRun('between-taps-2', [430, 200, 8], [...ups(WAIT), tapOn(1, -56 - 2.9, 0), ['update']]),
    // The armed rule: a finger down during the wait (dropped), lifted once they show: nothing; lifted again: nothing;
    // down after they showed, lifted steps later: it picks.
    retryRun('armed', [216, 400, 8], [
      ['update'], pressOn(1), ['update'], ...ups(WAIT), releaseOn(1), ['update'], releaseOn(1), ['update'],
      pressOn(1), ['update'], ['update'], releaseOn(1), ['update'],
    ]),
    // A finger down in the very step they show: armed at once.
    retryRun('armed-edge', [216, 400, 8], [...ups(WAIT - 1), pressOn(0), ['update'], releaseOn(0), ['update']]),
    // A release with no press while live and unarmed: dropped; a press elsewhere arms; a release on a button picks.
    retryRun('armed-elsewhere', [430, 200, 18], [
      ...ups(WAIT), releaseOn(0), ['update'], ['press', 5, 5], ['update'], releaseOn(0), ['update'],
    ]),
    // The autopilot: asked every step, it taps its button once, RETRY_READ s after they show; later asks do nothing.
    retryRun('pilot-retry', [216, 400, 8], [
      ...Array.from({ length: WAIT + 40 }, (): RetryEntry[] => [['pilot', 'retry'], ['update']]).flat(),
      ['pilot', 'retry'], ['pilot', 'on'], ['update'],
    ]),
    retryRun('pilot-on', [430, 200, 28], [
      ...Array.from({ length: WAIT + 40 }, (): RetryEntry[] => [['pilot', 'on'], ['update']]).flat(),
    ]),
    retryRun('pilot-unknown', [216, 400, 8], [...ups(WAIT + 40), ['pilot', 'nothing'], ['update'], ['pilot', 'retry'], ['update']]),
    // The screen turned during the wait and after: the buttons laid out again (the highlight kept).
    retryRun('relayout', [216, 400, 8], [
      ...ups(30), ['layout', 430, 200, 8], ...ups(WAIT - 30), ['key', 'down'], ['update'], ['key', 'down'], ['update'],
      ['layout', 216, 400, 18], ['update'], ['layout', 523, 235, 28], ['update'], ['key', 'confirm'], ['update'],
    ]),
  ];
}

/** The double next to `x` (one ulp up or down). */
function nextTo(x: number, dir: 1 | -1): number {
  const f = new Float64Array([x]);
  const i = new BigInt64Array(f.buffer);
  i[0] = i[0]! + BigInt(x >= 0 ? dir : -dir);
  return f[0]!;
}

/**
 * `retry/thresholds`: { live: [[t, live]], pilot: [[t, taps [[x, y]]]] }: `live` with `t` set at RETRY_DELAY - 1e-9 and
 * an ulp either side (and a few others), the autopilot asked once by a fresh choice whose `t` is set at RETRY_DELAY +
 * RETRY_READ and an ulp either side (the steps' sums never land on them exactly).
 */
function retryThresholds(): Fixture {
  const at = STORY.MINI.RETRY_DELAY - 1e-9;
  const live = [nextTo(at, -1), at, nextTo(at, 1), STORY.MINI.RETRY_DELAY, 0, -1, Number.NaN, Infinity].map((t) => {
    const c = new RetryChoice();
    c.t = t;
    const row = [d(t), c.live];
    c.destroy();
    return row;
  });
  const due = STORY.MINI.RETRY_DELAY + STORY.PILOT.RETRY_READ;
  const pilot = [nextTo(due, -1), due, nextTo(due, 1)].map((t) => {
    const c = new RetryChoice();
    c.layout(216, 400, bannerRect(216, 400, Math.min(232, bannerTextWidth(216)), 8));
    c.t = t;
    const taps: unknown[] = [];
    const fake = { tap: (_ctx: StoryScene, x: number, y: number): void => void taps.push([d(x), d(y)]) } as unknown as Autopilot;
    c.pilot(null as unknown as StoryScene, fake, 'on');
    c.destroy();
    return [d(t), taps];
  });
  return fixture(AREA, 'retry/thresholds', SRC_CHOICE, { live, pilot });
}

// --- The action boards' words ------------------------------------------------------------------------------------------------

function hints(): Fixture {
  const info: unknown[] = [];
  const zone: unknown[] = [];
  const climbLength = (touch: boolean): number => (touch ? 'TAP MIDDLE: CLIMB' : 'UP / SPACE: CLIMB').length;
  for (const touch of [true, false]) {
    for (let rungs = 1; rungs <= 99; rungs++) {
      const widest = `${rungs}/${rungs}`.length + 1 + climbLength(touch);
      for (const rung of [0, rungs - 1, rungs, rungs + 1]) {
        for (const maxChars of [widest - 1, widest]) info.push([touch, rung, rungs, maxChars, laddersInfo(touch, rung, rungs, maxChars)]);
        zone.push([touch, rung, rungs, laddersClimbZone(touch, rung, rungs)]);
      }
    }
    // Odd numbers: halves, -0, negative, NaN, the infinities, past 99.
    const odd: [number, number][] = [[2.5, 16], [3, 16.5], [-0, 16], [-1, 16], [Number.NaN, 16], [3, Number.NaN], [Infinity, 16], [3, Infinity], [-Infinity, 16], [100, 100], [150, 120], [7, 0]];
    for (const [rung, rungs] of odd) {
      for (const maxChars of [0, 23, 24, 25, 26, 40, Number.NaN, Infinity]) info.push([touch, d(rung), d(rungs), d(maxChars), laddersInfo(touch, rung, rungs, maxChars)]);
      zone.push([touch, d(rung), d(rungs), laddersClimbZone(touch, rung, rungs)]);
    }
  }
  const boat: unknown[] = [];
  for (const touch of [true, false])
    for (const sideways of [true, false])
      for (const bailing of [true, false])
        for (const progress of [0, 0.5, 0.75, 0.7500000000000001, 0.76, 1, -1, Number.NaN, Infinity])
          boat.push([touch, sideways, bailing, d(progress), boatCaption(touch, sideways, bailing, progress)]);
  return fixture(AREA, 'hints', SRC_HINTS, { info, zone, boat, ladderNames: [...LADDER_ZONE_NAMES], boatNames: [...BOAT_BAR_NAMES] });
}

export function dump(): Fixture[] {
  return [geometry(), ...bannerRuns(), listRun(), retryViews(), cursorRuns(), pickerRuns(), pickerTaps(), ...retryRuns(), retryThresholds(), hints()];
}
