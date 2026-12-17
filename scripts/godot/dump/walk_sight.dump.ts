/**
 * The walk's sight rules (src/story/walk/walkStep.ts `lineOfSight` and `canSee`; godot/src/story/walk/walk_step.gd
 * `WalkStep.line_of_sight`, `WalkStep.can_see`; godot/tests/unit/test_walk_step.gd), computed in the harness's Chromium
 * with the TS functions as they are. canSee reads only `sight`, `gx`, `gy` and `facing` of its actor: the dump hands it a
 * stand-in holding those four (the test sets them on a real Actor). The maps are built as story/engine/stage.ts builds a
 * stage's (`new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }))`).
 *
 * The maps: every story map a sighted actor stands on, and two with bushes. One actor of the campaign has a sight: 3.4's
 * guard on `lido` (src/content/campaign/chapters/ch3.ts: `g.sight = { range: 3, halfAngle: 0.5 }`, patrolling from
 * LIDO_PLACES.GUARD_A to GUARD_B); no errand gives one. `lido` has no bush (vines, trees, tents and stalls are its tall
 * props), so `lawn` (level 1's stage: 16 bushes, 13 trees) and `farms` (18 bushes, 96 trees, houses, stalls, palms)
 * carry the bush rules (the last two samples of a line may enter a bush; a point in a bush is hidden beyond
 * STORY.BUSH_HIDE).
 *
 * Only + - * /, the comparisons, Math.floor, Math.ceil and Math.hypot (V8's rule, JsMath.hypot its exact port) decide
 * lineOfSight, and canSee too except for `Math.cos(halfAngle)`, the cone's edge (JsMath.cos wraps Godot's cos, within an
 * ulp of Chromium's: README, D8).
 *
 * - `los_<map>`: lineOfSight(map, ax, ay, bx, by): rows [ax, ay, bx, by, seen (1/0)]. The pairs, in order: RANDOM ones
 *   (a anywhere on the map and a tile round it, b up to 10 tiles away at any angle); TALL ones (b in a tile with a tall
 *   prop, at its centre or anywhere inside, a 0.3 to 6 tiles off); GRID ones (integer and half coordinates round a tall
 *   prop, up to 5 tiles apart: tile edges and centres); EXACT ones (axis-aligned, a multiple of 0.25 apart: the sample
 *   count exact; a point with itself); on `lido` the guard's beat (9 points from GUARD_A to GUARD_B) to points along the
 *   bread seller's way (LIDO_PLACES.SEL, from MARKET).
 * - `see_<map>`: canSee for actor groups: [gx, gy, fx, fy, range, halfAngle, Math.cos(halfAngle), rows], each row
 *   [x, y, seen (1/0), edge (1/0)]; `edge` is 1 where the cone test decides near its edge (d > 0.8 and the point's cosine
 *   within 4 ulps of Math.cos(halfAngle)): the one place where Godot's cos may answer otherwise. The groups: on `lido`
 *   the guard at 9 points of his beat facing up and down it (range 3, half angle 0.5, as 3.4 has him), then sampled
 *   actors (a walkable tile's centre or a point in it; facing one of the 8 directions (dirToGridVector) or any angle;
 *   the range and half angle from RANGES and HALVES). The points of a group: random ones within its range and 1.5 tiles
 *   more, ones in tall-prop and bush tiles round it, ones exactly at the range and at 0.8 along the axes, the actor's own
 *   place, and ones on the cone's two edges (the facing turned by the half angle, at several distances). Then, on the
 *   maps with bushes, BUSH_EDGE groups (`bushEdges`): an actor exactly STORY.BUSH_HIDE from a bush's centre (Math.hypot
 *   gives BUSH_HIDE to the bit), facing it (range 3, half angle 0.5), with that point (in sight: `d > BUSH_HIDE` hides
 *   only beyond) and the point just beyond it (hidden).
 */
import { STORY } from "../../../src/config";
import { LIDO_PLACES } from "../../../src/content/maps/venicePlan";
import { STORY_MAPS, type StoryMap } from "../../../src/content/maps/storyMaps";
import type { Actor } from "../../../src/entities/actor";
import { DIRS8, dirToGridVector } from "../../../src/core/math/projection";
import { canSee, lineOfSight } from "../../../src/story/walk/walkStep";
import { parseAsciiMap } from "../../../src/systems/world/level";
import { GameMap } from "../../../src/systems/world/map";
import { d, fixture, inputs, type Fixture } from "./_lib";

const AREA = "walk_sight";
const SRC = "src/story/walk/walkStep.ts";
const MAPS = ["lido", "lawn", "farms"] as const;
const RANDOM = 360;
const TALL = 180;
const GRID = 140;
const EXACT = 50;
const RANGES = [3, 0, 0.8, 1.5, STORY.BUSH_HIDE, 5, 8];
const HALVES = [0.5, 0, 0.25, 1, Math.PI / 2, 2.5, Math.PI];
const GROUPS = 44;
const POINTS = 26;
const BUSH_EDGE = 10;

type P = { x: number; y: number };

const view = new DataView(new ArrayBuffer(8));
/** The next double above x (x finite and positive). */
function nextUp(x: number): number {
  view.setFloat64(0, x);
  view.setBigUint64(0, view.getBigUint64(0) + 1n);
  return view.getFloat64(0);
}

/** The gap between x and the next double away from zero (x finite). */
function ulp(x: number): number {
  const a = Math.abs(x);
  if (a === 0) return Number.MIN_VALUE;
  view.setFloat64(0, a);
  view.setBigUint64(0, view.getBigUint64(0) + 1n);
  return view.getFloat64(0) - a;
}

function mapOf(key: string): GameMap {
  const def: StoryMap = STORY_MAPS[key as keyof typeof STORY_MAPS];
  return new GameMap(
    parseAsciiMap(def.rows, { base: def.base, requireExit: false }),
  );
}

/** The tiles with a tall prop (bushes first when `bushes`), row by row. */
function tallTiles(map: GameMap, bushes: boolean): P[] {
  const out: P[] = [];
  for (let j = 0; j < map.height; j++)
    for (let i = 0; i < map.width; i++) {
      const p = map.propAt(i, j);
      if (p && p.info.tall && (!bushes || p.kind === "bush"))
        out.push({ x: i, y: j });
    }
  return out;
}

function walkableTiles(map: GameMap): P[] {
  const out: P[] = [];
  for (let j = 0; j < map.height; j++)
    for (let i = 0; i < map.width; i++)
      if (map.isWalkable(i, j)) out.push({ x: i, y: j });
  return out;
}

function losCases(key: string, map: GameMap, seed: number): unknown[] {
  const next = inputs(seed);
  const tall = tallTiles(map, false);
  const bushes = tallTiles(map, true);
  const pairs: [P, P][] = [];
  for (let k = 0; k < RANDOM; k++) {
    const a = {
      x: -1 + next() * (map.width + 2),
      y: -1 + next() * (map.height + 2),
    };
    const ang = next() * Math.PI * 2;
    const r = next() * 10;
    pairs.push([a, { x: a.x + Math.cos(ang) * r, y: a.y + Math.sin(ang) * r }]);
  }
  for (let k = 0; k < TALL; k++) {
    // Half of them into a bush where the map has some.
    const from = bushes.length && k % 2 === 0 ? bushes : tall;
    const t = from[Math.floor(next() * from.length)]!;
    const b =
      k % 3 === 0
        ? { x: t.x + 0.5, y: t.y + 0.5 }
        : { x: t.x + next(), y: t.y + next() };
    const ang = next() * Math.PI * 2;
    const r = 0.3 + next() * 5.7;
    pairs.push([{ x: b.x + Math.cos(ang) * r, y: b.y + Math.sin(ang) * r }, b]);
  }
  for (let k = 0; k < GRID; k++) {
    const t = tall[Math.floor(next() * tall.length)]!;
    const h = () => Math.floor(next() * 21) * 0.5 - 5;
    pairs.push([
      { x: t.x + h(), y: t.y + h() },
      { x: t.x + h(), y: t.y + h() },
    ]);
  }
  for (let k = 0; k < EXACT; k++) {
    const t = tall[Math.floor(next() * tall.length)]!;
    const a = {
      x: t.x + Math.floor(next() * 9) * 0.5 - 2,
      y: t.y + Math.floor(next() * 9) * 0.5 - 2,
    };
    const m = Math.floor(next() * 25) * 0.25 * (next() < 0.5 ? -1 : 1);
    pairs.push(
      k % 5 === 4
        ? [a, { x: a.x, y: a.y }]
        : k % 2 === 0
          ? [a, { x: a.x + m, y: a.y }]
          : [a, { x: a.x, y: a.y + m }],
    );
  }
  if (key === "lido") {
    const way: P[] = [LIDO_PLACES.MARKET, ...LIDO_PLACES.SEL];
    for (let s = 0; s <= 8; s++) {
      const g = {
        x: LIDO_PLACES.GUARD_A.x,
        y:
          LIDO_PLACES.GUARD_A.y +
          ((LIDO_PLACES.GUARD_B.y - LIDO_PLACES.GUARD_A.y) * s) / 8,
      };
      for (let n = 0; n + 1 < way.length; n++)
        for (let q = 0; q < 4; q++) {
          const u = next();
          pairs.push([
            g,
            {
              x: way[n]!.x + (way[n + 1]!.x - way[n]!.x) * u,
              y: way[n]!.y + (way[n + 1]!.y - way[n]!.y) * u,
            },
          ]);
        }
    }
  }
  return pairs.map(([a, b]) => [
    d(a.x),
    d(a.y),
    d(b.x),
    d(b.y),
    lineOfSight(map, a.x, a.y, b.x, b.y) ? 1 : 0,
  ]);
}

interface Group {
  gx: number;
  gy: number;
  fx: number;
  fy: number;
  range: number;
  half: number;
}

function seeRows(
  map: GameMap,
  g: Group,
  next: () => number,
  tall: P[],
): unknown[] {
  const a = {
    sight: { range: g.range, halfAngle: g.half },
    gx: g.gx,
    gy: g.gy,
    facing: { x: g.fx, y: g.fy },
  } as unknown as Actor;
  const pts: P[] = [];
  const reach = g.range + 1.5;
  for (let k = 0; k < POINTS; k++) {
    const ang = next() * Math.PI * 2;
    const r = Math.sqrt(next()) * reach;
    pts.push({ x: g.gx + Math.cos(ang) * r, y: g.gy + Math.sin(ang) * r });
  }
  // Tall props and bushes round him.
  const near = tall.filter(
    (t) => Math.hypot(t.x + 0.5 - g.gx, t.y + 0.5 - g.gy) <= reach + 1,
  );
  for (let k = 0; k < Math.min(near.length, 8); k++) {
    const t = near[Math.floor(next() * near.length)]!;
    pts.push(
      k % 2 === 0
        ? { x: t.x + 0.5, y: t.y + 0.5 }
        : { x: t.x + next(), y: t.y + next() },
    );
  }
  // Exactly at the range and at 0.8 along the axes, and his own place.
  for (const r of [g.range, 0.8, STORY.BUSH_HIDE])
    pts.push({ x: g.gx + r, y: g.gy }, { x: g.gx, y: g.gy - r });
  pts.push({ x: g.gx, y: g.gy });
  // On the cone's edges: the facing turned by the half angle.
  const base = Math.atan2(g.fy, g.fx);
  for (const r of [0.9, 1.7, Math.max(0.81, g.range * 0.6), g.range]) {
    for (const s of [1, -1]) {
      const t = base + s * g.half;
      pts.push({ x: g.gx + Math.cos(t) * r, y: g.gy + Math.sin(t) * r });
    }
  }
  const cosHalf = Math.cos(g.half);
  return pts.map((p) => {
    const dx = p.x - g.gx;
    const dy = p.y - g.gy;
    const dist = Math.hypot(dx, dy);
    const cos = (dx * g.fx + dy * g.fy) / (dist || 1);
    const edge =
      dist > 0.8 &&
      dist <= g.range &&
      Math.abs(cos - cosHalf) <= 4 * ulp(cosHalf)
        ? 1
        : 0;
    return [d(p.x), d(p.y), canSee(map, a, p.x, p.y) ? 1 : 0, edge];
  });
}

function seeCases(key: string, map: GameMap, seed: number): unknown[] {
  const next = inputs(seed);
  const tall = tallTiles(map, false);
  const walk = walkableTiles(map);
  const groups: Group[] = [];
  if (key === "lido") {
    for (let s = 0; s <= 8; s++) {
      const gy =
        LIDO_PLACES.GUARD_A.y +
        ((LIDO_PLACES.GUARD_B.y - LIDO_PLACES.GUARD_A.y) * s) / 8;
      for (const fy of [1, -1])
        groups.push({
          gx: LIDO_PLACES.GUARD_A.x,
          gy,
          fx: 0,
          fy,
          range: 3,
          half: 0.5,
        });
    }
  }
  for (let k = 0; k < GROUPS; k++) {
    const t = walk[Math.floor(next() * walk.length)]!;
    const at =
      k % 2 === 0
        ? { x: t.x + 0.5, y: t.y + 0.5 }
        : { x: t.x + next(), y: t.y + next() };
    let f: P;
    if (k % 3 === 0) {
      const ang = next() * Math.PI * 2;
      f = { x: Math.cos(ang), y: Math.sin(ang) };
    } else f = dirToGridVector(DIRS8[Math.floor(next() * 8)]!);
    const range =
      k < RANGES.length
        ? RANGES[k]!
        : RANGES[Math.floor(next() * RANGES.length)]!;
    const half =
      k < HALVES.length
        ? HALVES[k]!
        : k % 4 === 1
          ? next() * Math.PI
          : HALVES[Math.floor(next() * HALVES.length)]!;
    groups.push({ gx: at.x, gy: at.y, fx: f.x, fy: f.y, range, half });
  }
  const out: unknown[] = groups.map((g) => [
    d(g.gx),
    d(g.gy),
    d(g.fx),
    d(g.fy),
    d(g.range),
    d(g.half),
    d(Math.cos(g.half)),
    seeRows(map, g, next, tall),
  ]);
  return out.concat(bushEdges(map));
}

/**
 * BUSH_EDGE groups: the bush rule's boundary. For a bush's centre p, the first whole-degree angle from which an actor
 * 1.2 tiles off is exactly STORY.BUSH_HIDE away by Math.hypot (and sees p: the cone and the line clear), facing p; its
 * rows: p, and the point beyond p by the next doubles along the way (hidden, as the rule hides past BUSH_HIDE).
 */
function bushEdges(map: GameMap): unknown[] {
  const out: unknown[] = [];
  const R = STORY.BUSH_HIDE;
  for (const t of tallTiles(map, true)) {
    if (out.length >= BUSH_EDGE) break;
    const p = { x: t.x + 0.5, y: t.y + 0.5 };
    for (let deg = 0; deg < 360; deg++) {
      const th = (deg * Math.PI) / 180;
      const g = { x: p.x - Math.cos(th) * R, y: p.y - Math.sin(th) * R };
      const dx = p.x - g.x;
      const dy = p.y - g.y;
      if (Math.hypot(dx, dy) !== R) continue;
      const a = {
        sight: { range: 3, halfAngle: 0.5 },
        gx: g.x,
        gy: g.y,
        facing: { x: dx / R, y: dy / R },
      } as unknown as Actor;
      if (!canSee(map, a, p.x, p.y)) continue;
      let q = { x: p.x, y: p.y };
      while (Math.hypot(q.x - g.x, q.y - g.y) <= R)
        q = {
          x: dx > 0 ? nextUp(q.x) : -nextUp(-q.x),
          y: dy > 0 ? nextUp(q.y) : -nextUp(-q.y),
        };
      const rows = [p, q].map((v) => [
        d(v.x),
        d(v.y),
        canSee(map, a, v.x, v.y) ? 1 : 0,
        0,
      ]);
      out.push([
        d(g.x),
        d(g.y),
        d(dx / R),
        d(dy / R),
        3,
        d(0.5),
        d(Math.cos(0.5)),
        rows,
      ]);
      break;
    }
  }
  return out;
}

export function dump(): Fixture[] {
  const out: Fixture[] = [];
  MAPS.forEach((key, n) => {
    const map = mapOf(key);
    out.push(fixture(AREA, `los_${key}`, SRC, losCases(key, map, 9101 + n)));
    out.push(fixture(AREA, `see_${key}`, SRC, seeCases(key, map, 9201 + n)));
  });
  return out;
}
