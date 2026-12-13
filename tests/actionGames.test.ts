import { describe, expect, it } from 'vitest';
import { DIFFICULTIES, DIFFICULTY, STORY } from '../src/config';
import { findSubLevel } from '../src/content/campaign/chapters';
import { Rng } from '../src/core/util/rng';
import { Input } from '../src/core/input';
import type { StoryScene } from '../src/story/engine/storyScene';
import { BOAT_NOTICES, BoatGame, boatRoughLine, LADDERS_NOTICES, LaddersGame, laddersRoughLine, TugGame, type LaddersOptions, type TugOptions } from '../src/story/minigames/action';
import type { MiniGame } from '../src/story/minigames/miniGame';
import { Autopilot, DEFAULT_POLICY } from '../src/story/pilot/autopilot';
import { miniGrade } from '../src/systems/story/miniGrade';
import { boatConfig, boatReady, boatWaterShown, boatWon, newBoat, stepBoat } from '../src/systems/story/boat';
import { LADDER_LANES, laddersConfig, laddersHeight, laddersSpawnGap, laddersWon, newLadders, stepLadders, type LaddersConfig, type LaddersState } from '../src/systems/story/ladders';
import { newTug, stepTug, tugLost } from '../src/systems/story/tug';
import { BOAT_BAR_NAMES, boatCaption, LADDER_ZONE_NAMES, laddersClimbZone, laddersInfo } from '../src/ui/minigames/actionHints';
import { bannerTextWidth } from '../src/ui/minigames/resultBanner';
import {
  BOAT_DOOR,
  BOAT_ROPE_X,
  boatSideways,
  boatUpright,
  LADDER_ROOM,
  LADDER_STEP,
  laddersRungY,
  laddersSideways,
  laddersUpright,
  laddersViewTop,
  type LaddersLayout,
} from '../src/ui/minigames/sideways';

const DT = 1 / 60;
/**
 * The views upright (the narrowest, the default, a tall phone, then the widest: a tall phone's 2x,
 * a window under the 2x and 3x gaps, core/app/display.ts) and sideways (as tests/minigamesSideways.test.ts).
 */
const UPRIGHT: Array<[number, number]> = [
  [192, 310],
  [216, 400],
  [200, 430],
  [234, 506],
  [270, 437],
  [270, 643],
];
const SIDEWAYS: Array<[number, number]> = [
  [430, 200],
  [480, 216],
  [523, 235],
  [341, 211],
  [320, 198],
];

/** Lines of `text` wrapped at `maxChars` letters, as the pixel font does (ui core/render/text/pixelText.ts layoutLines: runs of spaces collapse). */
function wrap(text: string, maxChars: number): string[] {
  const out: string[] = [];
  for (const para of text.split('\n')) {
    let line = '';
    for (const word of para.split(' ').filter(Boolean)) {
      if (line && line.length + 1 + word.length > maxChars) {
        out.push(line);
        line = word;
      } else line = line ? `${line} ${word}` : word;
    }
    out.push(line);
  }
  return out;
}
/** The letters of the 8-px font a wrap width holds. */
const chars = (px: number) => Math.floor(px / 8);

// ---------------------------------------------------------------------------- the ladders

const noStones = (cfg: LaddersConfig): LaddersConfig => ({ ...cfg, FIRST_SPAWN: 1e9, SPAWN: 1e9, SPAWN_TOP: 1e9 });
const ladders = (cfg: LaddersConfig = STORY.LADDERS, rungs = 16) => newLadders(rungs, cfg);
const still = { climb: false, moves: 0 };
const climbing = { climb: true, moves: 0 };
/** Logic steps (at 60 Hz) between two rungs at the fastest: CLIMB_GAP rounded up to whole steps. */
const GAP_STEPS = Math.ceil(STORY.LADDERS.CLIMB_GAP / DT - 1e-9);

describe('the siege ladders (systems/story/ladders.ts)', () => {
  it('climbs one whole rung a press, at most one every CLIMB_GAP, and is won at the top', () => {
    const cfg = noStones(STORY.LADDERS);
    const s = ladders(cfg);
    let t = 0;
    while (!laddersWon(s) && t < 10) {
      stepLadders(s, climbing, DT, Math.random, cfg);
      t += DT;
      expect(Number.isInteger(s.rung)).toBe(true);
    }
    expect(s.rung).toBe(16);
    // Pressed every step, a rung each CLIMB_GAP rounded up to whole steps (12: five rungs a second).
    expect(GAP_STEPS).toBe(12);
    expect(t).toBeCloseTo((15 * GAP_STEPS + 1) * DT, 6);
  });

  it('a press made too soon is kept for when the gap ends: one at most, and never one made during a hit', () => {
    const cfg = noStones(STORY.LADDERS);
    /** Steps `n` times, pressing on the steps (counted from 1) `presses` names; the rung after each step. */
    const run = (s: LaddersState, n: number, presses: (k: number) => boolean) => {
      const rungs: number[] = [];
      for (let k = 1; k <= n; k++) {
        stepLadders(s, presses(k) ? climbing : still, DT, Math.random, cfg);
        rungs.push(s.rung);
      }
      return rungs;
    };
    // Pressed on step 1 (a rung) and step 3, too soon: the second rung comes on its own, GAP_STEPS later.
    const a = ladders(cfg);
    const up = run(a, 30, (k) => k === 1 || k === 3);
    expect(up[0]).toBe(1);
    expect(up[GAP_STEPS - 1]).toBe(1);
    expect(up[GAP_STEPS]).toBe(2);
    expect(a.rung).toBe(2);
    // Two presses too soon (steps 3 and 5) are kept as one.
    const b = ladders(cfg);
    run(b, 30, (k) => k === 1 || k === 3 || k === 5);
    expect(b.rung).toBe(2);
    // A press in the step a stone hits him, or while it reels him, is dropped.
    const c = ladders(cfg);
    c.rung = 6;
    c.stones.push({ lane: c.lane, r: c.rung + cfg.HIT_ABOVE, warn: 0 });
    c.climbT = 1;
    expect(stepLadders(c, climbing, DT, Math.random, cfg)).toEqual(['hit']);
    expect(c.queued).toBe(false);
    run(c, 10, () => true);
    run(c, 120, () => false);
    expect(c.rung).toBe(6 - cfg.SLIDE_RUNGS);
    // A thumb faster than the pace climbs at the pace, never slower (a press inside the gap used to
    // be lost: at about 9 a second it climbed slower than at 7).
    const rungsAt = (every: number) => {
      const s = ladders(cfg, 999);
      run(s, 360, (k) => (k - 1) % every === 0);
      return s.rung;
    };
    const pace = rungsAt(GAP_STEPS);
    expect(pace).toBe(30);
    for (let every = 1; every <= GAP_STEPS; every++) expect(Math.abs(rungsAt(every) - pace), `every ${every} steps`).toBeLessThanOrEqual(1);
    expect(rungsAt(GAP_STEPS + 2)).toBeLessThan(pace - 1);
  });

  it('changes ladder within the three, whatever the presses', () => {
    const s = ladders(noStones(STORY.LADDERS));
    stepLadders(s, { ...still, moves: -1 }, DT, Math.random, STORY.LADDERS);
    expect(s.lane).toBe(0);
    stepLadders(s, { ...still, moves: -3 }, DT, Math.random, STORY.LADDERS);
    expect(s.lane).toBe(0);
    stepLadders(s, { ...still, moves: 5 }, DT, Math.random, STORY.LADDERS);
    expect(s.lane).toBe(LADDER_LANES - 1);
  });

  /** Climbs to `rung`, then holds still with a stone starting FALL_FROM over him on his ladder: the steps until it hits. */
  function hitBy(s: LaddersState, cfg: LaddersConfig, rung: number): number {
    while (s.rung < rung) {
      stepLadders(s, climbing, DT, Math.random, cfg);
    }
    s.stones.push({ lane: s.lane, r: s.rung + cfg.FALL_FROM, warn: cfg.WARN });
    for (let k = 1; k < 600; k++) {
      if (stepLadders(s, still, DT, Math.random, cfg).includes('hit')) return k;
    }
    return -1;
  }

  it('a stone falls in rungs: its fall takes as long low or high on the wall, and slides him down whole rungs', () => {
    const cfg = noStones(STORY.LADDERS);
    const a = ladders(cfg, 99);
    const at = [0, 9, 60].map((rung) => (rung === 9 ? hitBy(a, cfg, 9) : hitBy(ladders(cfg, 99), cfg, rung)));
    expect(at[1]).toBeGreaterThan(0);
    expect(at[0]).toBe(at[1]);
    expect(at[2]).toBe(at[1]);
    expect((at[1]! * DT - cfg.WARN) * cfg.STONE_SPEED).toBeCloseTo(cfg.FALL_FROM - cfg.HIT_ABOVE - cfg.HIT_REACH, 0);
    expect(a.hits).toBe(1);
    // Down SLIDE_RUNGS whole rungs, drawn sliding from where he was.
    expect(a.rung).toBe(9 - cfg.SLIDE_RUNGS);
    expect(laddersHeight(a, cfg)).toBeGreaterThan(a.rung);
    expect(laddersHeight(a, cfg)).toBeLessThanOrEqual(9);
    // No climbing while he slides and reels; then he stands on a whole rung and climbs again.
    for (let k = 0; k < Math.ceil(cfg.HIT_TIME / DT) - 2; k++) stepLadders(a, climbing, DT, Math.random, cfg);
    expect(a.rung).toBe(9 - cfg.SLIDE_RUNGS);
    expect(laddersHeight(a, cfg)).toBe(a.rung);
    for (let k = 0; k < 4; k++) stepLadders(a, climbing, DT, Math.random, cfg);
    expect(a.rung).toBe(10 - cfg.SLIDE_RUNGS);
  });

  it('a stone starts FALL_FROM rungs over him on every rung (the rules read nothing of the board)', () => {
    const cfg: LaddersConfig = { ...STORY.LADDERS, FIRST_SPAWN: DT / 2 };
    for (const rung of [0, 7, 50]) {
      const s = ladders(cfg, 99);
      s.rung = rung;
      stepLadders(s, still, DT, () => 0.5, cfg);
      expect(s.stones, `${rung}`).toHaveLength(1);
      expect(s.stones[0]!.r, `${rung}`).toBe(rung + cfg.FALL_FROM);
      expect(s.stones[0]!.lane).toBe(1);
    }
  });

  it('he never climbs through a stone: a rung up is more than its reach, so the whole way of the step counts', () => {
    const cfg = noStones(STORY.LADDERS);
    const fall = cfg.STONE_SPEED * DT;
    // Just over its reach before the step, wherever in the step's fall (plus his rung) it lands.
    for (let k = 0; k <= 20; k++) {
      const s = ladders(cfg);
      s.rung = 5;
      const over = cfg.HIT_REACH + 1e-6 + (k / 20) * (fall + 1);
      s.stones.push({ lane: s.lane, r: s.rung + cfg.HIT_ABOVE + over, warn: 0 });
      const ev = stepLadders(s, climbing, DT, Math.random, cfg);
      const hits = over - fall - 1 < cfg.HIT_REACH;
      expect(ev.includes('hit'), `${over}`).toBe(hits);
    }
  });

  it('stones come faster higher up: SPAWN at the foot to SPAWN_TOP at the top', () => {
    const cfg = STORY.LADDERS;
    const s = ladders(cfg, 99);
    expect(laddersSpawnGap(s, cfg)).toBe(cfg.SPAWN);
    s.rung = 33;
    expect(laddersSpawnGap(s, cfg)).toBeCloseTo(cfg.SPAWN + (cfg.SPAWN_TOP - cfg.SPAWN) / 3, 9);
    s.rung = 99;
    expect(laddersSpawnGap(s, cfg)).toBeCloseTo(cfg.SPAWN_TOP, 9);
    expect(cfg.SPAWN_TOP).toBeLessThan(cfg.SPAWN);
    /** The stones that come in 30 s while he holds still on `rung` (out of the way of lane 1, where they all fall). */
    const spawns = (rung: number) => {
      const t = ladders(cfg, 99);
      t.rung = rung;
      t.lane = 0;
      let draws = 0;
      for (let k = 0; k < 30 * 60; k++) {
        stepLadders(t, still, DT, () => (draws++, 0.5), cfg);
      }
      expect(t.rung).toBe(rung);
      // Two draws a stone: its gap, then its ladder.
      return draws / 2;
    };
    expect(spawns(98)).toBeGreaterThan(1.8 * spawns(0));
  });

  it('counts the stones taken, one a hit (the measure LaddersGame.tally reports)', () => {
    const cfg = noStones(STORY.LADDERS);
    const s = ladders(cfg, 99);
    s.rung = 20;
    expect(s.hits).toBe(0);
    for (const n of [1, 2]) {
      s.stones.push({ lane: s.lane, r: s.rung + cfg.HIT_ABOVE, warn: 0 });
      expect(stepLadders(s, still, DT, Math.random, cfg)).toEqual(['hit']);
      expect(s.hits).toBe(n);
      for (let k = 0; k < Math.ceil(cfg.HIT_TIME / DT) + 1; k++) stepLadders(s, still, DT, Math.random, cfg);
    }
    expect(s.rung).toBe(20 - 2 * cfg.SLIDE_RUNGS);
  });

  it('the same random numbers bring the same stones', () => {
    const run = (seed: number) => {
      const r = new Rng(seed);
      const s = ladders();
      for (let k = 0; k < 600; k++) stepLadders(s, { climb: k % 9 === 0, moves: 0 }, DT, () => r.next(), STORY.LADDERS);
      return JSON.stringify(s);
    };
    expect(run(7)).toBe(run(7));
    expect(run(7)).not.toBe(run(8));
  });

  it('OPTIONS > DIFFICULTY: the first stone, and every next one, later for a squire, sooner for a crusader', () => {
    const firstStone = (spawn: number) => {
      const cfg = laddersConfig(STORY.LADDERS, spawn);
      const s = ladders(cfg);
      let k = 0;
      while (!s.stones.length) {
        stepLadders(s, still, DT, () => 0.5, cfg);
        k++;
      }
      return k * DT;
    };
    const at = Object.fromEntries(DIFFICULTIES.map((d) => [d, firstStone(DIFFICULTY.LEVELS[d].LADDERS_SPAWN)]));
    expect(at.knight).toBeCloseTo(STORY.LADDERS.FIRST_SPAWN, 1);
    expect(at.squire!).toBeGreaterThan(at.knight!);
    expect(at.crusader!).toBeLessThan(at.knight!);
    const k = laddersConfig(STORY.LADDERS, DIFFICULTY.LEVELS.knight.LADDERS_SPAWN);
    expect(k).toEqual(STORY.LADDERS);
    expect(laddersConfig(STORY.LADDERS, 0.8).SPAWN).toBe(STORY.LADDERS.SPAWN * 0.8);
    expect(laddersConfig(STORY.LADDERS, 0.8).SPAWN_TOP).toBe(STORY.LADDERS.SPAWN_TOP * 0.8);
    // Never their speed: a stone's warning is the same at every level.
    expect(laddersConfig(STORY.LADDERS, 0.8).STONE_SPEED).toBe(STORY.LADDERS.STONE_SPEED);
  });
});

describe('the ladders board (ui/minigames/sideways.ts)', () => {
  /** The upright views the ladders were measured at: from the narrowest the layouts are made for to a tall phone's 2x. */
  const LADDERS_UPRIGHT: Array<[number, number]> = [
    [180, 291],
    [187, 302],
    [192, 310],
    [216, 400],
    [200, 430],
    [216, 480],
    [270, 643],
  ];

  it('no board shows more than LADDER_ROOM rungs over him, the same on every rung, so a stone warns as long everywhere', () => {
    const cfg = STORY.LADDERS;
    expect(LADDER_ROOM).toBe(cfg.FALL_FROM - cfg.CLEAR);
    const boards: Array<[string, LaddersLayout]> = [];
    for (const [w, h] of LADDERS_UPRIGHT) for (const hud of [40, 50, 56, 76, 95]) boards.push([`${w} x ${h} (HUD ${hud})`, laddersUpright(w, h, hud)]);
    for (const [w, h] of SIDEWAYS) boards.push([`${w} x ${h}`, laddersSideways(w, h)]);
    for (const [at, L] of boards) {
      const room = laddersViewTop(L, 0);
      for (let height = 0; height <= 99; height++) {
        // A stone starts FALL_FROM over him: at least CLEAR over the band's foot.
        expect(laddersViewTop(L, height) + cfg.CLEAR, `${at} ${height}`).toBeLessThanOrEqual(height + cfg.FALL_FROM + 1e-9);
        expect(laddersViewTop(L, height) - height, `${at} ${height}`).toBeCloseTo(room, 9);
      }
      // Room to see a stone come (at least 4 rungs), him above the bar, and two rungs from the top
      // (97 of 99) the battlements, 40 px over the top rung, whole under the band.
      expect(L.base - L.cover, at).toBeGreaterThanOrEqual(4 * LADDER_STEP);
      expect(L.base + 4, at).toBeLessThan(L.bar.y);
      expect(laddersRungY(L, 97, 99) - 40, at).toBeGreaterThanOrEqual(L.cover);
    }
    // Upright he stands at most LADDER_ROOM rungs under the band (the default view: 256, not h - 70);
    // sideways where he always stood.
    expect(laddersUpright(216, 400, 50).base).toBe(256);
    expect(laddersUpright(192, 310, 50).base).toBe(240);
    expect(laddersSideways(430, 200).base).toBe(154);
    for (const [w, h] of SIDEWAYS) expect(laddersSideways(w, h).base, `${w} x ${h}`).toBe(h - 46);
  });
});

// ---------------------------------------------------------------------------- the tug

describe('the tug (systems/story/tug.ts): lost by design', () => {
  /** Seconds until it is lost, pressing `rate` times a second (60: once every step). */
  const lostAfter = (rate: number) => {
    const s = newTug();
    let owed = 0;
    for (let k = 1; k < 60 * 120; k++) {
      owed += rate * DT;
      const pulls = Math.floor(owed);
      owed -= pulls;
      stepTug(s, pulls, DT, STORY.TUG);
      expect(s.pos).toBeGreaterThanOrEqual(STORY.TUG.MIN);
      if (tugLost(s)) return k * DT;
    }
    return Infinity;
  };

  it('is lost at any human rate of pressing, later the faster he presses', () => {
    const idle = lostAfter(0);
    const pilot = lostAfter(STORY.PILOT.TUG_TAPS);
    const fast = lostAfter(14);
    const everyStep = lostAfter(60);
    expect(idle).toBeLessThan(6);
    expect(pilot).toBeGreaterThan(idle);
    expect(fast).toBeGreaterThan(pilot);
    expect(fast).toBeLessThan(25);
    expect(everyStep).toBeLessThan(60);
  });

  it('remembers the last press (the oar and the rope move with it)', () => {
    const s = newTug();
    stepTug(s, 0, DT, STORY.TUG);
    expect(s.lastPull).toBe(-1);
    stepTug(s, 2, DT, STORY.TUG);
    expect(s.lastPull).toBe(s.t);
  });
});

// ---------------------------------------------------------------------------- the boat

describe('the boat (systems/story/boat.ts)', () => {
  const B = STORY.BOAT;
  /** Steps of `seconds` without a stroke. */
  const wait = (s: ReturnType<typeof newBoat>, seconds: number, cfg = B) => {
    const ev = [];
    for (let k = 0; k < Math.round(seconds / DT); k++) ev.push(...stepBoat(s, 0, DT, cfg));
    return ev;
  };

  it('strokes MIN_GAP apart bring it alongside; several presses in one step count once', () => {
    const s = newBoat();
    let strokes = 0;
    while (!boatWon(s)) {
      expect(boatReady(s, B)).toBe(true);
      expect(stepBoat(s, 3, DT, B)).toEqual(['stroke']);
      strokes++;
      wait(s, B.MIN_GAP + 0.02);
    }
    expect(strokes).toBe(Math.ceil(1 / B.STROKE));
    expect(s.water).toBe(0);
  });

  it('a stroke too soon puts water in instead, and the water drains', () => {
    const s = newBoat();
    stepBoat(s, 1, DT, B);
    expect(boatReady(s, B)).toBe(false);
    expect(stepBoat(s, 1, DT, B)).toEqual(['splash']);
    expect(s.progress).toBeCloseTo(B.STROKE, 9);
    expect(s.water).toBeCloseTo(B.SPLASH - B.DRAIN * DT, 9);
    wait(s, 1);
    expect(s.water).toBeLessThan(B.SPLASH - B.DRAIN * 0.9);
  });

  it('a full boat swamps: half the way lost, and strokes do not count while it is bailed out', () => {
    const s = newBoat();
    s.progress = 0.8;
    s.lastStroke = 0;
    const ev: string[] = [];
    while (!ev.includes('swamped')) ev.push(...stepBoat(s, 1, DT, B));
    expect(s.progress).toBeCloseTo(0.8 + 0 - B.SWAMP_LOSS, 9);
    expect(s.water).toBe(0);
    expect(boatWaterShown(s, B)).toBeCloseTo(1, 1);
    const before = s.progress;
    const during = [];
    for (let k = 0; k < Math.floor(B.SWAMP_TIME / DT) - 1; k++) during.push(...stepBoat(s, 1, DT, B));
    expect(during).toEqual([]);
    expect(s.progress).toBe(before);
    // Bailed out: strokes count again.
    const after = wait(s, 0.1);
    expect(after).toEqual(['afloat']);
    expect(boatReady(s, B)).toBe(true);
    expect(stepBoat(s, 1, DT, B)).toEqual(['stroke']);
  });

  it('counts the times it swamps: its tally (none for strokes MIN_GAP apart)', () => {
    /** A crossing with a stroke every `every(t)` s (at most a minute): the boat, and the 'swamped' events seen. */
    const cross = (every: (t: number) => number) => {
      const s = newBoat();
      let swamped = 0;
      let last = -9;
      for (let k = 0; !boatWon(s) && k < 60 * 60; k++) {
        const t = k * DT;
        const press = t - last >= every(t) - 1e-9;
        if (press) last = t;
        swamped += stepBoat(s, press ? 1 : 0, DT, B).filter((e) => e === 'swamped').length;
      }
      return { s, swamped };
    };
    const steady = cross(() => 0.45);
    expect(boatWon(steady.s)).toBe(true);
    expect(steady.s.swamps).toBe(0);
    // Mashed for 1.5 s (a stroke every 0.1 s), then calmer: it swamps, once per 'swamped'.
    const mashed = cross((t) => (t < 1.5 ? 0.1 : 0.5));
    expect(boatWon(mashed.s)).toBe(true);
    expect(mashed.s.swamps).toBeGreaterThanOrEqual(1);
    expect(mashed.s.swamps).toBe(mashed.swamped);
  });

  it('OPTIONS > DIFFICULTY: a stroke too soon puts in less water for a squire, more for a crusader', () => {
    const splash = (d: (typeof DIFFICULTIES)[number]) => {
      const cfg = boatConfig(B, DIFFICULTY.LEVELS[d].BOAT_SPLASH);
      const s = newBoat();
      stepBoat(s, 1, DT, cfg);
      stepBoat(s, 1, DT, cfg);
      return s.water;
    };
    expect(splash('squire')).toBeLessThan(splash('knight'));
    expect(splash('crusader')).toBeGreaterThan(splash('knight'));
    expect(boatConfig(B, DIFFICULTY.LEVELS.knight.BOAT_SPLASH)).toEqual(B);
  });
});

// ---------------------------------------------------------------------------- the words on the boards

describe('what the action boards say fits them', () => {
  it('the ladders: the count and the hint in two lines of the bar upright, the zones named sideways', () => {
    // Two lines at every width a phone held upright gives (192 to 270 logical px; from 180, the
    // narrowest the layouts are made for), broken between the two instructions and never inside
    // one, the count at the head or the tail, and in the same place from 0/n to n/n (it does not jump
    // line as the count gains a digit), up to 99/99: the most rungs a climb can have.
    for (const rungs of [16, 99]) {
      for (let w = 180; w <= 270; w++) {
        const max = chars(w - 16);
        for (const touch of [true, false]) {
          const [climb, side] = touch ? ['TAP MIDDLE: CLIMB', 'SIDES: LADDER'] : ['UP / SPACE: CLIMB', '< >: LADDER'];
          const heads = new Set<boolean>();
          for (let n = 0; n <= rungs; n++) {
            const count = `${n}/${rungs}`;
            const lines = wrap(laddersInfo(touch, n, rungs, max), max);
            expect(lines, `${w} ${touch} ${n}`).toHaveLength(2);
            expect([[`${count} ${climb}`, side], [climb, `${side} ${count}`]], `${w} ${touch} ${n}`).toContainEqual(lines);
            heads.add(lines[0]!.startsWith(count));
          }
          expect(heads.size, `${w} ${touch}`).toBe(1);
        }
      }
    }
    // The default capture (216 px) has the count first.
    expect(laddersInfo(true, 3, 16, chars(216 - 16))).toBe('3/16 TAP MIDDLE: CLIMB\nSIDES: LADDER');
    expect(laddersInfo(true, 3, 16, 25)).toContain('TAP');
    expect(laddersInfo(false, 3, 16, 25)).toContain('SPACE');
    expect(laddersInfo(false, 3, 16, 25)).not.toContain('TAP');
    for (const [w, h] of SIDEWAYS) {
      const [left, mid, right] = laddersSideways(w, h).zones;
      for (const touch of [true, false]) expect(laddersClimbZone(touch, 99, 99).length * 8, `${w} x ${h}`).toBeLessThanOrEqual(mid.w - 4);
      expect(LADDER_ZONE_NAMES[0].length * 8).toBeLessThanOrEqual(left.w - 4);
      expect(LADDER_ZONE_NAMES[1].length * 8).toBeLessThanOrEqual(right.w - 4);
    }
  });

  it('the boat: one line of caption on every view, by input, and each bar named', () => {
    for (const touch of [true, false]) {
      for (const bailing of [false, true]) {
        for (const progress of [0, 0.9]) {
          for (const [w] of UPRIGHT) expect(wrap(boatCaption(touch, false, bailing, progress), chars(w - 16)), `${w}`).toHaveLength(1);
          for (const [w, h] of SIDEWAYS) expect(boatCaption(touch, true, bailing, progress).length * 8, `${w} x ${h}`).toBeLessThanOrEqual(boatSideways(w, h).panel.w - 8);
        }
      }
    }
    expect(boatCaption(true, false, false, 0)).toContain('TAP');
    expect(boatCaption(false, false, false, 0)).toContain('SPACE');
    expect(boatCaption(false, true, false, 0)).toContain('SPACE');
    for (const [w, h] of UPRIGHT) {
      const U = boatUpright(w, h);
      for (const b of U.bars) for (const name of BOAT_BAR_NAMES) expect(b.x + name.length * 8, `${w}`).toBeLessThanOrEqual(w - 4);
      // The caption (one line, centred), each name over its bar, the bars, all under the sea's line and on the screen.
      expect(U.captionY - 4).toBeGreaterThan(U.scene.seaY + 6);
      expect(U.bars[0].y - U.labelUp).toBeGreaterThan(U.captionY + 4);
      expect(U.bars[1].y - U.labelUp).toBeGreaterThan(U.bars[0].y + U.bars[0].h);
      expect(U.bars[1].y + U.bars[1].h).toBeLessThanOrEqual(h);
      // The transport's end: 52 to 64 px of it, its door whole with hull past it; the skiff ties up at
      // its rope after a run of 56 px at the least.
      const S = U.scene;
      expect(S.hullX + BOAT_DOOR.X + BOAT_DOOR.W, `${w}`).toBeLessThanOrEqual(w - 10);
      expect(w - S.hullX, `${w}`).toBeGreaterThanOrEqual(52);
      expect(w - S.hullX, `${w}`).toBeLessThanOrEqual(64);
      expect(S.toX, `${w}`).toBe(S.hullX + BOAT_ROPE_X);
      expect(S.toX - S.fromX, `${w}`).toBeGreaterThanOrEqual(56);
    }
    for (const [w, h] of SIDEWAYS) {
      const S = boatSideways(w, h);
      S.bars.forEach((b, k) => expect(BOAT_BAR_NAMES[k]!.length * 8).toBeLessThanOrEqual(b.w));
      // Sideways the skiff stops 2 px short of the hull's end, as it always has.
      expect(S.scene.toX, `${w} x ${h}`).toBe(S.scene.hullX - 2);
    }
  });

  it('their notices keep to one line beside the meters held sideways (32 letters, the tablet)', () => {
    for (const t of [...Object.values(LADDERS_NOTICES), ...Object.values(BOAT_NOTICES)]) expect(t.length, t).toBeLessThanOrEqual(32);
  });
});

// ---------------------------------------------------------------------------- the games as the scenes play them

/** The mini-games a sub-level's script plays, as their factories make them (none started). */
function minisOf(id: string): MiniGame[] {
  const found = findSubLevel(id)!;
  const steps = found.chapter.subLevels[found.index]!.script() as unknown as Array<{ play?: string; factory?: () => MiniGame }>;
  const out: MiniGame[] = [];
  for (const st of steps) {
    if (st.play !== 'mini' || !st.factory) continue;
    try {
      out.push(st.factory());
    } catch {
      // Another kind of game whose board needs a renderer: not checked here.
    }
  }
  return out;
}

describe('the action games in their scenes', () => {
  const games = {
    boat: minisOf('4.2').find((g) => g instanceof BoatGame),
    ladders: minisOf('5.2').find((g) => g instanceof LaddersGame),
    row: minisOf('7.1').find((g) => g instanceof TugGame),
    foot: minisOf('7.7').find((g) => g instanceof TugGame),
  };

  it('each scene plays its game, with an objective of at most two lines held sideways and an end line of at most two', () => {
    for (const [name, g] of Object.entries(games)) {
      expect(g, name).toBeDefined();
      // The sideways HUD wraps the objective at w - 78: two lines on the 341-px tablet.
      expect(wrap(g!.objective, chars(341 - 78)).length, name).toBeLessThanOrEqual(2);
      expect(g!.keyObjective.length).toBeLessThanOrEqual(g!.objective.length);
      expect(g!.objective).not.toMatch(/REHEARSAL/);
      const end = name === 'row' || name === 'foot' ? g!.ending.lost : g!.ending.won;
      expect(end, name).not.toBe('');
      expect(wrap(end, chars(bannerTextWidth(192))).length, name).toBeLessThanOrEqual(2);
    }
  });

  it('5.2 is a real climb: as many rungs as the count fits in two digits (the hints are checked to 99/99)', () => {
    const rungs = (games.ladders as unknown as { o: LaddersOptions }).o.rungs;
    expect(rungs).toBeGreaterThanOrEqual(60);
    expect(rungs).toBeLessThanOrEqual(99);
  });

  it('the ladders measure the climb in stones taken: clean at STORY.LADDERS.CLEAN or fewer', () => {
    const ladders = games.ladders as LaddersGame;
    const s = (ladders as unknown as { s: { hits: number } }).s;
    expect(STORY.LADDERS.CLEAN).toBe(1);
    expect(ladders.tally()).toEqual({ mistakes: 0, clean: STORY.LADDERS.CLEAN, line: laddersRoughLine(0) });
    expect(miniGrade(ladders.tally())).toBe('clean');
    s.hits = 1;
    expect(miniGrade(ladders.tally())).toBe('clean');
    s.hits = 2;
    expect(miniGrade(ladders.tally())).toBe('rough');
    expect(ladders.tally().line).toBe('2 STONES TAKEN');
    // Its objective names the measure.
    expect(ladders.objective).toMatch(/AVOID THE STONES/);
    // One line of the end's banner: at most 18 letters, for any count a rough climb can take.
    for (let n = STORY.LADDERS.CLEAN + 1; n <= 99; n++) expect(laddersRoughLine(n).length, String(n)).toBeLessThanOrEqual(18);
  });

  it('the tugs are lost for good (no TRY AGAIN); the boat measures its crossing in swamps', () => {
    expect(games.row!.retry).toBe(false);
    expect(games.foot!.retry).toBe(false);
    expect(games.boat!.retry).toBe(false);
    expect(games.ladders!.retry).toBe(false);
    const boat = games.boat as BoatGame;
    expect(boat.tally()).toEqual({ mistakes: 0, clean: STORY.BOAT.CLEAN, line: boatRoughLine(0) });
    expect(STORY.BOAT.CLEAN).toBe(0);
    expect(miniGrade(boat.tally())).toBe('clean');
    (boat as unknown as { s: { swamps: number } }).s.swamps = 1;
    expect(miniGrade(boat.tally())).toBe('rough');
    expect(boat.tally()!.line).toBe('SWAMPED ONCE');
    // Its objective names the measure.
    expect(boat.objective).toMatch(/WITHOUT SWAMPING/);
  });

  it("the boat's rough line says how often it swamped, on one line of the banner (at most 18 letters)", () => {
    expect(boatRoughLine(1)).toBe('SWAMPED ONCE');
    expect(boatRoughLine(2)).toBe('SWAMPED TWICE');
    expect(boatRoughLine(3)).toBe('SWAMPED 3 TIMES');
    for (let n = 1; n <= 99; n++) expect(boatRoughLine(n).length, String(n)).toBeLessThanOrEqual(18);
  });

  it('the autopilot crosses clean (no swamp) at any skill, as it plays the boat (KNIGHT)', () => {
    const input = new Input();
    const ctx = { game: { input, audio: { play: () => {} }, difficulty: 'knight' }, notice: () => {} } as unknown as StoryScene;
    for (const skill of [0, 0.7]) {
      for (let seed = 1; seed <= 300; seed++) {
        const g = new BoatGame({ objective: '', won: '' });
        // As start() sets it, without the board (it needs a renderer).
        const inner = g as unknown as { cfg: ReturnType<typeof boatConfig>; s: ReturnType<typeof newBoat> };
        inner.cfg = boatConfig(STORY.BOAT, DIFFICULTY.LEVELS.knight.BOAT_SPLASH);
        inner.s = newBoat();
        const p = new Autopilot({ ...DEFAULT_POLICY, skill, seed });
        let r = 'running';
        for (let k = 0; r === 'running' && k < 60 * 30; k++) {
          p.beginStep(DT, ctx);
          g.pilot(DT, ctx, p);
          r = g.update(DT, ctx);
        }
        expect(r, `skill ${skill}, seed ${seed}`).toBe('won');
        expect(inner.s.swamps, `skill ${skill}, seed ${seed}`).toBe(0);
      }
    }
  });

  it("the boat upright: the transport's posts stand under the HUD's title and objective", () => {
    const sub = findSubLevel('4.2')!;
    const title = `4.2 ${sub.chapter.subLevels[sub.index]!.title.toUpperCase()}`;
    // PixelText's height of n lines (8 px each, lineGap 2), as the HUD lays them (ui/story/storyHud.ts).
    const tall = (n: number) => 8 * n + 2 * (n - 1);
    for (const [w, h] of UPRIGHT) {
      const hudBottom = 6 + tall(wrap(title, chars(w - 70)).length) + 4 + tall(wrap(games.boat!.objective, chars(w - 78)).length);
      const posts = boatUpright(w, h).scene.hullTop - 7;
      expect(posts, `${w} x ${h}`).toBeGreaterThan(hudBottom);
    }
  });

  it("the tug's captions name the input, each on one line of the narrowest view upright", () => {
    for (const g of [games.row, games.foot]) {
      const { label } = (g as unknown as { o: TugOptions }).o;
      expect(label.keys).toMatch(/SPACE/);
      expect(label.touch).not.toMatch(/SPACE/);
      for (const text of [label.touch, label.keys]) expect(wrap(text, chars(192 - 16)), text).toHaveLength(1);
    }
  });
});
