/**
 * goalPointer.ts's fixtures (godot/src/systems/story/goal_pointer.gd; godot/tests/unit/test_goal_pointer.gd), computed
 * in the harness's Chromium with src/systems/story/goalPointer.ts. The angle is Math.atan2's, and an unseen pointer's
 * place and its caption go through Math.cos and Math.sin (the platform's maths: compared within check_near's
 * tolerance, and their whole-px results exactly unless the value before Math.round lies within that tolerance of a
 * half: `raw`); the rest is + - * /, Math.min/max/abs and Math.round: compared exactly.
 *
 * - `pointer`: goalPointer over VIEWS (upright 192..270 x 310..600, sideways 320..642 x 198..270, odd sizes among them:
 *   a centre on a half px; a square one, upright; and a short sideways one, 300 x 140, whose corners reach the view's
 *   top margin) for the targets round each view (`targets`: inside, on its edges, on the play area's
 *   limits, off every side, negative coordinates, far away, exactly on the centre's axes, a ring at three distances,
 *   random ones), each with no slit (hudBottom 0, 50 and 65 in turn sideways (the band lower); upright 0 and now and
 *   then 120, not read), and one target in three under one of SLITS in turn (wide, thin, low, upside down, past the
 *   view): [w, h, vx, vy, slit (null or [top, bottom]), hudBottom, [seen, x, y, angle], raw [x, y] (null when seen: the
 *   values before Math.round)].
 *   Then, per view, targets on the limits: the play area's top for each band and beside it, its bottom, the sides
 *   (0, -0), on a slit's edges and beside them, and under slits whose arrow room closes exactly (hi = lo) or nearly.
 * - `caption`: captionCentre for every pointer of `pointer` (the whole place as goalPointer gave it), with the text
 *   sizes TEXTS and `top` TOPS in turn, and the same hudBottom; then, sideways, names of targets in sight by the bottom
 *   corners for each text size: their box's inner edge on CORNER_W and their bottom on the corners' top exactly, and
 *   half a px beside: [w, h, [seen, x, y, angle], tw, th, top, hudBottom, [x, y], raw [x, y] (before Math.round; null
 *   for a place in sight: no cos or sin, exact)].
 */
import { STORY } from '../../../src/config';
import { captionCentre, goalPointer, type PointerPlace, type PointerSlit } from '../../../src/systems/story/goalPointer';
import { d, fixture, inputs, type Fixture } from './_lib';

const AREA = 'goal_pointer';
const SRC = 'src/systems/story/goalPointer.ts';
const P = STORY.GOAL_POINTER;
const HUDS = [0, 50, 65];
const TOPS = [0, 4, 50];
const TEXTS: ReadonlyArray<readonly [number, number]> = [
  [72, 18],
  [24, 8],
  [64, 8],
  [P.CAPTION_MAX_W, 8],
  [P.CAPTION_MAX_W, 17],
  [301, 9],
];

/** The views: upright and sideways, the harness's and the phones' sizes, odd ones among them. */
const VIEWS: ReadonlyArray<readonly [number, number]> = [
  [200, 430],
  [216, 390],
  [192, 310],
  [215, 467],
  [270, 600],
  [231, 501],
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
  [320, 198],
  [642, 270],
  [401, 225],
  // Square: upright (`w > h` is sideways).
  [300, 300],
  // Sideways and short (shorter than CORNER_H + the text): a name in a corner stops at the view's top margin
  // (captionCentre's `Math.max(4 + th / 2, ...)`), which no other view reaches.
  [300, 140],
];

const clamp = (v: number, lo: number, hi: number) => Math.max(lo, Math.min(hi, v));

/** goalPointer's place before Math.round (the TS function's last lines, written out): null when seen. */
function rawPointer(p: PointerPlace, w: number, h: number, slit: PointerSlit | null, hudBottom: number): [number, number] | null {
  if (p.seen) return null;
  const side = w > h;
  const top = side ? Math.max(P.LANDSCAPE_TOP, hudBottom + P.SIZE + 2) : P.TOP;
  const bottomClear = side ? P.LANDSCAPE_BOTTOM_CLEAR : P.BOTTOM_CLEAR;
  let lo: number = top;
  let hi = h - bottomClear;
  if (slit) {
    lo = Math.max(top, slit.top + P.SIZE);
    hi = Math.min(h - bottomClear, slit.bottom - P.SIZE);
    if (hi < lo) lo = hi = slit.top + P.SIZE;
  }
  return [clamp(w / 2 + Math.cos(p.angle) * w, P.EDGE, w - P.EDGE), clamp(h / 2 + Math.sin(p.angle) * h, lo, hi)];
}

/** captionCentre's place before Math.round (the TS function written out). */
function rawCaption(p: PointerPlace, tw: number, th: number, w: number, h: number, top: number, hudBottom: number): [number, number] {
  const ltop = w > h ? Math.max(P.LANDSCAPE_TOP, hudBottom + P.SIZE + 2) : P.TOP;
  let x = p.x;
  let y = Math.max(ltop, p.y - Math.max(P.CAPTION_LIFT, top + th));
  if (!p.seen) {
    const cos = Math.cos(p.angle);
    const sin = Math.sin(p.angle);
    const gap = P.SIZE + 3 + (Math.abs(cos) * tw) / 2 + (Math.abs(sin) * th) / 2;
    x = p.x - cos * gap;
    y = p.y - sin * gap;
  }
  x = clamp(x, 4 + tw / 2, w - 4 - tw / 2);
  y = clamp(y, 4 + th / 2, h - 4 - th / 2);
  if (w > h) {
    const inCorner = x - tw / 2 < P.LANDSCAPE_CORNER_W || x + tw / 2 > w - P.LANDSCAPE_CORNER_W;
    const cornerTop = h - P.LANDSCAPE_CORNER_H;
    if (inCorner && y + th / 2 > cornerTop) y = Math.max(4 + th / 2, cornerTop - 2 - th / 2);
  }
  return [x, y];
}

/** The targets round a w x h view. */
function targets(w: number, h: number, next: () => number): Array<[number, number]> {
  const out: Array<[number, number]> = [
    [w / 2, h / 2],
    [0, h / 2],
    [-0, -0],
    [w, h - P.VISIBLE_BOTTOM],
    [1, P.VISIBLE_TOP],
    [w / 2, P.VISIBLE_TOP - 1],
    [w / 2, P.LANDSCAPE_VISIBLE_TOP],
    [w / 2, 58],
    [w / 2, 73],
    [w / 2, h - P.VISIBLE_BOTTOM + 1],
    [-1, h / 2],
    [w + 1, h / 2],
    [w + 200, h / 2],
    [w / 2, -300],
    [w / 2, h + 300],
    [-200, -300],
    [900, -50],
    [900, 400],
    [-100, 500],
    [w / 2, -0.5],
    [-0.5, h / 2],
    [99, 159],
    [99, 300],
    [20, h - 24],
    [w - 20, h - 24],
    [60, h - 24],
    [w - 100, h - 24],
    [-1e9, 3],
    [1e9, -1e9],
  ];
  for (let k = 0; k < 72; k += 6) {
    const a = (k / 72) * Math.PI * 2;
    for (const r of [h * 0.6, h, h * 3]) out.push([w / 2 + Math.cos(a) * r, h / 2 + Math.sin(a) * r]);
  }
  for (let k = 0; k < 12; k++) out.push([-w + next() * 3 * w, -h + next() * 3 * h]);
  for (let k = 0; k < 8; k++) out.push([Math.floor(-w + next() * 3 * w) + 0.5, Math.floor(-h + next() * 3 * h)]);
  return out;
}

const SLITS: ReadonlyArray<PointerSlit> = [{ top: 257, bottom: 363 }, { top: 112, bottom: 207 }, { top: 200, bottom: 420 }, { top: 300, bottom: 420 }, { top: 100, bottom: 110 }, { top: 60, bottom: 150 }, { top: 150, bottom: 60 }, { top: -20, bottom: 700 }];

/** Slits whose edges the targets sit on: inside the play area, upright and sideways. */
const EDGE_SLITS: ReadonlyArray<PointerSlit> = [{ top: 100, bottom: 150 }, { top: 90.5, bottom: 170 }];

const placeOut = (p: PointerPlace) => [p.seen, d(p.x), d(p.y), d(p.angle)];

export function dump(): Fixture[] {
  const next = inputs(9401);
  const pointer: unknown[] = [];
  const caption: unknown[] = [];
  let n = 0;
  const add = (w: number, h: number, vx: number, vy: number, slit: PointerSlit | null, hud: number) => {
    const p = goalPointer(vx, vy, w, h, slit, hud);
    const raw = rawPointer(p, w, h, slit, hud);
    if (raw && (Math.round(raw[0]) !== p.x || Math.round(raw[1]) !== p.y)) throw new Error('goal_pointer dump: rawPointer differs from goalPointer');
    pointer.push([d(w), d(h), d(vx), d(vy), slit ? [d(slit.top), d(slit.bottom)] : null, d(hud), placeOut(p), raw ? raw.map(d) : null]);
    // Its caption: the text sizes and tops in turn.
    const [tw, th] = TEXTS[n % TEXTS.length]!;
    const top = TOPS[n % TOPS.length]!;
    n++;
    const c = captionCentre(p, tw, th, w, h, top, hud);
    const rc = rawCaption(p, tw, th, w, h, top, hud);
    if (Math.round(rc[0]) !== c.x || Math.round(rc[1]) !== c.y) throw new Error('goal_pointer dump: rawCaption differs from captionCentre');
    caption.push([d(w), d(h), placeOut(p), d(tw), d(th), d(top), d(hud), [d(c.x), d(c.y)], p.seen ? null : rc.map(d)]);
  };
  /** A caption row alone, for a place in sight at (x, y) and the text size and top given. */
  const addCaption = (w: number, h: number, x: number, y: number, tw: number, th: number, top: number, hud: number) => {
    const p = goalPointer(x, y, w, h, null, hud);
    const c = captionCentre(p, tw, th, w, h, top, hud);
    caption.push([d(w), d(h), placeOut(p), d(tw), d(th), d(top), d(hud), [d(c.x), d(c.y)], null]);
  };
  for (const [w, h] of VIEWS) {
    const side = w > h;
    targets(w, h, next).forEach(([vx, vy], k) => {
      // No slit, hudBottom in turn (upright it is not read: 0, and 120 now and then).
      add(w, h, vx, vy, null, side ? HUDS[k % HUDS.length]! : k % 4 === 0 ? 120 : 0);
      // Every third target under a visor slit too.
      if (k % 3 === 0) add(w, h, vx, vy, SLITS[(k / 3) % SLITS.length]!, side && k % 2 === 0 ? 50 : 0);
    });
    // On the limits: the play area's top for each band (and the doubles beside it), its bottom, the sides.
    for (const hud of side ? HUDS : [0]) {
      const visibleTop = side ? Math.max(P.LANDSCAPE_VISIBLE_TOP, hud + 4) : P.VISIBLE_TOP;
      for (const vy of [visibleTop - 1, visibleTop - 0.5, visibleTop, hud + 2, hud + 3, hud + 4, hud + 5]) add(w, h, w / 2, vy, null, hud);
    }
    for (const vy of [h - P.VISIBLE_BOTTOM, h - P.VISIBLE_BOTTOM + 0.5]) add(w, h, w / 3, vy, null, 0);
    for (const vx of [0, -0, -0.5, w, w + 0.5]) add(w, h, vx, h / 2, null, 0);
    // A slit's edges: a target on them is seen, one beside them is under a band.
    for (const slit of EDGE_SLITS) for (const vy of [slit.top - 0.5, slit.top, slit.bottom, slit.bottom + 0.5]) add(w, h, w / 2 + 3, vy, slit, 0);
    // A slit whose arrow room closes exactly (hi === lo: the play area's top meets its bottom edge less SIZE), or
    // nearly, and one above the view with half-px edges (the arrow at its top edge, a negative half: Math.round's
    // tie goes up); targets off the view beside them.
    const top = side ? P.LANDSCAPE_TOP : P.TOP;
    for (const slit of [{ top: top - 50, bottom: top + P.SIZE }, { top: top - 50, bottom: top + P.SIZE - 0.5 }, { top: top - 50, bottom: top + P.SIZE + 0.5 }, { top: -20.5, bottom: -15 }]) {
      add(w, h, w + 40, h / 2, slit, 0);
      add(w, h, -40, top - 70, slit, 0);
    }
    // Sideways, names in sight by the bottom corners: their box's inner edge exactly on CORNER_W (from either side),
    // and their box's bottom exactly on the corners' top (y + th / 2 = h - CORNER_H), for each text size.
    if (side) {
      for (const [tw, th] of TEXTS) {
        const lift = Math.max(P.CAPTION_LIFT, th);
        for (const x of [P.LANDSCAPE_CORNER_W + tw / 2, P.LANDSCAPE_CORNER_W + tw / 2 - 0.5, w - P.LANDSCAPE_CORNER_W - tw / 2, w - P.LANDSCAPE_CORNER_W - tw / 2 + 0.5]) {
          for (const y of [h - 30, h - P.LANDSCAPE_CORNER_H - th / 2 + lift, h - P.LANDSCAPE_CORNER_H - th / 2 + lift + 0.5, h - P.LANDSCAPE_CORNER_H - th / 2 + lift - 0.5]) addCaption(w, h, x, y, tw, th, 0, 0);
        }
      }
    }
  }
  return [fixture(AREA, 'pointer', `${SRC} (goalPointer)`, pointer), fixture(AREA, 'caption', `${SRC} (captionCentre)`, caption)];
}
