import { STORY } from '../../config';
import { isLandscape } from '../../core/app/display';
import { textures } from '../../core/assets';
import { ensureCharacters } from '../../core/assets/build';
import { type CharacterKey, CHARACTERS, spriteName, textureName } from '../../core/assets/manifest';
import type { Input } from '../../core/input';
import { PixelText } from '../../core/render/text/pixelText';
import { withOldWords } from '../../story/names';
import { type ArrowDir, PickList, columnStep, type ListNav } from '../widgets/pickList';
import { C, paintButton, retroBox } from '../widgets/retro';
import { speakerOf } from './speakers';
import { choiceCells, gridStep, SIDEWAYS_DIALOGUE, sidewaysBox, sidewaysBoxHeight } from './storyLayout';
import { Container, type DestroyOptions, Graphics, Sprite, Texture } from 'pixi.js';

/** The arrows the choices answer: up / down in one column (upright), all four in the grid (sideways). */
const COLUMN_ARROWS: readonly ArrowDir[] = ['up', 'down'];
const GRID_ARROWS: readonly ArrowDir[] = ['up', 'down', 'left', 'right'];

export interface ChoiceView {
  label: string;
  locked?: string;
}

/**
 * One option of the dialogue's choice list: [box, text]. It stays at 0, 0; its rectangle
 * (boxX, boxY, boxW, boxH) is in the dialogue's coordinates. The text is made with the button
 * (its height sizes the row); the box when the row is placed, as the list makes them: every
 * text first, then the boxes. The list picks it with keys and taps as a menu picks its rows
 * (PickList, ui/widgets/pickList.ts: the same tap margin).
 */
export class ChoiceButton extends Container {
  private box!: Graphics;
  private readonly text: PixelText;
  readonly locked: boolean;
  boxX = 0;
  boxY = 0;
  boxW = 0;
  boxH = 0;

  constructor(o: ChoiceView, bw: number) {
    super();
    const label = o.locked ? `${o.label}  [${o.locked}]` : o.label;
    this.text = new PixelText(label, { color: o.locked ? '#7a7a8a' : C.cyan, shadow: '#000000', maxWidth: bw - 12, lineGap: 2 }).setOrigin(0, 0);
    this.locked = !!o.locked;
  }

  /** The (wrapped) label's height. */
  get textHeight(): number {
    return this.text.textHeight;
  }

  /** Makes the box at (x, y, w, h), centres the text on it and adds [box, text]. */
  place(x: number, y: number, w: number, h: number): void {
    const g = new Graphics();
    const t = this.text;
    t.position.set(x + 6, y + Math.round((h - t.textHeight) / 2));
    this.box = g;
    this.boxX = x;
    this.boxY = y;
    this.boxW = w;
    this.boxH = h;
    this.addChild(g, t);
  }

  /** Repaints the box: `sel` is the keyboard selection, `blink` its frame's blink. */
  draw(sel: boolean, blink: boolean): void {
    paintButton(this.box, this.boxX, this.boxY, this.boxW, this.boxH, sel, blink, { alpha: 0.7, locked: this.locked });
  }

  /** Destroys the box, then the text, with the options they had as the dialogue's children; then the button. */
  override destroy(options?: DestroyOptions): void {
    this.box.destroy(options);
    this.text.destroy();
    super.destroy(options);
  }
}

/**
 * Bottom dialogue box ("dream dialogue": short lines, in the imperfect) with a portrait,
 * a typewriter effect and an optional choice list above it. Sideways (a view wider than tall) the
 * box is centred and at most SIDEWAYS_DIALOGUE.MAX_W wide, lower and shorter, and its choices go
 * two by two above it (storyLayout.ts); upright it spans the view as it always did.
 */
export class DialogueBox extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  private readonly bg = new Graphics();
  private readonly portrait = new Sprite();
  private readonly speakerText = new PixelText('', { shadow: '#000000' });
  private readonly text = new PixelText('', { color: C.white, shadow: '#000000', lineGap: 3 });
  private readonly more = new PixelText('>', { color: C.yellow, shadow: '#000000' });
  /** Off-screen copy of the text style: measures a whole line before it is typed. */
  private readonly measure = new PixelText('', { color: C.white, shadow: '#000000', lineGap: 3 });
  /** Box height: at least the classic four lines, taller (upwards) for a longer line. */
  private boxH: number = STORY.DIALOGUE_BOX.MIN_H;
  private readonly choices = new Container();
  /** The choices' buttons, their selection, keys and taps. */
  private readonly choiceList = new PickList<ChoiceButton>();
  /** The choices shown (kept so a turn of the screen can lay them out again). */
  private choiceViews: ChoiceView[] = [];
  /** Columns of the choice list: 1 upright, side by side sideways (the arrows then move in a grid). */
  private choiceCols = 1;
  /** The box's left edge and width: 3 px off each side upright; sideways centred (sidewaysBox). */
  private boxX = 3;
  private boxW = 210;
  private full = '';
  private shown = 0;
  private w = 216;
  private h = 400;
  private time = 0;
  /** Typewriter speed in characters per second (text-speed setting). */
  cps: number = STORY.TEXT_CPS.normal;
  /** The sprite a speaker's portrait shows (the story scene dresses the cast for the dream). */
  portraitFor: (key: CharacterKey) => CharacterKey = (key) => key;

  constructor() {
    super();
    this.root.addChild(this.bg, this.portrait, this.speakerText, this.text, this.more, this.choices);
    this.root.visible = false;
    this.portrait.scale.set(1);
  }

  get typing(): boolean {
    return this.shown < this.full.length;
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.h = h;
    this.redrawBox();
    // The screen turned (or resized) while the choices showed: lay them out for the new view.
    if (this.choiceList.buttons.length) this.placeChoices(this.choiceViews, this.choiceList.selected, this.choiceList.keyboard);
  }

  private get sideways(): boolean {
    return isLandscape(this.w, this.h);
  }

  /** The box's top edge while a line shows (what must stay clear above it), or null. */
  get openTop(): number | null {
    return this.root.visible ? this.boxTop() : null;
  }

  private boxTop(): number {
    if (this.sideways) return this.h - SIDEWAYS_DIALOGUE.BOTTOM - this.boxH;
    return this.h - STORY.DIALOGUE_BOX.BOTTOM - this.boxH;
  }

  private redrawBox(): void {
    if (this.sideways) {
      this.redrawSideways();
      return;
    }
    this.boxX = 3;
    this.boxW = this.w - 6;
    const B = STORY.DIALOGUE_BOX;
    // The whole line must fit: the box grows upwards (its bottom edge stays where it is).
    this.measure.setStyle({ maxWidth: this.w - 62 }).setText(this.full);
    this.boxH = Math.max(B.MIN_H, this.measure.textHeight + B.PAD);
    const top = this.boxTop();
    this.bg.clear();
    retroBox(this.bg, 3, top, this.w - 6, this.boxH, C.yellow, C.red, 0.78);
    this.portrait.position.set(8, top + 6);
    this.speakerText.position.set(this.portrait.texture === null ? 8 : 52, top + 6);
    this.text.position.set(52, top + 18);
    this.text.setStyle({ maxWidth: this.w - 62 });
    this.more.position.set(this.w - 14, top + this.boxH - 12);
  }

  /** Sideways: centred and narrower, lower and shorter; the portrait still on the left. */
  private redrawSideways(): void {
    const S = SIDEWAYS_DIALOGUE;
    const box = sidewaysBox(this.w);
    this.boxX = box.x;
    this.boxW = box.w;
    const textW = box.w - 56;
    this.measure.setStyle({ maxWidth: textW }).setText(this.full);
    this.boxH = sidewaysBoxHeight(this.measure.textHeight);
    const top = this.boxTop();
    const x = box.x;
    this.bg.clear();
    retroBox(this.bg, x, top, box.w, this.boxH, C.yellow, C.red, 0.78);
    this.portrait.position.set(x + 5, top + S.PORTRAIT_TOP);
    this.speakerText.position.set(this.portrait.texture === null ? x + 5 : x + 49, top + S.NAME_TOP);
    this.text.position.set(x + 49, top + S.TEXT_TOP);
    this.text.setStyle({ maxWidth: textW });
    this.more.position.set(x + box.w - 11, top + this.boxH - 11);
  }

  private portraitToken = 0;

  show(speaker: string, line: string): void {
    const sp = speakerOf(speaker);
    this.root.visible = true;
    this.speakerText.setText(sp.name).setStyle({ color: sp.color });
    if (sp.portrait === 'professor') {
      // His face, cut from his front frame (40 x 40, like the cast's portraits): his whole figure is 120 x 120.
      this.portrait.texture = textures.get(spriteName('professorFace'));
      this.portrait.scale.set(1);
    } else if (sp.portrait && sp.portrait in CHARACTERS) {
      const who = this.portraitFor(sp.portrait);
      // Speakers who are not on stage may not have their sprites generated yet.
      const key = textureName(who, 'idle', 'S', 0);
      // A man three times the dog's height shows his face (his atlas's 40 x 40 crop), not his figure.
      const face = `${who}_portrait`;
      const token = ++this.portraitToken;
      this.portrait.scale.set(1);
      const setFace = () => {
        this.portrait.texture = textures.has(face) ? textures.get(face) : textures.has(key) ? textures.get(key) : Texture.EMPTY;
      };
      setFace();
      if (!textures.has(key))
        void ensureCharacters([who]).then(() => {
          if (token === this.portraitToken) setFace();
        });
    } else {
      this.portrait.texture = textures.get(spriteName('sparkle'));
      this.portrait.scale.set(3);
    }
    this.full = line;
    this.shown = 0;
    this.text.setText('');
    this.clearChoices();
    this.redrawBox();
  }

  hide(): void {
    this.root.visible = false;
    this.clearChoices();
  }

  /** Reveals the whole line at once. */
  finish(): void {
    this.shown = this.full.length;
    this.text.setText(withOldWords(this.full, this.full.length, C.white));
  }

  setChoices(options: ChoiceView[]): void {
    this.placeChoices(options, Math.max(0, options.findIndex((o) => !o.locked)), false);
  }

  /** Lays the choice list out for the view, with `selected` picked (by the keyboard if `keyboard`). */
  private placeChoices(options: ChoiceView[], selected: number, keyboard: boolean): void {
    this.clearChoices();
    this.choiceViews = options;
    this.choiceList.selected = selected;
    this.choiceList.keyboard = keyboard;
    if (this.sideways) {
      this.placeSideways(options);
      return;
    }
    this.setColumns(1);
    const gap = 4;
    const bw = this.w - 16;
    const x = 8;
    // Rows grow with their (wrapped) label; the stack sits right above the dialogue box.
    const buttons = options.map((o) => new ChoiceButton(o, bw));
    const heights = buttons.map((b) => Math.max(16, b.textHeight + 8));
    const total = heights.reduce((a, b) => a + b, 0) + (options.length - 1) * gap;
    let y = this.boxTop() - total - 6;
    buttons.forEach((b, k) => {
      const h = heights[k]!;
      b.place(x, y, bw, h);
      this.choices.addChild(b);
      this.choiceList.buttons.push(b);
      y += h + gap;
    });
    this.choiceList.draw(this.time);
  }

  /**
   * Sideways: the choices two by two across the box's width, right above it (choiceCells), each
   * row as tall as its tallest label, so a short view keeps the stage in sight above them.
   */
  private placeSideways(options: ChoiceView[]): void {
    const S = SIDEWAYS_DIALOGUE;
    const cells = choiceCells(options.length, S.CHOICE_COLUMNS, this.boxX, this.boxW, S.CHOICE_GAP);
    this.setColumns(Math.max(1, Math.min(S.CHOICE_COLUMNS, options.length)));
    const buttons = options.map((o, k) => new ChoiceButton(o, cells[k]!.w));
    const rows = cells.length ? cells[cells.length - 1]!.row + 1 : 0;
    const rowH: number[] = new Array<number>(rows).fill(16);
    buttons.forEach((b, k) => {
      const r = cells[k]!.row;
      rowH[r] = Math.max(rowH[r]!, b.textHeight + 8);
    });
    const total = rowH.reduce((a, b) => a + b, 0) + (rows - 1) * S.CHOICE_GAP;
    const rowY: number[] = [];
    let y = this.boxTop() - total - S.CHOICE_GAP;
    for (const h of rowH) {
      rowY.push(y);
      y += h + S.CHOICE_GAP;
    }
    buttons.forEach((b, k) => {
      const c = cells[k]!;
      b.place(c.x, rowY[c.row]!, c.w, rowH[c.row]!);
      this.choices.addChild(b);
      this.choiceList.buttons.push(b);
    });
    this.choiceList.draw(this.time);
  }

  private setColumns(cols: number): void {
    this.choiceCols = cols;
    this.choiceNav.dirs = cols > 1 ? GRID_ARROWS : COLUMN_ARROWS;
  }

  get hasChoices(): boolean {
    return this.choiceList.buttons.length > 0;
  }

  private clearChoices(): void {
    for (const r of this.choiceList.buttons) r.destroy();
    this.choiceList.buttons = [];
    this.choiceViews = [];
    this.choices.removeChildren();
  }

  /** The arrows: up / down in one column, wrapping round (upright); all four in the grid sideways (gridStep). Set with the columns. */
  private readonly choiceNav: { dirs: readonly ArrowDir[] } & ListNav = {
    dirs: COLUMN_ARROWS,
    step: (k, n, dir) => (this.choiceCols > 1 ? gridStep(k, n, this.choiceCols, dir) : columnStep(k, n, dir)),
  };

  /**
   * Handles input for the choice list, as a menu does (PickList: arrows, a continue key, a tap
   * on a choice or within the menus' tap margin of it). Returns the picked index (or a locked
   * index, so the caller can say why it doesn't work), else -1.
   */
  updateChoices(input: Input): number {
    if (!this.choiceList.buttons.length) return -1;
    return this.choiceList.pick(input, this.choiceNav, this.time);
  }

  update(dt: number): void {
    this.time += dt;
    if (this.shown < this.full.length) {
      this.shown = Math.min(this.full.length, this.shown + dt * this.cps);
      this.text.setText(withOldWords(this.full, Math.floor(this.shown), C.white));
    }
    this.more.visible = !this.typing && !this.choiceList.buttons.length && Math.floor(this.time * 3) % 2 === 0;
    if (this.choiceList.buttons.length) this.choiceList.draw(this.time);
  }
}
