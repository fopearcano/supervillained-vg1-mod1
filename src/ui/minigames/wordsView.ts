import { Container, Graphics } from 'pixi.js';
import { isLandscape } from '../../core/app/display';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { ButtonList, drawHighlight, type Button, type ButtonCursor } from './buttonList';
import { gridRows, letterSideways, rumourSideways, type LetterSideways, type Rect, type RumourSideways } from './sideways';
import { letterUpright, rumourUpright, WORDS_PAPER_TOP } from './wordsLayout';

/** The paper the word games write on, and the ink. */
const PAPER = 0xf0dcb0;
const INK = '#3a2410';
/** The answer from Rome: red ink, on the paper. */
const RED_INK = '#8a1a10';
/** Sideways, the answer's paper: its margin around the text. */
const ANSWER_PAD = 4;

/** What a word game's view gives its game (story/minigames/words.ts WordGame): its buttons, laid out for the screen. */
export type WordView = Container & {
  readonly buttons: readonly Button[];
  /** The screen's size: text widths are set here, not every frame (setStyle redraws the text). */
  layout(w: number, h: number): void;
};

/** One of the letter's buttons, as the game asks for it. */
export interface LetterRow {
  id: string;
  label: string;
  color: string;
}

/**
 * 5.4, the barons' letter (story/minigames/words.ts LetterGame): the writing table, the paper and
 * the buttons. Upright the paper takes the letter as it stands, or the answer from Rome in its
 * place, with the buttons in a column under it (wordsLayout.ts letterUpright); sideways the letter
 * stays on its paper on the left, and the buttons, or the answer on a paper of its own over its
 * two buttons, go in the right-hand column (sideways.ts letterSideways). Laid out by `build`
 * (when the letter or the phase changes, or the screen turns), painted by `draw`.
 */
export class LetterView extends Container {
  private readonly g = new Graphics();
  private readonly text = new PixelText('', { color: INK, lineGap: 4 });
  private readonly answer = new PixelText('', { color: RED_INK, lineGap: 4 });
  private readonly list = new ButtonList();
  /** Sideways (ui/minigames/sideways.ts), else null: upright. */
  private side: LetterSideways | null = null;
  private w = 216;
  private h = 400;
  /** The papers on the table: the letter's (or the answer's, upright), and sideways the answer's. */
  private papers: Rect[] = [];

  constructor() {
    super();
    this.addChild(this.g, this.text, this.answer, this.list);
  }

  get buttons(): readonly Button[] {
    return this.list.buttons;
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.side = isLandscape(w, h) ? letterSideways(w, h) : null;
    this.text.setStyle({ maxWidth: this.side ? this.side.textW : w - 32 });
    // Sideways the answer stands in the column, on its own paper: closer lines keep its buttons on the short screen.
    this.answer.setStyle(this.side ? { maxWidth: this.side.col.w - ANSWER_PAD * 2, lineGap: 2 } : { maxWidth: w - 32, lineGap: 4 });
  }

  /**
   * The letter `letter`, its answer (null while writing) and the buttons `rows`, top to bottom (the
   * last one, while writing, READ IT ALOUD AND SEND IT, a little apart).
   */
  build(rows: readonly LetterRow[], letter: string, answer: string | null): void {
    this.text.setText(letter);
    this.answer.setText(answer ?? '');
    this.answer.visible = answer !== null;
    this.list.clear();
    if (this.side) {
      this.buildSideways(this.side, rows, answer !== null);
      return;
    }
    // Upright the answer takes the letter's place on the paper.
    this.text.visible = answer === null;
    const made = rows.map((r) => {
      this.list.addRow(r.id, r.label, 0, r.color, this.w);
      return this.list.buttons[this.list.buttons.length - 1]!;
    });
    const textH = answer !== null ? this.answer.textHeight : this.text.textHeight;
    const L = letterUpright(this.w, this.h, textH, made.map((b) => b.h), answer === null);
    made.forEach((b, k) => this.list.place(b, L.rows[k]!, b.h));
    this.papers = [L.paper];
    this.text.position.set(L.textX, L.textY);
    this.answer.position.set(L.textX, L.textY);
  }

  /** Sideways: the buttons down the right-hand column, under the answer once it came. */
  private buildSideways(s: LetterSideways, rows: readonly LetterRow[], answered: boolean): void {
    const col = s.col;
    this.text.visible = true;
    this.text.position.set(s.textX, s.textY);
    this.papers = [s.paper];
    let y = col.y;
    if (answered) {
      const paper = { x: col.x, y, w: col.w, h: this.answer.textHeight + ANSWER_PAD * 2 };
      this.papers.push(paper);
      this.answer.position.set(col.x + ANSWER_PAD, y + ANSWER_PAD);
      y += paper.h + 8;
    }
    rows.forEach((r, k) => {
      if (!answered && k === rows.length - 1) y += 6;
      this.list.add(r.id, r.label, col.x, y, col.w, r.color, true);
      y += this.list.buttons[this.list.buttons.length - 1]!.h + 4;
    });
  }

  /** Paints the table, the papers, the buttons and the keyboard's highlight (texts and places come from `build`). */
  draw(cursor: ButtonCursor, time: number): void {
    const g = this.g;
    g.clear();
    g.rect(0, 0, this.w, this.h).fill(0x1a0e06);
    for (const p of this.papers) g.rect(p.x, p.y, p.w, p.h).fill(PAPER);
    for (const b of this.buttons) {
      g.rect(b.x, b.y, b.w, b.h).fill({ color: 0x000000, alpha: 0.65 });
      frameRect(g, b.x, b.y, b.w, b.h, hex(C.red));
    }
    drawHighlight(g, this.buttons, cursor, time);
  }
}

/**
 * 6.2, the rumour (story/minigames/words.ts RumourGame): the heading, the paper with the pieces
 * placed so far (as tall as its notes) and, under it, the pieces still to place: in a column
 * upright (wordsLayout.ts rumourUpright), two side by side sideways (sideways.ts rumourSideways).
 * A piece picked out of turn blinks red, and a red line takes the heading's place while it does.
 */
export class RumourView extends Container {
  private readonly g = new Graphics();
  private readonly head = new PixelText('', { color: C.yellow, shadow: '#000000', align: 'center', lineGap: 3 }).setOrigin(0.5, 0);
  /** In the heading's place while a piece picked out of turn blinks. */
  private readonly wrongLine = new PixelText('', { color: C.red, shadow: '#000000', align: 'center', lineGap: 3 }).setOrigin(0.5, 0);
  private readonly body = new PixelText('', { color: INK, lineGap: 2 });
  private readonly list = new ButtonList();
  /** Sideways (ui/minigames/sideways.ts), else null: upright. */
  private side: RumourSideways | null = null;
  private w = 216;
  private h = 400;
  /** The paper, as tall as its notes (the tests read it). */
  paper: Rect = { x: 8, y: WORDS_PAPER_TOP, w: 200, h: 16 };

  constructor() {
    super();
    this.wrongLine.visible = false;
    this.addChild(this.g, this.head, this.wrongLine, this.body, this.list);
  }

  get buttons(): readonly Button[] {
    return this.list.buttons;
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.side = isLandscape(w, h) ? rumourSideways(w, h) : null;
    // Wrapped to the screen (the heading is wider than a phone's 216 px).
    this.head.setStyle({ maxWidth: w - 16 });
    this.wrongLine.setStyle({ maxWidth: w - 16 });
    this.body.setStyle({ maxWidth: w - 32 });
  }

  /** The heading, the notes on the paper (`body`) and the pieces still to place, in the order they arrived. */
  build(heading: string, wrongLine: string, body: string, pieces: ReadonlyArray<{ id: string; label: string }>): void {
    this.head.setText(heading);
    this.wrongLine.setText(wrongLine);
    this.body.setText(body);
    this.list.clear();
    if (this.side) {
      this.placeSideways(this.side, pieces);
      return;
    }
    // Each piece made at its width (its label wraps there: that is its height), then placed.
    const made = pieces.map((p) => {
      this.list.add(p.id, p.label, 10, 0, this.w - 20);
      return this.list.buttons[this.list.buttons.length - 1]!;
    });
    const L = rumourUpright(this.w, this.h, this.body.textHeight, made.map((b) => b.h));
    made.forEach((b, k) => this.list.place(b, L.pieces[k]!, b.h));
    this.paper = L.paper;
    this.body.position.set(L.bodyX, L.bodyY);
    // Just above the paper.
    this.head.position.set(Math.round(this.w / 2), WORDS_PAPER_TOP - 2 - this.head.textHeight);
    this.wrongLine.position.set(Math.round(this.w / 2), WORDS_PAPER_TOP - 2 - this.wrongLine.textHeight);
  }

  /**
   * Sideways: the heading under the HUD, the paper as tall as its notes, then the pieces two side by
   * side in reading order (a row as tall as its taller piece).
   */
  private placeSideways(s: RumourSideways, pieces: ReadonlyArray<{ id: string; label: string }>): void {
    const made = pieces.map((p, k) => {
      const c = s.cols[k % s.cols.length]!;
      this.list.add(p.id, p.label, c.x, 0, c.w);
      return this.list.buttons[this.list.buttons.length - 1]!;
    });
    this.paper = { x: 8, y: s.paperTop, w: this.w - 16, h: this.body.textHeight + s.pad * 2 };
    const rows = gridRows(
      made.map((b) => b.h),
      s.cols.length,
      s.paperTop + this.body.textHeight + s.pad * 2 + s.gap + 2,
      s.gap,
    );
    made.forEach((b, k) => this.list.place(b, rows[k]!.y, rows[k]!.h));
    this.body.position.set(16, s.paperTop + s.pad);
    this.head.position.set(Math.round(this.w / 2), s.headY);
    this.wrongLine.position.set(Math.round(this.w / 2), s.headY);
  }

  /** Paints the board, the paper, the pieces and the keyboard's highlight; `wrong`: the piece picked out of turn, blinking red. */
  draw(cursor: ButtonCursor, time: number, wrong: string | null): void {
    const g = this.g;
    g.clear();
    g.rect(0, 0, this.w, this.h).fill(0x0e1420);
    const p = this.paper;
    g.rect(p.x, p.y, p.w, p.h).fill(PAPER);
    const blink = Math.floor(time * 6) % 2 === 0;
    for (const b of this.buttons) {
      const out = b.id === wrong;
      g.rect(b.x, b.y, b.w, b.h).fill(out ? { color: hex(C.red), alpha: blink ? 0.6 : 0.35 } : { color: 0x000000, alpha: 0.6 });
      frameRect(g, b.x, b.y, b.w, b.h, hex(C.red));
      frameRect(g, b.x + 1, b.y + 1, b.w - 1, b.h - 1, hex(out && blink ? C.red : C.yellow), 0.9);
    }
    drawHighlight(g, this.buttons, cursor, time);
    this.head.visible = wrong === null;
    this.wrongLine.visible = wrong !== null;
  }
}
