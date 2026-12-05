import { BAND_SOUND } from '../core/audio/bandSounds';
import { findInstrument, INSTRUMENTS, type BandId } from '../systems/campaign/band';
import { C } from '../ui/widgets/retro';
import type { StoryScene } from './engine/storyScene';

/**
 * The One-Dog Band in the story scenes (systems/campaign/band.ts): the instruments' sounds, and
 * finding one. A find belongs to the scene's attempt, saved with the scene like everything else
 * (a replay's finds are merged into the save by StoryFlow); it never counts for the story.
 */

/** The instrument's (or the radiator's) sound, every time it is struck. */
export function playInstrument(ctx: StoryScene, id: BandId | 'radiator', rate = 1): void {
  ctx.game.audio.play(BAND_SOUND[id], { always: true, rate });
}

/** He found an instrument: told once, kept in the Wonders Book. Finding it again does nothing. */
export function discoverInstrument(ctx: StoryScene, id: BandId): boolean {
  if (!findInstrument(ctx.state, id)) return false;
  const name = INSTRUMENTS.find((i) => i.id === id)!.name;
  ctx.notice(`ONE-DOG BAND: ${name}`, C.pink);
  ctx.notice('PLAY IT IN THE WONDERS BOOK (PAUSE)', C.pink, 0.5);
  return true;
}
