import { describe, expect, it } from 'vitest';
import { LEVEL_END_COLUMN_GAP, LEVEL_END_FIGURES_W, LEVEL_END_SIDEWAYS_INSET, LEVEL_END_SIDEWAYS_MIN_INSET, LEVEL_END_STAR_STEP, levelEndSideways } from '../src/ui/screens/levelEndLayout';

/** Phones and tablets held sideways (logical px, computeViewport with LANDSCAPE). */
const SIDEWAYS_VIEWS = [
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
  [337, 209],
  [320, 198],
] as const;

/** LEVEL 1 COMPLETE (16 characters of 8 px), on two lines COMPLETE (8); a star at scale 2. */
const SUB_W = 16 * 8;
const SUB_SPLIT_W = 8 * 8;
const STAR_W = 22;

describe('level end held sideways', () => {
  it('the left column and the figures never meet, and both keep in from the edge', () => {
    for (const [w, h] of SIDEWAYS_VIEWS) {
      const L = levelEndSideways(w, h, SUB_W, SUB_SPLIT_W, STAR_W);
      const at = `${w}x${h}`;
      // The left column's widest line: the subtitle as laid out, or the row of stars.
      const subW = L.splitSubtitle ? SUB_SPLIT_W : SUB_W;
      const leftW = Math.max(subW, 4 * L.starStep + STAR_W);
      expect(L.leftW, at).toBe(leftW);
      // The full margin where the columns fit in it; a narrower one on a small tablet.
      const inset = L.inset;
      expect([LEVEL_END_SIDEWAYS_INSET, LEVEL_END_SIDEWAYS_MIN_INSET], at).toContain(inset);
      expect(L.lx - leftW / 2, at).toBeGreaterThanOrEqual(inset);
      expect(L.lx + leftW / 2, at).toBeLessThanOrEqual(L.tx - LEVEL_END_COLUMN_GAP);
      expect(L.tx + LEVEL_END_FIGURES_W, at).toBeLessThanOrEqual(w - inset);
      // Stars never touch.
      expect(L.starStep, at).toBeGreaterThan(STAR_W);
    }
  });

  it('phones keep the full column and margin: the subtitle on one line, the stars at their own spacing', () => {
    for (const [w, h] of SIDEWAYS_VIEWS.slice(0, 5)) {
      const L = levelEndSideways(w, h, SUB_W, SUB_SPLIT_W, STAR_W);
      expect(L.inset, `${w}x${h}`).toBe(LEVEL_END_SIDEWAYS_INSET);
      expect(L.splitSubtitle, `${w}x${h}`).toBe(false);
      expect(L.starStep, `${w}x${h}`).toBe(LEVEL_END_STAR_STEP);
    }
  });

  it('a small tablet (320 x 198) narrows the column instead of covering the figures', () => {
    const L = levelEndSideways(320, 198, SUB_W, SUB_SPLIT_W, STAR_W);
    expect(L.splitSubtitle).toBe(true);
    expect(L.starStep).toBeLessThan(LEVEL_END_STAR_STEP);
  });
});
