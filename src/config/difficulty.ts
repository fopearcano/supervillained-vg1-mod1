/**
 * OPTIONS > DIFFICULTY (the story's row; the saved setting `difficulty`, `?difficulty=` for one
 * visit): SQUIRE (easy), KNIGHT (medium: the game as tuned, every factor 1 and nothing added) and
 * CRUSADER (hard). It is read when a fight, a sight-cone walk or a mini-game starts
 * (story/walk/combat.ts, story/walk/walkStep.ts, story/minigames/rhythm.ts, action.ts and
 * bridge.ts; never the word games, 5.4 and 6.2: difficulty scales timing and fights, never
 * reading. Neither has a clock to scale, since the rumour's pieces arrive every
 * STORY.RUMOUR.ARRIVE_EVERY s and wait for him, and what they pay is the story's). The Green Zone
 * walk (1.0) keeps its own LIVES and ignores it; the story itself (scenes, choices, meters,
 * quotas) is the same at every level.
 */
export type Difficulty = 'squire' | 'knight' | 'crusader';

/** The levels in the order the OPTIONS row cycles them. */
export const DIFFICULTIES: readonly Difficulty[] = ['squire', 'knight', 'crusader'];

/** What one level changes. Factors multiply the tuned value (1 leaves it exactly as it is). */
export interface DifficultyLevel {
  /** Hearts added to a fight's HEALTH (negative: taken away, down to DIFFICULTY.MIN_HEARTS). */
  HEARTS: number;
  /** A foe's raised arm (COMBAT.FOE.WINDUP): longer, more time to raise the shield. */
  FOE_WINDUP: number;
  /** A foe's chase speed in a fight. */
  FOE_SPEED: number;
  /** Knocked down: up again where he fell, and the foes he routed stay routed. */
  FORGIVE_KNOCKDOWN: boolean;
  /** The rhythm game's hit window (STORY.RHYTHM.WINDOW). */
  RHYTHM_WINDOW: number;
  /**
   * The beat games' tempo, times STORY.PARADE.BPM and STORY.ROWING.BPM: SQUIRE plays them slower,
   * so its wider window stays under a quarter beat (DECISIONS.md, the beat games' SQUIRE).
   */
  RHYTHM_TEMPO: number;
  /**
   * The time to the first falling stone on the ladders and between the next ones, at the foot and at
   * the top (STORY.LADDERS.FIRST_SPAWN, SPAWN, SPAWN_TOP); never their speed, so a stone's warning is
   * the same at every level.
   */
  LADDERS_SPAWN: number;
  /** The flying bridge's openings and the band its ropes must hold (STORY.BRIDGE.BITE_X, BAND). */
  BRIDGE_WINDOW: number;
  /** The water a stroke too soon puts in the boat (STORY.BOAT.SPLASH). */
  BOAT_SPLASH: number;
  /** How fast a sight cone that sees him fills (STORY.ALERT_GAIN). */
  ALERT_GAIN: number;
}

export const DIFFICULTY: {
  readonly MIN_HEARTS: number;
  readonly LEVELS: Readonly<Record<Difficulty, Readonly<DifficultyLevel>>>;
} = {
  /** CRUSADER takes hearts away down to this many (a fight that starts with fewer keeps them all). */
  MIN_HEARTS: 3,
  LEVELS: {
    squire: {
      HEARTS: 2,
      FOE_WINDUP: 1.45,
      FOE_SPEED: 0.85,
      FORGIVE_KNOCKDOWN: true,
      RHYTHM_WINDOW: 1.25,
      RHYTHM_TEMPO: 0.85,
      LADDERS_SPAWN: 1.3,
      BRIDGE_WINDOW: 1.35,
      BOAT_SPLASH: 0.6,
      ALERT_GAIN: 0.6,
    },
    knight: {
      HEARTS: 0,
      FOE_WINDUP: 1,
      FOE_SPEED: 1,
      FORGIVE_KNOCKDOWN: false,
      RHYTHM_WINDOW: 1,
      RHYTHM_TEMPO: 1,
      LADDERS_SPAWN: 1,
      BRIDGE_WINDOW: 1,
      BOAT_SPLASH: 1,
      ALERT_GAIN: 1,
    },
    crusader: {
      HEARTS: -1,
      FOE_WINDUP: 0.75,
      FOE_SPEED: 1.15,
      FORGIVE_KNOCKDOWN: false,
      RHYTHM_WINDOW: 0.7,
      RHYTHM_TEMPO: 1,
      LADDERS_SPAWN: 0.8,
      BRIDGE_WINDOW: 0.75,
      BOAT_SPLASH: 1.5,
      ALERT_GAIN: 1.5,
    },
  },
};
