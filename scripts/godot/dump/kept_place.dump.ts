/**
 * keptPlace's fixtures (godot/src/core/math/kept_place.gd; godot/tests/unit/test_kept_place.gd), computed in the
 * harness's Chromium with src/core/math/keptPlace.ts and the real layout functions tests/keptPlace.test.ts uses
 * (landscapeKeepOut and bannerTitleBoxes of src/ui/hud/greenZoneHudLayout.ts, RADAR_R), which the port gets in phase 05:
 * until then their outputs are the Godot test's inputs.
 * - `views`: per view held sideways (430x200, 457x206, 480x216, 523x235, 341x211): the Green Zone's kept area, the
 *   rects the popups keep out of (keepOut: the thumbs' corners, the radar, MENU, the Level box on a tablet; and the
 *   same with the taller corners RUN needs, for phase 04's touch-layout case) and the banner's two big lines (GREEN
 *   ZONE, UNDER ATTACK at double size).
 * - `calls`: every keptPlace call of the test's it()s but the sweep, in order: [it, x, y, w, h, area, avoid, placed,
 *   result].
 * - `sweep`: the it() "finds a free place at every size": [view, x, y, w, h, result] (the view's area and keepOut).
 * - `random`: keptPlace over random areas, rects, sizes and gaps (fractions, wide boxes, no free place), then special
 *   values (-0, NaN, the infinities, empty boxes and areas, boxes touching a rect at the gap or an ulp inside it):
 *   [x, y, w, h, area, avoid, placed, gap, result].
 * A Rect is [x, y, w, h], a result [x, y].
 */
import { AMBUSH } from '../../../src/config';
import type { Rect } from '../../../src/core/math/depth';
import { KEPT_GAP, keptPlace } from '../../../src/core/math/keptPlace';
import { bannerTitleBoxes, landscapeKeepOut } from '../../../src/ui/hud/greenZoneHudLayout';
import { RADAR_R } from '../../../src/ui/hud/radar';
import { d, fixture, inputs, type Fixture } from './_lib';

const SRC = 'src/core/math/keptPlace.ts';
const VIEWS = [
  [430, 200],
  [457, 206],
  [480, 216],
  [523, 235],
  [341, 211],
] as const;
const K = AMBUSH.VOICE_INSET;
const LINE1 = { w: 10 * 16, h: 16 };
const LINE2 = { w: 12 * 16, h: 16 };

const areaOf = (w: number, h: number): Rect => ({ x: K.SIDE, y: K.LANDSCAPE_TOP, w: w - K.SIDE * 2, h: h - K.LANDSCAPE_TOP });
const keepOut = (w: number, h: number, left = false) => landscapeKeepOut(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_H, left, RADAR_R);
const box = (p: { x: number; y: number }, w: number, h: number): Rect => ({ x: p.x - w / 2, y: p.y - h, w, h });
const encRect = (r: Rect) => [d(r.x), d(r.y), d(r.w), d(r.h)];
const encXY = (p: { x: number; y: number }) => [d(p.x), d(p.y)];

function views(): unknown[] {
  return VIEWS.map(([w, h]) => ({
    w,
    h,
    area: encRect(areaOf(w, h)),
    keep_out: keepOut(w, h).map(encRect),
    keep_out_run: landscapeKeepOut(w, h, K.LANDSCAPE_CORNER_W, K.LANDSCAPE_CORNER_RUN_H, false, RADAR_R).map(encRect),
    title: bannerTitleBoxes(w, LINE1, LINE2).map(encRect),
  }));
}

function calls(): unknown[] {
  const out: unknown[] = [];
  const kp = (it: string, x: number, y: number, w: number, h: number, area: Rect, avoid: readonly Rect[], placed: readonly Rect[]) => {
    const p = keptPlace(x, y, w, h, area, avoid, placed);
    out.push([it, d(x), d(y), d(w), d(h), encRect(area), avoid.map(encRect), placed.map(encRect), encXY(p)]);
    return p;
  };
  const area = areaOf(430, 200);
  const corners = keepOut(430, 200);

  let it = 'stays where it is when that place is free';
  kp(it, 200, 120, 80, 8, area, corners, []);
  kp(it, 200, 10, 80, 8, area, corners, []);
  kp(it, 500, 10, 80, 8, area, corners, []);
  kp(it, -50, 10, 80, 8, area, corners, []);
  kp(it, 30, 120, 500, 8, area, [], []);

  it = 'does not print over one already placed';
  {
    const w = 128;
    const h = 8;
    const first = kp(it, 200, 40, w, h, area, corners, []);
    const second = kp(it, 220, 30, w, h, area, corners, [box(first, w, h)]);
    kp(it, 210, 20, w, h, area, corners, [box(first, w, h), box(second, w, h)]);
  }

  it = "keeps out of the thumbs' corners";
  kp(it, 380, 190, 80, 8, area, corners, []);

  it = 'moves sideways instead when that is much the shorter way';
  kp(it, corners[1]!.x + 4, 180, 30, 30, area, corners, []);

  it = 'stays where the area puts it when there is no free place';
  kp(it, 200, 120, 80, 8, area, [{ x: 0, y: 0, w: 430, h: 200 }], []);

  it = 'two surges clamped to the top go under UNDER ATTACK';
  {
    const w0 = 16 * 8;
    const h0 = 8;
    for (const [w, h] of VIEWS) {
      const a = areaOf(w, h);
      const out2 = [...keepOut(w, h), ...bannerTitleBoxes(w, LINE1, LINE2)];
      const first = kp(it, w / 2 - 20, 20, w0, h0, a, out2, []);
      kp(it, w / 2 + 10, 10, w0, h0, a, out2, [box(first, w0, h0)]);
    }
  }
  return out;
}

function sweep(): unknown[] {
  const out: unknown[] = [];
  VIEWS.forEach(([w, h], v) => {
    const a = areaOf(w, h);
    const keep = keepOut(w, h);
    for (const [bw, bh] of [
      [80, 8],
      [128, 8],
      [150, 17],
      [30, 30],
    ] as const) {
      for (let x = -40; x <= w + 40; x += 23) {
        for (let y = 0; y <= h + 20; y += 17) out.push([v, x, y, bw, bh, encXY(keptPlace(x, y, bw, bh, a, keep, []))]);
      }
    }
  });
  return out;
}

function random(): unknown[] {
  const r = inputs(701);
  const out: unknown[] = [];
  const frac = (x: number, fine: boolean) => (fine ? x : Math.floor(x));
  for (let k = 0; k < 1000; k++) {
    const fine = k % 3 === 0;
    const area: Rect = { x: frac(r() * 20, fine), y: frac(r() * 80, fine), w: frac(100 + r() * 500, fine), h: frac(60 + r() * 240, fine) };
    const rect = (): Rect => ({
      x: frac(area.x - 20 + r() * (area.w + 40), fine),
      y: frac(area.y - 20 + r() * (area.h + 40), fine),
      w: frac(5 + r() * 150, fine),
      h: frac(5 + r() * 100, fine),
    });
    const avoid = Array.from({ length: Math.floor(r() * 6) }, rect);
    const placed = Array.from({ length: Math.floor(r() * 4) }, rect);
    if (k % 50 === 7) avoid.push({ x: area.x - 1, y: area.y - 1, w: area.w + 2, h: area.h + 2 });
    const w = r() < 0.05 ? frac(area.w + r() * 50, fine) : frac(4 + r() * 200, fine);
    const h = frac(4 + r() * 40, fine);
    const x = frac(area.x - 60 + r() * (area.w + 120), fine);
    const y = frac(area.y - 40 + r() * (area.h + 80), fine);
    const g = r();
    const gap = g < 0.5 ? KEPT_GAP : g < 0.7 ? 0 : g < 0.85 ? 1.5 : r() * 6;
    const p = gap === KEPT_GAP && r() < 0.5 ? keptPlace(x, y, w, h, area, avoid, placed) : keptPlace(x, y, w, h, area, avoid, placed, gap);
    out.push([d(x), d(y), d(w), d(h), encRect(area), avoid.map(encRect), placed.map(encRect), d(gap), encXY(p)]);
  }
  // Special values: -0, NaN and the infinities as the place, a size or the area's corner; empty boxes and areas; a box
  // touching a rect exactly at the gap (the strict comparisons decide).
  const area: Rect = { x: 10, y: 30, w: 400, h: 160 };
  const avoid: Rect[] = [{ x: 0, y: 150, w: 90, h: 50 }, { x: 330, y: 150, w: 100, h: 50 }];
  const specials = [-0, NaN, Infinity, -Infinity];
  const push = (x: number, y: number, w: number, h: number, a: Rect, av: Rect[], pl: Rect[], gap = KEPT_GAP) =>
    out.push([d(x), d(y), d(w), d(h), encRect(a), av.map(encRect), pl.map(encRect), d(gap), encXY(keptPlace(x, y, w, h, a, av, pl, gap))]);
  for (const v of specials) {
    push(v, 100, 80, 8, area, avoid, []);
    push(200, v, 80, 8, area, avoid, []);
    push(60, 180, v, 8, area, avoid, []);
    push(60, 180, 80, v, area, avoid, []);
    push(200, 100, 80, 8, { ...area, x: v }, avoid, []);
    push(200, 100, 80, 8, { ...area, w: v }, avoid, []);
    push(60, 180, 80, 8, area, [{ x: v, y: 150, w: 90, h: 50 }], []);
    push(60, 180, 80, 8, area, avoid, [], v);
  }
  // -0 places that the clamps keep (Math.max(-0, -0) is -0, Math.max(0, -0) is 0).
  push(-0, 8, 0, 8, { x: -0, y: -0, w: 100, h: 50 }, [], []);
  push(-0, -0, 0, 0, { x: -0, y: -0, w: 0, h: 0 }, [], []);
  push(-0, -0, 0, 0, { x: 0, y: 0, w: 100, h: 100 }, [{ x: -50, y: -50, w: 100, h: 100 }], []);
  // Touching at the gap and an ulp inside it.
  for (const g of [0, KEPT_GAP, 1.5]) {
    for (const dx of [0, 2 ** -40, -(2 ** -40)]) {
      push(90 + g + 40 + dx, 180, 80, 8, area, avoid, [], g);
      push(200, 150 - g + dx, 80, 8, area, avoid, [], g);
      push(330 - g - 40 + dx, 180, 80, 8, area, avoid, [{ x: 100, y: 120, w: 300, h: 40 }], g);
    }
  }
  // An empty box, an empty area, a box exactly as wide as the area.
  push(200, 100, 0, 0, area, avoid, []);
  push(200, 100, 80, 8, { x: 10, y: 30, w: 0, h: 0 }, avoid, []);
  push(60, 180, 400, 8, area, avoid, []);
  push(60, 180, 400, 8, area, [{ x: 0, y: 0, w: 430, h: 200 }], []);
  return out;
}

export function dump(): Fixture[] {
  return [
    fixture('kept_place', 'views', 'src/ui/hud/greenZoneHudLayout.ts', views()),
    fixture('kept_place', 'calls', SRC, calls()),
    fixture('kept_place', 'sweep', SRC, sweep()),
    fixture('kept_place', 'random', SRC, random()),
  ];
}
