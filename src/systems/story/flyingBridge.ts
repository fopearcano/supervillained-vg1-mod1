/**
 * 7.7, Monday 12 April 1204: the flying bridge of the Bishop of Soissons' ship (Clari 74), pure.
 * "There were not in all the fleet above four or five ships that could reach the towers", and this
 * one "fell foul of one of these towers ... even as the sea, which is never quiet, bare it on". The
 * sea swings the bridge's end across the tower's face and lifts it with the swell: Zampanò, at the
 * ropes, drops it on the tower when the end is high against an opening the axe-man does not hold
 * (Mourtzouphlos sends him "wheresoever he saw that the need was the greatest": to the opening the
 * end is nearest). Then he holds her there against the roll while Andrew of Dureboise lays hold
 * "with feet and hands", "the other knight came in after the first, and after him came in folk a
 * plenty"; and they lash her to the tower. Torn loose, he drops it again; who is over stays over.
 * A drop that misses waits RECOIL (AXE_RECOIL on the axe-man) before the next; misses in a row
 * (each less than MASH_GAP after the last wait ran out) wait MASH_STEP longer each, MASH_MAX more
 * at most: mashing the drop costs time, a calm hand does not. Its misses and tears are its
 * mistakes (bridgeMistakes: the rewards' measure).
 * The game glue and the view: story/minigames/bridge.ts, ui/minigames/bridgeView.ts.
 */

/** The numbers (STORY.BRIDGE, with OPTIONS > DIFFICULTY applied: bridgeConfig). */
export interface BridgeConfig {
  readonly OPENINGS: readonly number[];
  readonly SWING_RATE: number;
  readonly SWING: number;
  readonly SWELL_RATE: number;
  readonly CREST: number;
  readonly BITE_X: number;
  readonly RECOIL: number;
  readonly AXE_RECOIL: number;
  readonly MASH_STEP: number;
  readonly MASH_MAX: number;
  readonly MASH_GAP: number;
  readonly AXE_EVERY: number;
  readonly AXE_FIRST: number;
  readonly ROLL: number;
  readonly ROLL_RATE: number;
  readonly GUST_EVERY: number;
  readonly GUST_TIME: number;
  readonly GUST_KICK: number;
  readonly FIRST_GUST: number;
  readonly GUST_JITTER: number;
  readonly NUDGE: number;
  readonly NEEDLE_MAX: number;
  readonly BAND: number;
  readonly TEAR: number;
  readonly TEAR_TIME: number;
  readonly CROSS_EACH: number;
  readonly CROSSERS: number;
}

/**
 * The tuned numbers with a difficulty's window: wider openings and a wider band (squire), narrower
 * (crusader). The waits after a miss (RECOIL, the MASH_* rule) are the same at every level.
 */
export function bridgeConfig(base: BridgeConfig, window: number): BridgeConfig {
  return { ...base, BITE_X: base.BITE_X * window, BAND: base.BAND * window };
}

export type BridgePhase = 'drop' | 'hold';

/** What the wait before the next drop is for: a drop short of the tower, on the stone, on the axe-man, or a tear ('': none). */
export type BridgeCause = '' | 'air' | 'stone' | 'axe' | 'tore';

export interface BridgeState {
  phase: BridgePhase;
  /** The sea's clock (s). */
  t: number;
  /** Seconds before the next drop can be tried. */
  lock: number;
  /** The opening the axe-man holds (an index into OPENINGS). */
  axe: number;
  axeT: number;
  /** The opening the bridge bit (held). */
  bit: number;
  /** The bridge's lean on its ropes (held): -NEEDLE_MAX..NEEDLE_MAX; out past TEAR it tears loose. */
  needle: number;
  tearT: number;
  /** The man going over now: seconds he has gone (inside the band only). */
  crossT: number;
  crossed: number;
  /** The gust now (signed push a second; 0: none), how long it lasts, and the time to the next. */
  gust: number;
  gustLeft: number;
  gustT: number;
  /** Drops that missed (short, on the stone, on the axe-man) and times she tore loose: the mistakes. */
  misses: number;
  tears: number;
  /** Misses in a row (each less than MASH_GAP after the last wait ran out); 0 after a bite. */
  streak: number;
  /** The sea time the last wait runs out (s). */
  freeAt: number;
  /** What the wait now is for (the board shows it while `lock` runs). */
  cause: BridgeCause;
}

export function newBridge(cfg: BridgeConfig): BridgeState {
  return {
    phase: 'drop',
    t: 0,
    lock: 0,
    axe: Math.floor(cfg.OPENINGS.length / 2),
    axeT: cfg.AXE_FIRST,
    bit: -1,
    needle: 0,
    tearT: 0,
    crossT: 0,
    crossed: 0,
    gust: 0,
    gustLeft: 0,
    gustT: cfg.GUST_EVERY,
    misses: 0,
    tears: 0,
    streak: 0,
    freeAt: 0,
    cause: '',
  };
}

export interface Tip {
  /** Across the tower's face, -1..1. */
  x: number;
  /** Up with the swell, 0 (low in the trough) .. 1 (high on the crest). */
  lift: number;
  /** High enough to reach the openings. */
  atTower: boolean;
}

/** Where the bridge's end is at sea time `t` (it starts low, in the middle). */
export function tipAt(t: number, cfg: BridgeConfig): Tip {
  const x = Math.sin(cfg.SWING_RATE * t) * cfg.SWING;
  const lift = (1 + Math.sin(cfg.SWELL_RATE * t - Math.PI / 2)) / 2;
  return { x, lift, atTower: lift >= cfg.CREST };
}

/** The opening nearest `x`. */
export function nearestOpening(x: number, openings: readonly number[]): number {
  let best = 0;
  for (let k = 1; k < openings.length; k++) if (Math.abs(openings[k]! - x) < Math.abs(openings[best]! - x)) best = k;
  return best;
}

export type DropResult = 'bite' | 'air' | 'stone' | 'axe';

/** What a drop now does: bites an opening, falls short (trough), hits the stone, or meets the axe-man. */
export function dropAt(s: BridgeState, cfg: BridgeConfig): DropResult {
  const tip = tipAt(s.t, cfg);
  if (!tip.atTower) return 'air';
  const k = nearestOpening(tip.x, cfg.OPENINGS);
  if (Math.abs(tip.x - cfg.OPENINGS[k]!) > cfg.BITE_X) return 'stone';
  return k === s.axe ? 'axe' : 'bite';
}

export interface BridgeInput {
  drop: boolean;
  /** Hauls this step: -1 the left rope, 1 the right (several presses add up). */
  haul: number;
}

/**
 * The wait after a drop that missed (`r`), the `streak`-th miss in a row: RECOIL (AXE_RECOIL on
 * the axe-man), MASH_STEP more for each miss in a row before it, MASH_MAX more at most.
 */
export function missRecoil(r: 'air' | 'stone' | 'axe', streak: number, cfg: BridgeConfig): number {
  return (r === 'axe' ? cfg.AXE_RECOIL : cfg.RECOIL) + Math.min(cfg.MASH_MAX, cfg.MASH_STEP * Math.max(0, streak - 1));
}

/** Its mistakes, the rewards' measure (STORY.BRIDGE.CLEAN): the drops that missed and the tears. */
export function bridgeMistakes(s: Pick<BridgeState, 'misses' | 'tears'>): number {
  return s.misses + s.tears;
}

export type BridgeEvent = 'axe-moved' | 'bite' | 'air' | 'stone' | 'axe' | 'gust' | 'crossed' | 'tore' | 'lashed';

/** Lashed to the tower: everyone is over. */
export function bridgeWon(s: BridgeState, cfg: BridgeConfig): boolean {
  return s.crossed >= cfg.CROSSERS;
}

/** One step: the sea, the axe-man, a drop, the ropes and the men going over. `rnd` in [0, 1). */
export function stepBridge(s: BridgeState, input: BridgeInput, dt: number, rnd: () => number, cfg: BridgeConfig): BridgeEvent[] {
  const ev: BridgeEvent[] = [];
  if (bridgeWon(s, cfg)) return ev;
  s.t += dt;
  s.lock = Math.max(0, s.lock - dt);
  if (s.phase === 'drop') {
    s.axeT -= dt;
    if (s.axeT <= 0) {
      s.axeT = cfg.AXE_EVERY;
      const k = nearestOpening(tipAt(s.t, cfg).x, cfg.OPENINGS);
      if (k !== s.axe) {
        s.axe = k;
        ev.push('axe-moved');
      }
    }
    if (input.drop && s.lock <= 0) {
      const r = dropAt(s, cfg);
      ev.push(r);
      if (r === 'bite') {
        s.phase = 'hold';
        s.bit = nearestOpening(tipAt(s.t, cfg).x, cfg.OPENINGS);
        s.needle = 0;
        s.tearT = 0;
        s.crossT = 0;
        s.gust = 0;
        s.gustLeft = 0;
        s.gustT = cfg.GUST_EVERY * cfg.FIRST_GUST;
        s.streak = 0;
        s.cause = '';
      } else {
        s.misses++;
        // In a row: less than MASH_GAP after the last wait ran out (s.t is this step's).
        s.streak = s.streak > 0 && s.t - s.freeAt <= cfg.MASH_GAP ? s.streak + 1 : 1;
        s.lock = missRecoil(r, s.streak, cfg);
        s.freeAt = s.t + s.lock;
        s.cause = r;
      }
    }
    return ev;
  }
  // Held: the gusts, the roll, his hauls.
  if (s.gustLeft > 0) {
    s.gustLeft -= dt;
    if (s.gustLeft <= 0) s.gust = 0;
  }
  s.gustT -= dt;
  if (s.gustT <= 0) {
    s.gustT = cfg.GUST_EVERY * (1 - cfg.GUST_JITTER / 2 + cfg.GUST_JITTER * rnd());
    s.gust = (rnd() < 0.5 ? -1 : 1) * cfg.GUST_KICK;
    s.gustLeft = cfg.GUST_TIME;
    ev.push('gust');
  }
  s.needle += (cfg.ROLL * Math.sin(cfg.ROLL_RATE * s.t) + s.gust) * dt + input.haul * cfg.NUDGE;
  s.needle = Math.max(-cfg.NEEDLE_MAX, Math.min(cfg.NEEDLE_MAX, s.needle));
  const lean = Math.abs(s.needle);
  if (lean < cfg.BAND) {
    s.crossT += dt;
    if (s.crossT >= cfg.CROSS_EACH) {
      s.crossT = 0;
      s.crossed++;
      ev.push(s.crossed >= cfg.CROSSERS ? 'lashed' : 'crossed');
      if (s.crossed >= cfg.CROSSERS) return ev;
    }
  }
  s.tearT = lean > cfg.TEAR ? s.tearT + dt : Math.max(0, s.tearT - dt);
  if (s.tearT >= cfg.TEAR_TIME) {
    s.phase = 'drop';
    s.lock = cfg.RECOIL;
    s.tears++;
    s.cause = 'tore';
    s.freeAt = s.t + s.lock;
    s.crossT = 0;
    s.tearT = 0;
    s.needle = 0;
    s.bit = -1;
    s.axeT = cfg.AXE_FIRST;
    ev.push('tore');
  }
  return ev;
}
