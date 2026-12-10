import { describe, expect, it } from 'vitest';
import { PLAYER, STORY } from '../src/config';
import { DOGE_BESIDE } from '../src/content/campaign/chapters/ch7';
import { clearNear, inSightNear } from '../src/content/campaign/chapters/helpers';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { SPRITES, type SpriteKey } from '../src/core/assets/manifest';
import { World } from '../src/core/stage/world';
import { CAST_BOX, CAST_RADIUS } from '../src/entities/actor';
import { gridToScreen } from '../src/core/math/projection';
import type { StoryScene } from '../src/story/engine/storyScene';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';
import { Ground, PROP_SPRITE } from '../src/systems/world/tiles';

const def = STORY_MAPS.city;
const map = new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));

/**
 * The city's tall things as World builds them (its map props that are tall, and the wall blocks
 * next to walkable ground), for World.hidesSpot without a renderer.
 */
function cityTallThings() {
  const things: Array<{ gx: number; gy: number; depthBias: number; id: number; fadeable: boolean; alive: boolean; screenRect(): { x: number; y: number; w: number; h: number } }> = [];
  const add = (key: SpriteKey, gx: number, gy: number) => {
    const s = SPRITES[key];
    const at = gridToScreen(gx, gy);
    things.push({ gx, gy, depthBias: 0, id: things.length, fadeable: true, alive: true, screenRect: () => ({ x: at.x - s.anchorX, y: at.y - s.anchorY, w: s.w, h: s.h }) });
  };
  for (const p of map.props) if (p.info.tall) add(PROP_SPRITE[p.kind].key as SpriteKey, p.x, p.y);
  for (let j = 0; j < map.height; j++)
    for (let i = 0; i < map.width; i++) {
      if (map.groundAt(i, j) !== Ground.Wall) continue;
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

  it('is the nearest walkable tile when the place is inside something (the city gate at (9, 7))', () => {
    const want = { x: 8.96, y: 7.48 };
    expect(map.circleBlocked(want.x, want.y, STORY.SPOT_ROOM)).toBe(true);
    const p = clearNear(ctx(10.16, 8.28), want);
    expect(map.circleBlocked(p.x, p.y, STORY.SPOT_ROOM)).toBe(false);
    expect(Math.hypot(p.x - want.x, p.y - want.y)).toBeLessThan(1.5);
  });
});

describe('7.5: the Doge beside Zampanò, wherever the last chest left him (inSightNear)', () => {
  // Every place Zampanò can stand as he picks up a chest (the pickup radius, 0.7, and a little
  // slide past it), from every side.
  const chests = [
    { x: 11.5, y: 6.5 },
    { x: 9.5, y: 8.5 },
    { x: 12.5, y: 9.5 },
  ];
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

  it("the gate hid him where the reviewer found it: the middle chest taken from the east", () => {
    // The old place, up and to the left of Zampanò at (10.16, 8.72), is behind the gate.
    expect(hidesSpot(10.16 - 1.2, 8.72 - 0.8)).toBe(true);
    const p = inSightNear(ctx(10.16, 8.72), { x: 10.16, y: 8.72 }, DOGE_BESIDE);
    expect(hidesSpot(p.x, p.y)).toBe(false);
  });

  it('keeps the place he has always had where it was clear (the last chest at (12.5, 9.5) from the west)', () => {
    const z = { x: 11.85, y: 9.5 };
    expect(inSightNear(ctx(z.x, z.y), z, DOGE_BESIDE)).toEqual({ x: z.x - 1.2, y: z.y - 0.8 });
  });
});
