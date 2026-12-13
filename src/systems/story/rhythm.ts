/**
 * The beat games (4.1 Veni Creator, 4.3 into the harbour of Zara), pure. A count-in of clicks,
 * then a beat every 60 / BPM s: a press within the window of a beat strikes it, a beat that goes
 * by unpressed is missed. One press a beat: a press belongs to the beat it is nearest, and that
 * beat's first press decides it, struck in its window or lost before it (TOO EARLY). A press
 * after a beat gone by unpressed is TOO LATE and costs nothing more, so a late player pays once.
 * Any other press for a beat already pressed is one too many and loses the next beat (ONE PRESS
 * A BEAT), save a bounce (within BOUNCE s of the beat's first press) and a correction (in the
 * window of a beat lost to an early press), so tapping faster than the beat loses beats instead
 * of striking them. Won with NEED beats struck, judged END_HOLD s after the last beat.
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
  /** A second press this soon after a beat's first press is the same press (a bounce, s). */
  readonly bounce: number;
}

/** The tuned numbers STORY.RHYTHM holds. */
export interface RhythmTuning {
  readonly WINDOW: number;
  readonly START_DELAY: number;
  readonly COUNT_IN: number;
  readonly END_HOLD: number;
  readonly BOUNCE: number;
}

/**
 * A level played with the tuned numbers: its window times a difficulty's RHYTHM_WINDOW, its tempo
 * times RHYTHM_TEMPO (1 when unset: the level's own BPM).
 */
export function rhythmConfig(level: RhythmLevel, tuning: RhythmTuning, windowFactor: number, tempoFactor = 1): RhythmConfig {
  return {
    beats: level.beats,
    bpm: level.bpm * tempoFactor,
    need: level.need,
    window: tuning.WINDOW * windowFactor,
    startDelay: tuning.START_DELAY,
    countIn: tuning.COUNT_IN,
    endHold: tuning.END_HOLD,
    bounce: tuning.BOUNCE,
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

/**
 * Ties broken alike however the time was summed (s, or beats for the midpoint): the parade's
 * half beat is 25 frames and BOUNCE 6, so a press can land exactly on either, where the sum of
 * the steps' float errors would otherwise decide. A press exactly half way belongs to the earlier
 * beat; one exactly BOUNCE s after a beat's first press is a bounce.
 */
const TIE = 1e-6;

export interface RhythmState {
  /** Seconds from beat 0: negative before it (the first cue coming, the count-in). */
  time: number;
  hits: number;
  /** Each beat's mark once judged, null while it is still to come. */
  readonly marks: Array<BeatMark | null>;
  /** When each beat struck was struck (s), in order (the view raises a banner for each). */
  readonly hitAt: number[];
  /** When each beat's first press came (s), null while it has had none. */
  readonly firstAt: Array<number | null>;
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
    firstAt: Array.from({ length: cfg.beats }, () => null),
    clicked: -cfg.countIn - 1,
    ended: false,
  };
}

/**
 * What a step did: `click` a beat (or a count-in beat) sounds; `hit` a beat struck; `miss` a beat
 * gone by unpressed; `early` a beat's first press, before its window, which loses it; `late` a
 * press after the window of a beat already judged that costs nothing (the first after a beat gone
 * by unpressed, or past the last beat struck); `extra` a press one too many for its beat, which
 * loses the next (`beat` is the beat lost).
 */
export type RhythmEvent = { kind: 'click' | 'hit' | 'miss' | 'early' | 'late' | 'extra'; beat: number };

function mark(s: RhythmState, k: number, m: BeatMark): void {
  s.marks[k] = m;
  if (m === 'hit') {
    s.hits++;
    s.hitAt.push(s.time);
  }
}

/**
 * One step of `dt` s, with a press in it or not. The beats gone by are judged before the press,
 * so the press meets its beat (the nearest) as it now stands. Its first press: struck within the
 * window, lost before it (TOO EARLY), TOO LATE and free after a beat gone by unpressed. A further
 * press: free as a bounce or a correction, otherwise one too many, losing the next beat if that is
 * still to come (TOO LATE and free past the last beat).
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
    const near = Math.round(s.time / interval - TIE) || 0; // (not -0, a press just before beat 0)
    if (near >= 0 && near < cfg.beats) pressBeat(s, cfg, near, out);
  }
  if (s.time > beatAt(cfg, cfg.beats - 1) + cfg.endHold) s.ended = true;
  return out;
}

/** A press for beat `near` (stepRhythm). */
function pressBeat(s: RhythmState, cfg: RhythmConfig, near: number, out: RhythmEvent[]): void {
  const off = s.time - beatAt(cfg, near);
  const first = s.firstAt[near];
  if (first === null) {
    s.firstAt[near] = s.time;
    if (s.marks[near] === null) {
      const struck = Math.abs(off) <= cfg.window;
      mark(s, near, struck ? 'hit' : 'miss');
      out.push({ kind: struck ? 'hit' : 'early', beat: near });
    } else if (off > cfg.window) out.push({ kind: 'late', beat: near });
    // (In the window of a beat already lost to one press too many: nothing more.)
    return;
  }
  // A bounce of the first press, or a correction (a press in the window of a beat its first press
  // lost by coming too early): the same press, free and silent.
  if (s.time - first <= cfg.bounce + TIE) return;
  const lostEarly = s.marks[near] === 'miss' && first - beatAt(cfg, near) < -cfg.window;
  if (lostEarly && Math.abs(off) <= cfg.window) return;
  // One too many for its beat: it loses the next, if that is still to come.
  const next = near + 1;
  if (next < cfg.beats && s.marks[next] === null) {
    mark(s, next, 'miss');
    out.push({ kind: 'extra', beat: next });
  } else if (off > cfg.window) out.push({ kind: 'late', beat: near });
}

/** Enough beats struck. */
export function rhythmWon(s: RhythmState, cfg: RhythmLevel): boolean {
  return s.hits >= cfg.need;
}
