import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { CITY_BUILDINGS, CITY_SPOTS } from '../src/content/maps/cityPlan';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { CAST_RADIUS, type Point } from '../src/entities/actor';
import { BUILDINGS, CITY_ZONE, blockFrame, buildingFrame, buildingProblems, footprintTiles, isBuildingKind } from '../src/systems/world/buildings';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

/**
 * The big Constantinople (the `city` stage, DECISIONS.md "The big Constantinople"): its buildings
 * against its rows, the places its scenes name (cityPlan.ts, ch7.ts) and its drawings: labelled
 * blocks of the catalogue (systems/world/buildings.ts) until a bank delivers them.
 */
const def = STORY_MAPS.city;
const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
const map = new GameMap(level);
const fromStart = map.bfs(level.start.i, level.start.j);
const reachable = (p: Point) => fromStart[map.index(Math.floor(p.x), Math.floor(p.y))]! >= 0;
const marker = (m: string): Point => {
  const t = level.markers[m]!;
  return { x: t.i + 0.5, y: t.j + 0.5 };
};

/** Every named point of CITY_SPOTS, flattened: 'oath.p1', 'chests.0'... */
function spots(): Array<[string, Point]> {
  const out: Array<[string, Point]> = [];
  for (const [k, v] of Object.entries(CITY_SPOTS)) {
    if (Array.isArray(v)) v.forEach((p: Point, n) => out.push([`${k}.${n}`, p]));
    else if ('x' in v) out.push([k, v as Point]);
    else for (const [kk, p] of Object.entries(v as Record<string, Point>)) out.push([`${k}.${kk}`, p]);
  }
  return out;
}

describe('the big Constantinople: its buildings', () => {
  it('stands every building on its own rectangle of wall tiles inside the map', () => {
    expect(def.buildings).toBe(CITY_BUILDINGS);
    expect(buildingProblems(def.rows, CITY_BUILDINGS, CITY_ZONE)).toEqual([]);
    for (const b of CITY_BUILDINGS) expect(isBuildingKind(b.kind), b.kind).toBe(true);
  });

  it('has the landmarks the scenes look at, once each, and a pedestal the Hercules fits', () => {
    const count = (k: string) => CITY_BUILDINGS.filter((b) => b.kind === k).length;
    for (const k of ['hagiaSophia', 'hagiaEirene', 'boukoleon', 'hercules', 'carvedColumn', 'niketasHouse', 'quadrigaGate', 'porphyryColumn', 'pharos', 'mosque']) expect(count(k), k).toBe(1);
    expect(count('pedestal')).toBe(0);
    expect([BUILDINGS.pedestal.a, BUILDINGS.pedestal.b]).toEqual([BUILDINGS.hercules.a, BUILDINGS.hercules.b]);
  });

  it('draws many kinds of house', () => {
    const houses = CITY_BUILDINGS.filter((b) => !BUILDINGS[b.kind].landmark);
    expect(houses.length).toBeGreaterThan(300);
    expect(new Set(houses.map((b) => b.kind)).size).toBeGreaterThanOrEqual(30);
  });

  it('leaves the looked-at landmarks a square or a street in front of them', () => {
    // Each has walkable ground along its front (lit, +j, or shaded, +i) face: the player sees it whole.
    for (const k of ['hagiaSophia', 'hagiaEirene', 'boukoleon', 'hercules', 'carvedColumn', 'porphyryColumn', 'justinianColumn', 'quadrigaGate']) {
      const b = CITY_BUILDINGS.find((x) => x.kind === k)!;
      const d = BUILDINGS[b.kind];
      const front = footprintTiles(b).filter((t) => t.i === b.i + d.a - 1 || t.j === b.j + d.b - 1);
      const open = front.filter((t) => map.isWalkable(t.i + 1, t.j) || map.isWalkable(t.i, t.j + 1));
      expect(open.length, k).toBeGreaterThanOrEqual(Math.min(d.a, d.b));
    }
  });
});

describe('the big Constantinople: the places its scenes use', () => {
  it('has every marker on open ground the start reaches', () => {
    for (const m of ['S', '0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) {
      const p = m === 'S' ? { x: level.start.i + 0.5, y: level.start.j + 0.5 } : marker(m);
      expect(map.circleBlocked(p.x, p.y, CAST_RADIUS), m).toBe(false);
      expect(reachable(p), m).toBe(true);
    }
  });

  it('stands everyone its scenes place where a body fits, on ground the start reaches', () => {
    const wrong = spots().filter(([, p]) => map.circleBlocked(p.x, p.y, CAST_RADIUS) || !reachable(p));
    expect(wrong.map(([k]) => k)).toEqual([]);
    expect(spots().length).toBeGreaterThan(20);
  });

  it("opens Niketas's gate ('9') in a wall along j: the courtyard behind it at -i, the street at +i", () => {
    // The courtyard landmark of 7.5 (orientation NW) stands its posts at '9' + (0, -1.1) and
    // '9' + (-0.25, 0.9).
    const g = level.markers['9']!;
    expect(map.isWalkable(g.i, g.j - 1)).toBe(false);
    expect(map.isWalkable(g.i, g.j + 1)).toBe(false);
    expect(map.isWalkable(g.i - 1, g.j)).toBe(true);
    expect(map.isWalkable(g.i + 1, g.j)).toBe(true);
    // The courtyard is inside: the 7.4 look is there, and the only way in is the gate.
    const c = CITY_SPOTS.courtyard;
    const walls = new GameMap(parseAsciiMap(def.rows.map((r, j) => (j === g.j ? r.slice(0, g.i) + '%' + r.slice(g.i + 1) : r)), { base: def.base, requireExit: false }));
    expect(walls.bfs(level.start.i, level.start.j)[walls.index(Math.floor(c.x), Math.floor(c.y))]).toBe(-1);
  });

  it('keeps the 7.8 tableau inside the narrowest view, round the player', () => {
    const o = CITY_SPOTS.oath;
    const h = (p: Point) => p.x - p.y;
    const at = h(o.player);
    for (const [k, p] of Object.entries({ ...o, niketas: marker('9') })) expect(Math.abs(h(p) - at), k).toBeLessThanOrEqual(5);
    // The pilgrims wander by the houses (part of each disk blocked: tests/wanderActor.test.ts).
    for (const p of [o.p1, o.p2]) expect(map.circleBlocked(p.x, p.y, 1.2)).toBe(true);
  });

  it('walks every scripted straight line of 7.8 on open ground', () => {
    const o = CITY_SPOTS.oath;
    const lines: Array<[string, Point, Point]> = [
      ['jack to the house', o.jack, o.jackTo],
      ['the girl behind him', o.girl, o.jackTo],
      ['the girl back to her family', o.jackTo, o.girlBack],
      ['the girl back, from where she started', o.girl, o.girlBack],
    ];
    for (const [k, a, b] of lines) expect(map.lineClear(a.x, a.y, b.x, b.y, CAST_RADIUS), k).toBe(true);
  });

  it('keeps the 7.5 Doge within sight of his galley: the last chest by the Boukoleon harbour', () => {
    const last = CITY_SPOTS.chests[2];
    expect(Math.hypot(last.x - 23.5, last.y - 4.5)).toBeLessThan(7);
  });
});

describe('the big Constantinople: its drawings (labelled blocks until the art is delivered)', () => {
  type Frame = { x: number; y: number; w: number; h: number; anchorX: number; anchorY: number };
  const bank = (dir: string) => JSON.parse(readFileSync(new URL(`../public/${dir}/manifest.json`, import.meta.url), 'utf8')).zones.ch07_constantinople.buildings as { image: string; frames: Record<string, Frame> } | undefined;
  const banks = { ink: bank('environment-ink'), vibrant: bank('environment-ink-vibrant') };

  it('draws a delivered atlas (none yet) only on the catalogue footprints, in both banks alike', () => {
    // A bank's city atlas comes back through the zone's `buildings` entry (DECISIONS.md, "Art from
    // ChatGPT, maps by Claude"): the frame contract, the same shapes in both banks.
    for (const [name, b] of Object.entries(banks)) {
      if (!b) continue;
      for (const [k, f] of Object.entries(b.frames)) {
        // The city's own kinds only (each zone's supplement draws its own: systems/world/buildings.ts).
        expect(isBuildingKind(k) && BUILDINGS[k].zone === CITY_ZONE, `${name} ${k}`).toBe(true);
        const d = BUILDINGS[k as keyof typeof BUILDINGS];
        expect({ w: f.w, anchorX: f.anchorX, anchorY: f.anchorY }, `${name} ${k}`).toEqual({ w: buildingFrame(d, f.h).w, anchorX: buildingFrame(d, f.h).anchorX, anchorY: f.h });
      }
    }
    const shape = (b: typeof banks.ink) => b && Object.fromEntries(Object.entries(b.frames).map(([k, f]) => [k, [f.w, f.h, f.anchorX, f.anchorY]]));
    expect(shape(banks.ink)).toEqual(shape(banks.vibrant));
  });

  it('stands every building as tall as its drawing stood, so the scenes see what they saw', () => {
    // The heights of the city atlas's drawings (a frame's height less its footprint's diamond), kept
    // in the catalogue when the atlas went: the blocks hide, fade and leave in sight what they did.
    const tall = (k: keyof typeof BUILDINGS) => BUILDINGS[k].height;
    expect([tall('hagiaSophia'), tall('justinianColumn'), tall('palaceHall'), tall('h11c'), tall('low11e'), tall('yard22')]).toEqual([155, 182, 44, 80, 17, 58]);
    // The frames they stood in: the Great Church 251 px, the palace halls held to 100.
    expect([blockFrame(BUILDINGS.hagiaSophia).h, blockFrame(BUILDINGS.palaceHall).h]).toEqual([251, 100]);
  });
});
