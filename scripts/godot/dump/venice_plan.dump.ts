/**
 * Level 3's plan rules (tests/venicePlan.test.ts; godot/tests/unit/test_venice_plan.gd), computed in the harness's
 * Chromium with the TS as the TS test computes them: its `build()` (each stage's map, and its tall things as World
 * builds them for World.hidesSpot: the tall props, every column of every building at the size of its drawing (the
 * vibrant bank's, once delivered, else its labelled block), the wall blocks within two tiles of walkable ground),
 * `readable()`, `labelsSeen()` and `at()`, word for word. Only + - * /, the comparisons, Math.floor, Math.min, Math.max
 * and Math.abs make them (no transcendental maths): the Godot test compares every value exactly.
 *
 * - `labels`: the drawings delivered (`delivered`: the vibrant bank's buildings of the Venice zone, `other`: the current
 *   bank's, their kinds sorted), and per stage (venice, stMarks, lido) the ground tiles' bounds (`ground`: the
 *   MapRenderer bounds the test computes), `walkable` (World.walkableBounds(4) over them), `readable` (where a label can
 *   be read) as [x, y, w, h], and `rows`: labelsSeen's answer for each placement in order, [kind, i, j, text, ink, seen,
 *   shown].
 * - `places`: per stage, `places`: every marker and named place the first places test walks (S, the markers in the
 *   order of Object.keys, then placesOf), [name, x, y, walkable (1/0), reach (the start's BFS distance at its tile)];
 *   `spots`: every spot of LEVEL3_SPOTS, [name, who, clear, x, y, circleBlocked at clear + each of ROOM, hidesSpot for
 *   MAN[0], MAN[1] and CAST_BOX (1/0)]; `lines`: every segment of LEVEL3_LINES, [line name, who, from, to, lineClear at
 *   the body's radius + each of BODY (1/0)].
 * - `hides`: per stage, hidesSpot at SPOTS points drawn from `inputs(9301 + n)` anywhere on the map and a tile round
 *   it: [x, y, MAN[0], MAN[1], CAST_BOX (1/0)].
 * - `tableau`: the tableau tests' hidesSpot calls in their order: `dogs` [stage, man, box (0/1), scene, speaker, at,
 *   hidden (1/0)] and `checked`; `men` [stage, back, front, fbox, bbox, hidden] and `pairs`.
 * - `boundary`: World.hidesSpot on things made for its edges (a share of exactly STORY.SPOT_HIDDEN, a hair under and
 *   over it, a box not square, the depth tie broken by gx and by the subject's id, rects that only touch, a thing not
 *   fadeable, not alive, the player, ignored, the second thing of two): { name, subject [gx, gy, box x, y, w, h],
 *   things [gx, gy, depthBias, id, fadeable, alive, player, ignored, rect x, y, w, h], hidden }.
 * - `said`: the last test's lists from src/content/campaign/chapters/ch3.ts's text (Vite's `?raw`): `said` and `listed`.
 */
import { CAMERA, STORY } from '../../../src/config';
import { STORY_MAPS } from '../../../src/content/maps/storyMaps';
import {
  LEVEL3_LINES,
  LEVEL3_SAYS,
  LEVEL3_SPOTS,
  LIDO_PLACES,
  ST_MARKS_PLACES,
  VENICE_PLACES,
  type PlaceRef,
} from '../../../src/content/maps/venicePlan';
import { SPRITES, type SpriteKey } from '../../../src/core/assets/manifest';
import { drawBuildingPlaceholder, layoutLabel, type LabelFont } from '../../../src/core/assets/placeholders/buildingArt';
import { HUMAN_CAST } from '../../../src/core/assets/nativeCast';
import { gridToScreen } from '../../../src/core/math/projection';
import { World } from '../../../src/core/stage/world';
import { CAST_BOX, CAST_RADIUS } from '../../../src/entities/actor';
import { parseAsciiMap, type LevelData } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { Ground, PROP_SPRITE } from '../../../src/systems/world/tiles';
import {
  BUILDINGS,
  VENICE_ZONE,
  blockFrame,
  buildingPieces,
  footprintTiles,
  type BuildingKind,
  type BuildingPlacement,
} from '../../../src/systems/world/buildings';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'venice_plan';
const SRC = 'tests/venicePlan.test.ts';
const STAGES = ['venice', 'stMarks', 'lido'] as const;
type Stage = (typeof STAGES)[number];
const PLACES: Record<Stage, Record<string, unknown>> = { venice: VENICE_PLACES, stMarks: ST_MARKS_PLACES, lido: LIDO_PLACES };
/** circleBlocked at a spot's clear plus each of these (the test's own call first). */
const ROOM = [-0.05, 0, 0.5, 1.5];
/** lineClear at the body's radius plus each of these (the test's own call first). */
const BODY = [0, 0.25, 0.75, 1.5];
const SPOTS = 240;

type Box = { x: number; y: number; w: number; h: number };
type Thing = { gx: number; gy: number; depthBias: number; id: number; fadeable: boolean; alive: boolean; screenRect(): Box };

interface Built {
  level: LevelData;
  map: GameMap;
  buildings: readonly BuildingPlacement[];
  reach: Int32Array;
  hidesSpot: (x: number, y: number, box: Box) => boolean;
}

let delivered: Record<string, { w: number; h: number }> = {};
const drawing = (kind: BuildingKind) => delivered[kind] ?? blockFrame(BUILDINGS[kind]);

/** tests/venicePlan.test.ts `build`. */
function build(key: Stage): Built {
  const def = STORY_MAPS[key];
  const level = parseAsciiMap(def.rows, { base: def.base, requireExit: false });
  const map = new GameMap(level);
  const buildings = def.buildings ?? [];
  const things: Thing[] = [];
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

function nearWalkable(map: GameMap, i: number, j: number): boolean {
  for (let b = -2; b <= 2; b++) for (let a = -2; a <= 2; a++) if (map.isWalkable(i + a, j + b)) return true;
  return false;
}

let built = {} as Record<Stage, Built>;

/** tests/venicePlan.test.ts `at`. */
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

function placesOf(stage: Stage): Array<[string, { x: number; y: number }]> {
  return Object.entries(PLACES[stage]).flatMap(([name, v]) =>
    Array.isArray(v) ? v.map((p, k) => [`${name}${k}`, p] as [string, { x: number; y: number }]) : [[name, v as { x: number; y: number }]],
  );
}

const MAN = [HUMAN_CAST.venetian!.body!.box, HUMAN_CAST.knight!.body!.box];
const MAN_RADIUS = HUMAN_CAST.venetian!.body!.radius;
const GLYPHS: LabelFont = { advance: 8, cellH: 8, inked: (ch, x, y) => ch !== ' ' && x < 7 && y < 7 };
const rectRow = (r: Box) => [d(r.x), d(r.y), d(r.w), d(r.h)];

/** tests/venicePlan.test.ts `readable`, its intermediate bounds kept. */
function readable(stage: Stage): { ground: Box; walkable: Box; readable: Box } {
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
  const ground = { x: x0, y: y0, w: x1 - x0, h: y1 - y0 };
  const world = { map, mapRenderer: { bounds: ground } } as unknown as World;
  const b = World.prototype.walkableBounds.call(world, 4);
  const m = CAMERA.BOUNDS_MARGIN;
  const reach = CAMERA.STORY_TOP_REACH;
  const { VISIBLE_TOP, VISIBLE_BOTTOM } = STORY.GOAL_POINTER;
  const top = b.y - m - reach + VISIBLE_TOP;
  return { ground, walkable: b, readable: { x: b.x - m, y: top, w: b.w + 2 * m, h: b.y + b.h + m - VISIBLE_BOTTOM - top } };
}

/** tests/venicePlan.test.ts `labelsSeen`. */
function labelsSeen(placements: readonly BuildingPlacement[], view: Box): Array<{ p: BuildingPlacement; text: string[]; ink: number; seen: number; shown: number }> {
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

async function manifest(bank: string): Promise<{ zones: Record<string, { buildings?: { frames: Record<string, { w: number; h: number }> } }> }> {
  const res = await fetch(`/${bank}/manifest.json`);
  if (!res.ok) throw new Error(`venice_plan dump: public/${bank}/manifest.json: HTTP ${res.status}`);
  return res.json();
}

function labels(other: Record<string, unknown>): Fixture {
  const stages: Record<string, unknown> = {};
  for (const k of STAGES) {
    const r = readable(k);
    stages[k] = {
      ground: rectRow(r.ground),
      walkable: rectRow(r.walkable),
      readable: rectRow(r.readable),
      rows: labelsSeen(built[k].buildings, r.readable).map((l) => [l.p.kind, d(l.p.i), d(l.p.j), l.text, l.ink, l.seen, l.shown]),
    };
  }
  return fixture(AREA, 'labels', SRC, { delivered: Object.keys(delivered).sort(), other: Object.keys(other).sort(), stages });
}

const bit = (b: boolean) => (b ? 1 : 0);
const BOXES = [MAN[0]!, MAN[1]!, CAST_BOX];

function places(): Fixture {
  const out: Record<string, unknown> = {};
  for (const k of STAGES) {
    const { level, map, reach, hidesSpot } = built[k];
    const all: Array<[string, { x: number; y: number }]> = [
      ['S', at(k, 'S')],
      ...Object.keys(level.markers).map((m) => [m, at(k, m)] as [string, { x: number; y: number }]),
      ...placesOf(k),
    ];
    const placeRows = all.map(([name, p]) => {
      const i = Math.floor(p.x);
      const j = Math.floor(p.y);
      return [name, d(p.x), d(p.y), bit(map.isWalkable(i, j)), reach[map.index(i, j)]!];
    });
    const spots = LEVEL3_SPOTS[k].map((s) => {
      const p = at(k, s.name);
      return [s.name, s.who, d(s.clear), d(p.x), d(p.y), ...ROOM.map((r) => bit(map.circleBlocked(p.x, p.y, s.clear + r))), ...BOXES.map((b) => bit(hidesSpot(p.x, p.y, b)))];
    });
    const lines: unknown[] = [];
    for (const line of LEVEL3_LINES[k]) {
      const r = line.who === 'man' ? MAN_RADIUS : CAST_RADIUS;
      const pts = line.points.map((p) => at(k, p));
      for (let n = 1; n < pts.length; n++) {
        const [a, b] = [pts[n - 1]!, pts[n]!];
        lines.push([line.name, line.who, String(line.points[n - 1]), String(line.points[n]), ...BODY.map((e) => bit(map.lineClear(a.x, a.y, b.x, b.y, r + e)))]);
      }
    }
    out[k] = { places: placeRows, spots, lines };
  }
  return fixture(AREA, 'places', SRC, out);
}

function hides(): Fixture {
  const out: Record<string, unknown> = {};
  STAGES.forEach((k, n) => {
    const { map, hidesSpot } = built[k];
    const next = inputs(9301 + n);
    const rows: unknown[] = [];
    for (let s = 0; s < SPOTS; s++) {
      const x = -1 + next() * (map.width + 2);
      const y = -1 + next() * (map.height + 2);
      rows.push([d(x), d(y), ...BOXES.map((b) => bit(hidesSpot(x, y, b)))]);
    }
    out[k] = rows;
  });
  return fixture(AREA, 'hides', SRC, out);
}

/** The tableau tests' hidesSpot calls (tests/venicePlan.test.ts, 'level 3: who speaks where'). */
function tableau(): Fixture {
  const dogsOut: unknown[] = [];
  let checked = 0;
  for (const k of STAGES) {
    const dogs = new Set(LEVEL3_SPOTS[k].filter((s) => s.who === 'dog').map((s) => s.name));
    for (const man of LEVEL3_SPOTS[k].filter((s) => s.who === 'man' && s.scenes?.length)) {
      const p = at(k, man.name);
      const s0 = gridToScreen(p.x, p.y);
      MAN.forEach((box, b) => {
        const entity = { gx: p.x, gy: p.y, depthBias: 0, id: 0, fadeable: true, alive: true, screenRect: () => ({ x: s0.x + box.x, y: s0.y + box.y, w: box.w, h: box.h }) };
        const world = { entities: [entity], player: null } as unknown as World;
        for (const say of LEVEL3_SAYS[k]) {
          if (!man.scenes!.includes(say.scene) || typeof say.at !== 'string' || !dogs.has(say.at)) continue;
          const dd = at(k, say.at);
          checked++;
          dogsOut.push([k, man.name, b, say.scene, say.speaker, say.at, bit(World.prototype.hidesSpot.call(world, dd.x, dd.y, CAST_BOX))]);
        }
      });
    }
  }
  const menOut: unknown[] = [];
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
        MAN.forEach((fbox, f) =>
          MAN.forEach((bbox, b) => {
            const entity = { gx: p.x, gy: p.y, depthBias: 0, id: 0, fadeable: true, alive: true, screenRect: () => ({ x: s0.x + fbox.x, y: s0.y + fbox.y, w: fbox.w, h: fbox.h }) };
            const world = { entities: [entity], player: null } as unknown as World;
            menOut.push([k, back.name, front.name, f, b, bit(World.prototype.hidesSpot.call(world, q.x, q.y, bbox))]);
          }),
        );
      }
  }
  return fixture(AREA, 'tableau', SRC, { dogs: dogsOut, checked, men: menOut, pairs });
}

/** A thing of a boundary case: [gx, gy, depthBias, id, fadeable, alive, player, ignored, rect]. */
type Made = { gx: number; gy: number; depthBias: number; id: number; fadeable: boolean; alive: boolean; player: boolean; ignored: boolean; rect: Box };

function thing(gx: number, gy: number, rect: Box, more: Partial<Made> = {}): Made {
  return { gx, gy, depthBias: 0, id: 1, fadeable: true, alive: true, player: false, ignored: false, rect, ...more };
}

/** World.hidesSpot at its edges (see the header). The subject stands at (10.25, 7.5): screen (44, 142). */
function boundary(): Fixture {
  const gx = 10.25;
  const gy = 7.5;
  const s = gridToScreen(gx, gy);
  const sq = { x: -10, y: -20, w: 20, h: 20 }; // 400 px: a quarter is 100
  const rx = s.x + sq.x;
  const ry = s.y + sq.y;
  const cast = CAST_BOX; // 30 x 35 = 1050 px: a quarter is 262.5
  const cx = s.x + cast.x;
  const cy = s.y + cast.y;
  const front = (more: Partial<Made> = {}) => ({ gx: gx + 1, gy: gy, ...more });
  const cases: Array<{ name: string; box: Box; things: Made[] }> = [];
  const add = (name: string, box: Box, things: Made[]) => cases.push({ name, box, things });
  const f = front();
  add('a quarter exactly', sq, [thing(f.gx, f.gy, { x: rx + 10, y: ry + 10, w: 30, h: 30 })]);
  add('a hair under a quarter', sq, [thing(f.gx, f.gy, { x: rx + 10, y: ry + 10 + 1e-9, w: 30, h: 30 })]);
  add('a hair over a quarter', sq, [thing(f.gx, f.gy, { x: rx + 10 - 1e-9, y: ry + 10, w: 30, h: 30 })]);
  add('a quarter from the left and above', sq, [thing(f.gx, f.gy, { x: rx - 20, y: ry - 20, w: 30, h: 30 })]);
  add('a quarter inside', sq, [thing(f.gx, f.gy, { x: rx + 5, y: ry + 5, w: 10, h: 10 })]);
  add('a tall strip a quarter wide', sq, [thing(f.gx, f.gy, { x: rx + 15, y: ry - 50, w: 5, h: 100 })]);
  add('a tall strip a hair narrower', sq, [thing(f.gx, f.gy, { x: rx + 15 + 1e-9, y: ry - 50, w: 5 - 1e-9, h: 100 })]);
  add('CAST_BOX: a quarter exactly (7.5 wide)', cast, [thing(f.gx, f.gy, { x: cx + 22.5, y: cy - 10, w: 20, h: 60 })]);
  add('CAST_BOX: a quarter exactly (8.75 high)', cast, [thing(f.gx, f.gy, { x: cx - 5, y: cy + 26.25, w: 40, h: 20 })]);
  add('CAST_BOX: 240 of 1050 px (8 high, whole width)', cast, [thing(f.gx, f.gy, { x: cx - 5, y: cy + 27, w: 40, h: 20 })]);
  add('CAST_BOX: 270 of 1050 px (9 high, whole width)', cast, [thing(f.gx, f.gy, { x: cx - 5, y: cy + 26, w: 40, h: 20 })]);
  add('CAST_BOX: 7 wide, whole height (245 px)', cast, [thing(f.gx, f.gy, { x: cx + 23, y: cy - 10, w: 20, h: 60 })]);
  add('CAST_BOX: 8 wide, whole height (280 px)', cast, [thing(f.gx, f.gy, { x: cx + 22, y: cy - 10, w: 20, h: 60 })]);
  add('touching on the right', sq, [thing(f.gx, f.gy, { x: rx + 20, y: ry - 10, w: 30, h: 40 })]);
  add('touching below', sq, [thing(f.gx, f.gy, { x: rx - 10, y: ry + 20, w: 40, h: 30 })]);
  add('covering it whole', sq, [thing(f.gx, f.gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 })]);
  add('behind it', sq, [thing(gx - 1, gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 })]);
  add('level with it, gx ahead', sq, [thing(gx + 0.5, gy - 0.5, { x: rx - 5, y: ry - 5, w: 30, h: 30 })]);
  add('level with it, gx behind', sq, [thing(gx - 0.5, gy + 0.5, { x: rx - 5, y: ry - 5, w: 30, h: 30 })]);
  add('within EPS of its depth, gx ahead', sq, [thing(gx + 0.5, gy - 0.5 + 5e-7, { x: rx - 5, y: ry - 5, w: 30, h: 30 })]);
  add('within EPS in front, gx behind', sq, [thing(gx - 0.5, gy + 0.5 + 5e-7, { x: rx - 5, y: ry - 5, w: 30, h: 30 })]);
  add('just past EPS in front, gx behind', sq, [thing(gx - 0.5, gy + 0.5 + 2e-6, { x: rx - 5, y: ry - 5, w: 30, h: 30 })]);
  add('on its very spot (its id the larger)', sq, [thing(gx, gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 }, { id: 3 })]);
  add('on its very spot, a depth bias in front', sq, [thing(gx, gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 }, { depthBias: 0.1 })]);
  add('a depth bias behind', sq, [thing(gx + 0.05, gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 }, { depthBias: -0.1 })]);
  add('not fadeable', sq, [thing(f.gx, f.gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 }, { fadeable: false })]);
  add('not alive', sq, [thing(f.gx, f.gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 }, { alive: false })]);
  add('the player', sq, [thing(f.gx, f.gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 }, { player: true })]);
  add('ignored', sq, [thing(f.gx, f.gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 }, { ignored: true })]);
  add('the second of two', sq, [
    thing(f.gx, f.gy, { x: rx + 15, y: ry + 15, w: 30, h: 30 }, { id: 1 }),
    thing(f.gx + 0.5, f.gy, { x: rx - 5, y: ry + 10, w: 30, h: 30 }, { id: 2 }),
  ]);
  add('two that each cover less', sq, [
    thing(f.gx, f.gy, { x: rx - 5, y: ry - 5, w: 14, h: 14 }, { id: 1 }),
    thing(f.gx + 0.5, f.gy, { x: rx + 11, y: ry + 11, w: 15, h: 15 }, { id: 2 }),
  ]);
  add('ignored, then one in front', sq, [
    thing(f.gx, f.gy, { x: rx - 5, y: ry - 5, w: 30, h: 30 }, { id: 1, ignored: true }),
    thing(f.gx + 0.5, f.gy, { x: rx + 10, y: ry + 10, w: 30, h: 30 }, { id: 2 }),
  ]);
  const rows = cases.map((c) => {
    const things: Thing[] = c.things.map((m) => ({ gx: m.gx, gy: m.gy, depthBias: m.depthBias, id: m.id, fadeable: m.fadeable, alive: m.alive, screenRect: () => m.rect }));
    const player = things.find((_, n) => c.things[n]!.player) ?? null;
    const ignore = things.filter((_, n) => c.things[n]!.ignored);
    const world = { entities: things, player } as unknown as World;
    const hidden = World.prototype.hidesSpot.call(world, gx, gy, c.box, ignore as never);
    return {
      name: c.name,
      subject: [d(gx), d(gy), d(c.box.x), d(c.box.y), d(c.box.w), d(c.box.h)],
      things: c.things.map((m) => [d(m.gx), d(m.gy), d(m.depthBias), m.id, bit(m.fadeable), bit(m.alive), bit(m.player), bit(m.ignored), ...rectRow(m.rect)]),
      hidden: bit(hidden),
    };
  });
  return fixture(AREA, 'boundary', 'src/core/stage/world.ts', rows);
}

/** The last test's lists from ch3.ts's text. */
function said(src: string): Fixture {
  const scenes = src.split(/\bid: '(3\.\d)'/);
  const saidList: string[] = [];
  for (let n = 1; n < scenes.length; n += 2) {
    for (const m of scenes[n + 1]!.matchAll(/(?<![.\w])say\('(\w+)',\s*(['"])(.*?)\2/g)) {
      if (m[1] === 'zampano' || m[1] === 'voice') continue;
      saidList.push(`${scenes[n]} ${m[1]} ${m[3]}`);
    }
  }
  const listed = STAGES.flatMap((k) => LEVEL3_SAYS[k])
    .filter((s) => s.text && !/^(crowd|cantor|council)/.test(s.speaker))
    .map((s) => `${s.scene} ${s.speaker} ${s.text.split('...')[0]!.trim()}`);
  return fixture(AREA, 'said', 'src/content/campaign/chapters/ch3.ts', { said: saidList, listed });
}

export async function dump(): Promise<Fixture[]> {
  delivered = (await manifest('environment-ink-vibrant')).zones[VENICE_ZONE]!.buildings?.frames ?? {};
  const other = (await manifest('environment-ink')).zones[VENICE_ZONE]!.buildings?.frames ?? {};
  built = Object.fromEntries(STAGES.map((k) => [k, build(k)])) as Record<Stage, Built>;
  const src = ((await import(/* @vite-ignore */ '/src/content/campaign/chapters/ch3.ts?raw')) as { default: string }).default;
  return [labels(other), places(), hides(), tableau(), boundary(), said(src)];
}
