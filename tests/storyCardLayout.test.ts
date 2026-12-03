import { describe, expect, it } from 'vitest';
import { leftWishOf, paginate, planSidewaysCard, SIDEWAYS_CARD, type CardBlock, type CardPlan } from '../src/ui/screens/story/storyCardLayout';

/** Lines of `n` characters wrapped `width` px wide (8-px glyphs, about 0.85 of a line filled). */
const linesOf = (n: number, width: number, scale = 1): number => Math.max(1, Math.ceil(n / Math.max(1, Math.floor((width / (8 * scale)) * 0.85))));

/** A short text (a title: `scale` 3 drawn at 2 in the left column). */
function short(n: number, scale = 1, gap = 8): CardBlock {
  return {
    gap,
    height: (width, left) => {
      const s = left ? Math.min(scale, 2) : scale;
      const k = linesOf(n, width, s);
      return k * 8 * s + (k - 1) * 4;
    },
  };
}

/** A long text of `n` characters (lines 8 px high, 3 px apart). */
function long(n: number, gap = 8): CardBlock {
  return {
    gap,
    height: (width) => linesOf(n, width) * 11 - 3,
    long: { lines: (width) => linesOf(n, width), lineH: 8, lineGap: 3 },
  };
}

/** The pieces' height on the page. */
function pieceH(blocks: CardBlock[], p: CardPlan['pages'][number][number]): number {
  const b = blocks[p.block]!;
  if (p.lines && b.long) return p.lines.count * (b.long.lineH + b.long.lineGap) - b.long.lineGap;
  return b.height(p.width, p.left);
}

/** Every piece inside the view, above TAP TO CONTINUE, and no two pieces of a column overlapping. */
function expectInside(blocks: CardBlock[], plan: CardPlan, w: number, h: number): void {
  for (const page of plan.pages) {
    for (const p of page) {
      expect(p.x).toBeGreaterThanOrEqual(0);
      expect(p.x + p.width).toBeLessThanOrEqual(w);
      expect(p.y).toBeGreaterThanOrEqual(SIDEWAYS_CARD.TOP);
      expect(p.y + pieceH(blocks, p)).toBeLessThanOrEqual(h - SIDEWAYS_CARD.BOTTOM);
    }
    for (const col of [true, false]) {
      const ps = page.filter((p) => p.left === col).sort((a, b) => a.y - b.y);
      for (let k = 1; k < ps.length; k++) expect(ps[k]!.y).toBeGreaterThanOrEqual(ps[k - 1]!.y + pieceH(blocks, ps[k - 1]!));
    }
  }
  expect(plan.tapY).toBeLessThanOrEqual(h - 4);
}

/** Phone and tablet views held sideways (logical px: computeViewport with LANDSCAPE). */
const VIEWS = [
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
  [320, 198],
] as const;

describe('a story card held sideways', () => {
  it('a sub-level card: its level and title on the left, what happens on the right, on one page', () => {
    const blocks = [short(7), short(28, 1, 14), long(340, 14)];
    for (const [w, h] of VIEWS.slice(0, 4)) {
      const plan = planSidewaysCard(blocks, w, h);
      expect(plan.side, `${w}x${h}`).toBe(true);
      expect(plan.pages).toHaveLength(1);
      expect(plan.pages[0]!.filter((p) => p.left).map((p) => p.block)).toEqual([0, 1]);
      expect(plan.pages[0]!.find((p) => p.block === 2)!.lines).toBeUndefined();
      // TAP TO CONTINUE under the text it continues.
      const body = plan.pages[0]!.find((p) => p.block === 2)!;
      expect(plan.tapX).toBe(Math.round(body.x + body.width / 2));
      expectInside(blocks, plan, w, h);
    }
  });

  it('the short blocks after the text (a footnote, THE END) join the left column', () => {
    const blocks = [short(11, 2, 14), long(390, 10), long(110, 14), short(25), short(30, 1, 16), short(7, 2)];
    const plan = planSidewaysCard(blocks, 480, 216);
    expect(plan.side).toBe(true);
    for (const page of plan.pages) expect(page.filter((p) => p.left).map((p) => p.block)).toEqual([0, 3, 4, 5]);
    expectInside(blocks, plan, 480, 216);
  });

  it('the longest text goes on over pages, every line once and in order, on every view', () => {
    const blocks = [short(7), short(24, 1, 14), long(706, 14), short(36)];
    for (const [w, h] of VIEWS) {
      const plan = planSidewaysCard(blocks, w, h);
      expect(plan.pages.length, `${w}x${h}`).toBeGreaterThan(1);
      expect(plan.pages.length, `${w}x${h}`).toBeLessThanOrEqual(3);
      expectInside(blocks, plan, w, h);
      const width = plan.pages[0]!.find((p) => p.block === 2)!.width;
      const total = blocks[2]!.long!.lines(width);
      let next = 0;
      for (const page of plan.pages)
        for (const p of page.filter((q) => q.block === 2)) {
          expect(p.lines!.from).toBe(next);
          next += p.lines!.count;
        }
      expect(next).toBe(total);
    }
  });

  it('takes the layout with fewer pages: a long text across the whole width rather than two narrow pages', () => {
    const blocks = [short(7), short(24, 1, 14), long(470, 14)];
    const plan = planSidewaysCard(blocks, 430, 200);
    const sideOnly = paginate(blocks, [2], 430 - 20 - 14 - 129, 200 - SIDEWAYS_CARD.TOP - SIDEWAYS_CARD.BOTTOM);
    expect(sideOnly.length).toBeGreaterThan(1);
    expect(plan.side).toBe(false);
    expect(plan.pages).toHaveLength(1);
    expect(plan.tapX).toBe(215);
    expectInside(blocks, plan, 430, 200);
  });

  it('a card of short blocks only is centred across the width', () => {
    const blocks = [short(28, 1, 14), short(39)];
    const plan = planSidewaysCard(blocks, 430, 200);
    expect(plan.side).toBe(false);
    expect(plan.pages).toHaveLength(1);
    expectInside(blocks, plan, 430, 200);
  });

  it('the left column grows (up to LEFT_GROW of the width) for a short block that asks for it', () => {
    const S = SIDEWAYS_CARD;
    const leftOf = (plan: CardPlan) => plan.pages[0]!.find((p) => p.left)!.width;
    /** A short block that shows whole only `want` px wide or more (LEVEL 1 at double size, SUPERVILLAINED 30). */
    const wanting = (want: number): CardBlock => ({ ...short(7), leftWish: (cap) => Math.min(cap, want) });
    for (const [w, h] of VIEWS) {
      const base = Math.round(Math.max(S.LEFT_MIN, Math.min(S.LEFT_MAX, w * S.LEFT_SHARE)));
      const cap = Math.max(base, Math.min(S.LEFT_MAX, Math.round(w * S.LEFT_GROW)));
      const at = (want?: number) => leftOf(planSidewaysCard([want === undefined ? short(7) : wanting(want), short(20, 1, 14), long(200, 14)], w, h));
      expect(at(), `${w}x${h}`).toBe(base);
      // Never narrower than the share, wider as asked, never past the cap.
      expect(at(base - 30)).toBe(base);
      expect(at(base + 6)).toBe(Math.min(cap, base + 6));
      expect(at(999)).toBe(cap);
      expect(cap).toBeLessThanOrEqual(S.LEFT_MAX);
      const plan = planSidewaysCard([wanting(999), short(20, 1, 14), long(200, 14)], w, h);
      expectInside([wanting(999), short(20, 1, 14), long(200, 14)], plan, w, h);
    }
    // The tablet (341 wide): 102 px by its share, up to 136 when a block asks.
    expect(at341(999)).toBe(136);
    function at341(want: number): number {
      return leftOf(planSidewaysCard([wanting(want), short(20, 1, 14), long(200, 14)], 341, 211));
    }
  });

  it('...for the card\'s heading at its best size, for any other block only at a readable one (leftWishOf)', () => {
    /**
     * A short block of `words` (8-px glyphs) drawn at most at `max` scale: at 2x only where its
     * longest word and its whole text fit one line (no word alone, as sidewaysScale keeps it).
     */
    const block = (words: string[], max: number, groups = words) => {
      const one = words.join(' ').length;
      const scaleAt = (width: number) => (max >= 2 && one * 16 <= width ? 2 : 1);
      const whole = (width: number, s: number) => groups.every((g) => g.length * 8 * s <= width);
      return { scaleAt, whole };
    };
    const wish = (b: ReturnType<typeof block>, cap: number, heading: boolean) => leftWishOf(cap, heading, b.scaleAt, b.whole);
    const level = block(['LEVEL', '1'], 2);
    const sub = block(['The', 'Greenzone'], 2);
    const meters = block(['SUPERVILLAINED', '30', 'GRACE', '75'], 1, ['SUPERVILLAINED 30', 'GRACE 75']);
    // LEVEL 1, the heading: double size on one line (7 letters of 16 px).
    expect(wish(level, 160, true)).toBe(112);
    // The Greenzone under it: whole at 1x (its longest word), never asking for 2x (208 px).
    expect(wish(sub, 160, false)).toBe(72);
    expect(wish(sub, 240, true)).toBe(208);
    // A meter with its value: SUPERVILLAINED 30 on one line (17 letters), up to the cap.
    expect(wish(meters, 160, false)).toBe(136);
    expect(wish(meters, 130, false)).toBe(130);
    // The Green Zone card at 430 x 200: LEVEL 1 and The Greenzone fit the column's share (129 px),
    // so it does not grow: the body keeps its width.
    const S = SIDEWAYS_CARD;
    const base = Math.round(Math.max(S.LEFT_MIN, Math.min(S.LEFT_MAX, 430 * S.LEFT_SHARE)));
    const asked = (b: ReturnType<typeof block>, heading: boolean): CardBlock => ({ ...short(10), leftWish: (cap) => wish(b, cap, heading) });
    const card = [asked(level, true), asked(sub, false), long(300, 14)];
    expect(planSidewaysCard(card, 430, 200).pages[0]!.find((p) => p.left)!.width).toBe(base);
    // The ending's meters line on the tablet (341 x 211): the column grows for it (102 px to 136).
    const ending = [asked(block(['THE', 'WITNESS'], 2), true), long(300, 14), asked(meters, false)];
    expect(planSidewaysCard(ending, 341, 211).pages[0]!.find((p) => p.left)!.width).toBe(136);
  });

  it('never leaves one line alone at the foot of a page when more follow', () => {
    // 12 px of room after the first block: one line would fit, two would not.
    const blocks = [{ gap: 0, height: () => 80 }, long(400)];
    const pages = paginate(blocks, [0, 1], 160, 96);
    expect(pages[0]!.items).toHaveLength(1);
    for (const p of pages) expect(p.height).toBeLessThanOrEqual(96);
  });
});
