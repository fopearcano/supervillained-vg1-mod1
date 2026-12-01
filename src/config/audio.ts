/** Sound and music levels. */

export const AUDIO = {
  /** MUSIC and SOUNDS level with nothing saved (and the old single VOLUME's default). */
  DEFAULT_VOLUME: 0.7,
  /**
   * The click that lets the player hear a new SOUNDS level waits this long (s), until the sound
   * bus has faded to the new level (about three of its 0.02 s time constants).
   */
  LEVEL_CLICK_DELAY: 0.06,
  /** Synthesized music (the medieval loop; no level plays it since every level has its own track). */
  MUSIC_VOLUME: 0.32,
  /** Recorded music (intro, Green Zone, levels 2-8). */
  MUSIC_FILE_VOLUME: 0.55,
  /**
   * Per-track loudness trims for the recorded music (1 = as recorded), to match the Green Zone
   * track's average level (mean volume, ffmpeg volumedetect: about -16.5 dB): level 2 is mastered
   * 4.7 dB louder, level 3 1.5 dB, level 4 6 dB, level 5 1.4 dB, level 6 1.6 dB, level 7 0.2 dB
   * (gain = 10^(-dB/20), two decimals). Level 8 is 1.1 dB quieter and plays as recorded.
   */
  MUSIC_FILE_GAIN: {
    level2: 0.58,
    level3: 0.84,
    level4: 0.5,
    level5: 0.85,
    level6: 0.83,
    level7: 0.98,
  } as Partial<Record<string, number>>,
  SFX_VOLUME: 0.9,
  /** Per-file loudness trims for the recorded sounds (1 = as recorded). */
  FILE_GAIN: { coin: 2.4, laser: 1.3, poop: 1.2, meow: 1.1, siren: 0.6 } as Partial<Record<string, number>>,
  /** Leading silence below this level is skipped so a sound starts with the action. */
  TRIM_LEVEL: 0.01,
  /** The cash after a caught cat starts this many seconds after the meow. */
  CASH_DELAY: 0.35,
  /** The siren starts after the "under attack" alarm, quieter, and loops until the attack ends. */
  SIREN_DELAY: 3.9,
  SIREN_VOLUME: 0.45,
} as const;
