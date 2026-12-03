import { isLandscape } from '../../core/app/display';
import type { Input } from '../../core/input';
import { C } from '../../ui/widgets/retro';
import type { Button } from '../../ui/minigames/buttonList';
import type { Rect } from '../../ui/minigames/sideways';
import { LetterView, RumourView } from '../../ui/minigames/wordsView';
import { STORY } from '../../config';
import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { MiniGame, type MiniResult } from './miniGame';

/**
 * The keyboard highlight over a list of buttons (pure: tests/wordGames.test.ts). Hidden until a
 * direction key is used, so touch players never see it: the first key only shows it, the next
 * ones move it in reading order (up / left back, down / right on), wrapping around.
 */
export class KeyCursor {
  /** A direction key was used: the highlight is drawn. */
  shown = false;
  private index = 0;

  /** The highlighted button among `count` (the list may have shrunk since), or -1 while hidden. */
  current(count: number): number {
    return this.shown && count > 0 ? Math.min(this.index, count - 1) : -1;
  }

  move(delta: number, count: number): void {
    if (count <= 0) return;
    const i = Math.min(this.index, count - 1);
    this.index = this.shown ? (((i + delta) % count) + count) % count : i;
    this.shown = true;
  }

  /** A tap picked button `i`: the highlight follows it (and stays hidden if it was). */
  select(i: number): void {
    this.index = i;
  }

  /**
   * The list now has `count` buttons: an index past its end is pulled back for good, so the
   * highlight does not jump by itself onto a button added later (the rumour's pieces arrive one
   * by one).
   */
  clamp(count: number): void {
    if (count > 0) this.index = Math.min(this.index, count - 1);
  }

  /** Shows the highlight where it is, without moving it. */
  show(count: number): void {
    if (count <= 0) return;
    this.clamp(count);
    this.shown = true;
  }
}

const MOVES = [
  ['up', -1],
  ['left', -1],
  ['down', 1],
  ['right', 1],
] as const;

/**
 * Taps and keys over the word games' buttons (listed top to bottom, so list order is reading
 * order). A tap picks the button under it, as it always did; the arrows move the highlight and
 * Space / Enter / J / X pick the highlighted button, or `unlit` while no highlight is shown (with
 * no `unlit`, that first press only shows the highlight).
 */
class ButtonPicker {
  readonly cursor = new KeyCursor();

  pick(input: Input, buttons: readonly Button[], unlit: string | null = null): string | null {
    let id: string | null = null;
    for (const tap of input.consumeTaps()) {
      const k = buttons.findIndex((q) => tap.x >= q.x && tap.x <= q.x + q.w && tap.y >= q.y && tap.y <= q.y + q.h);
      if (k >= 0) {
        this.cursor.select(k);
        id = buttons[k]!.id;
        break;
      }
    }
    this.cursor.clamp(buttons.length);
    for (const [action, delta] of MOVES) if (input.consume(action)) this.cursor.move(delta, buttons.length);
    if (input.consumeContinue()) {
      const lit = this.cursor.current(buttons.length);
      if (lit >= 0) id = buttons[lit]!.id;
      else if (unlit !== null) id = unlit;
      // Nothing to pick without a highlight: the first press shows it (a keyboard player who
      // never touched the arrows still finds the way in).
      else this.cursor.show(buttons.length);
    }
    return id;
  }
}

/** Tappable text buttons (shared by the word games). The view (backdrop, texts, buttons) is ui/minigames/wordsView.ts. */
abstract class WordGame extends MiniGame {
  protected readonly view = new RumourView();
  protected readonly picker = new ButtonPicker();

  constructor() {
    super();
    this.hidesStage = true;
    this.root.addChild(this.view);
  }

  /** The buttons on screen, top to bottom (scripts/story-smoke.mjs and the tests read their ids and rects). */
  protected get buttons(): readonly Button[] {
    return this.view.buttons;
  }

  protected clearButtons(): void {
    this.view.clearButtons();
  }

  protected button(id: string, label: string, x: number, y: number, w: number, color: string = C.cyan): void {
    this.view.button(id, label, x, y, w, color);
  }

  /** Id of the button picked this step, by a tap or with the keyboard (arrows, then Space / Enter / J / X), else null. */
  protected tapped(ctx: StoryScene): string | null {
    return this.picker.pick(ctx.game.input, this.buttons);
  }
}

// ---------------------------------------------------------------------------- letter

/** The barons' writing table: slot 1 either pleads necessity or names the debt outright. */
const SLOTS: Array<{ before: string; options: string[] }> = [
  { before: 'HOLY FATHER, AT ZARA WE ', options: ['WERE COMPELLED', 'TOOK THE CITY', 'CORRECTED THE CITY', 'STAYED A WHILE'] },
  { before: ', BY ', options: ['NECESSITY', 'OUR DEBT TO VENICE', 'THE WINTER', 'A MISUNDERSTANDING'] },
  { before: '. WE ARE ', options: ['PENITENT', 'DEEPLY SORRY', 'AVAILABLE FOR PENANCE', 'STILL PILGRIMS'] },
];

/** The version read aloud names the city and the debt outright. */
const NAMES_THE_DEBT = 1;

/**
 * 5.4: assemble the barons' account from the words on their writing table and read it aloud.
 * "Necessity" or the debt named outright; the reply that comes back from Rome has two versions
 * (Villehardouin: the pilgrims absolved; Clari 15: everyone, the Venetians too).
 */
export class LetterGame extends MiniGame {
  private readonly view = new LetterView();
  private readonly picks = [0, 0, 0];
  private sent = 0;
  private phase: 'write' | 'answer' = 'write';
  private readonly picker = new ButtonPicker();
  private started = false;

  constructor() {
    super();
    this.hidesStage = true;
    this.objective = "ASSEMBLE THE BARONS' ACCOUNT (TAP A WORD TO CHANGE IT)";
    this.root.addChild(this.view);
  }

  /** Sideways the view takes two columns (ui/minigames/sideways.ts); a turned screen rebuilds the buttons. */
  protected override onLayout(): void {
    this.view.layout(this.w, this.h);
    if (this.started) this.rebuild();
  }

  /** The answer from Rome, as the camp hears it. */
  private get answer(): string {
    return `LETTER ${this.sent}. THE ENVOYS COME BACK FROM ROME. THE MARSHAL SAYS THE POPE HAS ABSOLVED THE PILGRIMS. THE CAMP SAYS THE LETTERS ABSOLVE EVERYONE, THE VENETIANS TOO. ZAMPANO HEARS BOTH ON THE SAME DAY.`;
  }

  /** The buttons on screen, top to bottom (scripts/story-smoke.mjs and the tests read their ids and rects). */
  private get buttons(): readonly Button[] {
    return this.view.buttons;
  }

  start(ctx: StoryScene): void {
    ctx.setControls(false);
    this.started = true;
    this.rebuild();
  }

  private rebuild(): void {
    this.view.clearButtons();
    const col = this.view.column;
    if (col) {
      this.rebuildSideways(col);
      return;
    }
    const { w } = this;
    const add = (id: string, label: string, y: number, color: string) => this.view.addRow(id, label, y, color, w);
    let y = 200;
    if (this.phase === 'write') {
      SLOTS.forEach((s, k) => {
        y += add(`slot${k}`, `< ${s.options[this.picks[k]!]} >`, y, C.cyan) + 4;
      });
      add('send', 'READ IT ALOUD AND SEND IT', y + 6, C.yellow);
    } else {
      y = 320;
      y += add('again', 'WRITE IT AGAIN', y, C.cyan) + 4;
      add('accept', 'HEAR THE ANSWER OUT', y, C.green);
    }
  }

  /** Sideways: the buttons listed down the right-hand column, under the answer once it came. */
  private rebuildSideways(col: Rect): void {
    let y = col.y;
    const add = (id: string, label: string, color: string) => {
      y += this.view.addButton(id, label, col.x, y, col.w, color) + 4;
    };
    if (this.phase === 'write') {
      SLOTS.forEach((s, k) => add(`slot${k}`, `< ${s.options[this.picks[k]!]} >`, C.cyan));
      y += 6;
      add('send', 'READ IT ALOUD AND SEND IT', C.yellow);
    } else {
      y += this.view.answerHeight(this.answer) + 8;
      add('again', 'WRITE IT AGAIN', C.cyan);
      add('accept', 'HEAR THE ANSWER OUT', C.green);
    }
  }

  update(_dt: number, ctx: StoryScene): MiniResult {
    const { w } = this;
    // Without the highlight, a confirm key sends the letter, then hears the answer out.
    const pick = this.picker.pick(ctx.game.input, this.buttons, this.phase === 'write' ? 'send' : 'accept');
    if (pick) ctx.game.audio.play('click');
    if (pick?.startsWith('slot')) {
      const k = Number(pick.slice(4));
      this.picks[k] = (this.picks[k]! + 1) % SLOTS[k]!.options.length;
      this.rebuild();
    } else if (pick === 'send') {
      this.sent++;
      this.phase = 'answer';
      ctx.game.audio.play('star');
      this.rebuild();
    } else if (pick === 'again') {
      this.phase = 'write';
      this.rebuild();
    } else if (pick === 'accept') {
      ctx.apply({ flags: { letter: this.picks[1] === NAMES_THE_DEBT ? 'named' : 'necessity' } });
      return 'won';
    }

    const letter = SLOTS.map((s, k) => `${s.before}${s.options[this.picks[k]!]}`).join('') + '.';
    this.view.draw(
      w,
      this.h,
      this.picker.cursor,
      this.time,
      letter,
      this.phase === 'answer',
      this.answer,
    );
    return 'running';
  }

  /** Autopilot: change one word, then seal, send and accept. */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    if (!p.tick('letter', 0.8)) return;
    const word = this.buttons.find((b) => b.id === 'slot0');
    if (this.phase === 'write' && this.picks[0] === 0 && word) p.tap(ctx, word.x + word.w / 2, word.y + word.h / 2);
    else p.press(ctx, 'confirm');
  }
}

// ---------------------------------------------------------------------------- rumour

const RUMOUR = [
  'YOUNG ALEXIOS, SON OF THE DEPOSED EMPEROR ISAAC II',
  '"HELP ME PUT MY FATHER BACK ON HIS THRONE"',
  '"TWO HUNDRED THOUSAND MARKS"',
  '"FOOD FOR THE WHOLE HOST FOR A YEAR"',
  '"TEN THOUSAND MEN FOR EGYPT, FIVE HUNDRED KNIGHTS FOR LIFE"',
  '"AND THE GREEK CHURCH WILL OBEY ROME"',
];

const GARBLE: Record<number, string> = {
  0: 'ALEXIOS... ISAAC... DEPOSED?',
  1: '...FATHER... THRONE... HELP?',
  2: '...TWO HUNDRED... THOUSAND?',
  3: '...FOOD... A WHOLE YEAR?',
  4: '...MEN... EGYPT... KNIGHTS?',
  5: '...GREEKS... CHURCH... ROME?',
};

/** 6.2: piece together young Alexios's offer (Villehardouin pp. 23-24), garbled on its way from the council tent. */
export class RumourGame extends WordGame {
  private order: number[] = [];
  private placed: number[] = [];
  private arrived = 0;
  private arriveT = 0;

  constructor() {
    super();
    this.objective = 'PUT THE GARBLED NEWS IN ORDER';
    const idx = RUMOUR.map((_, k) => k);
    for (let k = idx.length - 1; k > 0; k--) {
      const j = Math.floor(Math.random() * (k + 1));
      [idx[k], idx[j]] = [idx[j]!, idx[k]!];
    }
    this.order = idx;
  }

  start(ctx: StoryScene): void {
    ctx.setControls(false);
  }

  /** The pieces placed so far, numbered, or how to start. */
  private get notes(): string {
    return this.placed.map((k, n) => `${n + 1}. ${RUMOUR[k]}`).join('\n') || 'TAP THE PIECES IN THE ORDER THEY HAPPENED...';
  }

  private rebuild(): void {
    this.clearButtons();
    if (isLandscape(this.w, this.h)) {
      // Sideways: the paper as tall as the notes, the pieces in two columns under it.
      const pieces = this.order
        .slice(0, this.arrived)
        .filter((k) => !this.placed.includes(k))
        .map((k) => ({ id: String(k), label: GARBLE[k]! }));
      this.view.placePieces(pieces, this.notes);
      this.picker.cursor.clamp(this.buttons.length);
      return;
    }
    const { w } = this;
    let y = 220;
    this.order.slice(0, this.arrived).forEach((k) => {
      if (this.placed.includes(k)) return;
      this.button(String(k), GARBLE[k]!, 10, y, w - 20);
      y += this.buttons[this.buttons.length - 1]!.h + 4;
    });
    // Right away, not at the next key: a piece placed from the end of the list must not leave the
    // highlight past it, where the next piece to arrive would light up by itself.
    this.picker.cursor.clamp(this.buttons.length);
  }

  /** Text widths follow the screen; set here, not every frame (setStyle redraws the text). */
  protected override onLayout(): void {
    this.view.layout(this.w, this.h);
    // A turned screen: the pieces that came are laid out again.
    if (this.arrived > 0) this.rebuild();
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const { w, h } = this;
    this.arriveT -= dt;
    if (this.arrived < RUMOUR.length && this.arriveT <= 0) {
      this.arriveT = STORY.RUMOUR.ARRIVE_EVERY;
      this.arrived++;
      ctx.game.audio.play('click');
      this.rebuild();
    }
    const id = this.tapped(ctx);
    if (id !== null) {
      const k = Number(id);
      if (k === this.placed.length) {
        this.placed.push(k);
        ctx.game.audio.play('treat');
      } else {
        ctx.notice('GARBLED: THAT CAME LATER', C.red);
        ctx.game.audio.play('empty');
      }
      this.rebuild();
    }
    this.view.draw(
      w,
      h,
      this.picker.cursor,
      this.time,
      "ALEXIOS'S PROMISE, AS IT REACHED HIM",
      this.notes,
    );
    return this.placed.length === RUMOUR.length ? 'won' : 'running';
  }

  /** Autopilot: read for a moment, then tap the piece that comes next (sometimes the wrong one). */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    if (!p.tick('rumour', 0.9 - p.policy.skill * 0.4)) return;
    const right = this.buttons.find((b) => b.id === String(this.placed.length));
    const wrong = this.buttons.find((b) => b.id !== String(this.placed.length));
    const b = wrong && p.random() > 0.75 + 0.25 * p.policy.skill ? wrong : right;
    if (b) p.tap(ctx, b.x + b.w / 2, b.y + b.h / 2);
  }
}
