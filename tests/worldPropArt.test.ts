import { describe, expect, it } from 'vitest';
import { SPRITES, type SpriteDef } from '../src/core/assets/manifest';
import { decodePng } from './pngPixels';

const strips = (Object.values(SPRITES) as SpriteDef[]).filter((def) => def.file?.startsWith('sprites/world-props/'));

describe('delivered world props', () => {
  it('use the manifest cell sizes and contain artwork in every variant', () => {
    expect(strips.length).toBeGreaterThanOrEqual(33);
    for (const { key, file, w, h, variants } of strips) {
      const sheet = decodePng(file!);
      expect([sheet.w, sheet.h], key).toEqual([w * variants, h]);
      for (let frame = 0; frame < variants; frame++) {
        let visible = 0;
        for (let y = 0; y < h; y++) {
          for (let x = 0; x < w; x++) {
            if (sheet.rgba[(y * sheet.w + frame * w + x) * 4 + 3]! > 0) visible++;
          }
        }
        expect(visible, `${key} frame ${frame}`).toBeGreaterThan(0);
        expect(visible, `${key} frame ${frame}`).toBeLessThan(w * h);
      }
    }
  });
});
