import { describe, expect, it } from 'vitest';
import { COMBAT, DIFFICULTY } from '../src/config';
import { damageFoe, heartsFor, inArc, newFoe, shieldBlocks, staggerFoe, stepFoe } from '../src/systems/combat';

describe('the sword arc', () => {
  it('hits in front, within range, and misses behind or too far', () => {
    const R = COMBAT.SWORD.RANGE;
    const A = COMBAT.SWORD.HALF_ARC;
    expect(inArc(0, 0, 1, 0, 1, 0.2, R, A)).toBe(true);
    expect(inArc(0, 0, 1, 0, -1, 0, R, A)).toBe(false);
    expect(inArc(0, 0, 1, 0, R + 0.2, 0, R, A)).toBe(false);
    // Nearly on top of him counts as in front.
    expect(inArc(0, 0, 1, 0, -0.1, 0.1, R, A)).toBe(true);
  });
});

describe('foes', () => {
  it('are routed, not killed, when their HP runs out', () => {
    const f = newFoe(2);
    expect(damageFoe(f, 1, 0.5)).toBe('hit');
    expect(f.stun).toBe(0.5);
    expect(damageFoe(f, 1, 0.5)).toBe('routed');
    expect(f.routed).toBe(true);
    expect(damageFoe(f, 1, 0.5)).toBe('none');
  });

  it('two barks rout what one sword blow only wounds', () => {
    const a = newFoe(1);
    expect(damageFoe(a, COMBAT.BARK.DAMAGE, COMBAT.BARK.STUN, false)).toBe('hit');
    expect(damageFoe(a, COMBAT.BARK.DAMAGE, COMBAT.BARK.STUN, false)).toBe('routed');
  });

  it('a bark does not stop a swing already coming; a sword blow does, and costs the swing', () => {
    const f = newFoe(3);
    f.windup = 0.2;
    damageFoe(f, COMBAT.BARK.DAMAGE, COMBAT.BARK.STUN, false);
    expect(f.windup).toBe(0.2);
    expect(f.stun).toBe(0);
    damageFoe(f, COMBAT.SWORD.DAMAGE, COMBAT.SWORD.STUN);
    expect(f.windup).toBe(0);
    expect(f.cooldown).toBeCloseTo(COMBAT.FOE.COOLDOWN - COMBAT.FOE.RECOVER);
  });

  it('wind up when close and off cooldown, then strike, then wait', () => {
    const f = newFoe();
    f.cooldown = 0;
    expect(stepFoe(f, 0.01, 3)).toBe('none');
    expect(stepFoe(f, 0.01, COMBAT.FOE.ATTACK_RANGE - 0.1)).toBe('windup');
    let ev = 'none';
    for (let t = 0; t < COMBAT.FOE.WINDUP + 0.05 && ev === 'none'; t += 0.01) ev = stepFoe(f, 0.01, 0.5);
    expect(ev).toBe('strike');
    expect(f.cooldown).toBeCloseTo(COMBAT.FOE.COOLDOWN);
    expect(stepFoe(f, 0.01, 0.5)).toBe('none');
  });

  it('a foe armed with a longer wind-up (SQUIRE) holds his arm up that long', () => {
    const f = newFoe(COMBAT.FOE.HP, 0.8);
    f.cooldown = 0;
    expect(stepFoe(f, 0.01, 0.5)).toBe('windup');
    expect(f.windup).toBe(0.8);
    let t = 0;
    let ev = 'none';
    while (ev === 'none' && t < 2) {
      ev = stepFoe(f, 0.01, 0.5);
      t += 0.01;
    }
    expect(ev).toBe('strike');
    expect(t).toBeGreaterThan(0.75);
  });

  it('a stagger interrupts the swing', () => {
    const f = newFoe();
    f.cooldown = 0;
    stepFoe(f, 0.01, 0.5);
    expect(f.windup).toBeGreaterThan(0);
    staggerFoe(f, 0.4);
    expect(f.windup).toBe(0);
    expect(stepFoe(f, 0.1, 0.5)).toBe('none');
  });
});

describe('the shield', () => {
  it('takes blows from in front and from the sides, not from behind', () => {
    expect(shieldBlocks(0, 0, 0, 1, 0, 1)).toBe(true);
    expect(shieldBlocks(0, 0, 0, 1, 0.9, 0.5)).toBe(true);
    expect(shieldBlocks(0, 0, 0, 1, 0, -1)).toBe(false);
  });
});

describe('parries', () => {
  it('a foe is open while staggered, mid-swing or just after a swing, guarded otherwise', async () => {
    const { isOpen } = await import('../src/systems/combat');
    const f = newFoe();
    expect(isOpen(f)).toBe(false);
    staggerFoe(f, 0.2);
    expect(isOpen(f)).toBe(true);
    f.stun = 0;
    f.windup = 0.3;
    expect(isOpen(f)).toBe(true);
    f.windup = 0;
    f.cooldown = COMBAT.FOE.COOLDOWN;
    expect(isOpen(f)).toBe(true);
    f.cooldown = COMBAT.FOE.COOLDOWN - COMBAT.FOE.RECOVER - 0.1;
    expect(isOpen(f)).toBe(false);
  });

  it('one blow uses up the opening: its stagger is shorter than the sword cooldown', () => {
    const f = newFoe(3);
    staggerFoe(f, COMBAT.SHIELD.BLOCK_STUN);
    damageFoe(f, COMBAT.SWORD.DAMAGE, COMBAT.SWORD.STUN);
    expect(f.stun).toBe(COMBAT.SWORD.STUN);
    expect(COMBAT.SWORD.STUN).toBeLessThan(COMBAT.SWORD.COOLDOWN);
  });
});

describe('difficulty (config/difficulty.ts)', () => {
  const L = DIFFICULTY.LEVELS;

  it('KNIGHT is the game as tuned: every factor 1, nothing added, nothing forgiven', () => {
    const k = L.knight;
    expect(k.HEARTS).toBe(0);
    expect(k.FORGIVE_KNOCKDOWN).toBe(false);
    for (const v of [k.FOE_WINDUP, k.FOE_SPEED, k.RHYTHM_WINDOW, k.RHYTHM_TEMPO, k.LADDERS_SPAWN, k.BOAT_SPLASH, k.ALERT_GAIN]) expect(v).toBe(1);
    expect(k.BRIDGE_WINDOW).toBe(1);
    for (const h of [3, 5, 6, 7]) expect(heartsFor(h, k)).toBe(h);
  });

  it('SQUIRE is kinder and CRUSADER harder on every knob', () => {
    const { squire: s, knight: k, crusader: c } = L;
    expect(s.HEARTS).toBeGreaterThan(k.HEARTS);
    expect(c.HEARTS).toBeLessThan(k.HEARTS);
    expect(s.FOE_WINDUP).toBeGreaterThan(1);
    expect(c.FOE_WINDUP).toBeLessThan(1);
    expect(s.FOE_SPEED).toBeLessThan(1);
    expect(c.FOE_SPEED).toBeGreaterThan(1);
    expect(s.RHYTHM_WINDOW).toBeGreaterThan(1);
    expect(c.RHYTHM_WINDOW).toBeLessThan(1);
    // The beat games slower for the squire; the crusader keeps the tempo: his narrower window is his difficulty.
    expect(s.RHYTHM_TEMPO).toBeLessThan(1);
    expect(c.RHYTHM_TEMPO).toBe(1);
    expect(s.LADDERS_SPAWN).toBeGreaterThan(1);
    expect(c.LADDERS_SPAWN).toBeLessThan(1);
    // The flying bridge: wider openings and band for the squire, narrower for the crusader.
    expect(s.BRIDGE_WINDOW).toBeGreaterThan(1);
    expect(c.BRIDGE_WINDOW).toBeLessThan(1);
    expect(s.BOAT_SPLASH).toBeLessThan(1);
    expect(c.BOAT_SPLASH).toBeGreaterThan(1);
    expect(s.ALERT_GAIN).toBeLessThan(1);
    expect(c.ALERT_GAIN).toBeGreaterThan(1);
    expect(s.FORGIVE_KNOCKDOWN).toBe(true);
    expect(c.FORGIVE_KNOCKDOWN).toBe(false);
  });

  it('hearts: SQUIRE adds, CRUSADER takes away but never below MIN_HEARTS', () => {
    expect(heartsFor(COMBAT.HEALTH, L.squire)).toBe(COMBAT.HEALTH + L.squire.HEARTS);
    expect(heartsFor(7, L.crusader)).toBe(7 + L.crusader.HEARTS);
    expect(heartsFor(DIFFICULTY.MIN_HEARTS, L.crusader)).toBe(DIFFICULTY.MIN_HEARTS);
    expect(heartsFor(2, L.crusader)).toBe(2);
    expect(heartsFor(6, { ...L.crusader, HEARTS: -9 })).toBe(DIFFICULTY.MIN_HEARTS);
  });
});
