/**
 * The story campaign's persistent state and its rules (pure, unit-tested).
 *
 * Meters (VG1 "systems taken from the board", re-anchored by the Fourth Crusade rewrite):
 *  - Commozione: filled by weeping, wonder and caring; big actions spend it; an unmoved Zampanò
 *    cannot act.
 *  - Supervillain: character; rises with nerve, comradeship and kept oaths. When full he cannot
 *    be pushed off the lawn.
 *  - Grace: the forms he swore to or was given (his vow, the pope's prohibition at Zara, the oath
 *    before the assault, declaring what he picks up). Breaking a form costs Grace even when every
 *    authority forgives. It measures his observance, not divine favour.
 *  - Standing: what the camp and its leaders think of him (dissent costs standing, not the level).
 */
export type MeterKey = 'commozione' | 'supervillain' | 'grace' | 'standing';

export type Ability = 'cross' | 'knight' | 'sermon';

export type FlagValue = string | number | boolean;

export interface Effects {
  commozione?: number;
  supervillain?: number;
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
  /** Meraviglia: marvels found by looking. Each one becomes an object at home in 8.2. */
  marvels: string[];
  /** Things he carries home: the fresco, the identity card... */
  items: string[];
  /** Values learned (Comradeship, Physical courage, Kept oaths, An honest share, Resistance). */
  values: string[];
  /** The one line per dream scene that makes no sense, and is remembered. */
  remembered: string[];
  /** Scraps of the Professor's lecture, sniffed out in the study (1.2). */
  shards: string[];
}

/** Save format: 2 = the Fourth Crusade dream (docs/STORY.md); 1 = the earlier anthology dream. */
export const STORY_VERSION = 2;

/** A one-time message shown before the story continues. */
export type StoryNotice = 'dream-rewritten';

export interface CampaignState {
  version: 2;
  completed: string[];
  meters: Record<MeterKey, number>;
  flags: Record<string, FlagValue>;
  book: Book;
  abilities: Ability[];
  coins: number;
  /** Seconds played (story scenes and the Green Zone walk; replays not counted). */
  playTime: number;
  /** When it was last saved (ms since 1970), null before the first save. */
  savedAt: number | null;
  /** Shown once on CONTINUE or the story menu, then cleared (see migrateV1). */
  notice: StoryNotice | null;
}

/** A human-readable change, used for popups ("+10 COMMOZIONE"). */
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
