/** The campaign in localStorage: load (with the v1 migration), attempts, save, reset. */
import { type CampaignState, STORY_VERSION } from '../../systems/campaign/model';
import { newCampaign } from '../../systems/campaign/rules';
import { storage } from './storage';

const KEY = 'story';

/** Where a version-1 save is kept, untouched, when it is migrated. */
export const V1_BACKUP_KEY = 'story-v1-backup';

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
  if (s.flags.pawOffered === true) s.meters.supervillain = Math.max(0, s.meters.supervillain - 3);
  s.book.shards = (raw.book?.shards ?? []).filter((x) => V1_KEPT_SHARDS.includes(x));
  s.book.remembered = (raw.book?.remembered ?? []).filter((x) => V1_KEPT_REMEMBERED.includes(x));
  s.coins = typeof raw.coins === 'number' && Number.isFinite(raw.coins) ? Math.max(0, raw.coins) : 0;
  s.playTime = typeof raw.playTime === 'number' && Number.isFinite(raw.playTime) ? Math.max(0, raw.playTime) : 0;
  s.savedAt = typeof raw.savedAt === 'number' && Number.isFinite(raw.savedAt) ? raw.savedAt : null;
  // Tell the player only when something they played is being played again.
  s.notice = old.some((id) => !V1_KEPT_SCENES.includes(id)) ? 'dream-rewritten' : null;
  return s;
}

export function loadCampaign(): CampaignState {
  const raw = storage.get<(Partial<Omit<CampaignState, 'version'>> & { version?: number }) | null>(KEY, null);
  const base = newCampaign();
  if (!raw) return base;
  if (raw.version === 1) {
    // Keep the old save untouched beside the migrated one, once.
    if (storage.get<unknown>(V1_BACKUP_KEY, null) === null) storage.set(V1_BACKUP_KEY, raw);
    const migrated = migrateV1(raw as V1Save);
    storage.set(KEY, migrated);
    return migrated;
  }
  if (raw.version !== STORY_VERSION) {
    // The next save would overwrite it: keep it aside first, once.
    if (storage.get<unknown>(UNKNOWN_BACKUP_KEY, null) === null) storage.set(UNKNOWN_BACKUP_KEY, raw);
    return base;
  }
  return {
    ...base,
    ...raw,
    version: STORY_VERSION,
    meters: { ...base.meters, ...(raw.meters ?? {}) },
    flags: { ...(raw.flags ?? {}) },
    book: { ...base.book, ...(raw.book ?? {}) },
    abilities: Array.isArray(raw.abilities) ? raw.abilities : [],
    completed: Array.isArray(raw.completed) ? [...raw.completed] : [],
    playTime: typeof raw.playTime === 'number' && Number.isFinite(raw.playTime) ? Math.max(0, raw.playTime) : 0,
    savedAt: typeof raw.savedAt === 'number' && Number.isFinite(raw.savedAt) ? raw.savedAt : null,
    notice: raw.notice === 'dream-rewritten' ? raw.notice : null,
  };
}

/**
 * One attempt at a sub-level plays on a copy of the campaign: its choices, meters, Commozione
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
