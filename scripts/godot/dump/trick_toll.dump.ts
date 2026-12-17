/**
 * The dirty trick's and the toll's fixtures (godot/src/systems/combat/dirty_trick.gd and toll.gd;
 * godot/tests/unit/test_dirty_trick.gd and test_toll.gd), computed in the harness's Chromium with
 * src/systems/combat/dirtyTrick.ts and src/systems/combat/toll.ts. Every input is stored (the doubles by `d`); the
 * random ones come from `inputs(seed)`. trickSpot and tollTarget turn their bearings with Math.atan2, Math.cos and
 * Math.sin (the platform's maths in Godot): the spots and stands they return are compared within 4 ulps, the stores
 * they pick (copies of the inputs) and null exactly. Everything else is + - * /, the comparisons, Math.max and
 * Math.hypot (V8's rule, JsMath.hypot its exact port), compared exactly.
 *
 * - `spots_field`, `spots_decks`: the TS tests' FIELD and DECKS (tests/dirtyTrick.test.ts); `spots_deck_to_deck`,
 *   `spots_tourney`: the stages of the 4.3 errand (Watson's trick) and the 2.2 errand (Bagnaskiz's toll), parsed as
 *   story/engine/stage.ts parses them (`parseAsciiMap(rows, { base, requireExit: false })`). { width, height, sets,
 *   rows }: SETS sets { c: [x, y], stores: [[x, y]], piles: [[x, y]] } round a centre c on a 1/8 lattice, the stores in
 *   pairs mirrored round c or swapped (x for y) and kept on walkable tiles: on c, a pair is a tie of the nearest-first
 *   sort (the walk's order must hold), and the piles are mirrored the same way; then the crowd, 36 or more stores in
 *   fours mirrored round its centre 2.5 to 4.4 tiles off (ties among more than 16 stores: where an unstable sort
 *   shows). ROWS rows per set [from x, y, p x, y, set, piles (0: none, 1: the set's), trickSpot (null or [spot x, y,
 *   target x, y]), tollTarget (null or [target x, y, stand x, y])], Zampanò (p) on c in every other row (every row of
 *   the crowd), else within 2.5 tiles of it; his feet (from) 1.5 to 5.5 tiles from p (within 0.5 of it in the
 *   crowd). FIELD's adds `edges`: rows [label, from x, y, p x, y, stores, piles, trick, toll] at the boundaries,
 *   each followed by its twin a double past it (label + '+'), whose answer the dump checks differs:
 *   'reach' (the store exactly REACH from his feet: both functions), 'target_min' (exactly TARGET_MIN from Zampanò:
 *   both), 'seen' (the store exactly SEEN from Zampanò: the toll), 'tie' (two stores at one distance from Zampanò,
 *   both his: the twin lists them the other way round, and the first in the list wins), 'clear' and 'seen_spot' (the
 *   spot exactly CLEAR and SEEN from him: the trick), 'pile_gap' (a pile exactly PILE_GAP from the spot), 'beside'
 *   (another store exactly BESIDE - 1e-6 from the spot). The spots there lie on Zampanò's bearing 0 (Math.atan2(0,
 *   x > 0) is 0, its cosine 1 and sine 0 on every platform), so each distance is the TS's arithmetic exactly; found
 *   by search.
 * - `busy`: othersBusy over BUSY lists [[foes (null, or [routed, rush phase, trick phase, toll phase], each phase null
 *   when the foe has none)], me (an index in the list, or -1: a foe not in it), result].
 * - `trick`: { spots: SPOTS ([spot x, y, target x, y]), traces }: a scripted trace (every event and every boundary of
 *   stepTrick met exactly: the clock ending exactly in each phase, Zampanò exactly MIN away, a shove exactly
 *   SPOT_SLACK from where he squats, no piles left, a squat on the step the trot runs out, a routed foe), then
 *   TRACES traces of STEPS steps of a tricking foe (newFoe(hp) with newTrick(), as combat.ts arms one), his feet
 *   trotting to the spot at SPEED (arrived within 0.15 tiles, as the goto), shoved now and then while he squats. Each
 *   step: an action on the foe (act: '' none, 'bark' damageFoe(BARK, not interrupting), 'sword' damageFoe(SWORD),
 *   'stagger' staggerFoe(a), 'windup' f.windup = a, 'left' k.left = a, 'rearm' k.left = PILES (a knockdown), 'route'
 *   f.routed = true), then the step as combat.ts makes it (a trick not 'ready': stepTrick alone; else stepFoe and
 *   stepTrick when that gave 'none'; a routed foe: stepTrick alone, to see it does nothing), its `spot` giving
 *   SPOTS[k] (k < 0: null). Rows [dt, dist, engaged, quiet, at x, at y, spot k, targetThere, arrived, act, a, stepFoe
 *   event ('': not called), stepTrick event ('': not called), spots asked so far, phase, t, spot x, y, target x, y,
 *   k.at x, y, left, stun, cooldown, windup, hp, routed]; each trace { hp, first (the trick's t at the start), rows }.
 * - `toll`: { picks: PICKS ([target x, y, stand x, y]), traces }: the same for stepToll (a scripted trace: the clock
 *   ending exactly, MIN exactly, a shove exactly SPOT_SLACK, Zampanò exactly PICKUP_RADIUS from the store, the store
 *   gone and closed, the order of the checks on one step (a stagger, a shove, Zampanò on the store, closed); then
 *   TRACES traces), Zampanò wandering round the store. Rows
 *   [dt, dist, engaged, quiet, at x, at y, player x, y, pick k, store, arrived, act, a, stepFoe event, stepToll event,
 *   picks asked so far, phase, t, target x, y, stand x, y, k.at x, y, stun, cooldown, windup, hp, routed].
 * - `piles`: stepPile over PILE_SEQS sequences { at: [x, y], inside (at the start), steps: [[gx, gy, free, entered,
 *   inside]] }: his feet walking in and out of the pile (exactly CONTACT away on an axis now and then), free mostly.
 * - `spare`: { up: UP (Math.atan2(-1, -1), compared within 4 ulps), spareFor: [[remaining, need, collected, result]]
 *   over a grid (and fractions and negatives), tollAllowed: [[spare, taken, 0/1]] over a grid with KEEP and TAKES
 *   exactly and a double past them, views: [{ view: [x, y, w, h], points: [[x, y]], kept: [indices, in order] }]:
 *   storesInView over views (the TS test's, negative and fractional corners, one narrower than 2 VIEW_INSET, one of no
 *   size) and points whose screen point lies exactly on each inset edge, a quarter pixel either side, and anywhere. }
 */
import { COMBAT, STORY } from '../../../src/config';
import { STORY_MAPS, type StoryMap } from '../../../src/content/maps/storyMaps';
import { gridToScreen } from '../../../src/core/math/projection';
import { damageFoe, newFoe, staggerFoe, stepFoe, type Foe } from '../../../src/systems/combat';
import { newRush, type Point, type RushPhase } from '../../../src/systems/combat/cutOff';
import { newTrick, othersBusy, stepPile, stepTrick, trickSpot, type Pile, type Trick, type TrickInput, type TrickPhase } from '../../../src/systems/combat/dirtyTrick';
import { newToll, spareFor, stepToll, storesInView, tollAllowed, tollTarget, type Toll, type TollInput, type TollPhase, type TollStore } from '../../../src/systems/combat/toll';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'trick_toll';
const TRICK_SOURCE = 'src/systems/combat/dirtyTrick.ts';
const TOLL_SOURCE = 'src/systems/combat/toll.ts';
const TR = COMBAT.TRICK;
const TL = COMBAT.TOLL;
const DT = 1 / 60;

const SETS = 10;
const ROWS = 18;
const BUSY = 300;
const TRACES = 6;
const STEPS = 180;
const PILE_SEQS = 6;
const PILE_STEPS = 120;

type Next = () => number;
type Spot = { spot: Point; target: Point };
type Target = { target: Point; stand: Point };
const pick = <T>(next: Next, a: readonly T[]): T => a[Math.floor(next() * a.length)]!;
const b01 = (x: boolean): number => (x ? 1 : 0);
const pt = (p: Point): unknown[] => [d(p.x), d(p.y)];
const pts = (a: readonly Point[]): unknown[] => a.map(pt);
const trickOut = (r: Spot | null): unknown => (r === null ? null : [d(r.spot.x), d(r.spot.y), d(r.target.x), d(r.target.y)]);
const tollOut = (r: Target | null): unknown => (r === null ? null : [d(r.target.x), d(r.target.y), d(r.stand.x), d(r.stand.y)]);
const eighth = (x: number): number => Math.round(x * 8) / 8;
const dist = (a: Point, b: Point): number => Math.hypot(a.x - b.x, a.y - b.y);

const bitsView = new DataView(new ArrayBuffer(8));
/** The next double above x (x finite). */
function nextUp(x: number): number {
  if (x === 0) return Number.MIN_VALUE;
  bitsView.setFloat64(0, x);
  const b = bitsView.getBigUint64(0);
  bitsView.setBigUint64(0, x > 0 ? b + 1n : b - 1n);
  return bitsView.getFloat64(0);
}
/** The next double below x (x finite). */
const nextDown = (x: number): number => -nextUp(-x);

/** tests/dirtyTrick.test.ts's FIELD: an open field 20 × 8 with a wall in the middle of its lower half. */
const FIELD_ROWS = [
  '######################',
  '#S...................#',
  '#....................#',
  '#....................#',
  '#....................#',
  '#..........#.........#',
  '#..........#.........#',
  '#..........#.........#',
  '#..........#........E#',
  '######################',
];

/** tests/dirtyTrick.test.ts's DECKS: two decks joined by a gangplank two tiles wide over deep water. */
const DECKS_ROWS = [
  '##############',
  '#S...~~~~....#',
  '#....~~~~....#',
  '#....^^^^....#',
  '#....^^^^....#',
  '#....~~~~....#',
  '#....~~~~...E#',
  '##############',
];

const mapOf = (rows: string[]): GameMap => new GameMap({ def: { id: 't' } as never, ...parseAsciiMap(rows) });

function stageMap(key: string): GameMap {
  const def = (STORY_MAPS as unknown as Record<string, StoryMap>)[key]!;
  return new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
}

// --- spots ------------------------------------------------------------------------------------------------------------

type StoreSet = { c: Point; stores: Point[]; piles: Point[] };

const walkableAt = (map: GameMap, p: Point): boolean => map.isWalkable(Math.floor(p.x), Math.floor(p.y));

/** A pair of offsets round a centre: (dx, dy) and its mirror (or its swap). */
function pair(next: Next, rMin: number, rMax: number): Point[] {
  const r = rMin + next() * (rMax - rMin);
  const a = next() * 2 * Math.PI;
  const dx = eighth(Math.cos(a) * r);
  const dy = eighth(Math.sin(a) * r);
  const how = Math.floor(next() * 4);
  const twin = how === 0 ? { x: -dx, y: dy } : how === 1 ? { x: dx, y: -dy } : how === 2 ? { x: -dx, y: -dy } : { x: dy, y: dx };
  return [{ x: dx, y: dy }, twin];
}

function storeSet(next: Next, map: GameMap): StoreSet {
  let c: Point | null = null;
  while (c === null) {
    const i = Math.floor(next() * map.width);
    const j = Math.floor(next() * map.height);
    if (!map.isWalkable(i, j)) continue;
    let open = 0;
    for (let b = -2; b <= 2; b++) for (let a = -2; a <= 2; a++) if (map.isWalkable(i + a, j + b)) open++;
    if (open >= 18) c = { x: i + eighth(next() * 0.875), y: j + eighth(next() * 0.875) };
  }
  const centre = c;
  const stores: Point[] = [];
  const pairs = 2 + Math.floor(next() * 4);
  for (let k = 0; k < pairs; k++) {
    for (const o of pair(next, 1.25, 6)) {
      const s = { x: centre.x + o.x, y: centre.y + o.y };
      if (walkableAt(map, s)) stores.push(s);
    }
  }
  const piles: Point[] = [];
  const np = Math.floor(next() * 3);
  for (let k = 0; k < np; k++) for (const o of pair(next, 1, 4.5)) piles.push({ x: centre.x + o.x, y: centre.y + o.y });
  return { c: centre, stores, piles };
}

/** A point within `r` of `c` (and at least `rMin` from it) on a walkable tile; `c` itself when none is found. */
function near(next: Next, map: GameMap, c: Point, rMin: number, r: number): Point {
  for (let k = 0; k < 100; k++) {
    const a = next() * 2 * Math.PI;
    const s = rMin + next() * (r - rMin);
    const p = { x: c.x + Math.cos(a) * s, y: c.y + Math.sin(a) * s };
    if (walkableAt(map, p)) return p;
  }
  return { x: c.x, y: c.y };
}

function spotRows(map: GameMap, seed: number): { sets: unknown[]; rows: unknown[]; found: [number, number] } {
  const next = inputs(seed);
  const sets: StoreSet[] = [];
  for (let k = 0; k < SETS; k++) sets.push(storeSet(next, map));
  // The crowd: over 16 stores his (where an unstable sort would show), in fours mirrored round the centre, 2.5 to 4.4
  // tiles from it (Zampanò stands on it, his feet near it: all within REACH, none under TARGET_MIN).
  const crowd = storeSet(next, map);
  crowd.stores = [];
  while (crowd.stores.length < 36) {
    const [o] = pair(next, 2.5, 4.4);
    for (const [sx, sy] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) {
      const q = { x: crowd.c.x + sx! * o!.x, y: crowd.c.y + sy! * o!.y };
      if (walkableAt(map, q)) crowd.stores.push(q);
    }
  }
  sets.push(crowd);
  const rows: unknown[] = [];
  let tricks = 0;
  let tolls = 0;
  sets.forEach((set, s) => {
    for (let k = 0; k < ROWS; k++) {
      const p = k % 2 === 0 || s === SETS ? { x: set.c.x, y: set.c.y } : near(next, map, set.c, 0, 2.5);
      const from = s === SETS ? near(next, map, p, 0, 0.5) : near(next, map, p, 1.5, 5.5);
      const withPiles = k % 3 === 2 ? 0 : 1;
      const tr = trickSpot(map, from, p, set.stores, withPiles ? set.piles : []);
      const tl = tollTarget(map, from, p, set.stores);
      if (tr) tricks++;
      if (tl) tolls++;
      rows.push([...pt(from), ...pt(p), s, withPiles, trickOut(tr), tollOut(tl)]);
    }
  });
  return { sets: sets.map((t) => ({ c: pt(t.c), stores: pts(t.stores), piles: pts(t.piles) })), rows, found: [tricks, tolls] };
}

/** x near `x0` with Math.hypot(x - base, 0) (the TS's order: base - x or x - base) exactly `r`. */
function axisAt(base: number, r: number, x0: number): number | null {
  let x = x0;
  for (let k = 0; k < 8; k++) x = nextDown(x);
  for (let k = 0; k < 17; k++) {
    if (Math.hypot(base - x, 0) === r && Math.hypot(x - base, 0) === r) return x;
    x = nextUp(x);
  }
  return null;
}

/**
 * A point q near `o` + (dx, ~) with Math.hypot(q.x - o.x, q.y - o.y) exactly `r` (dx fixed, q.y searched by ulps;
 * then dx nudged by an ulp).
 */
function hypotAt(o: Point, dx: number, r: number): Point {
  let qx = o.x + dx;
  for (let n = 0; n < 200; n++) {
    let qy = o.y + Math.sqrt(r * r - (qx - o.x) * (qx - o.x));
    for (let k = 0; k < 40; k++) qy = nextDown(qy);
    for (let k = 0; k < 81; k++) {
      if (Math.hypot(qx - o.x, qy - o.y) === r) return { x: qx, y: qy };
      qy = nextUp(qy);
    }
    qx = nextUp(qx);
  }
  throw new Error(`trick_toll dump: no point exactly ${r} from (${o.x}, ${o.y})`);
}

/** The edge rows over FIELD: each boundary, then its twin a double past it. */
function edges(map: GameMap): unknown[] {
  const out: unknown[] = [];
  const row = (label: string, from: Point, p: Point, stores: Point[], piles: Point[]): { tr: string; tl: string } => {
    const tr = trickSpot(map, from, p, stores, piles);
    const tl = tollTarget(map, from, p, stores);
    out.push([label, ...pt(from), ...pt(p), pts(stores), pts(piles), trickOut(tr), tollOut(tl)]);
    return { tr: JSON.stringify(trickOut(tr)), tl: JSON.stringify(tollOut(tl)) };
  };
  const twins = (label: string, which: 'tr' | 'tl' | 'both', a: { tr: string; tl: string }, b: { tr: string; tl: string }): void => {
    if ((which !== 'tl' && a.tr === b.tr) || (which !== 'tr' && a.tl === b.tl))
      throw new Error(`trick_toll dump: the edge ${label} and its twin give the same answer (${a.tr} ${a.tl})`);
  };
  const t0 = { x: 6.5, y: 3.5 };
  // REACH: his feet (3, 4) from the store, 5 exactly; the twin an ulp farther.
  {
    const p = { x: 9.8, y: 3.5 };
    const a = row('reach', { x: 9.5, y: 7.5 }, p, [t0], []);
    const b = row('reach+', { x: 9.5, y: nextUp(7.5) }, p, [t0], []);
    twins('reach', 'both', a, b);
  }
  // TARGET_MIN: Zampanò 2.5 from the store exactly; the twin an ulp nearer.
  {
    const from = { x: 9.5, y: 2.5 };
    const a = row('target_min', from, { x: 9, y: 3.5 }, [t0], []);
    const b = row('target_min+', from, { x: nextDown(9), y: 3.5 }, [t0], []);
    twins('target_min', 'both', a, b);
  }
  // SEEN (the toll): Zampanò exactly SEEN from the store; the twin an ulp farther.
  {
    const from = { x: 9.5, y: 2.5 };
    const px = axisAt(t0.x, TL.SEEN, t0.x + TL.SEEN);
    if (px === null) throw new Error('trick_toll dump: no Zampanò exactly SEEN from the store');
    const a = row('seen', from, { x: px, y: t0.y }, [t0], []);
    const b = row('seen+', from, { x: nextUp(px), y: t0.y }, [t0], []);
    twins('seen', 'tl', a, b);
  }
  // A tie: two stores mirrored round Zampanò's row, both his (the nearest-first sort keeps the walk's order); the twin
  // the same two the other way round.
  {
    const p = { x: 9.75, y: 3.5 };
    const from = { x: 10.5, y: 6 };
    const a = { x: 6.75, y: 3 };
    const b = { x: 6.75, y: 4 };
    if (dist(a, p) !== dist(b, p)) throw new Error('trick_toll dump: the tie is no tie');
    const one = row('tie', from, p, [a, b], []);
    const two = row('tie+', from, p, [b, a], []);
    twins('tie', 'both', one, two);
  }
  // The spot on bearing 0 from a store at (tx, 3.5), Zampanò on the same row: spot = (tx + 1 * BESIDE, 3.5).
  const spotOf = (tx: number, px: number): Point => {
    const base = Math.atan2(t0.y - t0.y, px - tx);
    return { x: tx + Math.cos(base) * TR.BESIDE, y: t0.y + Math.sin(base) * TR.BESIDE };
  };
  const TXS = [6.5, 6.25, 6.375, 6.125, 6.75, 6.625, 6.875, 6.0625, 6.1875, 6.3125, 6.4375];
  // CLEAR and SEEN of the spot (the trick): Zampanò exactly that far from it; the twin past it.
  for (const [label, r, dir] of [['clear', TR.CLEAR, -1], ['seen_spot', TR.SEEN, 1]] as const) {
    let done = false;
    for (const tx of TXS) {
      const spot = spotOf(tx, tx + 3);
      const px = axisAt(spot.x, r, spot.x + r);
      if (px === null) continue;
      if (spotOf(tx, px).x !== spot.x) continue;
      const from = { x: tx + 3, y: 2.5 };
      const store = { x: tx, y: t0.y };
      const a = row(label, from, { x: px, y: t0.y }, [store], []);
      const b = row(`${label}+`, from, { x: dir < 0 ? nextDown(px) : nextUp(px), y: t0.y }, [store], []);
      twins(label, 'tr', a, b);
      done = true;
      break;
    }
    if (!done) throw new Error(`trick_toll dump: no edge row for ${label}`);
  }
  // PILE_GAP: a pile 2.5 straight up from the spot (3.5 - 2.5 = 1 exactly); the twin an ulp nearer.
  {
    const spot = spotOf(t0.x, t0.x + 3.3);
    const p = { x: t0.x + 3.3, y: t0.y };
    const from = { x: 9.5, y: 2.5 };
    const a = row('pile_gap', from, p, [t0], [{ x: spot.x, y: spot.y - TR.PILE_GAP }]);
    // The first double above whose distance (the TS's arithmetic) is under PILE_GAP.
    let y = spot.y - TR.PILE_GAP;
    if (Math.hypot(spot.x - spot.x, y - spot.y) !== TR.PILE_GAP) throw new Error('trick_toll dump: the pile is not PILE_GAP away');
    while (Math.hypot(spot.x - spot.x, y - spot.y) >= TR.PILE_GAP) y = nextUp(y);
    const b = row('pile_gap+', from, p, [t0], [{ x: spot.x, y }]);
    twins('pile_gap', 'tr', a, b);
  }
  // BESIDE - 1e-6: another store (too near Zampanò to be a target) exactly that far from the spot; the twin an ulp nearer.
  {
    const spot = spotOf(t0.x, t0.x + 3.3);
    const p = { x: t0.x + 3.3, y: t0.y };
    const from = { x: 9.5, y: 2.5 };
    const q = hypotAt(spot, 0.5, TR.BESIDE - 1e-6);
    if (dist(q, p) >= TR.TARGET_MIN) throw new Error('trick_toll dump: the other store is a target');
    const a = row('beside', from, p, [t0, q], []);
    // The first double below whose distance (the TS's arithmetic) is under BESIDE - 1e-6.
    let y = q.y;
    while (Math.hypot(q.x - spot.x, y - spot.y) >= TR.BESIDE - 1e-6) y = nextDown(y);
    const b = row('beside+', from, p, [t0, { x: q.x, y }], []);
    twins('beside', 'tr', a, b);
  }
  return out;
}

function spots(name: string, map: GameMap, seed: number, least: number, withEdges = false): Fixture {
  const r = spotRows(map, seed);
  if (r.found[0] < least || r.found[1] < least) throw new Error(`trick_toll dump: ${name} finds too few spots (${r.found})`);
  const cases: Record<string, unknown> = { width: map.width, height: map.height, sets: r.sets, rows: r.rows };
  if (withEdges) cases.edges = edges(map);
  return fixture(AREA, `spots_${name}`, `${TRICK_SOURCE}, ${TOLL_SOURCE}`, cases);
}

// --- othersBusy -------------------------------------------------------------------------------------------------------

const RUSH_PHASES: RushPhase[] = ['ready', 'windup', 'run', 'winded'];
const TRICK_PHASES: TrickPhase[] = ['ready', 'go', 'squat'];
const TOLL_PHASES: TollPhase[] = ['ready', 'go', 'take'];

function busy(): unknown[] {
  const next = inputs(9601);
  const rows: unknown[] = [];
  for (let n = 0; n < BUSY; n++) {
    const size = Math.floor(next() * 5);
    const foes: (Foe | null | undefined)[] = [];
    const desc: unknown[] = [];
    for (let k = 0; k < size; k++) {
      if (next() < 0.1) {
        foes.push(next() < 0.5 ? null : undefined);
        desc.push(null);
        continue;
      }
      const f = newFoe();
      f.routed = next() < 0.2;
      const rp = next() < 0.4 ? pick(next, RUSH_PHASES) : null;
      const tp = next() < 0.4 ? pick(next, TRICK_PHASES) : null;
      const lp = next() < 0.4 ? pick(next, TOLL_PHASES) : null;
      if (rp) (f.rush = newRush()).phase = rp;
      if (tp) (f.trick = newTrick()).phase = tp;
      if (lp) (f.toll = newToll()).phase = lp;
      foes.push(f);
      desc.push([b01(f.routed), rp, tp, lp]);
    }
    // Me: one of them (a foe), or a foe not in the list (busy himself or not).
    const own = foes.map((f, k) => (f ? k : -1)).filter((k) => k >= 0);
    let meK = -1;
    let me: Foe;
    if (own.length > 0 && next() < 0.75) {
      meK = pick(next, own);
      me = foes[meK]!;
    } else {
      me = newFoe();
      if (next() < 0.5) (me.trick = newTrick()).phase = 'squat';
    }
    rows.push([desc, meK, b01(othersBusy(foes, me))]);
  }
  return rows;
}

// --- the trick --------------------------------------------------------------------------------------------------------

const SPOTS: Spot[] = [
  { spot: { x: 6, y: 4 }, target: { x: 7, y: 4 } },
  { spot: { x: 0, y: 0 }, target: { x: 1.3, y: 0 } },
  { spot: { x: 11.25, y: 6.75 }, target: { x: 12.5, y: 6.5 } },
  { spot: { x: 3.1, y: 2.2 }, target: { x: 4, y: 3 } },
];

type TrickStep = { dt: number; dist: number; engaged: boolean; quiet: boolean; at: Point; k: number; there: boolean; arrived: boolean; act: string; a: number | null };

class TrickRun {
  readonly f: Foe;
  readonly k: Trick;
  asked = 0;
  readonly rows: unknown[] = [];
  readonly events = new Set<string>();
  constructor(hp: number) {
    this.f = newFoe(hp);
    this.k = newTrick();
    this.f.trick = this.k;
  }

  step(s: TrickStep): void {
    const { f, k } = this;
    if (s.act === 'bark') damageFoe(f, COMBAT.BARK.DAMAGE, COMBAT.BARK.STUN, false);
    else if (s.act === 'sword') damageFoe(f, COMBAT.SWORD.DAMAGE, COMBAT.SWORD.STUN);
    else if (s.act === 'stagger') staggerFoe(f, s.a!);
    else if (s.act === 'windup') f.windup = s.a!;
    else if (s.act === 'left') k.left = s.a!;
    else if (s.act === 'rearm') k.left = TR.PILES;
    else if (s.act === 'route') f.routed = true;
    const input: TrickInput = {
      dt: s.dt,
      dist: s.dist,
      engaged: s.engaged,
      quiet: s.quiet,
      at: { x: s.at.x, y: s.at.y },
      spot: () => {
        this.asked++;
        return s.k < 0 ? null : SPOTS[s.k]!;
      },
      targetThere: s.there,
      arrived: s.arrived,
    };
    let evF = '';
    let evT = '';
    if (f.routed) evT = stepTrick(k, f, input);
    else if (k.phase !== 'ready') evT = stepTrick(k, f, input);
    else {
      evF = stepFoe(f, s.dt, s.dist);
      if (evF === 'none') evT = stepTrick(k, f, input);
    }
    if (evT) this.events.add(evT);
    this.rows.push([
      d(s.dt), d(s.dist), b01(s.engaged), b01(s.quiet), ...pt(s.at), s.k, b01(s.there), b01(s.arrived), s.act, s.a === null ? null : d(s.a),
      evF, evT, this.asked, k.phase, d(k.t), ...pt(k.spot), ...pt(k.target), ...pt(k.at), d(k.left),
      d(f.stun), d(f.cooldown), d(f.windup), d(f.hp), b01(f.routed),
    ]);
  }
}

/** The scripted trick trace: every event and boundary of stepTrick met exactly. */
function scriptedTrick(): unknown {
  const run = new TrickRun(4);
  const { k } = run;
  const far = { x: 3, y: 0 };
  const origin = { x: 0, y: 0 };
  const base: TrickStep = { dt: DT, dist: 3, engaged: true, quiet: true, at: far, k: 1, there: true, arrived: false, act: '', a: null };
  const go = (o: Partial<TrickStep>): void => run.step({ ...base, ...o });
  const rest = (o: Partial<TrickStep> = {}): void => run.step({ ...base, dt: k.t, ...o });
  go({ dt: TR.FIRST - 0.5 }); // ready: 1.5 s left
  go({ dt: 0, dist: TR.MIN }); // a step of no time: still 1.5 s
  rest({ dist: TR.MIN }); // the clock ends exactly, Zampanò exactly MIN away: go
  go({ at: { x: 2.9, y: 0 } }); // trotting
  go({ dt: nextDown(k.t), at: { x: 2.8, y: 0 } }); // an ulp before the trot runs out
  rest({ at: { x: 2.8, y: 0 } }); // the trot runs out exactly: abort
  go({ dt: TR.COOLDOWN, dist: nextDown(TR.MIN) }); // ready at once, but an ulp too close
  go({ dist: TR.MIN, act: 'left', a: 0 }); // no piles left
  go({ act: 'left', a: TR.PILES, k: -1 }); // nowhere to squat: RETRY
  go({ dt: nextDown(TR.RETRY) }); // an ulp short
  go({ dt: 1 }); // the clock floors at 0: go
  rest({ at: origin, arrived: true }); // arrived on the step the trot would run out: squat
  go({ at: { x: TR.SPOT_SLACK, y: 0 } }); // shoved exactly SPOT_SLACK: on
  go({ at: { x: 0, y: -TR.SPOT_SLACK } });
  go({ at: { x: nextUp(TR.SPOT_SLACK), y: 0 } }); // an ulp past: stopped
  go({ dt: TR.COOLDOWN }); // go
  go({ at: origin, arrived: true }); // squat
  go({ at: origin, dt: nextDown(k.t) }); // an ulp before the squat is over
  rest({ at: origin }); // over exactly: dropped (one pile left)
  go({ dt: TR.COOLDOWN, k: 2, at: { x: 9, y: 4 } }); // go to another spot
  go({ there: false, at: { x: 9, y: 4 } }); // the store taken first: foiled
  go({ dt: TR.COOLDOWN, k: 3 }); // go
  go({ act: 'bark', at: { x: 3.5, y: 2.5 } }); // a bark on the way: stopped
  go({ dt: 1, k: 3 }); // staggered and cooling down
  go({ dt: TR.COOLDOWN - 1 - 0.1 }); // a tenth of a second left
  go({ dt: 0.1, act: 'windup', a: 0.3 }); // the clock ends, but mid-swing: never over a swing
  go({ dt: 0.2 }); // the swing lands (stepFoe: strike), no trick on that step
  go({ k: 3 }); // go
  go({ k: 3, at: { x: 3.1, y: 2.2 }, arrived: true }); // squat
  go({ act: 'sword', at: { x: 3.1, y: 2.2 } }); // a blow in the squat: stopped
  go({ dt: 2 });
  go({ dt: TR.COOLDOWN, engaged: false }); // not engaged
  go({ quiet: false }); // another foe busy
  go({ k: 0, at: { x: 9, y: 4 } }); // go
  go({ k: 0, quiet: false, engaged: false, dist: 0.5, at: { x: 7, y: 4 } }); // none of them counts on the way
  go({ k: 0, at: { x: 6, y: 4 }, arrived: true }); // squat
  go({ k: 0, dt: TR.SQUAT, at: { x: 6, y: 4 } }); // dropped: none left
  go({ dt: TR.COOLDOWN }); // ready, but no piles
  go({ act: 'rearm' }); // a knockdown re-arms him: go
  go({ act: 'stagger', a: COMBAT.SHIELD.BLOCK_STUN }); // a shield bash on the way: stopped
  go({ dt: TR.COOLDOWN + 1 }); // go
  go({ act: 'route', at: { x: 2, y: 0 } }); // routed: nothing changes
  go({ dt: 5, at: origin, arrived: true });
  return { hp: d(run.f.maxHp), first: d(TR.FIRST), rows: run.rows, events: [...run.events] };
}

const SPECIAL_DT = [1e-7, 1 / 30, 0.5, 0];

/** A step's dt: mostly the game's and longer ones (a whole trick in a few dozen steps); waiting, now and then a long one. */
function stepDt(next: Next, waiting: boolean): number {
  if (waiting && next() < 0.4) return pick(next, [0.25, 0.5, 1]);
  const e = next();
  return e < 0.3 ? DT : e < 0.55 ? 0.05 : e < 0.85 ? 0.1 : e < 0.95 ? next() * 0.3 : pick(next, SPECIAL_DT);
}

/** One move of his feet toward `to` at `speed` (now and then stuck), and whether he counts as there (the goto's 0.15). */
function trot(next: Next, at: Point, to: Point, speed: number, dt: number): { at: Point; arrived: boolean } {
  const dx = to.x - at.x;
  const dy = to.y - at.y;
  const l = Math.hypot(dx, dy);
  const step = next() < 0.08 ? 0 : speed * dt * (0.7 + next() * 0.4);
  const moved = l <= step || l < 1e-9 ? { x: to.x, y: to.y } : { x: at.x + (dx / l) * step, y: at.y + (dy / l) * step };
  return { at: moved, arrived: Math.hypot(to.x - moved.x, to.y - moved.y) <= 0.15 };
}

function trickTraces(): unknown[] {
  const out: unknown[] = [scriptedTrick()];
  const events = new Set<string>();
  for (let n = 0; n < TRACES; n++) {
    const next = inputs(9701 + n);
    const run = new TrickRun(n === 0 ? 2 : 4);
    const { f, k } = run;
    if (n % 2 === 1) k.t = 0;
    let at = { x: 9, y: 4 };
    let dist = 3.5;
    let engaged = true;
    let quiet = true;
    let spotK = n % SPOTS.length;
    let last: TrickPhase = k.phase;
    let blocked = false;
    for (let s = 0; s < STEPS; s++) {
      const dt = stepDt(next, k.phase === 'ready' && k.t > 1);
      const g = next();
      if (g < 0.04) dist = pick(next, [TR.MIN, nextDown(TR.MIN), 2, 6]);
      else dist = Math.min(7, Math.max(0, dist + (3.5 - dist) * 0.1 + (next() - 0.5) * 0.6));
      if (next() < (engaged ? 0.03 : 0.2)) engaged = !engaged;
      if (next() < (quiet ? 0.03 : 0.2)) quiet = !quiet;
      if (next() < 0.06) spotK = next() < 0.25 ? -1 : Math.floor(next() * SPOTS.length);
      let arrived = false;
      // A trot that sets off against a wall now and then (it never gets there: abort).
      if (k.phase === 'go' && last !== 'go') blocked = next() < 0.35;
      last = k.phase;
      if (k.phase === 'go' && !blocked) ({ at, arrived } = trot(next, at, k.spot, TR.SPEED, dt));
      else if (k.phase === 'squat') {
        arrived = true;
        if (next() < 0.02) {
          const a = next() * 2 * Math.PI;
          const r = 0.2 + next() * 0.3;
          at = { x: at.x + Math.cos(a) * r, y: at.y + Math.sin(a) * r };
        }
      } else if (next() < 0.1) at = { x: 9 + (next() - 0.5) * 4, y: 4 + (next() - 0.5) * 4 };
      const there = k.phase === 'ready' ? true : next() > 0.006;
      const h = next();
      const busyNow = k.phase !== 'ready' ? 0.008 : 0.004;
      let act = '';
      let a: number | null = null;
      if (h < 0.004) act = 'bark';
      else if (h < 0.006) act = 'sword';
      else if (h < 0.006 + busyNow) {
        act = 'stagger';
        a = next() < 0.5 ? COMBAT.SHIELD.BLOCK_STUN : COMBAT.CUT_OFF.BLOCK_STUN;
      } else if (h < 0.035 && k.phase === 'ready') {
        act = 'windup';
        a = f.windupTime;
      } else if (h < 0.045 && k.left < TR.PILES) act = 'rearm';
      run.step({ dt, dist, engaged, quiet, at, k: spotK, there, arrived, act, a });
    }
    for (const e of run.events) events.add(e);
    out.push({ hp: d(f.maxHp), first: d(n % 2 === 1 ? 0 : TR.FIRST), rows: run.rows, events: [...run.events] });
  }
  for (const e of ['go', 'squat', 'dropped', 'stopped', 'foiled', 'abort'])
    if (!events.has(e)) throw new Error(`trick_toll dump: the random trick traces never meet '${e}' (${[...events]}) ${JSON.stringify(out.slice(1).map((t) => (t as { events: string[] }).events))}`);
  return out;
}

// --- the toll ---------------------------------------------------------------------------------------------------------

const PICKS: Target[] = [
  { target: { x: 10.5, y: 3.5 }, stand: { x: 10.075735931288072, y: 3.075735931288071 } },
  { target: { x: 0, y: 0 }, stand: { x: 0, y: -0.6 } },
  { target: { x: 7.25, y: 5.5 }, stand: { x: 6.8, y: 5.1 } },
  { target: { x: 3, y: 9.75 }, stand: { x: 2.6, y: 9.3 } },
];

type TollStep = { dt: number; dist: number; engaged: boolean; quiet: boolean; at: Point; player: Point; k: number; store: TollStore; arrived: boolean; act: string; a: number | null };

class TollRun {
  readonly f: Foe;
  readonly k: Toll;
  asked = 0;
  readonly rows: unknown[] = [];
  readonly events = new Set<string>();
  constructor(hp?: number) {
    this.f = hp === undefined ? newFoe() : newFoe(hp);
    this.k = newToll();
    this.f.toll = this.k;
  }

  step(s: TollStep): void {
    const { f, k } = this;
    if (s.act === 'bark') damageFoe(f, COMBAT.BARK.DAMAGE, COMBAT.BARK.STUN, false);
    else if (s.act === 'sword') damageFoe(f, COMBAT.SWORD.DAMAGE, COMBAT.SWORD.STUN);
    else if (s.act === 'stagger') staggerFoe(f, s.a!);
    else if (s.act === 'windup') f.windup = s.a!;
    else if (s.act === 'route') f.routed = true;
    const input: TollInput = {
      dt: s.dt,
      dist: s.dist,
      engaged: s.engaged,
      quiet: s.quiet,
      at: { x: s.at.x, y: s.at.y },
      player: { x: s.player.x, y: s.player.y },
      pick: () => {
        this.asked++;
        return s.k < 0 ? null : PICKS[s.k]!;
      },
      store: s.store,
      arrived: s.arrived,
    };
    let evF = '';
    let evT = '';
    if (f.routed) evT = stepToll(k, f, input);
    else if (k.phase !== 'ready') evT = stepToll(k, f, input);
    else {
      evF = stepFoe(f, s.dt, s.dist);
      if (evF === 'none') evT = stepToll(k, f, input);
    }
    if (evT) this.events.add(evT);
    this.rows.push([
      d(s.dt), d(s.dist), b01(s.engaged), b01(s.quiet), ...pt(s.at), ...pt(s.player), s.k, s.store, b01(s.arrived), s.act, s.a === null ? null : d(s.a),
      evF, evT, this.asked, k.phase, d(k.t), ...pt(k.target), ...pt(k.stand), ...pt(k.at),
      d(f.stun), d(f.cooldown), d(f.windup), d(f.hp), b01(f.routed),
    ]);
  }
}

/** The scripted toll trace: every event and boundary of stepToll met exactly. */
function scriptedToll(): unknown {
  const run = new TollRun(4);
  const { k } = run;
  const far = { x: 3, y: -0.6 };
  const stand = { x: 0, y: -0.6 };
  const base: TollStep = { dt: DT, dist: 3, engaged: true, quiet: true, at: far, player: { x: 4, y: 0 }, k: 1, store: 'there', arrived: false, act: '', a: null };
  const go = (o: Partial<TollStep>): void => run.step({ ...base, ...o });
  const rest = (o: Partial<TollStep> = {}): void => run.step({ ...base, dt: k.t, ...o });
  const R = STORY.PICKUP_RADIUS;
  go({ dt: TL.FIRST - 1 }); // ready: 1 s left
  rest({ dist: TL.MIN }); // the clock ends exactly, Zampanò exactly MIN away: go
  go({ player: { x: nextUp(R), y: 0 } }); // Zampanò an ulp outside the store's reach: on
  go({ dt: nextDown(k.t) }); // an ulp before the trot runs out
  rest(); // the trot runs out exactly: abort (AGAIN)
  go({ dt: TL.AGAIN, dist: nextDown(TL.MIN) }); // ready at once, but an ulp too close
  go({ dist: TL.MIN, k: -1 }); // no store: RETRY
  go({ dt: nextDown(TL.RETRY) }); // an ulp short
  go({ dt: 1 }); // the clock floors at 0: go
  rest({ at: stand, arrived: true }); // arrived on the step the trot would run out: take
  go({ at: { x: TL.SPOT_SLACK, y: -0.6 } }); // shoved exactly SPOT_SLACK: on
  go({ at: { x: nextUp(TL.SPOT_SLACK), y: -0.6 } }); // an ulp past: stopped (COOLDOWN)
  go({ dt: TL.COOLDOWN }); // go
  go({ at: { x: 5, y: 5 } }); // far off on the way: a shove counts only in the take
  go({ at: stand, arrived: true }); // take
  go({ at: stand, player: { x: R, y: 0 } }); // Zampanò exactly PICKUP_RADIUS from the store: foiled
  go({ dt: TL.COOLDOWN }); // go
  go({ store: 'gone' }); // gone: foiled
  go({ dt: TL.COOLDOWN }); // go
  go({ at: stand, arrived: true, store: 'closed' }); // no longer spare, on the step he arrives: abort (AGAIN)
  go({ dt: TL.AGAIN }); // go
  go({ at: stand, arrived: true }); // take
  go({ at: stand, dt: nextDown(k.t) }); // an ulp before the take is over
  rest({ at: stand }); // over exactly: taken (AGAIN)
  go({ dt: TL.AGAIN }); // go
  go({ store: 'closed', player: { x: 0.5, y: 0 } }); // no longer spare, but Zampanò on it: foiled first (COOLDOWN)
  go({ dt: TL.COOLDOWN, k: 2, at: { x: 9, y: 5 }, player: { x: 4, y: 6 } }); // go to another store
  go({ act: 'bark', at: { x: 8, y: 5 } }); // a bark on the way: stopped
  go({ dt: 1 }); // staggered and cooling down
  go({ dt: TL.COOLDOWN - 1 - 0.1 }); // a tenth of a second left
  go({ dt: 0.1, act: 'windup', a: 0.3 }); // the clock ends, but mid-swing: never over a swing
  go({ dt: 0.2 }); // the swing lands (stepFoe: strike), no toll on that step
  go({ k: 3, at: { x: 3, y: 6 } }); // go
  go({ at: { x: 2.6, y: 9.3 }, arrived: true, k: 3 }); // take
  go({ act: 'sword', at: { x: 2.6, y: 9.3 }, player: { x: 3, y: 9.75 } }); // a blow, Zampanò on the store: stopped first
  go({ dt: 2 });
  go({ dt: TL.COOLDOWN, k: 1 }); // go
  go({ at: stand, arrived: true }); // take
  go({ at: { x: 1, y: 0 }, player: { x: 0, y: 0 }, store: 'gone' }); // shoved, Zampanò on it, gone: stopped first
  go({ dt: TL.COOLDOWN, engaged: false }); // not engaged
  go({ quiet: false }); // another foe busy
  go({ k: 0, at: { x: 12.5, y: 3.5 } }); // go
  go({ k: 0, quiet: false, engaged: false, dist: 0.5, player: { x: 9, y: 3.5 }, store: 'closed' }); // closed on the way: abort
  go({ dt: TL.AGAIN, k: 0 }); // go
  go({ act: 'stagger', a: COMBAT.SHIELD.BLOCK_STUN, store: 'closed' }); // staggered and closed: stopped first
  go({ dt: TL.COOLDOWN + 1, k: 0 }); // go
  go({ act: 'route' }); // routed: nothing changes
  go({ dt: 5, at: stand, arrived: true });
  return { hp: d(run.f.maxHp), first: d(TL.FIRST), rows: run.rows, events: [...run.events] };
}

function tollTraces(): unknown[] {
  const out: unknown[] = [scriptedToll()];
  const events = new Set<string>();
  const STORES: TollStore[] = ['there', 'gone', 'closed'];
  for (let n = 0; n < TRACES; n++) {
    const next = inputs(9801 + n);
    const run = new TollRun(n === 0 ? undefined : n === 1 ? 2 : 4);
    const { f, k } = run;
    if (n % 2 === 1) k.t = 0;
    let at = { x: 12.5, y: 3.5 };
    let player = { x: 5.3, y: 4.3 };
    let dist = 3.5;
    let engaged = true;
    let quiet = true;
    let pickK = n % PICKS.length;
    let last: TollPhase = k.phase;
    let blocked = false;
    for (let s = 0; s < STEPS; s++) {
      const dt = stepDt(next, k.phase === 'ready' && k.t > 1);
      const g = next();
      if (g < 0.04) dist = pick(next, [TL.MIN, nextDown(TL.MIN), 2, 6]);
      else dist = Math.min(7, Math.max(0, dist + (3.5 - dist) * 0.1 + (next() - 0.5) * 0.6));
      if (next() < (engaged ? 0.03 : 0.2)) engaged = !engaged;
      if (next() < (quiet ? 0.03 : 0.2)) quiet = !quiet;
      if (next() < 0.06) pickK = next() < 0.25 ? -1 : Math.floor(next() * PICKS.length);
      let arrived = false;
      // A trot that sets off against a wall now and then (it never gets there: abort).
      if (k.phase === 'go' && last !== 'go') blocked = next() < 0.2;
      last = k.phase;
      if (k.phase === 'go' && !blocked) ({ at, arrived } = trot(next, at, k.stand, TL.SPEED, dt));
      else if (k.phase === 'take') {
        arrived = true;
        if (next() < 0.015) {
          const a = next() * 2 * Math.PI;
          const r = 0.2 + next() * 0.3;
          at = { x: at.x + Math.cos(a) * r, y: at.y + Math.sin(a) * r };
        }
      } else if (next() < 0.1) at = { x: 12.5 + (next() - 0.5) * 4, y: 3.5 + (next() - 0.5) * 4 };
      // Zampanò keeps about 3.3 tiles off the store he goes for (onto it now and then; exactly PICKUP_RADIUS off it once in a while).
      const c = k.phase === 'ready' ? { x: 8.5, y: 3.5 } : k.target;
      const w = next();
      if (k.phase !== 'ready' && w < 0.008) player = { x: c.x, y: c.y };
      else if (k.phase !== 'ready' && w < 0.016) player = { x: c.x - STORY.PICKUP_RADIUS, y: c.y };
      else player = { x: player.x + (c.x - 3.2 - player.x) * 0.15 + (next() - 0.5) * 0.3, y: player.y + (c.y + 0.8 - player.y) * 0.15 + (next() - 0.5) * 0.3 };
      const st = k.phase === 'ready' ? 'there' : next() < 0.985 ? 'there' : pick(next, STORES);
      const h = next();
      const busyNow = k.phase !== 'ready' ? 0.008 : 0.004;
      let act = '';
      let a: number | null = null;
      if (h < 0.004) act = 'bark';
      else if (h < 0.006) act = 'sword';
      else if (h < 0.006 + busyNow) {
        act = 'stagger';
        a = next() < 0.5 ? COMBAT.SHIELD.BLOCK_STUN : COMBAT.CUT_OFF.BLOCK_STUN;
      } else if (h < 0.035 && k.phase === 'ready') {
        act = 'windup';
        a = f.windupTime;
      }
      run.step({ dt, dist, engaged, quiet, at, player, k: pickK, store: st, arrived, act, a });
    }
    for (const e of run.events) events.add(e);
    out.push({ hp: d(f.maxHp), first: d(n % 2 === 1 ? 0 : TL.FIRST), rows: run.rows, events: [...run.events] });
  }
  for (const e of ['go', 'take', 'taken', 'stopped', 'foiled', 'abort'])
    if (!events.has(e)) throw new Error(`trick_toll dump: the random toll traces never meet '${e}' ${JSON.stringify(out.slice(1).map((t) => (t as { events: string[] }).events))}`);
  return out;
}

// --- piles ------------------------------------------------------------------------------------------------------------

function piles(): unknown[] {
  const out: unknown[] = [];
  const C = TR.CONTACT;
  const AT: Point[] = [{ x: 0, y: 0 }, { x: 5, y: 5 }, { x: 2.25, y: 7.5 }, { x: 0, y: 0 }, { x: 13.3, y: 4.7 }, { x: 0.5, y: 0.5 }];
  for (let n = 0; n < PILE_SEQS; n++) {
    const next = inputs(9901 + n);
    const at = AT[n]!;
    const q: Pile = { at, inside: n === 3 };
    const start = q.inside;
    const steps: unknown[] = [];
    let g = { x: at.x + 1, y: at.y };
    for (let s = 0; s < PILE_STEPS; s++) {
      const e = next();
      if (at.x === 0 && at.y === 0 && e < 0.12) {
        // Exactly CONTACT away on an axis, or a double inside it.
        const r = next() < 0.5 ? C : nextDown(C);
        g = pick(next, [{ x: r, y: 0 }, { x: -r, y: 0 }, { x: 0, y: r }, { x: 0, y: -r }]);
      } else if (e < 0.2) g = { x: at.x + (next() - 0.5) * 0.4, y: at.y + (next() - 0.5) * 0.4 };
      else if (e < 0.35) g = { x: at.x + (next() - 0.5) * 3, y: at.y + (next() - 0.5) * 3 };
      else {
        const a = next() * 2 * Math.PI;
        g = { x: g.x + Math.cos(a) * 0.12, y: g.y + Math.sin(a) * 0.12 };
        g = { x: g.x + (at.x - g.x) * 0.08, y: g.y + (at.y - g.y) * 0.08 };
      }
      const free = next() < 0.8;
      const entered = stepPile(q, g.x, g.y, free);
      steps.push([d(g.x), d(g.y), b01(free), b01(entered), b01(q.inside)]);
    }
    out.push({ at: pt(at), inside: b01(start), steps });
  }
  return out;
}

// --- spare stores, the view -------------------------------------------------------------------------------------------

function spare(): unknown {
  const spareRows: unknown[] = [];
  for (let need = -1; need <= 18; need++)
    for (let collected = -1; collected <= 20; collected++)
      for (let remaining = 0; remaining <= 22; remaining += need % 3 === 0 ? 1 : 3) spareRows.push([remaining, need, collected, d(spareFor(remaining, need, collected))]);
  for (const [r, n, c] of [[5.5, 4.25, 1.5], [3, 0.5, 0], [3, 0.5, 0.5], [2, 1e-9, 0], [7, 6, nextDown(6)], [0, 3, 3], [4, 3, 3.5], [4, -0, 0]] as const)
    spareRows.push([d(r), d(n), d(c), d(spareFor(r, n, c))]);
  const allowRows: unknown[] = [];
  const SPARES = [-2, -1, 0, 0.5, TL.KEEP, nextDown(TL.KEEP), nextUp(TL.KEEP), 2, 3, 6, 40];
  const TAKENS = [0, 1, TL.TAKES - 1, nextDown(TL.TAKES), TL.TAKES, nextUp(TL.TAKES), 3, -1];
  for (const s of SPARES) for (const t of TAKENS) allowRows.push([d(s), d(t), b01(tollAllowed(s, t))]);
  return { up: d(Math.atan2(-1, -1)), spareFor: spareRows, tollAllowed: allowRows, views: views() };
}

function views(): unknown[] {
  const next = inputs(9951);
  const k = TL.VIEW_INSET;
  const c = gridToScreen(20.5, 20.5);
  const VIEWS = [
    { x: c.x - 108, y: c.y - 200, w: 216, h: 400 },
    { x: -37.5, y: 12.25, w: 216, h: 400 },
    { x: -400.75, y: -120.5, w: 216.5, h: 384 },
    { x: 96, y: 333.25, w: 523.5, h: 235 },
    { x: -12.25, y: -18.75, w: 30, h: 50 },
    { x: 7.5, y: 7.5, w: 0, h: 0 },
    { x: 33.375, y: -2.625, w: 36, h: 36 },
  ];
  return VIEWS.map((v) => {
    const sx = [v.x + k, v.x + v.w - k];
    const sy = [v.y + k, v.y + v.h - k];
    const screens: Point[] = [];
    // On each inset edge exactly, a quarter pixel either side, at the corners and along the edges.
    for (const x of sx) for (const off of [0, -0.25, 0.25]) for (const y of [sy[0]!, sy[1]!, (sy[0]! + sy[1]!) / 2]) screens.push({ x: x + off, y });
    for (const y of sy) for (const off of [0, -0.25, 0.25]) for (const x of [(sx[0]! + sx[1]!) / 2, sx[0]! + 0.5]) screens.push({ x, y: y + off });
    // Anywhere round the view (a quarter-pixel lattice).
    for (let n = 0; n < 24; n++) screens.push({ x: Math.round((v.x - 30 + next() * (v.w + 60)) * 4) / 4, y: Math.round((v.y - 30 + next() * (v.h + 60)) * 4) / 4 });
    // Back to the grid exactly (powers of two): sx = (gx - gy) * 16, sy = (gx + gy) * 8.
    const points = screens.map((s) => ({ x: s.y / 16 + s.x / 32, y: s.y / 16 - s.x / 32 }));
    for (const [n, p] of points.entries()) {
      const s = gridToScreen(p.x, p.y);
      if (s.x !== screens[n]!.x || s.y !== screens[n]!.y) throw new Error('trick_toll dump: a view point is not exact');
    }
    const kept = storesInView(points, v);
    return { view: [d(v.x), d(v.y), d(v.w), d(v.h)], points: pts(points), kept: kept.map((q) => points.indexOf(q)) };
  });
}

export function dump(): Fixture[] {
  return [
    spots('field', mapOf(FIELD_ROWS), 9501, 20, true),
    spots('decks', mapOf(DECKS_ROWS), 9511, 3),
    spots('deck_to_deck', stageMap('deckToDeck'), 9521, 20),
    spots('tourney', stageMap('tourney'), 9531, 20),
    fixture(AREA, 'busy', TRICK_SOURCE, busy()),
    fixture(AREA, 'trick', TRICK_SOURCE, { spots: SPOTS.map(trickOut), traces: trickTraces() }),
    fixture(AREA, 'toll', TOLL_SOURCE, { picks: PICKS.map(tollOut), traces: tollTraces() }),
    fixture(AREA, 'piles', TRICK_SOURCE, piles()),
    fixture(AREA, 'spare', TOLL_SOURCE, spare()),
  ];
}
