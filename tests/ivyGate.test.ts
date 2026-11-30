import { describe, expect, it } from 'vitest';
import { STORY } from '../src/config';
import { LEVEL_1 } from '../src/content/levels/level1';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { SPRITES } from '../src/core/assets/manifest';
import { drawIvyGate } from '../src/core/assets/placeholders/storyArt';
import type { PixelBuffer } from '../src/core/assets/pixelBuffer';
import { compareDepth, type Sortable } from '../src/core/math/depth';
import { TH, TW } from '../src/core/math/projection';
import { alphaOf } from '../src/core/util/color';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

/** 1.1's ivy gate over the hedge gap (content/campaign/chapters/ch1.ts, STORY.IVY_GATE). */
const G = STORY.IVY_GATE;
const def = SPRITES.ivyGate;
const opaque = (pb: PixelBuffer, x0: number, x1: number, y0: number, y1: number) => {
  let n = 0;
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (alphaOf(pb.get(x, y)) > 0) n++;
  return n;
};

describe('the ivy gate (1.1)', () => {
  const back = drawIvyGate(LEVEL_1.palette, 0);
  const front = drawIvyGate(LEVEL_1.palette, 1);
  // Where the posts stand in the sprite: POST tiles from the gap's centre along the hedge.
  const ox = Math.round(G.POST * (TW / 2));
  const oy = Math.round(G.POST * (TH / 2));

  it('is drawn at the size the manifest gives, two pieces', () => {
    expect(def.variants).toBe(2);
    for (const pb of [back, front]) expect([pb.w, pb.h]).toEqual([def.w, def.h]);
  });

  it('the back piece is the back post alone; the front piece its post and the arch over the gap', () => {
    // The back post stands up-left of the anchor, the front one down-right.
    expect(opaque(back, def.anchorX - ox - 1, def.anchorX - ox + 1, def.anchorY - oy - 20, def.anchorY - oy)).toBeGreaterThan(40);
    expect(opaque(back, def.anchorX + 2, def.w - 1, 0, def.h - 1)).toBe(0);
    expect(opaque(front, def.anchorX + ox - 1, def.anchorX + ox + 1, def.anchorY + oy - 20, def.anchorY + oy)).toBeGreaterThan(40);
    // The arch spans the gap above its centre.
    expect(opaque(front, def.anchorX - 1, def.anchorX + 1, 0, def.anchorY - 30)).toBeGreaterThan(10);
  });

  it('leaves the passage open: nothing hangs over the middle of the gap down to his eyes', () => {
    // Zampanò's eyes are 21 px over his feet at most (HEAD_FITS): the hanging ivy may brush the
    // top of his head, no lower. The posts and their ivy stay at the sides.
    for (const pb of [back, front]) expect(opaque(pb, def.anchorX - 2, def.anchorX + 2, def.anchorY - 26, def.anchorY)).toBe(0);
  });

  it('stands on the hedge either side of the gap, which stays walkable (neither piece is solid)', () => {
    const m = STORY_MAPS.neighborhood;
    const level = parseAsciiMap(m.rows, { base: m.base, requireExit: false });
    const map = new GameMap(level);
    const gap = level.markers['6']!;
    expect(map.isWalkable(gap.i, gap.j)).toBe(true);
    for (const i of [gap.i - 1, gap.i + 1]) expect(map.isWalkable(i, gap.j)).toBe(false);
    // The posts' feet are inside the hedge tiles beside the gap.
    expect(G.POST).toBeGreaterThan(0.5);
    expect(G.POST).toBeLessThan(1.5);
  });

  it('sorts so he passes in front of the back post and under the arch', () => {
    const at = (gx: number, gy: number, depthBias = 0, id = 0): Sortable => ({ gx, gy, depthBias, id });
    const backPiece = at(12.5, 6.5, -G.POST, 1);
    const frontPiece = at(12.5, 6.5, G.POST, 2);
    const dog = (gy: number) => at(12.5, gy, 0, 3);
    // Coming up the lane: in front of the whole gate.
    for (const gy of [7.9, 7.6, 7.2]) {
      expect(compareDepth(dog(gy), backPiece)).toBeGreaterThan(0);
      expect(compareDepth(dog(gy), frontPiece)).toBeGreaterThan(0);
    }
    // In the gap: between the posts, the arch drawn over him.
    for (const gy of [7, 6.8, 6.5, 6.2]) {
      expect(compareDepth(dog(gy), backPiece)).toBeGreaterThan(0);
      expect(compareDepth(dog(gy), frontPiece)).toBeLessThan(0);
    }
    // Through it, on the lane beyond: behind it all.
    expect(compareDepth(dog(5.6), backPiece)).toBeLessThan(0);
  });
});
