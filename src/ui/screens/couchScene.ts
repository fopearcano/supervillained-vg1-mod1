import { Container, Graphics } from 'pixi.js';
import { CHAPTERS } from '../../content/campaign/chapters';
import { loadCampaign } from '../../core/state/campaignSave';
import { type MeterKey } from '../../systems/campaign/model';
import { formatPlayTime, formatSavedAt } from '../text/format';
import { progressSummary, type ProgressSummary } from '../../systems/campaign/progression';
import { COUCH as K } from '../../config';
import { isLandscape } from '../../core/app/display';
import type { Game } from '../../core/app/game';
import type { Scene } from '../../core/scene/scene';
import { bestFor, type LevelRecord } from '../../core/state/records';
import { LEVELS } from '../../content/levels';
import { formatScore, formatTime } from '../../systems/greenZone/scoring';
import { BoldText, CardButton, drawPaperCard, FADED, INK, textH, textW } from '../widgets/paperCard';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';

const ORANGE_INK = '#b85a00';
const METERS: Array<{ key: MeterKey; label: string; color: number }> = [
  { key: 'sentiment', label: 'SENTIMENT', color: 0x3a9ee0 },
  { key: 'supervillained', label: 'SUPERVILLAINED', color: 0xe02030 },
  { key: 'grace', label: 'GRACE', color: 0xe0a800 },
  { key: 'standing', label: 'STANDING', color: 0x2e9e4a },
];
const DONE = 0x2e9e4a;
const PART = 0xff9a1f;
/** Sideways: a column this wide holds a meter's label, bar and value on one row, and two counts a row. */
const SIDEWAYS_ROOMY_COLUMN = 176;

/**
 * COUCH (title page): Zampanò's "account", a floating paper card with everything the saved
 * story holds: the next scene, the scenes done (per level), the ending once it is finished, the
 * four meters, the Wonders Book, coins, the costume, the Green Zone best, the play time and
 * when it was saved. Read-only; closes with CLOSE, a tap outside it, a continue key (Enter, Space,
 * J) or back.
 */
export class CouchScene implements Scene {
  readonly root = new Container();
  /** The title keeps animating behind the card (it ignores input while covered). */
  readonly pausesBelow = false;
  private readonly dim = new Graphics();
  private readonly card = new Graphics();
  private readonly body = new Container();
  private readonly gfx = new Graphics();
  private readonly closeButton = new CardButton('CLOSE', ORANGE_INK);
  private readonly s: ProgressSummary;
  private readonly best: LevelRecord | null;
  private w = 216;
  private h = 400;
  private time = 0;
  private cardRect = { x: 0, y: 0, w: 0, h: 0 };
  private closeRect = { x: 0, y: 0, w: 0, h: 0 };

  constructor(
    private readonly game: Game,
    private readonly onClose: () => void,
  ) {
    this.s = progressSummary(loadCampaign(), CHAPTERS);
    this.best = bestFor(LEVELS[0]!.id);
    this.root.addChild(this.dim, this.card, this.body);
  }

  resize(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.dim.clear().rect(0, 0, w, h).fill({ color: 0x000000, alpha: K.DIM });
    this.layout();
  }

  /** Builds the card's contents for this width (cheap: a few dozen small texts). */
  private layout(): void {
    if (isLandscape(this.w, this.h)) return this.layoutSideways();
    const { w, h, s } = this;
    for (const c of this.body.removeChildren()) if (c !== this.gfx && c !== this.closeButton) c.destroy({ children: true });
    const g = this.gfx.clear();
    this.body.addChild(g);
    const cw = Math.min(w - 12, K.CARD_WIDTH);
    const pad = 10;
    const inner = cw - pad * 2;
    let y = 0;
    const add = <T extends Container>(o: T, x: number, gap: number): T => {
      o.position.set(pad + x, y);
      this.body.addChild(o);
      y += Math.round(textH(o)) + gap;
      return o;
    };
    const text = (t: string, color = INK, maxWidth = 0) => new PixelText(t, { color, maxWidth, lineGap: 3 });
    const right = (t: string, color = INK) => {
      const p = text(t, color);
      p.position.set(pad + inner - Math.round(p.textWidth), y);
      this.body.addChild(p);
    };
    const rule = (gapBefore: number, gapAfter: number) => {
      y += gapBefore;
      g.rect(pad, y, inner, 1).fill({ color: hex(INK), alpha: 0.6 });
      y += 1 + gapAfter;
    };

    const heading = new BoldText('COUCH', ORANGE_INK, 2);
    add(heading, Math.round((inner - textW(heading)) / 2), 5);
    const sub = text(s.started ? "ZAMPANO'S SAVED STORY" : 'NO STORY SAVED YET', FADED);
    add(sub, Math.round((inner - sub.textWidth) / 2), 2);
    rule(4, 6);

    // The story: where Continue goes, or the ending.
    if (s.next) {
      add(new BoldText(s.started ? 'NEXT' : 'FIRST', INK), 0, 3);
      add(text(`LEVEL ${s.next.level}: ${s.next.id} ${s.next.title.toUpperCase()}`, INK, inner - 8), 8, 6);
    } else {
      add(new BoldText('THE STORY IS FINISHED', INK), 0, 3);
      add(text(`ENDING: ${s.ending === 'knight' ? 'THE KNIGHT' : 'THE WITNESS'}`, INK), 8, 6);
    }
    const pct = s.total ? Math.round((s.done * 100) / s.total) : 0;
    add(new BoldText('SCENES', INK), 0, -8);
    right(`${s.done} / ${s.total}  ${pct}%`);
    y += 12;
    // One cell per level, filled with its share of scenes done.
    const gap = 2;
    const cellW = Math.floor((inner - gap * (s.levels.length - 1)) / s.levels.length);
    const cellH = 14;
    const rowX = pad + Math.floor((inner - (cellW * s.levels.length + gap * (s.levels.length - 1))) / 2);
    s.levels.forEach((l, k) => {
      const x = rowX + k * (cellW + gap);
      const f = l.total ? l.done / l.total : 0;
      if (f > 0) {
        const fh = Math.max(1, Math.round((cellH - 2) * f));
        g.rect(x + 1, y + cellH - 1 - fh, cellW - 2, fh).fill({ color: f >= 1 ? DONE : PART, alpha: f >= 1 ? 0.85 : 0.7 });
      }
      frameRect(g, x, y, cellW, cellH, hex(INK), 0.8);
      const n = text(String(l.number), f >= 1 ? '#ffffff' : INK);
      n.position.set(x + Math.round((cellW - n.textWidth) / 2), y + 4);
      this.body.addChild(n);
    });
    y += cellH;
    rule(7, 6);

    // The meters: the label, a bar between it and the value (narrower on narrow screens).
    const labelW = Math.max(...METERS.map((m) => m.label.length)) * 8 + 4;
    const valueW = 30;
    const barW = Math.max(16, Math.min(K.BAR_WIDTH, inner - labelW - valueW));
    for (const m of METERS) {
      const v = Math.round(s.meters[m.key]);
      const label = text(m.label);
      label.position.set(pad, y);
      this.body.addChild(label);
      const bx = pad + inner - valueW - barW;
      g.rect(bx, y + 1, barW, 6).fill({ color: hex(INK), alpha: 0.15 });
      g.rect(bx, y + 1, Math.round((barW * Math.max(0, Math.min(100, v))) / 100), 6).fill({ color: m.color });
      frameRect(g, bx, y + 1, barW, 6, hex(INK), 0.5);
      right(String(v));
      y += 11;
    }
    rule(2, 6);

    // The book and the rest, two columns.
    const half = Math.floor(inner / 2) + 4;
    const pair = (a: [string, string], b: [string, string] | null) => {
      const l1 = text(a[0], FADED);
      l1.position.set(pad, y);
      const v1 = text(a[1]);
      v1.position.set(pad + half - 8 - Math.round(v1.textWidth), y);
      this.body.addChild(l1, v1);
      if (b) {
        const l2 = text(b[0], FADED);
        l2.position.set(pad + half, y);
        this.body.addChild(l2);
        right(b[1]);
      }
      y += 11;
    };
    const row = (label: string, value: string) => {
      add(text(label, FADED), 0, -8);
      right(value);
      y += 11;
    };
    pair(['VALUES', String(s.values)], ['MARVELS', String(s.marvels)]);
    pair(['THINGS', String(s.items)], ['LESSONS', String(s.shards)]);
    pair(['COINS', String(s.coins)], null);
    row('COSTUME', s.costume === 'knight' ? 'ARMOUR' : s.costume === 'mail' ? 'MAIL' : 'NONE');
    y += 2;
    add(new BoldText('GREEN ZONE BEST', INK), 0, 4);
    if (this.best) {
      pair(['SCORE', formatScore(this.best.score)], ['STARS', String(Math.round(this.best.stars))]);
      pair(['TIME', formatTime(this.best.time)], null);
    } else add(text('NOT WALKED YET', FADED), 8, 2);
    rule(3, 6);

    row('PLAY TIME', formatPlayTime(s.playTime));
    row('SAVED', formatSavedAt(s.savedAt));
    y += 3;

    // CLOSE.
    const bx = Math.round((cw - this.closeButton.captionWidth - 16) / 2);
    const { w: bw, h: bh } = this.closeButton.place(bx, y, C.orange, ORANGE_INK);
    this.body.addChild(this.closeButton);
    y += bh;

    const cardH = y + pad * 2;
    const cx = Math.round((w - cw) / 2);
    const cy = Math.max(4, Math.round((h - cardH) / 2));
    this.cardRect = { x: cx, y: cy, w: cw, h: cardH };
    this.closeRect = { x: cx + bx, y: cy + pad + y - bh, w: bw, h: bh };
    this.body.position.set(cx, cy + pad);
    drawPaperCard(this.card, cx, cy, cw, cardH, C.orange, ORANGE_INK);
  }

  /**
   * Sideways: the card twice as wide, COUCH and its subtitle on one row, then two columns: the
   * story (next scene, scenes per level, the meters) on the left, the counts, the Green Zone best,
   * the play time and CLOSE on the right. In a narrow view (a tablet) the columns are narrower:
   * every count on its own row, the meters' bars under their names.
   */
  private layoutSideways(): void {
    const { w, h, s } = this;
    for (const c of this.body.removeChildren()) if (c !== this.gfx && c !== this.closeButton) c.destroy({ children: true });
    const g = this.gfx.clear();
    this.body.addChild(g);
    let cw = Math.min(w - 12, K.CARD_WIDTH * 2 + 12);
    let pad = 10;
    let gutter = 14;
    let colW = Math.floor((cw - pad * 2 - gutter) / 2);
    const roomy = colW >= SIDEWAYS_ROOMY_COLUMN;
    if (!roomy) {
      cw = Math.min(w - 8, K.CARD_WIDTH * 2 + 12);
      pad = 6;
      gutter = 12;
      colW = Math.floor((cw - pad * 2 - gutter) / 2);
    }
    const inner = cw - pad * 2;
    const pitch = roomy ? 11 : 10;
    const text = (t: string, color = INK, maxWidth = 0) => new PixelText(t, { color, maxWidth, lineGap: 3 });
    const put = <T extends Container>(o: T, x: number, y: number): T => {
      o.position.set(pad + x, y);
      this.body.addChild(o);
      return o;
    };
    /** Right-aligned at `right` (px from the body's left padding). */
    const putRight = (t: string, right: number, y: number, color = INK) => {
      const p = text(t, color);
      return put(p, right - Math.round(p.textWidth), y);
    };
    const rule = (x: number, y: number, width: number) => g.rect(pad + x, y, width, 1).fill({ color: hex(INK), alpha: 0.6 });

    // COUCH and its subtitle on one row, a rule under them across the card.
    const heading = put(new BoldText('COUCH', ORANGE_INK, 2), 0, 0);
    const sub = text(s.started ? "ZAMPANO'S SAVED STORY" : 'NO STORY SAVED YET', FADED);
    put(sub, inner - Math.round(sub.textWidth), Math.round(textH(heading)) - 8);
    let top = Math.round(textH(heading)) + 4;
    rule(0, top, inner);
    top += 7;

    // The left column: the story.
    let y = top;
    if (s.next) {
      y += Math.round(textH(put(new BoldText(s.started ? 'NEXT' : 'FIRST', INK), 0, y))) + 3;
      y += Math.round(put(text(`LEVEL ${s.next.level}: ${s.next.id} ${s.next.title.toUpperCase()}`, INK, colW - 8), 8, y).textHeight) + 6;
    } else {
      y += Math.round(textH(put(new BoldText('THE STORY IS FINISHED', INK, 1, colW), 0, y))) + 3;
      y += Math.round(put(text(`ENDING: ${s.ending === 'knight' ? 'THE KNIGHT' : 'THE WITNESS'}`, INK, colW - 8), 8, y).textHeight) + 6;
    }
    const pct = s.total ? Math.round((s.done * 100) / s.total) : 0;
    put(new BoldText('SCENES', INK), 0, y);
    putRight(`${s.done} / ${s.total}  ${pct}%`, colW, y);
    y += 12;
    const gap = 2;
    const cellW = Math.floor((colW - gap * (s.levels.length - 1)) / s.levels.length);
    const cellH = 14;
    const rowX = pad + Math.floor((colW - (cellW * s.levels.length + gap * (s.levels.length - 1))) / 2);
    s.levels.forEach((l, k) => {
      const x = rowX + k * (cellW + gap);
      const f = l.total ? l.done / l.total : 0;
      if (f > 0) {
        const fh = Math.max(1, Math.round((cellH - 2) * f));
        g.rect(x + 1, y + cellH - 1 - fh, cellW - 2, fh).fill({ color: f >= 1 ? DONE : PART, alpha: f >= 1 ? 0.85 : 0.7 });
      }
      frameRect(g, x, y, cellW, cellH, hex(INK), 0.8);
      const n = text(String(l.number), f >= 1 ? '#ffffff' : INK);
      n.position.set(x + Math.round((cellW - n.textWidth) / 2), y + 4);
      this.body.addChild(n);
    });
    y += cellH + 7;
    rule(0, y, colW);
    y += 7;
    // The meters: label, bar, value on a row; in a narrow column the bar under them.
    const labelW = Math.max(...METERS.map((m) => m.label.length)) * 8 + 4;
    const valueW = 30;
    const barW = Math.min(K.BAR_WIDTH, colW - labelW - valueW);
    for (const m of METERS) {
      const v = Math.round(s.meters[m.key]);
      put(text(m.label), 0, y);
      putRight(String(v), colW, y);
      const [bx, by, bw, bh] = roomy ? [pad + colW - valueW - barW, y + 1, barW, 6] : [pad, y + 9, colW, 3];
      g.rect(bx, by, bw, bh).fill({ color: hex(INK), alpha: 0.15 });
      g.rect(bx, by, Math.round((bw * Math.max(0, Math.min(100, v))) / 100), bh).fill({ color: m.color });
      if (roomy) frameRect(g, bx, by, bw, bh, hex(INK), 0.5);
      y += roomy ? 11 : 14;
    }
    const leftBottom = y - (roomy ? 3 : 2);

    // The right column: the book and the rest, two counts a row when they fit.
    const x0 = colW + gutter;
    y = top;
    const half = Math.floor(colW / 2) + 4;
    const row = (label: string, value: string) => {
      put(text(label, FADED), x0, y);
      putRight(value, x0 + colW, y);
      y += pitch;
    };
    const pair = (a: [string, string], b: [string, string] | null) => {
      if (!roomy) {
        row(...a);
        if (b) row(...b);
        return;
      }
      put(text(a[0], FADED), x0, y);
      putRight(a[1], x0 + half - 8, y);
      if (b) {
        put(text(b[0], FADED), x0 + half, y);
        putRight(b[1], x0 + colW, y);
      }
      y += pitch;
    };
    pair(['VALUES', String(s.values)], ['MARVELS', String(s.marvels)]);
    pair(['THINGS', String(s.items)], ['LESSONS', String(s.shards)]);
    pair(['COINS', String(s.coins)], null);
    row('COSTUME', s.costume === 'knight' ? 'ARMOUR' : s.costume === 'mail' ? 'MAIL' : 'NONE');
    y += 2;
    y += Math.round(textH(put(new BoldText('GREEN ZONE BEST', INK), x0, y))) + 4;
    if (this.best) {
      pair(['SCORE', formatScore(this.best.score)], ['STARS', String(Math.round(this.best.stars))]);
      pair(['TIME', formatTime(this.best.time)], null);
    } else {
      put(text('NOT WALKED YET', FADED), x0 + 8, y);
      y += pitch;
    }
    y += 2;
    rule(x0, y, colW);
    y += 6;
    row('PLAY TIME', formatPlayTime(s.playTime));
    row('SAVED', formatSavedAt(s.savedAt));

    // CLOSE at the foot of the right column, level with the end of the left one if that is lower.
    const bw = Math.round(this.closeButton.captionWidth) + 16;
    const bx = pad + x0 + Math.round((colW - bw) / 2);
    const by = Math.max(y + 2, leftBottom - 15);
    const { h: bh } = this.closeButton.place(bx, by, C.orange, ORANGE_INK);
    this.body.addChild(this.closeButton);

    const cardH = Math.max(leftBottom, by + bh) + pad * 2;
    const cx = Math.round((w - cw) / 2);
    const cy = Math.max(4, Math.round((h - cardH) / 2));
    this.cardRect = { x: cx, y: cy, w: cw, h: cardH };
    this.closeRect = { x: cx + bx, y: cy + pad + by, w: bw, h: bh };
    this.body.position.set(cx, cy + pad);
    drawPaperCard(this.card, cx, cy, cw, cardH, C.orange, ORANGE_INK);
  }

  /** Android Back: closes the card, as Escape does. */
  back(): void {
    this.close();
  }

  update(dt: number): void {
    this.time += dt;
    const input = this.game.input;
    if (input.consume('back')) return this.close();
    if (this.time < 0.25) return;
    if (input.consumeContinue()) return this.close();
    const r = this.cardRect;
    const c = this.closeRect;
    for (const t of input.consumeTaps()) {
      const outside = t.x < r.x || t.x > r.x + r.w || t.y < r.y || t.y > r.y + r.h;
      const onClose = t.x >= c.x - 6 && t.x <= c.x + c.w + 6 && t.y >= c.y - 5 && t.y <= c.y + c.h + 5;
      if (outside || onClose) return this.close();
    }
  }

  private closed = false;
  private close(): void {
    if (this.closed) return;
    this.closed = true;
    this.game.audio.play('click');
    this.onClose();
  }
}
