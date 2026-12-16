/**
 * computeViewport's fixtures (godot/src/core/app/display.gd; godot/tests/unit/test_core.gd), computed in the harness's
 * Chromium with src/core/app/display.ts. Only floor, Math.round, Math.max and + - * / make these results: every field
 * is exact (check_bits).
 * - `grid`: [cssW, cssH, dpr, landscape, width, height, scale, cssLeft, cssTop, cssWidth, cssHeight] over window sizes
 *   (phones upright and sideways, tablets, desktop windows, tiny windows, the 400 x 860 and 860 x 400 screenshot
 *   windows, the sizes around the floors 192 and 198 and the MAX_WIDTH 270 gaps, fractional CSS sizes, random sizes),
 *   each at the pixel ratios 1, 1.5, 2, 2.625, 2.75, 3 and 3.5, LANDSCAPE off and on.
 */
import { computeViewport } from '../../../src/core/app/display';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'src/core/app/display.ts';
const DPRS = [1, 1.5, 2, 2.625, 2.75, 3, 3.5];

function sizes(): [number, number][] {
  const out: [number, number][] = [];
  const both = (w: number, h: number) => {
    out.push([w, h]);
    if (w !== h) out.push([h, w]);
  };
  // Phones (upright; each also sideways).
  for (const [w, h] of [
    [360, 800], [412, 915], [390, 844], [393, 873], [375, 667], [320, 568], [320, 640], [414, 896], [430, 932],
    [360, 740], [384, 854], [384, 640], [411, 731], [412, 892], [428, 926], [360, 780], [393, 852], [400, 860],
  ] as const) both(w, h);
  // Tablets and desktop windows.
  for (const [w, h] of [
    [768, 1024], [800, 1280], [820, 1180], [1024, 1366], [600, 960], [601, 962], [834, 1194], [1280, 720], [1920, 1080],
    [1366, 768], [1440, 900], [2560, 1440], [1024, 768], [1280, 800], [3840, 2160], [1600, 1200], [960, 600],
  ] as const) both(w, h);
  // Tiny and odd windows.
  for (const [w, h] of [
    [0, 0], [1, 1], [10, 10], [100, 50], [150, 300], [191, 400], [192, 400], [199, 430], [200, 200], [270, 540], [300, 300],
  ] as const) both(w, h);
  // Around the floors (192 upright, 198 sideways) and the MAX_WIDTH gaps (a usable width of 271-383 or 542-575).
  for (let w = 186; w <= 204; w++) both(w, w * 2);
  for (let w = 264; w <= 278; w++) both(w, w * 2);
  for (let w = 378; w <= 390; w++) both(w, w * 2);
  for (let w = 536; w <= 580; w += 2) both(w, w * 2);
  for (let w = 186; w <= 204; w += 3) both(w, Math.ceil(w / 0.62));
  // Fractional CSS sizes (a page zoomed, a pixel ratio that does not divide).
  for (const [w, h] of [[412.5, 915.3], [392.72727272727275, 850.9090909090909], [359.9, 799.9], [853.3333333333334, 411.4285714285714]] as const) both(w, h);
  // Random windows.
  const r = inputs(42);
  for (let k = 0; k < 80; k++) {
    const w = 1 + Math.floor(r() * 2600);
    const h = 1 + Math.floor(r() * 2600);
    out.push(k % 4 === 0 ? [w + r(), h + r()] : [w, h]);
  }
  return out;
}

function grid(): unknown[] {
  const out: unknown[] = [];
  for (const [w, h] of sizes()) {
    for (const dpr of DPRS) {
      for (const landscape of [false, true]) {
        const v = computeViewport(w, h, dpr, landscape);
        out.push([d(w), d(h), d(dpr), landscape, d(v.width), d(v.height), d(v.scale), d(v.cssLeft), d(v.cssTop), d(v.cssWidth), d(v.cssHeight)]);
      }
    }
  }
  return out;
}

export function dump(): Fixture[] {
  return [fixture('viewport', 'grid', SRC, grid())];
}
