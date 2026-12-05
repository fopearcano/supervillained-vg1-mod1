import { STORY } from '../../../config';
import type { AudioEngine, Voice } from '../../../core/audio/engine';
import { BAND_SOUND } from '../../../core/audio/bandSounds';
import { FunkLoop, type DueNote, type LoopPart } from '../../../systems/story/funkLoop';

/**
 * Plays the One-Dog Band's funk loop (systems/story/funkLoop.ts) through the AudioEngine: notes
 * scheduled a little ahead on the audio clock (or, before sound can play, kept on the frame's
 * time, so the drawings still move in time with the sound off). One loop at a time: starting one
 * stops any other. It stops, notes already scheduled included, when told to (leaving the Book)
 * or when the app goes to the background; coming back finds it stopped, never playing twice.
 */
export class LoopPlayer {
  private static current: LoopPlayer | null = null;
  private loop: FunkLoop | null = null;
  /** Seconds since the loop's first note (negative before it). */
  private t = 0;
  /** The audio clock at the first note, or null: the loop keeps the frame's time. */
  private origin: number | null = null;
  private voices: Array<{ voice: Voice; time: number }> = [];
  /** Notes handed to the audio, not yet reached (the pads strike when they are). */
  private ahead: DueNote[] = [];
  private readonly onVisibility = (): void => {
    if (document.hidden) this.stop();
  };

  constructor(private readonly audio: AudioEngine) {}

  get playing(): boolean {
    return this.loop !== null;
  }

  /** The beat now (for the drummer's pulse), and how far into it (0-1). */
  get beat(): { n: number; phase: number } {
    if (!this.loop || this.t < 0) return { n: -1, phase: 0 };
    const len = this.loop.stepSeconds * 4;
    return { n: Math.floor(this.t / len), phase: (this.t % len) / len };
  }

  start(): void {
    LoopPlayer.current?.stop();
    LoopPlayer.current = this;
    const B = STORY.BAND;
    this.loop = FunkLoop.fromBpm(B.BPM, B.STEPS);
    const clock = this.audio.clock;
    this.origin = clock === null ? null : clock + B.LEAD;
    this.t = -B.LEAD;
    this.voices = [];
    this.ahead = [];
    document.addEventListener('visibilitychange', this.onVisibility);
  }

  /** Stops: every note still sounding or scheduled is silenced. */
  stop(): void {
    for (const v of this.voices) v.voice.stop();
    this.voices = [];
    this.ahead = [];
    this.loop = null;
    document.removeEventListener('visibilitychange', this.onVisibility);
    if (LoopPlayer.current === this) LoopPlayer.current = null;
  }

  toggle(part: LoopPart): void {
    this.loop?.toggle(part);
  }

  isOn(part: LoopPart): boolean {
    return this.loop?.isOn(part) ?? false;
  }

  isAsked(part: LoopPart): boolean {
    return this.loop?.isAsked(part) ?? false;
  }

  /** Schedules what is coming and returns the notes reached since the last call (to strike the pads). */
  update(dt: number): DueNote[] {
    const loop = this.loop;
    if (!loop) return [];
    if (this.origin !== null) {
      const clock = this.audio.clock;
      // The audio stopped under it (backgrounded): stop with it.
      if (clock === null) {
        this.stop();
        return [];
      }
      this.t = clock - this.origin;
    } else this.t += dt;
    for (const n of loop.due(this.t + STORY.BAND.LOOKAHEAD)) {
      // A note already well behind (the frames stalled) is let go, not played late with the rest.
      if (n.time < this.t - STORY.BAND.LOOKAHEAD) continue;
      const voice = this.audio.play(BAND_SOUND[n.part], { delay: Math.max(0, n.time - this.t), always: true, rate: n.rate ?? 1, volume: n.volume ?? 1 });
      if (voice) this.voices.push({ voice, time: n.time });
      this.ahead.push(n);
    }
    // A note is let go once it has had a second to sound (the longest is under that).
    this.voices = this.voices.filter((v) => v.time > this.t - 1);
    const reached = this.ahead.filter((n) => n.time <= this.t);
    this.ahead = this.ahead.filter((n) => n.time > this.t);
    return reached;
  }
}
