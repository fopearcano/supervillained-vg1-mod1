import { DIFFICULTY, STORY } from '../../config';
import type { Voice } from '../../core/audio/engine';
import { BEAT_VOICE_SOUND } from '../../core/audio/beatSounds';
import type { CharacterKey } from '../../core/assets/manifest';
import { dreamSkin } from '../../systems/campaign/costumes';
import { notesDue, pitchRate, ROWING_CALL, VENI_CREATOR, type BeatScore, type ScoreNote } from '../../systems/story/beatScore';
import { beatAt, beatInterval, newRhythm, rhythmConfig, rhythmWon, stepRhythm, type RhythmConfig, type RhythmEvent, type RhythmLevel, type RhythmState } from '../../systems/story/rhythm';
import type { BeatPose } from '../../ui/minigames/beatFigure';
import { RhythmView } from '../../ui/minigames/rhythmView';
import type { Autopilot } from '../pilot/autopilot';
import type { StoryScene } from '../engine/storyScene';
import { MiniGame, type MiniResult } from './miniGame';

/**
 * The beat games: 4.1 Veni Creator (raise the banners as the clergy sing) and 4.3 into the
 * harbour of Zara (row). Cues come down a track to the hit frame; press on the beat. The rules
 * (count-in, windows, what a press out of time costs, the end) are systems/story/rhythm.ts; this is
 * the glue: presses (a finger anywhere, judged where it goes down; Space, Enter, J, X or an arrow),
 * the sounds and the game's own music on its beats (systems/story/beatScore.ts, core/audio/
 * beatSounds.ts), the lines, the view with Zampanò on the board (ui/minigames/rhythmView.ts) and
 * the autopilot.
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
  /** The game's own music, on its beats (none when unset: the clicks alone). */
  score?: BeatScore;
  /** Zampanò on the board: marching (the parade) or rowing (none when unset). */
  figure?: BeatPose;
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
  /** The chant's and the drone's notes still sounding (a chant note is cut at the next one's onset). */
  private voices: Partial<Record<'chant' | 'drone', Voice>> = {};

  constructor(private readonly o: RhythmOptions) {
    super();
    this.view = new RhythmView(o.title, o.beats, o.cue ?? 'RAISE');
    this.objective = o.objective;
    this.ending.won = o.won;
    this.ending.lost = o.lost;
    this.hushMusic = true;
    // Lost, TRY AGAIN from the count-in (a fresh game from its factory) or GO ON (DECISIONS.md).
    this.retry = true;
    // The board has its own Zampanò: the stage's is kept off while it runs.
    this.hidesPlayer = true;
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
    const D = DIFFICULTY.LEVELS[ctx.game.difficulty];
    this.cfg = rhythmConfig(this.o, STORY.RHYTHM, D.RHYTHM_WINDOW, D.RHYTHM_TEMPO);
    this.s = newRhythm(this.cfg);
    this.time = this.s.time;
    this.voices = {};
    if (this.o.figure) this.view.setFigure(ctx.costume(dreamSkin()) as CharacterKey, this.o.figure);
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
    const interval = beatInterval(this.cfg);
    const from = this.s.time / interval;
    const events = stepRhythm(this.s, this.cfg, finger || key, dt);
    this.time = this.s.time;
    for (const e of events) this.sound(e, ctx);
    // The music's notes whose beat position this step reached: in the same step as their beat's click.
    if (this.o.score) for (const n of notesDue(this.o.score, from, this.s.time / interval)) this.note(n, ctx);
    this.redraw();
    if (!this.s.ended) return 'running';
    return rhythmWon(this.s, this.cfg) ? 'won' : 'lost';
  }

  /**
   * A note of the game's music, heard (on the sound-effects bus: OPTIONS > SOUNDS; nothing without
   * an AudioContext, where play gives null). A chant note cuts the one before it (legato); a drone
   * is gone before the next.
   */
  private note(n: ScoreNote, ctx: StoryScene): void {
    const held = n.voice === 'chant' || n.voice === 'drone' ? n.voice : null;
    if (held) this.voices[held]?.stop();
    const v = ctx.game.audio.play(BEAT_VOICE_SOUND[n.voice], { volume: n.volume, rate: pitchRate(n.pitch), always: true });
    if (held) this.voices[held] = v ?? undefined;
  }

  /**
   * Over or torn down (TRY AGAIN, the pause's RESTART, SKIP, QUIT, the step's end after the hold):
   * the music still sounding stops. (During the hold the last note and the drone ring out.)
   */
  override end(): void {
    for (const v of Object.values(this.voices)) v?.stop();
    this.voices = {};
  }

  /** What a step did, heard and read. */
  private sound(e: RhythmEvent, ctx: StoryScene): void {
    const R = STORY.RHYTHM;
    const audio = ctx.game.audio;
    switch (e.kind) {
      case 'click':
        // The metronome, softer once the beats start (the music carries them).
        audio.play('click', { volume: e.beat < 0 ? R.CLICK.COUNT_IN : R.CLICK.BEAT });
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
      noticesBottom: this.noticesBottom,
    });
  }
}

/** 4.1: raise shields and banners as the clergy sing (their Veni Creator is the game's music); a sailor quietly sets him right. */
export const PARADE_RHYTHM: RhythmOptions = {
  beats: STORY.PARADE.BEATS,
  bpm: STORY.PARADE.BPM,
  need: STORY.PARADE.NEED,
  title: 'VENI CREATOR',
  objective: 'RAISE SHIELDS AND BANNERS ON THE BEAT',
  miss: 'RIGHTED BY A SAILOR',
  won: 'THE BANNERS RISE AS ONE',
  lost: 'THE FLEET SAILS ALL THE SAME',
  score: VENI_CREATOR,
  figure: 'march',
};

/** 4.3: rowing the galleys into the harbour of Zara, on the eve of Saint Martin (a horn calls the stroke, a drum keeps it). */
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
  score: ROWING_CALL,
  figure: 'row',
};

export function parade(): RhythmGame {
  return new RhythmGame(PARADE_RHYTHM);
}

export function rowing(): RhythmGame {
  return new RhythmGame(ROWING_RHYTHM);
}
