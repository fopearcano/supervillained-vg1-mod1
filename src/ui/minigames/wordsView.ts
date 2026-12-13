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
 * two buttons, go in the right-hand column (sideways.ts letterSideways), or, where the answer and
 * its buttons would run off a short screen (a 16:10 tablet, 320 x 198), across the table in the
 * letter's place, as upright. Laid out by `build` (when the letter or the phase changes, or the
 * screen turns), painted by `draw`.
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
    // Sideways the answer is set to its width by `build` (in the column, or across a short screen),
    // in closer lines that keep its buttons on the screen.
    if (!this.side) this.answer.setStyle({ maxWidth: w - 32, lineGap: 4 });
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

  /**
   * Sideways: the buttons down the right-hand column; once the answer came, the answer on a paper
   * of its own there over its buttons, or across the table in the letter's place where the last
   * button would end off the screen (the answer is set to each width here: `build` runs only when
   * the phase changes or the screen turns).
   */
  private buildSideways(s: LetterSideways, rows: readonly LetterRow[], answered: boolean): void {
    const col = s.col;
    this.text.visible = true;
    this.text.position.set(s.textX, s.textY);
    this.papers = [s.paper];
    if (answered) {
      this.answer.setStyle({ maxWidth: col.w - ANSWER_PAD * 2, lineGap: 2 });
      if (this.placeAnswer(rows, col.x, col.y, col.w)) return;
      this.list.clear();
      this.text.visible = false;
      this.papers = [];
      this.answer.setStyle({ maxWidth: this.w - 16 - ANSWER_PAD * 2, lineGap: 2 });
      this.placeAnswer(rows, 8, col.y, this.w - 16);
      return;
    }
    let y = col.y;
    rows.forEach((r, k) => {
      if (k === rows.length - 1) y += 6;
      this.list.add(r.id, r.label, col.x, y, col.w, r.color, true);
      y += this.list.buttons[this.list.buttons.length - 1]!.h + 4;
    });
  }

  /** The answer on a paper `w` wide at x, y, its buttons 8 px under it: whether the last ends 4 px above the bottom or higher. */
  private placeAnswer(rows: readonly LetterRow[], x: number, y: number, w: number): boolean {
    const paper = { x, y, w, h: this.answer.textHeight + ANSWER_PAD * 2 };
    this.papers.push(paper);
    this.answer.position.set(x + ANSWER_PAD, y + ANSWER_PAD);
    let by = y + paper.h + 8;
    for (const r of rows) {
      this.list.add(r.id, r.label, x, by, w, r.color, true);
      by += this.list.buttons[this.list.buttons.length - 1]!.h + 4;
    }
    return by - 4 <= this.h - 4;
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
 * Once the offer is whole the heading goes: the end's banner stands in its place.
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
  /** Where the notes' first line starts (the end's banner stands above it: RumourGame.bannerTop). */
  notesTop = WORDS_PAPER_TOP + 8;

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
    this.notesTop = L.bodyY;
    // Just above the paper.
    this.head.position.set(Math.round(this.w / 2), WORDS_PAPER_TOP - 2 - this.head.textHeight);
    this.wrongLine.position.set(Math.round(this.w / 2), WORDS_PAPER_TOP - 2 - this.wrongLine.textHeight);
  }

  /**
   * Sideways: the heading under the HUD, the paper as tall as its notes, then the pieces two side by
   * side in reading order (a row as tall as its taller piece).
   */
  private placeSideways(s: RumourSideways, pieces: ReadonlyArray<{ id: string; label: string }>): void {
    this.paper = { x: 8, y: s.paperTop, w: this.w - 16, h: this.body.textHeight + s.pad * 2 };
    this.body.position.set(16, s.paperTop + s.pad);
    this.notesTop = s.paperTop + s.pad;
    this.head.position.set(Math.round(this.w / 2), s.headY);
    this.wrongLine.position.set(Math.round(this.w / 2), s.headY);
    // A piece alone that would end off the screen in its column takes the whole width, in one
    // line: the last piece, under the five notes, on a 16:10 tablet (320 x 198), where its label
    // wraps to two in a column. Never a piece that more can join (the first, or one the player
    // keeps up with): it would jump to a column under the finger when the next arrives.
    if (!this.placePieces(s, pieces, s.cols) && pieces.length === 1) {
      this.list.clear();
      this.placePieces(s, pieces, [{ x: 8, w: this.w - 16 }]);
    }
  }

  /** The pieces in `cols`, in reading order, under the paper; whether the last ends on the screen. */
  private placePieces(
    s: RumourSideways,
    pieces: ReadonlyArray<{ id: string; label: string }>,
    cols: ReadonlyArray<{ x: number; w: number }>,
  ): boolean {
    const made = pieces.map((p, k) => {
      const c = cols[k % cols.length]!;
      this.list.add(p.id, p.label, c.x, 0, c.w);
      return this.list.buttons[this.list.buttons.length - 1]!;
    });
    const rows = gridRows(
      made.map((b) => b.h),
      cols.length,
      s.paperTop + this.body.textHeight + s.pad * 2 + s.gap + 2,
      s.gap,
    );
    made.forEach((b, k) => this.list.place(b, rows[k]!.y, rows[k]!.h));
    const last = made[made.length - 1];
    return !last || last.y + last.h <= this.h - 4;
  }

  /**
   * Paints the board, the paper, the pieces and the keyboard's highlight; `wrong`: the piece picked
   * out of turn, blinking red; `done`: the offer is whole, the heading gone (the end's banner, 82%
   * opaque, stands in its place: nothing shows through it).
   */
  draw(cursor: ButtonCursor, time: number, wrong: string | null, done = false): void {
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
    this.head.visible = !done && wrong === null;
    this.wrongLine.visible = !done && wrong !== null;
  }
}
