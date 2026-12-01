import type { MoreOptions } from '../optionsScene';
import { C } from '../../widgets/retro';

/** What the story's rows of OPTIONS read and do. */
export interface StoryOptionActions {
  textSpeed: () => string;
  cycleTextSpeed: () => void;
  levels: () => void;
  book: () => void;
}

/**
 * The story's rows of OPTIONS (the full game; the Green Zone test edition has none): TEXT speed
 * under the sound rows, LEVELS (REPLAY) and the MERAVIGLIA BOOK under CONTROLS.
 */
export function storyOptions(actions: StoryOptionActions): MoreOptions {
  return {
    settings: [{ label: () => `TEXT: ${actions.textSpeed()}`, action: actions.cycleTextSpeed, color: C.cyan }],
    screens: [
      { label: 'LEVELS (REPLAY)', action: actions.levels, color: C.yellow },
      { label: 'MERAVIGLIA BOOK', action: actions.book, color: C.pink },
    ],
  };
}
