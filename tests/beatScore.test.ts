import { describe, expect, it } from 'vitest';
import { DIFFICULTIES, DIFFICULTY, STORY } from '../src/config';
import { BEAT_SOUNDS, BEAT_VOICE_SOUND } from '../src/core/audio/beatSounds';
import { soundDuration } from '../src/core/audio/synth';
import { notesDue, pitchRate, ROWING_CALL, VENI_CREATOR, type BeatScore, type ScoreNote } from '../src/systems/story/beatScore';

/** The beat games' accompaniment: the scores (systems/story/beatScore.ts) and their sounds (core/audio/beatSounds.ts). */

const BEATS = STORY.PARADE.BEATS;
const COUNT_IN = STORY.RHYTHM.COUNT_IN;
const sortedByBeat = (score: BeatScore) => score.every((n, k) => k === 0 || score[k - 1]!.at <= n.at);

describe('the beat games: the scores (systems/story/beatScore.ts)', () => {
  it("4.1, Veni Creator: the plainchant in mode 8, sung from just before the first beat to its final, G, on the last", () => {
    expect(sortedByBeat(VENI_CREATOR)).toBe(true);
    const chant = VENI_CREATOR.filter((n) => n.voice === 'chant');
    // Lines 1, 2 and 4 of the first strophe: 10 + 9 + 12 notes, the neumes split.
    expect(chant).toHaveLength(31);
    expect(chant[0]!.at).toBe(-0.5);
    expect(chant.at(-1)).toEqual({ at: BEATS - 1, voice: 'chant', pitch: 0, volume: 1 });
    // Mode 8's range here, F to E (semitones from G).
    for (const n of chant) expect([-2, 0, 2, 4, 5, 7, 9]).toContain(n.pitch);
    // The strong syllables full on the beats, the rest a little softer between.
    for (const n of chant) expect(n.volume, `at ${n.at}`).toBe(Number.isInteger(n.at) ? 1 : 0.8);
    // A syllable on every beat the player strikes.
    for (let k = 0; k < BEATS; k++) expect(chant.some((n) => n.at === k), `beat ${k}`).toBe(true);
    // The first line, as the Liber Usualis has it: G A G-F G A-G C D C.
    expect(chant.slice(0, 10).map((n) => n.pitch)).toEqual([0, 2, 0, -2, 0, 2, 0, 5, 7, 5]);
    expect(VENI_CREATOR.filter((n) => n.voice === 'drone').map((n) => n.at)).toEqual([-2, 2, 6, 10]);
    expect(VENI_CREATOR.every((n) => n.voice === 'chant' || n.voice === 'drone')).toBe(true);
  });

  it('4.3, the rowing: the horn on the count-in, the drum on it and on every beat', () => {
    expect(sortedByBeat(ROWING_CALL)).toBe(true);
    expect(ROWING_CALL.filter((n) => n.voice === 'call').map((n) => [n.at, n.pitch])).toEqual([
      [-2, 0],
      [-1, -7],
    ]);
    expect(ROWING_CALL.filter((n) => n.voice === 'drum').map((n) => n.at)).toEqual([-2, -1, ...Array.from({ length: BEATS }, (_, k) => k)]);
    // Heavier on the first of each four.
    expect(ROWING_CALL.filter((n) => n.voice === 'drum' && n.volume === 1).map((n) => n.at)).toEqual([0, 4, 8]);
  });

  it("keeps every note inside the game: from the count-in's first click to the last beat", () => {
    for (const score of [VENI_CREATOR, ROWING_CALL]) {
      for (const n of score) {
        expect(n.at).toBeGreaterThanOrEqual(-COUNT_IN);
        expect(n.at).toBeLessThanOrEqual(BEATS - 1);
        expect(n.volume).toBeGreaterThan(0);
        expect(n.volume).toBeLessThanOrEqual(1);
      }
    }
    expect(STORY.ROWING.BEATS).toBe(BEATS);
  });

  it('gives each note once, in the step its beat position reaches (half-open windows), however the steps fall', () => {
    for (const score of [VENI_CREATOR, ROWING_CALL]) {
      for (const step of [1 / 50, 1 / 7, 0.25, 1]) {
        const heard: ScoreNote[] = [];
        let prev = -COUNT_IN - 1;
        for (let now = prev + step; prev < BEATS; now += step) {
          heard.push(...notesDue(score, prev, now));
          prev = now;
        }
        expect(heard, `step ${step}`).toEqual([...score]);
      }
    }
    // Exactly on a note: it is due in the window that ends there, not the next.
    expect(notesDue(ROWING_CALL, -0.5, 0).map((n) => n.at)).toEqual([0]);
    expect(notesDue(ROWING_CALL, 0, 0.5)).toEqual([]);
  });

  it('moves a sound by semitones', () => {
    expect(pitchRate(0)).toBe(1);
    expect(pitchRate(12)).toBe(2);
    expect(pitchRate(-12)).toBe(0.5);
    expect(pitchRate(7)).toBeCloseTo(1.4983, 4);
  });
});

describe('the beat games: their sounds (core/audio/beatSounds.ts)', () => {
  it('has a sound for every voice of a score', () => {
    for (const score of [VENI_CREATOR, ROWING_CALL]) for (const n of score) expect(BEAT_SOUNDS[BEAT_VOICE_SOUND[n.voice]]).toBeDefined();
  });

  it('lets a drone die away before the next, four beats later at the fastest tempo', () => {
    const fastest = Math.max(...[STORY.PARADE.BPM, STORY.ROWING.BPM].flatMap((bpm) => DIFFICULTIES.map((d) => bpm * DIFFICULTY.LEVELS[d].RHYTHM_TEMPO)));
    expect(soundDuration(BEAT_SOUNDS.beatDrone)).toBeLessThan((4 * 60) / fastest);
  });

  it('keeps the closest chant notes apart enough for the engine to play both (they bypass its throttle)', () => {
    const chant = VENI_CREATOR.filter((n) => n.voice === 'chant');
    const closest = Math.min(...chant.slice(1).map((n, k) => n.at - chant[k]!.at));
    expect(closest).toBeCloseTo(1 / 6, 9);
  });
});
