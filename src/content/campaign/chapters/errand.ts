import { CHARACTERS, type CharacterKey, type SpriteKey } from '../../../core/assets/manifest';
import { COMBAT, STORY } from '../../../config';
import { Rng } from '../../../core/util/rng';
import type { Point, Who } from '../../../entities/actor';
import type { KitId } from '../../../systems/campaign/kit';
import type { Effects } from '../../../systems/campaign/model';
import type { Step } from '../../../story/engine/step';
import type { StoryScene } from '../../../story/engine/storyScene';
import { call } from '../../../story/steps/control';
import type { FightDef, TollLines, TrickLines } from '../../../story/walk/combat';
import { walk, type Pickup, type WalkDef } from '../../../story/walk/walkStep';

/**
 * The errand: each level's long walk over a big stage, with period things to gather and foes to
 * bark off or fight, as the Green Zone walk (1.0) has its treats and its bully. Every level from 2
 * to 8 holds at least that walk's action time (`npm run playtest` checks it). The things lie where
 * the script puts them (`at`) or scattered by the errand's seed (the same every time, spread
 * evenly over `area`); the foes wait where they stand and come at him when he comes near. Knocked
 * down, he gets up where he fell and the foes already routed stay routed.
 */

export interface ErrandThing {
  sprite: SpriteKey;
  /** Said where he picks one up ("A LOAF"). */
  label: string;
  /** How many lie scattered (by the seed), in `area` (default: the errand's). */
  count?: number;
  area?: Rect;
  /** Or where each one lies (markers or grid points). */
  at?: Array<string | Point>;
  /** Applied for each one picked up (a coin of the passage: `{ coins: 1 }`). */
  effects?: Effects;
  /** 'coin' rings like a coin; the default ('relic') like a treat. */
  kind?: Pickup['kind'];
  /** Seen close up when picked up (its detail drawing: the plunder of 7.9). */
  detail?: SpriteKey;
}

export interface ErrandFoe {
  who: Who;
  at: string | Point;
  /**
   * He also cuts across (systems/combat/cutOff.ts): a lane fills on the ground and he dashes down
   * it. Jack's way in the dream errands, as he blocked the gates in 1.2 and 1.3.
   */
  cutOff?: boolean;
  /**
   * He also plays a dirty trick (systems/combat/dirtyTrick.ts): he trots to a spot beside a store
   * near him and squats; a pile is left unless he is stopped. Watson's way in the dream errands,
   * as he dragged the bowl (1.3) and the bucket (4.2): "OOPS, MAN." He needs a `poop` clip.
   */
  trick?: boolean;
  /**
   * He also takes a toll (systems/combat/toll.ts): he trots to a store near him and puts his paw
   * over it, the 1.3 bowl's "YOU KNOW THE TOLL" as a fight move: Bagnaskiz in the dream. One per
   * errand, never with `cutOff` or `trick`, and he needs an `eat` clip.
   */
  toll?: boolean;
}

/** What a foe who cuts across shouts as his run-up starts (in turn), unless the fight says otherwise. */
export const CUT_OFF_LINES = ['NOT THIS WAY, SIGNOR!', 'THIS WAY IS SHUT!', 'GO ROUND, LITTLE KNIGHT!'];

/** What a foe who plays a dirty trick says (Watson's "..., MAN"), unless the fight says otherwise. */
export const TRICK_LINES: TrickLines = {
  go: 'BACK IN A MINUTE, MAN.',
  drop: 'OOPS, MAN.',
  stopped: 'ALL RIGHT, MAN. ALL RIGHT.',
  foiled: 'FAST, MAN.',
  yuck: 'MIND YOUR STEP, MAN.',
};

/** What Bagnaskiz says over a toll (the 1.3 bowl: "SIGNOR VILLANO. YOU KNOW THE TOLL. THE USUAL APOLOGY."), unless the fight says otherwise. */
export const TOLL_LINES: TollLines = {
  go: 'SIGNOR VILLANO. YOU KNOW THE TOLL.',
  take: 'THE USUAL APOLOGY.',
  again: 'AND THE OTHER ONE.',
  stopped: '...',
  foiled: 'YOU CAN PAY, LATER.',
  routed: 'SEE YOU AT THE BOWL.',
};

export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

export interface ErrandDef {
  objective: string;
  /** The count after the objective: `LOAVES` shows "... - LOAVES 3/20". */
  counter: string;
  things: ErrandThing[];
  /** How many of them finish the gathering (default: all). */
  need?: number;
  /** Where the scattered things lie: the same seed, the same places. */
  seed: number;
  /** Where they may lie (grid tiles; default: the whole map). */
  area?: Rect;
  foes?: ErrandFoe[];
  /** The fight with the foes (hp, speed, radius, lines...): all of them routed, unless `rout`. */
  fight?: Omit<FightDef, 'foes' | 'cutOff' | 'trick' | 'toll'>;
  /**
   * The piece of the knight's kit hidden on the errand's stage (systems/campaign/kit.ts), off the
   * beaten track, found by the nose (story/walk/forage.ts): one per dream errand.
   */
  kit?: KitId;
  /** Anything else a walk takes (speed, noRun, onUpdate, onPickup, pilot, goal...). */
  walk?: Omit<Partial<WalkDef>, 'objective' | 'counter' | 'pickups' | 'need' | 'fight' | 'kit'>;
}

/** The free tiles a thing may lie on: walkable, no prop, reachable from where he stands. */
function freeTiles(ctx: StoryScene, area: Rect): Point[] {
  const map = ctx.world!.map;
  const p = ctx.player;
  const reach = map.bfs(Math.floor(p.gx), Math.floor(p.gy));
  const out: Point[] = [];
  for (let j = area.y; j < area.y + area.h; j++) {
    for (let i = area.x; i < area.x + area.w; i++) {
      if (!map.inBounds(i, j) || !map.isWalkable(i, j) || map.propAt(i, j) || reach[map.index(i, j)]! < 0) continue;
      const c = { x: i + 0.5, y: j + 0.5 };
      if (Math.hypot(c.x - p.gx, c.y - p.gy) < STORY.ERRAND.START_CLEAR) continue;
      out.push(c);
    }
  }
  return out;
}

/**
 * Where each thing lies (pure given the map: tests and the lock rely on it). Scattered things are
 * placed one by one at the best of a few random free tiles, the farthest from those already placed.
 */
export function errandPickups(ctx: StoryScene, def: ErrandDef): Pickup[] {
  const map = ctx.world!.map;
  const rng = new Rng(def.seed);
  const placed: Point[] = [];
  const out: Pickup[] = [];
  const whole: Rect = { x: 0, y: 0, w: map.width, h: map.height };
  for (const t of def.things) {
    const base: Omit<Pickup, 'at'> = {
      kind: t.kind ?? 'relic',
      label: t.label,
      sprite: t.sprite,
      bob: true,
      ...(t.effects ? { effects: t.effects } : {}),
      ...(t.detail ? { detail: t.detail } : {}),
    };
    for (const m of t.at ?? []) {
      const at = ctx.marker(m);
      placed.push(at);
      out.push({ ...base, at });
    }
    if (!t.count) continue;
    const free = freeTiles(ctx, t.area ?? def.area ?? whole);
    if (!free.length) throw new Error(`errand ${def.seed}: no free tile for ${t.label}`);
    for (let n = 0; n < t.count; n++) {
      let best = free[0]!;
      let bd = -1;
      for (let k = 0; k < STORY.ERRAND.CANDIDATES; k++) {
        const c = free[rng.int(0, free.length - 1)]!;
        let d = Infinity;
        for (const q of placed) d = Math.min(d, Math.hypot(c.x - q.x, c.y - q.y));
        if (d > bd) [best, bd] = [c, d];
      }
      placed.push(best);
      out.push({ ...base, at: best });
    }
  }
  return out;
}

/** The errand's steps: its foes take their places, then the walk; the foes leave after it. */
export function errand(def: ErrandDef): Step {
  return call((ctx) => {
    const names = (def.foes ?? []).map((f, k) => {
      const name = `errand${def.seed}-${k}`;
      ctx.addActor(name, f.who, f.at, { kind: 'idle', face: 'player' });
      return name;
    });
    const cutOff = names.filter((_, k) => def.foes![k]!.cutOff);
    const trick = names.filter((_, k) => def.foes![k]!.trick);
    const toll = names.filter((_, k) => def.foes![k]!.toll);
    if (toll.length > 1) throw new Error(`errand ${def.seed}: only one foe can take a toll`);
    for (const f of def.foes ?? []) {
      if (!f.toll) continue;
      if (f.cutOff || f.trick) throw new Error(`errand ${def.seed}: ${f.who} cannot take a toll and make another move`);
      // Without the paw drawn, the store would vanish out of nowhere.
      const key = ctx.dress(f.who);
      if (!(key in CHARACTERS) || !CHARACTERS[key as CharacterKey].anims.eat) throw new Error(`errand ${def.seed}: ${f.who} (${key}) has no eat clip for a toll`);
    }
    for (const f of def.foes ?? []) {
      if (!f.trick) continue;
      if (f.cutOff) throw new Error(`errand ${def.seed}: ${f.who} cannot both cut across and play a dirty trick`);
      // Without the squat drawn, the trick would leave a pile out of nowhere.
      const key = ctx.dress(f.who);
      if (!(key in CHARACTERS) || !CHARACTERS[key as CharacterKey].anims.poop) throw new Error(`errand ${def.seed}: ${f.who} (${key}) has no poop clip for a dirty trick`);
    }
    const pickups = errandPickups(ctx, def);
    const need = Math.min(def.need ?? pickups.length, pickups.length);
    // A toll takes only stores over the quota plus KEEP: with none, it could never start.
    if (toll.length && pickups.length - need <= COMBAT.TOLL.KEEP) throw new Error(`errand ${def.seed}: a toll needs more stores than the quota plus KEEP (${pickups.length} for ${need})`);
    ctx.insert([
      walk({
        ...def.walk,
        objective: def.objective,
        counter: def.counter,
        pickups,
        need,
        restartHere: true,
        ...(def.kit ? { kit: def.kit } : {}),
        ...(names.length
          ? {
              fight: {
                ...def.fight,
                foes: names,
                keepRouted: true,
                ...(cutOff.length ? { cutOff, cutOffLines: def.fight?.cutOffLines ?? CUT_OFF_LINES } : {}),
                ...(trick.length ? { trick, trickLines: def.fight?.trickLines ?? TRICK_LINES } : {}),
                ...(toll.length ? { toll, tollLines: def.fight?.tollLines ?? TOLL_LINES } : {}),
              },
            }
          : {}),
      }),
      call((c) => {
        for (const n of names) c.removeActor(n);
      }),
    ]);
  });
}
