import { describe, expect, it } from 'vitest';
import { CUT_OFF_LINES, TRICK_LINES, errand, errandPickups, type ErrandDef } from '../src/content/campaign/chapters/errand';
import type { Step } from '../src/story/engine/step';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { ERRAND_MAPS } from '../src/content/maps/errands';
import { STORY } from '../src/config';
import type { StoryScene } from '../src/story/engine/storyScene';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

/** A scene with only what errandPickups reads: the stage's map, where he stands, the markers. */
function sceneOn(key: keyof typeof STORY_MAPS): { ctx: StoryScene; map: GameMap } {
  const def = STORY_MAPS[key];
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  const map = new GameMap(level);
  const start = { gx: level.start.i + 0.5, gy: level.start.j + 0.5 };
  const marker = (m: string | { x: number; y: number }) => {
    if (typeof m !== 'string') return m;
    if (m === 'S') return { x: start.gx, y: start.gy };
    const p = level.markers[m];
    if (!p) throw new Error(`marker ${m} missing`);
    return { x: p.i + 0.5, y: p.j + 0.5 };
  };
  return { ctx: { world: { map }, player: start, marker } as unknown as StoryScene, map };
}

const BREAD: ErrandDef = {
  objective: 'BRING BREAD',
  counter: 'FOOD',
  seed: 23,
  things: [
    { sprite: 'loaf', label: 'A LOAF', count: 30 },
    { sprite: 'waterskin', label: 'A WATER SKIN', count: 14, area: { x: 32, y: 1, w: 14, h: 54 } },
  ],
};

describe('the errands (content/campaign/chapters/errand.ts)', () => {
  it('scatter the same things in the same places every time (the seed)', () => {
    const a = errandPickups(sceneOn('farms').ctx, BREAD);
    const b = errandPickups(sceneOn('farms').ctx, BREAD);
    expect(a).toEqual(b);
    expect(a).toHaveLength(44);
    expect(errandPickups(sceneOn('farms').ctx, { ...BREAD, seed: 24 })).not.toEqual(a);
  });

  it('put each thing on a free tile he can reach, in its area, away from where he starts', () => {
    const { ctx, map } = sceneOn('farms');
    const reach = map.bfs(Math.floor(ctx.player.gx), Math.floor(ctx.player.gy));
    const seen = new Set<string>();
    for (const p of errandPickups(ctx, BREAD)) {
      const at = p.at as { x: number; y: number };
      const i = Math.floor(at.x);
      const j = Math.floor(at.y);
      expect(map.isWalkable(i, j) && !map.propAt(i, j) && reach[map.index(i, j)]! >= 0, `${p.label} at ${i},${j}`).toBe(true);
      expect(Math.hypot(at.x - ctx.player.gx, at.y - ctx.player.gy)).toBeGreaterThanOrEqual(STORY.ERRAND.START_CLEAR);
      if (p.sprite === 'waterskin') expect(i >= 32 && i < 46).toBe(true);
      expect(p.bob).toBe(true);
      seen.add(`${i},${j}`);
    }
    // Spread: no two on the same tile.
    expect(seen.size).toBe(44);
  });

  it('put things given by marker exactly there', () => {
    const { ctx } = sceneOn('farms');
    const out = errandPickups(ctx, { ...BREAD, things: [{ sprite: 'loaf', label: 'A LOAF', at: ['1', { x: 10.5, y: 10.5 }] }] });
    expect(out.map((p) => p.at)).toEqual([ctx.marker('1'), { x: 10.5, y: 10.5 }]);
  });

  it('every errand stage has a start and is one walkable piece around it', () => {
    for (const key of Object.keys(ERRAND_MAPS) as Array<keyof typeof STORY_MAPS>) {
      const { ctx, map } = sceneOn(key);
      const reach = map.bfs(Math.floor(ctx.player.gx), Math.floor(ctx.player.gy));
      let open = 0;
      let reached = 0;
      for (let j = 0; j < map.height; j++)
        for (let i = 0; i < map.width; i++) {
          if (!map.isWalkable(i, j)) continue;
          open++;
          if (reach[map.index(i, j)]! >= 0) reached++;
        }
      // Almost all of it (a tile boxed in by props is allowed, not a cut-off district).
      expect(reached / open, key).toBeGreaterThan(0.97);
    }
  });
});

describe("an errand's foes who cut across (Jack)", () => {
  /** Runs the errand's first step on a scene that records the actors and the inserted steps. */
  function walkOf(def: ErrandDef): Record<string, unknown> & { fight?: Record<string, unknown> } {
    const { ctx } = sceneOn('farms');
    const inserted: Step[] = [];
    const added: string[] = [];
    Object.assign(ctx, {
      addActor: (name: string) => added.push(name),
      insert: (steps: Step[]) => inserted.push(...steps),
    });
    errand(def).start(ctx);
    expect(added.length).toBe(def.foes?.length ?? 0);
    return (inserted[0] as unknown as { def: Record<string, unknown> & { fight?: Record<string, unknown> } }).def;
  }

  it('name only the flagged foes in the fight, with the default lines, and keep the errand rules', () => {
    const w = walkOf({ ...BREAD, need: 40, foes: [{ who: 'jack', at: { x: 27.5, y: 27.5 }, cutOff: true }, { who: 'knight', at: { x: 20.5, y: 20.5 } }], fight: { hp: 2 } });
    expect(w.restartHere).toBe(true);
    expect(w.need).toBe(40);
    expect(w.complete).toBeUndefined();
    const fight = w.fight!;
    expect(fight.foes).toEqual(['errand23-0', 'errand23-1']);
    expect(fight.cutOff).toEqual(['errand23-0']);
    expect(fight.cutOffLines).toBe(CUT_OFF_LINES);
    expect(fight.keepRouted).toBe(true);
    expect(fight.hp).toBe(2);
  });

  it('leave a fight without one as it was', () => {
    const w = walkOf({ ...BREAD, foes: [{ who: 'knight', at: { x: 20.5, y: 20.5 } }], fight: { hp: 1 } });
    expect(w.fight).toEqual({ hp: 1, foes: ['errand23-0'], keepRouted: true });
    expect(w.restartHere).toBe(true);
  });
});

describe("an errand's foes who play a dirty trick (Watson)", () => {
  /** As above, with the scene's `dress` (the dream's armour: here, the plain cast). */
  function walkOf(def: ErrandDef): Record<string, unknown> & { fight?: Record<string, unknown> } {
    const { ctx } = sceneOn('farms');
    const inserted: Step[] = [];
    const added: string[] = [];
    Object.assign(ctx, {
      addActor: (name: string) => added.push(name),
      insert: (steps: Step[]) => inserted.push(...steps),
      dress: (who: string) => who,
    });
    errand(def).start(ctx);
    expect(added.length).toBe(def.foes?.length ?? 0);
    return (inserted[0] as unknown as { def: Record<string, unknown> & { fight?: Record<string, unknown> } }).def;
  }

  it('name the tricking foes in the fight, with the default lines, next to a cut-off, and keep the errand rules', () => {
    const w = walkOf({
      ...BREAD,
      need: 40,
      foes: [{ who: 'jack', at: { x: 27.5, y: 27.5 }, cutOff: true }, { who: 'knight', at: { x: 20.5, y: 20.5 } }, { who: 'watson', at: { x: 22.5, y: 20.5 }, trick: true }],
      fight: { hp: 2 },
    });
    expect(w.restartHere).toBe(true);
    expect(w.need).toBe(40);
    expect(w.complete).toBeUndefined();
    const fight = w.fight!;
    expect(fight.foes).toEqual(['errand23-0', 'errand23-1', 'errand23-2']);
    expect(fight.cutOff).toEqual(['errand23-0']);
    expect(fight.trick).toEqual(['errand23-2']);
    expect(fight.trickLines).toBe(TRICK_LINES);
    expect(fight.keepRouted).toBe(true);
  });

  it("keep a fight's own lines", () => {
    const own = { ...TRICK_LINES, yuck: 'MIND THE DECK, MAN.' };
    const w = walkOf({ ...BREAD, foes: [{ who: 'watson', at: { x: 22.5, y: 20.5 }, trick: true }], fight: { hp: 1, trickLines: own } });
    expect(w.fight!.trick).toEqual(['errand23-0']);
    expect(w.fight!.trickLines).toBe(own);
    expect(w.fight!.cutOff).toBeUndefined();
  });

  it('refuse a foe with both moves, and one with no squat drawn', () => {
    expect(() => walkOf({ ...BREAD, foes: [{ who: 'watson', at: { x: 22.5, y: 20.5 }, trick: true, cutOff: true }] })).toThrow(/both/);
    expect(() => walkOf({ ...BREAD, foes: [{ who: 'hound', at: { x: 22.5, y: 20.5 }, trick: true }] })).toThrow(/poop clip/);
  });
});
