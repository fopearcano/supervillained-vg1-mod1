import { describe, expect, it } from 'vitest';
import { DIFFICULTIES, DIFFICULTY, STORY } from '../src/config';
import { findSubLevel } from '../src/content/campaign/chapters';
import { Rng } from '../src/core/util/rng';
import { BOAT_NOTICES, BoatGame, LADDERS_NOTICES, LaddersGame, TugGame, type TugOptions } from '../src/story/minigames/action';
import type { MiniGame } from '../src/story/minigames/miniGame';
import { boatConfig, boatReady, boatWaterShown, boatWon, newBoat, stepBoat } from '../src/systems/story/boat';
import { LADDER_LANES, laddersConfig, laddersHeight, laddersWon, newLadders, stepLadders, type LaddersConfig, type LaddersState } from '../src/systems/story/ladders';
import { newTug, stepTug, tugLost } from '../src/systems/story/tug';
import { BOAT_BAR_NAMES, boatCaption, LADDER_ZONE_NAMES, laddersClimbZone, laddersInfo } from '../src/ui/minigames/actionHints';
import { bannerTextWidth } from '../src/ui/minigames/resultBanner';
import { boatSideways, boatUpright, laddersSideways, laddersUpright, laddersViewTop, type LaddersLayout } from '../src/ui/minigames/sideways';

const DT = 1 / 60;
/** The views upright (the narrowest, the default, a tall phone) and sideways (as tests/minigamesSideways.test.ts). */
const UPRIGHT: Array<[number, number]> = [
  [192, 310],
  [216, 400],
  [200, 430],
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

const noStones = (cfg: LaddersConfig): LaddersConfig => ({ ...cfg, FIRST_SPAWN: 1e9, SPAWN: 1e9 });
const ladders = (cfg: LaddersConfig = STORY.LADDERS, rungs = 16) => newLadders(rungs, cfg);
const still = { climb: false, moves: 0, viewTop: 0 };
const climbing = { climb: true, moves: 0, viewTop: 0 };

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
    // Pressed every step, a rung each CLIMB_GAP (rounded up to whole steps): about two seconds for 16.
    const steps = Math.ceil(STORY.LADDERS.CLIMB_GAP / DT - 1e-9);
    expect(t).toBeCloseTo((15 * steps + 1) * DT, 6);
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

  /** Climbs to `rung`, then holds still with a stone falling on his ladder: the steps until it hits. */
  function hitBy(s: LaddersState, cfg: LaddersConfig, rung: number, viewTop: number): number {
    while (s.rung < rung) {
      stepLadders(s, climbing, DT, Math.random, cfg);
    }
    s.stones.push({ lane: s.lane, r: Math.max(s.rung + cfg.FALL_FROM, viewTop + cfg.CLEAR), warn: cfg.WARN });
    for (let k = 1; k < 600; k++) {
      if (stepLadders(s, { ...still, viewTop }, DT, Math.random, cfg).includes('hit')) return k;
    }
    return -1;
  }

  it('a stone falls in rungs: from where it starts, its fall takes as long on any board, and slides him down whole rungs', () => {
    const cfg = noStones(STORY.LADDERS);
    const a = ladders(cfg);
    const b = ladders(cfg);
    // Upright the board shows more of the wall above him than sideways (its view's top, from the real
    // layouts): from the same start the fall itself takes as long.
    const upright = hitBy(a, cfg, 9, laddersViewTop(laddersUpright(216, 400, 50), 9));
    const sideways = hitBy(b, cfg, 9, laddersViewTop(laddersSideways(430, 200), 9));
    expect(upright).toBeGreaterThan(0);
    expect(sideways).toBe(upright);
    expect((upright * DT - cfg.WARN) * cfg.STONE_SPEED).toBeCloseTo(cfg.FALL_FROM - cfg.HIT_ABOVE - cfg.HIT_REACH, 0);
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


  it('a stone starts FALL_FROM rungs over him, upright as sideways, once the upright wall scrolls; before that, upright, higher', () => {
    const cfg = STORY.LADDERS;
    // Where stepLadders spawns a stone while he is at `height` on a board.
    const start = (L: LaddersLayout, height: number) => Math.max(height + cfg.FALL_FROM, laddersViewTop(L, height) + cfg.CLEAR);
    const up = laddersUpright(216, 400, 50);
    const side = laddersSideways(430, 200);
    for (let height = 0; height <= 16; height++) expect(start(side, height), `sideways at ${height}`).toBe(height + cfg.FALL_FROM);
    // Upright the wall stands still for the first `keep` rungs: on the lowest ones the top of the board
    // is more than FALL_FROM over him, and a stone starts there (DECISIONS.md, the ladders).
    let higher = 0;
    for (let height = 0; height <= 16; height++) {
      if (start(up, height) > height + cfg.FALL_FROM) higher++;
      else expect(start(up, height), `upright at ${height}`).toBe(height + cfg.FALL_FROM);
    }
    expect(higher).toBeGreaterThan(0);
    expect(higher).toBeLessThanOrEqual(up.keep);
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

  it('a stone starts over the top of the board, never in the middle of the wall it shows', () => {
    const cfg: LaddersConfig = { ...STORY.LADDERS, FIRST_SPAWN: DT / 2 };
    const s = ladders(cfg);
    stepLadders(s, { ...still, viewTop: 13.5 }, DT, () => 0.5, cfg);
    expect(s.stones).toHaveLength(1);
    expect(s.stones[0]!.r).toBe(13.5 + cfg.CLEAR);
    expect(s.stones[0]!.lane).toBe(1);
  });

  it('the same random numbers bring the same stones', () => {
    const run = (seed: number) => {
      const r = new Rng(seed);
      const s = ladders();
      for (let k = 0; k < 600; k++) stepLadders(s, { climb: k % 9 === 0, moves: 0, viewTop: s.rung + 5 }, DT, () => r.next(), STORY.LADDERS);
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
    // Two lines at every width a phone held upright gives (180 to 270 logical px), broken between
    // the two instructions and never inside one, the count at the head or the tail, and in the
    // same place from 0/16 to 16/16 (it does not jump line as the count gains a digit).
    for (let w = 180; w <= 270; w++) {
      const max = chars(w - 16);
      for (const touch of [true, false]) {
        const [climb, side] = touch ? ['TAP MIDDLE: CLIMB', 'SIDES: LADDER'] : ['UP / SPACE: CLIMB', '< >: LADDER'];
        const heads = new Set<boolean>();
        for (let n = 0; n <= 16; n++) {
          const count = `${n}/16`;
          const lines = wrap(laddersInfo(touch, n, 16, max), max);
          expect(lines, `${w} ${touch} ${n}`).toHaveLength(2);
          expect([[`${count} ${climb}`, side], [climb, `${side} ${count}`]], `${w} ${touch} ${n}`).toContainEqual(lines);
          heads.add(lines[0]!.startsWith(count));
        }
        expect(heads.size, `${w} ${touch}`).toBe(1);
      }
    }
    // The default capture (216 px) has the count first.
    expect(laddersInfo(true, 3, 16, chars(216 - 16))).toBe('3/16 TAP MIDDLE: CLIMB\nSIDES: LADDER');
    expect(laddersInfo(true, 3, 16, 25)).toContain('TAP');
    expect(laddersInfo(false, 3, 16, 25)).toContain('SPACE');
    expect(laddersInfo(false, 3, 16, 25)).not.toContain('TAP');
    for (const [w, h] of SIDEWAYS) {
      const [left, mid, right] = laddersSideways(w, h).zones;
      for (const touch of [true, false]) expect(laddersClimbZone(touch, 16, 16).length * 8, `${w} x ${h}`).toBeLessThanOrEqual(mid.w - 4);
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
      expect(U.scene.toX - U.scene.fromX).toBeGreaterThan(50);
    }
    for (const [w, h] of SIDEWAYS) {
      const S = boatSideways(w, h);
      S.bars.forEach((b, k) => expect(BOAT_BAR_NAMES[k]!.length * 8).toBeLessThanOrEqual(b.w));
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

  it("the tug's captions name the input, each on one line of the narrowest view upright", () => {
    for (const g of [games.row, games.foot]) {
      const { label } = (g as unknown as { o: TugOptions }).o;
      expect(label.keys).toMatch(/SPACE/);
      expect(label.touch).not.toMatch(/SPACE/);
      for (const text of [label.touch, label.keys]) expect(wrap(text, chars(192 - 16)), text).toHaveLength(1);
    }
  });
});
