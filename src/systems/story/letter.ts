/**
 * 5.4, the barons' letter to Rome, pure (the game: story/minigames/words.ts LetterGame; tested in
 * tests/wordRules.test.ts). The letter is written from the words on the writing table: each slot
 * holds one of its words, stepped on or back and wrapping round. READ IT ALOUD AND SEND IT sends
 * it and the answer comes back from Rome; WRITE IT AGAIN goes back to the table; HEAR THE ANSWER
 * OUT ends it. It cannot be lost. The whole letter reads honest, mixed or excusing (`letterTone`):
 * each slot's word either owns what was done (`LetterSlot.owns`) or excuses it, and the letter is
 * honest when every word owns it, excusing when none does. `named` / `necessity` (letterOutcome)
 * stays the second word's alone: the letter named the debt if one slot holds one word (the
 * script's DEBT), else it pleaded necessity.
 */

/** One slot of the letter: the text before it, then the words it can hold. */
export interface LetterSlot {
  readonly before: string;
  readonly options: readonly string[];
  /** The words that own what was done (the deed, its cause, the penance); the others excuse it. None: no word owns it. */
  readonly owns?: readonly number[];
}

/** Writing at the table, or the answer from Rome come back. */
export type LetterPhase = 'write' | 'answer';

export interface LetterState {
  /** Each slot's word: an index into its options. */
  readonly picks: number[];
  phase: LetterPhase;
  /** Letters sent so far (the answer is numbered by it). */
  sent: number;
}

/** What a pick did: a word changed, the letter sent, back to the table, the answer heard out (the end), or nothing. */
export type LetterEvent = 'word' | 'sent' | 'again' | 'accepted' | null;

/** How the letter ended: the debt named outright, or necessity pleaded. */
export type LetterOutcome = 'named' | 'necessity';

/** How the whole letter reads: every word owns what was done, some do, or none (it excuses it). */
export type LetterTone = 'honest' | 'mixed' | 'excusing';

export function newLetter(slots: number): LetterState {
  return { picks: Array.from({ length: slots }, () => 0), phase: 'write', sent: 0 };
}

/** The button of slot `k` (`slot0`, `slot1`...; the ids scripts/story-smoke.mjs presses). */
export function slotId(k: number): string {
  return `slot${k}`;
}

/** The slot a button changes, or -1 (SEND, WRITE IT AGAIN, HEAR THE ANSWER OUT). */
export function slotOf(id: string): number {
  return /^slot\d+$/.test(id) ? Number(id.slice(4)) : -1;
}

/** The buttons of the phase, top to bottom: the slots then SEND; or WRITE IT AGAIN then HEAR THE ANSWER OUT. */
export function letterButtons(s: LetterState): string[] {
  return s.phase === 'write' ? [...s.picks.map((_, k) => slotId(k)), 'send'] : ['again', 'accept'];
}

/** The button a confirm key lights up first, while no highlight shows: SEND, then HEAR THE ANSWER OUT. */
export function letterDefault(s: LetterState): string {
  return s.phase === 'write' ? 'send' : 'accept';
}

/** Word `pick` of `count`, one on (or one back), wrapping round. */
export function stepWord(pick: number, count: number, back: boolean): number {
  return (pick + (back ? count - 1 : 1)) % count;
}

/**
 * Button `id` picked (`back`: a slot stepped backwards): what it did. `counts` is each slot's
 * number of words. A button of the other phase does nothing.
 */
export function letterPick(s: LetterState, id: string, counts: readonly number[], back = false): LetterEvent {
  if (s.phase === 'write') {
    const k = slotOf(id);
    if (k >= 0 && k < s.picks.length) {
      s.picks[k] = stepWord(s.picks[k]!, counts[k]!, back);
      return 'word';
    }
    if (id === 'send') {
      s.sent++;
      s.phase = 'answer';
      return 'sent';
    }
    return null;
  }
  if (id === 'again') {
    s.phase = 'write';
    return 'again';
  }
  return id === 'accept' ? 'accepted' : null;
}

/** The letter as it stands: each slot's text, then its word, and a full stop. */
export function letterText(slots: readonly LetterSlot[], picks: readonly number[]): string {
  return slots.map((s, k) => `${s.before}${s.options[picks[k]!]}`).join('') + '.';
}

/** Named if slot `debt.slot` holds word `debt.word`, else necessity. */
export function letterOutcome(picks: readonly number[], debt: { readonly slot: number; readonly word: number }): LetterOutcome {
  return picks[debt.slot] === debt.word ? 'named' : 'necessity';
}

/** How many of the letter's words own what was done (a slot without `owns` never does). */
export function letterOwned(slots: readonly LetterSlot[], picks: readonly number[]): number {
  return slots.filter((s, k) => s.owns?.includes(picks[k]!) ?? false).length;
}

/** The whole letter: honest if every word owns what was done, excusing if none does, else mixed. */
export function letterTone(slots: readonly LetterSlot[], picks: readonly number[]): LetterTone {
  const n = letterOwned(slots, picks);
  return n === slots.length ? 'honest' : n === 0 ? 'excusing' : 'mixed';
}
