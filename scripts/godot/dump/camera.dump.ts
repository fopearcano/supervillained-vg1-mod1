/**
 * The camera's fixtures (godot/src/core/stage/camera.gd; godot/tests/unit/test_core.gd, describe('camera')), computed
 * in the harness's Chromium with src/core/stage/camera.ts.
 *
 * `traces` (.json + .bin): scripted camera runs, one per SCENARIOS entry, each `steps` steps. The inputs are not stored:
 * both sides draw them from `Rng(seed)` (src/core/util/rng.ts, ported bit-exact) as `drive` below does (test_core.gd
 * holds its twin), and Math.random (the shake's two draws per update) is the harness's stream seeded with the scenario's
 * seed for the whole run (`seeded`; SvRandom.seed(seed) in Godot). A scenario sets the view (w x h), the bounds (or
 * none), the top reach (or none), then snaps to (0, 0). Each step: r = next(); r < 0.04: snapTo(tx, ty); else, if r <
 * 0.12, shake(next() * 6), and if the scenario swaps views and r >= 0.10 (r < 0.12), setView(h, w) (upright <->
 * sideways); then dt = DTS[floor(next() * DTS.length)] (the last entry: next() * 0.1), the target moves by (vx, vy) * dt
 * * 60 where, with chance 0.06, (vx, vy) = ((next() * 2 - 1) * 4, (next() * 2 - 1) * 4) or, with chance 0.1 of that,
 * (0, 0); update(dt, tx, ty, vx, vy). The anchor is (tx + next() - 0.5, ty + next() - 0.5) every step.
 * After the step, the .bin holds FIELDS doubles: x, y, prevX, prevY, clampedX, clampedY (0/1), shakeX, shakeY, then
 * viewOrigin(a) and viewOrigin(a, anchor) (x, y each) for a in ALPHAS, then viewRect(24) (x, y, w, h). The .json holds
 * the scenarios, FIELDS and ALPHAS.
 */
import { CAMERA } from '../../../src/config';
import { Camera, NO_TOP_REACH, type TopReach } from '../../../src/core/stage/camera';
import { Rng } from '../../../src/core/util/rng';
import type { Rect } from '../../../src/core/math/depth';
import { binary, enc, seeded, type Fixture } from './_lib';

const SOURCE = 'src/core/stage/camera.ts';
const ALPHAS = [0, 0.37, 1];
const DTS = [1 / 60, 1 / 60, 1 / 60, 1 / 30, 0.25, -1];
const FIELDS = 8 + ALPHAS.length * 4 + 4;

interface Scenario {
  seed: number;
  steps: number;
  w: number;
  h: number;
  bounds: Rect | null;
  reach: TopReach | null;
  swap: boolean;
}

const STORY_REACH: TopReach = { upright: CAMERA.STORY_TOP_REACH, sideways: CAMERA.LANDSCAPE_STORY_TOP_REACH };

const SCENARIOS: Scenario[] = [
  { seed: 4601, steps: 220, w: 200, h: 430, bounds: { x: -600, y: -300, w: 1200, h: 900 }, reach: null, swap: false },
  { seed: 4602, steps: 220, w: 200, h: 430, bounds: { x: -75, y: -800, w: 150, h: 1600 }, reach: STORY_REACH, swap: false },
  { seed: 4603, steps: 220, w: 430, h: 200, bounds: { x: -500, y: -150, w: 1000, h: 300 }, reach: STORY_REACH, swap: false },
  { seed: 4604, steps: 200, w: 216, h: 400, bounds: null, reach: null, swap: false },
  { seed: 4605, steps: 240, w: 200, h: 430, bounds: { x: -400, y: -400, w: 800, h: 800 }, reach: STORY_REACH, swap: true },
];

/** One scenario's run: its values appended to `out`. */
function drive(s: Scenario, out: number[]): void {
  const rng = new Rng(s.seed);
  const c = new Camera();
  c.setView(s.w, s.h);
  c.bounds = s.bounds;
  c.topReach = s.reach ?? NO_TOP_REACH;
  c.snapTo(0, 0);
  let tx = 0;
  let ty = 0;
  let vx = 0;
  let vy = 0;
  for (let k = 0; k < s.steps; k++) {
    const r = rng.next();
    if (r < 0.04) c.snapTo(tx, ty);
    else {
      if (r < 0.12) {
        c.shake(rng.next() * 6);
        if (s.swap && r >= 0.1) c.setView(c.viewH, c.viewW);
      }
      let dt = DTS[Math.floor(rng.next() * DTS.length)]!;
      if (dt < 0) dt = rng.next() * 0.1;
      if (rng.next() < 0.06) {
        vx = (rng.next() * 2 - 1) * 4;
        vy = (rng.next() * 2 - 1) * 4;
        if (rng.next() < 0.1) vx = vy = 0;
      }
      tx += vx * dt * 60;
      ty += vy * dt * 60;
      c.update(dt, tx, ty, vx, vy);
    }
    const anchor = { x: tx + rng.next() - 0.5, y: ty + rng.next() - 0.5 };
    out.push(c.x, c.y, c.prevX, c.prevY, c.clampedX ? 1 : 0, c.clampedY ? 1 : 0, c.shakeX, c.shakeY);
    for (const a of ALPHAS) {
      const o = c.viewOrigin(a);
      const oa = c.viewOrigin(a, anchor);
      out.push(o.x, o.y, oa.x, oa.y);
    }
    const v = c.viewRect(24);
    out.push(v.x, v.y, v.w, v.h);
  }
}

export function dump(): Fixture[] {
  const values: number[] = [];
  for (const s of SCENARIOS) seeded(s.seed, () => drive(s, values));
  const layout = {
    fields: FIELDS,
    alphas: ALPHAS,
    scenarios: SCENARIOS.map((s) => ({ ...s, reach: s.reach ? [s.reach.upright, s.reach.sideways] : null })),
  };
  return [binary('camera', 'traces', SOURCE, enc(layout), values)];
}
