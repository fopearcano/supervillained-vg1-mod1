/**
 * The level end's sideways columns (pure, tested in tests/levelEndSideways.test.ts): the title,
 * LEVEL N COMPLETE and the stars on the left, the walk's figures on the right.
 */

/** The contents keep this far in from the view's edge (px: the panel's inset plus its margin). */
export const LEVEL_END_SIDEWAYS_INSET = 2 + 8;
/** Where even then the columns would meet (a small tablet), the margin gives up to this (px). */
export const LEVEL_END_SIDEWAYS_MIN_INSET = 2 + 4;
/** The room between the left column and the figures (px). */
export const LEVEL_END_COLUMN_GAP = 8;
/** The figures' column: 23 characters of 8 px. */
export const LEVEL_END_FIGURES_W = 23 * 8;
/** The stars' own spacing (px, centre to centre), as upright. */
export const LEVEL_END_STAR_STEP = 26;

export interface LevelEndSideways {
  /** The contents' box (at most 420 x 190, in the middle of the view). */
  left: number;
  top: number;
  bw: number;
  bh: number;
  /** The left column's centre. */
  lx: number;
  /** The figures' left edge. */
  tx: number;
  /** The stars' spacing (closer than LEVEL_END_STAR_STEP where the column is narrow). */
  starStep: number;
  /** LEVEL N COMPLETE on two lines (a narrow left column). */
  splitSubtitle: boolean;
  /** The left column's widest line, as laid out. */
  leftW: number;
  /** The margin the contents keep from the view's edge (LEVEL_END_SIDEWAYS_INSET or _MIN_INSET). */
  inset: number;
}

/**
 * Where the two columns go on a `w` x `h` view held sideways. `subtitleW`: LEVEL N COMPLETE on
 * one line, `subtitleSplitW` on two; `starW`: one star's width. The left column sits in the middle
 * of the room the figures leave; where its widest line would come too near the edge, both columns
 * go against the inset; where even then the two would meet (a small tablet), the margin narrows
 * and so does the left column: the subtitle on two lines, the stars closer.
 */
export function levelEndSideways(w: number, h: number, subtitleW: number, subtitleSplitW: number, starW: number): LevelEndSideways {
  const textW = LEVEL_END_FIGURES_W;
  const gap = LEVEL_END_COLUMN_GAP;
  let inset = LEVEL_END_SIDEWAYS_INSET;
  const bw = Math.min(w - 8, 420);
  const bh = Math.min(h - 8, 190);
  const top = Math.max(4, Math.round(h / 2 - bh / 2));
  const left = Math.round(w / 2 - bw / 2);
  const starsW = (step: number) => 4 * step + starW;
  let starStep = LEVEL_END_STAR_STEP;
  let splitSubtitle = false;
  let leftW = Math.max(subtitleW, starsW(starStep));
  let tx = left + bw - 8 - textW;
  let lx = Math.round(left + (tx - gap - left) / 2);
  if (lx - leftW / 2 < inset) {
    // Too near the edge (a tablet): both columns against the inset.
    tx = Math.max(tx, w - inset - textW);
    const room = tx - gap - inset;
    if (leftW > room) {
      // Still too wide for the room left: a narrower margin, the subtitle on two lines, the
      // stars closer.
      inset = LEVEL_END_SIDEWAYS_MIN_INSET;
      tx = Math.max(tx, w - inset - textW);
      const narrow = tx - gap - inset;
      splitSubtitle = subtitleW > narrow;
      starStep = Math.min(LEVEL_END_STAR_STEP, Math.floor((narrow - starW) / 4));
      leftW = Math.max(splitSubtitle ? subtitleSplitW : subtitleW, starsW(starStep));
      lx = Math.round(inset + narrow / 2);
    } else {
      lx = Math.round(inset + leftW / 2);
    }
  }
  return { left, top, bw, bh, lx, tx, starStep, splitSubtitle, leftW, inset };
}
