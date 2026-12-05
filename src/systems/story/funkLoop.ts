/**
 * The One-Dog Band's funk loop (pure, tested): two bars of sixteenth notes played by the six
 * instruments, the Professor's radiator keeping time on every beat. Each part has its own places
 * in the bar, so each is heard. Dropping a part out or bringing it back waits for the next beat.
 * The Book (ui/story/band/) schedules what `due` returns on the audio clock.
 */
import { BAND_IDS, type BandId } from '../campaign/band';

export type LoopPart = BandId | 'radiator';

/** The parts, as the Book lists them: the drummer first. */
export const LOOP_PARTS: readonly LoopPart[] = ['radiator', ...BAND_IDS];

export interface LoopNote {
  part: LoopPart;
  /** The sixteenth in the two bars (0-31). */
  step: number;
  /** Playback rate (pitch); 1 when not given. */
  rate?: number;
  volume?: number;
}

/**
 * The groove (two bars, sixteenths, 4 to a beat). The radiator knocks every beat, a shade lower and
 * softer on the off ones and once more, quietly, before the top (it is a little uneven); the bucket
 * is the kick, the pot the backbeat, the rings the offbeat shaker, the chalk scratches after the one,
 * the pulley squeaks into the second bar, and the trumpet answers the bucket's last BWOOF.
 */
export const FUNK_PATTERN: readonly LoopNote[] = [
  ...[0, 8, 16, 24].map((step) => ({ part: 'radiator' as const, step })),
  ...[4, 12, 20, 28].map((step) => ({ part: 'radiator' as const, step, rate: 0.95, volume: 0.8 })),
  { part: 'radiator', step: 31, rate: 1.05, volume: 0.4 },
  ...[0, 10, 16, 24].map((step) => ({ part: 'echo-bucket' as const, step })),
  ...[4, 12, 20, 28].map((step) => ({ part: 'campaign-pot' as const, step, volume: 0.8 })),
  ...[6, 14, 22, 30].map((step) => ({ part: 'mail-rings' as const, step, volume: 0.9 })),
  ...[2, 18].map((step) => ({ part: 'last-chalk' as const, step })),
  { part: 'squeak-pulley', step: 15, volume: 0.8 },
  { part: 'silver-trumpet', step: 27 },
];

/** Sixteenths in a beat. */
export const STEPS_PER_BEAT = 4;

/** A note to play: the pattern's note at its time (seconds from the loop's start). */
export interface DueNote extends LoopNote {
  time: number;
  /** Its sixteenth from the start, counting every bar (step is this in the two bars). */
  index: number;
}

export class FunkLoop {
  private readonly on = new Set<LoopPart>(LOOP_PARTS);
  private readonly asked = new Set<LoopPart>();
  /** The next sixteenth (from the start) not yet handed out by `due`. */
  private next = 0;
  private readonly byStep: LoopNote[][];

  constructor(
    /** One sixteenth, in seconds. */
    readonly stepSeconds: number,
    /** Sixteenths in the loop (two bars: 32). */
    readonly steps: number,
    pattern: readonly LoopNote[] = FUNK_PATTERN,
  ) {
    this.byStep = Array.from({ length: steps }, () => []);
    for (const n of pattern) this.byStep[n.step % steps]!.push(n);
  }

  /** From BPM: a beat is four sixteenths. */
  static fromBpm(bpm: number, steps: number, pattern?: readonly LoopNote[]): FunkLoop {
    return new FunkLoop(60 / bpm / STEPS_PER_BEAT, steps, pattern);
  }

  /** The loop's length (s). */
  get length(): number {
    return this.stepSeconds * this.steps;
  }

  /**
   * The notes from where the last call stopped up to (not including) `until` (seconds from the
   * start), in time order. A toggle asked for applies at the first beat handed out after it.
   */
  due(until: number): DueNote[] {
    const out: DueNote[] = [];
    while (this.next * this.stepSeconds < until) {
      const index = this.next++;
      const step = index % this.steps;
      if (step % STEPS_PER_BEAT === 0) this.applyAsked();
      for (const n of this.byStep[step]!) if (this.on.has(n.part)) out.push({ ...n, time: index * this.stepSeconds, index });
    }
    return out;
  }

  private applyAsked(): void {
    for (const p of this.asked) {
      if (this.on.has(p)) this.on.delete(p);
      else this.on.add(p);
    }
    this.asked.clear();
  }

  /** Drops a part out, or brings it back, on the next beat; asked twice before it, nothing changes. */
  toggle(part: LoopPart): void {
    if (this.asked.has(part)) this.asked.delete(part);
    else this.asked.add(part);
  }

  /** Playing now (as scheduled). */
  isOn(part: LoopPart): boolean {
    return this.on.has(part);
  }

  /** Waiting for the next beat to change. */
  isAsked(part: LoopPart): boolean {
    return this.asked.has(part);
  }

  /** The beat (counting from 0) at `t` seconds from the start. */
  beatAt(t: number): number {
    return Math.floor(t / (this.stepSeconds * STEPS_PER_BEAT));
  }
}
