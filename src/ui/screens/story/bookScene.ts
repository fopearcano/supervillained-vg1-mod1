import type { Game } from '../../../core/app/game';
import { textures } from '../../../core/assets';
import { type SpriteKey, spriteName } from '../../../core/assets/manifest';
import { PixelText } from '../../../core/render/text/pixelText';
import type { Scene } from '../../../core/scene/scene';
import type { CampaignState } from '../../../systems/campaign/model';
import { C } from '../../widgets/retro';
import { Container, Graphics, Sprite } from 'pixi.js';

/** The Wonders Book: meters, values, marvels, things brought home, remembered lines. */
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
  private rows: BookRow[] = [];
  private pages: BookRow[][] = [];
  /** One text per row, built once per layout and reused for paging and drawing. */
  private texts = new Map<BookRow, PixelText>();
  private page = 0;
  private w = 216;
  private h = 400;
  private time = 0;

  constructor(
    private readonly game: Game,
    private readonly state: CampaignState,
    private readonly onClose: () => void,
  ) {
    this.root.addChild(this.bg, this.title, this.pageRoot, this.foot);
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
    section('SCRAPS OF THE LECTURE', s.book.shards, 'shard');
    section('REMEMBERED (IT MADE NO SENSE)', s.book.remembered, 'thought', 'NOTHING YET', (v) => `"${v.toUpperCase()}"`);
    this.rows = rows;
  }

  /** Splits rows into pages by their real (wrapped) height. */
  private paginate(): void {
    this.pages = [];
    const avail = this.h - 70;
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
    this.page = Math.min(this.page, this.pages.length - 1);
  }

  private textFor(r: BookRow): PixelText {
    let t = this.texts.get(r);
    if (!t) {
      t = new PixelText(r.text, { color: r.head ? '#8a2a10' : '#3a2410', maxWidth: this.w - (r.icon ? 40 : 24), lineGap: 2 });
      this.texts.set(r, t);
    }
    return t;
  }

  private rowHeight(r: BookRow): number {
    if (!r.text) return 6;
    return Math.max(r.icon ? 12 : 0, this.textFor(r).textHeight) + 4;
  }

  exit(): void {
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
    let y = 40;
    for (const r of this.pages[this.page] ?? []) {
      if (!r.text) {
        y += 6;
        continue;
      }
      const t = this.textFor(r);
      let x = 12;
      if (r.icon) {
        const icon = new Sprite(textures.get(spriteName(r.icon)));
        icon.anchor.set(0.5);
        icon.position.set(18, y + 4);
        this.pageRoot.addChild(icon);
        x = 28;
      }
      t.position.set(x, y);
      this.pageRoot.addChild(t);
      y += this.rowHeight(r);
    }
    this.foot.setText(`PAGE ${this.page + 1}/${this.pages.length}  TAP: NEXT`);
  }

  resize(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.bg.clear().rect(0, 0, w, h).fill(0x1a0e06);
    this.bg.rect(4, 4, w - 8, h - 8).fill(0xf0dcb0);
    this.bg.rect(4, 4, w - 8, 2).fill(0xc8a060);
    this.title.position.set(Math.round(w / 2), 10);
    this.foot.position.set(Math.round(w / 2), h - 18);
    this.clearTexts();
    this.build();
    this.paginate();
    this.show();
  }

  /** Android Back: closes the book. */
  back(): void {
    this.onClose();
  }

  update(dt: number): void {
    this.time += dt;
    const input = this.game.input;
    if (input.consume('menu') || input.consume('back')) {
      this.onClose();
      return;
    }
    const tap = input.consumeTaps().length > 0 || input.consumeContinue() || input.consume('down') || input.consume('right');
    if (this.time > 0.3 && tap) {
      if (this.page < this.pages.length - 1) {
        this.page++;
        this.show();
        this.game.audio.play('click');
      } else this.onClose();
    }
  }
}
