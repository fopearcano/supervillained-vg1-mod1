import { describe, expect, it } from 'vitest';
import {
  EXIT_LANDMARK_DEPTH_BIAS,
  EXIT_LANDMARK_FRAME,
  drawExitLandmark,
  exitLandmarkVariant,
} from '../src/core/assets/environmentLandmarks';
import { LEVEL_1 } from '../src/content/levels/level1';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { compareDepth, type Sortable } from '../src/core/math/depth';
import { alphaOf } from '../src/core/util/color';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

const opaque = (data: Uint32Array) => [...data].filter((pixel) => alphaOf(pixel) > 0).length;

describe('the final ivy landmark at the end of 1.1', () => {
  it('uses the shared final-art geometry as two visible, distinct pieces', () => {
    const back = drawExitLandmark(LEVEL_1.palette, exitLandmarkVariant('ivy', 'NE', 'back'));
    const front = drawExitLandmark(LEVEL_1.palette, exitLandmarkVariant('ivy', 'NE', 'front'));
    expect([back.w, back.h]).toEqual([EXIT_LANDMARK_FRAME.w, EXIT_LANDMARK_FRAME.h]);
    expect([front.w, front.h]).toEqual([EXIT_LANDMARK_FRAME.w, EXIT_LANDMARK_FRAME.h]);
    expect(opaque(back.data)).toBeGreaterThan(50);
    expect(opaque(front.data)).toBeGreaterThan(100);
    expect(back.data).not.toEqual(front.data);
  });

  it('leaves the passage open: nothing hangs over the middle of the gap down to his eyes', () => {
    // Zampanò's eyes are 21 px over his feet at most (HEAD_FITS): the ivy may brush the top of his
    // head, no lower. The posts and their ivy stay at the sides.
    const { anchorX, anchorY } = EXIT_LANDMARK_FRAME;
    for (const part of ['back', 'front'] as const) {
      const pb = drawExitLandmark(LEVEL_1.palette, exitLandmarkVariant('ivy', 'NE', part));
      let n = 0;
      for (let y = anchorY - 26; y <= anchorY; y++) for (let x = anchorX - 2; x <= anchorX + 2; x++) if (alphaOf(pb.get(x, y)) > 0) n++;
      expect(n, part).toBe(0);
    }
  });

  it('leaves the scripted hedge gap walkable because the art never enters map collision', () => {
    const m = STORY_MAPS.neighborhood;
    const level = parseAsciiMap(m.rows, { base: m.base, requireExit: false });
    const map = new GameMap(level);
    const gap = level.markers['6']!;
    expect(map.isWalkable(gap.i, gap.j)).toBe(true);
    for (const i of [gap.i - 1, gap.i + 1]) expect(map.isWalkable(i, gap.j)).toBe(false);
    expect(map.propAt(gap.i, gap.j)).toBeNull();
  });

  it('sorts the player between the back and front pieces while crossing', () => {
    const at = (gx: number, gy: number, depthBias = 0, id = 0): Sortable => ({ gx, gy, depthBias, id });
    const back = at(12.5, 6.5, -EXIT_LANDMARK_DEPTH_BIAS, 1);
    const front = at(12.5, 6.5, EXIT_LANDMARK_DEPTH_BIAS, 2);
    const dog = (gy: number) => at(12.5, gy, 0, 3);
    expect(compareDepth(dog(7.5), back)).toBeGreaterThan(0);
    expect(compareDepth(dog(6.5), back)).toBeGreaterThan(0);
    expect(compareDepth(dog(6.5), front)).toBeLessThan(0);
    expect(compareDepth(dog(5.5), front)).toBeLessThan(0);
  });
});
