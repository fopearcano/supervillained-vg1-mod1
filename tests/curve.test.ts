import { describe, expect, it } from 'vitest';
import { FLAT_CURVE, curveDrop, curveFor, curveReach, isFlat, unbendY, type Curve } from '../src/core/math/curve';

const SHAPE = { RADIUS_X: 520, RADIUS_Y: 2600 };
const TILT = 0.866;

describe('curved world', () => {
  it('the flat curve changes nothing', () => {
    expect(isFlat(FLAT_CURVE)).toBe(true);
    expect(curveDrop(FLAT_CURVE, 100, -180)).toBe(0);
    expect(unbendY(FLAT_CURVE, 100, -180)).toBe(-180);
    expect(curveReach(FLAT_CURVE, 216, 400)).toBe(0);
  });

  it('is flat at the centre and sinks faster towards the edges', () => {
    const c = curveFor(SHAPE, TILT, 0.8, 216, 400);
    expect(curveDrop(c, 0, 0)).toBe(0);
    const d1 = curveDrop(c, 0, -50);
    const d2 = curveDrop(c, 0, -100);
    const d3 = curveDrop(c, 0, -150);
    expect(d1).toBeGreaterThan(0);
    // Quadratic: each step down from the centre sinks more than the one before.
    expect(d3 - d2).toBeGreaterThan(d2 - d1);
    expect(curveDrop(c, 108, 0)).toBeGreaterThan(curveDrop(c, 54, 0));
    expect(curveDrop(c, -108, 30)).toBeCloseTo(curveDrop(c, 108, 30), 9);
  });

  it('unbendY inverts the drop on the whole view', () => {
    const c = curveFor({ RADIUS_X: 300, RADIUS_Y: 1500 }, TILT, 0.8, 216, 400);
    for (let x = -108; x <= 108; x += 27) {
      for (let y = -260; y <= 200; y += 23) {
        const shown = y + curveDrop(c, x, y);
        expect(unbendY(c, x, shown)).toBeCloseTo(y, 6);
      }
    }
  });

  it('keeps the top corners of a tall view short of the horizon', () => {
    const limit = 0.8;
    for (const [w, h] of [
      [216, 400],
      [192, 457],
      [270, 435],
      [180, 640],
    ] as const) {
      const c: Curve = curveFor({ RADIUS_X: 120, RADIUS_Y: 300 }, TILT, limit, w, h);
      const reach = h / 2 + c.kx * (w / 2) ** 2;
      expect(1 - 4 * c.ky * reach).toBeGreaterThanOrEqual(1 - limit - 1e-12);
      expect(Number.isFinite(unbendY(c, w / 2, -h / 2))).toBe(true);
      expect(Number.isFinite(unbendY(c, 0, -h / 2))).toBe(true);
    }
  });

  it('what lies past the horizon stays out of view, never folds back into it', () => {
    const c = curveFor({ RADIUS_X: 280, RADIUS_Y: 1500 }, TILT, 0.8, 216, 400);
    let last = Infinity;
    for (let y = 0; y >= -6000; y -= 50) {
      const shown = y + curveDrop(c, 0, y);
      // Further up the stage is always further up the screen...
      expect(shown).toBeLessThanOrEqual(last + 1e-9);
      last = shown;
    }
    // ...and the far stage is above the view's top edge.
    expect(-6000 + curveDrop(c, 0, -6000)).toBeLessThan(-200);
  });

  it('above the horizon there is nothing', () => {
    const c: Curve = { kx: 0, ky: 0.01 };
    expect(Number.isNaN(unbendY(c, 0, -40))).toBe(true);
  });

  it('reach says how far above the view the top corners pull the ground from', () => {
    const w = 216;
    const h = 400;
    const c = curveFor(SHAPE, TILT, 0.8, w, h);
    const reach = curveReach(c, w, h);
    expect(reach).toBeGreaterThan(0);
    // What the top corner shows was drawn within `reach` px above the view: the ground drawn
    // `reach` px above it is shown at (or above) the top edge.
    const y = -h / 2 - reach;
    expect(y + curveDrop(c, w / 2, y)).toBeLessThanOrEqual(-h / 2 + 1e-9);
    // The top corners pull from further than the middle of the top edge.
    expect(reach).toBeGreaterThanOrEqual(-unbendY(c, 0, -h / 2) - h / 2);
  });
});
