import { describe, expect, it } from 'vitest';
import { CAMERA, DISPLAY, LOOP, STORY } from '../src/config';
import { computeViewport } from '../src/core/app/display';
import { FixedStep, GameLoop } from '../src/core/app/loop';
import { Rng, hash2 } from '../src/core/util/rng';
import { Camera, NO_TOP_REACH, clampAxis } from '../src/core/stage/camera';

describe('fixed timestep', () => {
  it('accumulates partial frames', () => {
    const f = new FixedStep(1 / 60, 0.25, 5);
    expect(f.advance(1 / 120).steps).toBe(0);
    const r = f.advance(1 / 120);
    expect(r.steps).toBe(1);
    expect(r.alpha).toBeCloseTo(0, 6);
  });

  it('caps steps per frame and drops the backlog', () => {
    const f = new FixedStep(1 / 60, 0.25, 5);
    expect(f.advance(0.2).steps).toBe(5);
    expect(f.advance(0).steps).toBe(0);
  });

  it('ignores negative elapsed time', () => {
    const f = new FixedStep(1 / 60, 0.25, 5);
    expect(f.advance(-1).steps).toBe(0);
  });

  it('stepNow(0) draws without moving any clock (a screenshot changes nothing that follows)', () => {
    const updates: number[] = [];
    const renders: [number, number][] = [];
    const loop = new GameLoop(
      (dt) => updates.push(dt),
      (alpha, frameDt) => renders.push([alpha, frameDt]),
    );
    loop.stepNow(3);
    expect(updates).toEqual([LOOP.STEP, LOOP.STEP, LOOP.STEP]);
    expect(renders).toEqual([[1, LOOP.STEP]]);
    loop.stepNow(0);
    expect(updates).toHaveLength(3);
    expect(renders).toEqual([
      [1, LOOP.STEP],
      [1, 0],
    ]);
  });
});

describe('viewport', () => {
  it('uses an integer scale and a logical width in range', () => {
    for (const [w, h, dpr] of [
      [412, 915, 2.625],
      [360, 800, 3],
      [390, 844, 3],
      [1280, 720, 1],
      [1920, 1080, 2],
      [768, 1024, 2],
    ]) {
      const v = computeViewport(w!, h!, dpr!);
      expect(Number.isInteger(v.scale)).toBe(true);
      expect(v.width).toBeGreaterThanOrEqual(DISPLAY.MIN_WIDTH - 40);
      expect(v.width).toBeLessThanOrEqual(DISPLAY.MAX_WIDTH);
      expect(v.width / v.height).toBeLessThanOrEqual(DISPLAY.MAX_ASPECT + 0.01);
      expect(v.cssWidth).toBeLessThanOrEqual(w! + 0.001);
      expect(v.cssHeight).toBeLessThanOrEqual(h! + 0.001);
    }
  });

  it('lays a phone held sideways out sideways when LANDSCAPE allows it: the portrait view turned', () => {
    for (const [w, h, dpr] of [
      [915, 412, 2.625],
      [800, 360, 3],
      [844, 390, 3],
      [1024, 768, 2],
    ]) {
      const v = computeViewport(w!, h!, dpr!, true);
      const upright = computeViewport(h!, w!, dpr!);
      expect(v.width).toBe(upright.height);
      expect(v.height).toBe(upright.width);
      expect(v.scale).toBe(upright.scale);
      expect(v.width).toBeGreaterThan(v.height);
      expect(v.height / v.width).toBeGreaterThanOrEqual(DISPLAY.MIN_ASPECT - 0.01);
      expect(v.cssLeft).toBeGreaterThanOrEqual(0);
      expect(v.cssWidth).toBeLessThanOrEqual(w! + 0.001);
      expect(v.cssHeight).toBeLessThanOrEqual(h! + 0.001);
    }
    // Held upright, or LANDSCAPE off: the portrait view as always.
    expect(computeViewport(412, 915, 2.625, true)).toEqual(computeViewport(412, 915, 2.625));
    expect(computeViewport(915, 412, 2.625).width).toBeLessThan(computeViewport(915, 412, 2.625).height);
  });

  it('is never narrower than MIN_WIDTH where the usable area is that wide', () => {
    const fits = (v: ReturnType<typeof computeViewport>, cssW: number, cssH: number, at: string) => {
      expect(Number.isInteger(v.scale), at).toBe(true);
      expect(v.width, at).toBeGreaterThanOrEqual(DISPLAY.MIN_WIDTH);
      expect(v.width, at).toBeLessThanOrEqual(DISPLAY.MAX_WIDTH);
      expect(v.width / v.height, at).toBeLessThanOrEqual(DISPLAY.MAX_ASPECT + 0.01);
      expect(v.height / v.width, at).toBeLessThanOrEqual(1 / DISPLAY.MIN_ASPECT + 0.01);
      expect(v.cssLeft, at).toBeGreaterThanOrEqual(0);
      expect(v.cssTop, at).toBeGreaterThanOrEqual(0);
      expect(v.cssWidth, at).toBeLessThanOrEqual(cssW + 0.001);
      expect(v.cssHeight, at).toBeLessThanOrEqual(cssH + 0.001);
    };
    for (let w = DISPLAY.MIN_WIDTH; w <= 3000; w++) {
      // A tall window w device px wide, and a wide one whose usable width (MAX_ASPECT) is w.
      const tallH = Math.ceil(w / 0.5);
      fits(computeViewport(w, tallH, 1), w, tallH, `${w} x ${tallH}`);
      const wideH = Math.ceil(w / DISPLAY.MAX_ASPECT);
      fits(computeViewport(4000, wideH, 1), 4000, wideH, `4000 x ${wideH}`);
    }
  });

  it('takes one scale less where no scale lands the width in range: MAX_WIDTH wide, with bars', () => {
    const tall = (w: number) => computeViewport(w, w * 2, 1);
    for (let w = 271; w <= 383; w++) expect(tall(w), `${w}`).toMatchObject({ width: DISPLAY.MAX_WIDTH, scale: 1 });
    for (let w = 542; w <= 575; w++) {
      const v = tall(w);
      expect(v, `${w}`).toMatchObject({ width: DISPLAY.MAX_WIDTH, scale: 2 });
      expect(v.cssLeft, `${w}`).toBeGreaterThan(0);
    }
    // The neighbours as they were.
    expect(tall(270)).toMatchObject({ width: 270, scale: 1 });
    expect(tall(384)).toMatchObject({ width: 192, scale: 2 });
    expect(tall(540)).toMatchObject({ width: 270, scale: 2 });
    expect(tall(541)).toMatchObject({ width: 270, scale: 2 });
    expect(tall(576)).toMatchObject({ width: 192, scale: 3 });
    // A 320 x 640 phone at a pixel ratio of 1.75 (560 device px): 270 wide at 2x, not 186 at 3x.
    expect(computeViewport(320, 640, 1.75)).toMatchObject({ width: 270, height: 560, scale: 2 });
  });

  it('held sideways, is never shorter than SIDEWAYS_MIN_HEIGHT where the short side is that long', () => {
    for (const ratio of [1.6, 1.78, 2.17, 3]) {
      for (let s = DISPLAY.SIDEWAYS_MIN_HEIGHT; s <= 2500; s++) {
        const long = Math.ceil(s * ratio);
        const v = computeViewport(long, s, 1, true);
        const at = `${long} x ${s}`;
        // The usable short side: a 16:10 screen is a little wider than MAX_ASPECT allows turned.
        const usable = Math.min(s, Math.floor(long * DISPLAY.MAX_ASPECT));
        expect(Number.isInteger(v.scale), at).toBe(true);
        expect(v.height, at).toBeGreaterThanOrEqual(Math.min(DISPLAY.SIDEWAYS_MIN_HEIGHT, usable));
        expect(v.height, at).toBeLessThanOrEqual(DISPLAY.MAX_WIDTH);
        expect(v.width, at).toBeGreaterThan(v.height);
        if (usable >= DISPLAY.SIDEWAYS_MIN_HEIGHT) expect(v.width, at).toBeGreaterThanOrEqual(Math.floor(DISPLAY.SIDEWAYS_MIN_HEIGHT / DISPLAY.MAX_ASPECT));
        expect(v.cssWidth, at).toBeLessThanOrEqual(long + 0.001);
        expect(v.cssHeight, at).toBeLessThanOrEqual(s + 0.001);
      }
    }
    // An old 384-px Android at 1.5, and a Nexus 7 (2013): no longer under 198 tall.
    expect(computeViewport(640, 384, 1.5, true)).toMatchObject({ width: 480, height: 270, scale: 2 });
    expect(computeViewport(960, 600, 1.325, true)).toMatchObject({ width: 424, height: 262, scale: 3 });
    // A 16:10 tablet at a pixel ratio of 1: the shortest sideways view, 320 x 198.
    expect(computeViewport(1280, 800, 1, true)).toMatchObject({ width: 320, height: 198, scale: 4 });
  });

  it('keeps the sizes the checks run at', () => {
    // The harness and the screenshots (scripts/harness.mjs, scripts/screenshot.mjs), a Pixel 7 sideways.
    expect(computeViewport(400, 860, 1)).toMatchObject({ width: 200, height: 430, scale: 2 });
    expect(computeViewport(400, 860, 2)).toMatchObject({ width: 200, height: 430, scale: 4 });
    expect(computeViewport(860, 400, 2, true)).toMatchObject({ width: 430, height: 200, scale: 4 });
    expect(computeViewport(1024, 768, 2, true)).toMatchObject({ width: 341, height: 211, scale: 6 });
    expect(computeViewport(915, 412, 2.625, true)).toMatchObject({ width: 480, height: 216, scale: 5 });
  });
});

describe('camera', () => {
  it('clamps to bounds and centers small maps', () => {
    expect(clampAxis(0, 0, 1000, 200)).toBe(100);
    expect(clampAxis(990, 0, 1000, 200)).toBe(900);
    expect(clampAxis(500, 0, 100, 200)).toBe(50);
    // A reach past the low end: the view may start `reach` before min, never past max; a span that
    // fits with it is centred with it.
    expect(clampAxis(0, 0, 1000, 200, 50)).toBe(50);
    expect(clampAxis(990, 0, 1000, 200, 50)).toBe(900);
    expect(clampAxis(500, 0, 100, 200, 50)).toBe(25);
    expect(clampAxis(500, 0, 180, 200, 50)).toBe(80);
  });

  it("goes past the top of its bounds by its reach, upright and sideways, and nowhere else (a story stage's: the HUD's band and a margin)", () => {
    const bounds = { x: 0, y: 0, w: 2000, h: 2000 };
    const m = CAMERA.BOUNDS_MARGIN;
    /** The view's edges at the camera's stops: up-left and down-right. */
    const stops = (w: number, h: number, reach = NO_TOP_REACH) => {
      const c = new Camera();
      c.bounds = bounds;
      c.topReach = reach;
      c.setView(w, h);
      c.snapTo(-1e6, -1e6);
      const top = c.viewRect();
      c.snapTo(1e6, 1e6);
      const bottom = c.viewRect();
      return { left: top.x, top: top.y, right: bottom.x + bottom.w, bottom: bottom.y + bottom.h };
    };
    const story = { upright: CAMERA.STORY_TOP_REACH, sideways: CAMERA.LANDSCAPE_STORY_TOP_REACH };
    expect(stops(200, 430)).toEqual({ left: -m, top: -m, right: 2000 + m, bottom: 2000 + m });
    expect(stops(200, 430, story)).toEqual({ left: -m, top: -m - CAMERA.STORY_TOP_REACH, right: 2000 + m, bottom: 2000 + m });
    expect(stops(430, 200, story)).toEqual({ left: -m, top: -m - CAMERA.LANDSCAPE_STORY_TOP_REACH, right: 2000 + m, bottom: 2000 + m });
    // The reach is the band the story HUD covers along the top of the view (where the goal pointer
    // counts a target as under it) and a margin: what the camera stopped at before shows below it.
    expect(CAMERA.STORY_TOP_REACH).toBe(STORY.GOAL_POINTER.VISIBLE_TOP + m);
    expect(CAMERA.LANDSCAPE_STORY_TOP_REACH).toBe(STORY.GOAL_POINTER.LANDSCAPE_VISIBLE_TOP + m);
  });

  it('follows its target with lag', () => {
    const c = new Camera();
    c.setView(200, 400);
    c.snapTo(0, 0);
    for (let k = 0; k < 10; k++) c.update(1 / 60, 100, 0, 0, 0);
    expect(c.x).toBeGreaterThan(10);
    expect(c.x).toBeLessThan(100);
    for (let k = 0; k < 600; k++) c.update(1 / 60, 100, 0, 0, 0);
    // Within the handheld sway amplitude.
    expect(Math.abs(c.x - 100)).toBeLessThanOrEqual(CAMERA.SWAY_AMPLITUDE + 0.01);
  });

  it('looks further ahead sideways than up and down (the portrait view is narrow)', () => {
    /** Where the camera settles relative to a still target, moving one way (sway averaged out). */
    const lead = (vx: number, vy: number): { x: number; y: number } => {
      const c = new Camera();
      c.setView(200, 430);
      c.snapTo(0, 0);
      let sx = 0;
      let sy = 0;
      for (let k = 0; k < 1200; k++) {
        c.update(1 / 60, 0, 0, vx, vy);
        if (k >= 600) {
          sx += c.x;
          sy += c.y - CAMERA.BIAS_Y;
        }
      }
      return { x: sx / 600, y: sy / 600 };
    };
    expect(CAMERA.LOOK_AHEAD_X).toBeGreaterThan(CAMERA.LOOK_AHEAD_Y);
    expect(lead(1, 0).x).toBeCloseTo(CAMERA.LOOK_AHEAD_X, 0);
    expect(lead(-1, 0).x).toBeCloseTo(-CAMERA.LOOK_AHEAD_X, 0);
    expect(lead(0, -1).y).toBeCloseTo(-CAMERA.LOOK_AHEAD_Y, 0);
    expect(Math.abs(lead(0, -1).x)).toBeLessThan(0.5);
  });

  /** How many times a sequence of whole-pixel positions changes direction. */
  const reversals = (xs: number[]): number => {
    let n = 0;
    let last = 0;
    for (let k = 1; k < xs.length; k++) {
      const d = Math.sign(xs[k]! - xs[k - 1]!);
      if (!d) continue;
      if (last && d !== last) n++;
      last = d;
    }
    return n;
  };

  it('rounds the view relative to the followed character, so he stays still on screen', () => {
    // A target walking 0.37 px a step (no bounds, no shake): his on-screen x is his rounded
    // sprite position minus the rounded view origin.
    const onScreen = (anchored: boolean): number[] => {
      const c = new Camera();
      c.setView(216, 400);
      c.snapTo(0, 0);
      const xs: number[] = [];
      let t = 0;
      for (let k = 0; k < 200; k++) {
        t += 0.37;
        c.update(1 / 60, t, 0, 0.37, 0);
        xs.push(Math.round(t) - c.viewOrigin(1, anchored ? { x: t, y: 0 } : undefined).x);
      }
      return xs;
    };
    expect(reversals(onScreen(true))).toBeLessThanOrEqual(2);
    expect(reversals(onScreen(false))).toBeGreaterThan(10);
  });

  it('rounds an axis held back by the bounds on its own', () => {
    const c = new Camera();
    c.setView(216, 400);
    // A map narrower than the view: x stays centred, y follows freely.
    c.bounds = { x: 0, y: -5000, w: 100, h: 10000 };
    c.snapTo(300, 0);
    c.update(1 / 60, 300.4, 0.4, 1, 0);
    expect(c.clampedX).toBe(true);
    expect(c.clampedY).toBe(false);
    const anchor = { x: 300.4, y: 0.4 };
    const o = c.viewOrigin(1, anchor);
    expect(o.x).toBe(Math.round(c.x - 108));
    expect(o.y).toBe(Math.round(anchor.y) + Math.round(c.y - 200 - anchor.y));
    // Without an anchor, both axes are rounded on their own, as before.
    expect(c.viewOrigin(1)).toEqual({ x: Math.round(c.x - 108), y: Math.round(c.y - 200) });
  });
});

describe('rng', () => {
  it('is deterministic', () => {
    const a = new Rng(42);
    const b = new Rng(42);
    for (let k = 0; k < 10; k++) expect(a.next()).toBe(b.next());
    expect(hash2(3, 4, 5)).toBe(hash2(3, 4, 5));
    expect(hash2(3, 4, 5)).not.toBe(hash2(4, 3, 5));
  });
});
