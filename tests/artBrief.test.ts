import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { BUILDINGS, blockFrame, type BuildingDef, type BuildingPlacement } from '../scripts/shared/buildings';
import {
  BAND_STRIP_KEYS,
  EXIT_LANDMARK_FRAME,
  EXIT_LANDMARK_FRAME_NAMES,
  SPRITES,
  STORY_MAPS,
  terrainArtworkFrames,
  type SpriteDef,
} from '../scripts/shared/tables';
import { decodePng } from './pngPixels';

/**
 * The level 3 art brief (docs/art-brief/level3/) against the game's contracts: every key the artist
 * draws has the frame the game takes (scripts/art/import_brief.py packs it by these numbers), and
 * every page the README points to is there. The game wins: a disagreement is fixed in the catalogue.
 * The game's contracts are read from the Godot game's data (scripts/shared/: godot/data/tools.json,
 * buildings.json, manifest.json and maps/), not from the TS game (phase 16).
 */

const DIR = 'docs/art-brief/level3';
const BANKS = ['environment-ink', 'environment-ink-vibrant'] as const;
const TARGETS = ['buildings', 'zone', 'floor', 'terrain', 'landmarks', 'world-props', 'band', 'other'];

interface Item {
  key: string;
  file: string;
  group: string;
  target: string;
  zone?: string;
  out: string | null;
  size: [number, number];
  size_x4: [number, number];
  anchor: [number, number];
  /** A zone frame's room, [x0, y0, x1, y1] (x1, y1 excluded): the box the importer fits a drawing into, recorded once (import_brief.py --rooms). */
  room?: [number, number, number, number];
  certainty: string;
  depicts: string;
  page: string | null;
  priority?: string;
  footprint?: [number, number];
  wall?: number;
  roof?: number;
  height?: number;
  w?: number;
  h?: number;
  anchorX?: number;
  anchorY?: number;
  faces?: string[];
  uses?: Record<string, number>;
  material?: string;
  phase?: number;
  edges?: number;
  exists_now?: boolean;
  onWater?: boolean;
  /** How a building that is not a box stands (scripts/art/import_brief.py fits it so): a pole on its footprint's centre, a round tent on its inscribed circle. */
  shape?: 'pole' | 'round';
  essential?: boolean;
  cell?: [number, number];
  strip?: string;
  frame?: number;
  frames?: number;
}

interface Frame { x: number; y: number; w: number; h: number; anchorX: number; anchorY: number }
interface Manifest { zones: Record<string, { image: string; frames: Record<string, Frame>; delivered?: string[] }> }

const catalogue = JSON.parse(readFileSync(`${DIR}/catalogue.json`, 'utf8')) as { zone: string; palette: { vibrant: object; current: object; inks: string[] }; items: Item[] };
const items = catalogue.items;
const of = (group: string): Item[] => items.filter((e) => e.group === group);
const manifests = BANKS.map((bank) => JSON.parse(readFileSync(`godot/art/${bank}/manifest.json`, 'utf8')) as Manifest);
const SPRITE_DEFS = SPRITES as Record<string, SpriteDef>;

describe('the level 3 art brief', () => {
  it('names every key once, with a target, a file named after it, its x4 size and a certainty', () => {
    expect(items).toHaveLength(506);
    expect(new Set(items.map((e) => e.key.toLowerCase())).size).toBe(items.length);
    for (const e of items) {
      expect(TARGETS, e.key).toContain(e.target);
      expect(e.file, e.key).toBe(`${e.key}.png`);
      expect(e.size_x4, e.key).toEqual([e.size[0] * 4, e.size[1] * 4]);
      if (e.target === 'other') continue;
      expect(['KNOWN', 'LIKELY', 'CONJECTURE', 'ADAPTATION'], e.key).toContain(e.certainty);
      expect(['first', 'next', 'later'], e.key).toContain(e.priority);
      expect(e.depicts.length, e.key).toBeGreaterThan(10);
      if (['buildings', 'zone', 'floor', 'terrain'].includes(e.target)) expect(e.zone, e.key).toBe(catalogue.zone);
    }
    expect(catalogue.palette.inks).toEqual(['#0a5a5b', '#063f43', '#211b2b']);
  });

  it('frames every building by its footprint: w = 16(a+b), h = 8(a+b) + wall + roof, anchor (16a, h)', () => {
    const buildings = of('building');
    expect(buildings).toHaveLength(72);
    const known = BUILDINGS as Record<string, BuildingDef>;
    for (const e of buildings) {
      const [a, b] = e.footprint!;
      expect(e.height, e.key).toBe(e.wall! + e.roof!);
      expect(a + b, e.key).toBeLessThanOrEqual(12);
      expect(e.size, e.key).toEqual([16 * (a + b), 8 * (a + b) + e.height!]);
      expect([e.w, e.h], e.key).toEqual(e.size);
      expect(e.anchor, e.key).toEqual([16 * a, e.size[1]]);
      expect([e.anchorX, e.anchorY], e.key).toEqual(e.anchor);
      expect(e.faces, e.key).toHaveLength(2);
      expect(e.faces![0], e.key).toMatch(/^\+j face: .*LIT$/);
      expect(e.faces![1], e.key).toMatch(/^\+i face: .*SHADED$/);
      expect(e.out, e.key).toBe(`environment-ink*/${catalogue.zone}-buildings.png`);
      // Once the game has the kind (systems/world/buildings.ts), its footprint and height are the brief's.
      const def = known[e.key];
      if (def) expect([def.a, def.b, def.height], e.key).toEqual([a, b, e.height]);
      if (e.shape) expect(e.onWater, e.key).toBe(false); // a kind on water is a hull
    }
    // The kinds that are not a box (the importer fits them by their shape; their pages draw its guide).
    expect(buildings.filter((e) => e.shape === 'pole').map((e) => e.key)).toEqual(['vBannerBlue', 'vBannerGreen', 'vBannerRed']);
    expect(buildings.filter((e) => e.shape === 'round').map((e) => e.key)).toEqual(['vPavilionA']);
    expect(buildings.filter((e) => e.shape && !['pole', 'round'].includes(e.shape))).toEqual([]);
  });

  it('asks exactly the game\'s buildings of its zone, at their block\'s frame, and says where each one stands', () => {
    // The code is the truth (systems/world/buildings.ts): a kind added, resized or moved there is
    // fixed in catalogue.json, then python3 -I scripts/art/brief_pages.py redraws the pages.
    const known = BUILDINGS as Record<string, BuildingDef>;
    const zoneKinds = Object.keys(known).filter((k) => known[k]!.zone === catalogue.zone).sort();
    const buildings = of('building');
    expect(buildings.map((e) => e.key).sort()).toEqual(zoneKinds);
    const placed = new Map<string, Record<string, number>>();
    const maps = STORY_MAPS as Readonly<Record<string, { buildings?: readonly BuildingPlacement[] }>>;
    for (const [stage, map] of Object.entries(maps)) {
      for (const { kind } of map.buildings ?? []) {
        if (known[kind]!.zone !== catalogue.zone) continue;
        const uses = placed.get(kind) ?? {};
        uses[stage] = (uses[stage] ?? 0) + 1;
        placed.set(kind, uses);
      }
    }
    for (const e of buildings) {
      const def = known[e.key]!;
      const frame = blockFrame(def);
      expect({ footprint: e.footprint, height: e.height, size: e.size, anchor: e.anchor, w: e.w, h: e.h, anchorX: e.anchorX, anchorY: e.anchorY, onWater: e.onWater }, e.key).toEqual({
        footprint: [def.a, def.b],
        height: def.height,
        size: [frame.w, frame.h],
        anchor: [frame.anchorX, frame.anchorY],
        ...frame,
        onWater: !!def.water,
      });
      expect(e.uses ?? {}, `${e.key}: the stages that place it`).toEqual(placed.get(e.key) ?? {});
      // Unplaced on purpose: the fleet dressed for the departure, asked for 4.1.
      if (!placed.has(e.key)) {
        expect(e.key, 'a building no stage places').toMatch(/Dressed$/);
        expect(e.depicts, e.key).toContain('not placed in level 3: for 4.1');
      }
    }
  });

  it('redraws zone frames at the size and anchor they have in both banks', () => {
    const frames = of('zone frame');
    expect(frames).toHaveLength(25);
    for (const manifest of manifests) {
      const zone = manifest.zones[catalogue.zone]!;
      for (const e of frames) {
        const f = zone.frames[e.key];
        expect(f, e.key).toBeDefined();
        expect([f!.w, f!.h], e.key).toEqual(e.size);
        expect([f!.anchorX, f!.anchorY], e.key).toEqual(e.anchor);
      }
    }
  });

  it('gives every zone frame its room, the box its drawing fills in the atlas until one is delivered', () => {
    // The importer fits a zone frame drawn on any canvas but its exact multiples into its `room`
    // (scripts/art/import_brief.py, fit_room); the room is recorded once (--rooms), so a delivery in
    // other proportions does not shrink it for the next one.
    for (const e of items) expect(e.room === undefined || e.group === 'zone frame', `${e.key}: a room on a ${e.group}`).toBe(true);
    const zone = manifests[0]!.zones[catalogue.zone]!;
    const atlas = decodePng(`${BANKS[0]}/${zone.image}`);
    for (const e of of('zone frame')) {
      const [x0, y0, x1, y1] = e.room!;
      const [w, h] = e.size;
      expect(e.room, e.key).toHaveLength(4);
      expect(0 <= x0 && x0 < x1 && x1 <= w && 0 <= y0 && y0 < y1 && y1 <= h, `${e.key}: its room ${e.room} inside its ${w} x ${h} frame`).toBe(true);
      // Drawn at the room's x4, a canvas that is an exact multiple of the frame would be taken as drawn, not fitted.
      const [cw, ch] = [4 * (x1 - x0), 4 * (y1 - y0)];
      const whole = x0 === 0 && y0 === 0 && x1 === w && y1 === h;
      if (!whole) expect(cw % w === 0 && ch % h === 0 && cw / w === ch / h, `${e.key}: ${cw} x ${ch} is a multiple of its frame`).toBe(false);
      if ((zone.delivered ?? []).includes(e.key)) continue;
      const f = zone.frames[e.key]!;
      let box = [w, h, 0, 0];
      for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
          if (atlas.rgba[((f.y + y) * atlas.w + f.x + x) * 4 + 3]! < 128) continue;
          box = [Math.min(box[0]!, x), Math.min(box[1]!, y), Math.max(box[2]!, x + 1), Math.max(box[3]!, y + 1)];
        }
      }
      expect(e.room, `${e.key}: the box its drawing fills in ${BANKS[0]} (python3 -I scripts/art/import_brief.py --rooms)`).toEqual(box);
    }
  });

  it('asks floor frames by the carry rule\'s name, 32 x 16 at (16, 0), one essential phase per edge set', () => {
    const floors = of('floor');
    expect(floors).toHaveLength(321);
    const essential = new Map<string, number>();
    for (const e of floors) {
      expect(e.key, e.key).toBe(`floorArt_${e.material}_${e.phase}_${e.edges}`);
      expect(e.phase, e.key).toBeGreaterThanOrEqual(0);
      expect(e.phase, e.key).toBeLessThan(4);
      expect(e.edges, e.key).toBeGreaterThanOrEqual(0);
      expect(e.edges, e.key).toBeLessThan(16);
      expect([...e.size, ...e.anchor], e.key).toEqual([32, 16, 16, 0]);
      if (e.essential) essential.set(`${e.material}_${e.edges}`, (essential.get(`${e.material}_${e.edges}`) ?? 0) + 1);
      for (const manifest of manifests) {
        const zone = manifest.zones[catalogue.zone]!;
        // In the atlas now, or brought by a delivery since the brief was written.
        expect(e.key in zone.frames, e.key).toBe(e.exists_now! || (zone.delivered ?? []).includes(e.key));
      }
    }
    expect(floors.filter((e) => e.essential)).toHaveLength(108);
    expect([...essential.values()].every((n) => n === 1)).toBe(true);
    const sets = new Set(floors.map((e) => `${e.material}_${e.edges}`));
    expect(essential.size).toBe(sets.size);
  });

  it('places terrain cells where the terrain atlas has them (terrainArtworkFrames)', () => {
    const cells = of('terrain');
    expect(cells.map((e) => e.key).sort()).toEqual(Object.keys(terrainArtworkFrames).sort());
    for (const e of cells) {
      const f = terrainArtworkFrames[e.key]!;
      expect(e.cell, e.key).toEqual([f.x, f.y]);
      expect(e.size, e.key).toEqual([f.w, f.h]);
      expect(e.anchor, e.key).toEqual([f.anchorX, f.anchorY]);
    }
  });

  it('asks the exit thresholds at the landmark frame (72 x 68, anchor (36, 60))', () => {
    const pieces = of('landmark');
    expect(pieces.length).toBeGreaterThan(0);
    for (const e of pieces) {
      expect(EXIT_LANDMARK_FRAME_NAMES, e.key).toContain(e.key);
      expect([...e.size, ...e.anchor], e.key).toEqual([EXIT_LANDMARK_FRAME.w, EXIT_LANDMARK_FRAME.h, EXIT_LANDMARK_FRAME.anchorX, EXIT_LANDMARK_FRAME.anchorY]);
      expect(e.out, e.key).toBe('environment-ink*/landmarks.png');
    }
  });

  it('asks the kit pieces and the band frames at their sprites\' sizes, every frame of a strip', () => {
    for (const e of of('kit')) {
      const def = SPRITE_DEFS[e.key]!;
      expect(def, e.key).toBeDefined();
      expect([...e.size, ...e.anchor], e.key).toEqual([def.w, def.h, def.anchorX, def.anchorY]);
      expect(e.out, e.key).toBe(`sprites/world-props/${e.key}.png`);
    }
    const band = of('band');
    for (const strip of BAND_STRIP_KEYS) {
      const def = SPRITES[strip];
      const frames = band.filter((e) => e.strip === strip);
      expect(frames.map((e) => e.frame).sort(), strip).toEqual(Array.from({ length: def.variants }, (_, i) => i));
      for (const e of frames) {
        expect(e.key, strip).toBe(`${strip}_${e.frame}`);
        expect(e.frames, e.key).toBe(def.variants);
        expect([...e.size, ...e.anchor], e.key).toEqual([def.w, def.h, def.anchorX, def.anchorY]);
        expect(e.out, e.key).toBe(`sprites/band/${strip}.png`);
      }
    }
    expect(band).toHaveLength(BAND_STRIP_KEYS.reduce((n, k) => n + SPRITES[k].variants, 0));
  });

  it('has an overview of every stage its buildings stand on, of the stages as the game has them', () => {
    const drawn = JSON.parse(readFileSync(`${DIR}/overview/stages.json`, 'utf8')) as Record<
      string,
      { base: string; rows: string[]; buildings: BuildingPlacement[] }
    >;
    const stages = new Set(of('building').flatMap((e) => Object.keys(e.uses ?? {})));
    expect(stages.size).toBeGreaterThan(0);
    for (const key of stages) {
      expect(drawn[key], key).toBeDefined();
      expect(existsSync(`${DIR}/overview/${key}.png`), key).toBe(true);
    }
    const keys = new Set(of('building').map((e) => e.key));
    const maps = STORY_MAPS as Readonly<Record<string, { base: string; rows: readonly string[]; buildings?: readonly BuildingPlacement[] }>>;
    for (const [key, stage] of Object.entries(drawn)) {
      for (const p of stage.buildings) expect(keys.has(p.kind), `${key}: ${p.kind}`).toBe(true);
      // Once the game places the buildings, the overview shows its stage: after a stage changes,
      // python3 -I scripts/art/brief_overview.py draws it again.
      const game = maps[key];
      if (!game?.buildings?.length) continue;
      const stale = `overview/stages.json differs from the game's ${key}: run python3 -I scripts/art/brief_overview.py`;
      expect(stage.base, stale).toBe(game.base);
      expect(stage.rows, stale).toEqual([...game.rows]);
      expect(stage.buildings, stale).toEqual(game.buildings.map(({ kind, i, j }) => ({ kind, i, j })));
    }
  });

  it('has every page it names, and no other', () => {
    const pages = new Set(items.flatMap((e) => (e.page ? [e.page] : [])));
    for (const page of pages) expect(existsSync(`${DIR}/${page}`), page).toBe(true);
    for (const file of readdirSync(`${DIR}/pages`)) expect(pages.has(`pages/${file}`), file).toBe(true);
    for (const e of items) expect(e.page === null, e.key).toBe(e.target === 'other');
  });
});
