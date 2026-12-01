import { LEVELS } from '../../content/levels';
import { WalkFlow } from './walkFlow';

/** The test edition's line under the title (the full game has none). */
export const EDITION_TAG = 'TEST: THE GREEN ZONE';

/**
 * The Green Zone test edition (src/mainGreenZone.ts, `npm run build:greenzone`): the walk alone,
 * without the story. Title (PLAY / OPTIONS / QUIT) → Briefing → Game ⇄ Pause → Level End (RETRY,
 * TITLE) / Game Over, as `?skip=game` plays it in the full game: no SKIP SCENE, no CONTINUE into
 * 1.1, OPTIONS without the story's rows. Everything else is WalkFlow's, the same as the full game.
 */
export class GreenZoneFlow extends WalkFlow {
  /** Title card over the (blurred, frozen) Green Zone: PLAY, OPTIONS, QUIT and the test tag. */
  toTitle(): void {
    this.showTitle(() => ({
      play: () => this.glitch(() => this.playWithBriefing(LEVELS[0]!.number)),
      tag: EDITION_TAG,
    }));
  }
}
