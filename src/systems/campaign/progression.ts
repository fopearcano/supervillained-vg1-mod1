/** The saved story at a glance (for COUCH): pure. */
import { type Ability, type CampaignState, type Ending, type MeterKey } from './model';
import { ending, isComplete, isDreamChapter } from './rules';
import type { ChapterDef } from '../../content/campaign/types';

/** What the COUCH card shows about a saved story (pure: from the state and the chapters). */
export interface ProgressSummary {
  /** At least one scene done. */
  started: boolean;
  done: number;
  total: number;
  levels: Array<{ number: number; done: number; total: number }>;
  /** The next unfinished scene, or null when the story is finished. */
  next: { level: number; id: string; title: string } | null;
  /** The ending his choices lead to, once the story is finished. */
  ending: Ending | null;
  meters: Record<MeterKey, number>;
  values: number;
  marvels: number;
  items: number;
  shards: number;
  coins: number;
  /** The costume he wears in the dream: the mail from 2.1, sword and shield with `knight` (2.3). */
  costume: 'knight' | 'mail' | null;
  abilities: Ability[];
  playTime: number;
  savedAt: number | null;
}

export function progressSummary(state: CampaignState, chapters: readonly ChapterDef[]): ProgressSummary {
  const levels = chapters.map((ch) => ({
    number: ch.number,
    done: ch.subLevels.filter((s) => isComplete(state, s.id)).length,
    total: ch.subLevels.length,
  }));
  const done = levels.reduce((n, l) => n + l.done, 0);
  const total = levels.reduce((n, l) => n + l.total, 0);
  let next: ProgressSummary['next'] = null;
  for (const ch of chapters) {
    const sub = ch.subLevels.find((s) => !isComplete(state, s.id));
    if (sub) {
      next = { level: ch.number, id: sub.id, title: sub.title };
      break;
    }
  }
  return {
    started: done > 0,
    done,
    total,
    levels,
    next,
    ending: next ? null : ending(state),
    meters: { ...state.meters },
    values: state.book.values.length,
    marvels: state.book.marvels.length,
    items: state.book.items.length,
    shards: state.book.shards.length,
    coins: state.coins,
    costume: state.abilities.includes('knight') ? 'knight' : state.completed.some((id) => isDreamChapter(Number(id.split('.')[0]))) ? 'mail' : null,
    abilities: [...state.abilities],
    playTime: state.playTime,
    savedAt: state.savedAt,
  };
}
