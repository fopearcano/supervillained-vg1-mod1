/**
 * The story's cards against the TS (godot/src/core/flow/story_cards.gd, godot/src/ui/screens/story/story_card_layout.gd,
 * story_card_scene.gd; godot/tests/unit/test_story_card_layout.gd), computed in the harness's Chromium with
 * src/core/flow/storyCards.ts, src/ui/screens/story/storyCardLayout.ts and storyCardScene.ts on the booted game (its
 * textures, its pixel font: real PIXI, no mocks). Numbers as `d` writes them (safe integers plain, anything else "d:"
 * bits); every one comes from + - * /, Math.round, Math.floor, Math.ceil, Math.min and Math.max: exact. A plan is
 * [side (0 | 1), tapX, tapY, pages] with a page a list of pieces [block, x, y, width, left (0 | 1), from | null,
 * count | null] (from and count: the lines shown, null for all of it).
 * - `lines`: { font: [advance, cellH, faceH] (the pixel font's and the Professor's picture at 2x), cards: [[name, kind,
 *   args, lines]] }: every card of the campaign: both notices (kind 'notice', args [notice]), each level's card
 *   ('level', [number]) and the Professor's aside ('professor', [number]), each sub-level's card first played and
 *   replayed ('sub', [id, replaying]), and the ending over sample states ('ending', [state]: { oath (null: none), meters
 *   (each set over newCampaign's), values, marvels, drop (meters deleted) }), SYNTHETIC cards ('raw', []: the lines are
 *   the fixture's own) and level 1's Professor with an `after` ('professor-after', [number, after]); a line is the CardLine with its keys as the TS gives them (text: a string or spans [{ text, color? }]).
 * - `measure/<group>` and `plans/<group>` (groups: notices, level1..level8, endings, synthetic; the cards of `lines` in
 *   order):
 *   measure, for the cards measured (the notices, each level's card and the Professor's, some of the scenes and of the
 *   endings: MEASURED_*): per card, per block, upright [gap, heights at WIDTHS (left false), long: [lineH, lineGap,
 *   lines at WIDTHS] | null] and sideways [gap, heights at WIDTHS in the left column, across, long | null, leftWish at
 *   CAPS | null]; plans: per card { full, up: planUprightCard at each upright view, side: planSidewaysCard at each
 *   sideways view (a full card: the views `up` and `side`, a grid and the TS tests' views; else the few `upFew` and
 *   `sideFew`), replan (a full card; else null): for each pair of REPLAN views in turn (each laid out as the scene does:
 *   sideways when wider than tall), per old page k from -1 to the old plan's page count, pageAfterReplan(old, k, new) }.
 *   (Every card is checked over the views of tests/campaign.test.ts by the campaign test's it(); the full views for
 *   every card would take the Godot test about 40 s.)
 * - `pure`: { paginate: [[specs, order, width, avail, pages]] with a page [[[block, y, h, from | null, count | null]],
 *   height]; plans: [[specs, w, h, upright plan, sideways plan]]; wish: [[cap, heading, one, max, groups, result]]
 *   (the TS test's `block`: drawn at 2x where `one` characters fit at 16 px, whole where every group fits at 8 px a
 *   character times the scale); replan: [[old | null, page, plan, result]] }. A block spec is ['short', n, scale, gap,
 *   want | null] (the TS test's `short`, with a leftWish of Math.min(cap, want)), ['greedy', n, scale, gap, want] (the
 *   same with a leftWish of `want` whatever the cap), ['long', n, gap], ['fixed', h, gap], ['lines', n, gap, lineH,
 *   lineGap] (a long text of n lines at any width).
 * - `scene`: { runs: [[card name, bg, ops, states, sounds]], contents: [spans], gfx } where ops are ["resize", w, h] and
 *   ["update", dt, taps, go] (taps: that many taps queued, go: a confirm press, before the update); states[k] after
 *   ops[k]: [light, full | null] with light [tap visible, page, done (onDone calls), sounds played, page texts] and full
 *   (after a resize, a page turned, a call of onDone, or the first update) [bg gfx, items, page children, tap,
 *   sideways, plan | null, time]; a node is ['text', content index, [color, scale, align, maxWidth, lineGap,
 *   justifyLast, outline, shadow, glow, glowAlpha], x, y, pivot x, pivot y, textWidth, textHeight, visible] or
 *   ['sprite', x, y, scale x, scale y, anchor x, anchor y, texture width, height, visible].
 */
import type { Container, Graphics } from 'pixi.js';
import { Sprite } from 'pixi.js';
import type { Game } from '../../../src/core/app/game';
import { textures } from '../../../src/core/assets';
import { spriteName } from '../../../src/core/assets/manifest';
import { Input } from '../../../src/core/input';
import { pixelFont } from '../../../src/core/render/text/pixelFont';
import { PixelText } from '../../../src/core/render/text/pixelText';
import { CHAPTERS } from '../../../src/content/campaign/chapters';
import { KNOWN_MARVELS } from '../../../src/content/campaign/home';
import { endingCard, levelCard, noticeCard, professorCard, subLevelCard } from '../../../src/core/flow/storyCards';
import { newCampaign } from '../../../src/systems/campaign/rules';
import type { StoryNotice } from '../../../src/systems/campaign/model';
import { leftWishOf, pageAfterReplan, paginate, planSidewaysCard, planUprightCard, type CardBlock, type CardPlan } from '../../../src/ui/screens/story/storyCardLayout';
import { sidewaysBlocks, StoryCardScene, uprightBlocks, type CardLine } from '../../../src/ui/screens/story/storyCardScene';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'story_cards';
const SRC_CARDS = 'src/core/flow/storyCards.ts';
const SRC_LAYOUT = 'src/ui/screens/story/storyCardLayout.ts';
const SRC_SCENE = 'src/ui/screens/story/storyCardScene.ts';
const DT = 1 / 60;

// --- The views and widths ----------------------------------------------------------------------------------------------

/** Widths a block is measured at (negative and fractional ones too: a floor shows). */
const WIDTHS = [-9, 0, 1, 7.5, 8, 16, 17, 72, 100, 129, 136, 176, 196, 412];
/** Left columns a short block is asked about. */
const CAPS = [-5, 1, 100, 128.5, 136, 160];

/** Upright views: a grid 192..270 x 310..600, the TS tests' phones (the lock size 200 x 430 among them), odd ones. */
function upViews(): [number, number][] {
  const out: [number, number][] = [];
  for (const w of [192, 231, 270]) for (const h of [310, 455, 600]) out.push([w, h]);
  out.push([211, 341], [216, 384], [200, 430], [216, 432], [216, 456], [192, 457], [270, 436], [201, 431], [193, 311], [215, 383]);
  return out;
}

/** Sideways views: a grid 320..642 x 198..270, the TS tests' views, odd ones. */
function sideViews(): [number, number][] {
  const out: [number, number][] = [];
  for (const w of [320, 481, 642]) for (const h of [198, 270]) out.push([w, h]);
  out.push([430, 200], [457, 206], [480, 216], [523, 235], [341, 211], [431, 201], [341, 199]);
  return out;
}

/** The few views of the cards planned in brief (the scenes of levels 2 to 8 but the longest, most endings). */
const UP_FEW: [number, number][] = [
  [192, 310],
  [216, 384],
  [200, 430],
  [201, 431],
];
const SIDE_FEW: [number, number][] = [
  [320, 198],
  [430, 200],
  [341, 211],
];

/** A card laid out again in turn through these views (a resize, the phone turned). */
const REPLAN: [number, number][] = [
  [216, 384],
  [480, 216],
  [200, 430],
  [320, 198],
  [192, 310],
  [523, 235],
  [341, 211],
  [216, 384],
];

/**
 * The cards measured (the blocks at WIDTHS and CAPS) and planned over every view and replanned (the rest over the few
 * views): the notices, every level's card and the Professor's, level 1's scenes, the longest scenes (7.7, 7.9) and
 * these endings (indices into endingStates()).
 */
const MEASURED_ENDINGS = new Set([0, 1, 2, 9, 25, 26, 27, 28]);
const FULL_ENDINGS = new Set([0, 1, 2, 3, 4, 9, 10, 17, 21, 25, 26, 27, 28, 29]);
const MEASURED_SCENES = new Set(['1.0', '1.0 replayed', '1.1', '1.2', '1.3', '1.4', '1.5', '1.5 replayed', '7.7 replayed', '7.9']);
const FULL_SCENES = new Set(['7.7', '7.7 replayed', '7.9', '7.9 replayed']);

// --- Encoders ------------------------------------------------------------------------------------------------------------

function planOf(p: CardPlan): unknown[] {
  return [
    p.side ? 1 : 0,
    d(p.tapX),
    d(p.tapY),
    p.pages.map((pg) => pg.map((c) => [c.block, d(c.x), d(c.y), d(c.width), c.left ? 1 : 0, c.lines ? d(c.lines.from) : null, c.lines ? d(c.lines.count) : null])),
  ];
}

function lineOf(l: CardLine): unknown {
  const out: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(l)) out[k] = typeof v === 'number' ? d(v) : Array.isArray(v) ? v.map((s: { text: string; color?: string }) => ({ ...s })) : v;
  return out;
}

// --- The cards -------------------------------------------------------------------------------------------------------------

/** `drop`: meters deleted from newCampaign's (a damaged save: the card writes `${undefined}`). */
type StateSpec = { oath: string | null; meters: Record<string, number>; values: string[]; marvels: string[]; drop?: string[] };
type Card = { name: string; group: string; kind: string; args: unknown[]; lines: CardLine[]; measured: boolean; full: boolean };

const VALUES = ['COMRADESHIP', 'PHYSICAL COURAGE', 'KEPT OATHS', 'AN HONEST SHARE', 'RESISTANCE'];

function endingStates(): StateSpec[] {
  const out: StateSpec[] = [];
  // As newCampaign leaves him (no oath: THE WITNESS).
  out.push({ oath: null, meters: {}, values: [], marvels: [] });
  // tests/campaign.test.ts's extremes, and tests/storyCardLayout.test.ts's.
  for (const oath of ['enforced', 'silent'])
    for (const grace of [0, 100])
      for (const standing of [0, 100]) {
        out.push({ oath, meters: { grace, standing, supervillained: 100 }, values: [...VALUES], marvels: [...KNOWN_MARVELS] });
        out.push({ oath, meters: { grace, standing, supervillained: 99 }, values: [], marvels: [] });
      }
  // The Grace tiers' and Standing's edges.
  for (const grace of [39, 40, 69, 70]) out.push({ oath: 'enforced', meters: { grace, standing: 50, supervillained: 95 }, values: VALUES.slice(0, 2), marvels: KNOWN_MARVELS.slice(0, 3) });
  for (const standing of [34, 35, 59, 60]) out.push({ oath: 'silent', meters: { grace: 50, standing, supervillained: 91 }, values: VALUES.slice(0, 4), marvels: KNOWN_MARVELS.slice(0, 1) });
  // Numbers a template writes otherwise: fractions, float noise, exponents, NaN and the infinities; another oath.
  out.push({ oath: 'whatever', meters: { grace: 0.1 + 0.2, standing: 12.5, supervillained: 33.5 }, values: [], marvels: [] });
  out.push({ oath: 'enforced', meters: { grace: 1e21, standing: -5, supervillained: -0.000001 }, values: [], marvels: [] });
  out.push({ oath: 'silent', meters: { grace: NaN, standing: Infinity, supervillained: -Infinity }, values: [], marvels: [] });
  // Many book entries.
  const many = Array.from({ length: 30 }, (_, k) => `VALUE ${k}`);
  out.push({ oath: 'enforced', meters: { grace: 75, standing: 65, supervillained: 99 }, values: many, marvels: [...KNOWN_MARVELS, ...KNOWN_MARVELS] });
  out.push({ oath: 'silent', meters: { grace: 75, standing: 0, supervillained: 90 }, values: Array.from({ length: 100 }, (_, k) => `V${k}`), marvels: [] });
  // A meter the save lacks (only the card reads it): "SUPERVILLAINED undefined".
  out.push({ oath: 'enforced', meters: { grace: 50, standing: 50 }, values: [], marvels: [], drop: ['supervillained'] });
  return out;
}

function stateOf(spec: StateSpec): ReturnType<typeof newCampaign> {
  const s = newCampaign();
  if (spec.oath !== null) s.flags.oath = spec.oath;
  Object.assign(s.meters, spec.meters);
  for (const k of spec.drop ?? []) delete (s.meters as unknown as Record<string, unknown>)[k];
  s.book.values = [...spec.values];
  s.book.marvels = [...spec.marvels];
  return s;
}

function encSpec(spec: StateSpec): unknown {
  const meters: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(spec.meters)) meters[k] = d(v);
  return { oath: spec.oath, meters, values: spec.values, marvels: spec.marvels, drop: spec.drop ?? [] };
}

/** The Professor's aside of a level whose `professor.after` is `after` (no chapter has one today: '' is none). */
const PROFESSOR_AFTER = ['1.5', ''];

function allCards(): Card[] {
  const out: Card[] = [];
  for (const notice of ['dream-rewritten', 'level1-rewritten'] as StoryNotice[])
    out.push({ name: `notice ${notice}`, group: 'notices', kind: 'notice', args: [notice], lines: noticeCard(notice), measured: true, full: true });
  for (const ch of CHAPTERS) {
    const group = `level${ch.number}`;
    out.push({ name: `level ${ch.number}`, group, kind: 'level', args: [ch.number], lines: levelCard(ch), measured: true, full: true });
    for (const sub of ch.subLevels)
      for (const replaying of [false, true]) {
        const name = `${sub.id}${replaying ? ' replayed' : ''}`;
        const measured = MEASURED_SCENES.has(name);
        const full = ch.number === 1 || measured || FULL_SCENES.has(name);
        out.push({ name, group, kind: 'sub', args: [sub.id, replaying], lines: subLevelCard(ch, sub, replaying), measured, full });
      }
    out.push({ name: `professor ${ch.number}`, group, kind: 'professor', args: [ch.number], lines: professorCard(ch), measured: true, full: true });
  }
  endingStates().forEach((spec, k) => {
    out.push({ name: `ending ${k}`, group: 'endings', kind: 'ending', args: [encSpec(spec)], lines: endingCard(stateOf(spec)), measured: MEASURED_ENDINGS.has(k), full: FULL_ENDINGS.has(k) });
  });
  SYNTHETIC.forEach((ls, k) => out.push({ name: `synthetic ${k}`, group: 'synthetic', kind: 'raw', args: [], lines: ls, measured: true, full: true }));
  // Level 1's Professor with an `after` (kind 'professor-after', args [number, after]).
  const ch1 = CHAPTERS[0]!;
  for (const after of PROFESSOR_AFTER)
    out.push({ name: `professor 1 after '${after}'`, group: 'synthetic', kind: 'professor-after', args: [ch1.number, after], lines: professorCard({ ...ch1, professor: { ...ch1.professor, after } }), measured: false, full: false });
  return out;
}

/**
 * Cards no story shows (kind 'raw': the lines are the fixture's own), for the edges of the card's helpers: a text of
 * exactly LONG_TEXT characters (not long) and one more, groups kept apart by two spaces or more, JS's other blanks (a
 * no-break space, a tab), a paragraph break, an empty text, spans with no colour, a long text at 2x cut over pages
 * sideways (drawn at its own scale), the Professor's picture with a text centred.
 */
const SYNTHETIC: CardLine[][] = [
  [
    { text: 'X'.repeat(60), color: '#ff0000' },
    { text: 'ABCDE '.repeat(10), scale: 2 },
    { text: 'Y'.repeat(61) },
    { text: `${'ABC '.repeat(14)}ABCD` },
  ],
  [
    { text: 'LEVEL 7', scale: 3, color: '#ff5ad6', gap: 6 },
    { text: 'SUPERVILLAINED 30  GRACE 75   SENTIMENT 4', color: '#ff4fa8' },
    { text: 'A\u00a0B\tC  D\nE   F', scale: 2 },
    { text: '', gap: 0 },
    { text: '  LEADING  AND TRAILING  ', align: 'left', gap: 3 },
    { text: 'CONSTANTINOPLE BY NIGHT', scale: 2 },
  ],
  [
    { text: 'A HEADING', scale: 2, gap: 10 },
    {
      text: [
        { text: 'ONE TWO THREE FOUR FIVE SIX SEVEN EIGHT NINE TEN\nELEVEN TWELVE ' },
        { text: 'THIRTEEN FOURTEEN', color: '#4dff5a' },
        { text: ' FIFTEEN SIXTEEN SEVENTEEN EIGHTEEN NINETEEN TWENTY.'.repeat(4) },
        { text: '\n\nAND A LAST PARAGRAPH, AFTER AN EMPTY ONE, THAT GOES ON A WHILE TO BE CUT SOMEWHERE.', color: '#ffffff' },
      ],
      scale: 2,
      align: 'justify',
      gap: 12,
    },
    { text: 'A FOOTNOTE  AFTER IT', color: '#9aa4c0' },
  ],
  [
    { text: '', portrait: true, gap: 10 },
    { text: 'WORDS '.repeat(30), align: 'center', gap: 4 },
    { text: 'END', scale: 1, align: 'left' },
  ],
  // One line of one or two characters at 2x and 3x (no orphan: sidewaysScale keeps the scale), JS's other blanks at a
  // group's ends (trim) and inside a word (a no-break space, a zero-width no-break space, a line separator: \s), around
  // a long text, so the short blocks go in the left column before and after it.
  [
    { text: '7', scale: 3, gap: 6 },
    { text: 'OK', scale: 2 },
    { text: 'IN THE LEFT COLUMN WHILE THIS JUSTIFIED TEXT IS ON THE RIGHT. '.repeat(3), align: 'justify', gap: 10 },
    { text: '\u00a0NBSP AT\u00a0  THE\ufeffEDGES\u3000', color: '#9aa4c0' },
    { text: 'CONSTANTINOPLE\u00a0BY\u00a0NIGHT, A\u2028LINE', scale: 2, gap: 10 },
  ],
];

function fontOf(): [number, number, number] {
  const font = pixelFont();
  return [font.advance, font.cellH, textures.get(spriteName('professorFace')).height * 2];
}

function lines(cards: Card[]): Fixture {
  return fixture(AREA, 'lines', SRC_CARDS, { font: fontOf().map(d), cards: cards.map((c) => [c.name, c.kind, c.args, c.lines.map(lineOf)]) });
}

function measureOf(ls: CardLine[]): unknown {
  const [advance, cellH, faceH] = fontOf();
  const up = uprightBlocks(ls, advance, cellH, faceH);
  const side = sidewaysBlocks(ls, advance, cellH, faceH);
  const longOf = (b: CardBlock): unknown => (b.long ? [d(b.long.lineH), d(b.long.lineGap), WIDTHS.map((w) => d(b.long!.lines(w)))] : null);
  return {
    up: up.map((b) => [d(b.gap), WIDTHS.map((w) => d(b.height(w, false))), longOf(b)]),
    side: side.map((b) => [d(b.gap), WIDTHS.map((w) => d(b.height(w, true))), WIDTHS.map((w) => d(b.height(w, false))), longOf(b), b.leftWish ? CAPS.map((c) => d(b.leftWish!(c))) : null]),
  };
}

/** The plan the scene makes in a `w` x `h` view. */
function scenePlan(ls: CardLine[], w: number, h: number): CardPlan {
  const [advance, cellH, faceH] = fontOf();
  return w > h ? planSidewaysCard(sidewaysBlocks(ls, advance, cellH, faceH), w, h) : planUprightCard(uprightBlocks(ls, advance, cellH, faceH), w, h);
}

function plansOf(ls: CardLine[], full: boolean): unknown {
  const [advance, cellH, faceH] = fontOf();
  const up = uprightBlocks(ls, advance, cellH, faceH);
  const side = sidewaysBlocks(ls, advance, cellH, faceH);
  let replan: unknown[] | null = null;
  if (full) {
    const plans = REPLAN.map(([w, h]) => scenePlan(ls, w, h));
    replan = [];
    for (let k = 1; k < plans.length; k++) {
      const old = plans[k - 1]!;
      const pages: number[] = [];
      for (let page = -1; page <= old.pages.length; page++) pages.push(pageAfterReplan(old, page, plans[k]!));
      replan.push(pages);
    }
  }
  return {
    full,
    up: (full ? upViews() : UP_FEW).map(([w, h]) => planOf(planUprightCard(up, w, h))),
    side: (full ? sideViews() : SIDE_FEW).map(([w, h]) => planOf(planSidewaysCard(side, w, h))),
    replan,
  };
}

function groups(cards: Card[]): Fixture[] {
  const names = [...new Set(cards.map((c) => c.group))];
  const out: Fixture[] = [];
  for (const g of names) {
    const inGroup = cards.filter((c) => c.group === g);
    out.push(fixture(AREA, `measure/${g}`, SRC_SCENE, { widths: WIDTHS.map(d), caps: CAPS.map(d), cards: inGroup.filter((c) => c.measured).map((c) => [c.name, measureOf(c.lines)]) }));
    out.push(fixture(AREA, `plans/${g}`, SRC_LAYOUT, { up: upViews(), side: sideViews(), upFew: UP_FEW, sideFew: SIDE_FEW, replan: REPLAN, cards: inGroup.map((c) => [c.name, plansOf(c.lines, c.full)]) }));
  }
  return out;
}

// --- Pure cases --------------------------------------------------------------------------------------------------------------

/** Lines of `n` characters wrapped `width` px wide (tests/storyCardLayout.test.ts's `linesOf`). */
const linesOf = (n: number, width: number, scale = 1): number => Math.max(1, Math.ceil(n / Math.max(1, Math.floor((width / (8 * scale)) * 0.85))));

/** 'greedy': a short block whose leftWish asks for `want` whatever the cap (planSidewaysCard caps the column itself). */
type Spec =
  | ['short', number, number, number, number | null]
  | ['greedy', number, number, number, number]
  | ['long', number, number]
  | ['fixed', number, number]
  | ['lines', number, number, number, number];

function blockOf(s: Spec): CardBlock {
  switch (s[0]) {
    case 'short': {
      const [, n, scale, gap, want] = s;
      const b: CardBlock = {
        gap,
        height: (width, left) => {
          const sc = left ? Math.min(scale, 2) : scale;
          const k = linesOf(n, width, sc);
          return k * 8 * sc + (k - 1) * 4;
        },
      };
      return want === null ? b : { ...b, leftWish: (cap) => Math.min(cap, want) };
    }
    case 'greedy': {
      const [, n, scale, gap, want] = s;
      return { ...blockOf(['short', n, scale, gap, null]), leftWish: () => want };
    }
    case 'long': {
      const [, n, gap] = s;
      return { gap, height: (width) => linesOf(n, width) * 11 - 3, long: { lines: (width) => linesOf(n, width), lineH: 8, lineGap: 3 } };
    }
    case 'fixed':
      return { gap: s[2], height: () => s[1] };
    case 'lines': {
      const [, n, gap, lineH, lineGap] = s;
      return { gap, height: () => n * (lineH + lineGap) - lineGap, long: { lines: () => n, lineH, lineGap } };
    }
  }
}

function pick<T>(r: () => number, list: readonly T[]): T {
  return list[Math.floor(r() * list.length)]!;
}

function randomSpec(r: () => number): Spec {
  const gap = pick(r, [0, 4, 6, 8, 10, 12, 14, 16, 2.5]);
  const t = r();
  if (t < 0.4) return ['short', 1 + Math.floor(r() * 60), 1 + Math.floor(r() * 3), gap, r() < 0.4 ? Math.floor(r() * 220) : null];
  if (t < 0.7) return ['long', 1 + Math.floor(r() * 120), gap];
  if (t < 0.85) return ['fixed', pick(r, [0, 8, 40, 80, 81.5, 120]), gap];
  return ['lines', pick(r, [0, 1, 2, 3, 5, 12, 27, 40, 2.5]), gap, pick(r, [8, 16, 7.5]), pick(r, [3, 4, 0, 2.5])];
}

function encSpecs(specs: Spec[]): unknown {
  return specs.map((s) => s.map((v) => (typeof v === 'number' ? d(v) : v)));
}

const PAGE_CAP = 40;

function paginateCases(): unknown[] {
  const r = inputs(901);
  const out: unknown[] = [];
  // The TS test's: 12 px of room after the first block (one line would fit, two would not).
  const fixed: [Spec[], number[], number, number][] = [
    [[['fixed', 80, 0], ['long', 400, 8]], [0, 1], 160, 96],
    [[['short', 7, 1, 8, null], ['short', 24, 1, 14, null], ['long', 470, 14]], [2], 430 - 20 - 14 - 129, 200 - 8 - 18],
    [[], [], 100, 100],
  ];
  const cases = [...fixed];
  while (cases.length < 260) {
    const n = 1 + Math.floor(r() * 6);
    const specs = Array.from({ length: n }, () => randomSpec(r));
    const order: number[] = [];
    if (r() < 0.6) for (let k = 0; k < n; k++) order.push(k);
    else for (let k = 0, m = 1 + Math.floor(r() * n); k < m; k++) order.push(Math.floor(r() * n));
    const width = pick(r, [-30, 0, 1, 50, 100.5, 136, 180, 196, 250, 400]);
    const avail = pick(r, [-20, 0, 5, 11, 12, 50, 95.5, 96, 150, 174, 190, 300]);
    cases.push([specs, order, width, avail]);
  }
  for (const [specs, order, width, avail] of cases) {
    const pages = paginate(specs.map(blockOf), order, width, avail);
    if (pages.length > PAGE_CAP) continue;
    out.push([encSpecs(specs), order, d(width), d(avail), pages.map((p) => [p.items.map((it) => [it.block, d(it.y), d(it.h), it.lines ? d(it.lines.from) : null, it.lines ? d(it.lines.count) : null]), d(p.height)])]);
  }
  return out;
}

const PLAN_VIEWS: [number, number][] = [
  [-21, 300],
  [-7, 200],
  [21, 300],
  [192, 310],
  [199, 431],
  [200, 430],
  [216, 384],
  [270, 600],
  [99.5, 200.5],
  [0, 0],
  [-1, -1],
  [201, 45],
  [-21, -15],
  [341, 211],
  [431, 201],
  [430, 200],
  [320, 198],
  [642, 270],
  [999, 301],
  [300.5, 199.5],
  [251, 7],
  [-333, 150],
];

function planCases(): unknown[] {
  const r = inputs(902);
  const out: unknown[] = [];
  // The TS test's cards.
  const fixed: Spec[][] = [
    [['short', 7, 1, 8, null], ['short', 28, 1, 14, null], ['long', 340, 14]],
    [['short', 11, 2, 14, null], ['long', 390, 10], ['long', 110, 14], ['short', 25, 1, 8, null], ['short', 30, 1, 16, null], ['short', 7, 2, 8, null]],
    [['short', 7, 1, 8, null], ['short', 24, 1, 14, null], ['long', 706, 14], ['short', 36, 1, 8, null]],
    [['short', 28, 1, 14, null], ['short', 39, 1, 8, null]],
    [['short', 7, 1, 8, 999], ['short', 20, 1, 14, null], ['long', 200, 14]],
    [['short', 7, 3, 6, null], ['short', 14, 2, 16, null], ['long', 300, 8]],
    [['fixed', 40, 27], ['lines', 27, 0, 8, 4]],
    [],
  ];
  for (const specs of fixed) for (const [w, h] of PLAN_VIEWS) out.push(planCase(specs, w, h));
  for (let k = 0; k < 200; k++) {
    const n = 1 + Math.floor(r() * 5);
    const specs = Array.from({ length: n }, () => randomSpec(r));
    const [w, h] = pick(r, PLAN_VIEWS);
    out.push(planCase(specs, w, h));
  }
  // Edges: upright, a card ending exactly at TAP's top while centred lower than TOP (one page, centred: 18, not 16);
  // sideways, a left column exactly the free height (174 at 430 x 200: side by side still), and one a pixel taller;
  // a left wish past the cap (the column stops at the cap).
  const edges: [Spec[], number, number][] = [
    [[['fixed', 54, 0]], 100, 100],
    [[['fixed', 54, 0]], 100, 101],
    [[['fixed', 30, 4], ['fixed', 20, 0]], 120, 99],
    [[['fixed', 80, 14], ['fixed', 80, 0], ['long', 50, 8]], 430, 200],
    [[['fixed', 80, 14], ['fixed', 81, 0], ['long', 50, 8]], 430, 200],
    [[['fixed', 80, 14], ['long', 50, 8], ['fixed', 68, 0]], 430, 200],
  ];
  for (const [w, h] of [[430, 200], [341, 211], [642, 270], [320, 198]] as const)
    edges.push([[['greedy', 7, 1, 8, 999], ['short', 20, 1, 14, null], ['long', 200, 14]], w, h], [[['short', 7, 1, 8, null], ['long', 200, 14], ['greedy', 9, 2, 8, 150]], w, h]);
  for (const [specs, w, h] of edges) out.push(planCase(specs, w, h));
  return out.filter((c) => c !== null);
}

function planCase(specs: Spec[], w: number, h: number): unknown {
  const blocks = specs.map(blockOf);
  const up = planUprightCard(blocks, w, h);
  const side = planSidewaysCard(blocks, w, h);
  if (up.pages.length > PAGE_CAP || side.pages.length > PAGE_CAP) return null;
  return [encSpecs(specs), d(w), d(h), planOf(up), planOf(side)];
}

function wishCases(): unknown[] {
  const out: unknown[] = [];
  /** tests/storyCardLayout.test.ts's `block`. */
  const words: [string[], number, string[] | null][] = [
    [['LEVEL', '1'], 2, null],
    [['The', 'Greenzone'], 2, null],
    [['SUPERVILLAINED', '30', 'GRACE', '75'], 1, ['SUPERVILLAINED 30', 'GRACE 75']],
    [['THE', 'WITNESS'], 2, null],
    [['CONSTANTINOPLE'], 2, null],
    [['A'], 1, null],
    [[''], 2, null],
  ];
  const caps = [-3, 0, 0.5, 1, 1.5, 2, 72, 100, 112, 129.5, 130, 136, 160, 208, 240];
  for (const [ws, max, gs] of words) {
    const one = ws.join(' ').length;
    const groupLens = (gs ?? ws).map((g) => g.length);
    for (const cap of caps)
      for (const heading of [true, false]) {
        const scaleAt = (width: number) => (max >= 2 && one * 16 <= width ? 2 : 1);
        const whole = (width: number, s: number) => groupLens.every((g) => g * 8 * s <= width);
        out.push([d(cap), heading, one, max, groupLens, d(leftWishOf(cap, heading, scaleAt, whole))]);
      }
  }
  return out;
}

function randomPlan(r: () => number): CardPlan {
  const pages = Array.from({ length: Math.floor(r() * 5) }, () =>
    Array.from({ length: Math.floor(r() * 6) }, () => {
      const lines = r() < 0.4 ? { from: Math.floor(r() * 30), count: 1 + Math.floor(r() * 20) } : null;
      return { block: Math.floor(r() * 7), x: pick(r, [10, 124]), y: pick(r, [8, 16, 40.5]), width: pick(r, [180, 196, 200, 99.5]), left: r() < 0.25, ...(lines ? { lines } : {}) };
    }),
  );
  return { side: r() < 0.5, pages, tapX: 100, tapY: 400 };
}

function replanCases(): unknown[] {
  const r = inputs(903);
  const out: unknown[] = [];
  for (let k = 0; k < 300; k++) {
    const old = r() < 0.1 ? null : randomPlan(r);
    // Half the time the same cuts (only x, y or a short block's width changed), else another plan.
    const plan: CardPlan =
      old && r() < 0.5
        ? { ...old, pages: old.pages.map((pg) => pg.map((c) => ({ ...c, x: c.x + 1, y: c.y + 2, ...(c.lines ? {} : { width: c.width + 3 }) }))) }
        : randomPlan(r);
    const page = Math.floor(r() * 7) - 1;
    out.push([old ? planOf(old) : null, page, planOf(plan), pageAfterReplan(old, page, plan)]);
  }
  return out;
}

function pure(): Fixture {
  return fixture(AREA, 'pure', SRC_LAYOUT, { paginate: paginateCases(), plans: planCases(), wish: wishCases(), replan: replanCases() });
}

// --- The scene -------------------------------------------------------------------------------------------------------------

type Instr = {
  action: string;
  data: {
    style: { color: number; alpha: number };
    path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } };
  };
};

/** A Graphics' fills (story_ui.dump.ts's: [action, color, alpha, null, shapes, null]; the card's background is a rect). */
function gfxOf(g: Graphics): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; width: number; height: number };
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      throw new Error(`story_cards dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), null, shapes, null]);
  }
  return out;
}

type Op = ['resize', number, number] | ['update', number, number, boolean];

type SceneParts = {
  bg: Graphics;
  items: { t: PixelText | Sprite; gap: number }[];
  tap: PixelText;
  pageRoot: Container;
  plan: CardPlan | null;
  sideways: boolean;
  page: number;
  time: number;
};

function table(): { list: unknown[]; index: (v: unknown) => number } {
  const keys: string[] = [];
  const list: unknown[] = [];
  return {
    list,
    index(v: unknown): number {
      const key = JSON.stringify(v);
      let k = keys.indexOf(key);
      if (k < 0) {
        k = keys.length;
        keys.push(key);
        list.push(v);
      }
      return k;
    },
  };
}

function runs(): { card: string; bg: number; ops: Op[] }[] {
  const steps = (ops: Op[], n: number, dt = DT): void => {
    for (let k = 0; k < n; k++) ops.push(['update', dt, 0, false]);
  };
  const out: { card: string; bg: number; ops: Op[] }[] = [];
  // A short card: early taps dropped, TAP's blink, turned sideways and back, then done (and again).
  {
    const ops: Op[] = [['resize', 216, 400]];
    steps(ops, 10);
    ops.push(['update', DT, 1, false], ['update', DT, 0, true]);
    steps(ops, 30);
    // Odd widths upright (the 4:3 tablet, 201 x 431): the texts centred on a half pixel, rounded.
    ops.push(['resize', 480, 216], ['resize', 164, 258], ['resize', 211, 341], ['resize', 201, 431], ['resize', 216, 400], ['update', DT, 1, false]);
    steps(ops, 60);
    // A tap and a confirm in one update: the tap closes the card, the confirm waits for the next update.
    ops.push(['update', DT, 0, true], ['resize', 642, 270], ['update', 0.05, 2, true], ['update', DT, 0, false]);
    out.push({ card: 'level 1', bg: 0x140a24, ops });
  }
  // The Professor's aside with his picture: upright, a short phone, sideways (the picture in the left column).
  {
    const ops: Op[] = [['resize', 216, 400]];
    steps(ops, 40);
    ops.push(['resize', 192, 310], ['update', DT, 1, false]);
    steps(ops, 20);
    ops.push(['update', DT, 1, false], ['resize', 430, 200], ['resize', 320, 198], ['resize', 211, 341]);
    steps(ops, 20);
    ops.push(['update', DT, 0, true], ['resize', 642, 270], ['resize', 200, 430]);
    steps(ops, 10, 0.05);
    ops.push(['update', DT, 1, false]);
    out.push({ card: 'professor 1', bg: 0x1a1206, ops });
  }
  // The longest ending over pages: a page turned, the double tap's second tap dropped, turned sideways on page 2,
  // upright again, the last page, done.
  {
    const ops: Op[] = [['resize', 216, 384]];
    steps(ops, 40);
    ops.push(['update', DT, 1, false], ['update', DT, 1, false]);
    steps(ops, 10);
    ops.push(['update', DT, 0, true]);
    steps(ops, 20);
    ops.push(['resize', 480, 216], ['update', DT, 1, false]);
    steps(ops, 20);
    ops.push(['resize', 200, 430], ['resize', 201, 431], ['resize', 192, 310], ['update', DT, 1, false]);
    steps(ops, 16);
    ops.push(['update', DT, 1, false]);
    steps(ops, 16);
    ops.push(['update', DT, 1, false], ['resize', 320, 198], ['update', DT, 0, true]);
    steps(ops, 20);
    ops.push(['update', DT, 0, true], ['update', DT, 0, true]);
    out.push({ card: 'ending 1', bg: 0x000000, ops });
  }
  // A page turned, then the phone turned to a view where the card is on one page, within a double tap's time: the
  // tap that follows is on page 1 of 1, not the second of a double tap on a later page: it closes the card.
  {
    const ops: Op[] = [['resize', 216, 384]];
    steps(ops, 40);
    ops.push(['update', DT, 1, false], ['resize', 480, 216], ['update', DT, 1, false]);
    steps(ops, 5);
    out.push({ card: 'ending 1', bg: 0x000000, ops });
  }
  // The Green Zone walk's card replayed: sideways on a small phone, the tablet, upright small.
  {
    const ops: Op[] = [['resize', 320, 198]];
    steps(ops, 45);
    ops.push(['update', DT, 0, true]);
    steps(ops, 20);
    ops.push(['resize', 341, 211], ['update', DT, 1, false], ['resize', 192, 310]);
    steps(ops, 20);
    ops.push(['update', DT, 1, true]);
    steps(ops, 20);
    ops.push(['update', DT, 1, false], ['resize', 523, 235]);
    out.push({ card: '1.0 replayed', bg: 0x140a24, ops });
  }
  // A scene card replayed that goes on over pages upright (7.7) and the notice.
  {
    const ops: Op[] = [['resize', 200, 430]];
    steps(ops, 40);
    ops.push(['update', DT, 1, false]);
    steps(ops, 20);
    ops.push(['resize', 216, 456], ['update', DT, 1, false], ['resize', 457, 206]);
    out.push({ card: '7.7 replayed', bg: 0x0a0a14, ops });
  }
  {
    const ops: Op[] = [['resize', 192, 310]];
    steps(ops, 40);
    ops.push(['update', DT, 1, false]);
    steps(ops, 20);
    ops.push(['resize', 341, 211], ['update', DT, 1, false], ['update', DT, 1, false]);
    out.push({ card: 'notice dream-rewritten', bg: 0x0a0a14, ops });
  }
  // A long text at 2x with paragraph breaks and spans with no colour, over pages sideways and upright.
  {
    const ops: Op[] = [['resize', 430, 200]];
    steps(ops, 40);
    for (const view of [
      [320, 198],
      [642, 270],
      [192, 310],
      [270, 600],
    ] as const) {
      ops.push(['update', DT, 1, false]);
      steps(ops, 20);
      ops.push(['resize', view[0], view[1]]);
    }
    ops.push(['update', DT, 1, false]);
    steps(ops, 20);
    ops.push(['update', DT, 1, false]);
    out.push({ card: 'synthetic 2', bg: 0x123456, ops });
  }
  // Groups, blanks and an empty text, upright and sideways.
  {
    const ops: Op[] = [['resize', 164, 258], ['resize', 320, 198], ['resize', 642, 270], ['resize', 216, 400]];
    steps(ops, 50);
    ops.push(['update', DT, 1, false], ['resize', 341, 211]);
    out.push({ card: 'synthetic 1', bg: 0x000000, ops });
  }
  return out;
}

function scene(cards: Card[]): Fixture {
  const contents = table();
  const gfx = table();
  const styleOf = (t: PixelText): unknown[] => {
    const st = t.style;
    return [st.color, d(st.scale), st.align, d(st.maxWidth), d(st.lineGap), st.justifyLast, st.outline, st.shadow, st.glow, d(st.glowAlpha)];
  };
  const nodeOf = (n: Container): unknown[] => {
    if (n instanceof PixelText) {
      const spans = (n as unknown as { content: { text: string; color?: string }[] }).content.map((s) => [s.text, s.color ?? null]);
      return ['text', contents.index(spans), styleOf(n), d(n.position.x), d(n.position.y), d(n.pivot.x), d(n.pivot.y), d(n.textWidth), d(n.textHeight), n.visible];
    }
    if (n instanceof Sprite) return ['sprite', d(n.position.x), d(n.position.y), d(n.scale.x), d(n.scale.y), d(n.anchor.x), d(n.anchor.y), d(n.texture.width), d(n.texture.height), n.visible];
    throw new Error('story_cards dump: a child neither text nor sprite');
  };
  const out: unknown[] = [];
  for (const run of runs()) {
    const card = cards.find((c) => c.name === run.card);
    if (!card) throw new Error(`story_cards dump: no card ${run.card}`);
    const input = new Input();
    const sounds: string[] = [];
    const game = { input, audio: { play: (n: string) => void sounds.push(n) } } as unknown as Game;
    let done = 0;
    const s = new StoryCardScene(game, run.bg, card.lines, () => void done++);
    const p = s as unknown as SceneParts;
    const states: unknown[] = [];
    let before = '';
    let first = true;
    for (const op of run.ops) {
      if (op[0] === 'resize') s.resize(op[1], op[2]);
      else {
        for (let k = 0; k < op[2]; k++) input.pushTap(100, 100);
        if (op[3]) input.trigger('confirm');
        s.update(op[1]);
      }
      const light = [p.tap.visible, p.page, done, sounds.length, p.pageRoot.children.length];
      const key = JSON.stringify(light.slice(1, 4));
      const full =
        op[0] === 'resize' || key !== before || (op[0] === 'update' && first)
          ? [gfx.index(gfxOf(p.bg)), p.items.map((it) => [nodeOf(it.t), d(it.gap)]), p.pageRoot.children.map(nodeOf), nodeOf(p.tap), p.sideways, p.plan ? planOf(p.plan) : null, d(p.time)]
          : null;
      if (op[0] === 'update') first = false;
      before = key;
      states.push([light, full]);
    }
    out.push([run.card, run.bg, run.ops.map((o) => o.map((v) => (typeof v === 'number' ? d(v) : v))), states, sounds]);
    s.root.destroy({ children: true });
  }
  return fixture(AREA, 'scene', SRC_SCENE, { runs: out, contents: contents.list, gfx: gfx.list });
}

export function dump(): Fixture[] {
  const cards = allCards();
  return [lines(cards), ...groups(cards), pure(), scene(cards)];
}
