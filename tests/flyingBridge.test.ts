import { describe, expect, it } from 'vitest';
import { DIFFICULTY, STORY } from '../src/config';
import {
  bridgeConfig,
  bridgeWon,
  dropAt,
  nearestOpening,
  newBridge,
  stepBridge,
  tipAt,
  type BridgeConfig,
  type BridgeState,
} from '../src/systems/story/flyingBridge';

const CFG: BridgeConfig = STORY.BRIDGE;
const DT = 1 / 60;
const still = { drop: false, haul: 0 };

/** The first sea time from `from` where `pred` holds (stepping a 60th). */
function findTime(pred: (t: number) => boolean, from = 0): number {
  for (let t = from; t < from + 120; t += DT) if (pred(t)) return t;
  throw new Error('never');
}

describe('the flying bridge: the sea', () => {
  it('starts low in the middle, swings across the face and reaches the tower on the crest', () => {
    const t0 = tipAt(0, CFG);
    expect(t0.x).toBeCloseTo(0);
    expect(t0.lift).toBeCloseTo(0);
    expect(t0.atTower).toBe(false);
    const crest = Math.PI / CFG.SWELL_RATE;
    expect(tipAt(crest, CFG).lift).toBeCloseTo(1);
    expect(tipAt(crest, CFG).atTower).toBe(true);
    const xs = Array.from({ length: 600 }, (_, k) => tipAt(k * DT, CFG).x);
    expect(Math.max(...xs)).toBeCloseTo(CFG.SWING, 1);
    expect(Math.min(...xs)).toBeCloseTo(-CFG.SWING, 1);
  });
  it('every opening is reached on a crest within a few swells', () => {
    for (const o of CFG.OPENINGS) {
      const t = findTime((t) => {
        const tip = tipAt(t, CFG);
        return tip.atTower && Math.abs(tip.x - o) < CFG.BITE_X;
      });
      expect(t).toBeLessThan(20);
    }
  });
  it('finds the nearest opening', () => {
    expect(nearestOpening(-0.9, CFG.OPENINGS)).toBe(0);
    expect(nearestOpening(0.1, CFG.OPENINGS)).toBe(1);
    expect(nearestOpening(0.5, CFG.OPENINGS)).toBe(2);
  });
});

describe('the flying bridge: the drop', () => {
  const at = (pred: (s: BridgeState) => boolean): BridgeState => {
    const s = newBridge(CFG);
    s.t = findTime((t) => pred({ ...s, t }));
    return s;
  };
  it('falls short in the trough', () => {
    const s = newBridge(CFG);
    expect(dropAt(s, CFG)).toBe('air');
  });
  it('bites a free opening on the crest, scrapes the stone between them, meets the axe-man in his', () => {
    const free = at((s) => {
      const tip = tipAt(s.t, CFG);
      return tip.atTower && Math.abs(tip.x - CFG.OPENINGS[0]!) < CFG.BITE_X * 0.5;
    });
    free.axe = 2;
    expect(dropAt(free, CFG)).toBe('bite');
    free.axe = 0;
    expect(dropAt(free, CFG)).toBe('axe');
    const stone = at((s) => {
      const tip = tipAt(s.t, CFG);
      return tip.atTower && Math.abs(tip.x - (CFG.OPENINGS[0]! + CFG.OPENINGS[1]!) / 2) < 0.03;
    });
    expect(dropAt(stone, CFG)).toBe('stone');
  });
  it('a miss locks the next drop for a moment; the axe-man longer', () => {
    const s = newBridge(CFG);
    expect(stepBridge(s, { drop: true, haul: 0 }, DT, () => 0.5, CFG)).toContain('air');
    expect(s.lock).toBeCloseTo(CFG.RECOIL);
    expect(stepBridge(s, { drop: true, haul: 0 }, DT, () => 0.5, CFG)).toEqual([]);
    expect(CFG.AXE_RECOIL).toBeGreaterThan(CFG.RECOIL);
  });
  it('the axe-man is sent to the opening the end is nearest', () => {
    const s = newBridge(CFG);
    s.t = findTime((t) => tipAt(t + CFG.AXE_FIRST, CFG).x < -0.5) ;
    const before = s.axe;
    let moved = false;
    for (let k = 0; k < Math.ceil(CFG.AXE_FIRST / DT) + 1; k++) if (stepBridge(s, still, DT, () => 0.5, CFG).includes('axe-moved')) moved = true;
    expect(before).toBe(1);
    expect(moved).toBe(true);
    expect(s.axe).toBe(0);
  });
  it('a bite holds the bridge at that opening', () => {
    const s = newBridge(CFG);
    s.axe = 2;
    s.axeT = 99;
    s.t = findTime((t) => {
      const tip = tipAt(t + DT, CFG);
      return tip.atTower && Math.abs(tip.x - CFG.OPENINGS[0]!) < CFG.BITE_X * 0.5;
    });
    expect(stepBridge(s, { drop: true, haul: 0 }, DT, () => 0.5, CFG)).toContain('bite');
    expect(s.phase).toBe('hold');
    expect(s.bit).toBe(0);
  });
});

describe('the flying bridge: held', () => {
  const held = (): BridgeState => ({ ...newBridge(CFG), phase: 'hold', bit: 1, gustT: 99 });
  it('the men go over while the needle is in the band, one every CROSS_EACH s, then she is lashed', () => {
    const s = held();
    const events: string[] = [];
    for (let k = 0; k < 2000 && !bridgeWon(s, CFG); k++) {
      // A perfect hand on the ropes: the needle back to the middle every step.
      s.needle = 0;
      events.push(...stepBridge(s, still, DT, () => 0.5, CFG));
    }
    expect(bridgeWon(s, CFG)).toBe(true);
    expect(events.filter((e) => e === 'crossed')).toHaveLength(CFG.CROSSERS - 1);
    expect(events.at(-1)).toBe('lashed');
    expect(s.t).toBeCloseTo(CFG.CROSS_EACH * CFG.CROSSERS, 0);
  });
  it('nobody goes over out of the band, and past TEAR she tears loose (who is over stays over)', () => {
    const s = held();
    s.crossed = 2;
    s.needle = CFG.TEAR + 0.1;
    let tore = false;
    for (let k = 0; k < Math.ceil(CFG.TEAR_TIME / DT) + 2 && !tore; k++) {
      s.needle = CFG.TEAR + 0.1;
      tore = stepBridge(s, still, DT, () => 0.5, CFG).includes('tore');
      if (!tore) expect(s.crossT).toBe(0);
    }
    expect(tore).toBe(true);
    expect(s.phase).toBe('drop');
    expect(s.crossed).toBe(2);
    expect(s.lock).toBeGreaterThan(0);
  });
  it('a haul moves the needle by NUDGE, either way', () => {
    const s = held();
    s.t = 0;
    stepBridge(s, { drop: false, haul: -1 }, 0, () => 0.5, CFG);
    expect(s.needle).toBeCloseTo(-CFG.NUDGE);
    stepBridge(s, { drop: false, haul: 2 }, 0, () => 0.5, CFG);
    expect(s.needle).toBeCloseTo(CFG.NUDGE);
  });
  it('left alone, the roll and a gust carry her out of the band', () => {
    const s = held();
    s.gustT = 1;
    let out = false;
    for (let k = 0; k < 600; k++) {
      stepBridge(s, still, DT, () => 0.9, CFG);
      if (Math.abs(s.needle) > CFG.BAND) out = true;
    }
    expect(out).toBe(true);
  });
  it('the difficulty widens or narrows the openings and the band only', () => {
    const squire = bridgeConfig(CFG, DIFFICULTY.LEVELS.squire.BRIDGE_WINDOW);
    const knight = bridgeConfig(CFG, DIFFICULTY.LEVELS.knight.BRIDGE_WINDOW);
    const crusader = bridgeConfig(CFG, DIFFICULTY.LEVELS.crusader.BRIDGE_WINDOW);
    expect(knight).toEqual({ ...CFG });
    expect(squire.BITE_X).toBeGreaterThan(CFG.BITE_X);
    expect(crusader.BAND).toBeLessThan(CFG.BAND);
    expect(crusader.CROSS_EACH).toBe(CFG.CROSS_EACH);
    // The openings never touch: a bite is never ambiguous.
    expect(squire.BITE_X * 2).toBeLessThan(CFG.OPENINGS[1]! - CFG.OPENINGS[0]!);
  });
});
