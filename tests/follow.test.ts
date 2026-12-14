import { describe, expect, it } from 'vitest';
import { STORY } from '../src/config';
import { LIDO_PLACES as L } from '../src/content/maps/venicePlan';
import { HUMAN_CAST } from '../src/core/assets/nativeCast';
import { CAST_BOX } from '../src/entities/actor';
import {
  atGate,
  backTurned,
  distToBeat,
  gateOpen,
  lastCheckpoint,
  nextTurn,
  overlookedBy,
  pathLengths,
  planFollow,
  pointAlong,
  screenOverlap,
  type FollowWaypoint,
  type Pt,
  type Turn,
  type Watcher,
} from '../src/systems/story/follow';

const LEAD = STORY.LEAD;

// 3.4's follow (content/campaign/chapters/ch3.ts): the seller from '9' (58.5, 30.5) up to the camp's
// road, west across the end of the guard's beat, north to the council awning '8' (35.5, 22.5); the
// guard walks GUARD_A - GUARD_B, sight 3 tiles, half-angle 0.5, at 1 tile/s, 1.2 s at each end.
const SELLER_START = { x: 58.5, y: 30.5 };
const AWNING = { x: 35.5, y: 22.5 };
const PATH: Pt[] = [SELLER_START, SELLER_START, ...L.SEL, AWNING];
const SIGHT = { range: 3, halfAngle: 0.5 };
const GUARD: Watcher = { beat: [L.GUARD_A, L.GUARD_B], reach: SIGHT.range + LEAD.SIGHT_MARGIN };
const plan = (o: Partial<Parameters<typeof planFollow>[1]> = {}) =>
  planFollow(PATH, { every: LEAD.CHECKPOINT_EVERY, behind: LEAD.BEHIND, step: LEAD.STEP, watchers: [GUARD], gates: true, ...o });

describe('following past a guard: the geometry', () => {
  it('measures a point against a beat', () => {
    expect(distToBeat({ x: 0, y: 3 }, [{ x: 0, y: 0 }])).toBeCloseTo(3);
    expect(distToBeat({ x: 2, y: 1 }, [{ x: 0, y: 0 }, { x: 0, y: 4 }])).toBeCloseTo(2);
    expect(distToBeat({ x: 0, y: 6 }, [{ x: 0, y: 0 }, { x: 0, y: 4 }])).toBeCloseTo(2);
    expect(overlookedBy({ x: L.GUARD_A.x, y: 28.5 }, [GUARD])).toEqual([0]);
    expect(overlookedBy({ x: 44.5, y: 28.5 }, [GUARD])).toEqual([]);
  });

  it('walks a polyline by its length', () => {
    const p = [{ x: 0, y: 0 }, { x: 4, y: 0 }, { x: 4, y: 3 }];
    const l = pathLengths(p);
    expect(l).toEqual([0, 4, 7]);
    expect(pointAlong(p, l, 2)).toEqual({ x: 2, y: 0 });
    expect(pointAlong(p, l, 5)).toEqual({ x: 4, y: 1 });
    expect(pointAlong(p, l, -1)).toEqual({ x: 0, y: 0 });
    expect(pointAlong(p, l, 99)).toEqual({ x: 4, y: 3 });
  });
});

describe('following past a guard: the plan', () => {
  it('without checkpoints or gates is the path itself (the other follows are unchanged)', () => {
    const wps = planFollow(PATH, { every: 0, behind: LEAD.BEHIND, step: LEAD.STEP, watchers: [GUARD], gates: false });
    expect(wps.map((w) => w.at)).toEqual(PATH.slice(1));
    expect(wps.map((w) => w.src)).toEqual([0, 1, 2, 3, 4]);
    expect(wps.every((w) => !w.back && !w.gate && !w.hurry)).toBe(true);
  });

  it("puts a gate on the camp's road just before the guard's beat, a checkpoint too", () => {
    const wps = plan();
    const gates = wps.filter((w) => w.gate);
    expect(gates).toHaveLength(1);
    const g = gates[0]!;
    // On the road (y 28.5), east of the crossing, outside the guard's reach; the dog behind it further east.
    expect(g.at.y).toBeCloseTo(28.5);
    expect(g.at.x).toBeGreaterThan(L.GUARD_A.x + 2);
    expect(g.at.x).toBeLessThan(L.SEL[0]!.x);
    expect(distToBeat(g.at, GUARD.beat)).toBeGreaterThan(GUARD.reach);
    expect(g.back).not.toBeNull();
    expect(g.back!.x).toBeGreaterThan(g.at.x);
    // Its stretch is the crossing: it holds the point where the road meets the beat's line.
    expect(g.gate!.watchers).toEqual([0]);
    expect(g.gate!.stretch.some((q) => Math.abs(q.x - L.GUARD_A.x) < LEAD.STEP)).toBe(true);
    expect(g.gate!.stretch.every((q) => distToBeat(q, GUARD.beat) <= GUARD.reach)).toBe(true);
    // Then the end of the crossing, hurried to, a step past the stretch and out of the guard's reach.
    const after = wps[wps.indexOf(g) + 1]!;
    expect(after.hurry).toBe(true);
    expect(after.at.x).toBeLessThan(g.gate!.stretch.at(-1)!.x);
    expect(distToBeat(after.at, GUARD.beat)).toBeGreaterThan(GUARD.reach);
    expect(wps.filter((w) => w.hurry)).toHaveLength(1);
  });

  it('puts no checkpoint where the guard could see the seller or the dog put back behind him', () => {
    const wps = plan();
    const cps = wps.filter((w) => w.back);
    expect(cps.length).toBeGreaterThanOrEqual(3);
    for (const c of cps) {
      expect(distToBeat(c.at, GUARD.beat)).toBeGreaterThan(GUARD.reach);
      expect(distToBeat(c.back!, GUARD.beat)).toBeGreaterThan(GUARD.reach);
      // The dog's spot is BEHIND tiles back along the path (less only near the start).
      expect(c.along - Math.hypot(c.at.x - c.back!.x, c.at.y - c.back!.y)).toBeLessThanOrEqual(c.along);
    }
    // In order along the path, the path's own points among them in their order, half a spacing apart at least.
    for (let k = 1; k < wps.length; k++) expect(wps[k]!.along).toBeGreaterThanOrEqual(wps[k - 1]!.along);
    expect(wps.filter((w) => w.src !== null).map((w) => w.src)).toEqual([0, 1, 2, 3, 4]);
    for (let k = 1; k < cps.length; k++) expect(cps[k]!.along - cps[k - 1]!.along).toBeGreaterThanOrEqual(LEAD.CHECKPOINT_EVERY / 2 - LEAD.STEP);
    // One past the crossing: caught after it, he does not cross again.
    const crossing = PATH[2]!.x - L.GUARD_A.x + Math.hypot(PATH[2]!.x - SELLER_START.x, PATH[2]!.y - SELLER_START.y);
    expect(cps.some((c) => c.along > crossing)).toBe(true);
  });

  it('measures figures covering each other on screen', () => {
    const man = HUMAN_CAST.knight!.body!.box;
    expect(screenOverlap({ x: 10, y: 10 }, CAST_BOX, { x: 10, y: 10 }, man, 0.25)).toBe(true);
    // A row behind him on screen, right above his feet: covered by him (or covering him).
    expect(screenOverlap({ x: 9.5, y: 9.5 }, CAST_BOX, { x: 10, y: 10 }, man, 0.25)).toBe(true);
    expect(screenOverlap({ x: 14, y: 10 }, CAST_BOX, { x: 10, y: 10 }, man, 0.25)).toBe(false);
  });

  it("with the stage's rule, puts the dog and the seller back clear of the guard's figure at either end of his beat", () => {
    const man = HUMAN_CAST.knight!.body!.box;
    const seller = HUMAN_CAST.venetian!.body!.box;
    const clear = (p: Pt, who: 'leader' | 'dog') => [L.GUARD_A, L.GUARD_B].every((g) => !screenOverlap(p, who === 'dog' ? CAST_BOX : seller, g, man, STORY.SPOT_HIDDEN));
    const wps = plan({ fits: clear });
    const cps = wps.filter((w) => w.back);
    expect(wps.filter((w) => w.gate)).toHaveLength(1);
    // Still one after the crossing (where the guard's figure at the near end of his beat, which
    // covers the road up-screen of him, no longer covers the dog).
    const end = wps.find((w) => w.hurry)!;
    expect(cps.some((c) => c.along > end.along && c.along < end.along + 2 * LEAD.CHECKPOINT_EVERY)).toBe(true);
    for (const c of cps) {
      expect(clear(c.at, 'leader')).toBe(true);
      expect(clear(c.back!, 'dog')).toBe(true);
    }
  });

  it('keeps checkpoints off ground the stage says does not fit', () => {
    const wps = plan({ fits: (p) => p.x > 45 || p.y < 27 });
    for (const c of wps.filter((w) => w.back)) {
      for (const q of [c.at, c.back!]) expect(q.x > 45 || q.y < 27).toBe(true);
    }
  });

  it('knows the last checkpoint the leader passed', () => {
    const wps = plan();
    const first = wps.findIndex((w) => w.back);
    expect(lastCheckpoint(wps, 0)).toBe(-1);
    expect(lastCheckpoint(wps, first)).toBe(-1);
    expect(lastCheckpoint(wps, first + 1)).toBe(first);
    // The gate counts as soon as he stands at it (reached, announced), before he crosses.
    const gate = wps.findIndex((w) => w.gate);
    expect(lastCheckpoint(wps, gate + 1)).toBe(gate);
    const last = wps.map((w, k) => (w.back ? k : -1)).reduce((a, b) => Math.max(a, b), -1);
    expect(lastCheckpoint(wps, wps.length)).toBe(last);
  });
});

describe('following past a guard: the gate', () => {
  const stretch = [{ x: 50, y: 28.5 }, { x: 51.5, y: 28.5 }, { x: 53, y: 28.5 }];
  it('sees a back turned on the stretch, or a guard out of reach', () => {
    expect(backTurned(L.GUARD_A, { x: 0, y: -1 }, stretch, GUARD.reach)).toBe(false);
    expect(backTurned(L.GUARD_A, { x: 0, y: 1 }, stretch, GUARD.reach)).toBe(true);
    expect(backTurned({ x: 51.5, y: 40 }, { x: 0, y: -1 }, stretch, GUARD.reach)).toBe(true);
    // Half turned (looking along the road): part of the stretch is still in front of him.
    expect(backTurned(L.GUARD_A, { x: 1, y: 0 }, stretch, GUARD.reach)).toBe(false);
  });

  it('opens only on a fresh turn of his back, or after the longest wait', () => {
    let t: Turn = nextTurn(undefined, true, 1 / 60);
    // Turned away before the leader looked: not seen turning, the gate stays shut.
    expect(t.awayFor).toBe(Infinity);
    expect(gateOpen([t], 0, LEAD.FRESH, LEAD.MAX_WAIT)).toBe(false);
    t = nextTurn(t, false, 1 / 60);
    expect(gateOpen([t], 0, LEAD.FRESH, LEAD.MAX_WAIT)).toBe(false);
    t = nextTurn(t, true, 1 / 60);
    expect(t.awayFor).toBe(0);
    expect(gateOpen([t], 0, LEAD.FRESH, LEAD.MAX_WAIT)).toBe(true);
    for (let k = 0; k < 60 * LEAD.FRESH + 2; k++) t = nextTurn(t, true, 1 / 60);
    expect(gateOpen([t], 0, LEAD.FRESH, LEAD.MAX_WAIT)).toBe(false);
    expect(gateOpen([t], LEAD.MAX_WAIT, LEAD.FRESH, LEAD.MAX_WAIT)).toBe(true);
    expect(gateOpen([{ away: false, awayFor: 0 }], LEAD.MAX_WAIT, LEAD.FRESH, LEAD.MAX_WAIT)).toBe(true);
    expect(gateOpen([], 0, LEAD.FRESH, LEAD.MAX_WAIT)).toBe(true);
  });

  it('counts the longest wait only while the dog stands close', () => {
    const shut: Turn = { away: false, awayFor: 0 };
    const fresh: Turn = { away: true, awayFor: 0 };
    // Hanging back: never goes, and the wait starts again, however long he has waited.
    expect(atGate(LEAD.MAX_WAIT + 5, [fresh], false, 1 / 60, LEAD.FRESH, LEAD.MAX_WAIT)).toEqual({ go: false, waited: 0 });
    // Close: waits on a guard who faces the road, goes on his fresh turn or after the longest wait.
    expect(atGate(1, [shut], true, 0.5, LEAD.FRESH, LEAD.MAX_WAIT)).toEqual({ go: false, waited: 1.5 });
    expect(atGate(1, [fresh], true, 0.5, LEAD.FRESH, LEAD.MAX_WAIT)).toEqual({ go: true, waited: 1 });
    expect(atGate(LEAD.MAX_WAIT, [shut], true, 0.5, LEAD.FRESH, LEAD.MAX_WAIT).go).toBe(true);
  });

  /**
   * The guard's beat as the actor walks it (entities/actor.ts `patrol`): to the next point at his
   * speed facing the way he walks, then a pause there, looking round (his facing swinging by
   * `swing` rad at most); the seller and a dog `lag` tiles behind him along the road. For every
   * phase of the beat the seller reaches the gate in, he waits for it to open and crosses: the dog
   * is never inside the guard's cone on the way.
   */
  const beatAt = (t: number, swing: number): { at: Pt; facing: Pt } => {
    const A = L.GUARD_A;
    const B = L.GUARD_B;
    const leg = Math.hypot(B.x - A.x, B.y - A.y) / 1;
    const pause = 1.2;
    const cycle = 2 * (leg + pause);
    const u = ((t % cycle) + cycle) % cycle;
    const dir = (p: Pt, q: Pt) => {
      const l = Math.hypot(q.x - p.x, q.y - p.y);
      return { x: (q.x - p.x) / l, y: (q.y - p.y) / l };
    };
    const turn = (f: Pt, a: number) => ({ x: f.x * Math.cos(a) - f.y * Math.sin(a), y: f.x * Math.sin(a) + f.y * Math.cos(a) });
    if (u < leg) return { at: { x: A.x + (B.x - A.x) * (u / leg), y: A.y + (B.y - A.y) * (u / leg) }, facing: dir(A, B) };
    if (u < leg + pause) return { at: B, facing: turn(dir(A, B), swing) };
    if (u < 2 * leg + pause) {
      const v = u - leg - pause;
      return { at: { x: B.x + (A.x - B.x) * (v / leg), y: B.y + (A.y - B.y) * (v / leg) }, facing: dir(B, A) };
    }
    return { at: A, facing: turn(dir(B, A), swing) };
  };
  const sees = (g: { at: Pt; facing: Pt }, p: Pt) => {
    const dx = p.x - g.at.x;
    const dy = p.y - g.at.y;
    const d = Math.hypot(dx, dy);
    return d <= SIGHT.range && (d < 0.8 || (dx * g.facing.x + dy * g.facing.y) / d >= Math.cos(SIGHT.halfAngle));
  };

  const gate = plan().find((w) => w.gate)!;
  /** Whether the guard, at `t` s into his beat, has his back to the gate's stretch. */
  const away = (t: number, swing: number) => {
    const g = beatAt(t, swing);
    return backTurned(g.at, g.facing, gate.gate!.stretch, GUARD.reach);
  };
  /** His back watched from the follow's start, a beat before `t` (the seller may reach the gate just after a turn, up to FRESH s late). */
  const watched = (t: number, swing: number, dt: number): Turn | undefined => {
    let turn: Turn | undefined;
    for (let u = t - 7; u < t; u += dt) turn = nextTurn(turn, away(u, swing), dt);
    return turn;
  };
  /**
   * From the gate at `t` s into the guard's beat, across at 3.4's pace (1.8 tiles/s) hurried
   * (CROSS_PACE) to the end of the stretch, the dog `lag` behind him on the road, until the dog is
   * past the beat's reach: the longest the dog stays in the guard's cone, seconds.
   */
  const crossing = (t: number, swing: number, lag: number, dt: number): number => {
    const ahead = { x: L.SEL[1]!.x, y: L.SEL[1]!.y };
    const end = plan().find((w) => w.hurry)!.at.x;
    let seen = 0;
    let worst = 0;
    for (let s = 0; ; s += 1.8 * (gate.at.x - s > end ? LEAD.CROSS_PACE : 1) * dt, t += dt) {
      const dog = { x: gate.at.x - s + lag, y: ahead.y };
      if (distToBeat(dog, GUARD.beat) > GUARD.reach && dog.x < L.GUARD_A.x) break;
      seen = sees(beatAt(t, swing), dog) ? seen + dt : 0;
      worst = Math.max(worst, seen);
    }
    return worst;
  };

  // The dog a step behind (the autopilot), as far as the seller sets off with, and nearly as far as he lets him lag.
  for (const swing of [0, 0.75, -0.75])
    for (const lag of [1.1, LEAD.CLOSE, LEAD.WAIT_DISTANCE - 0.2])
      it(`lets the dog cross unseen whenever the seller comes (look-round ${swing} rad, the dog ${lag} tiles behind)`, () => {
        const dt = 1 / 60;
        let worst = 0;
        for (let phase = 0; phase < 6.4; phase += 0.1) {
          let t = phase;
          let turn = watched(phase, swing, dt);
          // Waiting at the gate, the dog close.
          for (let waited = 0; ; t += dt) {
            turn = nextTurn(turn, away(t, swing), dt);
            const at = atGate(waited, [turn], true, dt, LEAD.FRESH, LEAD.MAX_WAIT);
            if (at.go) break;
            waited = at.waited;
            expect(waited).toBeLessThan(LEAD.MAX_WAIT);
          }
          worst = Math.max(worst, crossing(t, swing, lag, dt));
        }
        expect(worst).toBe(0);
      });

  // The dog hangs back at the gate, inside WAIT_DISTANCE but further than CLOSE, longer than the
  // longest wait, then comes close at any moment of the guard's beat (the worst included): the
  // seller still waits for the guard's fresh turn, and the dog, following closely, is never seen.
  for (const swing of [0, 0.75, -0.75])
    it(`lets the dog cross unseen after hanging back longer than the longest wait (look-round ${swing} rad)`, () => {
      const dt = 1 / 60;
      let worst = 0;
      for (let comes = 0; comes < 6.4; comes += 0.1) {
        let t = 0;
        let turn = watched(t, swing, dt);
        let waited = 0;
        // Hanging back from the seller's arrival until MAX_WAIT + 1 + `comes` s, then close.
        for (; ; t += dt) {
          turn = nextTurn(turn, away(t, swing), dt);
          const at = atGate(waited, [turn], t >= LEAD.MAX_WAIT + 1 + comes, dt, LEAD.FRESH, LEAD.MAX_WAIT);
          if (at.go) break;
          waited = at.waited;
          expect(waited).toBeLessThan(LEAD.MAX_WAIT);
        }
        for (const lag of [1.1, 1.3, LEAD.CLOSE]) worst = Math.max(worst, crossing(t, swing, lag, dt));
      }
      expect(worst).toBe(0);
    });
});

describe('following past a guard: the numbers', () => {
  it('puts the dog back further than he must come for the leader to set off', () => {
    expect(LEAD.BEHIND).toBeGreaterThan(LEAD.CLOSE);
    expect(LEAD.CLOSE).toBeLessThan(LEAD.WAIT_DISTANCE);
  });

  it('every waypoint of 3.4 is a point of the path or on it', () => {
    const wps: FollowWaypoint[] = plan();
    const l = pathLengths(PATH);
    for (const w of wps) {
      const on = pointAlong(PATH, l, w.along);
      expect(Math.hypot(on.x - w.at.x, on.y - w.at.y)).toBeLessThan(1e-9);
    }
  });
});
