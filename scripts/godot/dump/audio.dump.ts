/**
 * The audio's fixtures (godot/src/core/audio/: synth.gd, patches.gd, beat_sounds.gd, band_sounds.gd,
 * medieval_music.gd, files.gd, audio_engine.gd; godot/tests/unit/test_synth.gd and test_audio.gd), computed in the
 * harness's Chromium with the real src/core/audio/*.ts.
 * - `note_freq`: [note, frequency] for every name noteFreq takes (A-G, sharp or not, octaves -9 to 9) and junk it
 *   refuses ([note, null, message]: the TS throws), with "A-0" and "C#-0" (an octave of minus zero, which it takes).
 * - `durations`: [name, soundDuration, the length renderSound gives at 22,050 Hz] for every synthesized sound
 *   (patches.ts SOUNDS, beatSounds.ts BEAT_SOUNDS, the band's synthesized ones and the bucket's stand-in, named
 *   `bandBucket_fallback` as godot/tools/bake_sounds.gd names its WAV).
 * - `sounds`, `beat_sounds`, `band_sounds`: every one of those rendered by renderSound at 22,050 Hz, the Float32Array
 *   samples themselves as little-endian float32 (exact: the renders are float32), one .bin per module; the layout lists
 *   [name, first sample, length]. Godot renders the same with Synth and compares within 1e-6.
 * - `medieval`: renderMedievalMusic(8000) (the TS test's rate: the same code at 22,050 Hz would be 1.2 MB), float32.
 * - `bucket_bark`: firstWoof and bucketBark over made-up barks (inputs(seed) noise and decaying tones, stored as they
 *   are: float32), at 16,000 and 48,000 Hz, plus silence (no woof) and a signal with no quiet gap; one .bin of the
 *   inputs and outputs, the layout [rate, input length, woof length, bark length] in order.
 * - `bus_gains`: busGains over SOUND on and off, MUSIC and SOUNDS levels, the tracks and ducking:
 *   [muted, music, sounds, track, duck, master, music gain, sfx gain].
 * - `trims`: each recorded sound (files.ts SOUND_FILES) decoded at 48,000 Hz (an OfflineAudioContext: the rate of the
 *   AudioContext on the phones the game ships to) and measured as engine.ts's leadingSilence measures it, channel 0:
 *   [name, the first sample louder than AUDIO.TRIM_LEVEL (-1: none), the seconds skipped, channels, length].
 *   godot/src/core/audio/files.gd holds the indices (FIRST_LOUD), test_audio.gd checks them against this.
 * - `bucket_decoded`: the band's bucket as the TS makes it on a phone: the bark decoded at 48,000 Hz, its leading
 *   silence skipped as the engine skips it, then bucketBark (float32). test_audio.gd compares
 *   godot/art-baked/audio/bandBucket.wav (godot/tools/bake_sounds.gd: ffmpeg's decode, then the port) with it: the
 *   same length, the samples within the two decoders' differences (a measured tolerance).
 */
import { AUDIO } from '../../../src/config';
import { BAND_SOUNDS, bucketBark, firstWoof, type AddedSound } from '../../../src/core/audio/bandSounds';
import { BEAT_SOUNDS } from '../../../src/core/audio/beatSounds';
import { busGains, type MusicTrack } from '../../../src/core/audio/engine';
import { SOUND_FILES } from '../../../src/core/audio/files';
import { renderMedievalMusic } from '../../../src/core/audio/medievalMusic';
import { SOUNDS } from '../../../src/core/audio/patches';
import { noteFreq, renderSound, soundDuration, type Sound } from '../../../src/core/audio/synth';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'audio';
const RATE = 22050;
const TRIM_RATE = 48000;

/** A fixture of float32s: <name>.bin (little-endian float32) and the layout in <name>.json (run.mjs writes `bin`). */
function binary32(name: string, source: string, layout: unknown, values: ArrayLike<number>): Fixture {
  const bytes = new Uint8Array(values.length * 4);
  const out = new DataView(bytes.buffer);
  for (let k = 0; k < values.length; k++) out.setFloat32(k * 4, values[k]!, true);
  let text = '';
  for (let k = 0; k < bytes.length; k += 0x8000) text += String.fromCharCode(...bytes.subarray(k, k + 0x8000));
  return { area: AREA, name, source, cases: layout, bin: btoa(text) };
}

/** Renders a table of sounds, one after the other in one buffer: the layout and the samples. */
function renders(name: string, source: string, sounds: Array<[string, Sound]>): Fixture {
  const parts = sounds.map(([n, s]) => [n, renderSound(s, RATE)] as const);
  const total = parts.reduce((sum, [, data]) => sum + data.length, 0);
  const all = new Float32Array(total);
  const layout: Array<[string, number, number]> = [];
  let at = 0;
  for (const [n, data] of parts) {
    all.set(data, at);
    layout.push([n, at, data.length]);
    at += data.length;
  }
  return binary32(name, source, { rate: RATE, format: 'float32', sounds: layout }, all);
}

/** The band's synthesized sounds, the bucket's stand-in under the name its WAV has. */
function bandSynth(): Array<[string, Sound]> {
  const out: Array<[string, Sound]> = [];
  for (const [name, def] of Object.entries(BAND_SOUNDS) as Array<[string, AddedSound]>) {
    if (!Array.isArray(def) && 'from' in def) out.push([`${name}_fallback`, def.fallback]);
    else out.push([name, def as Sound]);
  }
  return out;
}

function noteCases(): unknown[] {
  const out: unknown[] = [];
  for (const letter of 'ABCDEFG') {
    for (const sharp of ['', '#']) {
      for (let oct = -9; oct <= 9; oct++) {
        const note = `${letter}${sharp}${oct}`;
        out.push([note, d(noteFreq(note))]);
      }
    }
  }
  for (const note of ['A-0', 'C#-0', 'H2', 'A', 'A10', 'a4', 'Bb4', '', ' A4', 'A4 ', 'A4\n', 'A#', '#4', 'A##4', 'A-', 'A--1', 'A+1', 'C٤4', 'A4.0', 'AA4']) {
    try {
      out.push([note, d(noteFreq(note))]);
    } catch (e) {
      out.push([note, null, (e as Error).message]);
    }
  }
  return out;
}

function durations(): unknown[] {
  const all: Array<[string, Sound]> = [
    ...(Object.entries(SOUNDS) as Array<[string, Sound]>),
    ...(Object.entries(BEAT_SOUNDS) as Array<[string, Sound]>),
    ...bandSynth(),
  ];
  return all.map(([name, s]) => [name, d(soundDuration(s)), renderSound(s, RATE).length]);
}

/** A made-up recording of barks at `rate`: quiet noise, woofs (decaying tones with noise), gaps. */
function barks(rate: number, seed: number, seconds: number): Float32Array {
  const rnd = inputs(seed);
  const out = new Float32Array(Math.round(rate * seconds));
  const woofs = [
    [0.08, 0.12, 0.8, 310],
    [0.27, 0.09, 0.45, 260],
    [0.33, 0.05, 0.3, 420],
  ];
  for (let k = 0; k < out.length; k++) {
    const t = k / rate;
    let v = (rnd() - 0.5) * 0.004;
    for (const [at, len, amp, hz] of woofs) {
      if (t >= at! && t < at! + len!) {
        const u = t - at!;
        v += amp! * Math.sin(2 * Math.PI * hz! * u) * Math.exp(-u / (len! * 0.4)) + (rnd() - 0.5) * 0.1 * amp!;
      }
    }
    out[k] = v;
  }
  return out;
}

function bucketCases(): Fixture {
  const inputsList: Array<[number, Float32Array]> = [
    [16000, barks(16000, 1, 0.5)],
    [48000, barks(48000, 2, 0.4)],
    [16000, new Float32Array(400)],
    [16000, Float32Array.from({ length: 900 }, (_, k) => 0.5 + 0.25 * ((k * 37) % 11) / 11)],
  ];
  const layout: number[][] = [];
  const values: number[] = [];
  for (const [rate, data] of inputsList) {
    const woof = firstWoof(data, rate);
    const bark = bucketBark(data, rate);
    layout.push([rate, data.length, woof.length, bark.length]);
    for (const part of [data, woof, bark]) for (const v of part) values.push(v);
  }
  return binary32('bucket_bark', 'src/core/audio/bandSounds.ts', { format: 'float32', cases: layout }, values);
}

function busCases(): unknown[] {
  const out: unknown[] = [];
  const tracks: MusicTrack[] = ['intro', 'greenzone', 'medieval', 'level2', 'level8'];
  for (const muted of [false, true]) {
    for (const music of [0, 0.1, 0.25, 0.4, 0.55, 0.7, 0.85, 1]) {
      for (const sounds of [0, 0.25, 0.7, 1]) {
        for (const track of tracks) {
          for (const duck of [1, 0.4, 0]) {
            const g = busGains({ muted, music, sounds }, track, duck);
            out.push([muted, d(music), d(sounds), track, d(duck), d(g.master), d(g.music), d(g.sfx)]);
          }
        }
      }
    }
  }
  return out;
}

/** engine.ts's leadingSilence, which the module keeps to itself: the first sample's index, and the seconds. */
function leading(ch: Float32Array, rate: number): [number, number] {
  for (let i = 0; i < ch.length; i++) if (Math.abs(ch[i]!) > AUDIO.TRIM_LEVEL) return [i, Math.max(0, i / rate - 0.01)];
  return [-1, 0];
}

/** The bark's bucket from the browser's own decode at TRIM_RATE (engine.ts's addedBuffer once the file is decoded). */
async function bucketDecoded(): Promise<Fixture> {
  const data = await (await fetch(SOUND_FILES.bark)).arrayBuffer();
  const buffer = await new OfflineAudioContext(1, 1, TRIM_RATE).decodeAudioData(data);
  const rate = buffer.sampleRate;
  const [, offset] = leading(buffer.getChannelData(0), rate);
  const y = BAND_SOUNDS.bandBucket.make(buffer.getChannelData(0).subarray(Math.floor(offset * rate)), rate);
  return binary32('bucket_decoded', 'src/core/audio/bandSounds.ts', { rate, format: 'float32', length: y.length }, y);
}

async function trims(): Promise<unknown[]> {
  const out: unknown[] = [];
  for (const [name, url] of Object.entries(SOUND_FILES)) {
    const data = await (await fetch(url)).arrayBuffer();
    const buffer = await new OfflineAudioContext(1, 1, TRIM_RATE).decodeAudioData(data);
    const [i, seconds] = leading(buffer.getChannelData(0), buffer.sampleRate);
    out.push([name, i, d(seconds), buffer.numberOfChannels, buffer.length]);
  }
  return out;
}

export async function dump(): Promise<Fixture[]> {
  return [
    fixture(AREA, 'note_freq', 'src/core/audio/synth.ts', noteCases()),
    fixture(AREA, 'durations', 'src/core/audio/synth.ts', durations()),
    renders('sounds', 'src/core/audio/patches.ts', Object.entries(SOUNDS) as Array<[string, Sound]>),
    renders('beat_sounds', 'src/core/audio/beatSounds.ts', Object.entries(BEAT_SOUNDS) as Array<[string, Sound]>),
    renders('band_sounds', 'src/core/audio/bandSounds.ts', bandSynth()),
    binary32('medieval', 'src/core/audio/medievalMusic.ts', { rate: 8000, format: 'float32' }, renderMedievalMusic(8000)),
    bucketCases(),
    fixture(AREA, 'bus_gains', 'src/core/audio/engine.ts', busCases()),
    fixture(AREA, 'trims', 'src/core/audio/engine.ts', await trims()),
    await bucketDecoded(),
  ];
}
