/** The campaign's rules (pure, tested): meters, costs, completion, Sentiment fading, Grace tiers, the ending. */
import { STORY } from '../../config';
import { newBand } from './band';
import { newBelly } from './belly';
import { newKit } from './kit';
import type { CampaignState, Change, Effects, Ending, GraceTier, MeterKey } from './model';

export const METER_START: Readonly<Record<MeterKey, number>> = {
  sentiment: 20,
  supervillained: 10,
  grace: 70,
  standing: 50,
};

export const METER_MAX = 100;

export function newCampaign(): CampaignState {
  return {
    version: 3,
    completed: [],
    meters: { ...METER_START },
    flags: {},
    book: { marvels: [], items: [], values: [], remembered: [], shards: [] },
    band: newBand(),
    kit: newKit(),
    belly: newBelly(),
    abilities: [],
    coins: 0,
    playTime: 0,
    savedAt: null,
    notice: null,
  };
}

const METER_LABEL: Record<MeterKey, string> = {
  sentiment: 'SENTIMENT',
  supervillained: 'SUPERVILLAINED',
  grace: 'GRACE',
  standing: 'STANDING',
};

function addUnique(list: string[], v: string): boolean {
  if (list.includes(v)) return false;
  list.push(v);
  return true;
}

/** Applies effects in place and returns what changed. */
export function applyEffects(state: CampaignState, fx: Effects): Change[] {
  const out: Change[] = [];
  for (const key of ['sentiment', 'supervillained', 'grace', 'standing'] as const) {
    const d = fx[key];
    if (!d) continue;
    const before = state.meters[key];
    // Supervillained stops at 99 in the dream; a cap never takes away what he already has.
    const top = d > 0 && key === 'supervillained' ? Math.max(supervillainedCap(state), Math.min(before, METER_MAX)) : METER_MAX;
    state.meters[key] = Math.max(0, Math.min(top, before + d));
    const real = state.meters[key] - before;
    if (real !== 0) out.push({ label: `${real > 0 ? '+' : ''}${real} ${METER_LABEL[key]}`, positive: real > 0 });
  }
  if (fx.flags) Object.assign(state.flags, fx.flags);
  for (const m of fx.marvel === undefined ? [] : Array.isArray(fx.marvel) ? fx.marvel : [fx.marvel]) {
    if (addUnique(state.book.marvels, m)) out.push({ label: `MARVEL: ${m.toUpperCase()}`, positive: true });
  }
  if (fx.item && addUnique(state.book.items, fx.item)) out.push({ label: `GOT: ${fx.item.toUpperCase()}`, positive: true });
  if (fx.value && addUnique(state.book.values, fx.value)) out.push({ label: `VALUE: ${fx.value.toUpperCase()}`, positive: true });
  if (fx.remembered) addUnique(state.book.remembered, fx.remembered);
  if (fx.shard && addUnique(state.book.shards, fx.shard)) out.push({ label: `LESSON: ${fx.shard.toUpperCase()}`, positive: true });
  if (fx.unlock && !state.abilities.includes(fx.unlock)) {
    state.abilities.push(fx.unlock);
    out.push({ label: `UNLOCKED: ${fx.unlock.toUpperCase()}`, positive: true });
  }
  if (fx.coins) {
    state.coins = Math.max(0, state.coins + fx.coins);
    out.push({ label: `${fx.coins > 0 ? '+' : ''}${fx.coins} COINS`, positive: fx.coins > 0 });
  }
  return out;
}

/** Actions that need feeling: "an unmoved Zampanò cannot act". */
export function canSpend(state: CampaignState, meter: MeterKey, amount: number): boolean {
  return state.meters[meter] >= amount;
}

export function spend(state: CampaignState, meter: MeterKey, amount: number): boolean {
  if (!canSpend(state, meter, amount)) return false;
  state.meters[meter] -= amount;
  return true;
}

export function markComplete(state: CampaignState, id: string): void {
  if (!state.completed.includes(id)) state.completed.push(id);
}

export function isComplete(state: CampaignState, id: string): boolean {
  return state.completed.includes(id);
}

/** The last scene of the dream: Supervillained can be full only once it is done. */
export const LAST_DREAM_SCENE = '7.9';

/**
 * How high Supervillained can go: 99 until the dream is over (7.9 done), 100 after it. He grows
 * up in the dream, but becomes fully himself only once he is awake (level 8).
 */
export function supervillainedCap(state: CampaignState): number {
  return isComplete(state, LAST_DREAM_SCENE) ? METER_MAX : STORY.SUPERVILLAINED.DREAM_CAP;
}

/** He can leave the dream (the end of 7.9) only with Supervillained at 90 or more. */
export function canLeaveDream(state: CampaignState): boolean {
  return state.meters.supervillained >= STORY.SUPERVILLAINED.EXIT;
}

/** How much Supervillained he still lacks to leave the dream (0 when he can). */
export function dreamShortfall(state: CampaignState): number {
  return Math.max(0, STORY.SUPERVILLAINED.EXIT - state.meters.supervillained);
}

/** Supervillained enough to wake (90+): his nerve no longer breaks, and he holds the lawn. */
export function unshakeable(state: CampaignState): boolean {
  return canLeaveDream(state);
}

export function ending(state: CampaignState): Ending {
  return state.flags.oath === 'enforced' ? 'knight' : 'alpha';
}

/** Levels 2 to 7 are the dream (the Fourth Crusade); 1 and 8 are the lawn and the study. */
export function isDreamChapter(chapter: number): boolean {
  return chapter >= 2 && chapter <= 7;
}

/**
 * The feeling fades: every dream sub-level (levels 2 to 7) starts with a little less Sentiment,
 * so wonder and weeping must keep filling it. Returns the amount actually lost.
 */
export function fadeSentiment(state: CampaignState, chapter: number): number {
  if (!isDreamChapter(chapter)) return 0;
  const before = state.meters.sentiment;
  state.meters.sentiment = Math.max(0, before - STORY.SENTIMENT_FADE);
  return before - state.meters.sentiment;
}

export function graceTier(state: CampaignState): GraceTier {
  const g = state.meters.grace;
  return g >= STORY.GRACE.HIGH ? 'high' : g >= STORY.GRACE.LOW ? 'mid' : 'low';
}
