import { describe, expect, it } from 'vitest';
import {
  letterButtons,
  letterDefault,
  letterOutcome,
  letterPick,
  letterText,
  newLetter,
  slotId,
  slotOf,
  stepWord,
  type LetterSlot,
} from '../src/systems/story/letter';
import { newRumour, rumourDone, rumourNext, rumourPlace, rumourTick, rumourWaiting, shuffled } from '../src/systems/story/rumour';

/** A random source that returns `values` in turn (the last one over and over). */
function seq(...values: number[]): () => number {
  let k = 0;
  return () => values[Math.min(k++, values.length - 1)]!;
}

describe("5.4 the letter's rules", () => {
  const SLOTS: LetterSlot[] = [
    { before: 'AT ZARA WE ', options: ['A', 'B', 'C'] },
    { before: ', BY ', options: ['NECESSITY', 'THE DEBT'] },
  ];
  const COUNTS = SLOTS.map((s) => s.options.length);

  it('starts at the writing table, every slot on its first word, with the slots and SEND to press', () => {
    const s = newLetter(2);
    expect(s).toEqual({ picks: [0, 0], phase: 'write', sent: 0 });
    expect(letterButtons(s)).toEqual(['slot0', 'slot1', 'send']);
    expect(letterDefault(s)).toBe('send');
    expect(letterText(SLOTS, s.picks)).toBe('AT ZARA WE A, BY NECESSITY.');
  });

  it('steps a word on or back, wrapping round both ways', () => {
    expect(stepWord(0, 4, false)).toBe(1);
    expect(stepWord(3, 4, false)).toBe(0);
    expect(stepWord(0, 4, true)).toBe(3);
    expect(stepWord(2, 4, true)).toBe(1);
    expect(slotId(2)).toBe('slot2');
    expect(slotOf('slot2')).toBe(2);
    expect(slotOf('send')).toBe(-1);
    expect(slotOf('slotx')).toBe(-1);
  });

  it('changes words while writing, sends, goes back to the table, and ends when the answer is heard out', () => {
    const s = newLetter(2);
    expect(letterPick(s, 'slot1', COUNTS)).toBe('word');
    expect(s.picks).toEqual([0, 1]);
    expect(letterPick(s, 'slot0', COUNTS, true)).toBe('word');
    expect(s.picks).toEqual([2, 1]);
    expect(letterText(SLOTS, s.picks)).toBe('AT ZARA WE C, BY THE DEBT.');
    // HEAR THE ANSWER OUT belongs to the answer: nothing while writing.
    expect(letterPick(s, 'accept', COUNTS)).toBe(null);
    expect(letterPick(s, 'send', COUNTS)).toBe('sent');
    expect(s).toMatchObject({ phase: 'answer', sent: 1 });
    expect(letterButtons(s)).toEqual(['again', 'accept']);
    expect(letterDefault(s)).toBe('accept');
    // The words cannot change while the answer is read.
    expect(letterPick(s, 'slot0', COUNTS)).toBe(null);
    expect(s.picks).toEqual([2, 1]);
    expect(letterPick(s, 'again', COUNTS)).toBe('again');
    expect(s.phase).toBe('write');
    expect(letterPick(s, 'send', COUNTS)).toBe('sent');
    expect(s.sent).toBe(2);
    expect(letterPick(s, 'accept', COUNTS)).toBe('accepted');
  });

  it('names the debt only with that word in that slot', () => {
    const debt = { slot: 1, word: 1 };
    expect(letterOutcome([0, 1], debt)).toBe('named');
    expect(letterOutcome([2, 1], debt)).toBe('named');
    expect(letterOutcome([1, 0], debt)).toBe('necessity');
    expect(letterOutcome([0, 3], debt)).toBe('necessity');
  });
});

describe("6.2 the rumour's rules", () => {
  it('shuffles from the last index, one draw a swap, into an order of every piece', () => {
    // Every draw 0: each piece swapped with the first; they arrive 1, 2, 3, 4, 5, 0.
    expect(shuffled(6, seq(0))).toEqual([1, 2, 3, 4, 5, 0]);
    // Every draw near 1: nothing moves.
    expect(shuffled(6, seq(0.99))).toEqual([0, 1, 2, 3, 4, 5]);
    expect(shuffled(6, seq(0.99, 0.99, 0.99, 0.99, 0))).toEqual([1, 0, 2, 3, 4, 5]);
    let draws = 0;
    const order = shuffled(6, () => {
      draws++;
      return 0.37;
    });
    expect(draws).toBe(5);
    expect([...order].sort()).toEqual([0, 1, 2, 3, 4, 5]);
  });

  it('brings the first piece at once, then one every `every` seconds, and no more than there are', () => {
    const s = newRumour(3, seq(0.99));
    const arrivals: number[] = [];
    for (let k = 0; k < 40; k++) if (rumourTick(s, 0.25, 1)) arrivals.push(k);
    expect(arrivals).toEqual([0, 4, 8]);
    expect(s.arrived).toBe(3);
    expect(rumourWaiting(s)).toEqual([0, 1, 2]);
  });

  it('places the pieces in the order they happened only, and is whole when every one is placed', () => {
    const s = newRumour(3, seq(0)); // they arrive 1, 2, 0
    rumourTick(s, 0, 1);
    expect(rumourWaiting(s)).toEqual([1]);
    // Piece 1 came later than piece 0; piece 0 has not arrived yet.
    expect(rumourPlace(s, 1)).toBe(false);
    expect(rumourPlace(s, 0)).toBe(false);
    rumourTick(s, 1, 1);
    rumourTick(s, 1, 1);
    expect(rumourWaiting(s)).toEqual([1, 2, 0]);
    expect(rumourNext(s)).toBe(0);
    expect(rumourPlace(s, 2)).toBe(false);
    expect(rumourPlace(s, 0)).toBe(true);
    expect(rumourWaiting(s)).toEqual([1, 2]);
    expect(rumourPlace(s, 0)).toBe(false);
    expect(rumourPlace(s, 1)).toBe(true);
    expect(rumourDone(s)).toBe(false);
    expect(rumourPlace(s, 2)).toBe(true);
    expect(s.placed).toEqual([0, 1, 2]);
    expect(rumourDone(s)).toBe(true);
    expect(rumourWaiting(s)).toEqual([]);
  });
});
