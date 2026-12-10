/**
 * A story card (StoryCardScene): where its blocks go, held sideways (a view wider than tall,
 * OPTIONS > LANDSCAPE: planSidewaysCard) or upright (planUprightCard). Pure
 * (tests/storyCardLayout.test.ts).
 *
 * A card is a list of blocks: short ones (LEVEL 5, a title, the Professor's picture, a footnote) and
 * long texts (what happens, the Professor's aside). Sideways there are two layouts:
 * - SIDE BY SIDE: the short blocks before and after the long ones in a column on the left, the
 *   long ones on the right;
 * - STACKED: every block in order, the whole width.
 * When the long texts do not fit the view's height they go on over pages (a tap turns them), cut
 * between two lines. The layout with fewer pages wins; side by side on a tie. Upright the card is
 * always stacked, and goes on over pages the same way when it would end under TAP TO CONTINUE.
 */

/** One block of a card. */
export interface CardBlock {
  /** Its height (px) laid out `width` px wide (`left`: in the side-by-side layout's left column). */
  height(width: number, left: boolean): number;
  /** Space under it (px). */
  gap: number;
  /**
   * A short block: the narrowest left column (px, at most `cap`) it shows whole in (leftWishOf:
   * the card's heading at its best size there, LEVEL 1 at double size on one line; any other at
   * a readable size, SUPERVILLAINED 30 together); absent: any.
   */
  leftWish?(cap: number): number;
  /** A long text: it can be cut between its lines across pages. */
  long?: {
    /** Its number of lines `width` px wide. */
    lines(width: number): number;
    /** A line's height and the gap between two lines (px). */
    lineH: number;
    lineGap: number;
  };
}

/** A block, or some of a long block's lines, placed on a page (its top-left corner and its width). */
export interface CardPiece {
  block: number;
  x: number;
  y: number;
  width: number;
  /** A long block cut over pages: its lines shown here (`from`, `count`); absent: all of it. */
  lines?: { from: number; count: number };
  /** In the side-by-side layout's left column. */
  left: boolean;
}

export interface CardPlan {
  side: boolean;
  pages: CardPiece[][];
  /** The centre of TAP TO CONTINUE. */
  tapX: number;
  tapY: number;
}

/** Margins and columns of a sideways card (px). */
export const SIDEWAYS_CARD = {
  MARGIN: 10,
  /** Between the left column and the long texts. */
  GUTTER: 14,
  TOP: 8,
  /** Kept free at the bottom for TAP TO CONTINUE. */
  BOTTOM: 18,
  /** The left column: this share of the width, within MIN..MAX px. */
  LEFT_SHARE: 0.3,
  LEFT_MIN: 100,
  LEFT_MAX: 160,
  /** ...wider, up to this share of the width (and MAX), when its blocks ask for it (CardBlock.leftWish). */
  LEFT_GROW: 0.4,
  /** Between the short blocks before the long ones and those after, in the left column. */
  LEFT_BREAK: 12,
} as const;

/** Margins of an upright card (px): the layout it has always had. */
export const UPRIGHT_CARD = {
  /** On each side: the texts are the view's width less two margins. */
  MARGIN: 10,
  /** A card on one page is centred on this share of the view's height, its top TOP px down at the least. */
  CENTRE: 0.45,
  TOP: 16,
  /** TAP TO CONTINUE's centre, this far above the bottom. */
  TAP: 24,
  /** Kept free at the bottom for TAP TO CONTINUE: its line (8 px high) starts this far above the bottom. */
  BOTTOM: 28,
} as const;

/**
 * A short block's CardBlock.leftWish: the narrowest left column, up to `cap` px, it shows whole in,
 * `scaleAt(width)` being the scale it is drawn at in a column that wide and `whole(width, scale)`
 * whether its groups (SUPERVILLAINED 30, a word) each keep to one line there. The card's heading
 * (`heading`: its first block) asks for its best size in the widest column (LEVEL 1 at double
 * size); any other block only for a readable one (1x): the column never grows to show a subtitle
 * at the heading's size (The Greenzone at 2x under LEVEL 1), taking the body's width for it.
 */
export function leftWishOf(cap: number, heading: boolean, scaleAt: (width: number) => number, whole: (width: number, scale: number) => boolean): number {
  const want = heading ? scaleAt(cap) : 1;
  for (let width = 1; width < cap; width++) {
    const s = scaleAt(width);
    if (s >= want && whole(width, s)) return width;
  }
  return cap;
}

interface Placed {
  block: number;
  y: number;
  h: number;
  lines?: { from: number; count: number };
}

/**
 * Lays `order` (block indices) out `width` px wide in pages `avail` px high: a short block that does
 * not fit goes to the next page; a long one is cut between its lines (never one line alone at the
 * foot of a page when more follow).
 */
export function paginate(blocks: readonly CardBlock[], order: readonly number[], width: number, avail: number): Array<{ items: Placed[]; height: number }> {
  const pages: Array<{ items: Placed[]; height: number }> = [];
  let items: Placed[] = [];
  let y = 0;
  let bottom = 0;
  const turn = (): void => {
    pages.push({ items, height: bottom });
    items = [];
    y = 0;
    bottom = 0;
  };
  for (const i of order) {
    const b = blocks[i]!;
    if (!b.long) {
      const h = b.height(width, false);
      if (items.length && y + h > avail) turn();
      items.push({ block: i, y, h });
      bottom = y + h;
      y = bottom + b.gap;
      continue;
    }
    const { lineH, lineGap } = b.long;
    const total = Math.max(1, b.long.lines(width));
    let from = 0;
    while (from < total) {
      const rest = total - from;
      const fit = Math.floor((avail - y + lineGap) / (lineH + lineGap));
      if (items.length && fit < Math.min(2, rest)) {
        turn();
        continue;
      }
      const count = Math.max(1, Math.min(rest, fit));
      const h = count * (lineH + lineGap) - lineGap;
      items.push({ block: i, y, h, ...(count < total ? { lines: { from, count } } : {}) });
      bottom = y + h;
      from += count;
      if (from < total) turn();
      else y = bottom + b.gap;
    }
  }
  if (items.length || !pages.length) turn();
  return pages;
}

/** The card's plan in a `w` x `h` view. */
export function planSidewaysCard(blocks: readonly CardBlock[], w: number, h: number): CardPlan {
  const S = SIDEWAYS_CARD;
  const avail = h - S.TOP - S.BOTTOM;
  const tapY = h - Math.round(S.BOTTOM / 2);
  const all = blocks.map((_, k) => k);
  const fullW = w - S.MARGIN * 2;
  // A page of one: centred in the free height; pages that turn start at the top.
  const place = (pages: Array<{ items: Placed[]; height: number }>, x: number, width: number): CardPiece[][] =>
    pages.map((p) => {
      const top = S.TOP + (pages.length > 1 ? 0 : Math.max(0, Math.round((avail - p.height) / 2)));
      return p.items.map((it) => ({ block: it.block, x, y: top + it.y, width, left: false, ...(it.lines ? { lines: it.lines } : {}) }));
    });
  const stacked = (): CardPlan => ({ side: false, pages: place(paginate(blocks, all, fullW, avail), S.MARGIN, fullW), tapX: Math.round(w / 2), tapY });

  const first = blocks.findIndex((b) => b.long);
  if (first < 0) return stacked();
  let last = first;
  blocks.forEach((b, k) => {
    if (b.long) last = k;
  });
  // The left column: the short blocks before the long ones, then those after them; its width, the
  // share of the view, or wider (up to LEFT_GROW) for a block that would not show whole in it.
  const before = all.slice(0, first);
  const after = all.slice(last + 1);
  const base = Math.round(Math.max(S.LEFT_MIN, Math.min(S.LEFT_MAX, w * S.LEFT_SHARE)));
  const cap = Math.max(base, Math.min(S.LEFT_MAX, Math.round(w * S.LEFT_GROW)));
  const wish = Math.max(0, ...[...before, ...after].map((k) => blocks[k]!.leftWish?.(cap) ?? 0));
  const leftW = Math.min(cap, Math.max(base, wish));
  const bodyX = S.MARGIN + leftW + S.GUTTER;
  const bodyW = w - S.MARGIN - bodyX;
  const leftItems: Placed[] = [];
  let y = 0;
  let leftH = 0;
  for (const k of [...before, ...after]) {
    if (k === after[0] && before.length) y = leftH + S.LEFT_BREAK;
    const bh = blocks[k]!.height(leftW, true);
    leftItems.push({ block: k, y, h: bh });
    leftH = y + bh;
    y = leftH + blocks[k]!.gap;
  }
  if (leftH > avail) return stacked();
  const bodyPages = paginate(blocks, all.slice(first, last + 1), bodyW, avail);
  const other = stacked();
  if (bodyPages.length > other.pages.length) return other;
  const leftTop = S.TOP + Math.max(0, Math.round((avail - leftH) / 2));
  const left: CardPiece[] = leftItems.map((it) => ({ block: it.block, x: S.MARGIN, y: leftTop + it.y, width: leftW, left: true }));
  const pages = place(bodyPages, bodyX, bodyW).map((p) => [...left, ...p]);
  return { side: true, pages, tapX: Math.round(bodyX + bodyW / 2), tapY };
}

/**
 * The card's plan in a `w` x `h` view held upright: every block the whole width, one under the
 * other. When the last one ends above TAP TO CONTINUE (h - BOTTOM) they are one page, centred on
 * CENTRE of the height (TOP at the least), as the card has always been drawn; else they go on over
 * pages from TOP, cut as sideways (paginate: a long text between two lines, a short block whole).
 */
export function planUprightCard(blocks: readonly CardBlock[], w: number, h: number): CardPlan {
  const U = UPRIGHT_CARD;
  const width = w - U.MARGIN * 2;
  const piece = (block: number, y: number, lines?: { from: number; count: number }): CardPiece => ({ block, x: U.MARGIN, y, width, left: false, ...(lines ? { lines } : {}) });
  const tap = { tapX: Math.round(w / 2), tapY: h - U.TAP };
  // One page: the blocks and their gaps (the last one's too) centred on CENTRE.
  const heights = blocks.map((b) => b.height(width, false));
  const total = blocks.reduce((sum, b, k) => sum + heights[k]! + b.gap, 0);
  let y = Math.max(U.TOP, Math.round(h * U.CENTRE - total / 2));
  let bottom = y;
  const one = blocks.map((b, k) => {
    const p = piece(k, y);
    bottom = y + heights[k]!;
    y = bottom + b.gap;
    return p;
  });
  if (bottom <= h - U.BOTTOM) return { side: false, pages: [one], ...tap };
  const pages = paginate(blocks, blocks.map((_, k) => k), width, h - U.BOTTOM - U.TOP);
  return { side: false, pages: pages.map((p) => p.items.map((it) => piece(it.block, U.TOP + it.y, it.lines))), ...tap };
}

/**
 * The page to show when a card on page `page` of `old` is laid out again as `plan` (a resize, the
 * phone turned): the same page while the card is cut into the same pages, else the first page
 * that holds the first block the shown page had (not counting a sideways left column, which is on
 * every page), so no line goes unread (a few may be read twice).
 */
export function pageAfterReplan(old: CardPlan | null, page: number, plan: CardPlan): number {
  if (!old) return 0;
  // A long text cut at the same lines but wrapped at another width holds other words on them.
  const cuts = (p: CardPlan): string =>
    p.pages.map((pg) => pg.map((c) => `${c.block}:${c.lines ? `${c.lines.from}:${c.lines.count}:${c.width}` : ''}`).join(',')).join('|');
  if (cuts(old) === cuts(plan)) return Math.min(page, plan.pages.length - 1);
  const shown = old.pages[page] ?? [];
  if (!shown.length) return 0;
  const own = shown.filter((c) => !c.left);
  const first = Math.min(...(own.length ? own : shown).map((c) => c.block));
  return Math.max(0, plan.pages.findIndex((pg) => pg.some((c) => c.block === first)));
}
