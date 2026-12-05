import { isLandscape } from '../../core/app/display';
import { RhythmView } from '../../ui/minigames/rhythmView';
import { DIFFICULTY, STORY } from '../../config';
import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { MiniGame, type MiniResult } from './miniGame';

/**
 * Beat games. Cues travel toward a hit line; press on the beat.
 *  - choice mode (3.3 the art of weeping): two gestures are offered on every beat; only the next
 *    one in the right order (kneel, weep, honour, shame, vengeance) moves the crowd.
 *  - single mode (4.1 Veni Creator): raise the banners on every beat.
 */
export interface RhythmOptions {
  mode: 'choice' | 'single';
  beats: number;
  bpm: number;
  /** Correct sequence (choice mode), cycled. */
  sequence?: string[];
  title: string;
  need: number;
  /** Single mode: the word on each cue (RAISE, ROW...), the objective and the feedback lines. */
  cue?: string;
  objective?: string;
  hit?: string;
  miss?: string;
}

export class RhythmGame extends MiniGame {
  /** Backdrop, lane, cues, labels and tears: ui/minigames/rhythmView.ts. */
  private readonly view: RhythmView;
  private beatTime: number;
  /** The hit window, either side of a beat (STORY.RHYTHM.WINDOW by OPTIONS > DIFFICULTY; set in start). */
  private window: number = STORY.RHYTHM.WINDOW;
  private hits = 0;
  private judged = new Set<number>();
  private feedback = 0;
  private feedbackText = '';
  private lastBeatSound = -1;
  /** For each beat (choice mode): which side holds the right gesture, and the decoy. */
  private readonly layoutBeats: Array<{ correct: string; decoy: string; side: 0 | 1 }> = [];

  constructor(private readonly o: RhythmOptions) {
    super();
    this.beatTime = 60 / o.bpm;
    this.view = new RhythmView(o.title, o.mode, o.beats, o.cue);
    this.objective = o.objective ?? (o.mode === 'choice' ? 'PICK THE RIGHT GESTURE ON THE BEAT' : 'RAISE THE BANNERS ON THE BEAT');
    const seq = o.sequence ?? ['RAISE'];
    for (let k = 0; k < o.beats; k++) {
      const correct = seq[k % seq.length]!;
      let decoy = seq[(k + 2 + Math.floor(Math.random() * (seq.length - 1))) % seq.length]!;
      if (decoy === correct) decoy = seq[(k + 1) % seq.length]!;
      this.layoutBeats.push({ correct, decoy, side: Math.random() < 0.5 ? 0 : 1 });
    }
    this.root.addChild(this.view);
  }

  protected override onLayout(): void {
    const { w, h } = this;
    this.view.layout(w, h);
  }

  start(ctx: StoryScene): void {
    ctx.setControls(false);
    this.time = -STORY.RHYTHM.START_DELAY;
    this.window = STORY.RHYTHM.WINDOW * DIFFICULTY.LEVELS[ctx.game.difficulty].RHYTHM_WINDOW;
  }

  /** Autopilot: one press per beat, with timing noise and the odd wrong gesture. */
  private plan: Array<{ at: number; side: 0 | 1; done: boolean }> | null = null;
  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    if (!this.plan) {
      const sigma = 0.025 + (1 - p.policy.skill) * 0.12;
      this.plan = this.layoutBeats.map((b, k) => {
        const right = p.random() < 0.7 + 0.3 * p.policy.skill;
        return { at: this.beatAt(k) + p.gauss(sigma), side: (right ? b.side : 1 - b.side) as 0 | 1, done: false };
      });
    }
    for (const q of this.plan) {
      if (q.done || this.time < q.at) continue;
      q.done = true;
      p.press(ctx, this.o.mode === 'single' ? 'confirm' : q.side === 0 ? 'left' : 'right');
      break;
    }
  }

  private beatAt(k: number): number {
    return k * this.beatTime;
  }

  private judge(k: number, ok: boolean, ctx: StoryScene): void {
    this.judged.add(k);
    if (ok) {
      this.hits++;
      this.feedbackText = this.o.mode === 'choice' ? 'THEY WEEP BACK!' : (this.o.hit ?? 'ON THE BEAT!');
      ctx.game.audio.play(this.o.mode === 'choice' ? 'star' : 'treat');
      this.view.showTear(this.hits);
      if (this.o.mode === 'choice') ctx.apply({ sentiment: STORY.WEEP_HIT });
    } else {
      this.feedbackText = this.o.mode === 'choice' ? 'TOO DRY' : (this.o.miss ?? 'OFF BEAT');
      ctx.game.audio.play('empty');
    }
    this.feedback = 0.6;
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const input = ctx.game.input;
    const { w, h } = this;
    const lineY = h - 70;
    const speed = STORY.RHYTHM.CUE_SPEED;
    // Metronome
    const beatIdx = Math.floor(this.time / this.beatTime);
    if (beatIdx >= 0 && beatIdx !== this.lastBeatSound && beatIdx < this.o.beats) {
      this.lastBeatSound = beatIdx;
      ctx.game.audio.play('click', { volume: 0.5 });
    }
    // Which beat is closest now?
    const near = Math.round(this.time / this.beatTime);
    const dtBeat = this.time - this.beatAt(near);
    const inWindow = near >= 0 && near < this.o.beats && Math.abs(dtBeat) <= this.window && !this.judged.has(near);
    // Input
    let pressed: 0 | 1 | -1 = -1;
    const taps = input.consumeTaps();
    // Sideways the box (and so the place to tap) starts higher: the view knows where.
    const tapTop = isLandscape(w, h) ? this.view.tapTop : h - 120;
    for (const t of taps) if (t.y > tapTop) pressed = this.o.mode === 'single' ? 0 : t.x < w / 2 ? 0 : 1;
    if (input.consume('left')) pressed = 0;
    if (input.consume('right')) pressed = 1;
    if (input.consumeAny(['confirm', 'action', 'pee', 'up'])) pressed = this.o.mode === 'single' ? 0 : pressed;
    if (pressed >= 0) {
      if (inWindow) {
        const b = this.layoutBeats[near]!;
        this.judge(near, this.o.mode === 'single' || pressed === b.side, ctx);
      } else {
        this.feedbackText = 'TOO EARLY';
        this.feedback = 0.4;
      }
    }
    // Missed beats
    for (let k = 0; k < this.o.beats; k++) if (!this.judged.has(k) && this.time - this.beatAt(k) > this.window) this.judge(k, false, ctx);

    this.feedback -= dt;
    // Draw lane + cues, labels, score, status; the shown tears fall.
    this.view.draw({
      w,
      h,
      dt,
      time: this.time,
      lineY,
      speed,
      dtBeat,
      near,
      mode: this.o.mode,
      beats: this.o.beats,
      hits: this.hits,
      beatAt: (k) => this.beatAt(k),
      judged: this.judged,
      layoutBeats: this.layoutBeats,
      status: this.feedback > 0 ? this.feedbackText : this.o.mode === 'choice' ? `ORDER: ${(this.o.sequence ?? []).join(' > ')}` : '',
    });

    if (this.time > this.beatAt(this.o.beats - 1) + 0.8) return this.hits >= this.o.need ? 'won' : 'lost';
    return 'running';
  }
}

export const WEEPING = ['KNEEL', 'WEEP', 'HONOUR', 'SHAME', 'VENGEANCE'];

export function weeping(round: number): RhythmGame {
  const W = STORY.WEEPING;
  return new RhythmGame({ mode: 'choice', beats: W.BEATS, bpm: round === 1 ? W.BPM_ROUND1 : W.BPM_ROUND2, sequence: WEEPING, title: round === 1 ? 'THE ENVOYS WEEP' : 'THE DOGE TAKES THE CROSS', need: W.NEED });
}

/** 4.1: raise shields and banners as the clergy sing; a sailor quietly sets him right. */
export function parade(): RhythmGame {
  const P = STORY.PARADE;
  return new RhythmGame({
    mode: 'single',
    beats: P.BEATS,
    bpm: P.BPM,
    title: 'VENI CREATOR',
    need: P.NEED,
    objective: 'RAISE SHIELDS AND BANNERS ON THE BEAT',
    miss: 'THE SAILOR SETS HIM RIGHT',
  });
}

/** 4.3: rowing the galleys into the harbor of Zara, on the eve of Saint Martin. */
export function rowing(): RhythmGame {
  const P = STORY.PARADE;
  return new RhythmGame({
    mode: 'single',
    beats: P.BEATS,
    bpm: P.BPM - 8,
    title: 'INTO THE HARBOUR',
    need: P.NEED,
    cue: 'ROW',
    objective: 'ROW ON THE BEAT',
    hit: 'STROKE!',
    miss: 'OUT OF TIME',
  });
}
