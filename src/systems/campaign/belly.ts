/**
 * What the treats did (pure, tested): treats stay the collectible in the dream too, a dog dreaming
 * of food, with the Green Zone's digestion (systems/player/needs.ts). The save keeps the treats he
 * has eaten, the poops and the bullies barked off them (the Wonders Book counts them), and the
 * digestion meter, so his belly goes on from one scene to the next as it would through a day.
 * Outside the story's choices, meters, quotas and ending, like the band and the kit.
 */
import { DIGESTION } from '../../config';

export interface Belly {
  /** Treats eaten in the story's walks (the Green Zone walk keeps its own count). */
  treats: number;
  /** Poops, the same way. */
  poops: number;
  /** Bullies in costume he barked off his treats (the dream's walks). */
  shooed: number;
  /** The digestion meter carried over (0 up to twice DIGESTION.MAX, as `Digestion` holds it). */
  digestion: number;
}

export function newBelly(): Belly {
  return { treats: 0, poops: 0, shooed: 0, digestion: 0 };
}

/** A whole count, 0 or more; anything else is 0. */
function count(v: unknown): number {
  return typeof v === 'number' && Number.isFinite(v) && v > 0 ? Math.floor(v) : 0;
}

/**
 * A belly as a save holds it, made safe: whole counts, the meter within what `Digestion` holds.
 * Anything else (missing, damaged, a save from before the treats) is an empty belly.
 */
export function cleanBelly(raw: unknown): Belly {
  const r = (raw && typeof raw === 'object' ? raw : {}) as Partial<Record<keyof Belly, unknown>>;
  const d = typeof r.digestion === 'number' && Number.isFinite(r.digestion) ? r.digestion : 0;
  return { treats: count(r.treats), poops: count(r.poops), shooed: count(r.shooed), digestion: Math.max(0, Math.min(DIGESTION.MAX * 2, d)) };
}
