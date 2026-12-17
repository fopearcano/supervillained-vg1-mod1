/**
 * The word games' boards against the TS (godot/src/ui/minigames/words_layout.gd, words_view.gd;
 * godot/tests/unit/test_words_view.gd), computed in the harness's Chromium on the booted game (its pixel font: real
 * PIXI, no mocks). Numbers as `d` writes them (safe integers plain, anything else "d:" bits).
 *
 * - `layout/letter`: [{ w, textH, heights, lead, paper [x, y, w] (the paper's x, y, w: the same at every h), textX,
 *   textY, rows: [[h, paper h, ...each button's y]] }]: letterUpright(w, h, textH, heights, lead) over a sweep of h
 *   (every whole h from 170 to 460, then the edges: negative, zero, halves, NaN, the infinities) for made-up texts and
 *   columns (the real ones: one-line slots of 16 px and a two-line SEND of 26, the answer's two buttons; none, one,
 *   halves, a negative text, NaN) on upright, odd, negative and NaN widths.
 * - `layout/rumour`: [{ w, bodyH, heights, paper [x, y, w, h], bodyX, bodyY, rows: [[h, ...each piece's y]] }]:
 *   rumourUpright(w, h, bodyH, heights) over the same sweep.
 * - `views/<letter|rumour>_<name>`: { board, ops, start, startButtons, startPapers, out }: a LetterView or a RumourView
 *   made (its tree `start`, its buttons and papers as below),
 *   then the ops: ["layout", w, h]; the letter's ["build", rows [[id, label, color]], letter, answer (null while
 *   writing)] and ["paint", cursor, time]; the rumour's ["build", heading, wrongLine, body, pieces [[id, label]]] and
 *   ["paint", cursor, time, wrong (null | an id), done]. `cursor`: -1 (a KeyCursor hidden) or k (a KeyCursor shown on
 *   k: current(n) is min(k, n - 1), -1 with no button). out[k] after ops[k]: [buttons [[id, x, y, w, h]] (null when
 *   the same as after the op before), the papers (the letter's `papers` [[x, y, w, h]]; the rumour's [paper [x, y, w,
 *   h], notesTop]; null when the same as before), tree changes].
 *   A drawing is action_view.dump.ts's tree: the display tree flattened depth first, one record per node: ["c", x, y,
 *   scale x, scale y, rotation, alpha, visible, children count] (a container: the view, its ButtonList), ["g", x, y,
 *   alpha, visible, instructions] (a Graphics: each instruction [action ("fill" | "stroke"), color, alpha, width (a
 *   stroke's) or null, shapes], a shape ["rect", x, y, w, h]; a fill of one rect at alpha 1 written short, [color, x,
 *   y, w, h]), ["t", text, color, scale, maxWidth, lineGap, align, shadow, x, y, pivot x, pivot y, textWidth,
 *   textHeight, alpha, visible] (a PixelText). Tree changes are [the tree's length, [[index, record]]]: the records
 *   that changed since the op before; a record at an index the tree had before is compared with the one there (also
 *   when the length changed: the buttons' labels come and go at the end of the tree), a new index written whole; a
 *   Graphics that was already a Graphics there is written as ["G", x, y, alpha, visible, instruction count, [[i,
 *   instruction]]] with only the instructions that changed.
 *   The runs (the whole script at the views of FULL, a shorter one at the others): the letter at every view of VIEWS
 *   (upright, sideways, odd and negative ones: laid out, each word of each slot, the longest letter, the cursor hidden,
 *   shown, past the end, blinking, the answer, the screen turned with the answer up, written again); built before any
 *   layout (the defaults: 216 x 400, upright); sideways at the heights
 *   where the answer and its buttons end exactly 4 px above the bottom in the column, and a pixel lower (across the
 *   table). The rumour at every view (no piece, the keys' and the touch's lines, the pieces arriving and placed in a
 *   shuffled order, a piece out of turn blinking with and without its button, the whole offer done), and sideways at
 *   the heights where a lone last piece ends exactly 4 px above the bottom in its column, and a pixel lower (across
 *   the width); two pieces that do not fit stay in their columns. (wordsView.ts names 320 x 198 as a screen where the
 *   lone last piece goes across: there it ends exactly 6 px above the bottom and stays in its column, as the fixture
 *   shows; it goes across from 320 x 195 down.)
 *   `letter_rows`: painted before anything, then columns of none, one and two rows (writing and answered) upright,
 *   sideways and on the short screens (a lone row is also the last). `rumour_blink`: painted before anything, then the
 *   slip blinking at the times around its edges (fractions of a sixth past .5, negative times, -0, NaN, Infinity).
 */
import { Container, Graphics } from 'pixi.js';
import { PixelText } from '../../../src/core/render/text/pixelText';
import { LETTER_SLOTS } from '../../../src/story/minigames/words';
import { letterText } from '../../../src/systems/story/letter';
import { C } from '../../../src/ui/widgets/retro';
import { letterUpright, rumourUpright } from '../../../src/ui/minigames/wordsLayout';
import { LetterView, RumourView, type LetterRow } from '../../../src/ui/minigames/wordsView';
import type { Button, ButtonCursor } from '../../../src/ui/minigames/buttonList';
import { d, enc, fixture, type Fixture } from './_lib';

const AREA = 'word_view';
const SRC_LAYOUT = 'src/ui/minigames/wordsLayout.ts';
const SRC_VIEW = 'src/ui/minigames/wordsView.ts';

// --- The layouts ------------------------------------------------------------------------------------------------------

/** Every whole h from 170 to 460, then the edges. */
function sweep(): number[] {
  const out: number[] = [];
  for (let h = 170; h <= 460; h++) out.push(h);
  out.push(-431, -1, 0, 0.5, 299.5, 310.5, 640, 1e6, NaN, Infinity, -Infinity);
  return out;
}

function letterLayouts(): Fixture {
  // [w, textH, heights, lead]
  const combos: [number, number, number[], boolean][] = [
    [200, 58, [16, 16, 16, 26], true],
    [216, 70, [26, 16, 26, 26], true],
    [183, 118, [16, 26], false],
    [217, 34, [16, 16, 16, 26], true],
    [192, 0, [], true],
    [270, 46, [16], true],
    [241, 46, [16, 16], true],
    [-201, 7.5, [16.5, 26, 16.25], false],
    [0, -10, [16, 16, 16, 26], true],
    [192.5, NaN, [16, 16], true],
    [180, 58, [16, NaN, 16], false],
    [NaN, Infinity, [26, 26], true],
    [300, 150, [16, 16, 16, 26], false],
  ];
  const hs = sweep();
  const out = combos.map(([w, textH, heights, lead]) => {
    const first = letterUpright(w, 400, textH, heights, lead);
    const rows = hs.map((h) => {
      const L = letterUpright(w, h, textH, heights, lead);
      for (const [k, v] of [L.paper.x, L.paper.y, L.paper.w, L.textX, L.textY].entries()) {
        const want = [first.paper.x, first.paper.y, first.paper.w, first.textX, first.textY][k]!;
        if (!Object.is(v, want)) throw new Error('word_view dump: the letter paper moved with h');
      }
      return [d(h), d(L.paper.h), ...L.rows.map(d)];
    });
    return { w: d(w), textH: d(textH), heights: heights.map(d), lead, paper: [d(first.paper.x), d(first.paper.y), d(first.paper.w)], textX: d(first.textX), textY: d(first.textY), rows };
  });
  return fixture(AREA, 'layout/letter', SRC_LAYOUT, out);
}

function rumourLayouts(): Fixture {
  // [w, bodyH, heights]
  const combos: [number, number, number[]][] = [
    [216, 8, [16, 16, 26, 16, 16, 26]],
    [192, 18, [26, 26, 26, 26, 26, 26]],
    [183, 118, [16, 26]],
    [200, 0, []],
    [217, 58, [16]],
    [-201, 7.5, [16.5, 26.25]],
    [0, -4, [16, 16]],
    [270, NaN, [16]],
    [NaN, 38, [16, NaN, 26]],
    [241, 98, [26, 26, 26]],
  ];
  const hs = sweep();
  const out = combos.map(([w, bodyH, heights]) => {
    const first = rumourUpright(w, 400, bodyH, heights);
    const rows = hs.map((h) => {
      const L = rumourUpright(w, h, bodyH, heights);
      if (JSON.stringify(enc([L.paper, L.bodyX, L.bodyY])) !== JSON.stringify(enc([first.paper, first.bodyX, first.bodyY]))) {
        throw new Error('word_view dump: the rumour paper moved with h');
      }
      return [d(h), ...L.pieces.map(d)];
    });
    const p = first.paper;
    return { w: d(w), bodyH: d(bodyH), heights: heights.map(d), paper: [d(p.x), d(p.y), d(p.w), d(p.h)], bodyX: d(first.bodyX), bodyY: d(first.bodyY), rows };
  });
  return fixture(AREA, 'layout/rumour', SRC_LAYOUT, out);
}

// --- Records (action_view.dump.ts's) ------------------------------------------------------------------------------------

type Shape = { type: string; x: number; y: number; width: number; height: number; points: number[]; closePath?: boolean };
type Instr = { action: string; data: { style: { color: number; alpha: number; width: number }; path: { shapePath: { shapePrimitives: { shape: Shape }[] } } } };

function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape: s }) => {
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      throw new Error(`word_view dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    const stroke = ins.action === 'stroke';
    const one = shapes[0]!;
    if (!stroke && shapes.length === 1 && ins.data.style.alpha === 1) out.push([d(ins.data.style.color), ...one.slice(1)]);
    else out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), stroke ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

type TextInside = { content: { text: string; color?: string }[] };
const textOf = (t: PixelText): string => (t as unknown as TextInside).content.map((s) => s.text).join('');

function flat(c: Container, out: unknown[] = []): unknown[] {
  if (c instanceof PixelText) {
    const st = c.style;
    out.push(['t', textOf(c), st.color, d(st.scale), d(st.maxWidth), d(st.lineGap), st.align, st.shadow, d(c.x), d(c.y), d(c.pivot.x), d(c.pivot.y), d(c.textWidth), d(c.textHeight), d(c.alpha), c.visible]);
    return out;
  }
  if (c instanceof Graphics) {
    out.push(['g', d(c.x), d(c.y), d(c.alpha), c.visible, gfxOf(c)]);
    return out;
  }
  out.push(['c', d(c.x), d(c.y), d(c.scale.x), d(c.scale.y), d(c.rotation), d(c.alpha), c.visible, c.children.length]);
  for (const k of c.children) flat(k as Container, out);
  return out;
}

/** The tree's changes since `last` (see the header): [length, [[index, record]]]. */
function changes(tree: unknown[][], last: unknown[][]): unknown[] {
  const out: unknown[] = [];
  tree.forEach((rec, k) => {
    if (k >= last.length) {
      out.push([k, rec]);
      return;
    }
    const prev = last[k]!;
    if (JSON.stringify(prev) === JSON.stringify(rec)) return;
    if (rec[0] === 'g' && prev[0] === 'g') {
      const a = (prev[5] as unknown[]).map((x) => JSON.stringify(x));
      const b = rec[5] as unknown[];
      const diff: unknown[] = [];
      b.forEach((ins, i) => {
        if (a[i] !== JSON.stringify(ins)) diff.push([i, ins]);
      });
      out.push([k, ['G', rec[1], rec[2], rec[3], rec[4], b.length, diff]]);
      return;
    }
    out.push([k, rec]);
  });
  return [tree.length, out];
}

/** A KeyCursor shown on k (current(n) = min(k, n - 1)), or hidden (-1). */
function cursorOf(k: number): ButtonCursor {
  return { current: (n: number) => (k >= 0 && n > 0 ? Math.min(k, n - 1) : -1) };
}

const rectOf = (r: { x: number; y: number; w: number; h: number }): unknown[] => [d(r.x), d(r.y), d(r.w), d(r.h)];
const buttonsOf = (bs: readonly Button[]): unknown[] => bs.map((b) => [b.id, d(b.x), d(b.y), d(b.w), d(b.h)]);

type Papers = { papers: { x: number; y: number; w: number; h: number }[] };
const papersIn = (v: LetterView): Papers['papers'] => (v as unknown as Papers).papers;

/** A run: the view made, its tree, the ops applied, after each: its buttons, its papers and its tree's changes. */
function run(name: string, board: 'letter' | 'rumour', ops: unknown[][]): Fixture {
  const view = board === 'letter' ? new LetterView() : new RumourView();
  const papersOf = (): unknown =>
    board === 'letter'
      ? papersIn(view as LetterView).map(rectOf)
      : [rectOf((view as RumourView).paper), d((view as RumourView).notesTop)];
  const start = flat(view) as unknown[][];
  let last = start;
  let lastButtons = JSON.stringify(buttonsOf(view.buttons));
  let lastPapers = JSON.stringify(papersOf());
  const startButtons = JSON.parse(lastButtons) as unknown;
  const startPapers = JSON.parse(lastPapers) as unknown;
  const out: unknown[] = [];
  for (const op of ops) {
    const [kind] = op as [string];
    if (kind === 'layout') view.layout(op[1] as number, op[2] as number);
    else if (board === 'letter' && kind === 'build') {
      const rows: LetterRow[] = (op[1] as string[][]).map(([id, label, color]) => ({ id: id!, label: label!, color: color! }));
      (view as LetterView).build(rows, op[2] as string, op[3] as string | null);
    } else if (board === 'letter') (view as LetterView).draw(cursorOf(op[1] as number), op[2] as number);
    else if (kind === 'build') {
      const pieces = (op[4] as string[][]).map(([id, label]) => ({ id: id!, label: label! }));
      (view as RumourView).build(op[1] as string, op[2] as string, op[3] as string, pieces);
    } else (view as RumourView).draw(cursorOf(op[1] as number), op[2] as number, op[3] as string | null, op[4] as boolean);
    const tree = flat(view) as unknown[][];
    const bs = JSON.stringify(buttonsOf(view.buttons));
    const ps = JSON.stringify(papersOf());
    out.push([bs === lastButtons ? null : JSON.parse(bs), ps === lastPapers ? null : JSON.parse(ps), changes(tree, last)]);
    last = tree;
    lastButtons = bs;
    lastPapers = ps;
  }
  view.destroy({ children: true });
  return fixture(AREA, `views/${board}_${name}`, SRC_VIEW, { board, ops: enc(ops), start, startButtons, startPapers, out });
}

// --- The letter ----------------------------------------------------------------------------------------------------------

/** layout.dump.ts's views (save the repeated one), the TS tests' short upright ones, odd and negative ones. */
const VIEWS: [number, number][] = [
  [200, 430], [216, 400], [192, 420], [270, 480], [430, 200], [470, 212], [523, 235], [341, 211], [320, 198],
  [642, 270], [164, 258], [164, 265], [164, 277],
  [183, 300], [192, 310], [198, 320], [211, 341], [223, 360], [270, 437],
  [217, 401], [431, 201], [-201, -431], [-431, -201],
];

/** The game's rows for the phase (words.ts LetterGame.rebuild). */
function letterRows(picks: number[] | null): string[][] {
  if (picks === null) return [['again', 'WRITE IT AGAIN', C.cyan], ['accept', 'HEAR THE ANSWER OUT', C.green]];
  return [...picks.map((p, k) => [`slot${k}`, `< ${LETTER_SLOTS[k]!.options[p]!} >`, C.cyan]), ['send', 'READ IT ALOUD AND SEND IT', C.yellow]];
}

const answerOf = (sent: number): string =>
  `LETTER ${sent}. THE ENVOYS COME BACK FROM ROME. THE MARSHAL SAYS THE POPE HAS ABSOLVED THE PILGRIMS. THE CAMP SAYS THE LETTERS ABSOLVE EVERYONE, THE VENETIANS TOO. ZAMPANO HEARS BOTH ON THE SAME DAY.`;

const write = (picks: number[]): unknown[] => ['build', letterRows(picks), letterText(LETTER_SLOTS, picks), null];
const answered = (picks: number[], sent: number): unknown[] => ['build', letterRows(null), letterText(LETTER_SLOTS, picks), answerOf(sent)];

/** The views the whole scripts run at (the others run the short ones). */
const FULL = new Set(['216x400', '192x310', '183x300', '430x200', '320x198', '200x430', '-201x-431', '217x401', '341x211', '523x235']);

/**
 * The letter at one view: laid out, every word of every slot, the longest letter, the cursor, the answer, the screen
 * turned, written again (`full`: the cursor shown past the end and blinking, the turn, sent a second time).
 */
function letterScript(w: number, h: number, turn: [number, number], full: boolean): unknown[][] {
  const ops: unknown[][] = [
    ['layout', w, h],
    write([0, 0, 0]),
    ['paint', -1, 0.1],
    write([1, 1, 1]),
    write([2, 2, 2]),
    write([3, 3, 3]),
    // The longest letter.
    write([2, 3, 2]),
    ['paint', 0, 0.3],
  ];
  if (!full) return [...ops, answered([2, 3, 2], 1), ['paint', 1, 0.6], write([3, 0, 1]), ['paint', -1, 0.7]];
  return [
    ...ops,
    ['paint', 3, 0.6],
    write([1, 1, 0]),
    ['paint', 9, 1.1],
    answered([1, 1, 0], 1),
    ['paint', -1, 1.2],
    ['paint', 1, 1.3],
    // The screen turned with the answer up (the game lays out, then builds again).
    ['layout', turn[0], turn[1]],
    answered([1, 1, 0], 1),
    ['paint', 0, 1.4],
    ['layout', w, h],
    answered([1, 1, 0], 1),
    // WRITE IT AGAIN, then sent a second time.
    write([3, 0, 1]),
    ['paint', -1, 1.5],
    answered([3, 0, 1], 2),
    ['paint', 1, -0.3],
  ];
}

/** The last button's foot + 4 (the `by` placeAnswer compares) with the answer in the column, sideways at w; null when it never fits there. */
function answerFoot(w: number): number | null {
  const v = new LetterView();
  v.layout(w, w - 1);
  v.build(letterRows(null).map(([id, label, color]) => ({ id: id!, label: label!, color: color! })), letterText(LETTER_SLOTS, [0, 0, 0]), answerOf(1));
  const papers = papersIn(v).length;
  const last = v.buttons[v.buttons.length - 1]!;
  const foot = last.y + last.h + 4;
  v.destroy({ children: true });
  return papers === 2 ? foot : null;
}

function letters(): Fixture[] {
  const out: Fixture[] = [];
  out.push(
    run(
      'views',
      'letter',
      VIEWS.flatMap(([w, h], k) => {
        const [tw, th] = VIEWS[(k + 4) % VIEWS.length]!;
        return letterScript(w, h, [tw, th], FULL.has(`${w}x${h}`));
      }),
    ),
  );
  // Built before any layout: the defaults (216 x 400, upright, no wrap yet).
  out.push(run('unlaid', 'letter', [write([0, 0, 0]), ['paint', 2, 0.2], answered([0, 0, 0], 1), ['paint', -1, 0.3], ['layout', 430, 200], answered([0, 0, 0], 1), ['paint', 1, 0.4]]));
  // The answer's column edge: ends exactly 4 px above the bottom (in the column), then a pixel lower (across).
  const edge: unknown[][] = [];
  for (const w of [430, 523, 642, 341]) {
    const foot = answerFoot(w);
    if (foot === null) continue;
    for (const h of [foot, foot - 1, foot + 1]) {
      if (!(w > h)) continue;
      edge.push(['layout', w, h], write([2, 3, 2]), ['paint', -1, 0.2], answered([2, 3, 2], 1), ['paint', 1, 0.7]);
    }
  }
  if (edge.length < 30) throw new Error(`word_view dump: only ${edge.length} ops at the answer's edge`);
  out.push(run('edge', 'letter', edge));
  out.push(run('rows', 'letter', rowsScript()));
  return out;
}

/** The last `n` of the game's rows (writing, picks [0, 0, 0]: the slots, then SEND; answered: its two). */
const lastRows = (n: number, picks: number[] | null): string[][] => (n === 0 ? [] : letterRows(picks).slice(-n));

/**
 * Painted once before anything (the defaults), then columns the game never builds (none, one, two rows), writing and
 * answered, upright, sideways and on the short screens: a lone row is also the last (sideways 6 px further down).
 */
function rowsScript(): unknown[][] {
  const ops: unknown[][] = [['paint', 0, 0.1]];
  const text = letterText(LETTER_SLOTS, [0, 0, 0]);
  for (const [w, h] of [[216, 400], [430, 200], [320, 198], [183, 300]]) {
    ops.push(['layout', w, h]);
    for (const n of [0, 1, 2]) ops.push(['build', lastRows(n, [0, 0, 0]), text, null], ['paint', 0, 0.2]);
    for (const n of [0, 1, 2]) ops.push(['build', lastRows(n, null), text, answerOf(1)], ['paint', 1, 0.3]);
  }
  return ops;
}

// --- The rumour ----------------------------------------------------------------------------------------------------------

const RUMOUR = [
  'YOUNG ALEXIOS, SON OF THE DEPOSED EMPEROR ISAAC II',
  '"HELP ME PUT MY FATHER BACK ON HIS THRONE"',
  '"THE GREEK CHURCH WILL OBEY ROME"',
  '"TWO HUNDRED THOUSAND MARKS"',
  '"FOOD FOR THE WHOLE HOST FOR A YEAR"',
  '"TEN THOUSAND MEN FOR EGYPT, FIVE HUNDRED KNIGHTS FOR LIFE"',
];
const GARBLE = ['ALEXIOS... ISAAC... DEPOSED?', '...FATHER... THRONE... HELP?', '...GREEKS... CHURCH... ROME?', '...TWO HUNDRED... THOUSAND?', '...FOOD... A WHOLE YEAR?', '...MEN... EGYPT... KNIGHTS?'];
const HEADING = "ALEXIOS'S PROMISE, AS IT REACHED HIM";
const OUT_OF_TURN = 'GARBLED: THAT CAME LATER';
const TOUCH = 'TAP THE PIECES IN THE ORDER THEY HAPPENED...';
const KEYS = 'ARROWS, SPACE: IN THE ORDER THEY HAPPENED...';

const notes = (placed: number[], touch: boolean): string => (placed.length > 0 ? placed.map((k, n) => `${n + 1}. ${RUMOUR[k]}`).join('\n') : touch ? TOUCH : KEYS);
const rbuild = (placed: number[], waiting: number[], touch = true): unknown[] => ['build', HEADING, OUT_OF_TURN, notes(placed, touch), waiting.map((k) => [String(k), GARBLE[k]!])];

/** The rumour at one view: the pieces arriving in a shuffled order and placed, a slip blinking, the whole offer. */
function rumourScript(w: number, h: number, full: boolean): unknown[][] {
  const ops: unknown[][] = [['layout', w, h], rbuild([], [], false), ['paint', -1, 0.05, null, false], rbuild([], [3])];
  if (!full) {
    return [...ops, rbuild([], [3, 0, 5, 1, 4, 2]), ['paint', 4, 0.4, '5', false], rbuild([0, 1, 2, 3, 4], [5]), ['paint', 0, 0.2, null, false], rbuild([0, 1, 2, 3, 4, 5], []), ['paint', -1, 0.3, null, true]];
  }
  return [
    ...ops,
    ['paint', 0, 0.1, null, false],
    rbuild([], [3, 0]),
    ['paint', 1, 0.15, null, false],
    rbuild([0], [3]),
    rbuild([0], [3, 5]),
    rbuild([0], [3, 5, 1]),
    ['paint', 2, 0.2, null, false],
    rbuild([0, 1], [3, 5]),
    // A slip: piece 5 picked out of turn, blinking (on, off), then one with no button, then done blinking.
    ['paint', -1, 0.34, '5', false],
    ['paint', -1, 0.5, '5', false],
    ['paint', 1, 0.0, '5', false],
    ['paint', -1, 0.6, '9', false],
    ['paint', -1, -0.1, '3', false],
    ['paint', -1, 0.7, null, false],
    rbuild([0, 1], [3, 5, 4]),
    rbuild([0, 1], [3, 5, 4, 2]),
    ['paint', 7, 0.8, null, false],
    rbuild([0, 1, 2], [3, 5, 4]),
    rbuild([0, 1, 2, 3], [5, 4]),
    ['paint', 1, 0.9, '5', false],
    rbuild([0, 1, 2, 3, 4], [5]),
    ['paint', 0, 1.0, null, false],
    rbuild([0, 1, 2, 3, 4, 5], []),
    ['paint', -1, 1.1, null, true],
    ['paint', -1, 1.2, '5', true],
  ];
}

/** The foot + 4 of a lone last piece (five notes on the paper) in its column, sideways at w. */
function pieceFoot(w: number): number {
  const v = new RumourView();
  v.layout(w, w - 1);
  v.build(HEADING, OUT_OF_TURN, notes([0, 1, 2, 3, 4], true), [['5', GARBLE[5]!]].map(([id, label]) => ({ id: id!, label: label! })));
  const b = v.buttons[0]!;
  const foot = b.y + b.h + 4;
  v.destroy({ children: true });
  return foot;
}

function rumours(): Fixture[] {
  const out: Fixture[] = [];
  const full = (w: number, h: number): boolean => FULL.has(`${w}x${h}`) && w !== 183 && w !== 523;
  out.push(run('views', 'rumour', VIEWS.flatMap(([w, h]) => rumourScript(w, h, full(w, h)))));
  // Built before any layout (216 x 400, upright, no wrap yet).
  out.push(run('unlaid', 'rumour', [rbuild([0], [3, 5]), ['paint', 1, 0.2, '5', false], ['layout', 320, 198], rbuild([0], [3, 5]), ['paint', 0, 0.3, null, false]]));
  // A lone last piece: in its column where it ends 4 px above the bottom, across the width a pixel lower; two pieces
  // that do not fit stay in their columns; the first piece alone (no notes) where it would not fit.
  const edge: unknown[][] = [];
  for (const w of [320, 341, 360, 430]) {
    const foot = pieceFoot(w);
    for (const h of [foot, foot - 1, foot + 1]) {
      if (!(w > h)) continue;
      edge.push(['layout', w, h], rbuild([0, 1, 2, 3, 4], [5]), ['paint', 0, 0.1, null, false], rbuild([0, 1, 2, 3], [5, 4]), ['paint', 1, 0.2, '5', false]);
    }
  }
  edge.push(['layout', 320, 60], rbuild([], [3]), ['paint', 0, 0.1, null, false], rbuild([], [3, 0]), ['layout', 320, 198], rbuild([0, 1, 2, 3], [5, 4]), ['paint', 1, 0.3, null, false]);
  if (edge.length < 40) throw new Error(`word_view dump: only ${edge.length} ops at the pieces' edge`);
  out.push(run('edge', 'rumour', edge));
  out.push(run('blink', 'rumour', blinkScript()));
  return out;
}

/**
 * Painted once before anything (the defaults), then the slip blinking at the times around its edges (lit while
 * `Math.floor(time * 6)` is even: 0.1 floors 0.6 to 0, 2.49 floors 14.94 to 14, -0.25 floors -1.5 to -2 (and -2 % 2
 * is -0), -0 too; 1/6 and 0.5 are odd, NaN and Infinity never lit), the other piece out, and done.
 */
function blinkScript(): unknown[][] {
  const ops: unknown[][] = [['paint', 0, 0.1, null, false]];
  const times = [0.1, 0.25, -0.25, 1 / 6, 1 / 3, 0.5, -0, -1 / 6, NaN, Infinity, 2.49];
  for (const [w, h] of [[216, 400], [430, 200]]) {
    ops.push(['layout', w, h], rbuild([0, 1], [3, 5]));
    for (const t of times) ops.push(['paint', -1, t, '5', false]);
    ops.push(['paint', 1, 0.1, '3', false], ['paint', -1, 0.1, '5', true], ['paint', -1, 0.25, null, false]);
  }
  return ops;
}

export function dump(): Fixture[] {
  return [letterLayouts(), rumourLayouts(), ...letters(), ...rumours()];
}
