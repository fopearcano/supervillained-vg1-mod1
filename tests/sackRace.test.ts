import { describe, expect, it } from 'vitest';
import { STORY } from '../src/config';
import {
  blowAt,
  carriedSack,
  choosePath,
  escaped,
  fall,
  newSackRace,
  oathKept,
  pilotAim,
  runnerSpeed,
  runningCount,
  sackRaceDone,
  stepSackRace,
  type SackConfig,
  type SackRaceState,
} from '../src/systems/story/sackRace';

const CFG: SackConfig = STORY.SACKS;
const DT = 1 / 60;
const STARTS = [
  { x: 0, y: 0 },
  { x: 20, y: 0 },
  { x: 40, y: 0 },
];
const POSTS = [{ x: 0, y: 30 }];
const FAR = { x: 100, y: 100 };

/** Steps the race with him standing at `me` until `pred` holds (at most a minute). */
function until(s: SackRaceState, me: { x: number; y: number }, pred: () => boolean): void {
  for (let k = 0; k < 3600 && !pred(); k++) stepSackRace(s, me, STARTS, POSTS, DT, CFG);
}

describe('the sacks: the runs', () => {
  it('the first starts after FIRST s, the next EVERY s later, never more than AT_ONCE at a time', () => {
    const s = newSackRace(CFG);
    until(s, FAR, () => s.started === 1);
    expect(s.t).toBeCloseTo(CFG.FIRST, 1);
    until(s, FAR, () => s.started === 2);
    expect(s.t).toBeCloseTo(CFG.FIRST + CFG.EVERY, 1);
    // Both still running: the third waits for a slot.
    for (let k = 0; k < Math.ceil((CFG.EVERY * 2) / DT); k++) stepSackRace(s, FAR, STARTS, POSTS, DT, CFG);
    expect(runningCount(s)).toBe(CFG.AT_ONCE);
    expect(s.started).toBe(CFG.AT_ONCE);
    escaped(s, s.sacks[0]!);
    stepSackRace(s, FAR, STARTS, POSTS, DT, CFG);
    expect(s.started).toBe(3);
  });
  it('from the door nearest him, not too near, never the same path twice in a row', () => {
    expect(choosePath(STARTS, { x: 18, y: 0 }, -1, CFG.MIN_START)).toBe(0);
    expect(choosePath(STARTS, { x: 30, y: 0 }, -1, CFG.MIN_START)).toBe(1);
    expect(choosePath(STARTS, { x: 30, y: 0 }, 1, CFG.MIN_START)).toBe(2);
    // Every door too near: the farthest.
    expect(choosePath(STARTS, { x: 20, y: 0 }, -1, 50)).toBe(0);
  });
  it('a runner sprints once, when he comes near', () => {
    const s = newSackRace(CFG);
    until(s, FAR, () => s.started === 1);
    const k = s.sacks[0]!;
    expect(runnerSpeed(k, CFG)).toBe(CFG.SPEED);
    const me = { x: k.x + CFG.SPRINT_NEAR - 0.1, y: k.y };
    expect(stepSackRace(s, me, STARTS, POSTS, DT, CFG).map((e) => e.kind)).toContain('sprint');
    expect(runnerSpeed(k, CFG)).toBe(CFG.SPRINT);
    for (let n = 0; n < Math.ceil(CFG.SPRINT_TIME / DT) + 1; n++) stepSackRace(s, me, STARTS, POSTS, DT, CFG);
    expect(runnerSpeed(k, CFG)).toBe(CFG.SPEED);
    expect(k.sprinted).toBe(true);
    expect(CFG.SPRINT).toBeLessThan(7.5);
  });
});

describe('the sacks: stopped, carried, declared', () => {
  const running = (): SackRaceState => {
    const s = newSackRace(CFG);
    until(s, FAR, () => s.started === 1);
    return s;
  };
  it('a touch stops a runner, and he has the sack', () => {
    const s = running();
    const k = s.sacks[0]!;
    const ev = stepSackRace(s, { x: k.x + 0.3, y: k.y }, STARTS, POSTS, DT, CFG).map((e) => e.kind);
    expect(ev).toContain('stopped');
    expect(ev).toContain('picked');
    expect(carriedSack(s)).toBe(k);
  });
  it('a bark stops every runner in its reach, a swing only close by', () => {
    const s = running();
    const k = s.sacks[0]!;
    expect(blowAt(s, { x: k.x + CFG.BARK_RANGE + 0.1, y: k.y }, 'bark', CFG)).toEqual([]);
    expect(blowAt(s, { x: k.x + CFG.SWORD_RANGE + 0.1, y: k.y }, 'sword', CFG)).toEqual([]);
    expect(blowAt(s, { x: k.x + CFG.BARK_RANGE - 0.1, y: k.y }, 'bark', CFG).map((e) => e.kind)).toEqual(['stopped']);
    expect(k.where).toBe('lying');
  });
  it('picked up within PICKUP, declared within DELIVER of a post, one at a time', () => {
    const s = running();
    const k = s.sacks[0]!;
    blowAt(s, { x: k.x + 1, y: k.y }, 'bark', CFG);
    stepSackRace(s, { x: k.x + CFG.PICKUP + 0.2, y: k.y }, STARTS, POSTS, DT, CFG);
    expect(k.where).toBe('lying');
    stepSackRace(s, { x: k.x + CFG.PICKUP - 0.1, y: k.y }, STARTS, POSTS, DT, CFG);
    expect(k.where).toBe('carried');
    const post = POSTS[0]!;
    const ev = stepSackRace(s, { x: post.x + CFG.DELIVER - 0.1, y: post.y }, STARTS, POSTS, DT, CFG);
    expect(ev).toContainEqual({ kind: 'declared', sack: k, post: 0 });
    expect(s.declared).toBe(1);
    expect(carriedSack(s)).toBeNull();
  });
  it('knocked down, the sack lies where he fell, and stays there a moment', () => {
    const s = running();
    const k = s.sacks[0]!;
    stepSackRace(s, { x: k.x, y: k.y }, STARTS, POSTS, DT, CFG);
    expect(carriedSack(s)).toBe(k);
    const at = { x: 12, y: 14 };
    expect(fall(s, at, CFG).map((e) => e.kind)).toEqual(['fell']);
    expect(k).toMatchObject({ where: 'lying', x: 12, y: 14 });
    stepSackRace(s, at, STARTS, POSTS, DT, CFG);
    expect(k.where).toBe('lying');
    for (let n = 0; n < Math.ceil(CFG.REPICK / DT) + 1; n++) stepSackRace(s, at, STARTS, POSTS, DT, CFG);
    expect(k.where).toBe('carried');
  });
  it('a runner at the quay gets away with it; only a runner can', () => {
    const s = running();
    const k = s.sacks[0]!;
    expect(escaped(s, k).map((e) => e.kind)).toEqual(['lost']);
    expect(s.lost).toBe(1);
    expect(escaped(s, k)).toEqual([]);
    expect(s.lost).toBe(1);
  });
});

describe('the sacks: the end', () => {
  it('is over once every run has started and every sack is declared or got away', () => {
    const s = newSackRace(CFG);
    expect(sackRaceDone(s, CFG)).toBe(false);
    for (let n = 0; n < CFG.RUNS; n++) {
      until(s, FAR, () => s.started > n);
      const k = s.sacks[n]!;
      if (n % 2) escaped(s, k);
      else {
        stepSackRace(s, { x: k.x, y: k.y }, STARTS, POSTS, DT, CFG);
        const post = POSTS[0]!;
        stepSackRace(s, post, STARTS, POSTS, DT, CFG);
      }
      if (n < CFG.RUNS - 1) expect(sackRaceDone(s, CFG)).toBe(false);
    }
    expect(sackRaceDone(s, CFG)).toBe(true);
    expect(s.declared + s.lost).toBe(CFG.RUNS);
    expect(oathKept(s, CFG)).toBe(s.declared >= CFG.GOOD);
  });
  it('a sack lying in the street keeps it going', () => {
    const s = newSackRace(CFG);
    for (let n = 0; n < CFG.RUNS; n++) {
      until(s, FAR, () => s.started > n);
      escaped(s, s.sacks[n]!);
    }
    expect(sackRaceDone(s, CFG)).toBe(true);
    s.sacks[0]!.where = 'lying';
    expect(sackRaceDone(s, CFG)).toBe(false);
  });
  it('the quota can be met: GOOD of RUNS', () => {
    expect(CFG.GOOD).toBeLessThanOrEqual(CFG.RUNS);
    expect(CFG.GOOD).toBeGreaterThan(CFG.RUNS / 2);
  });
});

describe('the sacks: the autopilot', () => {
  const ahead = (k: { x: number; y: number }) => ({ x: k.x + 1, y: k.y });
  it('carrying: to the nearest post, walking', () => {
    const s = newSackRace(CFG);
    s.sacks.push({ run: 0, path: 0, where: 'carried', x: 5, y: 5, sprintLeft: 0, sprinted: false });
    expect(pilotAim(s, { x: 5, y: 5 }, POSTS, ahead, 99, CFG)).toEqual({ target: POSTS[0], act: false, run: false });
  });
  it('a sack lying: to it; a runner in range: ahead of him, barking when in reach; out of range: nothing', () => {
    const s = newSackRace(CFG);
    s.sacks.push({ run: 0, path: 0, where: 'running', x: 10, y: 0, sprintLeft: 0, sprinted: false });
    expect(pilotAim(s, { x: 30, y: 0 }, POSTS, ahead, 10, CFG)).toBeNull();
    expect(pilotAim(s, { x: 15, y: 0 }, POSTS, ahead, 10, CFG)).toEqual({ target: { x: 11, y: 0 }, act: false, run: true });
    expect(pilotAim(s, { x: 12, y: 0 }, POSTS, ahead, 10, CFG)?.act).toBe(true);
    s.sacks.push({ run: 1, path: 1, where: 'lying', x: 20, y: 0, sprintLeft: 0, sprinted: false });
    expect(pilotAim(s, { x: 15, y: 0 }, POSTS, ahead, 10, CFG)?.target).toEqual({ x: 20, y: 0 });
  });
});
