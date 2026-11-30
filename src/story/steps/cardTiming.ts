/** How long a card stays up, and whether it shows TAP (pure: tests/cards.test.ts). */
import { STORY } from '../../config';

export interface CardTiming {
  /** Seconds before the card closes by itself (undefined: it waits for a tap). */
  seconds: number | undefined;
  /** The blinking TAP under the card. */
  showTap: boolean;
}

/**
 * A card's timing from what it says and the `seconds` its script asked for. An untimed card waits
 * for a tap, as before. A timed card of STORY.CARD_READ.MIN_CHARS or more that would close before
 * it can be read is lengthened to its reading time, with TAP shown (a tap still closes it); if
 * that time is over TAP_ABOVE seconds, it waits for a tap instead. Short cards keep their time.
 */
export function cardTiming(big: string, small: string, seconds: number | undefined): CardTiming {
  if (seconds === undefined) return { seconds: undefined, showTap: true };
  const R = STORY.CARD_READ;
  const n = `${big} ${small}`.trim().length;
  const need = R.BASE + n / R.CPS;
  if (n < R.MIN_CHARS || need <= seconds) return { seconds, showTap: false };
  if (need > R.TAP_ABOVE) return { seconds: undefined, showTap: true };
  return { seconds: need, showTap: true };
}
