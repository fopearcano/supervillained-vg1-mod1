import level2Music from '../../../assets/music/Level-2_SLY-Disco-Weapon.mp3?url';
import level3Music from '../../../assets/music/Level-3_HM-Plenty-Good-Lovin.mp3?url';
import level4Music from '../../../assets/music/Level-4_CRI-Brother-Sister-(RM-Remix).mp3?url';

/**
 * The story's own recorded tracks (assets/music), streamed like the others. StoryFlow hands them to
 * the AudioEngine (`addMusic`), so only a build with the story imports them: the Green Zone test
 * edition, which has no story, ships without these files.
 */
export const STORY_MUSIC_FILES = {
  /** Level 2, On the edge of dreams. */
  level2: level2Music,
  /** Level 3, Venice. */
  level3: level3Music,
  /** Level 4, The sea. */
  level4: level4Music,
} as const;

export type StoryMusicTrack = keyof typeof STORY_MUSIC_FILES;
