import type { Who } from '../../entities/actor';
import type { Step } from '../../story/engine/step';
import type { ThemeKey } from '../maps/storyMaps';

/** One sub-level of the VG1 design ("what happens / play / source"). */
export interface SubLevelDef {
  /** '3.2' */
  id: string;
  title: string;
  /** Short "what happens", shown on the sub-level card. */
  happens: string;
  /** What it is built on: chronicle passages, the lecture, or "ADAPTATION" (docs/STORY-SOURCES.md). */
  source: string;
  /**
   * The Green Zone walk (1.0): this sub-level is the walk in the park (SPEC.md's level with this
   * number: treats, pee, poop, Bagnaskiz) instead of a story script.
   */
  greenZone?: number;
  /** Builds a fresh script every time the sub-level is played. */
  script: () => Step[];
}

/** A level (chapter) of the campaign. */
export interface ChapterDef {
  number: number;
  title: string;
  /** Shorter title for the story menu (fits the 216-px-wide screen). */
  menuTitle?: string;
  intro: string;
  cast: string;
  theme: ThemeKey;
  /** Music for the chapter. */
  music: 'greenzone' | 'level2' | 'level3' | 'level4' | 'level5' | 'level6' | 'level7' | 'level8' | 'medieval';
  subLevels: SubLevelDef[];
  /** The Professor's aside after the level. */
  professor: { text: string; after?: string };
  /**
   * The bullies in costume who come for the treats in this level's walks, in turn (the dream's
   * levels; story/walk/forage.ts): bark them off. None in the levels of the real world.
   */
  raiders?: readonly RaiderDef[];
}

/** A bully at the treats: who comes (dressed in the level's costume), his name's speaker and his jeers. */
export interface RaiderDef {
  who: Who;
  /** The speaker (ui/story/speakers.ts) whose name and colour his notice and jeers take. */
  speaker: string;
  /** What he says over the treats, in turn. */
  lines: readonly string[];
}
