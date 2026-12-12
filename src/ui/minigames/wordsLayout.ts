import type { Rect } from './sideways';

/**
 * The word games upright (a view taller than wide: 216 x 400 and more on most phones, down to
 * about 192 x 310 on a short window, an upright tablet or a desktop browser): pure geometry from
 * the screen's size and the measured heights of the texts and buttons, read by the views in
 * wordsView.ts (tests/minigamesSideways.test.ts). Sideways they are laid out by sideways.ts.
 */

/** Where the paper starts upright: under the story HUD's title and objective. */
export const WORDS_PAPER_TOP = 76;
/** The paper's margin around its text. */
const PAD = 8;
/** Kept free under the last button, at the bottom of the screen. */
const EDGE = 4;
/** The letter's paper, while the screen has room for it: as tall as it always was (its buttons at y 200). */
const LETTER_PAPER_H = 116;

/** The gaps of a column of buttons under a paper: from the paper, between buttons, and before the last. */
interface Gaps {
  below: number;
  between: number;
  lead: number;
}

/** The usual gaps, then the closed ones a short screen gets when the usual ones do not fit. */
const GAPS: readonly Gaps[] = [
  { below: 8, between: 4, lead: 6 },
  { below: 4, between: 2, lead: 0 },
];

/** A column of buttons `heights` tall from `y`, `g` apart: each one's y. */
function stack(heights: readonly number[], y: number, g: Gaps, lead: boolean): number[] {
  return heights.map((bh, k) => {
    if (lead && k === heights.length - 1 && k > 0) y += g.lead;
    const at = y;
    y += bh + g.between;
    return at;
  });
}

/** How tall that column stands. */
function stackHeight(heights: readonly number[], g: Gaps, lead: boolean): number {
  if (heights.length === 0) return 0;
  return heights.reduce((a, b) => a + b, 0) + g.between * (heights.length - 1) + (lead && heights.length > 1 ? g.lead : 0);
}

export interface LetterUpright {
  /** The paper: the letter on it, or the answer from Rome in its place. */
  paper: Rect;
  /** Where its text starts. */
  textX: number;
  textY: number;
  /** Each button's y, top to bottom (x 16, w - 32 wide: ButtonList.addRow). */
  rows: number[];
}

/**
 * The barons' letter upright: the paper across the screen under the HUD, its text `textH` tall
 * (the letter, or the answer from Rome in its place), then the buttons (`heights`, top to bottom)
 * in a column under it; `lead`: the last one (READ IT ALOUD AND SEND IT) a little further down.
 * The paper keeps its 116 px, and the buttons their y of 200, while the screen has room for them;
 * it grows with a longer text (the answer); on a short screen the buttons come up under the text,
 * closer together if they must, the last one ending 4 px above the bottom.
 */
export function letterUpright(w: number, h: number, textH: number, heights: readonly number[], lead: boolean): LetterUpright {
  const top = WORDS_PAPER_TOP;
  const textBottom = top + textH + PAD * 2;
  let rows: number[] = [];
  let paperH = 0;
  for (const g of GAPS) {
    const tall = stackHeight(heights, g, lead);
    const y = Math.max(textBottom + g.below, Math.min(top + LETTER_PAPER_H + g.below, h - EDGE - tall));
    rows = stack(heights, y, g, lead);
    paperH = y - g.below - top;
    if (y + tall <= h - EDGE) break;
  }
  return { paper: { x: 8, y: top, w: w - 16, h: paperH }, textX: 16, textY: top + PAD, rows };
}

export interface RumourUpright {
  /** The paper: as tall as the notes on it. */
  paper: Rect;
  bodyX: number;
  bodyY: number;
  /** The pieces still to place, in a column under the paper: each one's y (x 10, w - 20 wide: RumourView). */
  pieces: number[];
}

/**
 * The rumour upright: the paper across the screen under the HUD, as tall as its notes (`bodyH`),
 * then the pieces still to place (`heights`, in the order they arrived) in a column right under
 * it, 4 px apart, or 2 on a screen too short for that.
 */
export function rumourUpright(w: number, h: number, bodyH: number, heights: readonly number[]): RumourUpright {
  const top = WORDS_PAPER_TOP;
  const paper = { x: 8, y: top, w: w - 16, h: bodyH + PAD * 2 };
  const bottom = top + paper.h;
  let pieces: number[] = [];
  for (const between of [4, 2]) {
    const g = { below: between, between, lead: 0 };
    pieces = stack(heights, bottom + g.below, g, false);
    if (bottom + g.below + stackHeight(heights, g, false) <= h - EDGE) break;
  }
  return { paper, bodyX: 16, bodyY: top + PAD, pieces };
}
