import { describe, expect, it } from 'vitest';
import { PLAYER } from '../src/config';
import { aheadVector, facingVector, strideSpeed, type Travel } from '../src/systems/player/stride';

const W = PLAYER.WALK_SPEED;
const free = (vx: number, vy: number, knock = 0): Travel => ({ vx, vy, motionX: vx, motionY: vy, heldBack: false, knock });

describe('stride: his legs, facing and look-ahead follow where he goes', () => {
  it('in the open, everything follows the velocity, as before', () => {
    const t = free(W, 0);
    expect(strideSpeed(t)).toBe(W);
    expect(facingVector(t)).toEqual({ x: W, y: 0 });
    expect(aheadVector(t)).toEqual({ x: W, y: 0 });
    // A push (the ball's magnet) or a knockback in the open does not change the legs.
    expect(strideSpeed({ ...t, motionX: W + 2, knock: 3 })).toBe(W);
  });

  it('pushed straight into a wall: no stride, he keeps facing the wall, the camera does not look into it', () => {
    const t: Travel = { vx: 0, vy: W, motionX: 0, motionY: 1e-13, heldBack: true, knock: 0 };
    expect(strideSpeed(t)).toBeLessThan(PLAYER.MOVING_SPEED);
    expect(facingVector(t)).toEqual({ x: 0, y: W });
    expect(aheadVector(t)).toEqual({ x: 0, y: 0 });
  });

  it('sliding along a wall: the stride is the slide, he faces the slide, the camera looks along it', () => {
    // Pressed in at 18 degrees to the wall (grid +x): he slides along +x at W cos 72.
    const a = (72 * Math.PI) / 180;
    const slide = W * Math.cos(a);
    const t: Travel = { vx: W * Math.cos(a), vy: W * Math.sin(a), motionX: slide, motionY: 0, heldBack: true, knock: 0 };
    expect(strideSpeed(t)).toBeCloseTo(slide);
    expect(facingVector(t)).toEqual({ x: slide, y: 0 });
    expect(aheadVector(t)).toEqual({ x: slide, y: 0 });
  });

  it('the stride never exceeds the velocity (a push along the wall does not speed the legs up)', () => {
    const t: Travel = { vx: 1, vy: 0, motionX: 3, motionY: 0, heldBack: true, knock: 0 };
    expect(strideSpeed(t)).toBe(1);
  });

  it('knocked back into a wall, the facing keeps to the velocity rule', () => {
    const t: Travel = { vx: 2, vy: 0, motionX: 0, motionY: 2, heldBack: true, knock: PLAYER.FACE_SLIDE_MAX_KNOCK + 1 };
    expect(facingVector(t)).toEqual({ x: 2, y: 0 });
  });

  it('too slow to turn: keep the facing', () => {
    expect(facingVector(free(PLAYER.FACE_MIN_SPEED * 0.9, 0))).toBeNull();
    const creeping: Travel = { vx: 0, vy: 0.2, motionX: 0.1, motionY: 0, heldBack: true, knock: 0 };
    expect(facingVector(creeping)).toBeNull();
  });
});
