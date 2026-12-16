/**
 * The exit landmarks drawn in LEVEL_1's palette (godot/tests/unit/test_exit_landmark_art.gd: the LEVEL_1 cases of
 * tests/exitLandmarkArt.test.ts), computed in the harness's Chromium with src/core/assets/environmentLandmarks.ts. The
 * port does not draw them (they are baked, `npm run godot:bake`, in the palettes the game builds: a bank's Green Zone
 * palette, not LEVEL_1.palette itself), so the fixture holds what the TS test measures on LEVEL_1.palette's drawings
 * and each drawing's alpha, which Godot compares with the baked drawings':
 * - `level1`: { variants: per variant v (0 .. EXIT_LANDMARK_VARIANTS - 1) [v, w, h, opaque pixels (alpha > 0), the
 *   FNV-1a of its alpha bytes row by row], passage: per style and orientation (styles in order, NE then NW) [style,
 *   orientation, opaque, samples] (the feet of the walk-through passage: either piece opaque, anchorY - 9 .. anchorY + 2
 *   by anchorX - 4 .. anchorX + 4), feet: the same [style, orientation, opaque] for the front piece over anchorY - 4 ..
 *   anchorY + 2 by anchorX - 3 .. anchorX + 3, distinct: per style and orientation whether back and front differ,
 *   gate and wicket: drawCityGate and drawGardenWicket [w, h, opaque, alpha hash], gaps: the wicket's alpha at (10, 13),
 *   (14, 13) and (19, 13) }.
 */
import { LEVEL_1 } from '../../../src/content/levels/level1';
import {
  EXIT_LANDMARK_FRAME,
  EXIT_LANDMARK_STYLES,
  EXIT_LANDMARK_VARIANTS,
  drawCityGate,
  drawExitLandmark,
  drawGardenWicket,
  exitLandmarkVariant,
  type ExitLandmarkOrientation,
} from '../../../src/core/assets/environmentLandmarks';
import type { PixelBuffer } from '../../../src/core/assets/pixelBuffer';
import { alphaOf } from '../../../src/core/util/color';
import { fixture, fnv1a, type Fixture } from './_lib';

const ORIENTATIONS: readonly ExitLandmarkOrientation[] = ['NE', 'NW'];

function shape(pb: PixelBuffer): [number, number, number, number] {
  const alpha = new Uint8Array(pb.w * pb.h);
  let opaque = 0;
  for (let k = 0; k < alpha.length; k++) {
    alpha[k] = alphaOf(pb.data[k]!);
    if (alpha[k]! > 0) opaque++;
  }
  return [pb.w, pb.h, opaque, fnv1a(alpha)];
}

export function dump(): Fixture[] {
  const pal = LEVEL_1.palette;
  const F = EXIT_LANDMARK_FRAME;
  const variants: unknown[] = [];
  for (let v = 0; v < EXIT_LANDMARK_VARIANTS; v++) variants.push([v, ...shape(drawExitLandmark(pal, v))]);
  const passage: unknown[] = [];
  const feet: unknown[] = [];
  const distinct: unknown[] = [];
  for (const style of EXIT_LANDMARK_STYLES) {
    for (const orientation of ORIENTATIONS) {
      const back = drawExitLandmark(pal, exitLandmarkVariant(style, orientation, 'back'));
      const front = drawExitLandmark(pal, exitLandmarkVariant(style, orientation, 'front'));
      distinct.push([style, orientation, back.data.some((p, k) => p !== front.data[k])]);
      let opaque = 0;
      let samples = 0;
      for (let y = F.anchorY - 9; y <= F.anchorY + 2; y++) {
        for (let x = F.anchorX - 4; x <= F.anchorX + 4; x++) {
          samples++;
          if ([back, front].some((image) => alphaOf(image.get(x, y)) > 0)) opaque++;
        }
      }
      passage.push([style, orientation, opaque, samples]);
      let over = 0;
      for (let y = F.anchorY - 4; y <= F.anchorY + 2; y++) {
        for (let x = F.anchorX - 3; x <= F.anchorX + 3; x++) if (alphaOf(front.get(x, y)) > 0) over++;
      }
      feet.push([style, orientation, over]);
    }
  }
  const wicketBuffer = drawGardenWicket(pal);
  return [
    fixture('exit_landmark', 'level1', 'src/core/assets/environmentLandmarks.ts', {
      variants,
      passage,
      feet,
      distinct,
      gate: shape(drawCityGate(pal)),
      wicket: shape(wicketBuffer),
      gaps: [10, 14, 19].map((x) => alphaOf(wicketBuffer.get(x, 13))),
    }),
  ];
}
