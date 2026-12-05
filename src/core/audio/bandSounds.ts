import type { BandId } from '../../systems/campaign/band';
import type { FileSoundName } from './files';
import type { Sound } from './synth';
import { noteFreq } from './synth';

/**
 * The One-Dog Band's sounds (docs/STORY.md, "The One-Dog Band"): the six instruments and the
 * Professor's radiator. Original, short and rhythmically distinct, so each can be heard in the
 * funk loop. StoryFlow hands them to the AudioEngine (`addSounds`), so only a build with the story
 * has them: the Green Zone test edition, which has no story, ships without this module.
 *
 * The bucket is Zampanò's own bark (assets/sounds/dog-bark.mp3, its first woof) made hollow and
 * low once the file is decoded (`bucketBark`); the others are synthesized (core/audio/synth.ts).
 */

/** A sound made from a recorded one once it is decoded; `fallback` plays until then. */
export interface DerivedSound {
  from: FileSoundName;
  make: (data: Float32Array, rate: number) => Float32Array;
  fallback: Sound;
}

export type AddedSound = Sound | DerivedSound;

/** Peak level of `data` over [from, from + n). */
function peakOver(data: Float32Array, from: number, n: number): number {
  let p = 0;
  for (let k = from; k < Math.min(data.length, from + n); k++) p = Math.max(p, Math.abs(data[k]!));
  return p;
}

/**
 * The first woof of a recording of barks: from where it starts (a window back, for the attack)
 * to the first quiet gap after it (40 ms under a tenth of its loudness). Pure.
 */
export function firstWoof(data: Float32Array, rate: number): Float32Array {
  const win = Math.max(1, Math.round(rate * 0.01));
  const loud = peakOver(data, 0, data.length);
  if (loud <= 0) return data.slice(0, 0);
  let start = 0;
  while (start < data.length && peakOver(data, start, win) < loud * 0.12) start += win;
  start = Math.max(0, start - win);
  let end = start + win;
  let quiet = 0;
  while (end < data.length && quiet < 4) {
    quiet = peakOver(data, end, win) < loud * 0.1 ? quiet + 1 : 0;
    end += win;
  }
  return data.slice(start, Math.min(data.length, end));
}

/**
 * His bark inside the bucket, a hollow, low BWOOF (pure): the first woof read slower (lower), two
 * short combs for the bucket's metal walls, muffled, with a slap off its bottom; peak 0.9.
 */
export function bucketBark(data: Float32Array, rate: number): Float32Array {
  const woof = firstWoof(data, rate);
  const pitch = 0.74;
  const n = Math.floor(woof.length / pitch);
  const x = new Float32Array(n + Math.round(rate * 0.22));
  for (let k = 0; k < n; k++) {
    const pos = k * pitch;
    const i = Math.floor(pos);
    const f = pos - i;
    x[k] = woof[i]! * (1 - f) + (woof[i + 1] ?? 0) * f;
  }
  const d1 = Math.max(1, Math.round(rate * 0.0023));
  const d2 = Math.max(1, Math.round(rate * 0.0037));
  const slap = Math.max(1, Math.round(rate * 0.055));
  const c1 = new Float32Array(x.length);
  const c2 = new Float32Array(x.length);
  const y = new Float32Array(x.length);
  let lp = 0;
  let peak = 0;
  for (let k = 0; k < x.length; k++) {
    c1[k] = x[k]! + 0.55 * (k >= d1 ? c1[k - d1]! : 0);
    c2[k] = x[k]! + 0.45 * (k >= d2 ? c2[k - d2]! : 0);
    lp += ((c1[k]! + c2[k]!) * 0.5 - lp) * 0.32;
    y[k] = lp + 0.28 * (k >= slap ? y[k - slap]! : 0);
    peak = Math.max(peak, Math.abs(y[k]!));
  }
  const gain = peak > 0 ? 0.9 / peak : 0;
  const fade = Math.round(rate * 0.02);
  for (let k = 0; k < y.length; k++) y[k] = y[k]! * gain * Math.min(1, (y.length - k) / fade);
  return y;
}

export const BAND_SOUNDS = {
  /** ECHO BUCKET: his bark in the bucket (1.1), BWOOF. */
  bandBucket: {
    from: 'bark',
    make: bucketBark,
    fallback: [
      { at: 0, def: { wave: 'saw', freq: 210, freqEnd: 80, attack: 0.008, sustain: 0.09, decay: 0.22, volume: 0.5, lowpass: 0.18, punch: 0.5 } },
      { at: 0, def: { wave: 'noise', freq: 900, freqEnd: 200, attack: 0.004, sustain: 0.05, decay: 0.12, volume: 0.2, lowpass: 0.3 } },
      { at: 0.01, def: { wave: 'triangle', freq: 520, freqEnd: 505, attack: 0.002, sustain: 0.02, decay: 0.35, volume: 0.16, vibratoRate: 9, vibratoDepth: 0.01 } },
    ],
  },
  /** SQUEAKING PULLEY (3.1): a rising ee-YIK, and the rope's creak. */
  bandPulley: [
    { at: 0, def: { wave: 'square', duty: 0.3, freq: 820, freqEnd: 1050, attack: 0.005, sustain: 0.06, decay: 0.03, volume: 0.18, vibratoRate: 38, vibratoDepth: 0.04, lowpass: 0.5 } },
    { at: 0.1, def: { wave: 'square', duty: 0.22, freq: 1300, freqEnd: 2900, attack: 0.003, sustain: 0.09, decay: 0.05, volume: 0.24, punch: 0.6, vibratoRate: 55, vibratoDepth: 0.05, lowpass: 0.6 } },
    { at: 0.1, def: { wave: 'noise', freq: 5000, attack: 0.001, sustain: 0.015, decay: 0.02, volume: 0.08 } },
  ],
  /** SILVER TRUMPET (4.1): one short, bright BAH! (B flat, scooped up into the note). */
  bandTrumpet: [
    { at: 0, def: { wave: 'saw', freq: noteFreq('A#4') * 0.94, freqEnd: noteFreq('A#4'), attack: 0.012, sustain: 0.16, decay: 0.12, volume: 0.32, punch: 0.7, vibratoRate: 6, vibratoDepth: 0.008, lowpass: 0.55 } },
    { at: 0, def: { wave: 'square', duty: 0.35, freq: noteFreq('A#5') * 0.94, freqEnd: noteFreq('A#5'), attack: 0.015, sustain: 0.14, decay: 0.1, volume: 0.12, lowpass: 0.4 } },
    { at: 0, def: { wave: 'noise', freq: 2600, attack: 0.002, sustain: 0.02, decay: 0.03, volume: 0.06 } },
  ],
  /** THE LAST PIECE OF CHALK (5.5): a dry, syncopated skritch-ka. */
  bandChalk: [
    { at: 0, def: { wave: 'noise', freq: 7000, freqEnd: 4000, attack: 0.003, sustain: 0.05, decay: 0.03, volume: 0.22, crush: 2 } },
    { at: 0.055, def: { wave: 'noise', freq: 9000, attack: 0.002, sustain: 0.025, decay: 0.02, volume: 0.18 } },
    { at: 0.17, def: { wave: 'noise', freq: 2400, attack: 0.001, sustain: 0.012, decay: 0.03, volume: 0.26 } },
    { at: 0.17, def: { wave: 'square', duty: 0.5, freq: 1600, freqEnd: 900, attack: 0.001, sustain: 0.01, decay: 0.025, volume: 0.12 } },
  ],
  /** THE COOK'S CAMPAIGN POT (7.3): a deep KLANG where the pestle hits the dent. */
  bandPot: [
    { at: 0, def: { wave: 'triangle', freq: 131, freqEnd: 126, attack: 0.001, sustain: 0.04, decay: 0.7, volume: 0.42 } },
    { at: 0, def: { wave: 'square', duty: 0.125, freq: 347, freqEnd: 340, attack: 0.001, sustain: 0.02, decay: 0.45, volume: 0.12, lowpass: 0.35 } },
    { at: 0, def: { wave: 'triangle', freq: 571, attack: 0.001, sustain: 0.01, decay: 0.5, volume: 0.14, vibratoRate: 7, vibratoDepth: 0.006 } },
    { at: 0, def: { wave: 'noise', freq: 3200, freqEnd: 900, attack: 0.001, sustain: 0.015, decay: 0.05, volume: 0.3 } },
  ],
  /** ALEAUME'S MAIL RINGS (7.7): a quick chik-a-chik. */
  bandRings: [
    { at: 0, def: { wave: 'noise', freq: 11000, attack: 0.001, sustain: 0.02, decay: 0.035, volume: 0.24 } },
    { at: 0.002, def: { wave: 'triangle', freq: 3900, attack: 0.001, sustain: 0.005, decay: 0.05, volume: 0.07 } },
    { at: 0.085, def: { wave: 'noise', freq: 9000, attack: 0.001, sustain: 0.01, decay: 0.02, volume: 0.13 } },
    { at: 0.15, def: { wave: 'noise', freq: 11000, attack: 0.001, sustain: 0.02, decay: 0.04, volume: 0.24 } },
    { at: 0.152, def: { wave: 'triangle', freq: 4300, attack: 0.001, sustain: 0.005, decay: 0.06, volume: 0.07 } },
  ],
  /** The Professor's radiator (8.2): a knock, and the pipe knocking back a little late. */
  bandRadiator: [
    { at: 0, def: { wave: 'triangle', freq: 180, freqEnd: 120, attack: 0.001, sustain: 0.02, decay: 0.16, volume: 0.45 } },
    { at: 0, def: { wave: 'noise', freq: 2000, freqEnd: 600, attack: 0.001, sustain: 0.01, decay: 0.04, volume: 0.3 } },
    { at: 0.002, def: { wave: 'square', duty: 0.25, freq: 410, freqEnd: 395, attack: 0.001, sustain: 0.01, decay: 0.09, volume: 0.1, lowpass: 0.4 } },
    { at: 0.11, def: { wave: 'triangle', freq: 150, freqEnd: 110, attack: 0.001, sustain: 0.01, decay: 0.09, volume: 0.16 } },
  ],
} satisfies Record<string, AddedSound>;

export type BandSoundName = keyof typeof BAND_SOUNDS;

/** Each instrument's sound, and the radiator's. */
export const BAND_SOUND: Readonly<Record<BandId | 'radiator', BandSoundName>> = {
  'echo-bucket': 'bandBucket',
  'squeak-pulley': 'bandPulley',
  'silver-trumpet': 'bandTrumpet',
  'last-chalk': 'bandChalk',
  'campaign-pot': 'bandPot',
  'mail-rings': 'bandRings',
  radiator: 'bandRadiator',
};
