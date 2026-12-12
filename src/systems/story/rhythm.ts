/**
 * The beat games (4.1 Veni Creator, 4.3 into the harbour of Zara), pure. A count-in of clicks,
 * then a beat every 60 / BPM s: a press within the window of a beat strikes it, a beat that goes
 * by unpressed is missed. A press out of every window loses the beat it is nearest (TOO EARLY)
 * unless that beat is already struck or lost: then it costs nothing (TOO LATE once that beat's
 * window is past), so pressing all the time loses beats instead of striking them all, and a late
 * player is not charged twice. Won with NEED beats struck, judged END_HOLD s after the last beat.
 * The game glue and the view: story/minigames/rhythm.ts, ui/minigames/rhythmView.ts.
 */

/** A game's own numbers (level data: STORY.PARADE, STORY.ROWING). */
export interface RhythmLevel {
  readonly beats: number;
  readonly bpm: number;
  readonly need: number;
}

/** The numbers a game is played with (rhythmConfig: the level, STORY.RHYTHM and OPTIONS > DIFFICULTY). */
export interface RhythmConfig extends RhythmLevel {
  /** Either side of a beat (s). */
  readonly window: number;
  /** From the start to beat 0 (s). */
  readonly startDelay: number;
  /** Clicks on the beats before beat 0. */
  readonly countIn: number;
  /** The game ends this long after the last beat (s). */
  readonly endHold: number;
}

/** The tuned numbers STORY.RHYTHM holds. */
export interface RhythmTuning {
  readonly WINDOW: number;
  readonly START_DELAY: number;
  readonly COUNT_IN: number;
  readonly END_HOLD: number;
}

/** A level played with the tuned numbers, its window times a difficulty's RHYTHM_WINDOW. */
export function rhythmConfig(level: RhythmLevel, tuning: RhythmTuning, windowFactor: number): RhythmConfig {
  return {
    beats: level.beats,
    bpm: level.bpm,
    need: level.need,
    window: tuning.WINDOW * windowFactor,
    startDelay: tuning.START_DELAY,
    countIn: tuning.COUNT_IN,
    endHold: tuning.END_HOLD,
  };
}

/** Seconds from one beat to the next. */
export function beatInterval(cfg: RhythmLevel): number {
  return 60 / cfg.bpm;
}

/** When beat `k` falls (s from beat 0; the count-in's beats are negative). */
export function beatAt(cfg: RhythmLevel, k: number): number {
  return k * beatInterval(cfg);
}

export type BeatMark = 'hit' | 'miss';

export interface RhythmState {
  /** Seconds from beat 0: negative before it (the first cue coming, the count-in). */
  time: number;
  hits: number;
  /** Each beat's mark once judged, null while it is still to come. */
  readonly marks: Array<BeatMark | null>;
  /** When each beat struck was struck (s), in order (the view raises a banner for each). */
  readonly hitAt: number[];
  /** The last beat clicked (the count-in's are negative). */
  clicked: number;
  ended: boolean;
}

export function newRhythm(cfg: RhythmConfig): RhythmState {
  return {
    time: -cfg.startDelay,
    hits: 0,
    marks: Array.from({ length: cfg.beats }, () => null),
    hitAt: [],
    clicked: -cfg.countIn - 1,
    ended: false,
  };
}

/**
 * What a step did: `click` a beat (or a count-in beat) sounds; `hit` a beat struck; `miss` a beat
 * gone by unpressed; `early` a press before a beat's window, which loses it; `late` a press after
 * the window of a beat already judged (it costs nothing).
 */
export type RhythmEvent = { kind: 'click' | 'hit' | 'miss' | 'early' | 'late'; beat: number };

function mark(s: RhythmState, k: number, m: BeatMark): void {
  s.marks[k] = m;
  if (m === 'hit') {
    s.hits++;
    s.hitAt.push(s.time);
  }
}

/**
 * One step of `dt` s, with a press in it or not. The beats gone by are judged before the press,
 * so the press meets each beat as it now stands: a beat still to come is either within its window
 * (struck) or ahead of it (lost: TOO EARLY); a press past the window of a beat already struck is
 * early for the next beat and loses it; one past a beat already lost is TOO LATE and free.
 */
export function stepRhythm(s: RhythmState, cfg: RhythmConfig, pressed: boolean, dt: number): RhythmEvent[] {
  const out: RhythmEvent[] = [];
  if (s.ended) return out;
  s.time += dt;
  const interval = beatInterval(cfg);
  // The metronome: the count-in, then every beat.
  const now = Math.floor(s.time / interval);
  if (now > s.clicked && now >= -cfg.countIn && now < cfg.beats) {
    s.clicked = now;
    out.push({ kind: 'click', beat: now });
  }
  // The beats gone by unpressed.
  for (let k = 0; k < cfg.beats; k++) {
    if (s.marks[k] === null && s.time - beatAt(cfg, k) > cfg.window) {
      mark(s, k, 'miss');
      out.push({ kind: 'miss', beat: k });
    }
  }
  if (pressed) {
    // The press belongs to the beat it is nearest; before beat 0 (the count-in) or after the last
    // beat's half, to none.
    const near = Math.round(s.time / interval) || 0; // (not -0, a press just before beat 0)
    const off = s.time - beatAt(cfg, near);
    if (near >= 0 && near < cfg.beats) {
      if (s.marks[near] === null) {
        const struck = Math.abs(off) <= cfg.window;
        mark(s, near, struck ? 'hit' : 'miss');
        out.push({ kind: struck ? 'hit' : 'early', beat: near });
      } else if (off > cfg.window) {
        // Past the window of a beat already judged. After a beat struck it is a second press for
        // it, early for the next one: it loses that beat, if it is still to come, so a mash keeps
        // losing beats at any rate. After a beat lost it is only late (a late player pays once).
        const next = near + 1;
        if (s.marks[near] === 'hit' && next < cfg.beats && s.marks[next] === null) {
          mark(s, next, 'miss');
          out.push({ kind: 'early', beat: next });
        } else out.push({ kind: 'late', beat: near });
      }
    }
  }
  if (s.time > beatAt(cfg, cfg.beats - 1) + cfg.endHold) s.ended = true;
  return out;
}

/** Enough beats struck. */
export function rhythmWon(s: RhythmState, cfg: RhythmLevel): boolean {
  return s.hits >= cfg.need;
}
