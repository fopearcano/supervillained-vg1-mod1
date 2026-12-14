import { describe, expect, it } from 'vitest';
import { compareDepth, overlapWidth, rectsOverlap, type Rect } from '../src/core/math/depth';
import { OCCLUSION, PLAYER } from '../src/config';
import { gridToScreen } from '../src/core/math/projection';
import { BUILDINGS, buildingFrame, buildingPieces, buildingProblems, footprintTiles, type BuildingDef } from '../src/systems/world/buildings';

/** Zampanò's screen box (entities/zampano.ts) and his body (PLAYER.RADIUS). */
const DOG: Rect = { x: -15, y: -32, w: 30, h: 35 };
const RADIUS = 0.26;

describe('buildings bigger than a tile', () => {
  it('cuts a drawing into a + b columns that tile it, each sorted on a whole screen pixel', () => {
    for (const def of Object.values(BUILDINGS) as BuildingDef[]) {
      const f = buildingFrame(def, def.height + 40);
      const pieces = buildingPieces(10, 20, def, f.w, f.h);
      expect(pieces).toHaveLength(def.a + def.b);
      expect(pieces[0]!.x0).toBe(0);
      expect(pieces[pieces.length - 1]!.x1).toBe(f.w);
      for (let k = 1; k < pieces.length; k++) expect(pieces[k]!.x0).toBe(pieces[k - 1]!.x1);
      const front = gridToScreen(10 + def.a, 20 + def.b);
      for (const p of pieces) {
        const s = gridToScreen(p.gx, p.gy);
        expect(Number.isInteger(s.x - front.x)).toBe(true);
        expect(Number.isInteger(s.y - front.y)).toBe(true);
        // The piece's anchor puts its pixels where the whole drawing would be.
        expect(s.x - p.anchorX + 0).toBe(front.x - f.anchorX + p.x0);
        expect(s.y - p.anchorY).toBe(front.y - f.anchorY);
      }
    }
  });

  it('draws the dog in front of a building or behind it rightly wherever that is clear', () => {
    const shapes: [number, number][] = [[1, 1], [2, 1], [1, 2], [2, 2], [3, 2], [2, 4], [4, 2], [6, 6], [7, 3]];
    for (const [a, b] of shapes) {
      const def: BuildingDef = { a, b, height: 120 };
      const i0 = 20;
      const j0 = 20;
      const f = buildingFrame(def, 180);
      const pieces = buildingPieces(i0, j0, def, f.w, f.h);
      const front = gridToScreen(i0 + a, j0 + b);
      let spots = 0;
      let wrong = 0;
      for (let gy = j0 - 3; gy <= j0 + b + 3; gy += 0.125) {
        for (let gx = i0 - 3; gx <= i0 + a + 3; gx += 0.125) {
          // Outside the footprint, with room for his body.
          if (gx > i0 - RADIUS && gx < i0 + a + RADIUS && gy > j0 - RADIUS && gy < j0 + b + RADIUS) continue;
          const s = gridToScreen(gx, gy);
          const dogRect = { x: s.x + DOG.x, y: s.y + DOG.y, w: DOG.w, h: DOG.h };
          const dog = { gx, gy, depthBias: 0, id: 1 };
          let bad = 0;
          let touching = false;
          for (const p of pieces) {
            const rect = { x: front.x - f.anchorX + p.x0, y: front.y - f.anchorY, w: p.x1 - p.x0, h: f.h };
            if (!rectsOverlap(rect, dogRect)) continue;
            // Truth, where it is clear: he is behind every part of the column's footprint (the
            // column must be drawn over him), or in front of every part (drawn under him).
            const dx0 = Math.max(-16 * a, p.x0 - 16 * a);
            const dx1 = Math.min(16 * b, p.x1 - 16 * a);
            const frontDepth = (dx: number) => i0 + a + j0 + b - Math.abs(dx) / 16;
            const backDepth = (dx: number) => {
              const t = (dx + 16 * a) / 16;
              return t < b ? i0 + j0 + b - t : i0 + j0 + t - b;
            };
            const minBack = Math.min(backDepth(dx0), backDepth(dx1), dx0 < 16 * (b - a) && dx1 > 16 * (b - a) ? i0 + j0 : Infinity);
            const maxFront = Math.max(frontDepth(dx0), frontDepth(dx1), dx0 < 0 && dx1 > 0 ? i0 + a + j0 + b : -Infinity);
            const depth = gx + gy;
            if (depth >= minBack && depth <= maxFront) continue;
            touching = true;
            const drawnOver = compareDepth({ gx: p.gx, gy: p.gy, depthBias: 0, id: 2 }, dog) > 0;
            if (drawnOver !== depth < minBack) bad += Math.min(rect.x + rect.w, dogRect.x + dogRect.w) - Math.max(rect.x, dogRect.x);
          }
          if (!touching) continue;
          spots++;
          if (bad > 0) wrong++;
        }
      }
      expect(spots, `${a}x${b}`).toBeGreaterThan(100);
      expect(wrong, `${a}x${b}: ${wrong} of ${spots} spots wrong`).toBe(0);
          }
  });

  it('does not fade a building he walks along, pressed against its faces (OCCLUSION.BUILDING_MIN_COVER)', () => {
    // World.render: a building fades whole when a column drawn after him covers enough of his width.
    const fades = (pieces: ReturnType<typeof buildingPieces>, f: { anchorX: number; anchorY: number; h: number }, front: { x: number; y: number }, gx: number, gy: number) => {
      const s = gridToScreen(gx, gy);
      const dogRect = { x: s.x + DOG.x, y: s.y + DOG.y, w: DOG.w, h: DOG.h };
      const dog = { gx, gy, depthBias: 0, id: 1 };
      return pieces.some((p) => {
        const rect = { x: front.x - f.anchorX + p.x0, y: front.y - f.anchorY, w: p.x1 - p.x0, h: f.h };
        return compareDepth({ gx: p.gx, gy: p.gy, depthBias: 0, id: 2 }, dog) > 0 && overlapWidth(rect, dogRect) >= OCCLUSION.BUILDING_MIN_COVER;
      });
    };
    for (const [a, b] of [[6, 6], [3, 2], [2, 3], [7, 3], [2, 2]] as const) {
      const def: BuildingDef = { a, b, height: 120 };
      const f = buildingFrame(def, 200);
      const pieces = buildingPieces(20, 20, def, f.w, f.h);
      const front = gridToScreen(20 + a, 20 + b);
      const r = PLAYER.RADIUS + 1e-4;
      // Along the lit (+j) face and the shaded (+i) face, as close as his body lets him.
      for (let t = -r; t <= a + r; t += 0.01) expect(fades(pieces, f, front, 20 + t, 20 + b + r), `${a}x${b} +j at ${t.toFixed(2)}`).toBe(false);
      for (let t = -r; t <= b + r; t += 0.01) expect(fades(pieces, f, front, 20 + a + r, 20 + t), `${a}x${b} +i at ${t.toFixed(2)}`).toBe(false);
      // Behind it, he is hidden: it fades.
      expect(fades(pieces, f, front, 20 + a / 2, 20 - r), `${a}x${b} behind`).toBe(true);
      expect(fades(pieces, f, front, 20 - r, 20 + b / 2), `${a}x${b} behind, the other side`).toBe(true);
    }
  });

  it('finds buildings off their walls, outside the map, unknown or overlapping', () => {
    const rows = ['%%%:', '%%%:', '::::'];
    expect(buildingProblems(rows, [{ kind: 'h21a', i: 0, j: 0 }, { kind: 'h11a', i: 2, j: 1 }])).toEqual([]);
    expect(buildingProblems(rows, [{ kind: 'h22a', i: 2, j: 0 }]).join()).toMatch(/is ':'/);
    expect(buildingProblems(rows, [{ kind: 'h22a', i: 0, j: 2 }]).join()).toMatch(/outside|is ':'/);
    expect(buildingProblems(rows, [{ kind: 'h21a', i: 0, j: 0 }, { kind: 'h11a', i: 1, j: 0 }]).join()).toMatch(/overlaps/);
    expect(buildingProblems(rows, [{ kind: 'nope' as never, i: 0, j: 0 }]).join()).toMatch(/unknown/);
    expect(footprintTiles({ kind: 'h23a', i: 4, j: 5 })).toHaveLength(6);
  });
});
