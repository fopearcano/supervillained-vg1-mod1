import type { Input } from '../../core/input';
import type { Button } from '../../ui/minigames/buttonList';
import { columnStep, tapHit, type ArrowDir } from '../../ui/widgets/pickList';

/*
 * Taps and keys over a list of text buttons: the word games' (story/minigames/words.ts, which
 * re-exports these) and the TRY AGAIN / GO ON of a lost beat game (retryChoice.ts). In a file of
 * its own so the mini-game frame can use it without importing the word games, which extend it.
 */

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
