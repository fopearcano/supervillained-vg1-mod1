import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import {
  LEVEL3_LINES,
  LEVEL3_SAYS,
  LEVEL3_SPOTS,
  LIDO_PLACES,
  ST_MARKS_PLACES,
  VENICE_PLACES,
  type PlaceRef,
} from '../src/content/maps/venicePlan';
import { CAMERA, STORY } from '../src/config';
import { SPRITES, type SpriteKey } from '../src/core/assets/manifest';
import { drawBuildingPlaceholder, layoutLabel, type LabelFont } from '../src/core/assets/placeholders/buildingArt';
import { HUMAN_CAST } from '../src/core/assets/nativeCast';
import { gridToScreen } from '../src/core/math/projection';
import { World } from '../src/core/stage/world';
import { CAST_BOX, CAST_RADIUS } from '../src/entities/actor';
import { parseAsciiMap, type LevelData } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';
import { Ground, PROP_SPRITE } from '../src/systems/world/tiles';
import {
  BUILDINGS,
  VENICE_ZONE,
  blockFrame,
  buildingPieces,
  buildingProblems,
  footprintTiles,
  type BuildingKind,
  type BuildingPlacement,
} from '../src/systems/world/buildings';

/**
 * Level 3's stages (docs/VENICE.md, written by scripts/venice/): their buildings, the places the
 * scenes of content/campaign/chapters/ch3.ts use, the lines scripted characters walk and who
 * speaks where (content/maps/venicePlan.ts).
 */
const STAGES = ['venice', 'stMarks', 'lido'] as const;
type Stage = (typeof STAGES)[number];
const PLACES: Record<Stage, Record<string, unknown>> = { venice: VENICE_PLACES, stMarks: ST_MARKS_PLACES, lido: LIDO_PLACES };

const banks = ['environment-ink', 'environment-ink-vibrant'].map((bank) => ({
  bank,
  manifest: JSON.parse(readFileSync(`public/${bank}/manifest.json`, 'utf8')) as {
    zones: Record<string, { frames: Record<string, unknown>; buildings?: { frames: Record<string, { w: number; h: number }> } }>;
    floorDesigns: Record<string, { width: number; height: number; environment: string; tiles: Record<string, string> }>;
  },
}));
/** A building's drawing as the game draws it: the vibrant bank's, once delivered, else its labelled block. */
const delivered = banks[1]!.manifest.zones[VENICE_ZONE]!.buildings?.frames ?? {};
const drawing = (kind: BuildingKind) => delivered[kind] ?? blockFrame(BUILDINGS[kind]);

interface Built {
  level: LevelData;
  map: GameMap;
  buildings: readonly BuildingPlacement[];
  reach: Int32Array;
  hidesSpot: (x: number, y: number, box: { x: number; y: number; w: number; h: number }) => boolean;
}

/** A stage as World builds it, without a renderer: its map, and its tall things for World.hidesSpot. */
function build(key: Stage): Built {
  const def = STORY_MAPS[key];
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  const map = new GameMap(level);
  const buildings = def.buildings ?? [];
  const things: Array<{ gx: number; gy: number; depthBias: number; id: number; fadeable: boolean; alive: boolean; screenRect(): { x: number; y: number; w: number; h: number } }> = [];
  const add = (key: SpriteKey, gx: number, gy: number) => {
    const s = SPRITES[key];
    const at = gridToScreen(gx, gy);
    things.push({ gx, gy, depthBias: 0, id: things.length, fadeable: true, alive: true, screenRect: () => ({ x: at.x - s.anchorX, y: at.y - s.anchorY, w: s.w, h: s.h }) });
  };
  for (const p of map.props) if (p.info.tall) add(PROP_SPRITE[p.kind].key as SpriteKey, p.x, p.y);
  const footprints = new Set(buildings.flatMap((b) => footprintTiles(b).map((t) => `${t.i},${t.j}`)));
  for (const b of buildings) {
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
      if (nearWalkable(map, i, j)) add('wallBlock', i + 0.5, j + 0.5);
    }
  const world = { map, entities: things, player: null } as unknown as World;
  return {
    level,
    map,
    buildings,
    reach: map.bfs(level.start.i, level.start.j),
    hidesSpot: (x, y, box) => World.prototype.hidesSpot.call(world, x, y, box),
  };
}

/** World.spawnWallBlocks: a wall tile within two of walkable ground is drawn as a block. */
function nearWalkable(map: GameMap, i: number, j: number): boolean {
  for (let b = -2; b <= 2; b++) for (let a = -2; a <= 2; a++) if (map.isWalkable(i + a, j + b)) return true;
  return false;
}

const built = Object.fromEntries(STAGES.map((k) => [k, build(k)])) as Record<Stage, Built>;

/** A marker ('S' the start), a named place (NAME, or NAMEk of an array), or a point. */
function at(stage: Stage, ref: PlaceRef): { x: number; y: number } {
  if (typeof ref !== 'string') return ref;
  const { level } = built[stage];
  if (ref === 'S') return { x: level.start.i + 0.5, y: level.start.j + 0.5 };
  const m = level.markers[ref];
  if (m) return { x: m.i + 0.5, y: m.j + 0.5 };
  const places = PLACES[stage];
  if (ref in places) return places[ref] as { x: number; y: number };
  const k = /^([A-Z_]+?)(\d+)$/.exec(ref);
  const list = k ? (places[k[1]!] as Array<{ x: number; y: number }> | undefined) : undefined;
  if (!list?.[Number(k![2])]) throw new Error(`${stage}: no place ${ref}`);
  return list[Number(k![2])]!;
}

/** Every named place of a stage, arrays spread (NAME0, NAME1...). */
function placesOf(stage: Stage): Array<[string, { x: number; y: number }]> {
  return Object.entries(PLACES[stage]).flatMap(([name, v]) =>
    Array.isArray(v) ? v.map((p, k) => [`${name}${k}`, p] as [string, { x: number; y: number }]) : [[name, v as { x: number; y: number }]],
  );
}

const MAN = [HUMAN_CAST.venetian!.body!.box, HUMAN_CAST.knight!.body!.box];
const MAN_RADIUS = HUMAN_CAST.venetian!.body!.radius;

describe("level 3's stages: their buildings (systems/world/buildings.ts)", () => {
  it('stands every building on its own footprint, in the zone the stages are drawn with: houses on walls, ships and boats on open water', () => {
    for (const k of STAGES) expect(buildingProblems(STORY_MAPS[k].rows, built[k].buildings, VENICE_ZONE), k).toEqual([]);
    for (const k of STAGES) for (const b of built[k].buildings) expect(BUILDINGS[b.kind].zone, `${k} ${b.kind}`).toBe(VENICE_ZONE);
    expect(built.venice.buildings.filter((b) => BUILDINGS[b.kind].water).length).toBeGreaterThanOrEqual(10);
  });

  it("leaves no bare masonry: every '%' is under a building, or drawn as a wall block beside walkable ground", () => {
    for (const k of STAGES) {
      const { map, buildings } = built[k];
      const under = new Set(buildings.flatMap((b) => footprintTiles(b).map((t) => `${t.i},${t.j}`)));
      const bare: string[] = [];
      for (let j = 0; j < map.height; j++)
        for (let i = 0; i < map.width; i++)
          if (map.groundAt(i, j) === Ground.Wall && !under.has(`${i},${j}`) && !nearWalkable(map, i, j)) bare.push(`(${i}, ${j})`);
      expect(bare, k).toEqual([]);
    }
  });

  it("draws no ship into another: a tile of water between two ships' footprints, two between a galley at anchor ('G') and any ship", () => {
    // A drawn hull is wider than its footprint's beam, and a 'G' (a 72 px galley on one tile) about
    // two tiles wide (scripts/venice/vplan.py ships_touching, the same rule).
    for (const k of STAGES) {
      const { map, buildings } = built[k];
      const ships = buildings
        .filter((b) => BUILDINGS[b.kind].water)
        .map((b) => ({ name: `${b.kind}@${b.i},${b.j}`, tiles: footprintTiles(b), gap: 2 }));
      for (const p of map.props) if (p.kind === 'galley') ships.push({ name: `G@${p.i},${p.j}`, tiles: [{ i: p.i, j: p.j }], gap: 3 });
      const touching: string[] = [];
      ships.forEach((a, n) =>
        ships.slice(n + 1).forEach((b) => {
          const d = Math.min(...a.tiles.flatMap((t) => b.tiles.map((u) => Math.max(Math.abs(t.i - u.i), Math.abs(t.j - u.j)))));
          if (d < Math.max(a.gap, b.gap)) touching.push(`${a.name} ${b.name} (${d})`);
        }),
      );
      expect(touching, k).toEqual([]);
    }
  });

  it('keeps every kind of the zone small enough to draw and tall enough to read (a + b <= 12, height >= 12)', () => {
    const kinds = Object.entries(BUILDINGS).filter(([, d]) => d.zone === VENICE_ZONE);
    expect(kinds.length).toBeGreaterThan(40);
    for (const [kind, d] of kinds) {
      expect(d.a + d.b, kind).toBeLessThanOrEqual(12);
      expect(d.height, kind).toBeGreaterThanOrEqual(12);
    }
  });

  it('gives each stage one floor design, the same in both banks, naming only frames the zone has', () => {
    for (const k of STAGES) {
      const designs = banks.map(({ bank, manifest }) => {
        const d = manifest.floorDesigns[`3:${k}`];
        expect(d, `${bank} 3:${k}`).toBeDefined();
        expect(d!.environment).toBe(VENICE_ZONE);
        expect([d!.width, d!.height]).toEqual([built[k].map.width, built[k].map.height]);
        const frames = manifest.zones[VENICE_ZONE]!.frames;
        for (const f of new Set(Object.values(d!.tiles))) expect(frames[f], `${bank} 3:${k} ${f}`).toBeDefined();
        // The ground under every building is floored (it shows where a drawing leaves its footprint
        // open: core/assets/environment.ts floorFrameForGround), the floor round it.
        const W = built[k].map.width;
        const bare = built[k].buildings
          .filter((b) => !BUILDINGS[b.kind].water)
          .flatMap((b) => footprintTiles(b).filter((t) => !d!.tiles[String(t.j * W + t.i)]).map((t) => `${b.kind} (${t.i}, ${t.j})`));
        expect(bare, `${bank} 3:${k}`).toEqual([]);
        return d;
      });
      expect(designs[0]).toEqual(designs[1]);
    }
    for (const { manifest } of banks) for (const gone of ['3:lidoCamp', '3:lidoLanding']) expect(manifest.floorDesigns[gone]).toBeUndefined();
  });
});

/**
 * A stand-in for the game's pixel font (8 px a glyph, cells 8 high: core/render/text/pixelFont.ts):
 * every glyph a 7 x 7 square, so a label's ink covers at least the boxes the real glyphs ink in.
 */
const GLYPHS: LabelFont = { advance: 8, cellH: 8, inked: (ch, x, y) => ch !== ' ' && x < 7 && y < 7 };

interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

/**
 * Where a stage's labels can be read: what the camera can bring into view, World.walkableBounds(4)
 * (its bounds, set by World's constructor; the map's own bounds those of its ground tiles,
 * MapRenderer) grown by CAMERA.BOUNDS_MARGIN and, at the top, by a story stage's reach past it
 * (CAMERA.STORY_TOP_REACH: Camera.clamp), less the HUD's band along the top of the view
 * (STORY.GOAL_POINTER.VISIBLE_TOP: the meters and the mode bar, upright, where the band is deepest)
 * and its strip along the bottom (VISIBLE_BOTTOM). The reach is the band and a margin, upright and
 * sideways alike (LANDSCAPE_STORY_TOP_REACH, LANDSCAPE_VISIBLE_TOP): what the camera reached at the
 * top before the reach, and a margin above it, comes down below the band.
 */
function readable(stage: Stage): Rect {
  const { map } = built[stage];
  let x0 = Infinity;
  let y0 = Infinity;
  let x1 = -Infinity;
  let y1 = -Infinity;
  for (let j = 0; j < map.height; j++)
    for (let i = 0; i < map.width; i++) {
      if (map.groundAt(i, j) === Ground.Void) continue;
      const top = gridToScreen(i, j);
      x0 = Math.min(x0, top.x - 16);
      x1 = Math.max(x1, top.x + 16);
      y0 = Math.min(y0, top.y - 6);
      y1 = Math.max(y1, top.y + 16);
    }
  const world = { map, mapRenderer: { bounds: { x: x0, y: y0, w: x1 - x0, h: y1 - y0 } } } as unknown as World;
  const b = World.prototype.walkableBounds.call(world, 4);
  const m = CAMERA.BOUNDS_MARGIN;
  const reach = CAMERA.STORY_TOP_REACH;
  const { VISIBLE_TOP, VISIBLE_BOTTOM } = STORY.GOAL_POINTER;
  const top = b.y - m - reach + VISIBLE_TOP;
  return { x: b.x - m, y: top, w: b.w + 2 * m, h: b.y + b.h + m - VISIBLE_BOTTOM - top };
}

/**
 * How much of each labelled block's label shows on a stage: the blocks drawn as the game draws them
 * (each 16 px column sorted at its own front edge, `buildingPieces`, back to front as
 * core/math/depth.ts sorts them), and each pixel of a label counted as seen when its own block is
 * drawn last there and it lies where a label can be read (`readable`). The camera only pans, so what
 * one block hides of another is the same from everywhere (a block fades whole only while it covers
 * the player, World.render). `shown`: the pixels inside `readable` whoever is drawn there.
 */
function labelsSeen(
  placements: readonly BuildingPlacement[],
  view: Rect,
): Array<{ p: BuildingPlacement; text: string[]; ink: number; seen: number; shown: number }> {
  const geo = placements.map((p) => {
    const def = BUILDINGS[p.kind];
    const f = blockFrame(def);
    const s = gridToScreen(p.i + def.a, p.j + def.b);
    return { p, def, f, x: s.x - f.anchorX, y: s.y - f.anchorY, bare: drawBuildingPlaceholder(p.kind, def), labelled: drawBuildingPlaceholder(p.kind, def, GLYPHS) };
  });
  const pieces = geo.flatMap((g, n) => buildingPieces(g.p.i, g.p.j, g.def, g.f.w, g.f.h).map((pc, k) => ({ ...pc, n, id: n * 100 + k })));
  pieces.sort((a, b) => (Math.abs(a.gx + a.gy - b.gx - b.gy) > 1e-6 ? a.gx + a.gy - b.gx - b.gy : Math.abs(a.gx - b.gx) > 1e-6 ? a.gx - b.gx : a.id - b.id));
  const x0 = Math.min(...geo.map((g) => g.x));
  const y0 = Math.min(...geo.map((g) => g.y));
  const W = Math.max(...geo.map((g) => g.x + g.f.w)) - x0;
  const H = Math.max(...geo.map((g) => g.y + g.f.h)) - y0;
  const owner = new Int32Array(W * H).fill(-1);
  for (const pc of pieces) {
    const g = geo[pc.n]!;
    for (let x = pc.x0; x < pc.x1; x++) for (let y = 0; y < g.f.h; y++) if (g.bare.get(x, y) >>> 24) owner[(g.y + y - y0) * W + g.x + x - x0] = pc.n;
  }
  return geo.map((g, n) => {
    let ink = 0;
    let seen = 0;
    let shown = 0;
    for (let y = 0; y < g.f.h; y++)
      for (let x = 0; x < g.f.w; x++) {
        if (g.labelled.get(x, y) === g.bare.get(x, y)) continue;
        ink++;
        const sx = g.x + x;
        const sy = g.y + y;
        if (sx < view.x || sx >= view.x + view.w || sy < view.y || sy >= view.y + view.h) continue;
        shown++;
        if (owner[(sy - y0) * W + sx - x0] === n) seen++;
      }
    return { p: g.p, text: layoutLabel(g.p.kind, g.def, GLYPHS).text, ink, seen, shown };
  });
}

describe("level 3's stages: their buildings' labels (core/assets/placeholders/buildingArt.ts)", () => {
  // A label shows only on a block: a kind with no delivered drawing (`delivered`, the vibrant bank's
  // buildings supplement; both banks hold the same drawings). The first delivery (2026-12-15) drew
  // every kind level 3 places, so none of its blocks shows today (docs/BACKLOG.md, 6.11): these
  // checks hold for a kind a later plan places before its drawing comes, each block measured among
  // all the stage's blocks (a drawing in front taken as its block's box).
  const all = STAGES.flatMap((k) => labelsSeen(built[k].buildings, readable(k)).map((l) => ({ ...l, stage: k })));
  const blocks = all.filter((l) => !(l.p.kind in delivered));
  const named = blocks.filter((l) => l.ink > 0 && !/^vh\d/.test(l.p.kind));
  const houses = blocks.filter((l) => l.ink > 0 && /^vh\d/.test(l.p.kind));
  const at = (l: (typeof all)[number]) => `${l.stage} ${l.p.kind} at (${l.p.i}, ${l.p.j}) [${l.text.join('/')}]: ${l.seen} of ${l.ink} px`;

  it('labels a block only where no drawing is delivered (both banks the same drawings)', () => {
    expect(all.filter((l) => l.ink > 0).length).toBeGreaterThan(80);
    const other = banks[0]!.manifest.zones[VENICE_ZONE]!.buildings?.frames ?? {};
    expect(Object.keys(other).sort()).toEqual(Object.keys(delivered).sort());
  });

  it('shows every name whole where it can be read, or hides it whole behind a block in front or the HUD (never a part of it)', () => {
    for (const l of named) expect(l.seen === l.ink || l.seen === 0, at(l)).toBe(true);
  });

  it("shows every named kind whole at one place at least, but the canons' house", () => {
    // sanMarcoCanonica stands between the Basilica (+j) and the Doge's palace (+i), both taller: no
    // wall of it shows, and only a strip of its roof.
    const hidden = new Set(['sanMarcoCanonica']);
    const kinds = new Set(named.map((l) => l.p.kind));
    for (const kind of kinds) expect(named.some((l) => l.p.kind === kind && l.seen === l.ink), kind).toBe(!hidden.has(kind));
  });

  it('shows HOUSE whole on most houses where it can be read (on their roofs: a taller house or a landmark in front hides a corner of a few)', () => {
    const inView = houses.filter((l) => l.shown === l.ink);
    const whole = inView.filter((l) => l.seen === l.ink).length;
    expect(whole, inView.filter((l) => l.seen < l.ink).map(at).join('\n')).toBeGreaterThanOrEqual(Math.ceil(inView.length * 0.8));
  });
});

describe("level 3's stages: the places its scenes use (content/campaign/chapters/ch3.ts)", () => {
  it('has every marker and named place on walkable ground the start reaches', () => {
    for (const k of STAGES) {
      const { level, map, reach } = built[k];
      const all: Array<[string, { x: number; y: number }]> = [
        ['S', at(k, 'S')],
        ...Object.keys(level.markers).map((m) => [m, at(k, m)] as [string, { x: number; y: number }]),
        ...placesOf(k),
      ];
      for (const [name, p] of all) {
        const i = Math.floor(p.x);
        const j = Math.floor(p.y);
        expect(map.isWalkable(i, j), `${k} ${name}`).toBe(true);
        expect(reach[map.index(i, j)], `${k} ${name}`).toBeGreaterThanOrEqual(0);
      }
    }
  });

  it('lists every named place among the spots it checks', () => {
    for (const k of STAGES) {
      const names = new Set(LEVEL3_SPOTS[k].map((s) => s.name));
      for (const [name] of placesOf(k)) expect(names.has(name) || /^LEAD\d+$/.test(name), `${k} ${name}`).toBe(true);
    }
  });

  it('stands everyone where his body has room, and no building, wall or tall thing drawn in front of him covers him', () => {
    const wrong: string[] = [];
    for (const k of STAGES) {
      const { map, hidesSpot } = built[k];
      for (const s of LEVEL3_SPOTS[k]) {
        const p = at(k, s.name);
        if (map.circleBlocked(p.x, p.y, s.clear - 0.05)) wrong.push(`${k} ${s.name} (${s.who}): less than ${s.clear} tiles of room`);
        const boxes = s.who === 'man' ? MAN : s.who === 'dog' ? [CAST_BOX] : [];
        for (const box of boxes) if (hidesSpot(p.x, p.y, box)) wrong.push(`${k} ${s.name} (${s.who}): hidden`);
      }
    }
    expect(wrong).toEqual([]);
  });

  it('walks every scripted straight line on open ground (a man at 0.45, a dog at 0.25)', () => {
    for (const k of STAGES)
      for (const line of LEVEL3_LINES[k]) {
        const r = line.who === 'man' ? MAN_RADIUS : CAST_RADIUS;
        const pts = line.points.map((p) => at(k, p));
        for (let n = 1; n < pts.length; n++) {
          const [a, b] = [pts[n - 1]!, pts[n]!];
          expect(built[k].map.lineClear(a.x, a.y, b.x, b.y, r), `${k} ${line.name}: ${line.points[n - 1]} -> ${line.points[n]}`).toBe(true);
        }
      }
  });
});

describe('level 3: who speaks where (the tableau rule)', () => {
  // Zampano is in the middle of the view: a speaker within 5 tiles across (gx - gy, 80 px) and
  // 192 px up or down of him is on the narrowest screen with him.
  it('keeps every speaker on the screen with Zampano where the script has him', () => {
    for (const k of STAGES)
      for (const s of LEVEL3_SAYS[k]) {
        const a = at(k, s.at);
        const p = at(k, s.player);
        const dh = a.x - a.y - (p.x - p.y);
        const dsy = (a.x + a.y - (p.x + p.y)) * 8;
        expect(Math.abs(dh), `${s.scene} ${s.speaker}: ${s.text}`).toBeLessThanOrEqual(5);
        expect(Math.abs(dsy), `${s.scene} ${s.speaker}: ${s.text}`).toBeLessThanOrEqual(192);
      }
  });

  // A man (120 px, three times a dog's height) fades for Zampano only, like a house: one stood in
  // front of a dog who speaks would hide him while he talks. Every man who stands on the stage in
  // the scene (Level3Spot.scenes; not a point he only passes) counts, as a venetian and as a knight.
  it('stands no man in front of a dog who speaks in his scene, covering him', () => {
    const wrong: string[] = [];
    let checked = 0;
    for (const k of STAGES) {
      const dogs = new Set(LEVEL3_SPOTS[k].filter((s) => s.who === 'dog').map((s) => s.name));
      for (const man of LEVEL3_SPOTS[k].filter((s) => s.who === 'man' && s.scenes?.length)) {
        const p = at(k, man.name);
        const s0 = gridToScreen(p.x, p.y);
        for (const box of MAN) {
          const entity = { gx: p.x, gy: p.y, depthBias: 0, id: 0, fadeable: true, alive: true, screenRect: () => ({ x: s0.x + box.x, y: s0.y + box.y, w: box.w, h: box.h }) };
          const world = { entities: [entity], player: null } as unknown as World;
          for (const say of LEVEL3_SAYS[k]) {
            if (!man.scenes!.includes(say.scene) || typeof say.at !== 'string' || !dogs.has(say.at)) continue;
            const d = at(k, say.at);
            checked++;
            if (World.prototype.hidesSpot.call(world, d.x, d.y, CAST_BOX)) wrong.push(`${say.scene} ${say.speaker} at ${say.at}: hidden by the man at ${man.name}`);
          }
        }
      }
    }
    expect([...new Set(wrong)]).toEqual([]);
    expect(checked).toBeGreaterThan(20);
  });

  // Nor one man in front of another in the same scene: a crowd of 120 px men in a heap reads as one
  // pile, the one who weeps or chants lost in it (3.3's first Venetian moved, its cantor). Two
  // spots of one scripted man's lines (his patrol's two ends, the seller's way) are one man.
  it('stands no man in front of another man of his scene, covering him (the crowd, the cantor)', () => {
    const wrong: string[] = [];
    let pairs = 0;
    for (const k of STAGES) {
      const men = LEVEL3_SPOTS[k].filter((s) => s.who === 'man' && s.scenes?.length);
      const same = new Map<string, string>(men.map((m) => [m.name, m.name]));
      const root = (n: string): string => (same.get(n) === n || !same.has(n) ? n : root(same.get(n)!));
      for (const line of LEVEL3_LINES[k]) {
        const names = line.points.filter((p): p is string => typeof p === 'string');
        for (const n of names) if (!same.has(n)) same.set(n, n);
        for (const n of names.slice(1)) same.set(root(n), root(names[0]!));
      }
      for (const back of men)
        for (const front of men) {
          if (back === front || root(back.name) === root(front.name) || !back.scenes!.some((c) => front.scenes!.includes(c))) continue;
          pairs++;
          const p = at(k, front.name);
          const q = at(k, back.name);
          const s0 = gridToScreen(p.x, p.y);
          for (const fbox of MAN)
            for (const bbox of MAN) {
              const entity = { gx: p.x, gy: p.y, depthBias: 0, id: 0, fadeable: true, alive: true, screenRect: () => ({ x: s0.x + fbox.x, y: s0.y + fbox.y, w: fbox.w, h: fbox.h }) };
              const world = { entities: [entity], player: null } as unknown as World;
              if (World.prototype.hidesSpot.call(world, q.x, q.y, bbox)) wrong.push(`${k} the man at ${back.name} hidden by the man at ${front.name}`);
            }
        }
    }
    expect([...new Set(wrong)]).toEqual([]);
    expect(pairs).toBeGreaterThan(40);
  });

  it("lists every line said in 3.1-3.4 by somebody on the stage, and only those", () => {
    const src = readFileSync('src/content/campaign/chapters/ch3.ts', 'utf8');
    const scenes = src.split(/\bid: '(3\.\d)'/);
    // Pierre follows him at 1.6 from the end of his walk in 3.1 (the call after it): said beside him.
    const beside = new Set(['3.1 sbrimbrulon NOW TURN AROUND']);
    const said: string[] = [];
    for (let n = 1; n < scenes.length; n += 2) {
      for (const m of scenes[n + 1]!.matchAll(/(?<![.\w])say\('(\w+)',\s*(['"])(.*?)\2/g)) {
        if (m[1] === 'zampano' || m[1] === 'voice') continue;
        said.push(`${scenes[n]} ${m[1]} ${m[3]}`);
      }
    }
    const listed = STAGES.flatMap((k) => LEVEL3_SAYS[k])
      .filter((s) => s.text && !/^(crowd|cantor|council)/.test(s.speaker))
      .map((s) => `${s.scene} ${s.speaker} ${s.text.split('...')[0]!.trim()}`);
    const unlisted = said.filter((l) => ![...listed, ...beside].some((p) => l.startsWith(p)));
    expect(unlisted).toEqual([]);
    for (const p of listed) expect(said.filter((l) => l.startsWith(p)).length, p).toBeGreaterThanOrEqual(1);
    expect(said.length).toBe(listed.length + beside.size);
  });
});
