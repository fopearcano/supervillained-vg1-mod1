/** The campaign in localStorage: load (with the v1 and v2 migrations), attempts, save, reset. */
import { STORY } from '../../config';
import { type CampaignState, type MeterKey, STORY_VERSION } from '../../systems/campaign/model';
import { LAST_DREAM_SCENE, METER_START, newCampaign } from '../../systems/campaign/rules';
import { cleanBand } from '../../systems/campaign/band';
import { cleanBelly } from '../../systems/campaign/belly';
import { cleanKit } from '../../systems/campaign/kit';
import { storage } from './storage';

const KEY = 'story';

/** Where a version-1 save is kept, untouched, when it is migrated. */
export const V1_BACKUP_KEY = 'story-v1-backup';

/** Where a version-2 save is kept, untouched, when it is migrated. */
export const V2_BACKUP_KEY = 'story-v2-backup';

/**
 * Where a save of a version this game does not know (written by a newer game, or damaged) is
 * kept, untouched, before a fresh campaign replaces it. Only the first one is kept.
 */
export const UNKNOWN_BACKUP_KEY = 'story-unknown-backup';

/**
 * Version-1 scenes whose meaning the rewrite keeps (docs/STORY-SOURCES.md, "Save migration").
 * 1.1 and 1.5 changed (the bucket, the rag cross and the sleep boundary) and every dream scene
 * belongs to the new story, so they are played again; nothing old counts as a new scene.
 */
export const V1_KEPT_SCENES: readonly string[] = ['1.0', '1.2', '1.3', '1.4'];

/** Flags only the kept scenes set. */
const V1_KEPT_FLAGS = ['pawOffered', 'longWay', 'santinaBall'];

/** The lecture scraps of 1.2 (same names in both versions). */
const V1_KEPT_SHARDS = ['A FLEET BOUGHT ON CREDIT', 'A KNIGHT WHO KEPT WALKING', 'A CITY SEEN FROM ITS WALLS'];

/** The remembered lines of the kept scenes. */
const V1_KEPT_REMEMBERED = ['AND A DOG DREAMS LECTURES.', 'THERE WAS A GATE, AND IT WAS A CHIHUAHUA.', 'THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.', 'THERE WAS A GATE, AND I WAS MAGNIFICENT AT IT.'];

type V1Save = Partial<Omit<CampaignState, 'version' | 'notice'>> & { version?: number };

/**
 * A version-1 save in the rewritten story: the Green Zone and the unchanged neighborhood scenes
 * (1.0, 1.2-1.4) with their flags, scraps and remembered lines, coins and play time are kept; the
 * dream starts again at 1.1 with fresh meters, book and costume. A one-time notice says so.
 * Pure (the caller keeps the original under V1_BACKUP_KEY).
 */
export function migrateV1(raw: V1Save): CampaignState {
  const s = newCampaign();
  const old = Array.isArray(raw.completed) ? raw.completed.filter((x): x is string => typeof x === 'string') : [];
  // Saves from before the Green Zone walk became 1.0: whoever reached 1.1 has walked it.
  if (old.includes('1.1') && !old.includes('1.0')) old.unshift('1.0');
  s.completed = V1_KEPT_SCENES.filter((id) => old.includes(id));
  const flags = raw.flags ?? {};
  for (const f of V1_KEPT_FLAGS) if (f in flags && s.completed.length) s.flags[f] = flags[f]!;
  // The kept scenes' own meter change: offering the paw at the bowl (1.3).
  if (s.flags.pawOffered === true) s.meters.supervillained = Math.max(0, s.meters.supervillained - 3);
  s.book.shards = (raw.book?.shards ?? []).filter((x) => V1_KEPT_SHARDS.includes(x));
  s.book.remembered = (raw.book?.remembered ?? []).filter((x) => V1_KEPT_REMEMBERED.includes(x));
  s.coins = typeof raw.coins === 'number' && Number.isFinite(raw.coins) ? Math.max(0, raw.coins) : 0;
  s.playTime = typeof raw.playTime === 'number' && Number.isFinite(raw.playTime) ? Math.max(0, raw.playTime) : 0;
  s.savedAt = typeof raw.savedAt === 'number' && Number.isFinite(raw.savedAt) ? raw.savedAt : null;
  // Tell the player only when something they played is being played again.
  s.notice = old.some((id) => !V1_KEPT_SCENES.includes(id)) ? 'dream-rewritten' : null;
  return s;
}

/**
 * Version-2 scenes the Level 1 rewrite changed (docs/STORY-SOURCES.md, "Save migration"): 1.2 (the
 * knight's lessons instead of the lecture scraps), 1.4 (the bullies and the ball he runs off with)
 * and 1.5 (the dog bed instead of the rag cross). They are played again; the rest is kept.
 */
export const V2_REPLAYED_SCENES: readonly string[] = ['1.2', '1.4', '1.5'];

/** What only the replayed scenes put in a version-2 save: flags, scraps, remembered lines. */
const V2_REPLAYED_FLAGS = ['santinaBall'];
const V2_REPLAYED_SHARDS = ['A FLEET BOUGHT ON CREDIT', 'A KNIGHT WHO KEPT WALKING', 'A CITY SEEN FROM ITS WALLS'];
const V2_REPLAYED_REMEMBERED = [
  'AND A DOG DREAMS LECTURES.',
  'THERE WAS A GATE, AND IT WAS A CHIHUAHUA.',
  'THERE WAS A GATE, AND I WAS MAGNIFICENT AT IT.',
  'THERE WAS A RAG, AND IT WAS A CROSS, AND NOBODY LOOKED.',
];
/** Items renamed with the book (3.1). */
const V2_ITEMS: Readonly<Record<string, string>> = { 'MERAVIGLIA, THE BOOK OF MARVELS': 'THE WONDERS BOOK' };
/** Meters renamed in version 3. */
const V2_METERS: Readonly<Record<string, MeterKey>> = { commozione: 'sentiment', supervillain: 'supervillained', grace: 'grace', standing: 'standing' };

type V2Save = Partial<Omit<CampaignState, 'version' | 'meters' | 'abilities' | 'notice'>> & {
  version?: number;
  meters?: Record<string, unknown>;
  abilities?: unknown;
  notice?: unknown;
};

const num = (v: unknown, fallback: number): number => (typeof v === 'number' && Number.isFinite(v) ? v : fallback);
const strings = (v: unknown): string[] => (Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string') : []);

/** Items of version 2 that no longer exist: the rag cross the old 8.2 gave back (gone with the old 1.5). */
export const V2_DROPPED_ITEMS: readonly string[] = ['THE RAG CROSS'];

/**
 * Takes the rewritten Level 1 scenes (V2_REPLAYED_SCENES) out of a campaign, in place, with what
 * only they gave: the rag cross (the `cross` ability, and the item the old 8.2 gave back), Santina's
 * ball, the lecture scraps and their remembered lines. Their meter changes stay (the old 1.5's +3 cannot be told apart).
 * Returns whether a played scene was taken out. Pure apart from the state it is given.
 */
export function replayLevel1(s: CampaignState): boolean {
  const lost = s.completed.some((id) => V2_REPLAYED_SCENES.includes(id));
  s.completed = s.completed.filter((id) => !V2_REPLAYED_SCENES.includes(id));
  for (const f of V2_REPLAYED_FLAGS) delete s.flags[f];
  s.book.shards = s.book.shards.filter((x) => !V2_REPLAYED_SHARDS.includes(x));
  s.book.remembered = s.book.remembered.filter((x) => !V2_REPLAYED_REMEMBERED.includes(x));
  s.abilities = s.abilities.filter((a) => (a as string) !== 'cross');
  s.book.items = s.book.items.filter((x) => !V2_DROPPED_ITEMS.includes(x));
  return lost;
}

/**
 * A version-2 save in version 3: the meters renamed (commozione → sentiment, supervillain →
 * supervillained) and Supervillained held under 100 while the dream is unfinished; the book's
 * MERAVIGLIA item renamed; the rewritten Level 1 scenes (1.2, 1.4, 1.5) played again, everything
 * else kept as it was (the dream's scenes, flags, book, coins, play time). A one-time notice says
 * so when a played scene is replayed. Pure (the caller keeps the original under V2_BACKUP_KEY).
 */
export function migrateV2(raw: V2Save): CampaignState {
  const s = newCampaign();
  const meters = raw.meters ?? {};
  for (const [old, key] of Object.entries(V2_METERS)) s.meters[key] = Math.max(0, num(meters[old], METER_START[key]));
  s.completed = strings(raw.completed);
  s.flags = { ...(raw.flags ?? {}) };
  const book = raw.book ?? ({} as Partial<CampaignState['book']>);
  s.book = {
    marvels: strings(book.marvels),
    items: strings(book.items).map((x) => V2_ITEMS[x] ?? x),
    values: strings(book.values),
    remembered: strings(book.remembered),
    shards: strings(book.shards),
  };
  // `cross` (the old 1.5's rag) is gone: the dream dresses him itself.
  s.abilities = strings(raw.abilities).filter((a): a is CampaignState['abilities'][number] => a === 'knight' || a === 'sermon');
  s.coins = Math.max(0, num(raw.coins, 0));
  s.playTime = Math.max(0, num(raw.playTime, 0));
  s.savedAt = typeof raw.savedAt === 'number' && Number.isFinite(raw.savedAt) ? raw.savedAt : null;
  const replayed = replayLevel1(s);
  if (!s.completed.includes(LAST_DREAM_SCENE)) s.meters.supervillained = Math.min(s.meters.supervillained, STORY.SUPERVILLAINED.DREAM_CAP);
  // A notice not shown yet stays; otherwise one when something played is played again.
  s.notice = raw.notice === 'dream-rewritten' ? 'dream-rewritten' : replayed ? 'level1-rewritten' : null;
  return s;
}

/** Keeps a save of an older version aside, untouched, once. */
function keepAside(key: string, raw: unknown): void {
  if (storage.get<unknown>(key, null) === null) storage.set(key, raw);
}

export function loadCampaign(): CampaignState {
  const raw = storage.get<(Partial<Omit<CampaignState, 'version'>> & { version?: number }) | null>(KEY, null);
  const base = newCampaign();
  if (!raw) return base;
  if (raw.version === 1) {
    keepAside(V1_BACKUP_KEY, raw);
    // Version 1 to 2 kept 1.2 and 1.4, which version 3 rewrote again: they are played again too.
    const migrated = migrateV1(raw as V1Save);
    // A save that only loses 1.2 or 1.4 here still hears that the story changed.
    if (replayLevel1(migrated)) migrated.notice = 'dream-rewritten';
    storage.set(KEY, migrated);
    return migrated;
  }
  if (raw.version === 2) {
    keepAside(V2_BACKUP_KEY, raw);
    const migrated = migrateV2(raw as V2Save);
    storage.set(KEY, migrated);
    return migrated;
  }
  if (raw.version !== STORY_VERSION) {
    // The next save would overwrite it: keep it aside first, once.
    keepAside(UNKNOWN_BACKUP_KEY, raw);
    return base;
  }
  return {
    ...base,
    ...raw,
    version: STORY_VERSION,
    meters: { ...base.meters, ...(raw.meters ?? {}) },
    flags: { ...(raw.flags ?? {}) },
    book: { ...base.book, ...(raw.book ?? {}) },
    // The One-Dog Band came inside version 3: a save without it opens with an empty band.
    band: cleanBand(raw.band),
    // The knight's kit and the belly came inside version 3 too: a save without them opens empty.
    kit: cleanKit(raw.kit),
    belly: cleanBelly(raw.belly),
    abilities: Array.isArray(raw.abilities) ? raw.abilities : [],
    completed: Array.isArray(raw.completed) ? [...raw.completed] : [],
    playTime: typeof raw.playTime === 'number' && Number.isFinite(raw.playTime) ? Math.max(0, raw.playTime) : 0,
    savedAt: typeof raw.savedAt === 'number' && Number.isFinite(raw.savedAt) ? raw.savedAt : null,
    notice: raw.notice === 'dream-rewritten' || raw.notice === 'level1-rewritten' ? raw.notice : null,
  };
}

/**
 * One attempt at a sub-level plays on a copy of the campaign: its choices, meters, Sentiment
 * costs, flags and book entries count only when the scene is finished (or skipped from the pause
 * menu, which keeps what was done so far). RESTART SCENE and QUIT TO TITLE abandon the attempt,
 * so the scene starts again from the campaign as it was before it, and nothing applies twice.
 */
export function beginAttempt(state: CampaignState): CampaignState {
  return structuredClone(state);
}

/** An abandoned attempt keeps only the time played (pure, tested). */
export function keepAttemptTime(state: CampaignState, attempt: CampaignState): void {
  state.playTime = Math.max(state.playTime, attempt.playTime);
}

export function saveCampaign(state: CampaignState, now = Date.now()): void {
  state.savedAt = now;
  storage.set(KEY, state);
}

export function resetCampaign(): CampaignState {
  const s = newCampaign();
  saveCampaign(s);
  return s;
}
