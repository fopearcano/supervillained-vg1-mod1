import { describe, expect, it, vi } from 'vitest';
import { DIGESTION, STORY, TREAT } from '../src/config';
import { SPRITES, STORY_ITEM_KEYS } from '../src/core/assets/manifest';
import { loadCampaign, saveCampaign } from '../src/core/state/campaignSave';
import { CHAPTERS } from '../src/content/campaign/chapters';
import { errandPickups, type ErrandDef } from '../src/content/campaign/chapters/errand';
import type { StoryScene } from '../src/story/engine/storyScene';
import { STORY_MAPS, type MapKey } from '../src/content/maps/storyMaps';
import { LIDO_PLACES } from '../src/content/maps/venicePlan';
import { cleanBelly, newBelly } from '../src/systems/campaign/belly';
import { KIT_IDS, KIT_PIECES, cleanKit, findPiece, hasPiece, isKitId, kitComplete, mergeKit, newKit } from '../src/systems/campaign/kit';
import { newCampaign } from '../src/systems/campaign/rules';
import { clearWay } from '../src/systems/combat/cutOff';
import { placeTreats } from '../src/systems/greenZone/placement';
import { Digestion, poopOffset } from '../src/systems/player/needs';
import { coverAt, forageSeed, kitHideout, raiderTarget, reachableTiles, treatCount } from '../src/systems/story/forage';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

/** Every errand a script builds, in order: `errand()` runs when a script is built, so a scene's errands are known without playing it. */
const built = vi.hoisted(() => ({ errands: [] as Array<{ kit?: string; seed: number }> }));
vi.mock('../src/content/campaign/chapters/errand', async (original) => {
  const m = await original<typeof import('../src/content/campaign/chapters/errand')>();
  return {
    ...m,
    errand: (def: ErrandDef) => {
      built.errands.push(def);
      return m.errand(def);
    },
  };
});

/** The errands of each story scene, from its own script. */
function errandsByScene(): Map<string, ErrandDef[]> {
  const out = new Map<string, ErrandDef[]>();
  for (const ch of CHAPTERS) {
    for (const sub of ch.subLevels) {
      if (sub.greenZone) continue;
      built.errands.length = 0;
      sub.script();
      if (built.errands.length) out.set(sub.id, [...(built.errands as ErrandDef[])]);
    }
  }
  return out;
}

/** A scene with only what errandPickups reads (as in tests/errand.test.ts), standing at the stage's start. */
function sceneOn(key: MapKey, at?: { x: number; y: number }): StoryScene {
  const def = STORY_MAPS[key];
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  const map = new GameMap(level);
  const start = at ? { gx: at.x, gy: at.y } : { gx: level.start.i + 0.5, gy: level.start.j + 0.5 };
  const marker = (m: string | { x: number; y: number }) => {
    if (typeof m !== 'string') return m;
    if (m === 'S') return { x: start.gx, y: start.gy };
    const q = level.markers[m];
    if (!q) throw new Error(`marker ${m} missing on ${key}`);
    return { x: q.i + 0.5, y: q.j + 0.5 };
  };
  return { world: { map }, player: start, marker } as unknown as StoryScene;
}

/** A localStorage stand-in (storage.ts reads globalThis.localStorage). */
function memoryStorage(): Map<string, string> {
  const mem = new Map<string, string>();
  (globalThis as { localStorage?: unknown }).localStorage = {
    getItem: (k: string) => (mem.has(k) ? mem.get(k)! : null),
    setItem: (k: string, v: string) => void mem.set(k, v),
    removeItem: (k: string) => void mem.delete(k),
  };
  return mem;
}

function storyMap(key: MapKey): GameMap {
  const def = STORY_MAPS[key];
  return new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
}

/**
 * The stage each piece's errand runs on and where he stands as it starts (the scene's
 * `ctx.setStage` before its errand, `at` when it is not the stage's start: kept by hand, since a
 * script sets its stage only when played; the errand's things are placed on it below, so an errand
 * moved to another stage fails on its markers or its ground).
 */
const ERRAND_STAGE: Record<string, { stage: MapKey; at?: { x: number; y: number } }> = {
  '2.2': { stage: 'tourney' },
  '2.3': { stage: 'farms' },
  '3.2': { stage: 'lido', at: LIDO_PLACES.NICOLO },
  '3.4': { stage: 'lido', at: LIDO_PLACES.MARKET },
  '4.1': { stage: 'sailingQuays' },
  '4.3': { stage: 'deckToDeck' },
  '5.2': { stage: 'zarawalls' },
  '5.3': { stage: 'zarastreets' },
  '6.1': { stage: 'wintercamp' },
  '6.3': { stage: 'corfu' },
  '7.9': { stage: 'burnedQuarter' },
  '8.1': { stage: 'dreamScraps' },
};

/** Where Forage.hideKit hides a piece: from where he stands, clear of him and of the errand's things. */
function hideoutOf(piece: (typeof KIT_PIECES)[number], k: number, def: ErrandDef) {
  const { stage, at: start } = ERRAND_STAGE[piece.scene]!;
  const ctx = sceneOn(stage, start);
  const map = ctx.world!.map;
  const from = { i: Math.floor(ctx.player.gx), j: Math.floor(ctx.player.gy) };
  const here = { x: ctx.player.gx, y: ctx.player.gy };
  const things = errandPickups(ctx, def).map((q) => ctx.marker(q.at));
  const avoid = [here, ...things];
  const seed = forageSeed(piece.scene, stage) ^ (k + 1);
  return { map, from, things, avoid, seed, at: kitHideout(map, from, avoid, seed) };
}

describe("the knight's kit", () => {
  it('has twelve pieces with stable ids, one per dream errand, in the order the story meets them', () => {
    expect(KIT_IDS).toEqual(['pennon', 'spurs', 'surcoat', 'lance', 'saddle', 'coif', 'mittens', 'bridle', 'whetstone', 'seal', 'horseshoe', 'horn']);
    expect(KIT_PIECES.map((p) => p.id)).toEqual([...KIT_IDS]);
    expect(KIT_PIECES.map((p) => p.scene)).toEqual(Object.keys(ERRAND_STAGE));
    expect(isKitId('lance')).toBe(true);
    expect(isKitId('LANCE')).toBe(false);
    expect(isKitId(3)).toBe(false);
  });

  it('every piece is drawn (a story item sprite) and written in capitals', () => {
    for (const p of KIT_PIECES) {
      expect(SPRITES[p.sprite]).toBeDefined();
      expect(STORY_ITEM_KEYS).toContain(p.sprite);
      // The Book's icons are at most 20 px wide (ui/screens/story/bookScene.ts).
      expect(SPRITES[p.sprite].w).toBeLessThanOrEqual(20);
      expect(p.name).toBe(p.name.toUpperCase());
      expect(p.line).toBe(p.line.toUpperCase());
    }
  });

  it('each piece is hidden by exactly one errand, the one its own scene plays', () => {
    const found = new Map<string, string>();
    for (const [scene, defs] of errandsByScene()) {
      for (const def of defs) {
        if (!def.kit) continue;
        expect(found.has(def.kit), def.kit).toBe(false);
        found.set(def.kit, scene);
      }
    }
    expect(Object.fromEntries(found)).toEqual(Object.fromEntries(KIT_PIECES.map((p) => [p.id, p.scene])));
    expect([...found.keys()].sort()).toEqual([...KIT_IDS].sort());
  });

  it('a find counts once, in the Book order; a replay adds only what is new', () => {
    const s = newCampaign();
    expect(s.kit).toEqual(newKit());
    expect(findPiece(s, 'seal')).toBe(true);
    expect(findPiece(s, 'pennon')).toBe(true);
    expect(findPiece(s, 'seal')).toBe(false);
    expect(s.kit.found).toEqual(['pennon', 'seal']);
    expect(hasPiece(s, 'seal')).toBe(true);
    expect(hasPiece(s, 'horn')).toBe(false);
    const saved = newCampaign();
    findPiece(saved, 'seal');
    expect(mergeKit(saved, s.kit)).toEqual(['pennon']);
    expect(saved.kit.found).toEqual(['pennon', 'seal']);
    expect(mergeKit(saved, s.kit)).toEqual([]);
    expect(kitComplete(saved.kit)).toBe(false);
    for (const id of KIT_IDS) findPiece(saved, id);
    expect(kitComplete(saved.kit)).toBe(true);
  });

  it('touches nothing of the story: meters, flags, the book, the band', () => {
    const s = newCampaign();
    const before = structuredClone(s);
    findPiece(s, 'horn');
    expect({ ...s, kit: before.kit }).toEqual(before);
  });

  it('a damaged kit loads clean: known ids, once, in order', () => {
    expect(cleanKit(undefined)).toEqual({ found: [] });
    expect(cleanKit({ found: 'lance' })).toEqual({ found: [] });
    expect(cleanKit({ found: ['horn', 'lance', 'lance', 'excalibur', 7] })).toEqual({ found: ['lance', 'horn'] });
  });
});

describe('the belly (treats in the story)', () => {
  it('starts empty and loads clean', () => {
    expect(newCampaign().belly).toEqual(newBelly());
    expect(newBelly()).toEqual({ treats: 0, poops: 0, shooed: 0, digestion: 0 });
    expect(cleanBelly(null)).toEqual(newBelly());
    expect(cleanBelly({ treats: 12.7, poops: -3, shooed: '2', digestion: 1e9 })).toEqual({ treats: 12, poops: 0, shooed: 0, digestion: DIGESTION.MAX * 2 });
    expect(cleanBelly({ treats: 5, poops: 1, shooed: 2, digestion: 42.5 })).toEqual({ treats: 5, poops: 1, shooed: 2, digestion: 42.5 });
    expect(cleanBelly({ digestion: NaN }).digestion).toBe(0);
  });
});

describe('the kit and the belly in saves', () => {
  it('a version-3 save from before them opens with an empty kit and belly and keeps its progress', () => {
    const mem = memoryStorage();
    const old = newCampaign() as unknown as Record<string, unknown>;
    delete old.kit;
    delete old.belly;
    Object.assign(old, { completed: ['1.0', '1.1', '2.1'], coins: 4, savedAt: 1_700_000_000_000 });
    mem.set('supervillained:story', JSON.stringify(old));
    const s = loadCampaign();
    expect(s.kit).toEqual({ found: [] });
    expect(s.belly).toEqual(newBelly());
    expect(s.completed).toEqual(['1.0', '1.1', '2.1']);
    expect(s.coins).toBe(4);
  });

  it('round-trips them; damaged values in storage load clean', () => {
    const mem = memoryStorage();
    const s = newCampaign();
    findPiece(s, 'coif');
    s.belly = { treats: 40, poops: 1, shooed: 3, digestion: 40 };
    saveCampaign(s);
    const back = loadCampaign();
    expect(back.kit).toEqual({ found: ['coif'] });
    expect(back.belly).toEqual({ treats: 40, poops: 1, shooed: 3, digestion: 40 });
    const raw = JSON.parse(mem.get('supervillained:story')!);
    raw.kit = { found: ['coif', 'coif', 'grail'] };
    raw.belly = 'full';
    mem.set('supervillained:story', JSON.stringify(raw));
    expect(loadCampaign().kit).toEqual({ found: ['coif'] });
    expect(loadCampaign().belly).toEqual(newBelly());
  });
});

describe('foraging on the story stages (pure)', () => {
  it('a stage seed is stable and differs by scene and by stage', () => {
    expect(forageSeed('2.3', 'farms')).toBe(forageSeed('2.3', 'farms'));
    expect(forageSeed('2.3', 'farms')).not.toBe(forageSeed('2.3', 'road'));
    expect(forageSeed('2.3', 'farms')).not.toBe(forageSeed('2.2', 'farms'));
    expect(Number.isInteger(forageSeed('7.9', 'city'))).toBe(true);
  });

  it("treats come at the Green Zone's density, at most MAX", () => {
    expect(treatCount(0)).toBe(0);
    expect(treatCount(3379)).toBe(Math.min(STORY.FORAGE.MAX, Math.round(3379 * STORY.FORAGE.DENSITY)));
    expect(treatCount(1000)).toBe(47);
    expect(treatCount(1e6)).toBe(STORY.FORAGE.MAX);
  });

  it('lays the treats from where he stands, off the walk ends and its things, on ground he can reach', () => {
    const map = storyMap('farms');
    const from = map.startTile;
    const here = { x: from.i + 0.5, y: from.j + 0.5 };
    const goal = { x: 30.5, y: 30.5 };
    const things = [{ x: 20.5, y: 12.5 }, { x: 40.5, y: 44.5 }];
    const count = treatCount(reachableTiles(map, from.i, from.j));
    expect(count).toBeGreaterThan(80);
    const seed = forageSeed('2.3', 'farms');
    const pts = placeTreats(map, { count }, seed, { from, ends: [here, goal], clear: things, clearRadius: STORY.FORAGE.PICKUP_CLEAR });
    expect(pts.length).toBeGreaterThan(count * 0.8);
    expect(pts.length).toBeLessThanOrEqual(count);
    expect(placeTreats(map, { count }, seed, { from, ends: [here, goal], clear: things, clearRadius: STORY.FORAGE.PICKUP_CLEAR })).toEqual(pts);
    const reach = map.bfs(from.i, from.j);
    for (const p of pts) {
      expect(reach[map.index(Math.floor(p.x), Math.floor(p.y))]).toBeGreaterThanOrEqual(0);
      for (const e of [here, goal]) expect(Math.hypot(p.x - e.x, p.y - e.y)).toBeGreaterThanOrEqual(TREAT.ROUTE_END_GAP);
      for (const t of things) expect(Math.hypot(p.x - t.x, p.y - t.y)).toBeGreaterThanOrEqual(STORY.FORAGE.PICKUP_CLEAR);
    }
  });

  it("hides each kit piece on its errand stage, far off, clear of where he starts and of the errand's things", () => {
    const errands = errandsByScene();
    KIT_PIECES.forEach((piece, k) => {
      // What Forage.hideKit avoids: where he stands, and the errand's things laid by its seed.
      const def = errands.get(piece.scene)!.find((d) => d.kit === piece.id)!;
      const { map, from, things, avoid, seed, at } = hideoutOf(piece, k, def);
      expect(things.length, piece.id).toBeGreaterThan(0);
      expect(at, piece.id).not.toBeNull();
      expect(kitHideout(map, from, avoid, seed)).toEqual(at);
      for (const q of avoid) expect(Math.hypot(at!.x - q.x, at!.y - q.y), piece.id).toBeGreaterThanOrEqual(STORY.KIT.CLEAR);
      const i = Math.floor(at!.x);
      const j = Math.floor(at!.y);
      expect(map.isWalkable(i, j)).toBe(true);
      expect(map.propAt(i, j)).toBeNull();
      const reach = map.bfs(from.i, from.j);
      const d = reach[map.index(i, j)]!;
      expect(d).toBeGreaterThanOrEqual(0);
      // Among the farthest of the reachable ground.
      let farther = 0;
      let all = 0;
      for (let q = 0; q < reach.length; q++) {
        if (reach[q]! < 0) continue;
        all++;
        if (reach[q]! > d) farther++;
      }
      expect(farther / all, piece.id).toBeLessThanOrEqual(STORY.KIT.FAR_SHARE);
    });
  });

  it("hides level 3's two pieces far apart on the one island (3.2 from San Nicolo, 3.4 from the market)", () => {
    const errands = errandsByScene();
    const [surcoat, lance] = (['surcoat', 'lance'] as const).map((id) => {
      const k = KIT_PIECES.findIndex((p) => p.id === id);
      const piece = KIT_PIECES[k]!;
      return hideoutOf(piece, k, errands.get(piece.scene)!.find((d) => d.kit === id)!).at!;
    });
    expect(Math.hypot(surcoat!.x - lance!.x, surcoat!.y - lance!.y)).toBeGreaterThanOrEqual(20);
  });

  it('a hideout prefers cover: a wall or a thing beside it', () => {
    const map = new GameMap(
      parseAsciiMap(
        [
          '#########',
          '#S......#',
          '#.......#',
          '#.......#',
          '#########',
        ],
        { base: '.', requireExit: false },
      ),
    );
    const at = kitHideout(map, map.startTile, [], 7)!;
    expect(at).toEqual({ x: 7.5, y: 3.5 });
    expect(coverAt(map, 7, 3)).toBe(5);
    expect(kitHideout(map, map.startTile, [{ x: 7.5, y: 3.5 }, { x: 7.5, y: 2.5 }, { x: 6.5, y: 3.5 }, { x: 7.5, y: 1.5 }, { x: 5.5, y: 3.5 }], 7)).not.toEqual(at);
  });

  it('a bully goes for the treat nearest Zampano that he can walk to straight, else his own nearest', () => {
    const map = new GameMap(
      parseAsciiMap(
        [
          '###########',
          '#S........#',
          '#....#....#',
          '#....#....#',
          '###########',
        ],
        { base: '.', requireExit: false },
      ),
    );
    const at = { x: 3.5, y: 2.5 };
    const behindWall = { x: 6.5, y: 3.0 };
    const open = { x: 1.5, y: 3.5 };
    expect(clearWay(map, at, behindWall)).toBe(false);
    expect(raiderTarget(map, at, [behindWall, open])).toBe(1);
    expect(raiderTarget(map, at, [behindWall])).toBe(-1);
    expect(raiderTarget(map, at, [])).toBe(-1);
    // A bully on the open top row, Zampano at its far end: the treat by Zampano wins over the
    // bully's own nearest...
    const bully = { x: 2.5, y: 1.5 };
    const zampano = { x: 9.5, y: 1.5 };
    const byHim = { x: 8.5, y: 1.5 };
    expect(raiderTarget(map, bully, [open, byHim])).toBe(0);
    expect(raiderTarget(map, bully, [open, byHim], zampano)).toBe(1);
    // ...but only one he can walk to straight: behind the wall it is not his.
    const byHimBehind = { x: 8.5, y: 3.5 };
    expect(clearWay(map, bully, byHimBehind)).toBe(false);
    expect(raiderTarget(map, bully, [open, byHimBehind], zampano)).toBe(0);
    // Of the `tries` nearest Zampano only: none of them straight, none at all.
    expect(raiderTarget(map, bully, [open, byHimBehind], zampano, 1)).toBe(-1);
  });

  it('a poop lands just behind him, as in the Green Zone', () => {
    expect(poopOffset(1, 0)).toEqual({ x: -DIGESTION.BEHIND, y: -DIGESTION.BEHIND });
    expect(poopOffset(-2, 3)).toEqual({ x: DIGESTION.BEHIND, y: -DIGESTION.BEHIND });
  });

  it('a full meter carried to another stage or scene starts its warning again (only the meter is saved)', () => {
    const d = new Digestion();
    d.meter = DIGESTION.MAX - 1;
    expect(d.resume()).toBeNull();
    expect(d.warning).toBe(false);
    d.meter = DIGESTION.MAX + 20;
    expect(d.resume()).toBe('warning');
    expect(d.warning).toBe(true);
    expect(d.warningLeft).toBe(DIGESTION.WARNING_TIME);
    // Once running (or due), nothing more starts.
    expect(d.resume()).toBeNull();
    d.update(DIGESTION.WARNING_TIME);
    expect(d.due).toBe(true);
    expect(d.resume()).toBeNull();
    d.done();
    expect(d.meter).toBe(20);
    expect(d.warning).toBe(false);
  });

  it('the dream levels name their bullies at the treats; the real world has none', () => {
    for (const ch of CHAPTERS) {
      const dream = ch.number >= 2 && ch.number <= 7;
      expect((ch.raiders ?? []).length > 0, `level ${ch.number}`).toBe(dream);
      for (const r of ch.raiders ?? []) {
        expect(['jack', 'watson', 'bagnaskizEmperor']).toContain(r.who);
        expect(r.lines.length).toBeGreaterThan(0);
        for (const l of r.lines) expect(l).toBe(l.toUpperCase());
      }
    }
  });
});
