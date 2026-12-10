import { describe, expect, it } from 'vitest';
import { STORY } from '../src/config';
import { clearNear } from '../src/content/campaign/chapters/helpers';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import type { StoryScene } from '../src/story/engine/storyScene';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

describe('a place worked out from where the player stands (clearNear)', () => {
  const def = STORY_MAPS.city;
  const map = new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
  const ctx = (gx: number, gy: number) => ({ world: { map }, player: { gx, gy } }) as unknown as StoryScene;

  it('is that place when someone can stand there', () => {
    const p = { x: 11.2, y: 13.7 };
    expect(map.circleBlocked(p.x, p.y, STORY.SPOT_ROOM)).toBe(false);
    expect(clearNear(ctx(12.4, 14.5), p)).toBe(p);
  });

  it("7.5: the Doge beside the last chest, where one way of picking it up put him in the city's gate", () => {
    // Zampanò takes the chest at (9.5, 8.5) from the east (the reviewer's route): the Doge's
    // place, 1.2 up and 0.8 to his left, is inside the gate at (9, 7).
    const z = { gx: 10.16, gy: 8.28 };
    const want = { x: z.gx - 1.2, y: z.gy - 0.8 };
    expect(map.circleBlocked(want.x, want.y, STORY.SPOT_ROOM)).toBe(true);
    const p = clearNear(ctx(z.gx, z.gy), want);
    expect(map.circleBlocked(p.x, p.y, STORY.SPOT_ROOM)).toBe(false);
    // The nearest tile he can stand on, still beside Zampanò.
    expect(Math.hypot(p.x - want.x, p.y - want.y)).toBeLessThan(1.5);
  });
});
