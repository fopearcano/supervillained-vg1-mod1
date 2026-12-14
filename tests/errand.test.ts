import { describe, expect, it } from 'vitest';
import { CUT_OFF_LINES, TOLL_LINES, TRICK_LINES, errand, errandPickups, type ErrandDef } from '../src/content/campaign/chapters/errand';
import { readdirSync, readFileSync } from 'node:fs';
import { ALMS_ERRAND } from '../src/content/campaign/chapters/ch2';
import { FARES_ERRAND } from '../src/content/campaign/chapters/ch3';
import { QUARRELS_ERRAND } from '../src/content/campaign/chapters/ch5';
import { RATIONS_ERRAND } from '../src/content/campaign/chapters/ch6';
import { ASHES_ERRAND, ASHES_SACKS } from '../src/content/campaign/chapters/ch7';
import { CHAPTERS } from '../src/content/campaign/chapters';
import { tollTarget } from '../src/systems/combat/toll';
import type { Step } from '../src/story/engine/step';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { ERRAND_MAPS } from '../src/content/maps/errands';
import { LIDO_PLACES } from '../src/content/maps/venicePlan';
import { COMBAT, STORY } from '../src/config';
import type { StoryScene } from '../src/story/engine/storyScene';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

/** A scene with only what errandPickups reads: the stage's map, where he stands (`at`, else its start), the markers. */
function sceneOn(key: keyof typeof STORY_MAPS, at?: { x: number; y: number }): { ctx: StoryScene; map: GameMap } {
  const def = STORY_MAPS[key];
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  const map = new GameMap(level);
  const start = at ? { gx: at.x, gy: at.y } : { gx: level.start.i + 0.5, gy: level.start.j + 0.5 };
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

describe("an errand's foe who takes a toll (Bagnaskiz)", () => {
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

  it('names him in the fight, with the default lines, and keeps the errand rules', () => {
    const w = walkOf({ ...BREAD, need: 40, foes: [{ who: 'bagnaskiz', at: { x: 22.5, y: 20.5 }, toll: true }], fight: { hp: 2 } });
    expect(w.restartHere).toBe(true);
    expect(w.need).toBe(40);
    expect(w.complete).toBeUndefined();
    const fight = w.fight!;
    expect(fight.toll).toEqual(['errand23-0']);
    expect(fight.tollLines).toBe(TOLL_LINES);
    expect(fight.keepRouted).toBe(true);
    expect(fight.cutOff).toBeUndefined();
    expect(fight.trick).toBeUndefined();
  });

  it("keeps a fight's own lines", () => {
    const own = { ...TOLL_LINES, stopped: 'A DIFFERENT CROWN, THEN.' };
    const w = walkOf({ ...BREAD, need: 40, foes: [{ who: 'bagnaskizEmperor', at: { x: 22.5, y: 20.5 }, toll: true }], fight: { hp: 1, tollLines: own } });
    expect(w.fight!.tollLines).toBe(own);
  });

  it('refuses a second move, a face with no eat clip, two toll foes, and a quota with no spare over KEEP', () => {
    const at = { x: 22.5, y: 20.5 };
    expect(() => walkOf({ ...BREAD, need: 40, foes: [{ who: 'bagnaskiz', at, toll: true, cutOff: true }] })).toThrow(/another move/);
    expect(() => walkOf({ ...BREAD, need: 40, foes: [{ who: 'bagnaskiz', at, toll: true, trick: true }] })).toThrow(/another move/);
    expect(() => walkOf({ ...BREAD, need: 40, foes: [{ who: 'hound', at, toll: true }] })).toThrow(/eat clip/);
    expect(() => walkOf({ ...BREAD, need: 40, foes: [{ who: 'bagnaskizMarshal', at, toll: true }] })).toThrow(/eat clip/);
    expect(() => walkOf({ ...BREAD, need: 43, foes: [{ who: 'bagnaskiz', at, toll: true }] })).toThrow(/quota plus KEEP/);
    expect(() => walkOf({ ...BREAD, need: 40, foes: [{ who: 'bagnaskiz', at, toll: true }, { who: 'bagnaskizEmperor', at: { x: 24.5, y: 20.5 }, toll: true }] })).toThrow(/one foe/);
  });

  /** `at`: where he stands as the errand starts, when it is not the stage's start. */
  const REAL: Array<{ name: string; def: ErrandDef; stage: keyof typeof STORY_MAPS; at?: { x: number; y: number }; who: string; index: number; home: { x: number; y: number }; foes: number }> = [
    { name: '2.2 ALMS', def: ALMS_ERRAND, stage: 'tourney', who: 'bagnaskiz', index: 1, home: { x: 21.5, y: 17.5 }, foes: 4 },
    { name: '3.2 FARES', def: FARES_ERRAND, stage: 'lido', at: LIDO_PLACES.NICOLO, who: 'bagnaskiz', index: 1, home: { x: 59.5, y: 16.5 }, foes: 6 },
    { name: '5.2 QUARRELS', def: QUARRELS_ERRAND, stage: 'zarawalls', who: 'bagnaskiz', index: 2, home: { x: 23.5, y: 18.5 }, foes: 6 },
    { name: '6.1 RATIONS', def: RATIONS_ERRAND, stage: 'wintercamp', who: 'bagnaskiz', index: 0, home: { x: 11.5, y: 14.5 }, foes: 6 },
    { name: '7.9 ASHES', def: ASHES_ERRAND, stage: 'burnedQuarter', who: 'bagnaskizEmperor', index: 5, home: { x: 21.5, y: 34.5 }, foes: 7 },
  ];

  it.each(REAL)('$name: one toll foe, in the place of another (the foe count kept)', ({ def, who, index, home, foes }) => {
    const toll = (def.foes ?? []).map((f, k) => ({ f, k })).filter(({ f }) => f.toll);
    expect(toll).toHaveLength(1);
    expect(toll[0]!.k).toBe(index);
    expect(toll[0]!.f.who).toBe(who);
    expect(toll[0]!.f.at).toEqual(home);
    expect(def.foes).toHaveLength(foes);
  });

  it.each(REAL)('$name: stores to take near his home, all plain, spare over KEEP, and one he can set off for', ({ def, stage, at, home }) => {
    const { ctx, map } = sceneOn(stage, at);
    const pickups = errandPickups(ctx, def);
    const stores = pickups.map((p) => p.at as { x: number; y: number });
    for (const p of pickups) {
      expect(p.text, p.label).toBeUndefined();
      expect(p.effects, p.label).toBeUndefined();
      expect(['coin', 'relic']).toContain(p.kind);
    }
    expect(stores.filter((q) => Math.hypot(q.x - home.x, q.y - home.y) <= 5.5).length).toBeGreaterThanOrEqual(3);
    const need = Math.min(def.need ?? pickups.length, pickups.length);
    expect(pickups.length - need).toBeGreaterThan(COMBAT.TOLL.KEEP);
    // Somewhere Zampanò can stand, between MIN and RANGE of his home, he has a store to go for.
    let found = false;
    for (let j = 0; j < map.height && !found; j++)
      for (let i = 0; i < map.width && !found; i++) {
        if (!map.isWalkable(i, j)) continue;
        const p = { x: i + 0.5, y: j + 0.5 };
        const d = Math.hypot(p.x - home.x, p.y - home.y);
        if (d < COMBAT.TOLL.MIN || d > COMBAT.TOLL.RANGE) continue;
        if (tollTarget(map, home, p, stores)) found = true;
      }
    expect(found).toBe(true);
  });

  it('comes back in five errands of the dream, levels 2, 3, 5, 6 and 7; never on the lawn (1), at Zara under Watson (4) or on the return (8)', () => {
    const dir = 'src/content/campaign/chapters/';
    const count: Record<string, number> = {};
    for (const f of readdirSync(dir)) count[f] = (readFileSync(dir + f, 'utf8').match(/toll: true/g) ?? []).length;
    expect(count).toMatchObject({ 'ch1.ts': 0, 'ch2.ts': 1, 'ch3.ts': 1, 'ch4.ts': 0, 'ch5.ts': 1, 'ch6.ts': 1, 'ch7.ts': 1, 'ch8.ts': 0 });
    expect(Object.values(count).reduce((a, b) => a + b, 0)).toBe(5);
  });

  it('the five scenes still fit their cards', () => {
    for (const id of ['2.2', '3.2', '5.2', '6.1', '7.9']) {
      const sub = CHAPTERS.flatMap((c) => c.subLevels).find((s) => s.id === id)!;
      expect(sub.happens.length, id).toBeLessThanOrEqual(706);
      expect(sub.happens, id).toContain('BAGNASKIZ');
      expect(sub.source, id).toMatch(/BAGNASKIZ AND HIS TOLL IN THE ERRAND( ARE ADAPTATION)?\./);
      expect(sub.source, id).toContain('ADAPTATION');
    }
  });
});

describe('7.9, the sacks in the burned quarter (ASHES_SACKS)', () => {
  const { ctx, map } = sceneOn('burnedQuarter');
  const rows = STORY_MAPS.burnedQuarter.rows;
  const reach = map.bfs(Math.floor(ctx.player.gx), Math.floor(ctx.player.gy));
  /** Walkable under a runner's body all along a straight segment (a step of a tenth, his width either side). */
  const clear = (a: { x: number; y: number }, b: { x: number; y: number }): boolean => {
    const n = Math.ceil(Math.hypot(b.x - a.x, b.y - a.y) * 10);
    for (let k = 0; k <= n; k++) {
      const x = a.x + ((b.x - a.x) * k) / n;
      const y = a.y + ((b.y - a.y) * k) / n;
      for (const [dx, dy] of [[0, 0], [0.3, 0], [-0.3, 0], [0, 0.3], [0, -0.3]] as const)
        if (!map.isWalkable(Math.floor(x + dx), Math.floor(y + dy))) return false;
    }
    return true;
  };

  it('every runner runs from a door he can be reached at, down open streets, to the quay', () => {
    expect(ASHES_SACKS.paths.length).toBeGreaterThanOrEqual(STORY.SACKS.AT_ONCE + 2);
    for (const [k, path] of ASHES_SACKS.paths.entries()) {
      expect(path.length, `path ${k}`).toBeGreaterThanOrEqual(2);
      const a = path[0]!;
      expect(reach[map.index(Math.floor(a.x), Math.floor(a.y))], `path ${k} door`).toBeGreaterThanOrEqual(0);
      for (let n = 1; n < path.length; n++) expect(clear(path[n - 1]!, path[n]!), `path ${k}, leg ${n}`).toBe(true);
      const end = path.at(-1)!;
      expect(rows[Math.floor(end.y)]![Math.floor(end.x)], `path ${k} ends on the quay`).toBe('^');
      // A long way: time to catch him.
      let len = 0;
      for (let n = 1; n < path.length; n++) len += Math.hypot(path[n]!.x - path[n - 1]!.x, path[n]!.y - path[n - 1]!.y);
      expect(len / STORY.SACKS.SPEED, `path ${k}`).toBeGreaterThan(6);
    }
  });

  it('the pile and the posts stand on open ground he can reach; their guards are plain figures', () => {
    for (const p of ASHES_SACKS.posts) {
      const at = ctx.marker(p.at);
      expect(map.isWalkable(Math.floor(at.x), Math.floor(at.y)), p.label).toBe(true);
      expect(reach[map.index(Math.floor(at.x), Math.floor(at.y))], p.label).toBeGreaterThanOrEqual(0);
    }
    expect(ctx.marker(ASHES_SACKS.posts[0]!.at)).toEqual(ctx.marker('0'));
  });

  it('who runs, what they say, and Watson once', () => {
    expect(ASHES_SACKS.runners.length).toBeGreaterThan(0);
    expect(ASHES_SACKS.lines.length).toBeGreaterThan(0);
    expect(ASHES_SACKS.special).toMatchObject({ who: 'watson', line: 'OOPS, MAN.' });
    expect(ASHES_SACKS.special!.run).toBeLessThan(STORY.SACKS.RUNS);
  });

  it('the errand beside it is shorter: fewer things, and still spare ones for the toll', () => {
    const pickups = errandPickups(ctx, ASHES_ERRAND);
    expect(pickups.length).toBe(16);
    expect(ASHES_ERRAND.need).toBe(12);
  });
});

