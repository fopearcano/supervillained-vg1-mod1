import { describe, expect, it, vi } from 'vitest';

// The walk's game objects draw with Pixi; what a bark does does not need WebGL.
vi.mock('pixi.js', () => {
  const point = () => ({ x: 0, y: 0, set(this: { x: number; y: number }, x = 0, y = x) { this.x = x; this.y = y; } });
  class Container {
    label = '';
    visible = true;
    alpha = 1;
    x = 0;
    y = 0;
    readonly scale = point();
    readonly position = point();
    addChild(..._children: unknown[]): void {}
    addChildAt(_child: unknown, _index: number): void {}
    getChildIndex(_child: unknown): number {
      return 0;
    }
    removeChild(..._children: unknown[]): void {}
    destroy(_options?: unknown): void {}
  }
  class Sprite extends Container {
    roundPixels = false;
    tint = 0xffffff;
    mask: unknown = null;
    readonly anchor = point();
    constructor(public texture: unknown) {
      super();
    }
  }
  class Graphics extends Container {
    clear(): this {
      return this;
    }
    rect(): this {
      return this;
    }
    fill(): this {
      return this;
    }
  }
  return { Container, Sprite, Graphics };
});
vi.mock('../src/core/assets', () => ({ textures: { get: (name: string) => name } }));

import { AMBUSH, BARK, INPUT } from '../src/config';
import { Emitter } from '../src/core/util/emitter';
import { dirFromGridVector, dirToGridVector } from '../src/core/math/projection';
import { Bagnaskiz } from '../src/entities/critters';
import { Zampano } from '../src/entities/zampano';
import type { Entity } from '../src/entities/entity';
import { Ambush } from '../src/systems/greenZone/ambush';
import type { GameEvents } from '../src/systems/greenZone/events';
import type { Rules, WorldAccess } from '../src/systems/greenZone/rules';
import { barkAllowed, inBarkCone } from '../src/systems/greenZone/threatLogic';
import { Threats } from '../src/systems/greenZone/threats';
import type { Input } from '../src/core/input';
import { parseAsciiMap, type AmbushSettings, type LevelDef } from '../src/systems/world/level';
import { GameMap } from '../src/systems/world/map';

const DT = 1 / 60;

/** An open park, 30 x 30, the start in one corner and the exit in the other. */
function park(): GameMap {
  const rows: string[] = [];
  for (let j = 0; j < 32; j++) {
    let row = '';
    for (let i = 0; i < 32; i++) {
      if (i === 0 || j === 0 || i === 31 || j === 31) row += '#';
      else if (i === 29 && j === 29) row += 'S';
      else if (i === 2 && j === 2) row += 'E';
      else row += '.';
    }
    rows.push(row);
  }
  return new GameMap({ def: { id: 't' } as LevelDef, ...parseAsciiMap(rows) });
}

/** The walk's press of BARK, kept until the walk takes it (as Input keeps it, INPUT.ACTION_TTL s). */
class Presses {
  pending = false;
  taken = 0;
  press(): void {
    this.pending = true;
  }
  consumeAny(_actions: readonly string[]): boolean {
    if (!this.pending) return false;
    this.pending = false;
    this.taken++;
    return true;
  }
}

const LEVEL = {
  id: 't',
  seed: 11,
  events: { underAttack: { threshold: 0.95, scriptedProgress: null }, pollutionWaves: [] },
  spawns: { cats: { first: 1e9, interval: [1e9, 1e9], max: 0 }, balls: { first: 1e9, interval: [1e9, 1e9], max: 0 } },
} as unknown as LevelDef;

const BAND: AmbushSettings = {
  warnFrom: 0.25,
  at: 0.5,
  until: 0.62,
  band: ['bagnaskiz', 'jack', 'watson'],
  voices: [{ who: 'jack', text: "HE'S COMING!" }],
  now: 'NOW!',
};

/** The Green Zone's step for the bark: his legs and states (Rules), then the threats, then the band. */
function walk(opts: { band?: boolean } = {}) {
  const map = park();
  // A spot a little past the middle of the walk (NOW! fires there at once).
  let spot = { x: 15.5, y: 15.5 };
  for (let j = 1; j < 31; j++) for (let i = 1; i < 31; i++) if (Math.abs(map.progressAt(i + 0.5, j + 0.5) - 0.52) < Math.abs(map.progressAt(spot.x, spot.y) - 0.52)) spot = { x: i + 0.5, y: j + 0.5 };
  const player = new Zampano(spot.x, spot.y);
  const events = new Emitter<GameEvents>();
  const heard: Record<string, number> = {};
  for (const k of ['bark', 'barkHit', 'bump', 'bandFlinch', 'bandPoop', 'ambushScare', 'ambushLeave'] as const) {
    heard[k] = 0;
    events.on(k, () => heard[k]!++);
  }
  const world: WorldAccess = { map, player, events, addEntity: (_e: Entity) => {}, removeEntity: (_e: Entity) => {} };
  const piles: Array<{ x: number; y: number }> = [];
  const rules = {
    stats: { barkHits: 0, coins: 0, time: 0 },
    addScore: () => {},
    hunger: { lose: () => false },
    loseLife: () => {},
    dropPoop: (x: number, y: number) => piles.push({ x, y }),
  } as unknown as Rules;
  const threats = new Threats(world, rules, LEVEL);
  const ambush = opts.band ? new Ambush(world, rules, BAND, LEVEL.seed, () => ({ w: 216, h: 400 })) : null;
  threats.band = ambush;
  const input = new Presses();
  const step = (n = 1) => {
    for (let k = 0; k < n; k++) {
      player.setIntent(0, 0);
      player.updateMovement(DT, map);
      threats.update(DT, input as unknown as Input);
      ambush?.update(DT);
    }
  };
  return { map, player, events, heard, rules, threats, ambush, input, piles, step };
}

describe('the real Zampano: the rule and his states agree', () => {
  it('held by the pug or the band he may bark; peeing, squatting, drinking, fetching or leaving he may not', () => {
    const { player } = walk();
    const states = ['free', 'bark', 'eat', 'sniff', 'pee', 'poop', 'fetch', 'hurt', 'scared', 'drink', 'exit'] as const;
    const may = states.filter((s) => {
      player.startAction(s, 1);
      return barkAllowed(player.state, player.controllable, 0);
    });
    expect(may).toEqual(['free', 'bark', 'eat', 'sniff', 'hurt', 'scared']);
  });
});

describe('Bagnaskiz bumps him: he barks back at once', () => {
  it('a bump from behind: the press barks through the flinch, turned to the pug, and hits him', () => {
    const w = walk();
    const { player, threats } = w;
    player.face('N');
    // The pug right behind him (south on the screen), touching: he bumps on the next step.
    const back = dirToGridVector('S');
    const pug = new Bagnaskiz(player.gx + back.x * 0.5, player.gy + back.y * 0.5);
    pug.target = { x: player.gx, y: player.gy };
    threats.pug = pug;
    w.step();
    expect(w.heard.bump).toBe(1);
    expect(player.state).toBe('hurt');
    expect(player.facing).toBe('N');
    // Inside the 0.35 s flinch: the press is taken and he barks.
    w.input.press();
    w.step();
    expect(w.input.taken).toBe(1);
    expect(w.heard.bark).toBe(1);
    expect(player.state).toBe('bark');
    expect(player.controllable).toBe(true);
    // Turned to the pug behind him: the pug is in his bark's cone.
    const f = dirToGridVector(player.facing);
    expect(inBarkCone(player.gx, player.gy, f.x, f.y, pug.gx, pug.gy, BARK.RANGE, BARK.HALF_ANGLE)).toBe(true);
    // The wave travels: a hit within a few steps.
    w.step(20);
    expect(w.heard.barkHit).toBe(1);
    expect(pug.hits).toBe(1);
  });

  it('free, he barks where he faces (no aim help): the pug behind him is missed', () => {
    const w = walk();
    const { player, threats } = w;
    player.face('N');
    const back = dirToGridVector('S');
    const pug = new Bagnaskiz(player.gx + back.x * 2, player.gy + back.y * 2);
    pug.target = { x: pug.gx, y: pug.gy };
    threats.pug = pug;
    w.input.press();
    w.step();
    expect(w.heard.bark).toBe(1);
    expect(player.facing).toBe('N');
    w.step(30);
    expect(pug.hits).toBe(0);
  });
});

describe("a press is kept until the bark can go (not thrown away)", () => {
  it('pressed while he pees: no bark then, the bark as soon as the pee is over', () => {
    const w = walk();
    const { player } = w;
    player.startAction('pee', 0.2);
    expect(w.threats.barkReadiness).toBe(0);
    w.input.press();
    w.step(3);
    expect(w.input.pending).toBe(true);
    expect(w.heard.bark).toBe(0);
    w.step(12);
    expect(player.state).not.toBe('pee');
    expect(w.input.taken).toBe(1);
    expect(w.heard.bark).toBe(1);
  });

  it('pressed in the cooldown: the bark when it runs down, within what Input keeps', () => {
    const w = walk();
    w.input.press();
    w.step();
    expect(w.heard.bark).toBe(1);
    const left = Math.ceil((BARK.COOLDOWN - INPUT.ACTION_TTL) / DT) + 1;
    w.step(left);
    w.input.press();
    w.step();
    expect(w.heard.bark).toBe(1);
    expect(w.input.pending).toBe(true);
    w.step(Math.ceil(INPUT.ACTION_TTL / DT));
    expect(w.heard.bark).toBe(2);
  });

  it("the BARK button's ring: ready while frightened or bumped, empty while peeing", () => {
    const w = walk();
    w.player.startAction('scared', 2);
    expect(w.threats.barkReadiness).toBe(1);
    w.player.startAction('hurt', 0.35);
    expect(w.threats.barkReadiness).toBe(1);
    w.player.startAction('drink', 0.6);
    expect(w.threats.barkReadiness).toBe(0);
  });
});

describe("the band's fright: he barks back", () => {
  /** Walks into the ambush: NOW!, the rush, until the fright starts. */
  function toTheFright() {
    const w = walk({ band: true });
    w.step();
    expect(w.ambush!.director.phase).toBe('jump');
    for (let k = 0; k < 200 && w.ambush!.director.phase !== 'scare'; k++) w.step();
    expect(w.ambush!.director.phase).toBe('scare');
    expect(w.player.state).toBe('scared');
    return w;
  }

  /** Steps until they leave; the fright's length (s). */
  function fright(w: ReturnType<typeof walk>, barkEvery = 0): number {
    let t = 0;
    while (w.ambush!.director.phase === 'scare' && t < 10) {
      if (barkEvery > 0 && Math.round(t / DT) % Math.round(barkEvery / DT) === 0) w.input.press();
      w.step();
      t += DT;
    }
    return t;
  }

  it('never barking, the fright is as it was: frozen SCARE_TIME, six piles', () => {
    const w = toTheFright();
    expect(w.player.stateDuration).toBe(AMBUSH.SCARE_TIME);
    const t = fright(w);
    expect(t).toBeCloseTo(AMBUSH.SCARE_TIME, 1);
    expect(w.heard.bandFlinch).toBe(0);
    expect(w.piles.length).toBe(3 * AMBUSH.POOPS_EACH);
  });

  it('a bark in the fright: he is free at once, the nearest is reached, it flinches and the fright runs shorter', () => {
    const w = toTheFright();
    const before = w.ambush!.band.map((m) => ({ poopIn: m.poopIn, x: m.actor.gx, y: m.actor.gy }));
    w.input.press();
    w.step();
    expect(w.heard.bark).toBe(1);
    expect(w.player.state).toBe('bark');
    expect(w.player.controllable).toBe(true);
    expect(w.heard.bandFlinch).toBeGreaterThanOrEqual(1);
    expect(w.ambush!.director.cutBy).toBeCloseTo(AMBUSH.BARK_BACK_CUT, 9);
    // The ones reached hold their next pile.
    const held = w.ambush!.band.filter((m, k) => m.poopIn > before[k]!.poopIn);
    expect(held.length).toBe(w.heard.bandFlinch);
    // The bark over, he walks again.
    w.step(Math.ceil(BARK.ANIM_TIME / DT) + 1);
    expect(w.player.state).toBe('free');
    const from = { x: w.player.gx, y: w.player.gy };
    w.player.setIntent(0, -1);
    for (let k = 0; k < 10; k++) w.player.updateMovement(DT, w.map);
    expect(Math.hypot(w.player.gx - from.x, w.player.gy - from.y)).toBeGreaterThan(0.1);
  });

  it('barking back all through the fright: they leave sooner and drop fewer piles', () => {
    const w = toTheFright();
    const t = fright(w, BARK.COOLDOWN + 2 * DT);
    expect(w.heard.bark).toBeGreaterThanOrEqual(2);
    expect(w.heard.bandFlinch).toBeGreaterThanOrEqual(2);
    expect(t).toBeLessThan(AMBUSH.SCARE_TIME - AMBUSH.BARK_BACK_CUT);
    expect(t).toBeGreaterThanOrEqual(AMBUSH.SCARE_MIN - DT);
    expect(w.piles.length).toBeLessThan(3 * AMBUSH.POOPS_EACH);
  });

  it('a bark in the rush that reaches them counts in the fright: he is frozen for less', () => {
    const w = walk({ band: true });
    w.step();
    expect(w.ambush!.director.phase).toBe('jump');
    // Wait until one of them is in reach and in front of him, then bark.
    let barked = false;
    for (let k = 0; k < 200 && w.ambush!.director.phase === 'jump'; k++) {
      const near = w.ambush!.band.find((m) => Math.hypot(m.actor.gx - w.player.gx, m.actor.gy - w.player.gy) < AMBUSH.BARK_BACK_RANGE - 0.3);
      if (!barked && near) {
        // Free in the rush he barks where he faces: face that one.
        w.player.face(dirFromGridVector(near.actor.gx - w.player.gx, near.actor.gy - w.player.gy));
        w.input.press();
        barked = true;
      }
      w.step();
    }
    expect(barked).toBe(true);
    expect(w.heard.bandFlinch).toBeGreaterThanOrEqual(1);
    expect(w.ambush!.director.phase).toBe('scare');
    expect(w.player.state).toBe('scared');
    expect(w.player.stateDuration).toBeCloseTo(AMBUSH.SCARE_TIME - AMBUSH.BARK_BACK_CUT, 9);
  });
});
