import level2Music from '../../../assets/music/Level-2_SLY-Disco-Weapon.mp3?url';
import level3Music from '../../../assets/music/Level-3_HM-Plenty-Good-Lovin.mp3?url';
import level4Music from '../../../assets/music/Level-4_CRI-Brother-Sister-(RM-Remix).mp3?url';
import level5Music from '../../../assets/music/Level-5_Casiopea-Space-Road.mp3?url';
import level6Music from '../../../assets/music/Level-6_Casiopea-Midnight-Rendezvous.mp3?url';
import level7Music from '../../../assets/music/Level-7_Casiopea-Time-Limit.mp3?url';
import level8Music from '../../../assets/music/Level-8_The-Forest-Of-My-Heart.mp3?url';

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
  /** Level 5, Zara. */
  level5: level5Music,
  /** Level 6, The long winter. */
  level6: level6Music,
  /** Level 7, Constantinople. */
  level7: level7Music,
  /** Level 8, Back to the Greenzone. */
  level8: level8Music,
} as const;

export type StoryMusicTrack = keyof typeof STORY_MUSIC_FILES;
