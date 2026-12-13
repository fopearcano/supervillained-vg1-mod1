import { isLandscape } from '../../core/app/display';
import { STORY } from '../../config';
import type { Effects } from '../../systems/campaign/model';
import {
  letterButtons,
  letterDefault,
  letterOutcome,
  letterPick,
  letterText,
  letterTone,
  newLetter,
  slotId,
  slotOf,
  type LetterSlot,
  type LetterState,
  type LetterTone,
} from '../../systems/story/letter';
import type { MiniTally } from '../../systems/story/miniGrade';
import { newRumour, rumourDone, rumourNext, rumourPlace, rumourTick, rumourWaiting, type RumourState } from '../../systems/story/rumour';
import { gridStep } from '../../ui/story/storyLayout';
import { columnStep } from '../../ui/widgets/pickList';
import { C } from '../../ui/widgets/retro';
import type { Button } from '../../ui/minigames/buttonList';
import { LetterView, RumourView, type LetterRow, type WordView } from '../../ui/minigames/wordsView';
import type { Autopilot, PilotPolicy } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { ButtonPicker, type ArrowStep, type Picked, type PickOptions } from './buttonPicker';
import { MiniGame, type MiniResult } from './miniGame';

// The buttons' picker moved to buttonPicker.ts (the frame's TRY AGAIN / GO ON uses it too); still
// reached from here by the tests and the views.
export { ButtonPicker, KeyCursor, type ArrowStep, type Picked, type PickOptions } from './buttonPicker';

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

/**
 * The barons' writing table (ADAPTATION): each slot's words either own what was done at Zara
 * (`owns`) or excuse it, and the whole letter is read for it (letterTone: honest, mixed, excusing).
 * Slot 1 also pleads necessity or names the debt outright (DEBT, the `letter` flag).
 */
export const LETTER_SLOTS: readonly LetterSlot[] = [
  // The deed. TOOK THE CITY owns it; WERE COMPELLED excuses it by compulsion, CORRECTED THE CITY by
  // a euphemism, STAYED A WHILE by evasion.
  { before: 'HOLY FATHER, AT ZARA WE ', options: ['WERE COMPELLED', 'TOOK THE CITY', 'CORRECTED THE CITY', 'STAYED A WHILE'], owns: [1] },
  // Its cause. OUR DEBT TO VENICE owns it; NECESSITY, THE WINTER and A MISUNDERSTANDING excuse it (a
  // necessity, the season, a mistake).
  { before: ', BY ', options: ['NECESSITY', 'OUR DEBT TO VENICE', 'THE WINTER', 'A MISUNDERSTANDING'], owns: [1] },
  // The penance. PENITENT and DEEPLY SORRY own it; AVAILABLE FOR PENANCE offers it as a service,
  // STILL PILGRIMS puts a claim in place of a confession.
  { before: '. WE ARE ', options: ['PENITENT', 'DEEPLY SORRY', 'AVAILABLE FOR PENANCE', 'STILL PILGRIMS'], owns: [0, 1] },
];
const COUNTS = LETTER_SLOTS.map((s) => s.options.length);

/** The version read aloud names the city and the debt outright: OUR DEBT TO VENICE in slot 1. */
const DEBT = { slot: 1, word: 1 } as const;

/**
 * The autopilot's letter for each `--choice`, one word per slot (no random draw): `first` the honest
 * letter, `random` today's taps (the first word stepped on: half-honest), `last` a letter of excuses.
 */
const LETTER_PILOT: Readonly<Record<PilotPolicy['choice'], readonly number[]>> = {
  first: [1, 1, 0],
  random: [1, 0, 0],
  last: [0, 0, 3],
};

/** What a letter is worth, by how it reads (the scene's level data: ch5.ts). */
export interface LetterOptions {
  readonly rewards?: Readonly<Record<LetterTone, Effects>>;
}

/** The buttons' labels and colours (the slots show their word between < and >). */
const LETTER_BUTTONS: Record<string, { label: string; color: string }> = {
  send: { label: 'READ IT ALOUD AND SEND IT', color: C.yellow },
  again: { label: 'WRITE IT AGAIN', color: C.cyan },
  accept: { label: 'HEAR THE ANSWER OUT', color: C.green },
};

/**
 * 5.4: assemble the barons' account from the words on their writing table and read it aloud.
 * The whole letter counts: it owns what was done at Zara, or excuses it, or something between
 * (letterTone), and pays what the scene gives that reading (`rewards`, applied here, as the answer
 * is heard out: the frame's own `won` stays unset). "Necessity" or the debt named outright is the
 * `letter` flag, as before; the reply that comes back from Rome is the same whatever was written,
 * in two versions (Villehardouin: the pilgrims absolved; Clari 15: everyone, the Venetians too). A
 * word is changed by a tap (its left third: back one word) or, highlighted, by < > or a confirm key.
 */
export class LetterGame extends WordGame<LetterView> {
  private s: LetterState = newLetter(LETTER_SLOTS.length);
  /** What each reading of the letter pays (none given: only the flags are set). */
  private readonly rewards: Readonly<Record<LetterTone, Effects>>;

  constructor(opts: LetterOptions = {}) {
    super(new LetterView());
    this.rewards = opts.rewards ?? { honest: {}, mixed: {}, excusing: {} };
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
    this.s = newLetter(LETTER_SLOTS.length);
  }

  protected rebuild(): void {
    const rows: LetterRow[] = letterButtons(this.s).map((id) => {
      const k = slotOf(id);
      return k >= 0 ? { id, label: `< ${LETTER_SLOTS[k]!.options[this.s.picks[k]!]} >`, color: C.cyan } : { id, ...LETTER_BUTTONS[id]! };
    });
    this.view.build(rows, letterText(LETTER_SLOTS, this.s.picks), this.s.phase === 'answer' ? this.answer : null);
  }

  protected play(_dt: number, ctx: StoryScene): MiniResult {
    const p = this.pick(ctx, { first: letterDefault(this.s), steps: (id) => slotOf(id) >= 0 });
    if (!p) return 'running';
    ctx.game.audio.play('click');
    const e = letterPick(this.s, p.id, COUNTS, p.back);
    if (e === 'accepted') {
      const tone = letterTone(LETTER_SLOTS, this.s.picks);
      const fx = this.rewards[tone];
      ctx.apply({ ...fx, flags: { ...fx.flags, letter: letterOutcome(this.s.picks, DEBT), letterTone: tone } });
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
   * Autopilot: writes its `--choice`'s letter (LETTER_PILOT), a word at a time the shorter way round
   * (a tap on a word's left third steps it back), then sends it and hears the answer out, a button
   * every STORY.PILOT.LETTER_EVERY s. No random draw.
   */
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    if (this.guardT > 0 || !p.tick('letter', STORY.PILOT.LETTER_EVERY)) return;
    const want = LETTER_PILOT[p.policy.choice];
    let id = 'accept';
    let back = false;
    if (this.s.phase === 'write') {
      const k = this.s.picks.findIndex((pick, j) => pick !== want[j]);
      if (k < 0) id = 'send';
      else {
        id = slotId(k);
        const [pick, w, n] = [this.s.picks[k]!, want[k]!, COUNTS[k]!];
        back = (pick - w + n) % n < (w - pick + n) % n;
      }
    }
    const b = this.buttons.find((q) => q.id === id);
    if (b) p.tap(ctx, back ? b.x + b.w / 6 : b.x + b.w / 2, b.y + b.h / 2);
  }
}

// ---------------------------------------------------------------------------- rumour

/**
 * The offer's pieces in the order the envoys put it to the barons (Villehardouin pp. 23-25, the
 * scene's source): who asks and what for, then the terms, obedience to Rome first, then the
 * money, the food, the men. A player who knows the chronicle places them as it tells them.
 */
const RUMOUR = [
  'YOUNG ALEXIOS, SON OF THE DEPOSED EMPEROR ISAAC II',
  '"HELP ME PUT MY FATHER BACK ON HIS THRONE"',
  '"THE GREEK CHURCH WILL OBEY ROME"',
  '"TWO HUNDRED THOUSAND MARKS"',
  '"FOOD FOR THE WHOLE HOST FOR A YEAR"',
  '"TEN THOUSAND MEN FOR EGYPT, FIVE HUNDRED KNIGHTS FOR LIFE"',
];

const GARBLE: Record<number, string> = {
  0: 'ALEXIOS... ISAAC... DEPOSED?',
  1: '...FATHER... THRONE... HELP?',
  2: '...GREEKS... CHURCH... ROME?',
  3: '...TWO HUNDRED... THOUSAND?',
  4: '...FOOD... A WHOLE YEAR?',
  5: '...MEN... EGYPT... KNIGHTS?',
};

const HEADING = "ALEXIOS'S PROMISE, AS IT REACHED HIM";
/** In the heading's place while a piece picked out of turn blinks red. */
const OUT_OF_TURN = 'GARBLED: THAT CAME LATER';
/**
 * The end's lines, each one line on the narrowest board (bannerTextWidth(180), 18 letters): the
 * whole offer with one slip at most (STORY.RUMOUR.CLEAN), or in order at last after more.
 */
const WON_CLEAN = 'THE WHOLE OFFER';
const WON_ROUGH = 'IN ORDER, AT LAST';
/**
 * The end's banner stands this far above the notes' first line (px), in the heading's place:
 * upright a story notice rises from UPRIGHT_NOTICE_TOP (the notes' first line, y 84) to 6 px
 * above it, and the plate stays clear of it.
 */
const BANNER_CLEAR = 6;

/** 6.2: piece together young Alexios's offer (Villehardouin pp. 23-25), garbled on its way from the council tent. */
export class RumourGame extends WordGame<RumourView> {
  private s: RumourState = { order: [], placed: [], arrived: 0, arriveT: 0, mistakes: 0, tried: [] };
  /** The piece picked out of turn, blinking red for STORY.RUMOUR.MISTAKE s. */
  private wrong: { id: string; t: number } | null = null;
  /** The input the empty paper's line was last worded for. */
  private wordedFor: boolean | null = null;

  constructor() {
    super(new RumourView());
    this.objective = 'PUT THE GARBLED NEWS IN ORDER';
    // Over the heading's place, the paper with the six lines under it (bannerTop); a rough win (more
    // slips than STORY.RUMOUR.CLEAN) says its own line on the yellow plate, one line as the clean one.
    this.ending.won = WON_CLEAN;
    this.ending.rough = WON_ROUGH;
  }

  /** The pieces placed so far (scripts/story-smoke.mjs and scripts/screenshot.mjs read them). */
  get placed(): readonly number[] {
    return this.s.placed;
  }

  /** Its slips (pieces picked out of turn, once each while the same piece is next) against STORY.RUMOUR.CLEAN. */
  override tally(): MiniTally {
    return { mistakes: this.s.mistakes, clean: STORY.RUMOUR.CLEAN, line: `${this.s.mistakes} SLIPS` };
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
   * paper is as tall as it, and on the narrowest upright screens (192 x 310; narrower only on a
   * window under 192 device px) one more line pushes the last of six pieces off the bottom.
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
        // The list reflows under the finger: the second tap of a double tap would land on another
        // piece and count as a slip. Taps and confirm keys wait STORY.CHOICE_GUARD (the arrows not).
        this.hold();
      } else {
        this.wrong = { id: p.id, t: STORY.RUMOUR.MISTAKE };
        ctx.game.audio.play('empty');
      }
    }
    return rumourDone(this.s) ? 'won' : 'running';
  }

  override redraw(): void {
    this.view.draw(this.picker.cursor, this.time, this.wrong?.id ?? null, rumourDone(this.s));
  }

  /**
   * Its end's banner in the heading's place, above the paper with the whole offer (the heading is
   * hidden then): upright y 58 to 78 for a one-line plate; sideways the frame keeps it under the
   * HUD's band, 52 to 72, the notes starting at 74. It never covers the offer.
   */
  override bannerTop(bannerH: number): number {
    return this.view.notesTop - BANNER_CLEAR - bannerH;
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
