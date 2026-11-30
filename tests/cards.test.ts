import { describe, expect, it } from 'vitest';
import { STORY } from '../src/config';
import { cardTiming } from '../src/story/steps/cardTiming';

const R = STORY.CARD_READ;
/** A card whose big + ' ' + small text is `n` characters long. */
const ofLength = (n: number) => ({ big: 'TITLE', small: 'X'.repeat(n - 'TITLE '.length) });

describe('card timing (STORY.CARD_READ)', () => {
  it('an untimed card waits for a tap, as before', () => {
    expect(cardTiming('THE END', '', undefined)).toEqual({ seconds: undefined, showTap: true });
    expect(cardTiming('SWORD AND SHIELD', 'X'.repeat(200), undefined)).toEqual({ seconds: undefined, showTap: true });
  });

  it('a short card keeps its time and shows no TAP (1.1 CLONK, 37-character line at 1.6 s)', () => {
    const line = 'SOMETHING HAS COME DOWN OVER HIS HEAD';
    expect(line.length).toBe(37);
    expect(cardTiming('CLONK', line, 1.6)).toEqual({ seconds: 1.6, showTap: false });
    // Just under MIN_CHARS: unchanged whatever its time.
    const c = ofLength(R.MIN_CHARS - 1);
    expect(cardTiming(c.big, c.small, 0.9)).toEqual({ seconds: 0.9, showTap: false });
  });

  it('a long card that already lasts its reading time keeps it, with no TAP', () => {
    const c = ofLength(70);
    const need = R.BASE + 70 / R.CPS;
    expect(cardTiming(c.big, c.small, need)).toEqual({ seconds: need, showTap: false });
    expect(cardTiming(c.big, c.small, 5.5)).toEqual({ seconds: 5.5, showTap: false });
  });

  it('a long card too short to read is lengthened to its reading time, with TAP (61 characters at 2 s)', () => {
    const t = cardTiming('A TOURNAMENT IN CHAMPAGNE', 'A PREACHER HAS TAKEN OVER THE FIELD', 2);
    expect('A TOURNAMENT IN CHAMPAGNE A PREACHER HAS TAKEN OVER THE FIELD'.length).toBe(61);
    expect(t.showTap).toBe(true);
    expect(t.seconds).toBeCloseTo(R.BASE + 61 / R.CPS, 6);
    expect(t.seconds).toBeCloseTo(4.39, 2);
    // Exactly MIN_CHARS counts as long.
    const c = ofLength(R.MIN_CHARS);
    expect(cardTiming(c.big, c.small, 1).seconds).toBeCloseTo(R.BASE + R.MIN_CHARS / R.CPS, 6);
  });

  it('a card that would need more than TAP_ABOVE seconds waits for a tap (2.3 SWORD AND SHIELD, 163 characters at 3.6 s)', () => {
    const small =
      'SWIPE UP OVER THE BUTTONS TO STRIKE (U), SWIPE DOWN TO RAISE THE SHIELD (I, HOLD IT). THE SMALL BUTTON BY THE ROUND ONE SWITCHES WHAT IT DOES (Q).';
    expect(`SWORD AND SHIELD ${small}`.length).toBe(163);
    expect(cardTiming('SWORD AND SHIELD', small, 3.6)).toEqual({ seconds: undefined, showTap: true });
    // The edge: TAP_ABOVE itself is still a timed card.
    const atEdge = Math.round((R.TAP_ABOVE - R.BASE) * R.CPS);
    const c = ofLength(atEdge);
    expect(cardTiming(c.big, c.small, 2).seconds).toBeLessThanOrEqual(R.TAP_ABOVE);
    const over = ofLength(atEdge + 2);
    expect(cardTiming(over.big, over.small, 2)).toEqual({ seconds: undefined, showTap: true });
  });

  it('counts the text without surrounding spaces (a card with only a small line)', () => {
    const small = 'X'.repeat(R.MIN_CHARS - 1);
    // '' + ' ' + small trims to MIN_CHARS - 1 characters: short, unchanged.
    expect(cardTiming('', small, 1)).toEqual({ seconds: 1, showTap: false });
  });
});
