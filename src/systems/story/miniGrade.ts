/**
 * How a mini-game's result pays (pure: tests/minigameFrame.test.ts). The games history decides
 * cannot be lost (the boat, the ladders, the rumour, the flying bridge): played roughly, they still
 * end won, for a smaller reward. A game that can be lost and offers a retry (the beat games) asks
 * TRY AGAIN or GO ON; the autopilot's answer is here too. The frame that reads these is
 * story/minigames/miniGame.ts (MiniGameStep); DECISIONS.md, "Losing, retrying, rewards".
 */

/** A won game played cleanly (today's reward) or roughly (the smaller one). */
export type MiniGrade = 'clean' | 'rough';
/** TRY AGAIN (a fresh game) or GO ON (the lost result stands). */
export type RetryPick = 'retry' | 'on';

/** How a won game went: its own count of mistakes against the most a clean game has. */
export interface MiniTally {
  /** The boat's swamps, the ladders' stones taken, the rumour's pieces out of turn, the bridge's misses. */
  readonly mistakes: number;
  /** The most mistakes a clean game has (STORY.<GAME>.CLEAN): more is rough. */
  readonly clean: number;
  /** What made it rough, uppercase, at most 18 letters (one line of the end's banner at 180 px: bannerTextWidth(180) / 8). */
  readonly line: string;
}

/** Clean unless the tally has more mistakes than its clean count (no tally: every win is clean). */
export function miniGrade(t: MiniTally | null): MiniGrade {
  return t !== null && t.mistakes > t.clean ? 'rough' : 'clean';
}

/** The effects a result earns: `lost` when lost; `rough` for a rough win (`won` when it has none); else `won`. */
export function miniReward<E>(o: { readonly won?: E; readonly rough?: E; readonly lost?: E }, result: 'won' | 'lost', grade: MiniGrade): E | undefined {
  if (result === 'lost') return o.lost;
  return grade === 'rough' ? (o.rough ?? o.won) : o.won;
}

/** The autopilot's answer to TRY AGAIN / GO ON: retry while `tries` (attempts started) is at most `retries`, then go on. */
export function retryPick(tries: number, retries: number): RetryPick {
  return tries <= retries ? 'retry' : 'on';
}
