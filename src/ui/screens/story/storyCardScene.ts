import { isLandscape } from '../../../core/app/display';
import type { Game } from '../../../core/app/game';
import { textures } from '../../../core/assets';
import { spriteName } from '../../../core/assets/manifest';
import { pixelFont } from '../../../core/render/text/pixelFont';
import { layoutLines, PixelText, type Span } from '../../../core/render/text/pixelText';
import type { Scene } from '../../../core/scene/scene';
import { C } from '../../widgets/retro';
import { leftWishOf, pageAfterReplan, planSidewaysCard, planUprightCard, type CardBlock, type CardPlan } from './storyCardLayout';
import { Container, Graphics, Sprite } from 'pixi.js';

/** One block of a card: a text (or the Professor's picture). */
export interface CardLine {
  text: string | Span[];
  color?: string;
  scale?: number;
  gap?: number;
  align?: 'center' | 'justify' | 'left';
  portrait?: boolean;
}

/** A text this long (or justified) is the card's body: sideways it goes on the right, over pages if it must. */
const LONG_TEXT = 60;
/** Between two lines of a text (upright; sideways, of a short one only). */
const LINE_GAP = 4;
/** Sideways, the body's lines a little closer (more of it on a page). */
const SIDEWAYS_LINE_GAP = 3;
/** Sideways, the left column's texts at most this scale (LEVEL 5 is 3x upright). */
const SIDEWAYS_LEFT_SCALE = 2;

const spansOf = (text: string | Span[]): Span[] => (typeof text === 'string' ? [{ text }] : text);

/**
 * A short block's groups: the parts its text keeps apart with two spaces or more ("SUPERVILLAINED
 * 30  GRACE 75"), or else its words. Each is kept on one line when the block must wrap (groupSpans).
 */
function groupsOf(spans: readonly Span[]): string[] {
  const text = spans.map((s) => s.text).join('');
  return (/ {2,}/.test(text) ? text.split(/ {2,}/) : text.split(/\s+/)).map((g) => g.trim().replace(/\s+/g, ' ')).filter((g) => g.length > 0);
}

/**
 * A short block's spans wrapped at `maxChars`: as they are when every line fits; else broken at
 * their double spaces first, so a meter keeps its value ("SUPERVILLAINED 30" over "GRACE 75", not
 * "SUPERVILLAINED" over "30 GRACE 75").
 */
function groupSpans(spans: readonly Span[], maxChars: number): Span[] {
  const text = spans.map((s) => s.text).join('');
  const fits = text.split('\n').every((line) => line.trim().replace(/\s+/g, ' ').length <= maxChars);
  if (fits || !/ {2,}/.test(text)) return [...spans];
  return spans.map((s) => ({ ...s, text: s.text.replace(/ {2,}/g, '\n') }));
}

/** The spans a block is drawn with `maxChars` a line sideways (a short block's groups kept whole). */
const sidewaysSpans = (l: CardLine, maxChars: number): Span[] => (isLong(l) ? spansOf(l.text) : groupSpans(spansOf(l.text), maxChars));

/**
 * A block's scale sideways, `width` px wide: in the left column at most SIDEWAYS_LEFT_SCALE, and
 * smaller while its longest word would not fit (CONSTANTINOPLE at 2x is wider than the column) or a
 * line would hold one or two characters alone (LEVEL over a lone 7 on a narrow tablet).
 */
function sidewaysScale(l: CardLine, width: number, left: boolean, advance: number): number {
  const spans = spansOf(l.text);
  const longest = Math.max(0, ...spans.flatMap((s) => s.text.split(/\s+/).map((word) => word.length)));
  const orphan = (s: number): boolean => {
    const maxChars = Math.max(1, Math.floor(width / (advance * s)));
    const lines = wrapSpans(sidewaysSpans(l, maxChars), maxChars);
    return lines.length > 1 && lines.some(({ line }) => line.map((g) => g.ch).join('').trim().length <= 2);
  };
  let scale = left ? Math.min(l.scale ?? 1, SIDEWAYS_LEFT_SCALE) : (l.scale ?? 1);
  while (scale > 1 && (longest * advance * scale > width || orphan(scale))) scale--;
  return scale;
}
const isLong = (l: CardLine): boolean => !l.portrait && (l.align === 'justify' || spansOf(l.text).reduce((n, s) => n + s.text.length, 0) > LONG_TEXT);

/** The lines PixelText wraps `spans` into at `maxChars` a line (its own layoutLines). */
function wrapSpans(spans: readonly Span[], maxChars: number): ReturnType<typeof layoutLines> {
  const glyphs: Array<{ ch: string; color: string }> = [];
  for (const s of spans) for (const ch of s.text) glyphs.push({ ch, color: s.color ?? '' });
  return layoutLines(glyphs, maxChars);
}

/**
 * Lines `from` .. `from + count` of `spans` wrapped at `maxChars`, as spans that wrap into the same
 * lines again; `endsMid`: the last of them is not the end of a paragraph.
 */
function sliceSpans(spans: readonly Span[], maxChars: number, from: number, count: number): { spans: Span[]; endsMid: boolean } {
  const lines = wrapSpans(spans, maxChars).slice(from, from + count);
  const out: Span[] = [];
  const push = (ch: string, color: string): void => {
    const last = out[out.length - 1];
    const c = color || undefined;
    if (last && last.color === c) last.text += ch;
    else out.push(c ? { text: ch, color: c } : { text: ch });
  };
  lines.forEach(({ line }, k) => {
    if (k > 0) push(lines[k - 1]!.last ? '\n' : ' ', line[0]?.color ?? '');
    for (const g of line) push(g.ch, g.color);
  });
  return { spans: out, endsMid: !(lines[lines.length - 1]?.last ?? true) };
}

/**
 * A card's blocks measured as they are drawn upright (planUprightCard): each text at its own scale
 * with LINE_GAP between its lines, as its PixelText wraps it; `advance` and `cellH` are the pixel
 * font's, `faceH` the height of the Professor's picture as drawn.
 */
export function uprightBlocks(lines: readonly CardLine[], advance: number, cellH: number, faceH: number): CardBlock[] {
  return lines.map((l) => {
    const gap = l.gap ?? 8;
    if (l.portrait) return { height: () => faceH, gap };
    const scale = l.scale ?? 1;
    const lineH = cellH * scale;
    const count = (width: number): number => wrapSpans(spansOf(l.text), Math.max(1, Math.floor(width / (advance * scale)))).length;
    const height = (width: number): number => {
      const n = count(width);
      return n * lineH + (n - 1) * LINE_GAP;
    };
    return isLong(l) ? { height, gap, long: { lines: count, lineH, lineGap: LINE_GAP } } : { height, gap };
  });
}

/**
 * A card's blocks measured as they are drawn sideways (planSidewaysCard): a short block at the
 * scale it is given in the left column or across (sidewaysScale), kept in groups, asking for the
 * column it shows whole in; a long text at its own scale, its lines closer. `advance` and `cellH`
 * are the pixel font's, `faceH` the height of the Professor's picture as drawn.
 */
export function sidewaysBlocks(lines: readonly CardLine[], advance: number, cellH: number, faceH: number): CardBlock[] {
  const chars = (width: number, scale: number): number => Math.max(1, Math.floor(width / (advance * scale)));
  return lines.map((l, k) => {
    const gap = l.gap ?? 8;
    if (l.portrait) return { height: () => faceH, gap };
    const scale = l.scale ?? 1;
    const long = isLong(l);
    const lineGap = long ? SIDEWAYS_LINE_GAP : LINE_GAP;
    const count = (width: number, s: number): number => wrapSpans(sidewaysSpans(l, chars(width, s)), chars(width, s)).length;
    const height = (width: number, left: boolean): number => {
      const s = sidewaysScale(l, width, left, advance);
      const n = count(width, s);
      return n * cellH * s + (n - 1) * lineGap;
    };
    // A long text keeps its scale (they are all 1x): its lines are cut over pages at that height.
    if (long) return { height, gap, long: { lines: (width: number) => count(width, scale), lineH: cellH * scale, lineGap } };
    // A short one asks for the narrowest left column it shows whole in: the card's heading (its
    // first block) at its best size there, any other at a readable one.
    const groups = groupsOf(spansOf(l.text));
    const leftWish = (cap: number): number =>
      leftWishOf(
        cap,
        k === 0,
        (width) => sidewaysScale(l, width, true, advance),
        (width, s) => groups.every((g) => g.length <= chars(width, s)),
      );
    return { height, gap, leftWish };
  });
}

/**
 * Full-screen card with stacked texts; tap to continue. Sideways (a view wider than tall) the short
 * blocks go in a column on the left and the long texts on the right, or all of them across the
 * width, whichever needs fewer pages (storyCardLayout.ts); a long text that does not fit goes on over
 * pages, each turned by a tap. Upright a card that would end under TAP TO CONTINUE goes on over
 * pages the same way (planUprightCard); one that fits is drawn as it always was.
 */
export class StoryCardScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  private readonly bg = new Graphics();
  private readonly items: Array<{ t: PixelText | Sprite; gap: number }> = [];
  private readonly tap = new PixelText('TAP TO CONTINUE', { color: C.yellow, shadow: '#000000' }).setOrigin(0.5);
  private time = 0;
  private readonly lines: CardLine[];
  /**
   * A card over pages (sideways, or upright when it does not fit): the page shown (its texts
   * rebuilt per page), the plan of the pages and whether they are laid out sideways.
   */
  private readonly pageRoot = new Container();
  private plan: CardPlan | null = null;
  private sideways = false;
  private page = 0;
  private turnedAt = 0;

  constructor(
    private readonly game: Game,
    private readonly bgColor: number,
    lines: CardLine[],
    private readonly onDone: () => void,
  ) {
    this.lines = lines;
    this.root.addChild(this.bg);
    for (const l of lines) {
      if (l.portrait) {
        const s = new Sprite(textures.get(spriteName('professorFace')));
        s.scale.set(2);
        s.anchor.set(0.5, 0);
        this.items.push({ t: s, gap: l.gap ?? 8 });
        this.root.addChild(s);
        continue;
      }
      const t = new PixelText(l.text, {
        color: l.color ?? C.white,
        scale: l.scale ?? 1,
        outline: (l.scale ?? 1) > 1 ? '#120818' : null,
        shadow: (l.scale ?? 1) > 1 ? null : '#000000',
        glow: (l.scale ?? 1) > 1 ? 'self' : null,
        glowAlpha: 0.3,
        align: l.align ?? 'center',
        lineGap: LINE_GAP,
      }).setOrigin(0.5, 0);
      this.items.push({ t, gap: l.gap ?? 8 });
      this.root.addChild(t);
    }
    this.root.addChild(this.pageRoot, this.tap);
  }

  resize(w: number, h: number): void {
    this.bg.clear().rect(0, 0, w, h).fill(this.bgColor);
    if (isLandscape(w, h)) return this.showPages(planSidewaysCard(this.blocks(), w, h), true);
    const font = pixelFont();
    const faceH = textures.get(spriteName('professorFace')).height * 2;
    const plan = planUprightCard(uprightBlocks(this.lines, font.advance, font.cellH, faceH), w, h);
    if (plan.pages.length > 1) return this.showPages(plan, false);
    // It fits: the card's own texts, where they have always been.
    this.leavePages();
    for (const p of plan.pages[0]!) {
      const t = this.items[p.block]!.t;
      if (t instanceof PixelText) t.setStyle({ maxWidth: p.width });
      t.position.set(Math.round(p.x + p.width / 2), p.y);
    }
    this.tap.position.set(plan.tapX, plan.tapY);
  }

  /** The card's blocks measured as storyCardLayout.ts needs them sideways. */
  private blocks(): CardBlock[] {
    const font = pixelFont();
    return sidewaysBlocks(this.lines, font.advance, font.cellH, textures.get(spriteName('professorFace')).height * 2);
  }

  /** The card over pages: its own texts hidden, the page shown built from the plan. */
  private showPages(plan: CardPlan, sideways: boolean): void {
    for (const it of this.items) it.t.visible = false;
    // Laid out again (a resize, the phone turned): never past lines not yet read.
    this.page = pageAfterReplan(this.plan, this.page, plan);
    this.plan = plan;
    this.sideways = sideways;
    this.showPage();
  }

  /** On one page again (upright): the card's own texts, as they always were. */
  private leavePages(): void {
    if (!this.plan) return;
    this.plan = null;
    this.page = 0;
    for (const c of this.pageRoot.removeChildren()) c.destroy();
    for (const it of this.items) it.t.visible = true;
    this.tap.setText('TAP TO CONTINUE');
  }

  /**
   * Builds the page shown. Sideways a short block may be drawn smaller (sidewaysScale) and kept in
   * groups (sidewaysSpans), and a long text's lines are closer; upright every text is drawn as on
   * the card's one page, a long one cut between its lines.
   */
  private showPage(): void {
    const plan = this.plan!;
    for (const c of this.pageRoot.removeChildren()) c.destroy();
    const font = pixelFont();
    for (const p of plan.pages[this.page] ?? []) {
      const l = this.lines[p.block]!;
      if (l.portrait) {
        const s = new Sprite(textures.get(spriteName('professorFace')));
        s.scale.set(2);
        s.anchor.set(0.5, 0);
        s.position.set(Math.round(p.x + p.width / 2), p.y);
        this.pageRoot.addChild(s);
        continue;
      }
      const scale = p.lines || !this.sideways ? (l.scale ?? 1) : sidewaysScale(l, p.width, p.left, font.advance);
      const maxChars = Math.max(1, Math.floor(p.width / (font.advance * scale)));
      let content: string | Span[] = isLong(l) || !this.sideways ? l.text : sidewaysSpans(l, maxChars);
      let justifyLast = false;
      if (p.lines) {
        const cut = sliceSpans(spansOf(l.text), maxChars, p.lines.from, p.lines.count);
        content = cut.spans;
        justifyLast = cut.endsMid;
      }
      const t = new PixelText(content, {
        color: l.color ?? C.white,
        scale,
        outline: scale > 1 ? '#120818' : null,
        shadow: scale > 1 ? null : '#000000',
        glow: scale > 1 ? 'self' : null,
        glowAlpha: 0.3,
        align: l.align ?? 'center',
        lineGap: isLong(l) && this.sideways ? SIDEWAYS_LINE_GAP : LINE_GAP,
        maxWidth: p.width,
        justifyLast,
      }).setOrigin(0.5, 0);
      t.position.set(Math.round(p.x + p.width / 2), p.y);
      this.pageRoot.addChild(t);
    }
    const n = plan.pages.length;
    this.tap.setText(n > 1 ? `TAP TO CONTINUE ${this.page + 1}/${n}` : 'TAP TO CONTINUE');
    this.tap.position.set(plan.tapX, plan.tapY);
  }

  update(dt: number): void {
    this.time += dt;
    this.tap.visible = this.time > 0.8 && Math.floor(this.time * 2.5) % 2 === 0;
    const input = this.game.input;
    const taps = input.consumeTaps().length > 0;
    if (this.time > 0.6 && (taps || input.consumeContinue())) {
      // A card over pages: a tap turns the page first. The second tap of a double tap does
      // nothing, so it cannot close the card on a last page just turned to.
      if (this.plan && this.page > 0 && this.time - this.turnedAt < 0.25) return;
      if (this.plan && this.page < this.plan.pages.length - 1) {
        this.turnedAt = this.time;
        this.page++;
        this.showPage();
        this.game.audio.play('click');
        return;
      }
      this.onDone();
    }
  }
}
