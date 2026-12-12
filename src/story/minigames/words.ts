import { isLandscape } from '../../core/app/display';
import type { Input } from '../../core/input';
import { STORY } from '../../config';
import { letterButtons, letterDefault, letterOutcome, letterPick, letterText, newLetter, slotId, slotOf, type LetterSlot, type LetterState } from '../../systems/story/letter';
import { newRumour, rumourDone, rumourNext, rumourPlace, rumourTick, rumourWaiting, type RumourState } from '../../systems/story/rumour';
import { gridStep } from '../../ui/story/storyLayout';
import { columnStep, tapHit, type ArrowDir } from '../../ui/widgets/pickList';
import { C } from '../../ui/widgets/retro';
import type { Button } from '../../ui/minigames/buttonList';
import { LetterView, RumourView, type LetterRow, type WordView } from '../../ui/minigames/wordsView';
import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { MiniGame, type MiniResult } from './miniGame';

/** Where an arrow takes the highlight, `k` of `n`: columnStep down a column, gridStep (ui/story/storyLayout.ts) in a grid. */
export type ArrowStep = (k: number, n: number, dir: ArrowDir) => number;

/**
 * The keyboard highlight over a list of buttons (pure: tests/wordGames.test.ts). Hidden until a
 * direction key is used, so touch players never see it: the first key only shows it, the next
 * ones move it as the layout says (ArrowStep), wrapping around.
 */
export class KeyCursor {
  /** A direction key was used: the highlight is drawn. */
  shown = false;
  private index = 0;

  /** The highlighted button among `count` (the list may have shrunk since), or -1 while hidden. */
  current(count: number): number {
    return this.shown && count > 0 ? Math.min(this.index, count - 1) : -1;
  }

  /** An arrow over `count` buttons: shows the highlight where it is, or, already shown, moves it. */
  move(dir: ArrowDir, count: number, step: ArrowStep = columnStep): void {
    if (count <= 0) return;
    const i = Math.min(this.index, count - 1);
    this.index = this.shown ? step(i, count, dir) : i;
    this.shown = true;
  }

  /** A tap picked button `i` (or a confirm key lit it): the highlight follows it (and stays hidden if it was). */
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

const ARROWS: readonly ArrowDir[] = ['up', 'left', 'down', 'right'];

/** A button picked: its id, and `back` when a word was stepped backwards (< on it, or a tap on its left third). */
export interface Picked {
  id: string;
  back: boolean;
}

export interface PickOptions {
  /** The button a confirm key lights up while no highlight shows (the letter: SEND, then HEAR THE ANSWER OUT); else the highlight shows where it is. */
  readonly first?: string;
  /** Taps and confirm keys are dropped (STORY.CHOICE_GUARD after a start or a phase change; the arrows still move the highlight). */
  readonly guard?: boolean;
  /**
   * The buttons that step through words (the letter's slots): on one, < and > pick it backwards
   * and forwards instead of moving the highlight, and a tap on its left third picks it backwards.
   */
  readonly steps?: (id: string) => boolean;
}

/**
 * Taps and keys over the word games' buttons, listed in reading order. A tap picks the button it
 * lands on by the menus' rule (tapHit: INPUT.TAP_MARGIN around each, the nearer of two); the
 * arrows move the highlight as `arrows` says (columnStep, or gridStep for a grid) and Space /
 * Enter / J / X pick the highlighted button. With no highlight shown, that first confirm key only
 * shows it (on `first` if given), so a key never picks a button the player has not seen lit.
 */
export class ButtonPicker {
  readonly cursor = new KeyCursor();
  /** How the arrows move the highlight (set by the game for its layout). */
  arrows: ArrowStep = columnStep;

  pick(input: Input, buttons: readonly Button[], o: PickOptions = {}): Picked | null {
    let picked: Picked | null = null;
    const boxes = buttons.map((b) => ({ boxX: b.x, boxY: b.y, boxW: b.w, boxH: b.h }));
    for (const tap of input.consumeTaps()) {
      if (o.guard || picked) continue;
      const k = tapHit(boxes, tap);
      if (k < 0) continue;
      const b = buttons[k]!;
      this.cursor.select(k);
      picked = { id: b.id, back: !!o.steps?.(b.id) && tap.x < b.x + b.w / 3 };
    }
    this.cursor.clamp(buttons.length);
    for (const dir of ARROWS) {
      if (!input.consume(dir)) continue;
      const lit = this.cursor.current(buttons.length);
      const id = lit >= 0 ? buttons[lit]!.id : null;
      if (id !== null && (dir === 'left' || dir === 'right') && o.steps?.(id)) picked ??= { id, back: dir === 'left' };
      else this.cursor.move(dir, buttons.length, this.arrows);
    }
    if (input.consumeContinue() && !o.guard) {
      const lit = this.cursor.current(buttons.length);
      if (lit >= 0) picked ??= { id: buttons[lit]!.id, back: false };
      else {
        // Nothing lit: the first press shows the highlight (on the default button if there is one).
        const k = o.first !== undefined ? buttons.findIndex((b) => b.id === o.first) : -1;
        if (k >= 0) this.cursor.select(k);
        this.cursor.show(buttons.length);
      }
    }
    return picked;
  }
}

/**
 * A word game (the letter, the rumour): text buttons over a paper, on a board that hides the
 * stage, picked by taps or keys (ButtonPicker); the rules are pure (systems/story/letter.ts,
 * rumour.ts) and the view lays itself out for the screen (ui/minigames/wordsView.ts). For
 * STORY.CHOICE_GUARD s after it starts and after each change of phase, taps and confirm keys are
 * dropped: a press then was meant for what came before (the line, the button that changed it).
 */
abstract class WordGame<V extends WordView> extends MiniGame {
  protected readonly picker = new ButtonPicker();
  /** Seconds left of the guard (scripts/story-smoke.mjs waits it out). */
  protected guardT = 0;
  private started = false;

  constructor(protected readonly view: V) {
    super();
    this.hidesStage = true;
    this.root.addChild(view);
  }

  /** The buttons on screen, in reading order (scripts/story-smoke.mjs and the tests read their ids and rects). */
  protected get buttons(): readonly Button[] {
    return this.view.buttons;
  }

  start(_ctx: StoryScene): void {
    this.begin();
    this.started = true;
    this.hold();
    this.rebuild();
  }

  /** Text widths and the arrows follow the screen (set here, not every frame); a turned screen lays the buttons out again. */
  protected override onLayout(): void {
    this.view.layout(this.w, this.h);
    this.picker.arrows = this.arrows();
    if (this.started) this.rebuild();
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    this.guardT = Math.max(0, this.guardT - dt);
    const r = this.play(dt, ctx);
    this.redraw();
    return r;
  }

  /** The guard from now on (a start, a phase change). */
  protected hold(): void {
    this.guardT = STORY.CHOICE_GUARD;
  }

  /** The button picked this step, by a tap or with the keys, else null. */
  protected pick(ctx: StoryScene, o: Omit<PickOptions, 'guard'> = {}): Picked | null {
    return this.picker.pick(ctx.game.input, this.buttons, { ...o, guard: this.guardT > 0 });
  }

  /** How the arrows move over the buttons as they are laid out: one column. */
  protected arrows(): ArrowStep {
    return columnStep;
  }

  /** Its state at the start (its random numbers are seeded by then). */
  protected abstract begin(): void;
  /** Lays the buttons and texts out again from the state. */
  protected abstract rebuild(): void;
  /** One step of play; the board is drawn after it. */
  protected abstract play(dt: number, ctx: StoryScene): MiniResult;
}

// ---------------------------------------------------------------------------- letter

/** The barons' writing table: slot 1 either pleads necessity or names the debt outright. */
const SLOTS: readonly LetterSlot[] = [
  { before: 'HOLY FATHER, AT ZARA WE ', options: ['WERE COMPELLED', 'TOOK THE CITY', 'CORRECTED THE CITY', 'STAYED A WHILE'] },
  { before: ', BY ', options: ['NECESSITY', 'OUR DEBT TO VENICE', 'THE WINTER', 'A MISUNDERSTANDING'] },
  { before: '. WE ARE ', options: ['PENITENT', 'DEEPLY SORRY', 'AVAILABLE FOR PENANCE', 'STILL PILGRIMS'] },
];
const COUNTS = SLOTS.map((s) => s.options.length);

/** The version read aloud names the city and the debt outright: OUR DEBT TO VENICE in slot 1. */
const DEBT = { slot: 1, word: 1 } as const;

/** The buttons' labels and colours (the slots show their word between < and >). */
const LETTER_BUTTONS: Record<string, { label: string; color: string }> = {
  send: { label: 'READ IT ALOUD AND SEND IT', color: C.yellow },
  again: { label: 'WRITE IT AGAIN', color: C.cyan },
  accept: { label: 'HEAR THE ANSWER OUT', color: C.green },
};

/**
 * 5.4: assemble the barons' account from the words on their writing table and read it aloud.
 * "Necessity" or the debt named outright; the reply that comes back from Rome has two versions
 * (Villehardouin: the pilgrims absolved; Clari 15: everyone, the Venetians too). A word is changed
 * by a tap (its left third: back one word) or, highlighted, by < > or a confirm key.
 */
export class LetterGame extends WordGame<LetterView> {
  private s: LetterState = newLetter(SLOTS.length);

  constructor() {
    super(new LetterView());
    this.objective = "ASSEMBLE THE BARONS' ACCOUNT (TAP A WORD TO CHANGE IT)";
    this.keyObjective = "ASSEMBLE THE BARONS' ACCOUNT (< > CHANGE A WORD)";
    // The answer was just heard out: the scene goes on at once.
    this.outro = 0;
  }

  /** Each slot's word (scripts/story-smoke.mjs reads them). */
  get picks(): readonly number[] {
    return this.s.picks;
  }

  /** The answer from Rome, as the camp hears it. */
  private get answer(): string {
    return `LETTER ${this.s.sent}. THE ENVOYS COME BACK FROM ROME. THE MARSHAL SAYS THE POPE HAS ABSOLVED THE PILGRIMS. THE CAMP SAYS THE LETTERS ABSOLVE EVERYONE, THE VENETIANS TOO. ZAMPANO HEARS BOTH ON THE SAME DAY.`;
  }

  protected begin(): void {
    this.s = newLetter(SLOTS.length);
  }

  protected rebuild(): void {
    const rows: LetterRow[] = letterButtons(this.s).map((id) => {
      const k = slotOf(id);
      return k >= 0 ? { id, label: `< ${SLOTS[k]!.options[this.s.picks[k]!]} >`, color: C.cyan } : { id, ...LETTER_BUTTONS[id]! };
    });
    this.view.build(rows, letterText(SLOTS, this.s.picks), this.s.phase === 'answer' ? this.answer : null);
  }

  protected play(_dt: number, ctx: StoryScene): MiniResult {
    const p = this.pick(ctx, { first: letterDefault(this.s), steps: (id) => slotOf(id) >= 0 });
    if (!p) return 'running';
    ctx.game.audio.play('click');
    const e = letterPick(this.s, p.id, COUNTS, p.back);
    if (e === 'accepted') {
      ctx.apply({ flags: { letter: letterOutcome(this.s.picks, DEBT) } });
      return 'won';
    }
    if (e === 'sent') ctx.game.audio.play('star');
    if (e === 'sent' || e === 'again') this.hold();
    if (e) this.rebuild();
    return 'running';
  }

  override redraw(): void {
    this.view.draw(this.picker.cursor, this.time);
  }

  /**
   * Autopilot: one word changed (under `--choice last` the second, to name the debt; else the
   * first), then the letter sent and the answer heard out, a button every STORY.PILOT.LETTER_EVERY s.
   */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    if (this.guardT > 0 || !p.tick('letter', STORY.PILOT.LETTER_EVERY)) return;
    const named = p.policy.choice === 'last';
    let id = 'accept';
    if (this.s.phase === 'write') {
      if (named && this.s.picks[DEBT.slot] !== DEBT.word) id = slotId(DEBT.slot);
      else if (!named && this.s.picks[0] === 0) id = slotId(0);
      else id = 'send';
    }
    const b = this.buttons.find((q) => q.id === id);
    if (b) p.tap(ctx, b.x + b.w / 2, b.y + b.h / 2);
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

const HEADING = "ALEXIOS'S PROMISE, AS IT REACHED HIM";
/** In the heading's place while a piece picked out of turn blinks red. */
const OUT_OF_TURN = 'GARBLED: THAT CAME LATER';
/** The end's banner: this far under the paper, and at least this far off the screen's foot (px). */
const BANNER_GAP = 6;

/** 6.2: piece together young Alexios's offer (Villehardouin pp. 23-24), garbled on its way from the council tent. */
export class RumourGame extends WordGame<RumourView> {
  private s: RumourState = { order: [], placed: [], arrived: 0, arriveT: 0 };
  /** The piece picked out of turn, blinking red for STORY.RUMOUR.MISTAKE s. */
  private wrong: { id: string; t: number } | null = null;
  /** The input the empty paper's line was last worded for. */
  private wordedFor: boolean | null = null;

  constructor() {
    super(new RumourView());
    this.objective = 'PUT THE GARBLED NEWS IN ORDER';
    // The paper with the six lines stays on the board under it.
    this.ending.won = 'THE WHOLE OFFER, IN ORDER';
  }

  /** The pieces placed so far (scripts/story-smoke.mjs and scripts/screenshot.mjs read them). */
  get placed(): readonly number[] {
    return this.s.placed;
  }

  /** The order the pieces arrive in, drawn from the game's own random numbers. */
  protected begin(): void {
    this.s = newRumour(RUMOUR.length, this.rng);
    this.wrong = null;
  }

  /** Sideways the pieces stand two by two: the arrows go across and down the grid. */
  protected override arrows(): ArrowStep {
    return isLandscape(this.w, this.h) ? (k, n, dir) => gridStep(k, n, 2, dir) : columnStep;
  }

  /**
   * The pieces placed so far, numbered, or how to start (by touch, or with the keys). The keys'
   * line wraps to no more lines than the touch one at any width (tests/wordGames.test.ts): the
   * paper is as tall as it, and on the narrowest upright screens (180 x 291) one more line pushes
   * the last of six pieces off the bottom.
   */
  private get notes(): string {
    if (this.s.placed.length > 0) return this.s.placed.map((k, n) => `${n + 1}. ${RUMOUR[k]}`).join('\n');
    return this.touch ? 'TAP THE PIECES IN THE ORDER THEY HAPPENED...' : 'ARROWS, SPACE: IN THE ORDER THEY HAPPENED...';
  }

  protected rebuild(): void {
    this.wordedFor = this.touch;
    const pieces = rumourWaiting(this.s).map((k) => ({ id: String(k), label: GARBLE[k]! }));
    this.view.build(HEADING, OUT_OF_TURN, this.notes, pieces);
    // Right away, not at the next key: a piece placed from the end of the list must not leave the
    // highlight past it, where the next piece to arrive would light up by itself.
    this.picker.cursor.clamp(this.buttons.length);
  }

  protected play(dt: number, ctx: StoryScene): MiniResult {
    if (this.wrong) {
      this.wrong.t -= dt;
      if (this.wrong.t <= 0) this.wrong = null;
    }
    let changed = this.touch !== this.wordedFor;
    if (rumourTick(this.s, dt, STORY.RUMOUR.ARRIVE_EVERY)) {
      ctx.game.audio.play('click');
      changed = true;
    }
    if (changed) this.rebuild();
    const p = this.pick(ctx);
    if (p) {
      if (rumourPlace(this.s, Number(p.id))) {
        this.wrong = null;
        ctx.game.audio.play('treat');
        this.rebuild();
      } else {
        this.wrong = { id: p.id, t: STORY.RUMOUR.MISTAKE };
        ctx.game.audio.play('empty');
      }
    }
    return rumourDone(this.s) ? 'won' : 'running';
  }

  override redraw(): void {
    this.view.draw(this.picker.cursor, this.time, this.wrong?.id ?? null);
  }

  /** Its end's banner under the paper with the whole offer, where the screen has room; else over the board's middle. */
  override bannerTop(bannerH: number): number | null {
    const y = this.view.paper.y + this.view.paper.h + BANNER_GAP;
    return y + bannerH <= this.h - BANNER_GAP ? y : null;
  }

  /** Autopilot: read for a moment, then tap the piece that comes next (sometimes the wrong one below full skill). */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    const P = STORY.PILOT;
    if (!p.tick('rumour', P.RUMOUR_READ - p.policy.skill * P.RUMOUR_READ_SKILL)) return;
    const next = String(rumourNext(this.s));
    const right = this.buttons.find((b) => b.id === next);
    const wrong = this.buttons.find((b) => b.id !== next);
    const b = wrong && p.random() > P.RUMOUR_RIGHT + P.RUMOUR_RIGHT_SKILL * p.policy.skill ? wrong : right;
    if (b) p.tap(ctx, b.x + b.w / 2, b.y + b.h / 2);
  }
}
