/**
 * The GLOSSARY against the TS (godot/src/ui/screens/glossary_entries.gd and glossary_scene.gd; godot/tests/unit/
 * test_glossary.gd), computed in the harness's Chromium with src/ui/screens/glossaryEntries.ts and glossaryScene.ts (the
 * scene built on the booted game: its pixel font, real PIXI, no mocks). Numbers as `d` writes them (safe integers plain,
 * anything else "d:" bits). What comes from + - * /, Math.round, floor, ceil, min and max is exact; what went through
 * Math.sin, Math.cos or ** (the rings' points, a ring's lowest point) is compared within check_near in Godot, and the
 * whole results made from them (ringBelow, sidewaysRing, ringExponent, the sideways layouts) exactly.
 * A list of lines is one string, the lines joined by "\n" (a line never holds one, and wrapText gives at least one).
 * - `sections`: GLOSSARY_SECTIONS as data: [{ title, source | null, entries: [{ id, head, sub | null, note | null,
 *   senses: [[label, text, ring, faded]] }] }].
 * - `constants`: the module's numbers (GLYPH, LINE_GAP, RING_CLEAR, RING_STROKE, CARD_PAD, COMPACT_PAD, COUNTER_H,
 *   COUNTER_GAP, BUTTON_H, COMPACT_BUTTON_GAP, SIDEWAYS_CARD_WIDTH, SIDEWAYS_GUTTER, SIDEWAYS_HEADING_GAP) and the page
 *   count.
 * - `wrap`: { widths, texts, wrap: [[wrapText(text, width) for each width] for each text], balanced: [the same for
 *   balancedWrap, null where it equals wrapText's] }: every text of the entries (titles, sources, heads, subs, labels,
 *   texts, notes) and a few more, over widths -1 to 60 (every one from 13 to 26: the cards'), fractional ones, NaN and
 *   Infinity.
 * - `section_start`: [page, step, sectionStart(page, step)] for pages -2 to 42 and 1.5, steps -9 to 9 and 0.5.
 * - `cards`: { heights: [[textH, cardHeight(textH, false), cardHeight(textH, true), cardHeightSideways(textH, false),
 *   cardHeightSideways(textH, true)]], columns: [[inner, leftW, rightX, rightW]] }.
 * - `ring_points`: (binary) the layout { rings: [[cx, cy, rx, ry, n]], count }: ringPoints of each ring (the pages'
 *   rings upright and sideways at RING_UPRIGHT and RING_SIDEWAYS, deduplicated, and odd ones), `count` points each, x
 *   then y, in the .bin.
 * - `ring_fns`: { strings, below: [[cx, cy, rx, ry, n, x0, x1, bottom, ringBelow]], sideways: [[lines, x, y, w, h, gap,
 *   maxRight, rx, ry, n, grow]], exponent: [[lines, rx, ry, gap (null: the default), ringExponent]] } (lines an index
 *   into `strings`): the pages' cases (as layoutPageSideways and layoutPage hand them, at RING_SIDEWAYS and
 *   RING_UPRIGHT) and cases around them.
 * - `layout_upright`: { strings, layouts: [{ inner, compact, tallest, pages: [[height, items]] }] } with items ["t",
 *   style, string index, x, y, w, h, gap], ["r", x, y, w], ["g", cx, cy, rx, ry, n]; `layout_sideways` the same for
 *   layoutPageSideways with { inner, compact, heading, tallest, pages: [[height, columnsTop, items]] }.
 * - `fits`: { upright: [{ w, from, to, runs: [[h0, h1, F(h0), F(h1)]] }], sideways: [the same], odd: [[w, h, F, F
 *   sideways]] } with F [compact, cw, pad, inner, textH, clipped, cardH, heading | null]: fitCard (fitCardSideways) over
 *   every whole h from `from` to `to` for each width, in runs where only textH and cardH may change (each run's ends
 *   written; the run is made of whole steps of h).
 * - `scene_frames`, `scene_pages`, `scene_runs`: a GlossaryScene on the page's game with an Input of its own and an audio
 *   writing "sound:<name>" into a log ("close" for its onClose). A frame F is { w, h, sideways, compact, heading, inner,
 *   page, pageTime, time, dim, card, body [x, y], mask [masked, gfx], rects [card, prev, close, next] ([x, y, w, h]
 *   each), buttons [[caption x, caption y, gfx] for <, CLOSE, >], counter [text, x, y, visible, textWidth], items,
 *   ring }, items the page layer's children in order (["p", text, color, scale, maxWidth, align, lineGap, x, y,
 *   textWidth, textHeight] a PixelText, ["b", x, y, P, P] a BoldText with its two PixelTexts, ["g", gfx] a Graphics),
 *   ring [points count, its Graphics' instructions: each [action, color, alpha, width, closed, point count, the points
 *   (all, or only the first and the last: `full` false)]].
 *   `scene_frames`: { frames: [{ op, F }] }: one scene resized through VIEWS; at each view a page is shown fresh and the
 *   scene updated (1/60 s steps, its input idle) a number of times; F after the resize and after the updates.
 *   `scene_pages`: { walks: [{ w, h, pages: [[F after show(k), [pageTime, time, ring] after 60 updates]] }] }: every
 *   page shown in three views (upright, clipped, sideways).
 *   `scene_runs`: [{ name, ops, states }]: ops ["resize", w, h], ["key", action] (input.trigger), ["update"]
 *   (input.update(1/60), then the scene's update(1/60)), ["step", dt] (the same with dt), ["tap", x, y] (input.pushTap;
 *   a button's centre or edge computed when the op comes), ["back"]; states[k] after ops[k]: [calls since the op before, page, pageTime, time, counter text, ring
 *   points drawn (the first stroke's point count, 0 for none), instruction count].
 * - `gfx`: the distinct Graphics contents of the frames' dim, card, mask and buttons.
 */
import type { Container, Graphics } from 'pixi.js';
import { GLOSSARY } from '../../../src/config';
import type { Game } from '../../../src/core/app/game';
import { Input } from '../../../src/core/input';
import { PixelText } from '../../../src/core/render/text/pixelText';
import {
  balancedWrap,
  BUTTON_H,
  CARD_PAD,
  cardHeight,
  cardHeightSideways,
  COMPACT_BUTTON_GAP,
  COMPACT_PAD,
  COUNTER_GAP,
  COUNTER_H,
  fitCard,
  fitCardSideways,
  GLOSSARY_PAGES,
  GLOSSARY_SECTIONS,
  GLYPH,
  layoutPage,
  layoutPageSideways,
  LINE_GAP,
  RING_CLEAR,
  RING_STROKE,
  ringBelow,
  ringExponent,
  ringPoints,
  sectionStart,
  SIDEWAYS_CARD_WIDTH,
  SIDEWAYS_GUTTER,
  SIDEWAYS_HEADING_GAP,
  sidewaysColumns,
  sidewaysRing,
  tallestPage,
  tallestPageSideways,
  wrapText,
  type CardFit,
  type GlossaryItem,
  type GlossaryLayout,
} from '../../../src/ui/screens/glossaryEntries';
import { GlossaryScene } from '../../../src/ui/screens/glossaryScene';
import { SIZES } from './layout.dump';
import { binary, d, fixture, type Fixture } from './_lib';

const AREA = 'glossary';
const SRC = 'src/ui/screens/glossaryEntries.ts';
const SRC_SCENE = 'src/ui/screens/glossaryScene.ts';
const DT = 1 / 60;

type Ring = { cx: number; cy: number; rx: number; ry: number; n: number };

const join = (lines: readonly string[]): string => lines.join('\n');

// --- Data ----------------------------------------------------------------------------------------------------------------

function sections(): unknown[] {
  return GLOSSARY_SECTIONS.map((s) => ({
    title: s.title,
    source: s.source ?? null,
    entries: s.entries.map((e) => ({
      id: e.id,
      head: e.head,
      sub: e.sub ?? null,
      note: e.note ?? null,
      senses: e.senses.map((x) => [x.label, x.text, x.ring ?? false, x.faded ?? false]),
    })),
  }));
}

function constants(): unknown {
  return {
    GLYPH, LINE_GAP, RING_CLEAR, RING_STROKE: d(RING_STROKE), CARD_PAD, COMPACT_PAD, COUNTER_H, COUNTER_GAP, BUTTON_H,
    COMPACT_BUTTON_GAP, SIDEWAYS_CARD_WIDTH, SIDEWAYS_GUTTER, SIDEWAYS_HEADING_GAP, pages: GLOSSARY_PAGES.length,
  };
}

// --- wrapText, balancedWrap, sectionStart, the card's sizes ----------------------------------------------------------------

function allTexts(): string[] {
  const out: string[] = [];
  const add = (t: string | undefined) => {
    if (t !== undefined && !out.includes(t)) out.push(t);
  };
  for (const s of GLOSSARY_SECTIONS) {
    add(s.title);
    add(s.source);
    for (const e of s.entries) {
      add(e.head);
      add(e.sub);
      add(e.note);
      for (const x of e.senses) {
        add(x.label);
        add(x.text);
      }
    }
  }
  // Spaces doubled, leading and trailing, an empty text, an empty paragraph, a word longer than any line; a text that
  // also fits as many lines one character narrower than balancedWrap starts (ceil(length / lines)), in other lines.
  for (const t of ['', ' ', 'A  B', ' LEAD AND TRAIL ', 'ONE\n\nTWO', 'ONE \n TWO', 'SUPERCALIFRAGILISTICEXPIALIDOCIOUS IS LONG', 'GLOSSARY', 'A B C D E F G H', 'AAAA B CCC DDDDD'])
    add(t);
  return out;
}

function wraps(): unknown {
  const widths: number[] = [-1, 0, 0.5, 1, 1.5, 2, 3, 5, 6.5, 7, 8, 9, 12];
  for (let c = 13; c <= 26; c++) widths.push(c);
  widths.push(17.25, 28, 30, 35, 45, 60, NaN, Infinity);
  const texts = allTexts();
  const wrap = texts.map((t) => widths.map((c) => join(wrapText(t, c))));
  const balanced = texts.map((t, i) =>
    widths.map((c, k) => {
      const b = join(balancedWrap(t, c));
      return b === wrap[i]![k] ? null : b;
    }),
  );
  return { widths: widths.map(d), texts, wrap, balanced };
}

function sectionStarts(): unknown[] {
  const out: unknown[] = [];
  const pages: number[] = [];
  for (let p = -2; p <= 42; p++) pages.push(p);
  pages.push(1.5, -0.5);
  const steps: number[] = [];
  for (let s = -9; s <= 9; s++) steps.push(s);
  steps.push(0.5, -1.5);
  for (const p of pages) for (const s of steps) out.push([d(p), d(s), d(sectionStart(p, s))]);
  return out;
}

function cards(): unknown {
  const heights: unknown[] = [];
  for (const t of [-10, 0, 0.5, 40, 99.5, 120, 149, 295, 344, 1000]) {
    heights.push([d(t), d(cardHeight(t, false)), d(cardHeight(t, true)), d(cardHeightSideways(t, false)), d(cardHeightSideways(t, true))]);
  }
  const columns: unknown[] = [];
  for (const inner of [-40, -1, 0, 1, 15, 16, 17, 100, 283, 284, 284.5, 285, 301, 305, 394, 420, 421, 428]) {
    const c = sidewaysColumns(inner);
    columns.push([d(inner), d(c.leftW), d(c.rightX), d(c.rightW)]);
  }
  return { heights, columns };
}

// --- The layouts ---------------------------------------------------------------------------------------------------------

/** The inner widths the upright card uses ([inner, compact]): the TS test's, the views' fits, and compact ones. */
const UPRIGHT_INNERS: [number, boolean][] = [
  [180, false], [166, false], [164, false], [156, false], [128, false], [140, false], [124, false], [234, false],
  [188, true], [180, true], [166, true], [156, true], [144, true], [172, true], [140, true], [174, true],
];
/** The sideways card's ([inner, compact, heading]): normal and compact inners of the views' fits, with and without. */
const SIDEWAYS_INNERS: [number, boolean, boolean][] = [];
for (const inner of [420, 394, 305, 301, 284]) for (const heading of [true, false]) SIDEWAYS_INNERS.push([inner, false, heading]);
for (const inner of [428, 410, 321, 317, 300]) for (const heading of [true, false]) SIDEWAYS_INNERS.push([inner, true, heading]);
// Narrower than the GLOSSARY heading (129 px): centred at (124 - 129) / 2, a negative half Math.round takes up.
SIDEWAYS_INNERS.push([124, false, true]);

function itemsOf(layout: GlossaryLayout, str: (s: string) => number): unknown[] {
  return layout.items.map((i: GlossaryItem) => {
    if (i.kind === 'text') return ['t', i.style, str(join(i.lines)), d(i.x), d(i.y), d(i.w), d(i.h), d(i.gap)];
    if (i.kind === 'rule') return ['r', d(i.x), d(i.y), d(i.w)];
    return ['g', d(i.cx), d(i.cy), d(i.rx), d(i.ry), d(i.n)];
  });
}

function stringTable(): { strings: string[]; str: (s: string) => number } {
  const strings: string[] = [];
  const index = new Map<string, number>();
  return {
    strings,
    str(s: string): number {
      let k = index.get(s);
      if (k === undefined) {
        k = strings.length;
        strings.push(s);
        index.set(s, k);
      }
      return k;
    },
  };
}

function layoutsUpright(): unknown {
  const { strings, str } = stringTable();
  const layouts = UPRIGHT_INNERS.map(([inner, compact]) => ({
    inner,
    compact,
    tallest: d(tallestPage(inner, compact)),
    pages: GLOSSARY_PAGES.map((_, k) => {
      const l = layoutPage(k, inner, compact);
      return [d(l.height), itemsOf(l, str)];
    }),
  }));
  return { strings, layouts };
}

function layoutsSideways(): unknown {
  const { strings, str } = stringTable();
  const layouts = SIDEWAYS_INNERS.map(([inner, compact, heading]) => ({
    inner,
    compact,
    heading,
    tallest: d(tallestPageSideways(inner, compact, heading)),
    pages: GLOSSARY_PAGES.map((_, k) => {
      const l = layoutPageSideways(k, inner, compact, heading);
      return [d(l.height), d(l.columnsTop!), itemsOf(l, str)];
    }),
  }));
  return { strings, layouts };
}

// --- The rings -----------------------------------------------------------------------------------------------------------

/** The layouts whose rings and ring inputs are recorded: upright ([inner, compact]) and sideways ([inner, compact,
 * heading]). */
const RING_UPRIGHT: [number, boolean][] = [[180, false], [166, false], [156, false], [188, true], [144, true]];
const RING_SIDEWAYS: [number, boolean, boolean][] = [[420, false, true], [305, false, true], [428, true, true], [321, true, false]];

/** The rings the pages draw upright (the TS test's three widths, two compact ones) and sideways (four of the views'
 * fits), deduplicated, then odd ones. */
function pageRings(): Ring[] {
  const out: Ring[] = [];
  const seen = new Set<string>();
  const add = (r: Ring) => {
    const key = `${r.cx},${r.cy},${r.rx},${r.ry},${r.n}`;
    if (seen.has(key)) return;
    seen.add(key);
    out.push({ cx: r.cx, cy: r.cy, rx: r.rx, ry: r.ry, n: r.n });
  };
  for (const [inner, compact] of RING_UPRIGHT)
    GLOSSARY_PAGES.forEach((_, k) => {
      for (const i of layoutPage(k, inner, compact).items) if (i.kind === 'ring') add(i);
    });
  for (const [inner, compact, heading] of RING_SIDEWAYS)
    GLOSSARY_PAGES.forEach((_, k) => {
      for (const i of layoutPageSideways(k, inner, compact, heading).items) if (i.kind === 'ring') add(i);
    });
  for (const r of [
    { cx: 100, cy: 50, rx: 60, ry: 20, n: 4 },
    { cx: 0, cy: 0, rx: 0, ry: 0, n: 2 },
    { cx: -10.5, cy: 3.25, rx: 12.5, ry: 7.75, n: 3 },
    { cx: 50, cy: 50, rx: -20, ry: 10, n: 8 },
    { cx: 1e6, cy: -1e6, rx: 1, ry: 1, n: 1 },
    { cx: 90, cy: 40, rx: 30, ry: 15, n: 6 },
  ])
    add(r);
  return out;
}

function ringPointsFixture(): Fixture {
  const rings = pageRings();
  const values: number[] = [];
  let count = 0;
  for (const r of rings) {
    const pts = ringPoints(r);
    count = pts.length;
    for (const [x, y] of pts) values.push(x, y);
  }
  return binary(AREA, 'ring_points', SRC, { rings: rings.map((r) => [d(r.cx), d(r.cy), d(r.rx), d(r.ry), d(r.n)]), count }, values);
}

function ringFns(): unknown {
  const below: unknown[] = [];
  const addBelow = (r: Ring, x0: number, x1: number, bottom: number) =>
    below.push([d(r.cx), d(r.cy), d(r.rx), d(r.ry), d(r.n), d(x0), d(x1), d(bottom), d(ringBelow(r, x0, x1, bottom))]);
  // The TS test's ring, and rings of every exponent, under labels across them and to the side, at bottoms around
  // their top (quarters: never exactly on a whole number the ceiling would round).
  const rings: Ring[] = [
    { cx: 100, cy: 50, rx: 60, ry: 20, n: 4 },
    { cx: 100, cy: 50, rx: 60, ry: 20, n: 2 },
    { cx: 300.5, cy: 61.5, rx: 74.5, ry: 21.5, n: 6 },
    { cx: 320, cy: 70, rx: 54, ry: 26.5, n: 8 },
  ];
  for (const r of rings) {
    const top = Math.min(...ringPoints(r).map(([, y]) => y));
    for (const [x0, x1] of [
      [r.cx - r.rx, r.cx - r.rx + 70],
      [r.cx - 20, r.cx + 20],
      [r.cx + r.rx - 30, r.cx + r.rx + 10],
      [r.cx + 400, r.cx + 450],
      [r.cx - r.rx - 50, r.cx - r.rx - 5],
    ] as const)
      for (let b = -6.25; b <= 6; b += 0.75) addBelow(r, x0, x1, top + b);
  }
  // The TS test's exact cases.
  {
    const r = rings[0]!;
    const top = Math.min(...ringPoints(r).map(([, y]) => y));
    addBelow(r, 40, 100, top);
    addBelow(r, 40, 100, top - 10);
    addBelow(r, 40, 100, top + 3);
    addBelow(r, 400, 450, top + 5);
    const [tx] = ringPoints(r).find(([, y]) => y === top)!;
    addBelow(r, tx - 4, tx + 4, top);
  }
  // sidewaysRing: the pages' circled senses as layoutPageSideways hands them (before the ring's growth), then tighter
  // frames and more lines.
  const { strings, str } = stringTable();
  const sideways: unknown[] = [];
  const addSideways = (lines: string[], x: number, y: number, w: number, h: number, gap: number, maxRight: number) => {
    const r = sidewaysRing(lines, x, y, w, h, gap, maxRight);
    sideways.push([str(join(lines)), d(x), d(y), d(w), d(h), d(gap), d(maxRight), d(r.rx), d(r.ry), d(r.n), d(r.grow)]);
  };
  const seen = new Set<string>();
  for (const [inner, compact, heading] of RING_SIDEWAYS) {
    const S = compact ? { line: 2, labelRing: 8 } : { line: LINE_GAP, labelRing: 10 };
    const pad = compact ? COMPACT_PAD : CARD_PAD;
    const { rightX, rightW } = sidewaysColumns(inner);
    const top = heading ? 16 + SIDEWAYS_HEADING_GAP : 0;
    for (const { entry } of GLOSSARY_PAGES)
      for (const sense of entry.senses) {
        if (!sense.ring) continue;
        const lines = wrapText(sense.text, Math.floor((rightW - GLOSSARY.RING_PAD_X * 2) / GLYPH));
        const tw = Math.max(0, ...lines.map((l) => l.length)) * GLYPH;
        const th = lines.length * GLYPH + Math.max(0, lines.length - 1) * S.line;
        const tx = rightX + Math.round((rightW - tw) / 2);
        const y = top + 8 + S.labelRing;
        const key = `${join(lines)}|${tx}|${y}|${S.line}|${inner + pad - 4}`;
        if (seen.has(key)) continue;
        seen.add(key);
        addSideways(lines, tx, y, tw, th, S.line, inner + pad - 4);
        // A frame closer in (the ring narrows), and a very close one (it cannot: grows instead).
        addSideways(lines, tx, y, tw, th, S.line, tx + tw + 12.5);
        addSideways(lines, tx, y, tw, th, S.line, tx + tw + 3);
      }
  }
  for (const [text, chars] of [
    ['A B C D E F G H I J K L M N O P', 3],
    ['WIDE WORDS ACROSS', 30],
    ['X', 5],
  ] as const) {
    const lines = wrapText(text, chars);
    const tw = Math.max(0, ...lines.map((l) => l.length)) * GLYPH;
    const th = lines.length * GLYPH + Math.max(0, lines.length - 1) * 3;
    addSideways(lines, 200, 30.5, tw, th, 3, 200 + tw + 40);
    addSideways(lines, 200, 30.5, tw, th, 3, 200 + tw);
  }
  // Lines far apart for the block's height (`gap` 40 against `h` of gap 3): no ring clears them, its last resort.
  addSideways(['AB', 'CD', 'EF'], 200, 30.5, 16, 30, 40, 400);
  addSideways(['WIDE WORDS', 'X'], 120, 12, 80, 19, 30, 260);
  // A little closer: it clears them only at its tallest (grow 16), squarer than its last resort (exponents 4 and 6).
  addSideways(['AB', 'CD'], 200, 30.5, 16, 19, 23, 400);
  addSideways(['AB', 'CD'], 200, 30.5, 16, 19, 23.25, 400);
  // ringExponent: the pages' circled senses as layoutPage hands them, the TS test's case, and a grid.
  const exponent: unknown[] = [];
  const addExponent = (lines: string[], rx: number, ry: number, gap: number) =>
    exponent.push([str(join(lines)), d(rx), d(ry), d(gap), d(ringExponent(lines, rx, ry, gap))]);
  const seenExp = new Set<string>();
  for (const [inner, compact] of RING_UPRIGHT) {
    const gap = compact ? 2 : LINE_GAP;
    for (const { entry } of GLOSSARY_PAGES)
      for (const sense of entry.senses) {
        if (!sense.ring) continue;
        const lines = wrapText(sense.text, Math.floor((inner - GLOSSARY.RING_PAD_X * 2) / GLYPH));
        const w = Math.max(0, ...lines.map((l) => l.length)) * GLYPH;
        const h = lines.length * GLYPH + Math.max(0, lines.length - 1) * gap;
        const key = `${join(lines)}|${gap}`;
        if (seenExp.has(key)) continue;
        seenExp.add(key);
        addExponent(lines, w / 2 + GLOSSARY.RING_PAD_X, h / 2 + GLOSSARY.RING_PAD_Y, gap);
        for (const [dx, dy] of [[-6, 0], [-3, -2], [3, 2], [0, -4]]) addExponent(lines, w / 2 + GLOSSARY.RING_PAD_X + dx, h / 2 + GLOSSARY.RING_PAD_Y + dy, gap);
      }
  }
  {
    const lines = wrapText('IT WORKS WHEN MANY SHARE IT: IF THE GROUP STEPS IN, THE BULLY IS LEFT ALONE.', 20);
    const w = Math.max(...lines.map((l) => l.length)) * GLYPH;
    const h = lines.length * GLYPH + (lines.length - 1) * 3;
    exponent.push([str(join(lines)), d(w / 2 + GLOSSARY.RING_PAD_X), d(h / 2 + GLOSSARY.RING_PAD_Y), null, d(ringExponent(lines, w / 2 + GLOSSARY.RING_PAD_X, h / 2 + GLOSSARY.RING_PAD_Y))]);
    addExponent(['A'], 0, 0, 3);
    addExponent(['AB', 'CD'], 5, 5, 3);
    // The default gap (LINE_GAP) where a gap of 2 would give another exponent.
    for (const [lines, ry] of [
      [['AAAAAAAAAA', 'AAAAAAAAAA', 'AAAAAAAAAA'], 15],
      [['AAAAAAAAAA', 'AAAAAAAAAA', 'AAAAAAAAAA'], 19.5],
      [['AAAAAAAAAA', 'AAAAAAAA', 'AAAAAAAAAA', 'AAAA'], 19.5],
      [['AAAAAAAAAA', 'AAAAAAAA', 'AAAAAAAAAA', 'AAAA'], 26],
    ] as const)
      exponent.push([str(join(lines)), d(50), d(ry), null, d(ringExponent([...lines], 50, ry))]);
  }
  return { strings, below, sideways, exponent };
}

// --- fitCard, fitCardSideways --------------------------------------------------------------------------------------------

function fitOf(f: CardFit): unknown[] {
  return [f.compact, d(f.cw), d(f.pad), d(f.inner), d(f.textH), f.clipped, d(f.cardH), f.heading ?? null];
}

/** fit over every whole h from `from` to `to`, in runs where only textH and cardH change: [h0, h1, F(h0), F(h1)]. */
function runsOver(fit: (h: number) => CardFit, from: number, to: number): unknown[] {
  const runs: unknown[] = [];
  let start = from;
  let first = fit(from);
  let last = first;
  let lastH = from;
  const same = (a: CardFit, b: CardFit) =>
    a.compact === b.compact && a.cw === b.cw && a.pad === b.pad && a.inner === b.inner && a.clipped === b.clipped && (a.heading ?? null) === (b.heading ?? null);
  for (let h = from + 1; h <= to; h++) {
    const f = fit(h);
    if (!same(f, first)) {
      runs.push([start, lastH, fitOf(first), fitOf(last)]);
      start = h;
      first = f;
    }
    last = f;
    lastH = h;
  }
  runs.push([start, lastH, fitOf(first), fitOf(last)]);
  return runs;
}

function fits(): unknown {
  const upright: unknown[] = [];
  for (const w of [160, 164, 170, 180, 186, 192, 199, 200, 201, 208, 216, 217, 230, 236, 237, 250, 270, 300]) {
    upright.push({ w, from: 200, to: 700, runs: runsOver((h) => fitCard(w, h), 200, 700) });
  }
  const sideways: unknown[] = [];
  for (const w of [300, 320, 337, 341, 360, 400, 430, 457, 480, 523, 700]) {
    sideways.push({ w, from: 180, to: 300, runs: runsOver((h) => fitCardSideways(w, h), 180, 300) });
  }
  const odd: unknown[] = [];
  for (const [w, h] of [
    [216.5, 470.5], [186, 220], [100.5, 300.25], [-50, -100], [0, 0], [160, 150], [216, 1e6],
    [300.5, 180.25], [457, 206], [341.5, 211.5], [700.25, 300.75], [480, 216], [1000, 400],
  ] as const)
    odd.push([d(w), d(h), fitOf(fitCard(w, h)), w >= 300 ? fitOf(fitCardSideways(w, h)) : null]);
  return { upright, sideways, odd };
}

// --- The scene -----------------------------------------------------------------------------------------------------------

type Instr = {
  action: string;
  data: {
    style: { color: number; alpha: number; width: number };
    path: { shapePath: { shapePrimitives: { shape: Record<string, unknown> }[] } };
  };
};

/** A Graphics' contents: [action, color, alpha, width (strokes) or null, shapes]; a shape ["rect", x, y, w, h] or
 * ["poly", closed, points] (all of them, or [count, first x, first y, last x, last y] when not `full`). */
function gfxOf(g: Graphics, full = true): unknown[] {
  const out: unknown[] = [];
  for (const ins of g.context.instructions as unknown as Instr[]) {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape }) => {
      const s = shape as { type: string; x: number; y: number; width: number; height: number; points: number[]; closePath?: boolean };
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      if (s.type === 'polygon') {
        const p = s.points;
        return ['poly', s.closePath ?? true, full ? p.map(d) : [p.length / 2, d(p[0]!), d(p[1]!), d(p[p.length - 2]!), d(p[p.length - 1]!)]];
      }
      throw new Error(`glossary dump: a ${s.type} shape`);
    });
    if (!shapes.length) continue;
    out.push([ins.action, d(ins.data.style.color), d(ins.data.style.alpha), ins.action === 'stroke' ? d(ins.data.style.width) : null, shapes]);
  }
  return out;
}

const gfxKeys = new Map<string, number>();
const gfx: unknown[] = [];
function gfxIndex(g: Graphics): number {
  const v = gfxOf(g);
  const key = JSON.stringify(v);
  let k = gfxKeys.get(key);
  if (k === undefined) {
    k = gfx.length;
    gfxKeys.set(key, k);
    gfx.push(v);
  }
  return k;
}

type TextInside = { content: { text: string; color?: string }[] };
const textOf = (t: PixelText): string => (t as unknown as TextInside).content.map((s) => s.text).join('');

function pixelText(t: PixelText): unknown[] {
  const st = t.style;
  return ['p', textOf(t), st.color, d(st.scale), d(st.maxWidth), st.align, d(st.lineGap), d(t.x), d(t.y), d(t.textWidth), d(t.textHeight)];
}

function itemOf(o: Container): unknown[] {
  if (o instanceof PixelText) return pixelText(o);
  if (o.children.length === 2 && o.children[0] instanceof PixelText && o.children[1] instanceof PixelText)
    return ['b', d(o.x), d(o.y), pixelText(o.children[0] as PixelText), pixelText(o.children[1] as PixelText)];
  if ((o as Graphics).context) return ['g', gfxOf(o as Graphics)];
  throw new Error('glossary dump: a page piece of no known kind');
}

interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}
interface Inside {
  root: Container;
  dim: Graphics;
  card: Graphics;
  body: Container;
  textArea: Container;
  textMask: Graphics;
  pageLayer: Container;
  ring: Container & { pts: Array<[number, number]> };
  counter: PixelText;
  closeButton: Container;
  prevButton: Container;
  nextButton: Container;
  closeRect: Rect;
  prevRect: Rect;
  nextRect: Rect;
  cardRect: Rect;
  w: number;
  h: number;
  inner: number;
  compact: boolean;
  sideways: boolean;
  heading: boolean;
  time: number;
  pageTime: number;
  page: number;
  show(k: number, fresh?: boolean): void;
  resize(w: number, h: number): void;
  update(dt: number): void;
  back(): void;
}
const inside = (s: GlossaryScene): Inside => s as unknown as Inside;
const rectOf = (r: Rect): unknown[] => [d(r.x), d(r.y), d(r.w), d(r.h)];

function buttonOf(b: Container): unknown[] {
  const box = b.children[0] as Graphics;
  const caption = b.children[1] as PixelText;
  return [d(caption.x), d(caption.y), gfxIndex(box)];
}

function ringOf(s: Inside, full: boolean): unknown[] {
  const line = s.ring.children[0] as Graphics;
  return [s.ring.pts.length, gfxOf(line, full)];
}

function frameOf(scene: GlossaryScene, full: boolean): unknown {
  const s = inside(scene);
  return {
    w: d(s.w),
    h: d(s.h),
    sideways: s.sideways,
    compact: s.compact,
    heading: s.heading,
    inner: d(s.inner),
    page: s.page,
    pageTime: d(s.pageTime),
    time: d(s.time),
    dim: gfxIndex(s.dim),
    card: gfxIndex(s.card),
    body: [d(s.body.x), d(s.body.y)],
    mask: [s.textArea.mask === s.textMask, gfxIndex(s.textMask)],
    rects: [rectOf(s.cardRect), rectOf(s.prevRect), rectOf(s.closeRect), rectOf(s.nextRect)],
    buttons: [buttonOf(s.prevButton), buttonOf(s.closeButton), buttonOf(s.nextButton)],
    counter: [textOf(s.counter), d(s.counter.x), d(s.counter.y), s.counter.visible, d(s.counter.textWidth)],
    items: s.pageLayer.children.map((c) => itemOf(c as Container)),
    ring: ringOf(s, full),
  };
}

/** The page's game with an Input of its own and an audio writing what it plays into `log`. */
function fakeGame(log: string[]): Game {
  const live = (window as unknown as { __sv: { game: Game } }).__sv.game;
  const audio = { play: (name: string) => void log.push(`sound:${name}`) };
  return Object.create(live, { input: { value: new Input() }, audio: { value: audio } }) as Game;
}

/** The scene's views: layout.dump.ts's, then a clipped upright one, compact ones, odd and negative ones, and back. */
const VIEWS: [number, number][] = [
  ...SIZES,
  [186, 220], [216, 300], [190, 330], [216.5, 401], [480, 216], [457, 206], [337, 209], [431, 201], [-120, -60], [-121, -61],
  [216, 400],
];
/** At each view: the page shown fresh and the updates after it. */
const PAGES = [0, 1, 4, 14, 15, 20, 25, 31, 40, 5, 2, 39, 33, 26, 3, 9, 21, 0, 12, 7, 28, 30, 36, 18];
const UPDATES = [0, 21, 22, 23, 30, 40, 54, 55, 56, 80, 12, 33, 26, 45, 60, 21, 50, 70, 1, 2, 35, 44, 58, 90];

function sceneFrames(): unknown {
  const log: string[] = [];
  const game = fakeGame(log);
  const scene = new GlossaryScene(game, () => log.push('close'));
  const s = inside(scene);
  const frames: unknown[] = [];
  VIEWS.forEach(([w, h], i) => {
    scene.resize(w, h);
    frames.push({ op: ['resize', d(w), d(h)], frame: frameOf(scene, true) });
    const page = PAGES[i % PAGES.length]!;
    const updates = UPDATES[i % UPDATES.length]!;
    s.show(page);
    for (let k = 0; k < updates; k++) {
      game.input.update(DT);
      scene.update(DT);
    }
    frames.push({ op: ['show', page, updates], frame: frameOf(scene, true) });
  });
  scene.root.destroy({ children: true });
  return { frames, log: [...log] };
}

function scenePages(): unknown {
  const walks: unknown[] = [];
  for (const [w, h] of [[216, 400], [186, 220], [480, 216]] as const) {
    const log: string[] = [];
    const game = fakeGame(log);
    const scene = new GlossaryScene(game, () => log.push('close'));
    const s = inside(scene);
    scene.resize(w, h);
    const pages: unknown[] = [];
    GLOSSARY_PAGES.forEach((_, k) => {
      s.show(k);
      const shown = frameOf(scene, false);
      for (let n = 0; n < 60; n++) {
        game.input.update(DT);
        scene.update(DT);
      }
      pages.push([shown, [d(s.pageTime), d(s.time), ringOf(s, false)]]);
    });
    walks.push({ w, h, pages });
    scene.root.destroy({ children: true });
  }
  return { walks };
}

type Op = [string, ...(string | number)[]];

function centre(r: Rect): [number, number] {
  return [r.x + r.w / 2, r.y + r.h / 2];
}

function play(name: string, script: (Op | ((s: Inside) => Op))[]): unknown {
  const log: string[] = [];
  const game = fakeGame(log);
  const scene = new GlossaryScene(game, () => log.push('close'));
  const s = inside(scene);
  const ops: unknown[] = [];
  const states: unknown[] = [];
  for (const entry of script) {
    const op = typeof entry === 'function' ? entry(s) : entry;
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
      case 'step':
        game.input.update(op[1] as number);
        scene.update(op[1] as number);
        break;
      case 'tap':
        game.input.pushTap(op[1] as number, op[2] as number);
        break;
      case 'back':
        scene.back();
        break;
      default:
        throw new Error(`glossary dump: op ${op[0]}`);
    }
    ops.push(op.map((x) => (typeof x === 'number' ? d(x) : x)));
    const line = s.ring.children[0] as Graphics;
    const ins = line.context.instructions as unknown as Instr[];
    const first = ins[0]?.data.path.shapePath.shapePrimitives[0]?.shape as { points?: number[] } | undefined;
    states.push([[...log], s.page, d(s.pageTime), d(s.time), textOf(s.counter), first?.points ? first.points.length / 2 : 0, ins.length]);
  }
  scene.root.destroy({ children: true });
  return { name, ops, states };
}

const updates = (n: number): Op[] => Array.from({ length: n }, (): Op => ['update']);
const tapAt = (which: 'prevRect' | 'nextRect' | 'closeRect' | 'cardRect', dx = 0, dy = 0) => (s: Inside): Op => {
  const [x, y] = centre(s[which]);
  return ['tap', x + dx, y + dy];
};
/** A tap at a button's edge pushed out by `dx` (left of it when negative, right of it else) and `dy` (likewise). */
const tapEdge = (which: 'prevRect' | 'nextRect', dx: number, dy: number) => (s: Inside): Op => {
  const r = s[which];
  const x = dx === 0 ? r.x + r.w / 2 : dx < 0 ? r.x + dx : r.x + r.w + dx;
  const y = dy === 0 ? r.y + r.h / 2 : dy < 0 ? r.y + dy : r.y + r.h + dy;
  return ['tap', x, y];
};

/** A tap on the card's `side` edge pushed out by `out` px (0: on the edge itself), at the middle of the other axis. */
const tapCardEdge = (side: 'left' | 'right' | 'top' | 'bottom', out: number) => (s: Inside): Op => {
  const r = s.cardRect;
  const [mx, my] = centre(r);
  if (side === 'left') return ['tap', r.x - out, my];
  if (side === 'right') return ['tap', r.x + r.w + out, my];
  if (side === 'top') return ['tap', mx, r.y - out];
  return ['tap', mx, r.y + r.h + out];
};

function sceneRuns(): unknown[] {
  return [
    // Upright: keys before 0.25 s (only back counts then), the ring drawing itself, the arrows, the sections.
    play('keys', [
      ['resize', 216, 400],
      ['key', 'right'], ['update'],
      ...updates(13),
      ['key', 'right'], ['update'],
      ['update'],
      ['key', 'right'], ['update'],
      ...updates(30),
      ['key', 'right'], ['update'],
      ['key', 'left'], ['update'],
      ['key', 'left'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'down'], ['update'],
      ['key', 'up'], ['update'],
      ['key', 'up'], ['update'],
      ['key', 'up'], ['update'],
      ['key', 'left'], ['key', 'right'], ['update'],
      ['key', 'down'], ['key', 'up'], ['update'],
      ...updates(70),
      ['key', 'confirm'], ['update'],
      ['update'],
      ['key', 'back'], ['update'],
    ]),
    // Back before 0.25 s closes at once.
    play('back-early', [['resize', 216, 400], ['key', 'back'], ['update'], ['update'], ['back']]),
    // Android Back, twice: one click.
    play('back', [['resize', 270, 480], ...updates(3), ['back'], ['back'], ['update']]),
    // Taps: < and > (and their margins), a tap on the card that hits nothing, CLOSE.
    play('taps', [
      ['resize', 216, 400],
      ...updates(16),
      tapAt('nextRect'), ['update'],
      tapAt('nextRect', 6 + 8, 0), ['update'],
      tapAt('prevRect'), ['update'],
      tapAt('prevRect'), ['update'],
      tapAt('nextRect', 0, -7), ['update'],
      tapAt('nextRect', 0, -8), ['update'],
      tapAt('cardRect'), ['update'],
      tapAt('prevRect'), tapAt('nextRect'), ['update'],
      ...updates(40),
      tapAt('closeRect', -20, 0), ['update'],
      tapAt('closeRect'), ['update'],
      ['update'],
    ]),
    // A tap outside the card closes it; held sideways, a resize during the ring keeps its time.
    play('sideways', [
      ['resize', 480, 216],
      ...updates(20),
      tapAt('nextRect'), ['update'],
      ...updates(25),
      ['resize', 341, 211],
      ...updates(10),
      ['resize', 216, 400],
      ['update'],
      ['resize', 523, 235],
      tapAt('prevRect'), ['update'],
      tapAt('prevRect'), ['update'],
      ...updates(5),
      ['tap', 2, 2], ['update'],
      ['update'],
    ]),
    // The buttons' margins (6 px across, 5 down), just in and just out; after steps of 0.125 s, 0.25 s exactly lets
    // the keys through.
    play('margins', [
      ['resize', 216, 400],
      ['step', 0.125], ['key', 'right'], ['step', 0.125],
      ['step', 0.125],
      tapEdge('prevRect', -6, 0), ['update'],
      tapEdge('prevRect', -6.5, 0), ['update'],
      tapEdge('nextRect', 6, 0), ['update'],
      tapEdge('nextRect', 6.5, 0), ['update'],
      tapEdge('nextRect', 0, -5), ['update'],
      tapEdge('nextRect', 0, -5.5), ['update'],
      tapEdge('prevRect', 0, 5), ['update'],
      tapEdge('prevRect', 0, 5.5), ['update'],
      tapEdge('prevRect', -6, -5), ['update'],
      tapEdge('nextRect', 6, 5), ['update'],
      tapEdge('nextRect', 6.5, 5.5), ['update'],
    ]),
    // The card's edges: a tap on an edge is on the card (nothing happens), half a pixel out closes it (a run a side).
    play('edges', [
      ['resize', 216, 400],
      ...updates(16),
      tapCardEdge('left', 0), tapCardEdge('right', 0), tapCardEdge('top', 0), tapCardEdge('bottom', 0), ['update'],
      tapCardEdge('right', 0.5), ['update'],
    ]),
    play('edge-left', [['resize', 216, 400], ...updates(16), tapCardEdge('left', 0.5), ['update']]),
    play('edge-top', [['resize', 216, 400], ...updates(16), tapCardEdge('top', 0.5), ['update']]),
    play('edge-bottom', [['resize', 216, 400], ...updates(16), tapCardEdge('bottom', 0.5), ['update']]),
    // The ring's first stretch: 0.36 s after the page opened it has reached its second point (a stroke of two points
    // and its shadow), which steps of 1/60 s go past.
    play('ring-start', [['resize', 216, 400], ['step', 0.36], ['step', 0.005], ['update']]),
    // A clipped view: its buttons work; Space closes.
    play('clipped', [
      ['resize', 186, 220],
      ...updates(15),
      tapAt('nextRect'), ['update'],
      ['key', 'down'], ['update'],
      ['key', 'action'], ['update'],
    ]),
  ];
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'sections', SRC, sections()),
    fixture(AREA, 'constants', SRC, constants()),
    fixture(AREA, 'wrap', SRC, wraps()),
    fixture(AREA, 'section_start', SRC, sectionStarts()),
    fixture(AREA, 'cards', SRC, cards()),
    ringPointsFixture(),
    fixture(AREA, 'ring_fns', SRC, ringFns()),
    fixture(AREA, 'layout_upright', SRC, layoutsUpright()),
    fixture(AREA, 'layout_sideways', SRC, layoutsSideways()),
    fixture(AREA, 'fits', SRC, fits()),
    fixture(AREA, 'scene_frames', SRC_SCENE, sceneFrames()),
    fixture(AREA, 'scene_pages', SRC_SCENE, scenePages()),
    fixture(AREA, 'scene_runs', SRC_SCENE, sceneRuns()),
    fixture(AREA, 'gfx', SRC_SCENE, gfx),
  ];
}
