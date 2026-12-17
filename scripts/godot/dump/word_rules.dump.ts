/**
 * The word games' rules against the TS (godot/src/systems/story/letter.gd, class Letter; rumour.gd, class Rumour;
 * godot/tests/unit/test_word_rules.gd), computed in the harness's Chromium with src/systems/story/{letter,rumour}.ts and
 * the letter's table of src/story/minigames/words.ts (LETTER_SLOTS, its DEBT). Only + - * /, `%`, the comparisons,
 * Math.floor and mulberry32 (Rng) make the numbers: every one is compared exactly. Numbers as `d` writes them (safe
 * integers plain, anything else "d:" bits: -0 and NaN too).
 *
 * The letter:
 * - `letter/table`: [{ name, slots (each { before, options, owns? } as the TS literal has it), debts: [{ slot, word }],
 *   rows: [[picks, letterText, [letterOutcome(picks, debt) for each debt], letterOwned, letterTone]] }]: "letter" is
 *   LETTER_SLOTS with every pick combination (4 x 4 x 4 = 64, the first slot slowest) and odd picks (past the options,
 *   below 0, fractions, -0, NaN, fewer picks than slots, more), its debts the script's DEBT and made-up ones (a slot
 *   past the picks, a fraction, -0); "no owns" the TS test's SLOTS (no `owns`); "one slot"; "all owning" (every word
 *   of every slot owns it); "the test's owns" (tests/wordRules.test.ts's OWNS, every combination); "NaN owns" (owns
 *   holding NaN and -0: `includes` is SameValueZero, a NaN pick owns it, a pick past the picks, undefined, does not);
 *   "empty" (no slot: honest, the TS's order of the tests).
 * - `letter/new`: [[slots, picks, phase, sent, letterButtons, letterDefault]] for newLetter over counts (fractions,
 *   0, below 0, NaN).
 * - `letter/ids`: { slotId: [[k, text]] (whole numbers, a fraction, -0, a big one, 1e21), slotOf: [[id, slot]] (the
 *   buttons' ids and the texts the regex refuses or Number reads oddly: leading zeros, a final line break, blanks,
 *   letters after, a sign, a fraction, an exponent, a digit of another script, a number past 2^53) }.
 * - `letter/steps`: [[pick, count, back, stepWord]] over picks -3..6 and fractions x counts 0..5 and a fraction, both
 *   ways (-0 and NaN come out of `%`).
 * - `letter/picks`: [{ name, slots (newLetter's count), counts, ops: [[id, back]], out: [[event (null: nothing), picks,
 *   phase, sent, letterButtons, letterDefault]] (after each op) }]: the TS test's sequence, LETTER_SLOTS' counts stepped
 *   on and back round every slot, the other phase's buttons, ids out of range or refused, counts shorter than the
 *   slots (NaN picks), a count of one, a count of 0, picks after the answer was heard out, and seeded sequences of ids
 *   drawn by inputs().
 *
 * The rumour:
 * - `rumour/shuffled`: [{ n, seed, draws: [each rnd() in order], order }] for n = 0..8 (and 2.5, -1, NaN) over Rng
 *   streams of several seeds (0 is Rng's 0x9e3779b9).
 * - `rumour/ticks`: [{ n, seed, dt, every, steps, order, arrivals: [[step (from 1), arrived, arriveT]] (the steps whose
 *   tick returned true), marks: [[step, arrived, arriveT]] (every 30th step), end: [arrived, arriveT] }]: rumourTick
 *   run at dt 1/60 (and 0.25, 0, 1, 1/64) with `every` STORY.RUMOUR.ARRIVE_EVERY, 0, 1/60, 0.5, 1, 2.5, -1.
 * - `rumour/places`: [{ name, n, seed, ops: [["tick", dt, every] | ["place", k] | ["arrived", x]], out: [[result (a
 *   tick's or a place's; false for "arrived"), placed, mistakes, tried, waiting, next, done, arrived, arriveT]] (after
 *   each op) }]: in order, out of turn, not arrived, already placed, double taps, -0, a fraction, NaN, a piece that does
 *   not exist, `arrived` set by hand (fractions, below 0, NaN, the infinities, past the pieces: slice's end), and seeded
 *   sequences (ticks and places drawn by inputs()), on the game's 6 pieces (newRumour(6, ...)) and others. A sequence
 *   with `from` starts from a state made by hand instead of newRumour (`from`: { order, placed, arrived, arriveT,
 *   mistakes, tried }; its `n` and `seed` null): pieces that are NaN or -0, and NaN already placed or tried, the states
 *   where `includes` (SameValueZero: NaN finds NaN) differs from a strict search, which the game never makes.
 */
import { STORY } from '../../../src/config';
import { Rng } from '../../../src/core/util/rng';
import { LETTER_SLOTS } from '../../../src/story/minigames/words';
import {
  letterButtons,
  letterDefault,
  letterOutcome,
  letterOwned,
  letterPick,
  letterText,
  letterTone,
  newLetter,
  slotId,
  slotOf,
  stepWord,
  type LetterSlot,
  type LetterState,
} from '../../../src/systems/story/letter';
import { newRumour, rumourDone, rumourNext, rumourPlace, rumourTick, rumourWaiting, shuffled, type RumourState } from '../../../src/systems/story/rumour';
import { d, enc, fixture, inputs, type Fixture } from './_lib';

const AREA = 'word_rules';
const LETTER = 'src/systems/story/letter.ts';
const RUMOUR = 'src/systems/story/rumour.ts';
const DT = 1 / 60;

// ---------------------------------------------------------------------------------------------------------- the letter

/** The script's DEBT (src/story/minigames/words.ts: not exported). */
const DEBT = { slot: 1, word: 1 };

/** Every pick combination of `slots`, the first slot slowest. */
function combinations(slots: readonly LetterSlot[]): number[][] {
  let out: number[][] = [[]];
  for (const s of slots) out = out.flatMap((p) => s.options.map((_, k) => [...p, k]));
  return out;
}

function tableRow(slots: readonly LetterSlot[], picks: number[], debts: ReadonlyArray<{ slot: number; word: number }>): unknown {
  return [
    picks.map(d),
    letterText(slots, picks),
    debts.map((debt) => letterOutcome(picks, debt)),
    d(letterOwned(slots, picks)),
    letterTone(slots, picks),
  ];
}

function table(name: string, slots: readonly LetterSlot[], debts: ReadonlyArray<{ slot: number; word: number }>, odd: number[][] = []): unknown {
  return {
    name,
    slots: enc(slots),
    debts: enc(debts),
    rows: [...combinations(slots), ...odd].map((p) => tableRow(slots, p, debts)),
  };
}

function letterTables(): unknown[] {
  const ABC: LetterSlot[] = [
    { before: 'AT ZARA WE ', options: ['A', 'B', 'C'] },
    { before: ', BY ', options: ['NECESSITY', 'THE DEBT'] },
  ];
  const OWNS: LetterSlot[] = [
    { before: '', options: ['A', 'B', 'C', 'D'], owns: [1] },
    { before: '', options: ['A', 'B', 'C', 'D'], owns: [1] },
    { before: '', options: ['A', 'B', 'C', 'D'], owns: [0, 1] },
  ];
  const ALL: LetterSlot[] = [
    { before: 'WE ', options: ['DID', 'DID IT'], owns: [0, 1] },
    { before: ' AND ', options: ['ARE SORRY', 'REPENT', 'ATONE'], owns: [2, 1, 0] },
  ];
  const ONE: LetterSlot[] = [{ before: 'HOLY FATHER, ', options: ['FORGIVE US', 'IT WAS NOT US', 'WE ARE YOURS'], owns: [0, 2] }];
  // `includes` is SameValueZero: NaN finds NaN (a NaN pick, from a count of 0, owns it), undefined (a pick past the
  // picks) finds nothing, -0 finds 0.
  const NAN_OWNS: LetterSlot[] = [
    { before: 'WE ', options: ['DID', 'DID IT'], owns: [NaN, 1] },
    { before: ' AND ', options: ['ARE SORRY', 'REPENT'], owns: [-0] },
  ];
  const debts = [DEBT, { slot: 0, word: 1 }, { slot: 2, word: 0 }, { slot: 3, word: 0 }, { slot: 0.5, word: 0 }, { slot: -0, word: 1 }, { slot: -1, word: 0 }];
  const odd = [
    [4, 0, 0],
    [0, 4, 1],
    [1, 1, 7],
    [-1, 1, 1],
    [1.5, 1, 0],
    [1, 1.5, 1],
    [-0, 1, -0],
    [NaN, 1, 1],
    [1, NaN, 0],
    [1, 1],
    [1],
    [],
    [1, 1, 0, 2],
    [1, 1, 1, 1, 1],
  ];
  return [
    table('letter', LETTER_SLOTS, debts, odd),
    table('no owns', ABC, [DEBT, { slot: 0, word: 2 }], [[3, 0], [0, 2], [1], [NaN, NaN]]),
    table('one slot', ONE, [DEBT, { slot: 0, word: 2 }], [[3], [-0], []]),
    table('all owning', ALL, [DEBT, { slot: 0, word: 0 }], [[2, 0], [0, 3], [0]]),
    table("the test's owns", OWNS, [DEBT], [[0, 1, 3], [4, 4, 4]]),
    table('NaN owns', NAN_OWNS, [DEBT, { slot: 0, word: NaN }], [[NaN, NaN], [NaN], [], [1], [NaN, -0], [-0, 1]]),
    table('empty', [], [DEBT, { slot: 0, word: 0 }], [[0], [1, 1]]),
  ];
}

function stateRow(e: unknown, s: LetterState): unknown {
  return [e, s.picks.map(d), s.phase, d(s.sent), letterButtons(s), letterDefault(s)];
}

function letterNew(): unknown[] {
  return [0, 1, 2, 3, 5, 2.5, 0.9, -1, -0, NaN].map((n) => {
    const s = newLetter(n);
    return [d(n), s.picks.map(d), s.phase, d(s.sent), letterButtons(s), letterDefault(s)];
  });
}

function letterIds(): unknown {
  const ks = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 99, 1.5, 0.1, -1, -0, 123456789012, 2 ** 53, 1e21];
  const ids = [
    ...Array.from({ length: 13 }, (_, k) => `slot${k}`),
    'slot',
    'slotx',
    'slot007',
    'slot00',
    'slot01',
    'send',
    'again',
    'accept',
    '',
    ' slot1',
    'slot1 ',
    'slot1\n',
    'slot\n1',
    '\nslot1',
    'Slot1',
    'SLOT1',
    'xslot1',
    'slot-1',
    'slot+1',
    'slot1.5',
    'slot1e3',
    'slot1x',
    'slot0x1',
    'slot\u0663',
    'slot\uff11',
    'slot99999999999999999999',
    'slot9007199254740993',
    'slots1',
  ];
  return {
    slotId: ks.map((k) => [d(k), slotId(k)]),
    slotOf: ids.map((id) => [id, d(slotOf(id))]),
  };
}

function letterSteps(): unknown[] {
  const picks = [-3, -2, -1, -0, 0, 1, 2, 3, 4, 5, 6, 0.5, 2.25];
  const counts = [0, 1, 2, 3, 4, 5, 2.5];
  const out: unknown[] = [];
  for (const pick of picks) for (const count of counts) for (const back of [false, true]) out.push([d(pick), d(count), back, d(stepWord(pick, count, back))]);
  return out;
}

type Op = [string, boolean];

function pickSeq(name: string, slots: number, counts: number[], ops: Op[]): unknown {
  const s = newLetter(slots);
  const out = ops.map(([id, back]) => stateRow(letterPick(s, id, counts, back), s));
  return { name, slots: d(slots), counts: counts.map(d), ops, out };
}

function letterPicks(): unknown[] {
  const COUNTS = LETTER_SLOTS.map((s) => s.options.length);
  const on = (id: string, n: number): Op[] => Array.from({ length: n }, () => [id, false]);
  const back = (id: string, n: number): Op[] => Array.from({ length: n }, () => [id, true]);
  const seqs: unknown[] = [
    pickSeq("the TS test's", 2, [3, 2], [
      ['slot1', false],
      ['slot0', true],
      ['accept', false],
      ['send', false],
      ['slot0', false],
      ['again', false],
      ['send', false],
      ['accept', false],
    ]),
    pickSeq('round every slot', LETTER_SLOTS.length, COUNTS, [
      ...on('slot0', 5),
      ...back('slot0', 6),
      ...on('slot1', 4),
      ...back('slot1', 3),
      ...on('slot2', 2),
      ...back('slot2', 5),
      ['send', false],
      ['again', false],
      ...back('slot1', 2),
      ['send', false],
      ['accept', false],
    ]),
    pickSeq("the other phase's buttons", 3, COUNTS, [
      ['accept', false],
      ['again', false],
      ['again', true],
      ['send', true],
      ['slot0', false],
      ['slot1', true],
      ['send', false],
      ['send', false],
      ['slot2', false],
      ['slot2', true],
      ['accept', true],
      ['accept', false],
      ['again', true],
      ['again', false],
    ]),
    pickSeq('ids out of range or refused', 3, COUNTS, [
      ['slot3', false],
      ['slot99', false],
      ['slot007', false],
      ['slot01', false],
      ['slot00', true],
      ['slot02', false],
      [' slot1', false],
      ['slot1\n', false],
      ['slot-1', false],
      ['slot1.5', false],
      ['', false],
      ['slot', false],
      ['Slot1', false],
      ['slot99999999999999999999', false],
    ]),
    pickSeq('counts shorter than the slots', 3, [4], [
      ['slot0', false],
      ['slot1', false],
      ['slot2', true],
      ['slot0', true],
      ['send', false],
    ]),
    pickSeq('a count of one, a count of 0', 2, [1, 0], [
      ['slot0', false],
      ['slot0', true],
      ['slot1', false],
      ['slot1', true],
    ]),
    pickSeq('no slot', 0, [], [
      ['slot0', false],
      ['send', false],
      ['accept', false],
    ]),
    pickSeq('fraction counts', 2, [2.5, 3], [
      ['slot0', false],
      ['slot0', false],
      ['slot0', false],
      ['slot0', true],
      ['slot1', true],
    ]),
  ];
  // Seeded sequences: ids drawn among every button of both phases and a few refused, back drawn too.
  const pool = ['slot0', 'slot1', 'slot2', 'slot3', 'send', 'again', 'accept', 'slotx', 'slot01'];
  for (let seed = 1; seed <= 4; seed++) {
    const r = inputs(seed);
    const ops: Op[] = Array.from({ length: 40 }, () => [pool[Math.floor(r() * pool.length)]!, r() < 0.4]);
    seqs.push(pickSeq(`seeded ${seed}`, LETTER_SLOTS.length, COUNTS, ops));
  }
  return seqs;
}

// ---------------------------------------------------------------------------------------------------------- the rumour

/** A Rng's draws, kept in order. */
function recorded(seed: number): { rnd: () => number; draws: number[] } {
  const rng = new Rng(seed);
  const draws: number[] = [];
  return {
    rnd: () => {
      const x = rng.next();
      draws.push(x);
      return x;
    },
    draws,
  };
}

const SEEDS = [1, 2, 7, 42, 99, 1234567, 0];

function rumourShuffled(): unknown[] {
  const out: unknown[] = [];
  for (const n of [0, 1, 2, 3, 4, 5, 6, 7, 8, 2.5, -1, NaN]) {
    for (const seed of SEEDS) {
      const { rnd, draws } = recorded(seed);
      const order = shuffled(n, rnd);
      out.push({ n: d(n), seed, draws: draws.map(d), order: order.map(d) });
    }
  }
  return out;
}

function rumourTicks(): unknown[] {
  const out: unknown[] = [];
  const runs: Array<[number, number, number, number, number]> = [];
  for (const every of [STORY.RUMOUR.ARRIVE_EVERY, 0, DT, 0.5, 1, 2.5, -1]) runs.push([6, 1, DT, every, 600]);
  runs.push([3, 2, 0.25, 1, 40], [3, 2, 0, 1, 10], [6, 3, 1, STORY.RUMOUR.ARRIVE_EVERY, 12], [4, 4, 1 / 64, 0.25, 120], [0, 5, DT, 1, 30], [1, 6, DT, 1, 90], [8, 7, DT, STORY.RUMOUR.ARRIVE_EVERY, 700]);
  for (const [n, seed, dt, every, steps] of runs) {
    const rng = new Rng(seed);
    const s = newRumour(n, () => rng.next());
    const arrivals: unknown[] = [];
    const marks: unknown[] = [];
    for (let k = 1; k <= steps; k++) {
      if (rumourTick(s, dt, every)) arrivals.push([k, d(s.arrived), d(s.arriveT)]);
      if (k % 30 === 0) marks.push([k, d(s.arrived), d(s.arriveT)]);
    }
    out.push({ n: d(n), seed, dt: d(dt), every: d(every), steps, order: s.order.map(d), arrivals, marks, end: [d(s.arrived), d(s.arriveT)] });
  }
  return out;
}

/** A tick, a place, or `arrived` set by hand (a state the game never makes: rumourWaiting's slice end). */
type ROp = ['tick', number, number] | ['place', number] | ['arrived', number];

function rumourRow(result: boolean, s: RumourState): unknown {
  return [result, s.placed.map(d), d(s.mistakes), s.tried.map(d), rumourWaiting(s).map(d), d(rumourNext(s)), rumourDone(s), d(s.arrived), d(s.arriveT)];
}

/** The ops played on `s`, the state after each. */
function playOps(s: RumourState, ops: ROp[]): unknown[] {
  return ops.map((op) => {
    if (op[0] === 'arrived') {
      s.arrived = op[1];
      return rumourRow(false, s);
    }
    return rumourRow(op[0] === 'tick' ? rumourTick(s, op[1], op[2]) : rumourPlace(s, op[1]), s);
  });
}

function encOps(ops: ROp[]): unknown {
  return ops.map((op) => op.map((x) => (typeof x === 'number' ? d(x) : x)));
}

function placeSeq(name: string, n: number, seed: number, ops: ROp[]): unknown {
  const rng = new Rng(seed);
  const s = newRumour(n, () => rng.next());
  const out = playOps(s, ops);
  return { name, n: d(n), seed, order: s.order.map(d), ops: encOps(ops), out };
}

/** A sequence from a state made by hand (`from`, written before the ops change it). */
function stateSeq(name: string, s: RumourState, ops: ROp[]): unknown {
  const from = {
    order: s.order.map(d),
    placed: s.placed.map(d),
    arrived: d(s.arrived),
    arriveT: d(s.arriveT),
    mistakes: d(s.mistakes),
    tried: s.tried.map(d),
  };
  const out = playOps(s, ops);
  return { name, n: null, seed: null, from, order: s.order.map(d), ops: encOps(ops), out };
}

function rumourPlaces(): unknown[] {
  const E = STORY.RUMOUR.ARRIVE_EVERY;
  const tick = (dt: number, every = E): ROp => ['tick', dt, every];
  const place = (k: number): ROp => ['place', k];
  /** Every piece arrived (n ticks a whole wait apart), then `ks` placed. */
  const all = (n: number, ks: number[]): ROp[] => [...Array.from({ length: n }, () => tick(E)), ...ks.map(place)];
  const seqs: unknown[] = [
    placeSeq('in order', 6, 1, all(6, [0, 1, 2, 3, 4, 5])),
    placeSeq('backwards then in order', 6, 2, all(6, [5, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5])),
    placeSeq('double taps', 6, 3, all(6, [3, 3, 3, 0, 0, 3, 1, 1, 2, 2, 3, 4, 5, 5])),
    placeSeq('not arrived', 6, 4, [tick(DT), place(0), place(1), place(2), place(3), place(4), place(5), tick(E), place(0), place(1), place(2), place(3), place(4), place(5)]),
    placeSeq('as they arrive', 6, 5, [
      tick(0),
      place(0),
      place(1),
      tick(E / 2),
      place(0),
      tick(E / 2),
      place(0),
      place(1),
      place(2),
      tick(E),
      place(0),
      place(1),
      place(2),
      tick(E),
      tick(E),
      tick(E),
      tick(E),
      place(0),
      place(1),
      place(2),
      place(3),
      place(4),
      place(5),
      place(5),
    ]),
    placeSeq('odd pieces', 6, 6, all(6, [-0, 6, 7, -1, 0.5, NaN, 0, -0, 1, 1.5, 2, 3, 4, 5, 6])),
    placeSeq('-0 first', 3, 7, all(3, [-0, -0, 1, 2])),
    placeSeq('none', 0, 8, [tick(DT), place(0), place(-1)]),
    placeSeq('one', 1, 9, [place(0), tick(0), place(1), place(0), place(0)]),
    placeSeq('ticks while placing', 4, 10, [tick(0), tick(1), tick(1), place(0), tick(1), place(1), tick(1), place(2), tick(1), place(3), tick(1)]),
    placeSeq('arrived set by hand', 6, 11, [
      ['arrived', 2.5],
      ['arrived', -1],
      ['arrived', -2.5],
      ['arrived', -6],
      ['arrived', -9],
      ['arrived', NaN],
      ['arrived', Infinity],
      place(0),
      place(1),
      ['arrived', -Infinity],
      ['arrived', -0],
      ['arrived', 9],
      tick(E),
      ['arrived', 4.75],
      place(2),
      place(3),
    ]),
  ];
  // States made by hand: pieces that are NaN or -0 (a NaN piece waits, is never next, and is a slip once while the same
  // piece is next; 0 finds the -0 piece), and NaN already placed (no longer waiting) or tried (no second slip).
  seqs.push(
    stateSeq('NaN and -0 pieces', { order: [NaN, -0, 1, NaN, 2], placed: [], arrived: 0, arriveT: 0, mistakes: 0, tried: [] }, [
      tick(0),
      place(NaN),
      place(NaN),
      tick(E),
      place(0),
      place(-0),
      place(NaN),
      place(1),
      tick(E),
      place(1),
      tick(E),
      tick(E),
      place(NaN),
      place(NaN),
      place(2),
      place(NaN),
      place(3),
    ]),
    stateSeq('NaN placed and tried', { order: [NaN, 0, 1, 2], placed: [NaN], arrived: 3, arriveT: 1, mistakes: 0, tried: [NaN] }, [
      place(NaN),
      place(0),
      place(0),
      place(1),
      place(NaN),
      place(0),
      tick(1),
      place(2),
      place(0),
    ]),
  );
  // Seeded sequences: a tick of DT to a whole wait, or a piece among -1..n (some not arrived), drawn by inputs().
  for (let seed = 1; seed <= 6; seed++) {
    const r = inputs(100 + seed);
    const n = seed <= 4 ? 6 : 3 + seed;
    const ops: ROp[] = [];
    for (let k = 0; k < 80; k++) {
      if (r() < 0.3) ops.push(tick(r() < 0.5 ? DT : E));
      else ops.push(place(Math.floor(r() * (n + 2)) - 1));
    }
    seqs.push(placeSeq(`seeded ${seed}`, n, 200 + seed, ops));
  }
  return seqs;
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'letter/table', LETTER, letterTables()),
    fixture(AREA, 'letter/new', LETTER, letterNew()),
    fixture(AREA, 'letter/ids', LETTER, letterIds()),
    fixture(AREA, 'letter/steps', LETTER, letterSteps()),
    fixture(AREA, 'letter/picks', LETTER, letterPicks()),
    fixture(AREA, 'rumour/shuffled', RUMOUR, rumourShuffled()),
    fixture(AREA, 'rumour/ticks', RUMOUR, rumourTicks()),
    fixture(AREA, 'rumour/places', RUMOUR, rumourPlaces()),
  ];
}
