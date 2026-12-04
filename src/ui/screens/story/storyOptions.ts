import type { Difficulty } from '../../../config';
import type { MoreOptions } from '../optionsScene';
import { C } from '../../widgets/retro';

/**
 * The DIFFICULTY row's label: the level's name and what it means. "DIFFICULTY: CRUSADER" (20
 * letters) is wider than an OPTIONS button (the pixel font has no narrower spacing), so the row
 * reads the name with EASY, MEDIUM or HARD instead.
 */
export const DIFFICULTY_LABELS: Readonly<Record<Difficulty, string>> = {
  squire: 'SQUIRE (EASY)',
  knight: 'KNIGHT (MEDIUM)',
  crusader: 'CRUSADER (HARD)',
};

/** What the story's rows of OPTIONS read and do. */
export interface StoryOptionActions {
  difficulty: () => Difficulty;
  cycleDifficulty: () => void;
  textSpeed: () => string;
  cycleTextSpeed: () => void;
  levels: () => void;
  book: () => void;
}

/**
 * The story's rows of OPTIONS (the full game; the Green Zone test edition has none): DIFFICULTY
 * (SQUIRE, KNIGHT, CRUSADER) and TEXT speed under the sound rows, LEVELS (REPLAY) and the WONDERS
 * BOOK under CONTROLS.
 */
export function storyOptions(actions: StoryOptionActions): MoreOptions {
  return {
    settings: [
      { label: () => DIFFICULTY_LABELS[actions.difficulty()], action: actions.cycleDifficulty, color: C.orange },
      { label: () => `TEXT: ${actions.textSpeed()}`, action: actions.cycleTextSpeed, color: C.cyan },
    ],
    screens: [
      { label: 'LEVELS (REPLAY)', action: actions.levels, color: C.yellow },
      { label: 'WONDERS BOOK', action: actions.book, color: C.pink },
    ],
  };
}
