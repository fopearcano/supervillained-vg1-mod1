import { describe, expect, it } from 'vitest';
import { areaDownscale, cropRGBA } from '../src/core/util/resample';

/**
 * Reducing a painting by area (core/util/resample.ts): the flying bridge's dawn sky, 2172 x 724,
 * drawn at 387 to 1119 px wide (ui/minigames/bridgeView.ts bridgeSky, core/assets/downscale.ts).
 */

/** A w x h RGBA image from a pixel function. */
function image(w: number, h: number, px: (x: number, y: number) => [number, number, number, number]): Uint8ClampedArray {
  const d = new Uint8ClampedArray(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) d.set(px(x, y), (y * w + x) * 4);
  return d;
}
const at = (d: Uint8ClampedArray, w: number, x: number, y: number) => Array.from(d.subarray((y * w + x) * 4, (y * w + x) * 4 + 4));
const mean = (d: Uint8ClampedArray, c: number) => {
  let s = 0;
  for (let k = c; k < d.length; k += 4) s += d[k]!;
  return s / (d.length / 4);
};

describe('areaDownscale', () => {
  it('keeps a flat colour flat, at the sky’s own sizes', () => {
    // 2172 x 724 to 807 x 269 (216 x 464 upright) and to 387 x 129 (320 x 198 sideways).
    const src = image(2172, 724, () => [93, 120, 171, 255]);
    for (const [dw, dh] of [
      [807, 269],
      [387, 129],
    ]) {
      const out = areaDownscale(src, 2172, 724, dw!, dh!);
      expect(out.length).toBe(dw! * dh! * 4);
      let off = 0;
      for (let k = 0; k < out.length; k += 4) if (out[k] !== 93 || out[k + 1] !== 120 || out[k + 2] !== 171 || out[k + 3] !== 255) off++;
      expect(off, `${dw} x ${dh}`).toBe(0);
    }
  });

  it('averages: a checker of 0 and 255 halved is 128 everywhere; a non-integer ratio keeps the mean', () => {
    const checker = image(8, 6, (x, y) => ((x + y) & 1 ? [255, 255, 255, 255] : [0, 0, 0, 255]));
    const half = areaDownscale(checker, 8, 6, 4, 3);
    for (let k = 0; k < half.length; k += 4) expect(Array.from(half.subarray(k, k + 4))).toEqual([128, 128, 128, 255]);
    // 17 x 5 to 7 x 3: every source pixel counts as much as any other.
    const ramp = image(17, 5, (x, y) => [(x * 13 + y * 41) % 256, (x * 7) % 256, (y * 50) % 256, 255]);
    const small = areaDownscale(ramp, 17, 5, 7, 3);
    for (const c of [0, 1, 2]) expect(Math.abs(mean(small, c) - mean(ramp, c))).toBeLessThan(0.5);
  });

  it('a window gives exactly the whole result’s pixels there', () => {
    const src = image(97, 31, (x, y) => [(x * 29 + y * 3) % 256, (x * y) % 256, (x + 5 * y) % 256, 255]);
    const whole = areaDownscale(src, 97, 31, 40, 13);
    const win = { x: 11, y: 4, w: 17, h: 7 };
    const part = areaDownscale(src, 97, 31, 40, 13, win);
    expect(part.length).toBe(win.w * win.h * 4);
    for (let y = 0; y < win.h; y++) for (let x = 0; x < win.w; x++) expect(at(part, win.w, x, y)).toEqual(at(whole, 40, win.x + x, win.y + y));
    expect(() => areaDownscale(src, 97, 31, 40, 13, { x: 30, y: 0, w: 11, h: 13 })).toThrow(RangeError);
  });

  it('weighs colour by alpha: a transparent pixel lends nothing of its colour', () => {
    const src = image(2, 1, (x) => (x === 0 ? [255, 0, 0, 255] : [0, 255, 0, 0]));
    expect(Array.from(areaDownscale(src, 2, 1, 1, 1))).toEqual([255, 0, 0, 128]);
  });

  it('enlarging repeats pixels (nearest)', () => {
    const src = image(2, 2, (x, y) => [x * 200, y * 200, 50, 255]);
    const big = areaDownscale(src, 2, 2, 4, 4);
    for (let y = 0; y < 4; y++) for (let x = 0; x < 4; x++) expect(at(big, 4, x, y)).toEqual([(x >> 1) * 200, (y >> 1) * 200, 50, 255]);
  });
});

describe('cropRGBA', () => {
  it("cuts a window out as its own image, row by row (the tug's plain run, before it is reduced)", () => {
    const src = image(9, 5, (x, y) => [x * 20, y * 40, x + y, 255]);
    const win = { x: 3, y: 1, w: 4, h: 3 };
    const part = cropRGBA(src, 9, win);
    expect(part.length).toBe(4 * 3 * 4);
    for (let y = 0; y < win.h; y++) for (let x = 0; x < win.w; x++) expect(at(part, win.w, x, y)).toEqual(at(src, 9, win.x + x, win.y + y));
    expect(Array.from(cropRGBA(src, 9, { x: 0, y: 0, w: 9, h: 5 }))).toEqual(Array.from(src));
    expect(() => cropRGBA(src, 9, { x: 6, y: 0, w: 4, h: 1 })).toThrow(RangeError);
    expect(() => cropRGBA(src, 9, { x: 0, y: 3, w: 1, h: 3 })).toThrow(RangeError);
  });
});
