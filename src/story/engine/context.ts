import type { PlayableCharacterKey } from '../../core/assets/manifest';
import type { Point } from '../../entities/actor';
import type { Dir8 } from '../../core/math/projection';
import type { StoryScene } from './storyScene';

export interface StoryHooks {
  /** All steps done: the sub-level is complete. */
  onFinished(scene: StoryScene): void;
  onMenu(scene: StoryScene): void;
}

export interface StageOptions {
  skin?: 'plain' | 'dream';
  /** Explicit player-ready dog skin; existing chapters keep Zampanò's costumes. */
  skinKey?: PlayableCharacterKey;
  /** Where Zampanò starts (marker); default S. */
  at?: string | Point;
  face?: Dir8;
}
