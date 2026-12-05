/**
 * Zampanò's One-Dog Band (pure, tested): six ordinary things whose sounds he remembers, found in
 * the story, and the Professor's radiator that keeps time. The finds are optional: they never touch
 * the story's choices, meters, quotas, fights or the ending, only the band's page in the Wonders
 * Book. The ids are stable save keys, independent of the names shown.
 */
import type { CampaignState } from './model';

/** The six instruments, in the order the story meets them (and the Book shows them). */
export const BAND_IDS = ['echo-bucket', 'squeak-pulley', 'silver-trumpet', 'last-chalk', 'campaign-pot', 'mail-rings'] as const;

export type BandId = (typeof BAND_IDS)[number];

/** What the save keeps: the instruments found, and whether he has struck the radiator in 8.2. */
export interface Band {
  found: BandId[];
  radiator: boolean;
}

export interface Instrument {
  id: BandId;
  /** Its name (the Book's caption). */
  name: string;
  /** The short name on its pad. */
  short: string;
  /** The sound it makes, as written. */
  sound: string;
  /** The Book's line about it. */
  line: string;
  /** The scene where it is found (a locked pad says only the level). */
  scene: string;
}

/** The band's pads, in BAND_IDS order. */
export const INSTRUMENTS: readonly Instrument[] = [
  { id: 'echo-bucket', name: 'ECHO BUCKET', short: 'BUCKET', sound: 'BWOOF', line: 'THE BUCKET SAYS IT BACK, LOWER.', scene: '1.1' },
  { id: 'squeak-pulley', name: 'SQUEAKING PULLEY', short: 'PULLEY', sound: 'EE-YIK', line: 'HE SNIFFED IT. NO ANIMAL INSIDE.', scene: '3.1' },
  { id: 'silver-trumpet', name: 'SILVER TRUMPET', short: 'TRUMPET', sound: 'BAH!', line: 'IT ANSWERS IF YOU BARK FIRST.', scene: '4.1' },
  { id: 'last-chalk', name: 'THE LAST PIECE OF CHALK', short: 'CHALK', sound: 'SKRITCH-KA', line: 'THEY RAN OUT OF CHALK FIRST.', scene: '5.5' },
  { id: 'campaign-pot', name: "THE COOK'S CAMPAIGN POT", short: 'POT', sound: 'KLANG', line: 'THE DENT IS WHERE THE PESTLE GOES.', scene: '7.3' },
  { id: 'mail-rings', name: "ALEAUME'S MAIL RINGS", short: 'RINGS', sound: 'CHIK-A-CHIK', line: 'HE SHOOK OUT THE GRIT. THE RINGS KEPT GOING.', scene: '7.7' },
];

/** The radiator, the band's drummer: struck in 8.2 (its pad says nothing of it before). */
export const RADIATOR = { name: "THE PROFESSOR'S RADIATOR", short: 'RADIATOR', sound: 'TONK', line: 'IT KEEPS TIME. NOBODY ASKED IT TO.', scene: '8.2' } as const;

/** The level a scene belongs to ('3.1' is in level 3). */
export function levelOf(scene: string): number {
  return Number(scene.split('.')[0]);
}

export function isBandId(v: unknown): v is BandId {
  return typeof v === 'string' && (BAND_IDS as readonly string[]).includes(v);
}

export function newBand(): Band {
  return { found: [], radiator: false };
}

/**
 * A band as a save holds it, made safe: only known ids, each once, in the book's order; the
 * radiator only if it is `true`. Anything else (missing, damaged, an older save) is an empty band.
 */
export function cleanBand(raw: unknown): Band {
  const r = (raw && typeof raw === 'object' ? raw : {}) as { found?: unknown; radiator?: unknown };
  const list = Array.isArray(r.found) ? r.found : [];
  return { found: BAND_IDS.filter((id) => list.includes(id)), radiator: r.radiator === true };
}

/** He found an instrument: true the first time, false (and nothing changes) after. */
export function findInstrument(state: CampaignState, id: BandId): boolean {
  if (state.band.found.includes(id)) return false;
  state.band.found = BAND_IDS.filter((b) => b === id || state.band.found.includes(b));
  return true;
}

export function hasInstrument(state: CampaignState, id: BandId): boolean {
  return state.band.found.includes(id);
}

/** He struck the radiator in 8.2: true the first time. */
export function strikeRadiator(state: CampaignState): boolean {
  if (state.band.radiator) return false;
  state.band.radiator = true;
  return true;
}

/**
 * The radiator's knock (8.2): one strike per entry of `rates` (its pitch), the strikes `gaps`
 * seconds apart in turn, so the beat is a little uneven. Pure.
 */
export function radiatorKnock(rates: readonly number[], gaps: readonly number[]): Array<{ at: number; rate: number }> {
  let at = 0;
  return rates.map((rate, k) => {
    if (k > 0 && gaps.length) at += gaps[(k - 1) % gaps.length]!;
    return { at, rate };
  });
}

/** All six instruments found. */
export function bandComplete(band: Band): boolean {
  return BAND_IDS.every((id) => band.found.includes(id));
}

/** The funk loop: all six found and the radiator struck, in either order. */
export function finaleUnlocked(band: Band): boolean {
  return band.radiator && bandComplete(band);
}

/**
 * A finished replay keeps only what it newly earned for the band: the instruments found and the
 * radiator struck are added to the saved campaign; nothing else of the replay (choices, meters,
 * coins, flags, the book's other pages) is. Returns the instruments added (the radiator aside).
 */
export function mergeBand(into: CampaignState, from: Band): BandId[] {
  const added = BAND_IDS.filter((id) => from.found.includes(id) && !into.band.found.includes(id));
  if (added.length) into.band.found = BAND_IDS.filter((id) => into.band.found.includes(id) || added.includes(id));
  if (from.radiator) into.band.radiator = true;
  return added;
}
