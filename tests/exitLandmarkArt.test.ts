import { describe, expect, it } from 'vitest';
import {
  EXIT_LANDMARK_FRAME,
  EXIT_LANDMARK_STYLES,
  EXIT_LANDMARK_VARIANTS,
  drawCityGate,
  drawExitLandmark,
  drawGardenWicket,
  exitLandmarkVariant,
  exitLandmarkVariantInfo,
  type ExitLandmarkOrientation,
  type ExitLandmarkPart,
} from '../src/core/assets/environmentLandmarks';
import { alphaOf } from '../src/core/util/color';
import { LEVEL_1 } from '../src/content/levels/level1';

const orientations: readonly ExitLandmarkOrientation[] = ['NE', 'NW'];
const parts: readonly ExitLandmarkPart[] = ['back', 'front'];

describe('semantic exit landmark art', () => {
  it('has a stable, complete style/orientation/piece variant contract', () => {
    const variants: number[] = [];
    for (const style of EXIT_LANDMARK_STYLES) {
      for (const orientation of orientations) {
        for (const part of parts) {
          const variant = exitLandmarkVariant(style, orientation, part);
          variants.push(variant);
          expect(exitLandmarkVariantInfo(variant)).toEqual({ style, orientation, part });
        }
      }
    }
    expect(new Set(variants).size).toBe(EXIT_LANDMARK_VARIANTS);
    expect([...variants].sort((a, b) => a - b)).toEqual([...Array(EXIT_LANDMARK_VARIANTS).keys()]);
  });

  it('draws every variant at the manifest geometry with visible, distinct pieces', () => {
    for (const style of EXIT_LANDMARK_STYLES) {
      for (const orientation of orientations) {
        const back = drawExitLandmark(LEVEL_1.palette, exitLandmarkVariant(style, orientation, 'back'));
        const front = drawExitLandmark(LEVEL_1.palette, exitLandmarkVariant(style, orientation, 'front'));
        for (const [part, image] of [['back', back], ['front', front]] as const) {
          expect([image.w, image.h], `${style}/${orientation}/${part}`).toEqual([EXIT_LANDMARK_FRAME.w, EXIT_LANDMARK_FRAME.h]);
          expect([...image.data].filter((pixel) => alphaOf(pixel) > 0).length, `${style}/${orientation}/${part}`).toBeGreaterThan(20);
        }
        expect(back.data).not.toEqual(front.data);
      }
    }
  });

  it('keeps the feet of the central walk-through passage visually open', () => {
    for (const style of EXIT_LANDMARK_STYLES) {
      for (const orientation of orientations) {
        const images = parts.map((part) => drawExitLandmark(LEVEL_1.palette, exitLandmarkVariant(style, orientation, part)));
        let opaque = 0;
        let samples = 0;
        for (let y = EXIT_LANDMARK_FRAME.anchorY - 9; y <= EXIT_LANDMARK_FRAME.anchorY + 2; y++) {
          for (let x = EXIT_LANDMARK_FRAME.anchorX - 4; x <= EXIT_LANDMARK_FRAME.anchorX + 4; x++) {
            samples++;
            if (images.some((image) => alphaOf(image.get(x, y)) > 0)) opaque++;
          }
        }
        // Gangplank boards or dream fragments may touch the ground, but never close the passage.
        expect(opaque, `${style}/${orientation}`).toBeLessThan(samples * 0.45);
      }
    }
  });

  it('draws nothing of the front piece over the feet of someone standing in the passage', () => {
    // The front piece sorts in front of whoever stands at the goal: ground art there (planks,
    // rubble) belongs to the back piece, drawn under him.
    for (const style of EXIT_LANDMARK_STYLES) {
      for (const orientation of orientations) {
        const front = drawExitLandmark(LEVEL_1.palette, exitLandmarkVariant(style, orientation, 'front'));
        let opaque = 0;
        for (let y = EXIT_LANDMARK_FRAME.anchorY - 4; y <= EXIT_LANDMARK_FRAME.anchorY + 2; y++) {
          for (let x = EXIT_LANDMARK_FRAME.anchorX - 3; x <= EXIT_LANDMARK_FRAME.anchorX + 3; x++) {
            if (alphaOf(front.get(x, y)) > 0) opaque++;
          }
        }
        expect(opaque, `${style}/${orientation}`).toBe(0);
      }
    }
  });

  it('paints map gates at the same native size and leaves transparent gaps between wicket bars', () => {
    const city = drawCityGate(LEVEL_1.palette);
    const wicket = drawGardenWicket(LEVEL_1.palette);
    expect([city.w, city.h]).toEqual([64, 66]);
    expect([wicket.w, wicket.h]).toEqual([30, 24]);
    for (const gap of [10, 14, 19]) {
      expect(alphaOf(wicket.get(gap, 13)), `space beside bar at ${gap}`).toBe(0);
    }
  });
});
