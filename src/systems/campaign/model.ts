/**
 * The story campaign's persistent state and its rules (pure, unit-tested).
 *
 * Meters (VG1 "systems taken from the board", re-anchored by the Fourth Crusade rewrite):
 *  - Sentiment (formerly Commozione): filled by weeping, wonder and caring; big actions spend it;
 *    an unmoved Zampanò cannot act.
 *  - Supervillained (formerly Supervillain): character, what a knight is made of; rises with
 *    courage, comradeship and kept oaths. It stops at 99 in the dream and is full (100) only after
 *    it; he cannot leave the dream below 90 (7.9), and from 90 he cannot be pushed off the lawn.
 *  - Grace: the forms he swore to or was given (his vow, the pope's prohibition at Zara, the oath
 *    before the assault, declaring what he picks up). Breaking a form costs Grace even when every
 *    authority forgives. It measures his observance, not divine favour.
 *  - Standing: what the camp and its leaders think of him (dissent costs standing, not the level).
 */
import type { Band } from './band';
import type { Belly } from './belly';
import type { Kit } from './kit';

export type MeterKey = 'sentiment' | 'supervillained' | 'grace' | 'standing';

/** `knight`: sword and shield (2.3). (Version 2 had `cross`, the rag cross of the old 1.5.) */
export type Ability = 'knight' | 'sermon';

export type FlagValue = string | number | boolean;

export interface Effects {
  sentiment?: number;
  supervillained?: number;
  grace?: number;
  standing?: number;
  flags?: Record<string, FlagValue>;
  marvel?: string | string[];
  item?: string;
  value?: string;
  remembered?: string;
  shard?: string;
  unlock?: Ability;
  coins?: number;
}

export interface Book {
  /** Wonders Book: marvels found by looking. Each one becomes an object at home in 8.2. */
  marvels: string[];
  /** Things he carries home: the fresco, the identity card... */
  items: string[];
  /** Values learned (Comradeship, Physical courage, Kept oaths, An honest share, Resistance). */
  values: string[];
  /** The one line per dream scene that makes no sense, and is remembered. */
  remembered: string[];
  /** The knight's lessons he takes to heart under the Professor's lecture (1.2; key kept from v2's lecture scraps). */
  shards: string[];
}

/**
 * Save format: 3 = Level 1 rewritten (the knight's lessons in 1.2, Santina's ball in 1.4, the dog
 * bed in 1.5) and the meters renamed (Sentiment, Supervillained); 2 = the Fourth Crusade dream
 * (docs/STORY.md); 1 = the earlier anthology dream. Migrations: core/state/campaignSave.ts.
 */
export const STORY_VERSION = 3;

/** A one-time message shown before the story continues. */
export type StoryNotice = 'dream-rewritten' | 'level1-rewritten';

export interface CampaignState {
  version: 3;
  completed: string[];
  meters: Record<MeterKey, number>;
  flags: Record<string, FlagValue>;
  book: Book;
  /**
   * The One-Dog Band (systems/campaign/band.ts): optional finds, outside the story's choices and
   * meters. Added inside version 3 (older saves open with an empty band); a replay keeps them.
   */
  band: Band;
  /**
   * The knight's kit (systems/campaign/kit.ts): pieces found by the nose on the dream errands'
   * stages, optional like the band's finds. Added inside version 3 (older saves open with none).
   */
  kit: Kit;
  /**
   * The treats eaten in the story's walks, the poops and the digestion carried from scene to scene
   * (systems/campaign/belly.ts). Added inside version 3 (older saves open with an empty belly).
   */
  belly: Belly;
  abilities: Ability[];
  coins: number;
  /** Seconds played (story scenes and the Green Zone walk; replays not counted). */
  playTime: number;
  /** When it was last saved (ms since 1970), null before the first save. */
  savedAt: number | null;
  /** Shown once on CONTINUE or the story menu, then cleared (see migrateV1, migrateV2). */
  notice: StoryNotice | null;
}

/** A human-readable change, used for popups ("+10 SENTIMENT"). */
export interface Change {
  label: string;
  positive: boolean;
}

/**
 * The 7.8 choice decides the ending: he called the pilgrims to their oath himself (THE KNIGHT), or
 * stood silent while Niketas did (THE WITNESS; internal key "alpha", kept for save compatibility).
 */
export type Ending = 'knight' | 'alpha';

/** Grace, as the telling in 8.2 and the ending show it. */
export type GraceTier = 'high' | 'mid' | 'low';
