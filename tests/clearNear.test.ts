import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { PLAYER, STORY } from '../src/config';
import { DOGE_BESIDE } from '../src/content/campaign/chapters/ch7';
import { clearNear, inSightNear } from '../src/content/campaign/chapters/helpers';
import { CITY_BUILDINGS, CITY_SPOTS } from '../src/content/maps/cityPlan';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { SPRITES, type SpriteKey } from '../src/core/assets/manifest';
import { World } from '../src/core/stage/world';
import { CAST_BOX, CAST_RADIUS } from '../src/entities/actor';
import { gridToScreen } from '../src/core/math/projection';
import type { StoryScene } from '../src/story/engine/storyScene';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';
import { Ground, PROP_SPRITE } from '../src/systems/world/tiles';
import { BUILDINGS, blockFrame, buildingPieces, footprintTiles, type BuildingKind } from '../src/systems/world/buildings';
import { drawBuildingPlaceholder } from '../src/core/assets/placeholders/buildingArt';
import type { PixelBuffer } from '../src/core/assets/pixelBuffer';
import { alphaOf } from '../src/core/util/color';

const def = STORY_MAPS.city;
const map = new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));

/**
 * A building's drawing as the game starts: its labelled block (core/assets/placeholders/buildingArt.ts,
 * the catalogue's height), or the vibrant bank's drawing of it once one is delivered.
 */
const cityFrames: Record<string, { w: number; h: number }> =
  JSON.parse(readFileSync(new URL('../public/environment-ink-vibrant/manifest.json', import.meta.url), 'utf8')).zones.ch07_constantinople.buildings?.frames ?? {};
const drawing = (kind: BuildingKind) => cityFrames[kind] ?? blockFrame(BUILDINGS[kind]);

/**
 * The city's tall things as World builds them (its map props that are tall, the columns of its
 * buildings, and the wall blocks next to walkable ground off them), for World.hidesSpot without a
 * renderer.
 */
function cityTallThings() {
  const things: Array<{ gx: number; gy: number; depthBias: number; id: number; fadeable: boolean; alive: boolean; screenRect(): { x: number; y: number; w: number; h: number } }> = [];
  const add = (key: SpriteKey, gx: number, gy: number) => {
    const s = SPRITES[key];
    const at = gridToScreen(gx, gy);
    things.push({ gx, gy, depthBias: 0, id: things.length, fadeable: true, alive: true, screenRect: () => ({ x: at.x - s.anchorX, y: at.y - s.anchorY, w: s.w, h: s.h }) });
  };
  for (const p of map.props) if (p.info.tall) add(PROP_SPRITE[p.kind].key as SpriteKey, p.x, p.y);
  const footprints = new Set(CITY_BUILDINGS.flatMap((b) => footprintTiles(b).map((t) => `${t.i},${t.j}`)));
  for (const b of CITY_BUILDINGS) {
    const { w, h } = drawing(b.kind);
    for (const piece of buildingPieces(b.i, b.j, BUILDINGS[b.kind], w, h)) {
      const at = gridToScreen(piece.gx, piece.gy);
      const rect = { x: at.x - piece.anchorX, y: at.y - piece.anchorY, w: piece.x1 - piece.x0, h };
      things.push({ gx: piece.gx, gy: piece.gy, depthBias: 0, id: things.length, fadeable: true, alive: true, screenRect: () => rect });
    }
  }
  for (let j = 0; j < map.height; j++)
    for (let i = 0; i < map.width; i++) {
      if (map.groundAt(i, j) !== Ground.Wall || footprints.has(`${i},${j}`)) continue;
      let near = false;
      for (let b = -2; b <= 2; b++) for (let a = -2; a <= 2; a++) if (map.isWalkable(i + a, j + b)) near = true;
      if (near) add('wallBlock', i + 0.5, j + 0.5);
    }
  return things;
}
const fakeWorld = { map, entities: cityTallThings(), player: null };
const hidesSpot = (x: number, y: number) => World.prototype.hidesSpot.call(fakeWorld as unknown as World, x, y, CAST_BOX);
const ctx = (gx: number, gy: number) => ({ world: { map, hidesSpot }, player: { gx, gy } }) as unknown as StoryScene;

describe('a place worked out from where the player stands (clearNear)', () => {
  it('is that place when someone can stand there', () => {
    const p = { x: 11.2, y: 13.7 };
    expect(map.circleBlocked(p.x, p.y, STORY.SPOT_ROOM)).toBe(false);
    expect(clearNear(ctx(12.4, 14.5), p)).toBe(p);
  });

  it('is the nearest walkable tile when the place is inside something (the Virgin of the Pharos at (6, 7))', () => {
    const want = { x: 7.6, y: 8.4 };
    expect(map.circleBlocked(want.x, want.y, STORY.SPOT_ROOM)).toBe(true);
    const p = clearNear(ctx(8.8, 8.6), want);
    expect(map.circleBlocked(p.x, p.y, STORY.SPOT_ROOM)).toBe(false);
    expect(Math.hypot(p.x - want.x, p.y - want.y)).toBeLessThan(1.5);
  });
});

describe('7.5: the Doge beside Zampanò, wherever the last chest left him (inSightNear)', () => {
  // Every place Zampanò can stand as he picks up a chest (the pickup radius, 0.7, and a little
  // slide past it), from every side.
  const chests = CITY_SPOTS.chests;
  const ends = chests.flatMap((c) =>
    Array.from({ length: 72 }, (_, k) => k * 5).flatMap((deg) =>
      [0.45, 0.55, 0.65, 0.75, 0.9].map((d) => ({ chest: c, x: c.x + Math.cos((deg * Math.PI) / 180) * d, y: c.y + Math.sin((deg * Math.PI) / 180) * d })),
    ),
  ).filter((z) => !map.circleBlocked(z.x, z.y, PLAYER.RADIUS));

  it('stands where his body fits and no gate, house or wall drawn in front of him covers him', () => {
    expect(ends.length).toBeGreaterThan(500);
    const wrong: string[] = [];
    for (const z of ends) {
      const p = inSightNear(ctx(z.x, z.y), z, DOGE_BESIDE);
      if (map.circleBlocked(p.x, p.y, CAST_RADIUS)) wrong.push(`Zampano at (${z.x.toFixed(2)}, ${z.y.toFixed(2)}): the Doge in something at (${p.x}, ${p.y})`);
      else if (hidesSpot(p.x, p.y)) wrong.push(`Zampano at (${z.x.toFixed(2)}, ${z.y.toFixed(2)}): the Doge hidden at (${p.x}, ${p.y})`);
      else if (Math.hypot(p.x - z.x, p.y - z.y) > 2.5) wrong.push(`Zampano at (${z.x.toFixed(2)}, ${z.y.toFixed(2)}): the Doge far off at (${p.x}, ${p.y})`);
    }
    expect(wrong).toEqual([]);
  });

  it('takes another place where his first is behind a building (the Marmara quay street, under the houses)', () => {
    // Up and to the left of Zampanò at (62.5, 5.5) is the street's edge, behind the houses south of it.
    expect(map.circleBlocked(62.5 - 1.2, 5.5 - 0.8, CAST_RADIUS)).toBe(false);
    expect(hidesSpot(62.5 - 1.2, 5.5 - 0.8)).toBe(true);
    const p = inSightNear(ctx(62.5, 5.5), { x: 62.5, y: 5.5 }, DOGE_BESIDE);
    expect(map.circleBlocked(p.x, p.y, CAST_RADIUS)).toBe(false);
    expect(hidesSpot(p.x, p.y)).toBe(false);
  });

  it('keeps the place he has always had where it is clear (the last chest, from the west)', () => {
    const last = CITY_SPOTS.chests[2];
    const z = { x: last.x - 0.65, y: last.y };
    expect(inSightNear(ctx(z.x, z.y), z, DOGE_BESIDE)).toEqual({ x: z.x - 1.2, y: z.y - 0.8 });
  });
});

describe('7.9: Aleaume and the lamp, in sight', () => {
  it('stands where no building drawn in front of him covers him (the blocks\' own pixels), and the lamp shows from the start', () => {
    // Each building's labelled block, as the game draws it (as tall as the city atlas's drawings
    // stood); his box at his feet (CAST_BOX). When a bank delivers the city's drawings, measure
    // their pixels instead (the game draws them, not the blocks) and look at 7.9's start again.
    expect(Object.keys(cityFrames)).toEqual([]);
    const blocks = new Map<BuildingKind, PixelBuffer>();
    const block = (kind: BuildingKind) => blocks.get(kind) ?? blocks.set(kind, drawBuildingPlaceholder(kind, BUILDINGS[kind])).get(kind)!;
    const covered = (p: { x: number; y: number }, at: { x: number; y: number; w: number; h: number } = CAST_BOX) => {
      const s = gridToScreen(p.x, p.y);
      const box = { x: Math.floor(s.x + at.x), y: Math.floor(s.y + at.y), w: at.w, h: at.h };
      const hit = new Set<number>();
      for (const b of CITY_BUILDINGS) {
        const f = block(b.kind);
        const anchorX = 16 * BUILDINGS[b.kind].a;
        const front = gridToScreen(b.i + BUILDINGS[b.kind].a, b.j + BUILDINGS[b.kind].b);
        for (const piece of buildingPieces(b.i, b.j, BUILDINGS[b.kind], f.w, f.h)) {
          if (piece.gx + piece.gy <= p.x + p.y) continue;
          for (let y = 0; y < box.h; y++)
            for (let x = 0; x < box.w; x++) {
              const fx = box.x + x - (front.x - anchorX);
              const fy = box.y + y - (front.y - f.h);
              if (fx < piece.x0 || fx >= piece.x1 || fy < 0 || fy >= f.h) continue;
              if (alphaOf(f.get(fx, fy)) > 0) hit.add(y * box.w + x);
            }
        }
      }
      return hit.size / (box.w * box.h);
    };
    expect(covered(CITY_SPOTS.lamp.conf)).toBeLessThan(0.1);
    // Where he stood first: behind the lane's tall house, wholly covered; and where he stood with the
    // drawings, the yard's and the 3 x 2 house's blocks up to his waist (their flat roofs).
    expect(covered({ x: 50.5, y: 51.4 })).toBeGreaterThan(0.9);
    expect(covered({ x: 47.3, y: 48.4 })).toBeGreaterThan(0.25);
    // The lamp the scene opens on, lying in the street at the mouth of Niketas's gate: nothing in front
    // of it. Where it lay with the drawings, the yard's block (as tall as the yard's tree) hides it whole.
    const lamp = SPRITES.lamp;
    const lampBox = { x: -lamp.anchorX, y: -lamp.anchorY, w: lamp.w, h: lamp.h };
    expect(covered(CITY_SPOTS.lamp.lamp, lampBox)).toBeLessThan(0.1);
    expect(covered({ x: 46.5, y: 49.5 }, lampBox)).toBeGreaterThan(0.9);
  });
});
