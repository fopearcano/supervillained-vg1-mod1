import { describe, expect, it } from 'vitest';
import { gridToScreen } from '../src/core/math/projection';
import { hash2 } from '../src/core/util/rng';
import { APRON_GALLEY_GAP, apronDecor, apronGround, tilesInRect } from '../src/systems/world/apron';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';
import { Ground } from '../src/systems/world/tiles';

// Walls behind (row 0), forest on the left and the front row, the sea on the right, open floor
// at the bottom right corner (a room's edge left open).
const level = parseAsciiMap(
  [
    '%%%%%%~~',
    '#.....~~',
    '#..S..~~',
    '#......_',
    '######__',
  ],
  { base: '.', requireExit: false },
);
const map = new GameMap(level);

describe('apron', () => {
  it('continues a solid edge outwards', () => {
    expect(apronGround(level, 3, -1, Ground.Forest)).toBe(Ground.Wall);
    expect(apronGround(level, 3, -9, Ground.Forest)).toBe(Ground.Wall);
    expect(apronGround(level, -1, 2, Ground.Wall)).toBe(Ground.Forest);
    expect(apronGround(level, 9, 1, Ground.Forest)).toBe(Ground.Deep);
    expect(apronGround(level, 2, 7, Ground.Wall)).toBe(Ground.Forest);
  });

  it('takes the corner tile beyond a corner', () => {
    expect(apronGround(level, -3, -3, Ground.Deep)).toBe(Ground.Wall);
    expect(apronGround(level, 12, -2, Ground.Forest)).toBe(Ground.Deep);
  });

  it('never continues open ground: the fill instead', () => {
    expect(apronGround(level, 8, 3, Ground.Wall)).toBe(Ground.Wall);
    expect(apronGround(level, 10, 6, Ground.Deep)).toBe(Ground.Deep);
    expect(apronGround(level, 7, 5, Ground.Forest)).toBe(Ground.Forest);
  });

  it("is the map's own ground inside it", () => {
    expect(apronGround(level, 1, 1, Ground.Wall)).toBe(Ground.Grass);
    expect(apronGround(level, 7, 3, Ground.Wall)).toBe(Ground.Floor);
  });

  it('stands trees, wall blocks and galleys by the border rules', () => {
    const walkable = (i: number, j: number) => map.isWalkable(i, j);
    const near = (i: number, j: number) => {
      for (let b = -2; b <= 2; b++) for (let a = -2; a <= 2; a++) if (walkable(i + a, j + b)) return true;
      return false;
    };
    let trees = 0;
    let blocks = 0;
    for (let j = -10; j < 15; j++) {
      for (let i = -10; i < 18; i++) {
        if (map.inBounds(i, j)) continue;
        const g = apronGround(level, i, j, Ground.Wall);
        const d = apronDecor(g, i, j, walkable, hash2, true);
        if (!d) continue;
        if (d.key === 'forestTree') {
          expect(g).toBe(Ground.Forest);
          trees++;
        }
        if (d.key === 'wallBlock') {
          expect(g).toBe(Ground.Wall);
          expect(near(i, j)).toBe(true);
          blocks++;
        }
        if (d.key === 'galley') {
          expect(g).toBe(Ground.Deep);
          for (let b = -4; b <= 4; b++) for (let a = -4; a <= 4; a++) expect(walkable(i + a, j + b)).toBe(false);
        }
        // The same tile always gets the same thing.
        expect(apronDecor(g, i, j, walkable, hash2, true)).toEqual(d);
      }
    }
    expect(trees).toBeGreaterThan(0);
    expect(blocks).toBeGreaterThan(0);
    // No trees where the stage has none.
    expect(apronDecor(Ground.Forest, -1, 2, walkable, () => 0, false)).toBeNull();
  });

  it('sails a galley on open sea only, never up a canal run out past the edge', () => {
    // A city edge (row 0) cut by a canal two tiles wide (columns 4-5) down to the sea (rows 6-7).
    const venice = parseAsciiMap(
      ['%%%%~~%%%%', '%%%%~~%%%%', '..........', '....S.....', '..........', '..........', '~~~~~~~~~~', '~~~~~~~~~~'],
      { base: '.', requireExit: false },
    );
    const vmap = new GameMap(venice);
    const walkable = (i: number, j: number) => vmap.isWalkable(i, j);
    const groundAt = (i: number, j: number) => (vmap.inBounds(i, j) ? vmap.groundAt(i, j) : apronGround(venice, i, j, Ground.Wall));
    let canal = 0;
    let sea = 0;
    for (let j = -60; j < 70; j++)
      for (let i = -40; i < 50; i++) {
        if (vmap.inBounds(i, j) || groundAt(i, j) !== Ground.Deep) continue;
        const d = apronDecor(Ground.Deep, i, j, walkable, hash2, true, groundAt);
        const without = apronDecor(Ground.Deep, i, j, walkable, hash2, true);
        if (j < 0 && i >= 4 && i <= 5) {
          // The canal run north out of the map: galleys without the rule, none with it.
          if (without) canal++;
          expect(d, `(${i}, ${j})`).toBeNull();
        } else if (d) {
          sea++;
          for (let b = -3; b <= 3; b++) for (let a = -3; a <= 3; a++) expect(groundAt(i + a, j + b)).toBe(Ground.Deep);
          expect(without).toEqual(d);
        }
      }
    expect(canal).toBeGreaterThan(0);
    expect(sea).toBeGreaterThan(0);
  });

  it('draws no galley within APRON_GALLEY_GAP tiles of another', () => {
    const walkable = () => false;
    const galleys: { i: number; j: number }[] = [];
    for (let j = 0; j < 160; j++)
      for (let i = 0; i < 160; i++) if (apronDecor(Ground.Deep, i, j, walkable, hash2, true, () => Ground.Deep)) galleys.push({ i, j });
    expect(galleys.length).toBeGreaterThan(20);
    for (const p of galleys)
      for (const q of galleys)
        if (p !== q) expect(Math.max(Math.abs(p.i - q.i), Math.abs(p.j - q.j)), `(${p.i}, ${p.j}) (${q.i}, ${q.j})`).toBeGreaterThan(APRON_GALLEY_GAP);
  });

  it('finds every tile a screen rectangle shows', () => {
    const view = { x: -120, y: -40, w: 216, h: 400 };
    const r = tilesInRect(view);
    for (let j = r.j0 - 20; j <= r.j1 + 20; j++) {
      for (let i = r.i0 - 20; i <= r.i1 + 20; i++) {
        const top = gridToScreen(i, j);
        // The tile's diamond: from its top vertex, 32 px wide and 16 px tall.
        const shows = top.x + 16 > view.x && top.x - 16 < view.x + view.w && top.y + 16 > view.y && top.y < view.y + view.h;
        if (shows) {
          expect(i).toBeGreaterThanOrEqual(r.i0);
          expect(i).toBeLessThanOrEqual(r.i1);
          expect(j).toBeGreaterThanOrEqual(r.j0);
          expect(j).toBeLessThanOrEqual(r.j1);
        }
      }
    }
  });
});
