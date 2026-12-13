import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { CITY_BUILDINGS, CITY_SPOTS } from '../src/content/maps/cityPlan';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import { CAST_RADIUS, type Point } from '../src/entities/actor';
import { BUILDINGS, buildingFrame, buildingProblems, footprintTiles, isBuildingKind } from '../src/systems/world/buildings';
import { parseAsciiMap } from '../src/systems/world/level';
import { decodePng } from './pngPixels';
import { GameMap } from '../src/systems/world/map';

/**
 * The big Constantinople (the `city` stage, DECISIONS.md "The big Constantinople"): its buildings
 * against its rows, the places its scenes name (cityPlan.ts, ch7.ts) and the city atlas of both
 * art banks against the catalogue (systems/world/buildings.ts).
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
    expect(buildingProblems(def.rows, CITY_BUILDINGS)).toEqual([]);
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

describe('the big Constantinople: the city atlas of both art banks', () => {
  type Frame = { x: number; y: number; w: number; h: number; anchorX: number; anchorY: number };
  const bank = (dir: string) => JSON.parse(readFileSync(new URL(`../public/${dir}/manifest.json`, import.meta.url), 'utf8')).zones.ch07_constantinople.buildings as { image: string; frames: Record<string, Frame> } | undefined;
  const banks = { ink: bank('environment-ink'), vibrant: bank('environment-ink-vibrant') };

  it('draws every building of the catalogue in both banks, on the footprint the catalogue gives', () => {
    for (const [name, b] of Object.entries(banks)) {
      expect(b, name).toBeDefined();
      expect(Object.keys(b!.frames).sort(), name).toEqual(Object.keys(BUILDINGS).sort());
      for (const [k, f] of Object.entries(b!.frames)) {
        const d = BUILDINGS[k as keyof typeof BUILDINGS];
        expect({ w: f.w, anchorX: f.anchorX, anchorY: f.anchorY }, `${name} ${k}`).toEqual({ w: buildingFrame(d, f.h).w, anchorX: buildingFrame(d, f.h).anchorX, anchorY: f.h });
      }
    }
  });

  it('gives both banks the same shapes (only the colours differ)', () => {
    const shape = (b: typeof banks.ink) => Object.fromEntries(Object.entries(b!.frames).map(([k, f]) => [k, [f.w, f.h, f.anchorX, f.anchorY]]));
    expect(shape(banks.ink)).toEqual(shape(banks.vibrant));
  });

  it('stands every building on its whole footprint, so no ground shows where he cannot walk', () => {
    // The footprint blocks whole tiles: a drawing inset in it would leave ground that looks walkable
    // and is not. A solid on its whole footprint hides all of the footprint's ground diamond.
    for (const [name, dir] of [['ink', 'environment-ink'], ['vibrant', 'environment-ink-vibrant']] as const) {
      const b = banks[name]!;
      const img = decodePng(`${dir}/${b.image}`);
      for (const [k, f] of Object.entries(b.frames)) {
        const { a, b: bb } = BUILDINGS[k as keyof typeof BUILDINGS];
        // The diamond's corners in frame px: back, right, front (the anchor), left.
        const P: Array<[number, number]> = [[16 * bb, f.h - 8 * (a + bb)], [16 * (a + bb), f.h - 8 * bb], [16 * a, f.h], [0, f.h - 8 * a]];
        const inside = (x: number, y: number) => P.every(([x1, y1], n) => {
          const [x2, y2] = P[(n + 1) % 4]!;
          return (x2 - x1) * (y - y1) - (y2 - y1) * (x - x1) >= 0;
        });
        let all = 0;
        let covered = 0;
        for (let y = f.h - 8 * (a + bb); y < f.h; y++) {
          for (let x = 0; x < f.w; x++) {
            if (!inside(x + 0.5, y + 0.5)) continue;
            all++;
            if (img.rgba[((f.y + y) * img.w + f.x + x) * 4 + 3]! > 0) covered++;
          }
        }
        expect(covered / all, `${name} ${k}: ${all - covered} px of its footprint's ground show`).toBeGreaterThanOrEqual(0.97);
      }
    }
  });
});
