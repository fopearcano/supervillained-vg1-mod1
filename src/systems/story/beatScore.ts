/**
 * The beat games' accompaniment (4.1 the parade, 4.3 the rowing), pure: the notes each game plays
 * over its own beats, measured in beats from beat 0 (the first beat to strike; the count-in's are
 * negative), so it follows the game's tempo at every difficulty. RhythmGame plays a note in the
 * step its beat position reaches it, the same step as the click of its beat (story/minigames/
 * rhythm.ts); the sounds are core/audio/beatSounds.ts. Level data, with no random numbers.
 */

/** Who plays a note: the plainchant voice and its drone (4.1), the galley drum and the horn (4.3). */
export type BeatVoice = 'chant' | 'drone' | 'drum' | 'call';

export interface ScoreNote {
  /** Its beat position: 0 is the first beat to strike, the count-in is negative. */
  readonly at: number;
  readonly voice: BeatVoice;
  /** Semitones from the voice's own note (the chant's G: the mode's final). */
  readonly pitch: number;
  readonly volume: number;
}

/** A game's notes, in the order they sound. */
export type BeatScore = readonly ScoreNote[];

/** The notes from just after beat position `prev` up to `now` (prev < at <= now), in score order. */
export function notesDue(score: BeatScore, prev: number, now: number): ScoreNote[] {
  return score.filter((n) => n.at > prev && n.at <= now);
}

/** The playback rate that moves a sound by `semitones`. */
export function pitchRate(semitones: number): number {
  return 2 ** (semitones / 12);
}

/** Sorted by beat position (a stable sort: notes on the same beat keep their order). */
function sorted(notes: ScoreNote[]): BeatScore {
  return notes.sort((a, b) => a.at - b.at);
}

/** A sung note: full on the beat (the strong syllable), a little softer between. */
function chant(at: number, pitch: number): ScoreNote {
  return { at, voice: 'chant', pitch, volume: Number.isInteger(at) ? 1 : 0.8 };
}

/**
 * 4.1, Veni Creator: the hymn's plainchant (mode 8, the final G; GregoBase chant 2923, the Liber
 * Usualis, 1961, p. 885), lines 1, 2 and 4 of the first strophe, sung without words over a G and D
 * drone every four beats. Measured to the game's twelve beats (ADAPTATION: plainchant has no
 * beat): the strong syllables on the beats, the others on the half beats, a neume's notes split
 * into quarters (and sixths), so the hymn ends on its final on the last beat. Pitches in
 * semitones from G: F -2, A 2, B 4, C 5, D 7, E 9.
 *   VE-NI CRE-A-TOR SPI-RI-TUS / MEN-TES TU-O-RUM VI-SI-TA / QUAE TU CRE-A-STI PEC-TO-RA
 */
export const VENI_CREATOR: BeatScore = sorted([
  // VE-NI CRE-A-TOR SPI-RI-TUS: G A G-F G A-G C D C.
  chant(-0.5, 0),
  chant(0, 2),
  chant(0.5, 0),
  chant(0.75, -2),
  chant(1, 0),
  chant(1.5, 2),
  chant(1.75, 0),
  chant(2, 5),
  chant(2.5, 7),
  chant(3, 5),
  // MEN-TES TU-O-RUM VI-SI-TA: C G A C D-C D E D.
  chant(3.5, 5),
  chant(4, 0),
  chant(4.5, 2),
  chant(5, 5),
  chant(5.5, 7),
  chant(5.75, 5),
  chant(6, 7),
  chant(6.5, 9),
  chant(7, 7),
  // QUAE TU CRE-A-STI PEC-TO-RA: B-C A G-F A A-B-A G F G.
  chant(7.5, 4),
  chant(7.75, 5),
  chant(8, 2),
  chant(8.5, 0),
  chant(8.75, -2),
  chant(9, 2),
  chant(9.5, 2),
  chant(9 + 2 / 3, 4),
  chant(9 + 5 / 6, 2),
  chant(10, 0),
  chant(10.5, -2),
  chant(11, 0),
  // The drone, on the count-in's first click and every four beats.
  ...[-2, 2, 6, 10].map((at): ScoreNote => ({ at, voice: 'drone', pitch: 0, volume: 1 })),
]);

/**
 * 4.3, into the harbour: a horn calls the stroke on the count-in (its note, then a fifth down)
 * over two soft drum strokes, then the galley drum keeps every beat, heavier on the first of each
 * four.
 */
export const ROWING_CALL: BeatScore = sorted([
  { at: -2, voice: 'call', pitch: 0, volume: 1 },
  { at: -1, voice: 'call', pitch: -7, volume: 1 },
  { at: -2, voice: 'drum', pitch: 0, volume: 0.6 },
  { at: -1, voice: 'drum', pitch: 0, volume: 0.6 },
  ...Array.from({ length: 12 }, (_, k): ScoreNote => ({ at: k, voice: 'drum', pitch: 0, volume: k % 4 === 0 ? 1 : 0.75 })),
]);
