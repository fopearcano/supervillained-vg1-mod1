import { describe, expect, it } from 'vitest';
import { leftWishOf, pageAfterReplan, paginate, planSidewaysCard, planUprightCard, SIDEWAYS_CARD, UPRIGHT_CARD, type CardBlock, type CardPiece, type CardPlan } from '../src/ui/screens/story/storyCardLayout';
import { uprightBlocks } from '../src/ui/screens/story/storyCardScene';
import { endingCard, subLevelCard } from '../src/core/flow/storyCards';
import { findSubLevel } from '../src/content/campaign/chapters';
import { newCampaign } from '../src/systems/campaign/rules';
import { SPRITES } from '../src/core/assets/manifest';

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

/** The pixel font (Press Start 2P at 8 px: 8 px a glyph, lines 8 px high) and the Professor's picture at 2x. */
const realBlocks = (lines: Parameters<typeof uprightBlocks>[0]): CardBlock[] => uprightBlocks(lines, 8, 8, SPRITES.professorFace.h * 2);

/** Where the last piece of each page ends. */
const pageBottoms = (blocks: CardBlock[], plan: CardPlan): number[] => plan.pages.map((page) => Math.max(...page.map((p) => p.y + pieceH(blocks, p))));

/**
 * Every page inside the view and above TAP TO CONTINUE, its pieces one under the other, and every
 * block shown once: whole, or its lines once each and in order over the pages.
 */
function expectUpright(blocks: CardBlock[], plan: CardPlan, w: number, h: number): void {
  const U = UPRIGHT_CARD;
  expect(plan.tapX).toBe(Math.round(w / 2));
  expect(plan.tapY).toBe(h - U.TAP);
  for (const page of plan.pages) {
    for (const p of page) {
      expect(p.x).toBe(U.MARGIN);
      expect(p.width).toBe(w - U.MARGIN * 2);
      expect(p.y).toBeGreaterThanOrEqual(U.TOP);
    }
    for (let k = 1; k < page.length; k++) expect(page[k]!.y).toBeGreaterThanOrEqual(page[k - 1]!.y + pieceH(blocks, page[k - 1]!));
  }
  for (const bottom of pageBottoms(blocks, plan)) expect(bottom).toBeLessThanOrEqual(h - U.BOTTOM);
  const shown = plan.pages.flat();
  blocks.forEach((b, k) => {
    const pieces = shown.filter((p) => p.block === k);
    if (!pieces.some((p) => p.lines)) return expect(pieces).toHaveLength(1);
    let next = 0;
    for (const p of pieces) {
      expect(p.lines!.from).toBe(next);
      next += p.lines!.count;
    }
    expect(next).toBe(b.long!.lines(w - U.MARGIN * 2));
  });
}

/** Phone views held upright (logical px): 16:9 (1080 x 1920), the screenshots' 400 x 860 at 2x, 18:9, 19:9. */
const UPRIGHT_VIEWS = [
  [216, 384],
  [200, 430],
  [216, 432],
  [216, 456],
] as const;

describe('a story card held upright', () => {
  it('a card that fits is one page, drawn where it has always been', () => {
    const cards = [
      [short(7), short(28, 1, 14), long(340, 14)],
      [short(7, 3, 6), short(14, 2, 16), long(300)],
      [{ gap: 10, height: () => 80 }, short(30, 1, 12), long(300)],
    ];
    for (const blocks of cards)
      for (const [w, h] of [...UPRIGHT_VIEWS, [270, 436]] as const) {
        const plan = planUprightCard(blocks, w, h);
        expect(plan.pages, `${w}x${h}`).toHaveLength(1);
        expectUpright(blocks, plan, w, h);
        // StoryCardScene's layout before pages: the blocks and gaps centred on 45% of the height,
        // 16 px down at the least, each text centred across the width.
        const heights = blocks.map((b) => b.height(w - 20, false));
        const total = blocks.reduce((sum, b, k) => sum + heights[k]! + b.gap, 0);
        let y = Math.max(16, Math.round(h * 0.45 - total / 2));
        plan.pages[0]!.forEach((p, k) => {
          expect(p.block).toBe(k);
          expect(p.lines).toBeUndefined();
          expect(Math.round(p.x + p.width / 2)).toBe(Math.round(w / 2));
          expect(p.y).toBe(y);
          y += heights[k]! + blocks[k]!.gap;
        });
        expect(plan.tapY).toBe(h - 24);
      }
  });

  it('goes on over pages exactly when its one page would end under TAP TO CONTINUE', () => {
    /** A long text of `n` lines whatever its width (8 px high, 4 apart, as upright). */
    const lines = (n: number, gap: number): CardBlock => ({ gap, height: () => n * 12 - 4, long: { lines: () => n, lineH: 8, lineGap: 4 } });
    // 40 + gap + 320 px from TOP (too tall to be centred): with a gap of 26 the text's last line
    // ends at 402, TAP TO CONTINUE's top on a 430 px high view.
    const card = (gap: number): CardBlock[] => [{ gap, height: () => 40 }, lines(27, 0)];
    const fits = planUprightCard(card(26), 200, 430);
    expect(fits.pages).toHaveLength(1);
    expect(pageBottoms(card(26), fits)).toEqual([430 - UPRIGHT_CARD.BOTTOM]);
    expectUpright(card(26), fits, 200, 430);
    // One pixel more: the text is cut between two lines, its last on the next page, from the top.
    const over = planUprightCard(card(27), 200, 430);
    expect(over.pages).toHaveLength(2);
    expectUpright(card(27), over, 200, 430);
    for (const page of over.pages) expect(page[0]!.y).toBe(UPRIGHT_CARD.TOP);
    expect(over.pages.map((page) => page.map((p) => [p.block, p.lines?.count]))).toEqual([[[0, undefined], [1, 26]], [[1, 1]]]);
  });

  it("the longest scenes' cards (7.7, 7.9) fit on one page on every phone; replayed, 7.7 goes on over pages where it would reach the prompt", () => {
    for (const id of ['7.7', '7.9']) {
      const { chapter, index } = findSubLevel(id)!;
      const sub = chapter.subLevels[index]!;
      for (const replaying of [false, true])
        for (const [w, h] of UPRIGHT_VIEWS) {
          const blocks = realBlocks(subLevelCard(chapter, sub, replaying));
          const plan = planUprightCard(blocks, w, h);
          expectUpright(blocks, plan, w, h);
          // Replayed (the REPLAY note under it), 7.7 reached the prompt on the 16:9 phone and at 200 x 430.
          const over = replaying && id === '7.7' && (h === 384 || w === 200);
          expect(plan.pages.length, `${id}${replaying ? ' replayed' : ''} at ${w}x${h}`).toBe(over ? 2 : 1);
        }
    }
  });

  it('both endings, at the extremes of Grace and Standing, end above TAP TO CONTINUE on a short phone, over pages', () => {
    const counts: Record<string, number> = {};
    for (const oath of ['enforced', 'silent'])
      for (const grace of [0, 100])
        for (const standing of [0, 100]) {
          const s = newCampaign();
          s.flags.oath = oath;
          s.meters.grace = grace;
          s.meters.standing = standing;
          s.meters.supervillained = 99;
          const lines = endingCard(s);
          expect(lines[0]!.text).toBe(oath === 'enforced' ? 'THE KNIGHT' : 'THE WITNESS');
          for (const [w, h] of [
            [216, 384],
            [200, 430],
          ] as const) {
            const blocks = realBlocks(lines);
            const plan = planUprightCard(blocks, w, h);
            expectUpright(blocks, plan, w, h);
            counts[`${lines[0]!.text} G${grace} S${standing} ${w}x${h}`] = plan.pages.length;
          }
        }
    // THE KNIGHT ran under the prompt on both views at every extreme: it goes on over two pages.
    // THE WITNESS is shorter: with high Grace and low Standing it fits on one page.
    expect(counts).toEqual({
      'THE KNIGHT G0 S0 216x384': 2,
      'THE KNIGHT G0 S0 200x430': 2,
      'THE KNIGHT G0 S100 216x384': 2,
      'THE KNIGHT G0 S100 200x430': 2,
      'THE KNIGHT G100 S0 216x384': 2,
      'THE KNIGHT G100 S0 200x430': 2,
      'THE KNIGHT G100 S100 216x384': 2,
      'THE KNIGHT G100 S100 200x430': 2,
      'THE WITNESS G0 S0 216x384': 2,
      'THE WITNESS G0 S0 200x430': 2,
      'THE WITNESS G0 S100 216x384': 2,
      'THE WITNESS G0 S100 200x430': 2,
      'THE WITNESS G100 S0 216x384': 1,
      'THE WITNESS G100 S0 200x430': 1,
      'THE WITNESS G100 S100 216x384': 2,
      'THE WITNESS G100 S100 200x430': 2,
    });
  });
});

describe('a card laid out again (a resize, the phone turned)', () => {
  const piece = (block: number, from?: number, count?: number): CardPiece => ({
    block,
    x: 10,
    y: 16,
    width: 180,
    left: false,
    ...(from === undefined ? {} : { lines: { from, count: count! } }),
  });
  const plan = (...pages: CardPiece[][]): CardPlan => ({ side: false, pages, tapX: 100, tapY: 400 });

  it('stays on its page while the card is cut into the same pages (a resize that changes nothing)', () => {
    const a = plan([piece(0), piece(1, 0, 20)], [piece(1, 20, 6), piece(2), piece(3)]);
    const b = plan([{ ...piece(0), width: 200 }, piece(1, 0, 20)], [piece(1, 20, 6), piece(2), piece(3)]);
    expect(pageAfterReplan(a, 1, b)).toBe(1);
  });

  it('wrapped at another width (a window made wider), a long text cut at the same lines is cut otherwise', () => {
    // 2.2's card at 208 and at 216 px: its text cut after line 19 both times, but page 2 of the
    // narrower one began "BAGNASKIZ HAS FOLLOWED", which the wider one ends page 1 with.
    const narrow = plan([piece(0), piece(1), piece(2, 0, 19)], [piece(2, 19, 2)]);
    const wide = plan([piece(0), piece(1), { ...piece(2, 0, 19), width: 196 }], [{ ...piece(2, 19, 2), width: 196 }]);
    expect(pageAfterReplan(narrow, 1, wide)).toBe(0);
  });

  it('cut otherwise, goes back to the page holding the first block shown: nothing unread is skipped', () => {
    // On page 2, from line 20 of the long text; the new view cuts it at line 24, then later.
    const old = plan([piece(0), piece(1, 0, 20)], [piece(1, 20, 6), piece(2), piece(3)]);
    expect(pageAfterReplan(old, 1, plan([piece(0), piece(1, 0, 24)], [piece(1, 24, 2), piece(2), piece(3)]))).toBe(0);
    // Page 2 began with the notes (block 2): the new plan holds them on its own page 2.
    const notes = plan([piece(0), piece(1)], [piece(2), piece(3), piece(4)]);
    expect(pageAfterReplan(notes, 1, plan([piece(0), piece(1), piece(2)], [piece(3), piece(4)]))).toBe(0);
    expect(pageAfterReplan(notes, 1, plan([piece(0)], [piece(1)], [piece(2), piece(3), piece(4)]))).toBe(2);
    // From a sideways page: its left column (the heading, on every page) does not count.
    const left = { ...piece(0), left: true };
    const side: CardPlan = { side: true, pages: [[left, piece(1), piece(2)], [left, piece(3), piece(4)]], tapX: 300, tapY: 190 };
    expect(pageAfterReplan(side, 1, plan([piece(0), piece(1), piece(2)], [piece(3), piece(4)]))).toBe(1);
    // On one page now, or a page from no plan: the first.
    expect(pageAfterReplan(notes, 1, plan([piece(0), piece(1), piece(2), piece(3), piece(4)]))).toBe(0);
    expect(pageAfterReplan(null, 3, notes)).toBe(0);
  });
});
