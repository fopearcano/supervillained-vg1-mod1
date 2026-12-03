/**
 * Where the story's in-scene UI goes on a view held sideways (wider than tall: a phone turned
 * with OPTIONS > LANDSCAPE on). Pure rules, tested in tests/storyLandscape.test.ts. Upright, the
 * dialogue box, its choices and the cards keep the layout they always had (dialogueBox.ts,
 * cardLayer.ts): these rules apply only when `isLandscape(w, h)`.
 *
 * Sideways the view is about 200 px high: the dialogue box keeps to the bottom quarter (narrower
 * than the view, centred, a smaller least height), its choices go two by two above it instead of
 * one under the other, and the cards sit in the middle of the view, under the HUD.
 */

import { isLandscape } from '../../core/app/display';

/** The dialogue box sideways (px). */
export const SIDEWAYS_DIALOGUE = {
  /** Widest box: centred on a wider view (about 42 letters a line beside the portrait). */
  MAX_W: 400,
  /** Off the bottom edge (upright: STORY.DIALOGUE_BOX.BOTTOM). */
  BOTTOM: 4,
  /** Least height: the 40-px portrait and a margin (upright: STORY.DIALOGUE_BOX.MIN_H). */
  MIN_H: 48,
  /** The speaker's name and the portrait below the box's top edge, then the line. */
  NAME_TOP: 5,
  PORTRAIT_TOP: 4,
  TEXT_TOP: 16,
  /** Box height over the line's: the name above it, room for the '>' below it. */
  PAD: 28,
  /** Gap between the choices and the box, and between two choices. */
  CHOICE_GAP: 4,
  /** Choices side by side (an odd last one spans the row). */
  CHOICE_COLUMNS: 2,
} as const;

/** The box's left edge and width, centred on a view `w` px wide: at most MAX_W, 3 px off each side. */
export function sidewaysBox(w: number): { x: number; w: number } {
  const bw = Math.max(0, Math.min(w - 6, SIDEWAYS_DIALOGUE.MAX_W));
  return { x: Math.round((w - bw) / 2), w: bw };
}

/** The box's height for a line `textHeight` px high. */
export function sidewaysBoxHeight(textHeight: number): number {
  return Math.max(SIDEWAYS_DIALOGUE.MIN_H, textHeight + SIDEWAYS_DIALOGUE.PAD);
}

/** One choice's cell: its column's left edge and width, and its row. */
export interface ChoiceCell {
  x: number;
  w: number;
  row: number;
}

/**
 * `n` choices in `cols` columns across `w` px from `x`, `gap` px apart, filled row by row (reading
 * order); a last choice alone in its row spans the whole row.
 */
export function choiceCells(n: number, cols: number, x: number, w: number, gap: number): ChoiceCell[] {
  const c = Math.max(1, Math.min(cols, n));
  const colW = Math.floor((w - (c - 1) * gap) / c);
  const cells: ChoiceCell[] = [];
  for (let k = 0; k < n; k++) {
    const row = Math.floor(k / c);
    const col = k % c;
    const alone = col === 0 && k === n - 1;
    cells.push(alone ? { x, w, row } : { x: x + col * (colW + gap), w: col === c - 1 ? w - col * (colW + gap) : colW, row });
  }
  return cells;
}

/**
 * The keyboard's next choice in a grid of `n` choices in `cols` columns (choiceCells): left / right
 * step through them in reading order, up / down move a row in the same column, both wrapping
 * round. A last choice alone in its row counts as its first column.
 */
export function gridStep(k: number, n: number, cols: number, dir: 'up' | 'down' | 'left' | 'right'): number {
  if (n <= 0) return 0;
  if (dir === 'left') return (k + n - 1) % n;
  if (dir === 'right') return (k + 1) % n;
  const c = Math.max(1, Math.min(cols, n));
  const col = k % c;
  const lastRow = Math.floor((n - 1) / c);
  const row = Math.floor(k / c);
  if (dir === 'down') {
    if (row === lastRow) return col;
    return Math.min(n - 1, k + c);
  }
  if (row === 0) return Math.min(n - 1, lastRow * c + col);
  return k - c;
}

/**
 * The card's big text at double size: upright only when every line has 12 glyphs or fewer (the
 * classic rule for a 216-px screen); sideways when every line fits the view's width (less 12 px)
 * at 16 px a glyph.
 */
export function cardBigScale(longest: number, w: number, h: number): 1 | 2 {
  if (isLandscape(w, h)) return longest * 16 <= w - 12 ? 2 : 1;
  return longest <= 12 ? 2 : 1;
}

/**
 * The cards sideways: the small text's widest line (px, about 42 letters), the block's centre and
 * TAP's place (shares of the view's height). The centre is below the middle: the story HUD, and
 * the notices under it, keep the top quarter (upright the centre is 0.42, TAP 0.82).
 */
export const SIDEWAYS_CARD = { SMALL_MAX_W: 340, CENTRE: 0.55, TAP: 0.86 } as const;
