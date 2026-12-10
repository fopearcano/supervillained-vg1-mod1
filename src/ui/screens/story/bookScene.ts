import { isLandscape } from '../../../core/app/display';
import type { Game } from '../../../core/app/game';
import { textures } from '../../../core/assets';
import { type SpriteKey, spriteName } from '../../../core/assets/manifest';
import { PixelText } from '../../../core/render/text/pixelText';
import type { Scene } from '../../../core/scene/scene';
import { KIT_PIECES } from '../../../systems/campaign/kit';
import type { CampaignState } from '../../../systems/campaign/model';
import { BandPage, PaperButton } from '../../story/band/bandPage';
import { C } from '../../widgets/retro';
import { Container, Graphics, Sprite } from 'pixi.js';

/**
 * The Wonders Book: meters, values, marvels, things brought home, the knight's lessons and kit, the
 * treats, remembered lines, and last the One-Dog Band's page (ui/story/band/bandPage.ts: its own taps and keys; BAND > jumps to it).
 */
interface BookRow {
  text: string;
  head?: boolean;
  icon?: SpriteKey;
}

export class BookScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  private readonly bg = new Graphics();
  private readonly title = new PixelText('WONDERS BOOK', { color: C.yellow, scale: 2, outline: '#3a2410', glow: 'self', glowAlpha: 0.25 }).setOrigin(0.5, 0);
  private readonly pageRoot = new Container();
  private readonly foot = new PixelText('', { color: '#6a4a20' }).setOrigin(0.5, 0);
  /** The band's page, the last one (a spread of its own sideways). */
  private readonly band: BandPage;
  /** Straight to the band's page, from any other. */
  private readonly bandTab = new PaperButton('BAND >');
  private rows: BookRow[] = [];
  private pages: BookRow[][] = [];
  /** One text per row, built once per layout and reused for paging and drawing. */
  private texts = new Map<BookRow, PixelText>();
  private page = 0;
  private w = 216;
  private h = 400;
  private time = 0;
  /**
   * Held sideways: an open book, two pages side by side (each a column of rows, `pages` holding the
   * columns and `page` the spread shown).
   */
  private wide = false;
  /** The page count at the last layout (turning the phone on the band's page keeps it there). */
  private lastSpreads = 0;

  constructor(
    private readonly game: Game,
    private readonly state: CampaignState,
    private readonly onClose: () => void,
  ) {
    this.band = new BandPage(game, state.band);
    this.root.addChild(this.bg, this.title, this.pageRoot, this.foot, this.band, this.bandTab);
  }

  private build(): void {
    const s = this.state;
    const rows: BookRow[] = [];
    const section = (head: string, list: string[], icon: SpriteKey, empty = 'NONE YET', fmt = (v: string) => v.toUpperCase()) => {
      rows.push({ text: head, head: true });
      if (!list.length) rows.push({ text: empty });
      for (const v of list) rows.push({ text: fmt(v), icon });
      rows.push({ text: '' });
    };
    rows.push({ text: 'THE METERS', head: true });
    rows.push({ text: `SENTIMENT ${s.meters.sentiment}`, icon: 'tear' });
    rows.push({ text: `SUPERVILLAINED ${s.meters.supervillained}${s.meters.supervillained >= 100 ? ' (FULL)' : ''}`, icon: 'tri' });
    rows.push({ text: `GRACE ${s.meters.grace}`, icon: 'cross' });
    rows.push({ text: `STANDING ${s.meters.standing}`, icon: 'coin' });
    rows.push({ text: '' });
    section('AT HOME (BROUGHT BACK)', s.book.items, 'relic', 'NOTHING YET');
    section('MARVELS SEEN', s.book.marvels, 'sparkle');
    section('VALUES LEARNED', s.book.values, 'cross');
    section("THE KNIGHT'S LESSONS", s.book.shards, 'shard');
    // The knight's kit (systems/campaign/kit.ts): each piece found, drawn, with its line.
    rows.push({ text: `THE KNIGHT'S KIT ${s.kit.found.length}/${KIT_PIECES.length}`, head: true });
    if (!s.kit.found.length) rows.push({ text: 'NONE YET. A DOG FINDS THINGS BY THE NOSE, OFF THE PATH' });
    for (const k of KIT_PIECES) if (s.kit.found.includes(k.id)) rows.push({ text: `${k.name}. ${k.line}`, icon: k.sprite });
    rows.push({ text: '' });
    // What the treats came to (systems/campaign/belly.ts).
    rows.push({ text: 'TREATS', head: true });
    rows.push({ text: `EATEN ${s.belly.treats}`, icon: 'treat' });
    rows.push({ text: `POOPS ${s.belly.poops}`, icon: 'poop' });
    rows.push({ text: `BULLIES BARKED OFF THEM ${s.belly.shooed}`, icon: 'barkIcon' });
    rows.push({ text: '' });
    section('REMEMBERED (IT MADE NO SENSE)', s.book.remembered, 'thought', 'NOTHING YET', (v) => `"${v.toUpperCase()}"`);
    this.rows = rows;
  }

  /** Pages turned by a tap: the pages, or sideways the spreads of two; and the band's page. */
  private get spreads(): number {
    return (this.wide ? Math.ceil(this.pages.length / 2) : this.pages.length) + 1;
  }

  /** The band's page is showing (the last). */
  private get onBand(): boolean {
    return this.page === this.spreads - 1;
  }

  /** Width of a sideways page's text (from its left margin to its right one). */
  private get columnWidth(): number {
    return Math.round(this.w / 2) - 24;
  }

  /** Splits rows into pages by their real (wrapped) height. */
  private paginate(): void {
    this.pages = [];
    const avail = this.wide ? this.h - 54 : this.h - 70;
    let cur: BookRow[] = [];
    let used = 0;
    for (const r of this.rows) {
      const hgt = this.rowHeight(r);
      if (used + hgt > avail && cur.length) {
        // Never leave a heading alone at the bottom of a page.
        const carry = cur[cur.length - 1]!.head ? [cur.pop()!] : [];
        this.pages.push(cur);
        cur = carry;
        used = carry.reduce((a, c) => a + this.rowHeight(c), 0);
        if (!r.text) continue;
      }
      cur.push(r);
      used += hgt;
    }
    if (cur.length) this.pages.push(cur);
    this.page = Math.min(this.page, this.spreads - 1);
  }

  private textFor(r: BookRow): PixelText {
    let t = this.texts.get(r);
    if (!t) {
      const maxWidth = this.wide ? this.columnWidth - (r.icon ? 16 : 0) : this.w - (r.icon ? 40 : 24);
      t = new PixelText(r.text, { color: r.head ? '#8a2a10' : '#3a2410', maxWidth, lineGap: 2 });
      this.texts.set(r, t);
    }
    return t;
  }

  private rowHeight(r: BookRow): number {
    if (!r.text) return 6;
    return Math.max(r.icon ? 12 : 0, this.textFor(r).textHeight) + 4;
  }

  exit(): void {
    // Leaving the Book stops the band's loop, scheduled notes and all.
    this.band.stop();
    this.clearTexts();
  }

  private clearTexts(): void {
    this.pageRoot.removeChildren();
    for (const t of this.texts.values()) t.destroy();
    this.texts.clear();
  }

  private show(): void {
    // Texts are owned by `texts`; icons are made per page.
    for (const c of this.pageRoot.removeChildren()) if (!(c instanceof PixelText)) c.destroy();
    const band = this.onBand;
    // Off the band's page (turned back, or a resize that moved the reader) the loop stops: it is
    // only played, and heard, while it shows.
    if (!band) this.band.stop();
    this.band.visible = band;
    this.bandTab.visible = !band;
    this.foot.visible = !band;
    if (band) return;
    if (this.wide) {
      this.showRows(this.pages[this.page * 2], 0, 32);
      this.showRows(this.pages[this.page * 2 + 1], Math.round(this.w / 2), 32);
    } else this.showRows(this.pages[this.page], 0, 40);
    this.foot.setText(`${this.page + 1}/${this.spreads}  TAP: NEXT`);
  }

  /** One page's rows, from (x0, top): the page's left edge (its text 12 px in) and its first row. */
  private showRows(rows: BookRow[] | undefined, x0: number, top: number): void {
    let y = top;
    for (const r of rows ?? []) {
      if (!r.text) {
        y += 6;
        continue;
      }
      const t = this.textFor(r);
      let x = x0 + 12;
      if (r.icon) {
        const icon = new Sprite(textures.get(spriteName(r.icon)));
        icon.anchor.set(0.5);
        icon.position.set(x0 + 18, y + 4);
        this.pageRoot.addChild(icon);
        x = x0 + 28;
      }
      t.position.set(x, y);
      this.pageRoot.addChild(t);
      y += this.rowHeight(r);
    }
  }

  resize(w: number, h: number): void {
    // The reader's place: the first row shown, by its place in the book (a page upright, a spread of
    // two sideways, cut at other heights), so turning the phone keeps it on screen.
    const shown = (this.wide ? this.pages[this.page * 2] : this.pages[this.page])?.[0];
    const anchor = shown ? Math.max(0, this.rows.indexOf(shown)) : 0;
    // Read before the pages are cut again (paginate clamps the page to the new count).
    const onBand = this.lastSpreads > 0 && this.onBand;
    this.w = w;
    this.h = h;
    this.wide = isLandscape(w, h);
    this.bg.clear().rect(0, 0, w, h).fill(0x1a0e06);
    this.bg.rect(4, 4, w - 8, h - 8).fill(0xf0dcb0);
    this.bg.rect(4, 4, w - 8, 2).fill(0xc8a060);
    if (this.wide) {
      // An open book: the fold between its two pages, under the title, above the foot.
      const fx = Math.round(w / 2);
      this.bg.rect(fx - 4, 28, 8, h - 52).fill({ color: 0xc8a060, alpha: 0.3 });
      this.bg.rect(fx - 1, 28, 2, h - 52).fill({ color: 0xa07840, alpha: 0.7 });
      this.title.position.set(fx, 8);
      this.foot.setOrigin(0.5, 0).position.set(fx, h - 16);
      this.bandTab.position.set(w - 12 - this.bandTab.w, h - 22);
    } else {
      this.title.position.set(Math.round(w / 2), 10);
      // The page count on the left, the band's tab on the right.
      this.foot.setOrigin(0, 0).position.set(10, h - 18);
      this.bandTab.position.set(w - 8 - this.bandTab.w, h - 22);
    }
    this.band.layout(w, h, this.wide);
    this.clearTexts();
    this.build();
    this.paginate();
    // On the band's page it stays there; otherwise the reader's place is kept.
    const k = this.pages.findIndex((p) => p.some((r) => this.rows.indexOf(r) >= anchor));
    this.page = onBand ? this.spreads - 1 : k < 0 ? 0 : this.wide ? Math.floor(k / 2) : k;
    this.lastSpreads = this.spreads;
    this.show();
  }

  /** Android Back: closes the book. */
  back(): void {
    this.onClose();
  }

  private turn(to: number): void {
    this.page = to;
    this.show();
    this.game.audio.play('click');
  }

  update(dt: number): void {
    this.time += dt;
    const input = this.game.input;
    if (input.consume('menu') || input.consume('back')) {
      this.onClose();
      return;
    }
    if (this.onBand) {
      // The band's page reads its own taps and keys: a pad never turns the page.
      const a = this.band.update(dt, input);
      if (a === 'prev') this.turn(this.page - 1);
      else if (a === 'close') this.onClose();
      return;
    }
    const taps = input.consumeTaps();
    if (this.time > 0.3 && taps.some((t) => this.bandTab.contains(t.x, t.y))) return this.turn(this.spreads - 1);
    if (input.consume('left') || input.consume('up')) {
      if (this.page > 0) this.turn(this.page - 1);
      return;
    }
    const tap = taps.length > 0 || input.consumeContinue() || input.consume('down') || input.consume('right');
    if (this.time > 0.3 && tap) this.turn(this.page + 1);
  }
}
