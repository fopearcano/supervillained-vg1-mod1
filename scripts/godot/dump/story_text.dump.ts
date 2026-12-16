/**
 * The story's text rules over every text of the chapters (godot/src/story/names.gd, godot/src/story/steps/
 * card_timing.gd, godot/src/ui/story/speakers.gd; godot/tests/unit/test_cards.gd), computed in the harness's Chromium
 * with src/story/names.ts, src/story/steps/cardTiming.ts and src/ui/story/speakers.ts. The texts are collected by
 * `storyTexts()` (scripts/godot/dump/_story_texts.ts: every sub-level's script walked, the chapters' own texts).
 * - `texts`: the texts as collected, one row each: [sub, kind, speaker | null, text, small | null, seconds | null,
 *   above | null, saysInstead | null] (small, seconds, above for a card; saysInstead for an option).
 * - `card_timing`: { cards: [[big, small, seconds | null, out.seconds | null, out.showTap]] for every card of the
 *   scripts (each distinct big, small and seconds once), synthetic: the same rows for made-up cards round the rules'
 *   edges (MIN_CHARS, TAP_ABOVE, blank ends JS's trim() takes or keeps: every white space and line terminator of JS,
 *   and characters it keeps; NaN seconds) }.
 * - `names`: one row per distinct text (every say line, prompt, option label and saysInstead, card big, small and
 *   above, the chapters' intros, sub-level cards and the Professor's), then the synthetic ones: [text, ranges, names,
 *   oldWords] where `ranges` is oldWordRanges(text) flat ([a0, b0, a1, b1, ...]), `names` is withNames(text, C.white)
 *   as [length, isName (0 white, 1 yellow), ...] (each span's text is the next `length` characters of the text), and
 *   `oldWords` is [[shown, [length, isWord (0 white, 1 OLD_WORD_COLOR), ...]], ...] for withOldWords(text, shown,
 *   C.white) at shown 0, 1, a third, a half, the length less one, the length, three past it, and one round each
 *   range's ends (the synthetic texts also at -1 and a fraction).
 * - `names_other`: withNames and withOldWords with other colours (one equal to the other, so spans merge):
 *   [[call, text, args, spans as [[text, color], ...]], ...].
 * - `tables`: NAMES (in order), OLD_WORDS, OLD_WORD_COLOR.
 * - `speakers`: { table: [[key, name, color, portrait | null], ...] in SPEAKERS' order, of: the same for speakerOf of
 *   every speaker the texts name and of unknown keys }.
 * Every number is a safe integer but card_timing's seconds ("d:" bits).
 */
import { cardTiming } from '../../../src/story/steps/cardTiming';
import { NAMES, OLD_WORDS, OLD_WORD_COLOR, oldWordRanges, withNames, withOldWords } from '../../../src/story/names';
import { SPEAKERS, speakerOf } from '../../../src/ui/story/speakers';
import { STORY } from '../../../src/config';
import { C } from '../../../src/ui/widgets/retro';
import { d, fixture, type Fixture } from './_lib';
import { storyTexts, type StoryText } from './_story_texts';

const SRC_NAMES = 'src/story/names.ts';

/** Synthetic texts round the names rules' edges. */
const SYNTHETIC_NAMES: string[] = [
  '',
  'a b c',
  'ZAMPANO',
  "ZAMPANO'S BOWL",
  "ZAMPANO'",
  "ZAMPANO''",
  "ZAMPANO'S'",
  "'ZAMPANO'",
  "D'AMIENS AND SAINT-POL",
  'SAINT-POLS',
  'ZAMPANÒ AND ZAMPANO',
  'zampano ZAMPANO zAMPANO',
  'ROBERT DE CLARI, ROBERT OF CLARI.',
  'ALEXIOS ALEX ALEXANDER',
  'PILGRIMS',
  'THE PILGRIMS.',
  "THE PILGRIMS'",
  "'PILGRIMS'",
  'XPILGRIMS PILGRIMSX PILGRIMS2 2PILGRIMS',
  'pilgrims PILGRIMS',
  'OUTREMER OUTREMER, OUTREMER!',
  "IN GOD'S NAME, MESSIRE.",
  'THE HOLY VOYAGE OF THE GENERAL PASSAGE',
  'LI RIKE HOMME AND LI POVRE CHEVALIER',
  'LI RIKE HOMMES',
  'THE YEAR 6711.',
  'THE YEAR 67112',
  'ROMANS-LATINS BARBARIANS',
  'THOSE OF THE WEST ON THE SAINTS',
  'IN THRALL TO THE TURKS, THE LOMBARD, OUR COMPANY, A WEIGHT OF SILVER',
  'CRUCESIGNATI\nPILGRIMS\nMERVEILLE',
  'DROMONS UISSIERS',
  'MERVEILLEMERVEILLE MERVEILLE',
];

function flatSpans(spans: Array<{ text: string; color?: string }>, other: string): number[] {
  const out: number[] = [];
  for (const s of spans) out.push(s.text.length, s.color === other ? 1 : 0);
  return out;
}

function shownValues(text: string, ranges: Array<[number, number]>, extra: boolean): number[] {
  const n = text.length;
  const set = new Set<number>([0, 1, Math.floor(n / 3), Math.floor(n / 2), n - 1, n, n + 3]);
  for (const [a, b] of ranges) for (const v of [a - 1, a, a + 1, b - 1, b, b + 1]) set.add(v);
  if (extra) {
    set.add(-1);
    set.add(n / 2 + 0.5);
  }
  return [...set].filter((v) => v >= -1).sort((a, b) => a - b);
}

function namesRow(text: string, extra: boolean): unknown[] {
  const ranges = oldWordRanges(text);
  const old = shownValues(text, ranges, extra).map((shown) => [d(shown), flatSpans(withOldWords(text, shown, C.white), OLD_WORD_COLOR)]);
  return [text, ranges.flat(), flatSpans(withNames(text, C.white), C.yellow), old];
}

function textsOf(all: StoryText[]): string[] {
  const set = new Set<string>();
  for (const t of all) {
    set.add(t.text);
    if (t.small !== undefined) set.add(t.small);
    if (t.above !== undefined) set.add(t.above);
    if (t.saysInstead !== undefined) set.add(t.saysInstead);
  }
  return [...set];
}

function cardRows(all: StoryText[]): unknown[] {
  const seen = new Set<string>();
  const out: unknown[] = [];
  for (const t of all) {
    if (t.kind !== 'card') continue;
    const key = JSON.stringify([t.text, t.small, t.seconds ?? null]);
    if (seen.has(key)) continue;
    seen.add(key);
    out.push(timingRow(t.text, t.small ?? '', t.seconds));
  }
  return out;
}

function timingRow(big: string, small: string, seconds: number | undefined): unknown[] {
  const r = cardTiming(big, small, seconds);
  return [big, small, seconds === undefined ? null : d(seconds), r.seconds === undefined ? null : d(r.seconds), r.showTap];
}

function syntheticCards(): unknown[] {
  const R = STORY.CARD_READ;
  const out: unknown[] = [];
  const secs: Array<number | undefined> = [undefined, 0, 0.5, 0.9, 1, 1.6, 2, 3.6, 4.39, 5.5, 6, 7.25, 30, NaN, -1];
  for (const n of [0, 1, 5, R.MIN_CHARS - 2, R.MIN_CHARS - 1, R.MIN_CHARS, R.MIN_CHARS + 1, 70, 87, 88, 89, 90, 91, 92, 163, 200]) {
    const small = 'X'.repeat(Math.max(0, n - 'TITLE '.length));
    for (const s of secs) out.push(timingRow('TITLE', small, s));
  }
  // The text trimmed as JS's trim() does: spaces, tabs, line ends, a no-break space, the BOM; a control character kept.
  const pad = 'Y'.repeat(R.MIN_CHARS - 1);
  for (const [big, small] of [
    ['', pad],
    ['  ', pad + '  '],
    ['\t', pad + '\n'],
    [' ', pad + '﻿'],
    [' ', pad + '　'],
    ['\u0001', pad],
    [pad, '\u0001'],
    ['\u0085', pad],
    ['ZAMPANÒ', pad],
  ]) {
    for (const s of [undefined, 1, 2, 5]) out.push(timingRow(big!, small!, s));
  }
  // Each of JS's white space and line terminators at both ends (trimmed: short), and characters trim() keeps (long).
  const blanks = ['\t', '\n', '\v', '\f', '\r', ' ', '\u00a0', '\u1680', '\u2000', '\u2005', '\u200a', '\u2028', '\u2029', '\u202f', '\u205f', '\u3000', '\ufeff'];
  const kept = ['\u001f', '\u007f', '\u0085', '\u180e', '\u200b', '\u2060', '\u00ad', 'Y'];
  for (const c of [...blanks, ...kept]) out.push(timingRow(c, pad + c, 2));
  return out;
}

function namesOther(): unknown[] {
  const out: unknown[] = [];
  const spans = (s: Array<{ text: string; color?: string }>) => s.map((x) => [x.text, x.color ?? null]);
  for (const text of ["ZAMPANO AND BAGNASKIZ'S BALL", 'THE PILGRIMS OF OUTREMER', "D'AMIENS, SAINT-POL", 'A B', '']) {
    for (const [color, other] of [
      [C.white, C.yellow],
      ['#123456', '#123456'],
      [C.yellow, C.white],
    ]) {
      out.push(['withNames', text, [color, other], spans(withNames(text, color!, other!))]);
      for (const shown of [0, 5, 12, text.length, 100]) out.push(['withOldWords', text, [d(shown), color, other], spans(withOldWords(text, shown, color!, other!))]);
    }
  }
  return out;
}

function speakerRow(key: string): unknown[] {
  const s = speakerOf(key);
  return [key, s.name, s.color, s.portrait];
}

export function dump(): Fixture[] {
  const all = storyTexts();
  const texts = all.map((t) => [t.sub, t.kind, t.speaker ?? null, t.text, t.small ?? null, t.seconds === undefined ? null : d(t.seconds), t.above ?? null, t.saysInstead ?? null]);
  const names = [...textsOf(all).map((t) => namesRow(t, false)), ...SYNTHETIC_NAMES.map((t) => namesRow(t, true))];
  const used = [...new Set(all.map((t) => t.speaker).filter((s): s is string => s !== undefined))];
  return [
    fixture('story_text', 'texts', 'scripts/godot/dump/_story_texts.ts', texts),
    fixture('story_text', 'card_timing', 'src/story/steps/cardTiming.ts', { cards: cardRows(all), synthetic: syntheticCards() }),
    fixture('story_text', 'names', SRC_NAMES, names),
    fixture('story_text', 'names_other', SRC_NAMES, namesOther()),
    fixture('story_text', 'tables', SRC_NAMES, { NAMES: [...NAMES], OLD_WORDS: [...OLD_WORDS], OLD_WORD_COLOR }),
    fixture('story_text', 'speakers', 'src/ui/story/speakers.ts', {
      table: Object.keys(SPEAKERS).map(speakerRow),
      of: [...used, 'nobody', 'fooBar', '', 'ZAMPANO', 'zampano2', 'émile'].map(speakerRow),
    }),
  ];
}
