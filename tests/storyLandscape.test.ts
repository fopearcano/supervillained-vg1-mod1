import { describe, expect, it, vi } from 'vitest';

vi.mock('pixi.js', () => ({ Container: class {}, Graphics: class {} }));

const { cardBigScale, choiceCells, gridStep, SIDEWAYS_CARD, SIDEWAYS_DIALOGUE, sidewaysBox, sidewaysBoxHeight } = await import('../src/ui/story/storyLayout');
const { visorCover } = await import('../src/ui/effects/visorOverlay');
const { visorSlit } = await import('../src/systems/story/visorSlit');
const { STORY } = await import('../src/config');

describe('the dialogue box held sideways', () => {
  it('is centred and at most MAX_W wide, 3 px off the sides of a narrower view', () => {
    // The screenshots' phone (430 x 200), a Pixel 7 (480 x 216), a long phone (523 x 235), a 4:3 tablet (341 x 211).
    expect(sidewaysBox(430)).toEqual({ x: 15, w: 400 });
    expect(sidewaysBox(480)).toEqual({ x: 40, w: 400 });
    expect(sidewaysBox(523)).toEqual({ x: 62, w: 400 });
    expect(sidewaysBox(341)).toEqual({ x: 3, w: 335 });
    for (const w of [341, 430, 480, 523]) {
      const b = sidewaysBox(w);
      expect(b.x).toBeGreaterThanOrEqual(3);
      expect(b.x + b.w).toBeLessThanOrEqual(w - 3);
      expect(Math.abs(b.x - (w - b.x - b.w))).toBeLessThanOrEqual(1);
    }
  });

  it('keeps to the bottom quarter of a 200-px view for a line of up to two rows', () => {
    // One row of the pixel font is 8 px, rows 3 px apart.
    expect(sidewaysBoxHeight(8)).toBe(SIDEWAYS_DIALOGUE.MIN_H);
    expect(sidewaysBoxHeight(19)).toBe(SIDEWAYS_DIALOGUE.MIN_H);
    expect(SIDEWAYS_DIALOGUE.MIN_H + SIDEWAYS_DIALOGUE.BOTTOM).toBeLessThanOrEqual(200 / 4 + 2);
    // Longer lines grow it upwards, a row at a time.
    expect(sidewaysBoxHeight(30)).toBe(30 + SIDEWAYS_DIALOGUE.PAD);
    expect(sidewaysBoxHeight(41)).toBe(41 + SIDEWAYS_DIALOGUE.PAD);
    // Upright the box was at least STORY.DIALOGUE_BOX.MIN_H (74) and 18 px off the bottom.
    expect(SIDEWAYS_DIALOGUE.MIN_H).toBeLessThan(STORY.DIALOGUE_BOX.MIN_H);
  });
});

describe('the choices held sideways go two by two', () => {
  const gap = SIDEWAYS_DIALOGUE.CHOICE_GAP;

  it('puts two choices side by side, across the whole box', () => {
    const cells = choiceCells(2, 2, 15, 400, gap);
    expect(cells).toEqual([
      { x: 15, w: 198, row: 0 },
      { x: 217, w: 198, row: 0 },
    ]);
  });

  it('fills the rows in reading order; a last choice alone spans its row', () => {
    expect(choiceCells(3, 2, 15, 400, gap)).toEqual([
      { x: 15, w: 198, row: 0 },
      { x: 217, w: 198, row: 0 },
      { x: 15, w: 400, row: 1 },
    ]);
    expect(choiceCells(4, 2, 3, 335, gap).map((c) => [c.x, c.w, c.row])).toEqual([
      [3, 165, 0],
      [172, 166, 0],
      [3, 165, 1],
      [172, 166, 1],
    ]);
    // One choice: the whole width.
    expect(choiceCells(1, 2, 15, 400, gap)).toEqual([{ x: 15, w: 400, row: 0 }]);
  });

  it('keeps every cell inside the box, never overlapping its neighbour', () => {
    for (const [x, w] of [
      [15, 400],
      [3, 335],
      [62, 399],
    ] as const) {
      for (let n = 1; n <= 5; n++) {
        const cells = choiceCells(n, 2, x, w, gap);
        for (const c of cells) {
          expect(c.x).toBeGreaterThanOrEqual(x);
          expect(c.x + c.w).toBeLessThanOrEqual(x + w);
        }
        for (let k = 1; k < cells.length; k++) {
          const a = cells[k - 1]!;
          const b = cells[k]!;
          if (a.row === b.row) expect(b.x - (a.x + a.w)).toBe(gap);
        }
      }
    }
  });

  it('lets the arrows move through the grid and reach every choice', () => {
    // a b / c d
    expect(gridStep(0, 4, 2, 'right')).toBe(1);
    expect(gridStep(1, 4, 2, 'right')).toBe(2);
    expect(gridStep(3, 4, 2, 'right')).toBe(0);
    expect(gridStep(0, 4, 2, 'left')).toBe(3);
    expect(gridStep(0, 4, 2, 'down')).toBe(2);
    expect(gridStep(3, 4, 2, 'down')).toBe(1);
    expect(gridStep(1, 4, 2, 'up')).toBe(3);
    expect(gridStep(2, 4, 2, 'up')).toBe(0);
    // a b / c (c spans the row): down from either goes to c, and back up to a.
    expect(gridStep(0, 3, 2, 'down')).toBe(2);
    expect(gridStep(1, 3, 2, 'down')).toBe(2);
    expect(gridStep(2, 3, 2, 'down')).toBe(0);
    expect(gridStep(2, 3, 2, 'up')).toBe(0);
    expect(gridStep(1, 3, 2, 'up')).toBe(2);
    // Every choice is reached by each arrow alone, or by up and down with left and right.
    for (let n = 1; n <= 5; n++) {
      for (const dir of ['left', 'right'] as const) {
        const seen = new Set<number>();
        let k = 0;
        for (let i = 0; i < n; i++) seen.add((k = gridStep(k, n, 2, dir)));
        expect(seen.size).toBe(n);
      }
      for (let k = 0; k < n; k++) {
        for (const dir of ['up', 'down'] as const) {
          const next = gridStep(k, n, 2, dir);
          expect(next).toBeGreaterThanOrEqual(0);
          expect(next).toBeLessThan(n);
        }
      }
    }
  });
});

describe('the cards held sideways', () => {
  it('keep the upright rule for the big text: double only for 12 glyphs or fewer a line', () => {
    expect(cardBigScale(12, 216, 400)).toBe(2);
    expect(cardBigScale(13, 216, 400)).toBe(1);
    expect(cardBigScale(12, 200, 430)).toBe(2);
    expect(cardBigScale(25, 270, 480)).toBe(1);
  });

  it('double the big text sideways whenever its lines fit the width', () => {
    // 430 px: 26 glyphs of 16 px in 418.
    expect(cardBigScale(11, 430, 200)).toBe(2);
    expect(cardBigScale(25, 430, 200)).toBe(2);
    expect(cardBigScale(26, 430, 200)).toBe(2);
    expect(cardBigScale(27, 430, 200)).toBe(1);
    // A 4:3 tablet (341 px): 20 glyphs.
    expect(cardBigScale(20, 341, 211)).toBe(2);
    expect(cardBigScale(21, 341, 211)).toBe(1);
  });

  it('sit in the middle of the view, TAP below them', () => {
    expect(SIDEWAYS_CARD.CENTRE).toBeGreaterThan(0.42);
    expect(SIDEWAYS_CARD.TAP).toBeGreaterThan(SIDEWAYS_CARD.CENTRE);
    expect(SIDEWAYS_CARD.TAP * 200 + 8).toBeLessThanOrEqual(200);
  });
});

describe('the visor held sideways', () => {
  const V = STORY.VISOR_SLIT;
  const MAX = STORY.VISOR.MAX;

  it('keeps its share upright', () => {
    expect(visorCover(V.COVER, MAX, 216, 400)).toBe(V.COVER);
    expect(visorCover(V.COVER, MAX, 200, 430)).toBe(V.COVER);
    expect(visorCover(V.COVER, MAX, 300, 300)).toBe(V.COVER);
  });

  it('leaves a slit as many px high as the same screen held upright', () => {
    for (const [w, h] of [
      [430, 200],
      [480, 216],
      [523, 235],
      [341, 211],
    ] as const) {
      const sideways = visorCover(V.COVER, MAX, w, h);
      expect(sideways).toBeLessThan(V.COVER);
      expect(sideways).toBeGreaterThan(0);
      // Upright the view is h wide and w high: the bands leave (1 - COVER x MAX) of w.
      const uprightSlit = w * (1 - V.COVER * MAX);
      expect(h * (1 - sideways * MAX)).toBeCloseTo(uprightSlit, 6);
      // The slit drawn round him in the middle of the view, the visor all the way down.
      const shape = { cover: sideways, focus: V.FOCUS, above: V.ABOVE, below: V.BELOW };
      const s = visorSlit(h, Math.round(h * 0.55), MAX, MAX, shape);
      expect(s.bottom - s.top).toBeGreaterThanOrEqual(Math.floor(uprightSlit) - 1);
      expect(s.top).toBeGreaterThan(0);
      expect(s.bottom).toBeLessThan(h);
    }
  });

  it('closes in gradually as the visor slides down', () => {
    const sideways = visorCover(V.COVER, MAX, 430, 200);
    const shape = { cover: sideways, focus: V.FOCUS, above: V.ABOVE, below: V.BELOW };
    let last = 200;
    for (const v of [0.2, 0.4, 0.6, MAX]) {
      const s = visorSlit(200, 110, v, MAX, shape);
      expect(s.bottom - s.top).toBeLessThanOrEqual(last);
      last = s.bottom - s.top;
    }
    expect(last).toBeLessThan(200);
  });
});
