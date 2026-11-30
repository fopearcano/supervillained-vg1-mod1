import { Container, Graphics } from 'pixi.js';
import { PixelText } from '../../core/render/text/pixelText';
import { C, frameRect } from '../widgets/retro';
import { hex } from '../../core/util/color';
import { ButtonList, drawHighlight, type Button, type ButtonCursor } from './buttonList';

/**
 * 5.4, the barons' letter (story/minigames/words.ts LetterGame): the writing table, the letter
 * as it stands, the answer from Rome and the buttons. Drawn at the end of the game's update.
 */
export class LetterView extends Container {
  private readonly g = new Graphics();
  private readonly text = new PixelText('', { color: '#3a2410', lineGap: 4 });
  private readonly answer = new PixelText('', { color: '#8a1a10', lineGap: 4, align: 'justify' });
  private readonly list = new ButtonList();

  constructor() {
    super();
    this.addChild(this.g, this.text, this.answer, this.list);
  }

  get buttons(): readonly Button[] {
    return this.list.buttons;
  }

  clearButtons(): void {
    this.list.clear();
  }

  /** A row across the screen (see ButtonList.addRow); returns its height. */
  addRow(id: string, label: string, y: number, color: string, w: number): number {
    return this.list.addRow(id, label, y, color, w);
  }

  draw(w: number, h: number, cursor: ButtonCursor, time: number, letter: string, answerShown: boolean, answer: string): void {
    const g = this.g;
    g.clear();
    g.rect(0, 0, w, h).fill(0x1a0e06);
    g.rect(8, 76, w - 16, 116).fill(0xf0dcb0);
    for (const b of this.buttons) {
      g.rect(b.x, b.y, b.w, b.h).fill({ color: 0x000000, alpha: 0.65 });
      frameRect(g, b.x, b.y, b.w, b.h, hex(C.red));
    }
    drawHighlight(g, this.buttons, cursor, time);
    this.text.setText(letter);
    this.text.setStyle({ maxWidth: w - 32 });
    this.text.position.set(16, 84);
    this.answer.visible = answerShown;
    this.answer.setText(answer);
    this.answer.setStyle({ maxWidth: w - 32 });
    this.answer.position.set(16, 200);
  }
}

/**
 * 6.2, the rumour (story/minigames/words.ts RumourGame): the heading, the pieces placed so far on
 * the paper and the pieces still to place. Drawn at the end of the game's update.
 */
export class RumourView extends Container {
  private readonly g = new Graphics();
  private readonly head = new PixelText('', { color: C.yellow, shadow: '#000000', align: 'center', lineGap: 3 }).setOrigin(0.5, 0);
  private readonly body = new PixelText('', { color: '#3a2410', lineGap: 4 });
  private readonly list = new ButtonList();

  constructor() {
    super();
    this.addChild(this.g, this.head, this.body, this.list);
  }

  get buttons(): readonly Button[] {
    return this.list.buttons;
  }

  clearButtons(): void {
    this.list.clear();
  }

  /** A button (see ButtonList.add). */
  button(id: string, label: string, x: number, y: number, w: number, color: string = C.cyan): void {
    this.list.add(id, label, x, y, w, color);
  }

  /** Text widths follow the screen; set here, not every frame (setStyle redraws the text). */
  layout(w: number): void {
    this.head.setStyle({ maxWidth: w - 16 });
    this.body.setStyle({ maxWidth: w - 32 });
  }

  private drawButtons(cursor: ButtonCursor, time: number): void {
    for (const b of this.buttons) {
      this.g.rect(b.x, b.y, b.w, b.h).fill({ color: 0x000000, alpha: 0.6 });
      frameRect(this.g, b.x, b.y, b.w, b.h, hex(C.red));
      frameRect(this.g, b.x + 1, b.y + 1, b.w - 1, b.h - 1, hex(C.yellow), 0.9);
    }
    drawHighlight(this.g, this.buttons, cursor, time);
  }

  draw(w: number, h: number, cursor: ButtonCursor, time: number, header: string, body: string): void {
    const g = this.g;
    g.clear();
    g.rect(0, 0, w, h).fill(0x0e1420);
    g.rect(8, 76, w - 16, 136).fill(0xf0dcb0);
    this.drawButtons(cursor, time);
    this.head.setText(header);
    // Wrapped to the screen (it is wider than a phone's 216 px), sitting just above the paper.
    this.head.position.set(Math.round(w / 2), 74 - this.head.textHeight);
    this.body.setText(body);
    this.body.position.set(16, 84);
  }
}
