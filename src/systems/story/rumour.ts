/**
 * 6.2, the rumour of young Alexios's offer, pure (the game: story/minigames/words.ts RumourGame;
 * tested in tests/wordRules.test.ts). The offer reaches Zampano from the council tent in pieces,
 * garbled, in a shuffled order: the first at once, then one every `every` seconds. He places them
 * in the order they happened (piece k is the k-th of the offer); a piece picked out of turn came
 * later and is refused, and counted as a slip (`mistakes`), once for as long as the same piece is
 * the next to place: a double tap, or a second tap on the blinking piece, costs nothing more. A
 * piece that has not arrived, or is placed already, is no slip. The offer is whole once every
 * piece is placed. It cannot be lost; its slips say how cleanly it was won (the game's tally).
 */

export interface RumourState {
  /** The pieces in the order they arrive: 0..n-1 shuffled. */
  readonly order: readonly number[];
  /** The pieces placed, in the offer's order (0, 1, 2...). */
  readonly placed: number[];
  /** How many pieces have arrived (the first `arrived` of `order`). */
  arrived: number;
  /** Seconds to the next piece. */
  arriveT: number;
  /** Pieces picked out of turn (slips): each counted once while the same piece is the next to place. */
  mistakes: number;
  /** The pieces already counted as slips while the same piece is the next to place. */
  readonly tried: number[];
}

/** 0..n-1 shuffled by `rnd` (Fisher-Yates from the last index: one draw a swap, n - 1 in all). */
export function shuffled(n: number, rnd: () => number): number[] {
  const idx = Array.from({ length: n }, (_, k) => k);
  for (let k = idx.length - 1; k > 0; k--) {
    const j = Math.floor(rnd() * (k + 1));
    [idx[k], idx[j]] = [idx[j]!, idx[k]!];
  }
  return idx;
}

/** An offer of `n` pieces, none arrived yet; the first comes at the first step. */
export function newRumour(n: number, rnd: () => number): RumourState {
  return { order: shuffled(n, rnd), placed: [], arrived: 0, arriveT: 0, mistakes: 0, tried: [] };
}

/** `dt` seconds pass: true if a piece arrives in this step (the first at once, then one every `every` s). */
export function rumourTick(s: RumourState, dt: number, every: number): boolean {
  s.arriveT -= dt;
  if (s.arrived >= s.order.length || s.arriveT > 0) return false;
  s.arriveT = every;
  s.arrived++;
  return true;
}

/** The pieces that have arrived and wait to be placed, in the order they arrived. */
export function rumourWaiting(s: RumourState): number[] {
  return s.order.slice(0, s.arrived).filter((k) => !s.placed.includes(k));
}

/** The piece that comes next in the offer. */
export function rumourNext(s: RumourState): number {
  return s.placed.length;
}

/**
 * Piece `k` picked: placed if it is the next one (true); refused if it came later, or has not
 * arrived (false). A waiting piece refused is a slip, counted once while the same piece is next.
 */
export function rumourPlace(s: RumourState, k: number): boolean {
  const waiting = rumourWaiting(s).includes(k);
  if (k !== rumourNext(s) || !waiting) {
    if (waiting && !s.tried.includes(k)) {
      s.tried.push(k);
      s.mistakes++;
    }
    return false;
  }
  s.placed.push(k);
  s.tried.length = 0;
  return true;
}

/** Every piece placed: the whole offer, in order. */
export function rumourDone(s: RumourState): boolean {
  return s.order.length > 0 && s.placed.length === s.order.length;
}
