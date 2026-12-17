/**
 * The flying bridge's rules against the TS (godot/src/systems/story/flying_bridge.gd; godot/tests/unit/
 * test_flying_bridge.gd), computed in the harness's Chromium with src/systems/story/flyingBridge.ts. tipAt goes through
 * Math.sin (check_near); everything else is + - * /, the comparisons, Math.floor/abs/min/max and mulberry32 (Rng): exact,
 * where no decision taken on a sine sits on its bound. Numbers as `d` writes them (safe integers plain, anything else
 * "d:" bits). DT is 1 / 60; the made-up configs are stepped by 1/64 s with dyadic numbers and a flat sea (SWING_RATE and
 * SWELL_RATE 0: the end at x 0, lift 0, exactly), so the rules' bounds are met exactly. A config is written as its
 * entries, [[key, value], ...] in its key order (OPENINGS an array).
 *
 * - `config`: { tuned: STORY.BRIDGE's entries, configs: { [difficulty]: [BRIDGE_WINDOW, entries of bridgeConfig] },
 *   odd: [[window, entries]] (made-up windows) }.
 * - `tip`: [{ name, cfg: entries, rows: [[t, x, lift, atTower, nearestOpening(x)]] }]: the tuned sea over a grid of t
 *   (every 0.05 s from -1 to 30 s), the crests and troughs, odd times (huge, NaN, infinite, -0); a made-up sea; the flat
 *   sea (lift exactly CREST).
 * - `nearest`: [[openings, x, nearestOpening]] (ties keep the first; an empty list gives 0).
 * - `drop`: { grid: { [difficulty]: text, one letter a row of `tip`'s tuned grid and an axe-man 0, 1, 2 in turn (b bite,
 *   a air, s stone, x axe) }, states: [[cfg entries, t, axe, dropAt]] (made-up flat seas: the end exactly BITE_X from an
 *   opening, a tie between two, lift exactly CREST; an empty OPENINGS, on a flat sea and on the tuned sea's crest) }.
 * - `recoil`: [[cause, streak, cfg name, missRecoil]] ("tuned", "no mash" MASH_STEP 0, "no cap" MASH_MAX 0, "made-up").
 * - `tallies`: [[misses, tears, crossed, CROSSERS, bridgeMistakes, bridgeWon]].
 * - `runs`: [{ name, difficulty, seed, inputs, draws, rows, end }]: stepBridge at DT from newBridge(bridgeConfig(STORY.BRIDGE,
 *   BRIDGE_WINDOW)), `rnd` a Rng(seed)'s next (`draws`: every number it gave, in order); `inputs` a letter a step (the
 *   step's input: code = (haul + 3) * 2 + drop, 'a' + code); `rows` [[step (from 1), events (joined by ","), ...state]]
 *   at every step that has events, every 60th step and the last; `end` the state after the last. A state: [phase, t,
 *   lock, axe, axeT, bit, needle, tearT, crossT, crossed, gust, gustLeft, gustT, misses, tears, streak, freeAt, cause,
 *   bridgeWon, bridgeMistakes]. The inputs come from schedules played here on the state (an honest hand dropping on the
 *   crest against a free opening and hauling against the needle, in the trough, mashed, hauls both ways, nothing,
 *   random), at the three difficulties, to the win where they win.
 * - `made`: [{ name, cfg: entries, dt, setup, draws (the numbers `rnd` gives, in order), inputs, rows: every step }]:
 *   made-up dyadic configs from a state set up by hand (`setup`: newBridge's fields set, camelCase), where the bounds
 *   are met exactly (the axe-man's clock, a drop in the step he moves, the lock, MASH_GAP, MASH_MAX, a drop exactly
 *   BITE_X off, a tie, the stone, the gusts' clock and length, the band, the tear marks, NEEDLE_MAX, CROSS_EACH, CROSSERS
 *   with a tear clock running, TEAR_TIME, the first miss after a tear).
 */
import { DIFFICULTIES, DIFFICULTY, STORY, type Difficulty } from '../../../src/config';
import { Rng } from '../../../src/core/util/rng';
import {
  bridgeConfig,
  bridgeMistakes,
  bridgeWon,
  dropAt,
  missRecoil,
  nearestOpening,
  newBridge,
  stepBridge,
  tipAt,
  type BridgeConfig,
  type BridgeInput,
  type BridgeState,
} from '../../../src/systems/story/flyingBridge';
import { d, enc, fixture, inputs, type Fixture } from './_lib';

const AREA = 'bridge_rules';
const SRC = 'src/systems/story/flyingBridge.ts';
const DT = 1 / 60;
/** The made-up runs' step: dyadic, so the rules' sums are exact and their bounds are met. */
const DT64 = 1 / 64;
/** A state row every this many steps (plus every step with events, and the last). */
const EVERY = 60;

const entries = (o: object) => Object.entries(o).map(([k, v]) => [k, enc(v)]);
const cfgFor = (dif: Difficulty): BridgeConfig => bridgeConfig(STORY.BRIDGE, DIFFICULTY.LEVELS[dif].BRIDGE_WINDOW);

// ---------------------------------------------------------------------------------------------------- the numbers

function configs(): unknown {
  const out: Record<string, unknown> = {};
  for (const dif of DIFFICULTIES) {
    const w = DIFFICULTY.LEVELS[dif].BRIDGE_WINDOW;
    out[dif] = [d(w), entries(bridgeConfig(STORY.BRIDGE, w))];
  }
  const odd = [0, 2.5, 0.5, -1, 1 / 3].map((w) => [d(w), entries(bridgeConfig(STORY.BRIDGE, w))]);
  return { tuned: entries(STORY.BRIDGE), configs: out, odd };
}

// ---------------------------------------------------------------------------------------------------- the sea

const MADE_SEA: BridgeConfig = { ...STORY.BRIDGE, SWING_RATE: 2.3, SWING: 0.5, SWELL_RATE: 0.7, CREST: 0.25, OPENINGS: [-0.4, 0.1, 0.35, 0.9] };
/** A flat sea: the end at x 0 and lift 0 exactly (sin 0, sin(-PI/2) = -1), CREST exactly there. */
const FLAT: BridgeConfig = { ...STORY.BRIDGE, SWING_RATE: 0, SWELL_RATE: 0, CREST: 0 };

/** The tuned sea's grid of times: every 0.05 s from -1 to 30 s. */
const GRID: number[] = Array.from({ length: 621 }, (_, k) => (k - 20) * 0.05);

function tipRows(cfg: BridgeConfig, ts: readonly number[]): unknown[] {
  return ts.map((t) => {
    const tip = tipAt(t, cfg);
    return [d(t), d(tip.x), d(tip.lift), tip.atTower, nearestOpening(tip.x, cfg.OPENINGS)];
  });
}

function tips(): unknown {
  const C = STORY.BRIDGE;
  const odd = [
    Math.PI / C.SWELL_RATE,
    (2 * Math.PI) / C.SWELL_RATE,
    (3 * Math.PI) / C.SWELL_RATE,
    Math.PI / (2 * C.SWING_RATE),
    (3 * Math.PI) / (2 * C.SWING_RATE),
    1 / 60,
    -0,
    1e6,
    123.456,
    NaN,
    Infinity,
    -Infinity,
  ];
  return [
    { name: 'tuned', cfg: entries(C), rows: tipRows(C, [...GRID, ...odd]) },
    { name: 'made-up sea', cfg: entries(MADE_SEA), rows: tipRows(MADE_SEA, GRID.filter((_, k) => k % 3 === 0)) },
    { name: 'flat sea', cfg: entries(FLAT), rows: tipRows(FLAT, [0, 1, 1 / 3, 100]) },
  ];
}

function nearest(): unknown {
  const lists: number[][] = [[...STORY.BRIDGE.OPENINGS], [], [0], [0.5, -0.5], [1, 1], [-0.6, 0, 0.6, 0.61], [0.25, -0.25]];
  const xs = [-2, -0.9, -0.6, -0.3, -0.29999, 0, -0, 0.1, 0.25, 0.3, 0.30001, 0.5, 0.6, 0.605, 0.9, 2, NaN, Infinity, -Infinity];
  const out: unknown[] = [];
  for (const o of lists) for (const x of xs) out.push([o.map(d), d(x), nearestOpening(x, o)]);
  return out;
}

const LETTER: Record<string, string> = { bite: 'b', air: 'a', stone: 's', axe: 'x' };

function drops(): unknown {
  const grid: Record<string, string> = {};
  for (const dif of DIFFICULTIES) {
    const cfg = cfgFor(dif);
    let text = '';
    for (const t of GRID) {
      for (const axe of [0, 1, 2]) {
        const s = newBridge(cfg);
        s.t = t;
        s.axe = axe;
        text += LETTER[dropAt(s, cfg)];
      }
    }
    grid[dif] = text;
  }
  const states: unknown[] = [];
  const flat = (o: Partial<BridgeConfig>): BridgeConfig => ({ ...FLAT, ...o });
  const cases: Array<[BridgeConfig, number, number]> = [
    // The end exactly BITE_X from the opening: a bite (or the axe-man), not the stone.
    [flat({ OPENINGS: [0.25, 1], BITE_X: 0.25 }), 0, 1],
    [flat({ OPENINGS: [0.25, 1], BITE_X: 0.25 }), 0, 0],
    [flat({ OPENINGS: [0.25, 1], BITE_X: 0.125 }), 3, 1],
    // A tie between two openings: the first.
    [flat({ OPENINGS: [-0.25, 0.25], BITE_X: 0.25 }), 0, 1],
    [flat({ OPENINGS: [-0.25, 0.25], BITE_X: 0.25 }), 0, 0],
    // Lift exactly CREST: at the tower; a hair under: short.
    [flat({ OPENINGS: [0], BITE_X: 0.5 }), 7, 1],
    [flat({ OPENINGS: [0], BITE_X: 0.5, CREST: 1e-300 }), 7, 1],
    [flat({ OPENINGS: [0], BITE_X: 0 }), 0, 0],
    // No opening at all: the TS reads undefined (NaN), never the stone.
    [flat({ OPENINGS: [], BITE_X: 0.5 }), 0, 0],
    [flat({ OPENINGS: [], BITE_X: 0.5 }), 0, 1],
    // The same on the tuned sea's crest, the end far off the middle: still never the stone.
    [{ ...STORY.BRIDGE, OPENINGS: [] }, Math.PI / STORY.BRIDGE.SWELL_RATE, 0],
    [{ ...STORY.BRIDGE, OPENINGS: [] }, Math.PI / STORY.BRIDGE.SWELL_RATE, 1],
  ];
  for (const [cfg, t, axe] of cases) {
    const s = newBridge(cfg);
    s.t = t;
    s.axe = axe;
    states.push([entries(cfg), d(t), d(axe), dropAt(s, cfg)]);
  }
  return { grid, states };
}

function recoils(): unknown {
  const named: Array<[string, BridgeConfig]> = [
    ['tuned', STORY.BRIDGE],
    ['no mash', { ...STORY.BRIDGE, MASH_STEP: 0 }],
    ['no cap', { ...STORY.BRIDGE, MASH_MAX: 0 }],
    ['made-up', { ...STORY.BRIDGE, RECOIL: 0.5, AXE_RECOIL: 0.75, MASH_STEP: 0.25, MASH_MAX: 0.5 }],
  ];
  const out: unknown[] = [];
  for (const [name, cfg] of named) {
    for (const r of ['air', 'stone', 'axe'] as const) {
      for (const streak of [-1, 0, 0.5, 1, 1.5, 2, 3, 4, 5, 6, 7, 99, NaN, Infinity, -Infinity]) {
        out.push([r, d(streak), name, d(missRecoil(r, streak, cfg))]);
      }
    }
  }
  return { configs: Object.fromEntries(named.map(([n, c]) => [n, entries(c)])), rows: out };
}

function tallies(): unknown {
  const out: unknown[] = [];
  for (const [misses, tears] of [
    [0, 0],
    [1, 0],
    [0, 1],
    [3, 2],
    [0.5, 0.25],
  ]) {
    for (const [crossed, crossers] of [
      [0, 6],
      [5, 6],
      [6, 6],
      [7, 6],
      [5.999, 6],
      [0, 0],
      [NaN, 6],
    ]) {
      const s = { ...newBridge(STORY.BRIDGE), misses: misses!, tears: tears!, crossed: crossed! };
      const cfg = { ...STORY.BRIDGE, CROSSERS: crossers! };
      out.push([d(misses!), d(tears!), d(crossed!), d(crossers!), d(bridgeMistakes(s)), bridgeWon(s, cfg)]);
    }
  }
  return out;
}

// ---------------------------------------------------------------------------------------------------- the runs

function stateRow(s: BridgeState, cfg: BridgeConfig): unknown[] {
  return [
    s.phase,
    d(s.t),
    d(s.lock),
    d(s.axe),
    d(s.axeT),
    d(s.bit),
    d(s.needle),
    d(s.tearT),
    d(s.crossT),
    d(s.crossed),
    d(s.gust),
    d(s.gustLeft),
    d(s.gustT),
    d(s.misses),
    d(s.tears),
    d(s.streak),
    d(s.freeAt),
    s.cause,
    bridgeWon(s, cfg),
    d(bridgeMistakes(s)),
  ];
}

/** A step's input as one letter: code = (haul + 3) * 2 + drop (haul -3..3). */
function letter(i: BridgeInput): string {
  return String.fromCharCode(97 + (i.haul + 3) * 2 + (i.drop ? 1 : 0));
}

type Schedule = (s: BridgeState, cfg: BridgeConfig, k: number, r: () => number) => BridgeInput;

/** An honest hand's drop: the end due high against a free opening a step on (within 0.8 of BITE_X), the wait over. */
function honestDrop(s: BridgeState, cfg: BridgeConfig): boolean {
  if (s.lock > DT) return false;
  const tip = tipAt(s.t + DT, cfg);
  const o = nearestOpening(tip.x, cfg.OPENINGS);
  return tip.atTower && o !== s.axe && Math.abs(tip.x - cfg.OPENINGS[o]!) < 0.8 * cfg.BITE_X;
}

/** Hauls against the needle every `every` steps when it leans past `frac` of the band. */
function againstNeedle(s: BridgeState, cfg: BridgeConfig, k: number, every: number, frac: number): number {
  if (k % every !== 0 || Math.abs(s.needle) <= cfg.BAND * frac) return 0;
  return s.needle > 0 ? -1 : 1;
}

const SCHEDULES: Array<[string, number, Schedule]> = [
  // Drops on the crest against a free opening, then a hand on the ropes every 0.2 s: to the win.
  ['honest', 3600, (s, cfg, k) => (s.phase === 'drop' ? { drop: honestDrop(s, cfg), haul: 0 } : { drop: false, haul: againstNeedle(s, cfg, k, 12, 0.4) })],
  // The same with a slack hand (every 0.6 s, past 0.9 of the band): tears.
  ['slack', 3600, (s, cfg, k) => (s.phase === 'drop' ? { drop: honestDrop(s, cfg), haul: 0 } : { drop: false, haul: againstNeedle(s, cfg, k, 36, 0.9) })],
  // Drops in the trough (every 10th step the end is low) for 12 s, then the honest hand.
  [
    'trough',
    3000,
    (s, cfg, k) =>
      k < 720
        ? { drop: k % 10 === 0 && !tipAt(s.t + DT, cfg).atTower, haul: 0 }
        : s.phase === 'drop'
          ? { drop: honestDrop(s, cfg), haul: 0 }
          : { drop: false, haul: againstNeedle(s, cfg, k, 12, 0.4) },
  ],
  // A drop on every step (held: hauls drawn -2..2 every 3rd step, the drop still pressed) for 40 s.
  ['mashed', 2400, (s, _cfg, k, r) => ({ drop: true, haul: s.phase === 'hold' && k % 3 === 0 ? Math.floor(r() * 5) - 2 : 0 })],
  // Hauls both ways, held: 2 s left every 3rd step, then 2 s right, then the honest hand.
  [
    'hauls',
    2400,
    (s, cfg, k) => {
      if (s.phase === 'drop') return { drop: honestDrop(s, cfg), haul: (k % 7) - 3 };
      const m = k % 360;
      return { drop: k % 5 === 0, haul: m < 120 ? (k % 3 === 0 ? -1 : 0) : m < 240 ? (k % 3 === 0 ? 3 : 0) : againstNeedle(s, cfg, k, 12, 0.4) };
    },
  ],
  // Nothing at all for 20 s: the axe-man goes where the end is.
  ['nothing', 1200, () => ({ drop: false, haul: 0 })],
  // Inputs drawn: a drop now and then, hauls -2..2.
  [
    'random',
    2400,
    (_s, _cfg, _k, r) => {
      const x = r();
      return { drop: x < 0.06, haul: x > 0.9 ? Math.floor(r() * 5) - 2 : 0 };
    },
  ],
];

function runs(): unknown {
  const out: unknown[] = [];
  DIFFICULTIES.forEach((dif, di) => {
    const cfg = cfgFor(dif);
    SCHEDULES.forEach(([name, steps, schedule], si) => {
      const seeds = name === 'honest' || name === 'slack' ? [7 + di, 70 + di] : [100 * si + di];
      for (const seed of seeds) {
        const s = newBridge(cfg);
        const rng = new Rng(seed);
        const draws: unknown[] = [];
        const rnd = () => {
          const x = rng.next();
          draws.push(d(x));
          return x;
        };
        const r = inputs(1000 * si + seed);
        let text = '';
        const rows: unknown[] = [];
        let k = 0;
        for (; k < steps && !bridgeWon(s, cfg); k++) {
          const input = schedule(s, cfg, k, r);
          text += letter(input);
          const ev = stepBridge(s, input, DT, rnd, cfg);
          if (ev.length || (k + 1) % EVERY === 0) rows.push([k + 1, ev.join(','), ...stateRow(s, cfg)]);
        }
        rows.push([k, 'end', ...stateRow(s, cfg)]);
        out.push({ name, difficulty: dif, seed, inputs: text, draws, rows });
      }
    });
  });
  return out;
}

// ---------------------------------------------------------------------------------------------------- the made-up runs

/** The made-up runs' base: dyadic numbers, a flat sea (x 0, lift 0), no roll. */
const MADE: BridgeConfig = {
  ...STORY.BRIDGE,
  OPENINGS: [-0.5, 0, 0.5],
  SWING_RATE: 0,
  SWELL_RATE: 0,
  CREST: 0,
  BITE_X: 0.25,
  RECOIL: 0.5,
  AXE_RECOIL: 0.75,
  MASH_STEP: 0.25,
  MASH_MAX: 0.5,
  MASH_GAP: 0.25,
  AXE_EVERY: 0.5,
  AXE_FIRST: 0.25,
  ROLL: 0,
  ROLL_RATE: 1,
  GUST_EVERY: 1,
  GUST_TIME: 0.25,
  GUST_KICK: 0.5,
  FIRST_GUST: 0.5,
  GUST_JITTER: 0.5,
  NUDGE: 0.125,
  NEEDLE_MAX: 0.75,
  BAND: 0.25,
  TEAR: 0.5,
  TEAR_TIME: 0.25,
  CROSS_EACH: 0.5,
  CROSSERS: 3,
};

type Setup = Partial<BridgeState>;

function made(): unknown {
  const out: unknown[] = [];
  const run = (name: string, cfg: BridgeConfig, setup: Setup, draws: number[], ins: BridgeInput[]) => {
    const s = newBridge(cfg);
    Object.assign(s, setup);
    let n = 0;
    const rnd = () => {
      if (n >= draws.length) throw new Error(`${name}: draw ${n} not given`);
      return draws[n++]!;
    };
    const rows: unknown[] = [];
    let text = '';
    ins.forEach((input, k) => {
      text += letter(input);
      const ev = stepBridge(s, input, DT64, rnd, cfg);
      rows.push([k + 1, ev.join(','), ...stateRow(s, cfg)]);
    });
    if (n !== draws.length) throw new Error(`${name}: ${n} of ${draws.length} draws used`);
    out.push({ name, cfg: entries(cfg), dt: d(DT64), setup: enc(setup), draws: draws.map(d), inputs: text, rows });
  };
  const still = (n: number): BridgeInput[] => Array.from({ length: n }, () => ({ drop: false, haul: 0 }));
  const at = (n: number, f: (k: number) => BridgeInput): BridgeInput[] => Array.from({ length: n }, (_, k) => f(k));
  const SHORT = { ...MADE, CREST: 2 };
  // Misses in the trough: a drop the very step the wait runs out (lock exactly 0; then exactly 0 after the last wait:
  // in a row), one exactly MASH_GAP after the next wait (in a row, MASH_MAX met exactly), one exactly as the next wait
  // runs out (MASH_MAX more at most), one a step later than MASH_GAP (not in a row), and drops pressed while a wait runs
  // (dropped). Steps (from 1): 1, 20 (locked), 33, 97, 161, 178 (locked), 242, 250 (locked).
  const drops1 = new Set([1, 20, 33, 97, 161, 178, 242, 250]);
  run('made-up: the lock and MASH_GAP met exactly', SHORT, {}, [], at(260, (k) => ({ drop: drops1.has(k + 1), haul: 0 })));
  // The axe-man's clock exactly out (AXE_FIRST, then AXE_EVERY): he stays at the end's opening (x 0: his own from the
  // start), or, on OPENINGS [0.25, 1], moves from 1 to 0, once.
  run('made-up: the axe-man stays', MADE, {}, [], still(80));
  run('made-up: the axe-man moves', { ...MADE, OPENINGS: [0.25, 1] }, {}, [], still(80));
  // A drop in the very step the axe-man moves to the end's opening: judged after he moved (on him).
  run('made-up: a drop as the axe-man moves', { ...MADE, OPENINGS: [0.25, 1] }, {}, [], at(20, (k) => ({ drop: k === 15, haul: 0 })));
  // On the axe-man (OPENINGS [0]): AXE_RECOIL, then the mash rule on it, a drop every 4th step (hauls ignored).
  run('made-up: on the axe-man', { ...MADE, OPENINGS: [0] }, {}, [], at(200, (k) => ({ drop: k % 4 === 0, haul: 2 })));
  // A drop exactly BITE_X from the opening: a bite, then held (the first gust exactly FIRST_GUST of GUST_EVERY later,
  // the men over exactly CROSS_EACH apart, a gust drawn in the step she is lashed), then nothing moves.
  run('made-up: a bite exactly BITE_X off', { ...MADE, OPENINGS: [0.25, 1] }, { axeT: 99 }, [0.5, 0.75, 0, 0.25], at(120, (k) => ({ drop: k === 0, haul: 0 })));
  // A tie between two openings at the drop: the first bitten.
  run('made-up: a tie bitten', { ...MADE, OPENINGS: [-0.25, 0.25] }, { axeT: 99 }, [], at(3, (k) => ({ drop: k === 0, haul: 0 })));
  // The stone: the end more than BITE_X off (a tie: the first opening's distance), a drop every 8th step.
  run('made-up: the stone', { ...MADE, OPENINGS: [-0.5, 0.5], BITE_X: 0.125 }, { axeT: 99 }, [], at(120, (k) => ({ drop: k % 8 === 0, haul: 0 })));
  // Held out of the band, by the gusts alone: the gust's clock exactly out (gaps of exactly GUST_EVERY, then the soonest,
  // then GUST_EVERY again and a late one), each gust exactly over after GUST_TIME, the needle exactly at TEAR (no tear
  // clock), then past it: torn exactly TEAR_TIME later.
  run('made-up: the gusts', MADE, { phase: 'hold', bit: 1, gustT: 4 / 64, needle: 0.375 }, [0.5, 0.75, 0, 0.25, 0.5, 0.5, 0.875, 0.875], still(200));
  // Hauls to exactly BAND (no one goes over), exactly TEAR (no tear clock), past it (the clock), to NEEDLE_MAX and past
  // it (held there), back through the band; then past TEAR again: torn exactly TEAR_TIME later; a drop pressed held
  // (ignored), then the wait, and a drop as it runs out (on the axe-man: the first in a row after a tear).
  const hauls = [1, 1, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 0, 0, 0, 1, 1, 1, 0, 0, -1, -1, -1, -1, -1, -1, -1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1];
  run(
    'made-up: the band, the tear marks, NEEDLE_MAX',
    MADE,
    { phase: 'hold', bit: 1, gustT: 99, crossT: 0.25 },
    [],
    at(140, (k) => ({ drop: k === 30 || k === 84, haul: k < hauls.length ? hauls[k]! : k === 60 ? -3 : k === 61 ? 3 : 0 })),
  );
  // Big hauls held: three at once past NEEDLE_MAX, then three back past -NEEDLE_MAX.
  run('made-up: big hauls', MADE, { phase: 'hold', bit: 1, gustT: 99 }, [], at(12, (k) => ({ drop: false, haul: k < 3 ? 3 : k < 9 ? -3 : 0 })));
  // Lashed with the tear clock running: the step that lashes her returns before the clock (it stays), then nothing moves.
  run(
    'made-up: lashed with the tear clock running',
    MADE,
    { phase: 'hold', bit: 1, gustT: 99, crossed: 2, crossT: 0.5 - 1 / 64, tearT: 0.125, needle: 0.125 },
    [],
    at(4, (k) => ({ drop: true, haul: k === 0 ? 0 : 1 })),
  );
  // One more to go, exactly on the band: no one goes over; back in it, over exactly CROSS_EACH later.
  run('made-up: the last man', MADE, { phase: 'hold', bit: 1, gustT: 99, crossed: 2, crossT: 0.375, needle: 0.25 }, [], at(30, (k) => ({ drop: false, haul: k === 10 ? -1 : 0 })));
  // Torn exactly TEAR_TIME past TEAR (from 0.625), a streak of 2 kept from before (set by hand): the wait (RECOIL) runs
  // out exactly, a drop refused a step before it and one on it (in a row: the tear set freeAt).
  run('made-up: torn', MADE, { phase: 'hold', bit: 1, gustT: 99, needle: 0.625, crossed: 1, streak: 2 }, [], at(80, (k) => ({ drop: k === 46 || k === 47, haul: 0 })));
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture(AREA, 'config', SRC, configs()),
    fixture(AREA, 'tip', SRC, tips()),
    fixture(AREA, 'nearest', SRC, nearest()),
    fixture(AREA, 'drop', SRC, drops()),
    fixture(AREA, 'recoil', SRC, recoils()),
    fixture(AREA, 'tallies', SRC, tallies()),
    fixture(AREA, 'runs', SRC, runs()),
    fixture(AREA, 'made', SRC, made()),
  ];
}
