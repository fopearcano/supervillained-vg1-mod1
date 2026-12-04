import { describe, expect, it } from 'vitest';
import { COMBAT } from '../src/config';
import { damageFoe, isOpen, newFoe, staggerFoe, stepFoe } from '../src/systems/combat';
import { clearWay, cutOffLane, distToSegment, inLane, laneDir, laneSide, laneThrough, newRush, rushContact, rushDue, stepRush, type Lane, type RushInput } from '../src/systems/combat/cutOff';
import type { LevelDef } from '../src/systems/world/level';
import { parseAsciiMap } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

const C = COMBAT.CUT_OFF;
const DT = 1 / 60;

/** An open field 20 × 9 with a wall in the middle of its lower half. */
const FIELD = new GameMap({
  def: { id: 't' } as LevelDef,
  ...parseAsciiMap([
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
  ]),
});

/** A foe who cuts across, as story/walk/combat.ts arms one. */
function rusher(): { f: ReturnType<typeof newFoe>; r: ReturnType<typeof newRush> } {
  const f = newFoe(2);
  const r = newRush();
  f.rush = r;
  return { f, r };
}

const input = (over: Partial<RushInput> = {}): RushInput => ({ dt: DT, dist: 3, engaged: true, lane: () => LANE, moved: C.SPEED * DT, arrived: false, ...over });
const LANE: Lane = { from: { x: 2, y: 3 }, to: { x: 9, y: 3 } };

/** Steps the rush for `seconds`; the events in order (no 'none'). */
function run(r: ReturnType<typeof newRush>, f: ReturnType<typeof newFoe>, seconds: number, over: Partial<RushInput> = {}): string[] {
  const out: string[] = [];
  for (let t = 0; t < seconds - 1e-9; t += DT) {
    const ev = stepRush(r, f, input(over));
    if (ev !== 'none') out.push(ev);
  }
  return out;
}

describe('the cut-off lane', () => {
  it('runs from his feet through where they would meet, and on past it', () => {
    // Zampanò at (8, 3) walking south at 2 tiles/s: aimed where he will be when the run gets
    // there (the run-up, then the run to a first guess at the run-up's end).
    const from = { x: 4.5, y: 2.5 };
    const lane = cutOffLane(FIELD, from, { x: 8, y: 3 }, { x: 0, y: 2 })!;
    expect(lane).not.toBeNull();
    const first = { x: 8, y: 3 + 2 * C.WINDUP };
    const t = C.WINDUP + Math.hypot(first.x - from.x, first.y - from.y) / C.SPEED;
    const aim = { x: 8, y: 3 + 2 * t };
    expect(t).toBeGreaterThan(C.WINDUP);
    expect(distToSegment(aim, lane.from, lane.to)).toBeLessThan(1e-6);
    // On past the aim: by OVERSHOOT, unless the ground stops sooner.
    const past = Math.hypot(lane.to.x - aim.x, lane.to.y - aim.y);
    expect(past).toBeGreaterThanOrEqual(C.CONTACT);
    expect(past).toBeLessThanOrEqual(C.OVERSHOOT + 1e-6);
    expect(lane.from).toEqual({ x: 4.5, y: 2.5 });
  });

  it('leads him by LEAD tiles at most, and aims straight at him when he stands still', () => {
    const fast = cutOffLane(FIELD, { x: 3.5, y: 2.5 }, { x: 6, y: 2.5 }, { x: 20, y: 0 })!;
    const aim = { x: 6 + C.LEAD, y: 2.5 };
    expect(distToSegment(aim, fast.from, fast.to)).toBeLessThan(1e-6);
    const still = cutOffLane(FIELD, { x: 3.5, y: 2.5 }, { x: 6, y: 4.5 }, { x: 0, y: 0 })!;
    expect(distToSegment({ x: 6, y: 4.5 }, still.from, still.to)).toBeLessThan(1e-6);
  });

  it('stops short of a wall, and there is no lane through one', () => {
    // East along row 6: the wall at x 11 cuts the overshoot short.
    const short = laneThrough(FIELD, { x: 6.5, y: 6.5 }, { x: 9.5, y: 6.5 })!;
    expect(short.to.x).toBeLessThan(11 - C.BODY + 1e-6);
    expect(short.to.x).toBeGreaterThanOrEqual(9.5 + C.CONTACT);
    // Zampanò behind the wall: no lane.
    expect(laneThrough(FIELD, { x: 8.5, y: 6.5 }, { x: 14.5, y: 6.5 })).toBeNull();
    // Too close to the wall to get CONTACT past him: no lane either.
    expect(laneThrough(FIELD, { x: 6.5, y: 6.5 }, { x: 10.4, y: 6.5 })).toBeNull();
  });

  it('charges straight at him when he comes for Jack, and never cuts behind his own back', () => {
    // Head on: Zampanò 3 tiles east walking west, at Jack. A lead would put the aim past Jack
    // (the lane pointing away from him): the lane runs straight at him instead.
    const from = { x: 3.5, y: 2.5 };
    for (const speed of [4.4, 7.5]) {
      const head = cutOffLane(FIELD, from, { x: 6.5, y: 2.5 }, { x: -speed, y: 0 })!;
      expect(laneDir(head).x).toBeGreaterThan(0.99);
      expect(distToSegment({ x: 6.5, y: 2.5 }, head.from, head.to)).toBeLessThan(1e-6);
    }
    // Slightly off (his way passes within HEAD_ON of Jack): still a charge.
    const near = cutOffLane(FIELD, from, { x: 6.5, y: 3.5 }, { x: -4.4, y: 0 })!;
    expect(distToSegment({ x: 6.5, y: 3.5 }, near.from, near.to)).toBeLessThan(1e-6);
    // Farther off, closing: led, but never past the line across Jack's feet.
    const p = { x: 6.5, y: 4.5 };
    const wide = cutOffLane(FIELD, from, p, { x: -4.4, y: 0 })!;
    expect(wide).not.toBeNull();
    expect(distToSegment(p, wide.from, wide.to)).toBeGreaterThan(C.CONTACT);
    const u = laneDir(wide);
    expect(u.x * (p.x - from.x) + u.y * (p.y - from.y)).toBeGreaterThanOrEqual(-1e-9);
    expect(u.y).toBeGreaterThan(0);
  });

  it('knows a straight way a body can walk, and one a wall cuts', () => {
    expect(clearWay(FIELD, { x: 6.5, y: 6.5 }, { x: 9.5, y: 6.5 })).toBe(true);
    // Through the wall at column 11, though both ends are clear.
    expect(clearWay(FIELD, { x: 9.5, y: 6.5 }, { x: 13.5, y: 6.5 })).toBe(false);
    // Round it, above its top (row 4 is open).
    expect(clearWay(FIELD, { x: 9.5, y: 3.5 }, { x: 13.5, y: 3.5 })).toBe(true);
    // Into a wall.
    expect(clearWay(FIELD, { x: 9.5, y: 6.5 }, { x: 11.5, y: 6.5 })).toBe(false);
  });

  it('falls back on a straight lane when the lead runs into a wall', () => {
    // He heads east into the wall: the lead point is behind it, the straight lane is clear.
    const lane = cutOffLane(FIELD, { x: 7.5, y: 3.5 }, { x: 10, y: 6.5 }, { x: 4, y: 0 })!;
    expect(lane).not.toBeNull();
    expect(distToSegment({ x: 10, y: 6.5 }, lane.from, lane.to)).toBeLessThan(1e-6);
  });

  it('knows which side of it he stands on, and who is in it', () => {
    const below = laneSide(LANE, 5, 4);
    expect(below.x).toBeCloseTo(0, 9);
    expect(below.y).toBe(1);
    const above = laneSide(LANE, 5, 2);
    expect(above.x).toBeCloseTo(0, 9);
    expect(above.y).toBe(-1);
    expect(laneDir(LANE)).toEqual({ x: 1, y: 0, length: 7 });
    const r = newRush();
    const at = LANE.from;
    expect(inLane(r, 5, 3, at)).toBe(false);
    r.phase = 'windup';
    r.lane = LANE;
    expect(inLane(r, 5, 3 + C.CONTACT - 0.01, at)).toBe(true);
    expect(inLane(r, 5, 3 + C.CONTACT + 0.1, at)).toBe(false);
    expect(inLane(r, 5, 3 + C.CONTACT + 0.1, at, 0.2)).toBe(true);
    // Behind his back is not in the lane (more than BODY behind him).
    expect(inLane(r, 0.5, 3, at)).toBe(false);
    expect(inLane(r, at.x - C.BODY + 0.05, 3, at)).toBe(true);
    // In the run: what he has run is no longer the lane.
    r.phase = 'run';
    expect(inLane(r, 4, 3, { x: 6, y: 3 })).toBe(false);
    expect(inLane(r, 7, 3, { x: 6, y: 3 })).toBe(true);
  });

  it('knows when a run-up or a run will reach a point in its lane', () => {
    const r = newRush();
    r.phase = 'windup';
    r.lane = LANE;
    r.t = 0.5;
    expect(rushDue(r, 5, 3, LANE.from)).toBeCloseTo(0.5 + (3 - C.CONTACT) / C.SPEED, 9);
    r.phase = 'run';
    expect(rushDue(r, 5, 3, { x: 4, y: 3 })).toBeCloseTo((1 - C.CONTACT) / C.SPEED, 9);
    // Within CONTACT: now.
    expect(rushDue(r, 4.3, 3, { x: 4, y: 3 })).toBe(0);
  });
});

describe('the cut-off (stepRush)', () => {
  it('waits FIRST seconds, then a run-up only between MIN and MAX tiles from him', () => {
    const { f, r } = rusher();
    expect(run(r, f, C.FIRST - 0.05)).toEqual([]);
    expect(run(r, f, 0.5, { dist: C.MIN - 0.1 })).toEqual([]);
    expect(run(r, f, 0.5, { dist: C.MAX + 0.1 })).toEqual([]);
    expect(run(r, f, 0.5, { engaged: false })).toEqual([]);
    expect(stepRush(r, f, input({ dist: (C.MIN + C.MAX) / 2 }))).toBe('windup');
    expect(r.phase).toBe('windup');
    expect(r.lane).toBe(LANE);
  });

  it('never starts over a swing or a stagger, and looks again after RETRY with no lane', () => {
    const { f, r } = rusher();
    r.t = 0;
    f.windup = COMBAT.FOE.WINDUP;
    expect(stepRush(r, f, input())).toBe('none');
    f.windup = 0;
    f.stun = 0.2;
    expect(stepRush(r, f, input())).toBe('none');
    f.stun = 0;
    let asked = 0;
    expect(
      stepRush(r, f, input({
        lane: () => {
          asked++;
          return null;
        },
      })),
    ).toBe('none');
    expect(r.t).toBe(C.RETRY);
    expect(run(r, f, C.RETRY - 0.05, { lane: () => (asked++, null) })).toEqual([]);
    expect(asked).toBe(1);
  });

  it('run-up, run, miss: winded for WINDED seconds (open), then ready again', () => {
    const { f, r } = rusher();
    r.t = 0;
    expect(stepRush(r, f, input())).toBe('windup');
    expect(run(r, f, C.WINDUP + DT)).toEqual(['run']);
    expect(r.t).toBeGreaterThan(0);
    expect(isOpen(f)).toBe(false);
    // Off the end of the lane without reaching him.
    expect(stepRush(r, f, input({ arrived: true }))).toBe('missed');
    expect(r.phase).toBe('winded');
    expect(isOpen(f)).toBe(true);
    // Winded WINDED seconds, to a step.
    let steps = 0;
    while (stepRush(r, f, input()) !== 'recovered') steps++;
    expect(Math.abs(steps * DT - C.WINDED)).toBeLessThanOrEqual(DT + 1e-9);
    expect(r.phase).toBe('ready');
    expect(r.t).toBe(C.COOLDOWN);
    expect(isOpen(f)).toBe(false);
  });

  it('reaches him once per run, and then is not winded', () => {
    const { f, r } = rusher();
    r.t = 0;
    stepRush(r, f, input());
    run(r, f, C.WINDUP + DT);
    expect(rushContact(r, C.CONTACT + 0.1, 0.5)).toBe(false);
    // Behind his back (out of the drawn lane): no contact.
    expect(rushContact(r, C.CONTACT - 0.1, -C.BODY - 0.05)).toBe(false);
    expect(rushContact(r, C.CONTACT - 0.1, -C.BODY + 0.05)).toBe(true);
    expect(rushContact(r, 0, 0)).toBe(false);
    expect(stepRush(r, f, input({ arrived: true }))).toBe('done');
    expect(r.phase).toBe('ready');
    // Not in a run: no contact.
    expect(rushContact(r, 0, 0)).toBe(false);
  });

  it('a bark or a blow in the run-up, or the shield in the run, breaks it off', () => {
    const { f, r } = rusher();
    r.t = 0;
    stepRush(r, f, input());
    damageFoe(f, COMBAT.BARK.DAMAGE, COMBAT.BARK.STUN, false);
    expect(stepRush(r, f, input())).toBe('cancel');
    expect(r.phase).toBe('ready');
    // The run on the shield.
    const { f: g, r: s } = rusher();
    s.t = 0;
    stepRush(s, g, input());
    run(s, g, C.WINDUP + DT);
    expect(s.phase).toBe('run');
    expect(rushContact(s, 0.1, 0.1)).toBe(true);
    staggerFoe(g, C.BLOCK_STUN);
    expect(stepRush(s, g, input())).toBe('cancel');
    expect(isOpen(g)).toBe(true);
  });

  it('gives up a run that makes no way (a wall), and one that runs out of time', () => {
    const { f, r } = rusher();
    r.t = 0;
    stepRush(r, f, input());
    run(r, f, C.WINDUP + DT);
    // The first steps are free (he has only just set off)...
    expect(stepRush(r, f, input({ moved: 0 }))).toBe('none');
    expect(run(r, f, 0.1, { moved: 0 })).toEqual(['missed']);
    // ...and a run that goes on and on ends with its time (length / SPEED + RUN_SLACK).
    const { f: g, r: s } = rusher();
    s.t = 0;
    stepRush(s, g, input());
    run(s, g, C.WINDUP + DT);
    const left = laneDir(LANE).length / C.SPEED + C.RUN_SLACK;
    expect(run(s, g, left - 3 * DT)).toEqual([]);
    expect(run(s, g, 5 * DT)).toEqual(['missed']);
  });

  it('keeps the swing timers going while it runs, and leaves a plain foe as it was', () => {
    const f = newFoe(2);
    f.cooldown = 1;
    const r = newRush();
    r.t = 0;
    stepRush(r, f, input());
    run(r, f, 0.5);
    expect(f.cooldown).toBeCloseTo(0.5, 5);
    // A routed foe does nothing.
    f.routed = true;
    expect(stepRush(r, f, input())).toBe('none');
    // A foe with no rush: the swing rules and the opening as before.
    const plain = newFoe(2);
    expect('rush' in plain).toBe(false);
    expect(stepFoe(plain, DT, COMBAT.FOE.ATTACK_RANGE)).toBe('none');
    expect(isOpen(plain)).toBe(false);
  });
});
