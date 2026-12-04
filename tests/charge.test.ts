import { describe, expect, it } from 'vitest';
import { STORY } from '../src/config';
import { callSpeed, drawRein, herdPull, lineCheck, nerveStep, outOfStep } from '../src/systems/story/charge';

/** 7.3, the charge: they ride north up the plain (screen up-right is -y in the grid). */
const NORTH = { x: 0, y: -1 };
const R = STORY.CHARGE;

describe('the charge: the line', () => {
  const pierre = { x: 10, y: 40 };
  it('is level beside him, across the way, inside the band', () => {
    const c = lineCheck({ x: 11.2, y: 40.3 }, pierre, NORTH, R.BAND, R.SIDE);
    expect(c.level).toBe(true);
    expect(c.ahead).toBeCloseTo(-0.3);
    expect(c.across).toBeCloseTo(1.2);
    expect(outOfStep(c, R.BAND)).toBeNull();
  });
  it('tells ahead, behind and aside apart', () => {
    expect(outOfStep(lineCheck({ x: 11, y: 37 }, pierre, NORTH, R.BAND, R.SIDE), R.BAND)).toBe('ahead');
    expect(outOfStep(lineCheck({ x: 11, y: 44 }, pierre, NORTH, R.BAND, R.SIDE), R.BAND)).toBe('behind');
    expect(outOfStep(lineCheck({ x: 15, y: 40 }, pierre, NORTH, R.BAND, R.SIDE), R.BAND)).toBe('aside');
  });
  it('measures across without a side (left and right alike)', () => {
    const l = lineCheck({ x: 8, y: 40 }, pierre, NORTH, R.BAND, R.SIDE);
    const r = lineCheck({ x: 12, y: 40 }, pierre, NORTH, R.BAND, R.SIDE);
    expect(l.across).toBeCloseTo(r.across);
  });
});

describe('the charge: his nerve', () => {
  it('fills while level and drains out of step, in 0..1', () => {
    expect(nerveStep(0.5, true, 5, R.REACT, R.GAIN, R.LOSE, 1)).toBeCloseTo(0.5 + R.GAIN);
    expect(nerveStep(0.5, false, 5, R.REACT, R.GAIN, R.LOSE, 1)).toBeCloseTo(0.5 - R.LOSE);
    expect(nerveStep(0.99, true, 5, R.REACT, R.GAIN, R.LOSE, 1)).toBe(1);
    expect(nerveStep(0.01, false, 5, R.REACT, R.GAIN, R.LOSE, 1)).toBe(0);
  });
  it('loses nothing just after a call (he hears it, then answers)', () => {
    expect(nerveStep(0.5, false, R.REACT / 2, R.REACT, R.GAIN, R.LOSE, 0.5)).toBe(0.5);
    expect(nerveStep(0.5, true, R.REACT / 2, R.REACT, R.GAIN, R.LOSE, 0.5)).toBeGreaterThan(0.5);
  });
  it('a full nerve lasts a few seconds out of step, not one', () => {
    let n = 1;
    let t = 0;
    while (n > 0 && t < 60) {
      n = nerveStep(n, false, 99, R.REACT, R.GAIN, R.LOSE, 1 / 60);
      t += 1 / 60;
    }
    expect(t).toBeGreaterThan(3);
  });
});

describe('the charge: the calls and the herd', () => {
  it('rides at a walk, at full speed, and stands for hold and halt', () => {
    expect(callSpeed('walk', R.WALK, R.GALLOP)).toBe(R.WALK);
    expect(callSpeed('gallop', R.WALK, R.GALLOP)).toBe(R.GALLOP);
    expect(callSpeed('hold', R.WALK, R.GALLOP)).toBe(0);
    expect(callSpeed('halt', R.WALK, R.GALLOP)).toBe(0);
    expect(R.GALLOP).toBeGreaterThan(R.WALK);
  });
  it('pulls toward the camp at its strength, swaying, and not at the camp itself', () => {
    const camp = { x: 10, y: 62 };
    const me = { x: 10, y: 50 };
    const v = herdPull(me, camp, R.HERD, 0);
    expect(v.x).toBeCloseTo(0);
    expect(v.y).toBeCloseTo(R.HERD);
    const swayed = herdPull(me, camp, R.HERD, 0.7);
    expect(swayed.y).toBeCloseTo(R.HERD);
    expect(Math.abs(swayed.x)).toBeGreaterThan(0.1);
    expect(herdPull(camp, camp, R.HERD, 1)).toEqual({ x: 0, y: 0 });
    expect(herdPull(me, camp, 0, 1)).toEqual({ x: 0, y: 0 });
  });
  it('the herd pulls less than he can ride against it', () => {
    // Mounted, he walks at PLAYER.WALK_SPEED * CHARGE.MOUNT: more than the full pull.
    expect(R.HERD).toBeLessThan(4.4 * R.MOUNT);
  });
  it('Pierre draws rein before the hillock, never to a stop', () => {
    expect(drawRein(10, R.DRAW, R.FLOOR)).toBe(1);
    expect(drawRein(R.DRAW / 2, R.DRAW, R.FLOOR)).toBeCloseTo(0.5);
    expect(drawRein(0, R.DRAW, R.FLOOR)).toBe(R.FLOOR);
  });
  it('mounted, he can keep up with the gallop, running', () => {
    // RUN_SPEED 7.5 under the walk's speed factor.
    expect(7.5 * R.MOUNT).toBeGreaterThan(R.GALLOP);
    expect(4.4 * R.MOUNT).toBeGreaterThan(R.WALK);
  });
});
