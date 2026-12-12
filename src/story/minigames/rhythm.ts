import { DIFFICULTY, STORY } from '../../config';
import { beatAt, beatInterval, newRhythm, rhythmConfig, rhythmWon, stepRhythm, type RhythmConfig, type RhythmEvent, type RhythmLevel, type RhythmState } from '../../systems/story/rhythm';
import { RhythmView } from '../../ui/minigames/rhythmView';
import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { MiniGame, type MiniResult } from './miniGame';

/**
 * The beat games: 4.1 Veni Creator (raise the banners as the clergy sing) and 4.3 into the
 * harbour of Zara (row). Cues come down a track to the hit frame; press on the beat. The rules
 * (count-in, windows, what a press out of time costs, the end) are systems/story/rhythm.ts; this is
 * the glue: presses (a finger anywhere, judged where it goes down; Space, Enter, J, X or an arrow),
 * the sounds, the lines, the view (ui/minigames/rhythmView.ts) and the autopilot.
 */
export interface RhythmOptions extends RhythmLevel {
  title: string;
  /** The HUD objective (it names no input: the same for touch and keys). */
  objective: string;
  /** The word on each cue (RAISE when unset). */
  cue?: string;
  /** The status lines for a beat struck and a beat missed (ON THE BEAT! and OFF BEAT when unset). */
  hit?: string;
  miss?: string;
  /** The line on the banner at the end, won or lost. */
  won: string;
  lost: string;
}

/**
 * A beat's first press too early (it loses that beat), a press after a beat already judged that
 * costs nothing, and one press too many for a beat (it loses the next): systems/story/rhythm.ts.
 */
export const RHYTHM_EARLY = 'TOO EARLY';
export const RHYTHM_LATE = 'TOO LATE';
export const RHYTHM_EXTRA = 'ONE PRESS A BEAT';

/** Every status line a beat game can show (tests/rhythm.test.ts: each fits on one line). */
export function rhythmStatuses(o: RhythmOptions): string[] {
  return [o.hit ?? 'ON THE BEAT!', o.miss ?? 'OFF BEAT', RHYTHM_EARLY, RHYTHM_LATE, RHYTHM_EXTRA];
}

export class RhythmGame extends MiniGame {
  /** Backdrop, box, track, cues, labels and banners: ui/minigames/rhythmView.ts. */
  private readonly view: RhythmView;
  private cfg: RhythmConfig;
  private s: RhythmState;
  private feedbackText = '';
  /** The feedback shows until this time (s, the game's clock). */
  private feedbackUntil = -Infinity;
  /** Autopilot: one press per beat, each off by its own noise. */
  private plan: Array<{ at: number; done: boolean }> | null = null;

  constructor(private readonly o: RhythmOptions) {
    super();
    this.view = new RhythmView(o.title, o.beats, o.cue ?? 'RAISE');
    this.objective = o.objective;
    this.ending.won = o.won;
    this.ending.lost = o.lost;
    this.hushMusic = true;
    // As tuned until start() reads OPTIONS > DIFFICULTY.
    this.cfg = rhythmConfig(o, STORY.RHYTHM, 1);
    this.s = newRhythm(this.cfg);
    this.time = this.s.time;
    this.root.addChild(this.view);
  }

  protected override onLayout(): void {
    this.view.layout(this.w, this.h);
  }

  start(ctx: StoryScene): void {
    this.cfg = rhythmConfig(this.o, STORY.RHYTHM, DIFFICULTY.LEVELS[ctx.game.difficulty].RHYTHM_WINDOW);
    this.s = newRhythm(this.cfg);
    this.time = this.s.time;
  }

  override pilot(_dt: number, ctx: StoryScene, p: Autopilot): void {
    if (!this.plan) {
      const P = STORY.PILOT;
      const sigma = P.RHYTHM_SIGMA + (1 - p.policy.skill) * P.RHYTHM_SIGMA_UNSKILLED;
      this.plan = Array.from({ length: this.cfg.beats }, (_, k) => ({ at: beatAt(this.cfg, k) + p.gauss(sigma), done: false }));
    }
    for (const q of this.plan) {
      if (q.done || this.time < q.at) continue;
      q.done = true;
      p.press(ctx, 'confirm');
      break;
    }
  }

  update(dt: number, ctx: StoryScene): MiniResult {
    const input = ctx.game.input;
    // A finger anywhere (MENU is a button of its own: it never comes here), or a key; both queues drained.
    const finger = input.consumePresses().length > 0;
    const key = input.consumeAny(['confirm', 'action', 'pee', 'up', 'left', 'right']);
    const events = stepRhythm(this.s, this.cfg, finger || key, dt);
    this.time = this.s.time;
    for (const e of events) this.sound(e, ctx);
    this.redraw();
    if (!this.s.ended) return 'running';
    return rhythmWon(this.s, this.cfg) ? 'won' : 'lost';
  }

  /** What a step did, heard and read. */
  private sound(e: RhythmEvent, ctx: StoryScene): void {
    const R = STORY.RHYTHM;
    const audio = ctx.game.audio;
    switch (e.kind) {
      case 'click':
        audio.play('click', { volume: 0.5 });
        return;
      case 'hit':
        audio.play('treat');
        this.feedback(this.o.hit ?? 'ON THE BEAT!', R.FEEDBACK);
        return;
      case 'miss':
        audio.play('empty');
        this.feedback(this.o.miss ?? 'OFF BEAT', R.FEEDBACK);
        return;
      case 'early':
        audio.play('empty');
        this.feedback(RHYTHM_EARLY, R.FEEDBACK);
        return;
      case 'extra':
        audio.play('empty');
        this.feedback(RHYTHM_EXTRA, R.FEEDBACK);
        return;
      case 'late':
        this.feedback(RHYTHM_LATE, R.FEEDBACK_SHORT);
        return;
    }
  }

  private feedback(text: string, seconds: number): void {
    this.feedbackText = text;
    this.feedbackUntil = this.s.time + seconds;
  }

  override redraw(): void {
    const s = this.s;
    this.view.draw({
      time: s.time,
      interval: beatInterval(this.cfg),
      countIn: this.cfg.countIn,
      need: this.cfg.need,
      hits: s.hits,
      marks: s.marks,
      hitAt: s.hitAt,
      status: s.time < this.feedbackUntil ? this.feedbackText : '',
      touch: this.touch,
    });
  }
}

/** 4.1: raise shields and banners as the clergy sing; a sailor quietly sets him right. */
export const PARADE_RHYTHM: RhythmOptions = {
  beats: STORY.PARADE.BEATS,
  bpm: STORY.PARADE.BPM,
  need: STORY.PARADE.NEED,
  title: 'VENI CREATOR',
  objective: 'RAISE SHIELDS AND BANNERS ON THE BEAT',
  miss: 'RIGHTED BY A SAILOR',
  won: 'THE BANNERS RISE AS ONE',
  lost: 'THE FLEET SAILS ALL THE SAME',
};

/** 4.3: rowing the galleys into the harbour of Zara, on the eve of Saint Martin. */
export const ROWING_RHYTHM: RhythmOptions = {
  beats: STORY.ROWING.BEATS,
  bpm: STORY.ROWING.BPM,
  need: STORY.ROWING.NEED,
  title: 'INTO THE HARBOUR',
  objective: 'ROW ON THE BEAT',
  cue: 'ROW',
  hit: 'STROKE!',
  miss: 'OUT OF TIME',
  won: 'IN STROKE, INTO THE HARBOUR',
  lost: 'INTO THE HARBOUR, OUT OF TIME',
};

export function parade(): RhythmGame {
  return new RhythmGame(PARADE_RHYTHM);
}

export function rowing(): RhythmGame {
  return new RhythmGame(ROWING_RHYTHM);
}
