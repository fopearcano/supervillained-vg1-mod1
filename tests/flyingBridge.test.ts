import { describe, expect, it } from 'vitest';
import { DIFFICULTIES, DIFFICULTY, STORY } from '../src/config';
import { Rng } from '../src/core/util/rng';
import {
  bridgeConfig,
  bridgeMistakes,
  bridgeWon,
  dropAt,
  missRecoil,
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
  it('a drop on the axe-man is pushed off and locks the next drop for AXE_RECOIL', () => {
    const s = newBridge(CFG);
    s.axe = 0;
    s.axeT = 99;
    s.t = findTime((t) => {
      const tip = tipAt(t + DT, CFG);
      return tip.atTower && Math.abs(tip.x - CFG.OPENINGS[0]!) < CFG.BITE_X * 0.5;
    });
    expect(stepBridge(s, { drop: true, haul: 0 }, DT, () => 0.5, CFG)).toEqual(['axe']);
    expect(s.phase).toBe('drop');
    expect(s.lock).toBeCloseTo(CFG.AXE_RECOIL);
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
  it('a bite holds the bridge at that opening; the first gust comes FIRST_GUST of GUST_EVERY later', () => {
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
    expect(s.gustT).toBeCloseTo(CFG.GUST_EVERY * CFG.FIRST_GUST);
    expect(CFG.FIRST_GUST).toBeLessThan(1);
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
  it('the needle stops at NEEDLE_MAX either way, past the tear marks', () => {
    const s = held();
    for (let k = 0; k < 40; k++) stepBridge(s, { drop: false, haul: 1 }, 0, () => 0.5, CFG);
    expect(s.needle).toBe(CFG.NEEDLE_MAX);
    for (let k = 0; k < 80; k++) stepBridge(s, { drop: false, haul: -1 }, 0, () => 0.5, CFG);
    expect(s.needle).toBe(-CFG.NEEDLE_MAX);
    expect(CFG.NEEDLE_MAX).toBeGreaterThan(CFG.TEAR);
  });
  it('a gust comes every GUST_EVERY, GUST_JITTER of it from the soonest to the latest', () => {
    const next = (r: number): number => {
      const s = held();
      s.gustT = DT / 2;
      expect(stepBridge(s, still, DT, () => r, CFG)).toContain('gust');
      return s.gustT;
    };
    expect(next(0)).toBeCloseTo(CFG.GUST_EVERY * (1 - CFG.GUST_JITTER / 2));
    expect(next(0.5)).toBeCloseTo(CFG.GUST_EVERY);
    expect(next(0.999999)).toBeCloseTo(CFG.GUST_EVERY * (1 + CFG.GUST_JITTER / 2));
    // As tuned: 0.8 to 1.2 of GUST_EVERY.
    expect(CFG.GUST_EVERY * (1 - CFG.GUST_JITTER / 2 + CFG.GUST_JITTER * 0.25)).toBe(CFG.GUST_EVERY * (0.8 + 0.4 * 0.25));
  });
  it('once lashed, a step changes nothing and tells nothing', () => {
    const s = held();
    s.crossed = CFG.CROSSERS;
    s.needle = 0.5;
    const before = { ...s };
    expect(stepBridge(s, { drop: true, haul: 3 }, DT, () => 0.5, CFG)).toEqual([]);
    expect(s).toEqual(before);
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
    expect(squire.BAND).toBeGreaterThan(CFG.BAND);
    expect(crusader.BITE_X).toBeLessThan(CFG.BITE_X);
    expect(crusader.BAND).toBeLessThan(CFG.BAND);
    expect(crusader.CROSS_EACH).toBe(CFG.CROSS_EACH);
    expect(crusader.TEAR).toBe(CFG.TEAR);
    // The waits after a miss, mashed or not, are the same at every level.
    for (const c of [squire, knight, crusader]) {
      expect([c.RECOIL, c.AXE_RECOIL, c.MASH_STEP, c.MASH_MAX, c.MASH_GAP]).toEqual([CFG.RECOIL, CFG.AXE_RECOIL, CFG.MASH_STEP, CFG.MASH_MAX, CFG.MASH_GAP]);
    }
    // The openings never touch: a bite is never ambiguous.
    expect(squire.BITE_X * 2).toBeLessThan(CFG.OPENINGS[1]! - CFG.OPENINGS[0]!);
    // The squire's band stays inside the tear marks: the men go over well before she tears.
    expect(squire.BAND).toBeLessThan(CFG.TEAR);
  });
  it('at CRUSADER every opening is still reached on a crest within a few swells, and a hand on the ropes holds her', () => {
    const crusader = bridgeConfig(CFG, DIFFICULTY.LEVELS.crusader.BRIDGE_WINDOW);
    for (const o of crusader.OPENINGS) {
      const t = findTime((t) => {
        const tip = tipAt(t, crusader);
        return tip.atTower && Math.abs(tip.x - o) < crusader.BITE_X * 0.5;
      });
      expect(t).toBeLessThan(20);
    }
    // One haul every 0.2 s against the needle (slower than the autopilot's) keeps her in the band.
    const s: BridgeState = { ...newBridge(crusader), phase: 'hold', bit: 1 };
    let since = 0;
    for (let k = 0; k < 6000 && !bridgeWon(s, crusader); k++) {
      since += DT;
      let haul = 0;
      if (since >= 0.2 && Math.abs(s.needle) > crusader.BAND * 0.4) {
        haul = s.needle > 0 ? -1 : 1;
        since = 0;
      }
      expect(stepBridge(s, { drop: false, haul }, DT, () => 0.7, crusader)).not.toContain('tore');
    }
    expect(bridgeWon(s, crusader)).toBe(true);
  });
});

describe('the flying bridge: mashing the drop', () => {
  const drop = { drop: true, haul: 0 };
  /** Never against the tower: every drop falls short. */
  const SHORT: BridgeConfig = { ...CFG, CREST: 2 };
  /** Always against the axe-man's one opening. */
  const AXES: BridgeConfig = { ...CFG, CREST: 0, OPENINGS: [0], BITE_X: 2, AXE_FIRST: 999, AXE_EVERY: 999 };
  /** Drops on every step from the start: the wait after each of the first `n` misses. */
  const mashed = (cfg: BridgeConfig, n: number) => {
    const s = newBridge(cfg);
    const locks: number[] = [];
    for (let k = 0; k < 6000 && locks.length < n; k++) {
      const ev = stepBridge(s, drop, DT, () => 0.5, cfg);
      if (ev.some((e) => e === 'air' || e === 'stone' || e === 'axe')) locks.push(s.lock);
    }
    return { s, locks };
  };
  /** Steps without a drop until the wait is over. */
  const waitOut = (s: BridgeState, cfg: BridgeConfig) => {
    for (let k = 0; k < 600 && s.lock > 0; k++) stepBridge(s, still, DT, () => 0.5, cfg);
    expect(s.lock).toBe(0);
  };

  it('misses in a row wait MASH_STEP longer each, MASH_MAX at most', () => {
    const air = mashed(SHORT, 6);
    [0.7, 1.3, 1.9, 2.5, 3.1, 3.1].forEach((v, k) => expect(air.locks[k], `miss ${k + 1}`).toBeCloseTo(v, 6));
    expect(air.s.misses).toBe(6);
    expect(air.s.cause).toBe('air');
    expect(air.s.streak).toBe(6);
    const axes = mashed(AXES, 6);
    expect(axes.s.axe).toBe(0);
    [1.3, 1.9, 2.5, 3.1, 3.7, 3.7].forEach((v, k) => expect(axes.locks[k], `axe ${k + 1}`).toBeCloseTo(v, 6));
    expect(axes.s.cause).toBe('axe');
    // The rule itself, as tuned: RECOIL (AXE_RECOIL) and MASH_STEP a miss in a row, MASH_MAX more at most.
    expect(missRecoil('stone', 1, CFG)).toBe(CFG.RECOIL);
    expect(missRecoil('axe', 1, CFG)).toBe(CFG.AXE_RECOIL);
    expect(missRecoil('air', 99, CFG)).toBeCloseTo(CFG.RECOIL + CFG.MASH_MAX, 9);
  });

  it('a calm drop starts the count again; one sooner than MASH_GAP after the wait is one more in a row', () => {
    const run = (gap: number) => {
      const s = newBridge(SHORT);
      stepBridge(s, drop, DT, () => 0.5, SHORT);
      expect(s.streak).toBe(1);
      waitOut(s, SHORT);
      const freeAt = s.freeAt;
      // The drop lands `gap` (to a step) after the wait ran out.
      while (s.t + DT - freeAt < gap) stepBridge(s, still, DT, () => 0.5, SHORT);
      expect(stepBridge(s, drop, DT, () => 0.5, SHORT)).toEqual(['air']);
      return s;
    };
    const calm = run(CFG.MASH_GAP + 2 * DT);
    expect(calm.lock).toBeCloseTo(CFG.RECOIL, 9);
    expect(calm.streak).toBe(1);
    const quick = run(CFG.MASH_GAP - 2 * DT);
    expect(quick.lock).toBeCloseTo(CFG.RECOIL + CFG.MASH_STEP, 9);
    expect(quick.streak).toBe(2);
    expect(quick.misses).toBe(2);
  });

  it('a bite ends the run, a tear is counted and is no miss in a row', () => {
    const s = newBridge(CFG);
    s.axe = 2;
    s.axeT = 99;
    // Two misses in a row in the trough.
    stepBridge(s, drop, DT, () => 0.5, CFG);
    waitOut(s, CFG);
    stepBridge(s, drop, DT, () => 0.5, CFG);
    expect([s.misses, s.streak, s.cause]).toEqual([2, 2, 'air']);
    waitOut(s, CFG);
    // Then a bite on the left opening.
    s.t = findTime((t) => {
      const tip = tipAt(t + DT, CFG);
      return tip.atTower && Math.abs(tip.x - CFG.OPENINGS[0]!) < CFG.BITE_X * 0.5;
    }, s.t);
    expect(stepBridge(s, drop, DT, () => 0.5, CFG)).toContain('bite');
    expect([s.streak, s.cause]).toEqual([0, '']);
    // Held, she tears loose.
    s.gustT = 99;
    let tore = false;
    for (let k = 0; k < 200 && !tore; k++) {
      s.needle = CFG.TEAR + 0.1;
      tore = stepBridge(s, still, DT, () => 0.5, CFG).includes('tore');
    }
    expect(tore).toBe(true);
    expect([s.tears, s.cause, s.lock]).toEqual([1, 'tore', CFG.RECOIL]);
    expect(bridgeMistakes(s)).toBe(3);
    // The next miss, however soon, waits RECOIL: the first in a row.
    waitOut(s, CFG);
    s.t = findTime((t) => !tipAt(t + DT, CFG).atTower, s.t);
    s.axeT = 99;
    expect(stepBridge(s, drop, DT, () => 0.5, CFG)).toEqual(['air']);
    expect(s.lock).toBe(CFG.RECOIL);
    expect(s.streak).toBe(1);
    expect(bridgeMistakes(s)).toBe(s.misses + s.tears);
    expect(bridgeMistakes(s)).toBe(4);
  });

  /**
   * Players before the first bite, on the rules with the mash rule and without it (MASH_STEP 0, as
   * before 2026-12-13), the same seeds: a masher pressing `rate` times a second (each gap 0.65 to
   * 1.35 of it) from 0 to 2.5 s in, and an honest hand who from 0.5 to 2.5 s in, once the wait is
   * over, looks 0.2 s ahead and, the end then due high against a free opening (within 0.8 of
   * BITE_X), presses then, off by N(0, 0.1 s) (never sooner than 0.08 s). The mean time to the bite.
   */
  const firstBite = (cfg: BridgeConfig, player: 'honest' | number, starts: number): number => {
    let sum = 0;
    for (let k = 0; k < starts; k++) {
      const r = new Rng(1000 + k);
      const s = newBridge(cfg);
      let next = player === 'honest' ? r.range(0.5, 2.5) : r.range(0, 2.5);
      let pressAt = -1;
      // A blind masher's worst start waits minutes at CRUSADER (measured up to 290 s): ten at most.
      for (let n = 0; n < 60 * 600 && s.phase === 'drop'; n++) {
        let press = false;
        if (player === 'honest') {
          if (pressAt < 0 && s.t >= next && s.lock <= 0) {
            const tip = tipAt(s.t + 0.2, cfg);
            const o = nearestOpening(tip.x, cfg.OPENINGS);
            if (tip.atTower && o !== s.axe && Math.abs(tip.x - cfg.OPENINGS[o]!) < 0.8 * cfg.BITE_X) {
              const u = Math.max(1e-12, r.next());
              const z = Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * r.next());
              pressAt = s.t + Math.max(0.08, 0.2 + 0.1 * z);
            }
          }
          if (pressAt >= 0 && s.t + DT >= pressAt) {
            press = true;
            pressAt = -1;
          }
        } else if (s.t + DT >= next) {
          press = true;
          next += (1 / player) * r.range(0.65, 1.35);
        }
        stepBridge(s, { drop: press, haul: 0 }, DT, () => 0.5, cfg);
      }
      expect(s.phase, `start ${k}`).toBe('hold');
      sum += s.t;
    }
    return sum / starts;
  };

  it('measured: a masher waits much longer for the bite, an honest hand no longer', () => {
    for (const d of DIFFICULTIES) {
      const now = bridgeConfig(CFG, DIFFICULTY.LEVELS[d].BRIDGE_WINDOW);
      const before = { ...now, MASH_STEP: 0 };
      for (const rate of [15, 6, 3]) {
        const ratio = firstBite(now, rate, 200) / firstBite(before, rate, 200);
        expect(ratio, `${d}, mashing ${rate} a second`).toBeGreaterThanOrEqual(d === 'squire' ? 1.2 : 1.8);
      }
      expect(Math.abs(firstBite(now, 'honest', 200) - firstBite(before, 'honest', 200)), `${d}, honest`).toBeLessThanOrEqual(0.15);
    }
  });
});
