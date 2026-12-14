import type { SpriteKey } from '../../../core/assets/manifest';
import { STORY } from '../../../config';
import { PropEntity } from '../../../entities/prop';
import { CAST_BOX, CAST_RADIUS, type Actor, type Behavior, type Point } from '../../../entities/actor';
import type { Rect } from '../../../core/math/depth';
import { dirFromGridVector } from '../../../core/math/projection';
import type { Step } from '../../../story/engine/step';
import type { StoryScene } from '../../../story/engine/storyScene';
import { walk, type Pickup, type PilotHint, type WalkState } from '../../../story/walk/walkStep';
import type { Autopilot } from '../../../story/pilot/autopilot';
import { atGate, backTurned, lastCheckpoint, nextTurn, planFollow, screenOverlap, type FollowWaypoint, type Pt, type Turn, type Watcher } from '../../../systems/story/follow';
import { C } from '../../../ui/widgets/retro';

/** Small helpers shared by the chapter scripts. */

export function at(ctx: StoryScene, ...markers: Array<string | Point>): Point[] {
  return markers.map((m) => ctx.marker(m));
}

/** Up and down between markers or grid points (a guard's beat). */
export function patrol(ctx: StoryScene, markers: Array<string | Point>, speed = 1.4, pause = 0.8): Behavior {
  return { kind: 'patrol', points: at(ctx, ...markers), speed, pause };
}

export function wander(ctx: StoryScene, center: string, radius: number, speed = 1): Behavior {
  return { kind: 'wander', center: ctx.marker(center), radius, speed };
}

export function near(ctx: StoryScene, name: string, radius: number): boolean {
  const a = ctx.actors.get(name);
  if (!a) return false;
  return Math.hypot(a.gx - ctx.player.gx, a.gy - ctx.player.gy) <= radius;
}

export function distTo(ctx: StoryScene, p: Point): number {
  return Math.hypot(p.x - ctx.player.gx, p.y - ctx.player.gy);
}

/** Zampanò's bark (sound, animation, popup). */
export function bark(ctx: StoryScene, text = 'WOOF!'): void {
  ctx.player.startAction('bark', 0.3);
  ctx.game.audio.play('bark');
  ctx.say(text, { x: ctx.player.gx, y: ctx.player.gy });
}

// ------------------------------------------------------------------ following someone

export interface FollowOptions {
  objective: string;
  /** Actor to follow (already on the stage). */
  leader: string;
  /** Markers the leader walks through, in order. */
  path: Array<string | Point>;
  speed?: number;
  /** Something said (or done) as the leader reaches each point. */
  onReach?: (ctx: StoryScene, index: number) => void;
  action?: string;
  onAction?: (ctx: StoryScene, w: WalkState) => void;
  pickups?: Pickup[];
  onUpdate?: (ctx: StoryScene, w: WalkState, dt: number) => void;
  caught?: 'restart' | ((ctx: StoryScene, w: WalkState) => Step[]);
  caughtText?: string;
  noRun?: boolean;
  /**
   * Caught (`caught: 'restart'`), he and the leader are put back at the last checkpoint the leader
   * passed, not at the start: one every STORY.LEAD.CHECKPOINT_EVERY tiles of the path and one at
   * the edge of every stretch a guard's beat overlooks, none where a guard could see either of
   * them (systems/story/follow.ts). A checkpoint is passed (CHECKPOINT) as the leader reaches it,
   * a gate he waits at too. The leader stands there facing him, the dog BEHIND tiles back along
   * the path, and sets off again once the dog has come within CLOSE.
   */
  checkpoints?: boolean;
  /**
   * The leader waits at the edge of every stretch of his path a guard's beat overlooks (within the
   * guard's sight range plus STORY.LEAD.SIGHT_MARGIN), looking at the guard, and crosses it only
   * when the guard has just turned his back on it (at most FRESH s before) with the dog close
   * behind him (CLOSE), at CROSS_PACE times his pace: the crossing has the whole of the guard's
   * turned back. A guard who never turns holds him MAX_WAIT s of the dog standing close (`atGate`).
   */
  waitForGuards?: boolean;
}

/** The ground a sighted actor can look over: his beat's points (a wanderer's centre, else where he stands) and how far beyond them. */
function watcherOf(a: Actor): Watcher {
  const b = a.behavior;
  const reach = a.sight!.range + STORY.LEAD.SIGHT_MARGIN;
  if (b.kind === 'patrol') return { beat: b.points, reach };
  if (b.kind === 'wander') return { beat: [b.center], reach: reach + b.radius };
  return { beat: [{ x: a.gx, y: a.gy }], reach };
}

/**
 * He follows someone through the stage (his father into the study, Sbrimbrulon along the quay,
 * the bread seller, the bolt of cloth, the Doge's banner). The leader waits whenever Zampanò
 * falls behind; the walk ends when both have arrived. Caught and sent back (`caught: 'restart'`),
 * the leader goes back too, so the one to follow is beside him again, not standing off-screen
 * where he was caught: to where he started, or with `checkpoints` to the last checkpoint he
 * passed. With `waitForGuards` he waits for a guard to turn his back before crossing his beat.
 */
export function followLeader(o: FollowOptions): Step {
  const L = STORY.LEAD;
  const planned = !!o.checkpoints || !!o.waitForGuards;
  /** The waypoints the leader walks to (the path's points, and the plan's checkpoints and gates). */
  let wps: FollowWaypoint[] | null = null;
  let idx = 0;
  /** Waypoint index the leader is walking to (-1: none, re-issue the order). */
  let current = -1;
  let waiting = false;
  /** Where the leader stood when the walk began. */
  let home: Point | null = null;
  /** The guards (sighted actors) and the ground each looks over, when the walk began. */
  let guards: Actor[] = [];
  let watchers: Watcher[] = [];
  /** Per gate (waypoint index) and guard: his back, as the leader has seen it. */
  const turns = new Map<string, Turn>();
  /** After a put-back: the leader stands facing him until he comes within CLOSE. */
  let held = false;
  /** The gate the leader stands at: seconds waited there with the dog close (-1: not holding at one). */
  let gateWait = -1;
  /** Waypoints the leader has reached, the one he stands at included (its checkpoint passed, announced). */
  let reached = 0;

  const plan = (ctx: StoryScene, a: Actor): FollowWaypoint[] => {
    const start = { x: a.gx, y: a.gy };
    const points = [start, ...o.path.map((m) => ctx.marker(m))];
    if (!planned) return planFollow(points, { every: 0, behind: 0, step: 1, watchers: [], gates: false });
    guards = [...ctx.actors.values()].filter((g) => g.sight && g !== a);
    watchers = guards.map(watcherOf);
    const world = ctx.world!;
    // Room for both of them, and neither hidden behind a house, a wall or a tree (the people
    // standing about now will have moved on), nor drawn against a guard standing at his beat.
    const people = [...ctx.actors.values()];
    const posts = guards.flatMap((g, i) => watchers[i]!.beat.map((at) => ({ at, box: g.cullBox })));
    const fits = (p: Pt, who: 'leader' | 'dog') => {
      const box = who === 'leader' ? a.cullBox : CAST_BOX;
      return !world.map.circleBlocked(p.x, p.y, STORY.SPOT_ROOM) && !world.hidesSpot(p.x, p.y, box, people) && !posts.some((g) => screenOverlap(p, box, g.at, g.box, STORY.SPOT_HIDDEN));
    };
    return planFollow(points, { every: o.checkpoints ? L.CHECKPOINT_EVERY : 0, behind: L.BEHIND, step: L.STEP, watchers, gates: !!o.waitForGuards, fits });
  };

  return walk({
    objective: o.objective,
    action: o.action,
    onAction: o.onAction,
    pickups: o.pickups,
    need: 0,
    caught: o.caught,
    caughtText: o.caughtText,
    caughtBack: o.checkpoints ? () => (wps && lastCheckpoint(wps, reached) >= 0 ? 'BACK TO THE LAST CHECKPOINT' : 'BACK TO WHERE YOU STARTED') : undefined,
    noRun: o.noRun,
    pilot: (ctx) => {
      // Stay a step behind the leader (never on top of where he is going).
      const a = ctx.actors.get(o.leader);
      if (!a) return null;
      const dx = ctx.player.gx - a.gx;
      const dy = ctx.player.gy - a.gy;
      const l = Math.hypot(dx, dy) || 1;
      return { target: { x: a.gx + (dx / l) * 1.1, y: a.gy + (dy / l) * 1.1 }, hold: l < 1.6 };
    },
    onReset: (ctx) => {
      const a = ctx.actors.get(o.leader);
      if (!a || !home) return;
      const k = o.checkpoints && wps ? lastCheckpoint(wps, reached) : -1;
      if (k >= 0) {
        // At the last checkpoint he passed (where no guard sees them), the dog behind him on his path.
        const cp = wps![k]!;
        a.setPosition(cp.at.x, cp.at.y);
        ctx.player.setPosition(cp.back!.x, cp.back!.y);
        ctx.player.face(dirFromGridVector(cp.at.x - cp.back!.x, cp.at.y - cp.back!.y));
        ctx.world!.snapCamera();
        idx = k;
        reached = k + 1;
      } else {
        a.setPosition(home.x, home.y);
        idx = 0;
        reached = 0;
      }
      a.setBehavior({ kind: 'idle', face: 'player' });
      current = -1;
      waiting = false;
      held = planned;
      gateWait = -1;
      // The guards turned while the card was up, unseen: a back turned now is not a fresh turn.
      turns.clear();
    },
    onUpdate: (ctx, w, dt) => {
      const a = ctx.actor(o.leader);
      home ??= { x: a.gx, y: a.gy };
      wps ??= plan(ctx, a);
      const d = Math.hypot(a.gx - ctx.player.gx, a.gy - ctx.player.gy);
      // The guards' backs, watched all along (a turn just before he reaches the gate counts).
      if (o.waitForGuards)
        wps.forEach((wp, k) => {
          for (const i of wp.gate?.watchers ?? []) {
            const g = guards[i]!;
            const key = `${k}:${i}`;
            turns.set(key, nextTurn(turns.get(key), backTurned({ x: g.gx, y: g.gy }, g.facing, wp.gate!.stretch, watchers[i]!.reach), dt));
          }
        });
      if (held && d > L.CLOSE) {
        o.onUpdate?.(ctx, w, dt);
        return;
      }
      held = false;
      if (idx < wps.length) {
        const wp = wps[idx]!;
        const to = wp.at;
        if (d > L.WAIT_DISTANCE) {
          if (!waiting) {
            waiting = true;
            current = -1;
            gateWait = -1;
            a.setBehavior({ kind: 'idle', face: 'player' });
          }
        } else {
          waiting = false;
          if (current !== idx) {
            current = idx;
            if (wp.src !== null) ctx.checkSpot(to, `${o.leader}'s path, point ${wp.src + 1}`);
            a.setBehavior({ kind: 'goto', to, speed: (o.speed ?? L.SPEED) * (wp.hurry ? L.CROSS_PACE : 1) });
          } else if (a.arrived || Math.hypot(a.gx - to.x, a.gy - to.y) < 0.5) {
            if (idx >= reached) {
              reached = idx + 1;
              if (o.checkpoints && wp.back) {
                ctx.notice('CHECKPOINT', C.green);
                ctx.game.audio.play('star');
              }
            }
            const gate = o.waitForGuards ? wp.gate : null;
            if (gate) {
              // At the edge of a guard's beat: looking at him, until his back has just turned and the dog is close.
              if (gateWait < 0) {
                gateWait = 0;
                a.setBehavior({ kind: 'idle' });
              }
              const ts = gate.watchers.map((i) => turns.get(`${idx}:${i}`)!);
              const at = atGate(gateWait, ts, d <= L.CLOSE, dt, L.FRESH, L.MAX_WAIT);
              if (!at.go) {
                const g = guards[gate.watchers[0]!]!;
                a.faceToward(g.gx, g.gy);
                gateWait = at.waited;
                o.onUpdate?.(ctx, w, dt);
                return;
              }
              gateWait = -1;
            }
            if (wp.src !== null) o.onReach?.(ctx, wp.src);
            idx++;
          }
        }
      } else if (d < L.ARRIVE) w.complete = true;
      o.onUpdate?.(ctx, w, dt);
    },
  });
}

// ------------------------------------------------------------------ someone in the way

/** A gap someone stands in (grid box: x0 < gx < x1, y0 < gy < y1). */
export interface Gap {
  x0: number;
  x1: number;
  y0: number;
  y1: number;
}

/**
 * Someone standing in a gap on an east-west lane (Jack in a garden gate): while the player is
 * inside the box he is put back out on the side he came in from and bounced away. Call it every
 * frame; it returns true on a new bump, at most once every STORY.BUMP.EVERY seconds however long
 * he keeps pushing, so a script reacts once per bump (a line, a count), not once per frame.
 */
export function blockGap(gap: Gap): (ctx: StoryScene) => boolean {
  let last = -Infinity;
  return (ctx) => {
    const p = ctx.player;
    if (p.gx <= gap.x0 || p.gx >= gap.x1 || p.gy <= gap.y0 || p.gy >= gap.y1) return false;
    const west = p.gx - gap.x0 < gap.x1 - p.gx;
    p.gx = west ? gap.x0 : gap.x1;
    p.bounce(west ? -1 : 1, 0);
    if (ctx.time - last < STORY.BUMP.EVERY) return false;
    last = ctx.time;
    return true;
  };
}

// ------------------------------------------------------------------ acting in a lull

export interface LullOptions {
  objective: string;
  action: string;
  /** Where the noise comes from (an actor's name or a marker). */
  source: string | Point;
  /** What fills the air while nobody can be heard. */
  noise: string[];
  noiseColor?: string;
  noiseLabel?: string;
  /** Successful acts needed (one per lull). */
  need: number;
  /** Where he must stand to be heard (default: within LULL.RANGE of the source). */
  stand?: string | Point;
  range?: number;
  /** A good act: in a lull, close enough. */
  onGood: (ctx: StoryScene, w: WalkState, count: number) => void;
  /** Acting under the noise. */
  drowned?: string;
  actText?: string;
  /** Whether the autopilot acts at all (7.8: the silent player never does). */
  pilotActs?: (p: Autopilot) => boolean;
  onUpdate?: (ctx: StoryScene, w: WalkState, dt: number) => void;
  /** The walk's treats (story/walk/forage.ts): `false` lays none (in a church). */
  forage?: boolean;
}

/**
 * A voice (a preacher, trumpets, a looting crowd) fills the air, then pauses. Only what he does
 * in the pause is heard (2.3, 3.3, 7.8: "the player learns to wait for another voice").
 */
export function lullWalk(o: LullOptions): Step {
  const L = STORY.LULL;
  const rand = (r: readonly number[]) => r[0]! + Math.random() * (r[1]! - r[0]!);
  let talking = true;
  let phaseT = rand(L.TALK) * 0.6;
  let phraseT = 0;
  let k = 0;
  let good = 0;
  let usedThisLull = false;
  const sourceAt = (ctx: StoryScene): Point => {
    if (typeof o.source === 'string' && ctx.actors.has(o.source)) {
      const a = ctx.actor(o.source);
      return { x: a.gx, y: a.gy };
    }
    return ctx.marker(o.source as string | Point);
  };
  const standAt = (ctx: StoryScene): Point => (o.stand ? ctx.marker(o.stand) : sourceAt(ctx));
  const range = o.range ?? L.RANGE;
  return walk({
    objective: o.objective,
    action: o.action,
    need: 0,
    ...(o.forage === false ? { forage: false } : {}),
    pilot: (ctx, w, p): PilotHint => {
      const s = standAt(ctx);
      const d = distTo(ctx, s);
      const acts = o.pilotActs?.(p) ?? true;
      return { target: s, hold: d < range - 0.6, act: acts && w.data.lull === true && !usedThisLull && d < range - 0.4 };
    },
    onAction: (ctx, w) => {
      if (distTo(ctx, standAt(ctx)) > range) {
        bark(ctx, 'WOOF?');
        ctx.notice('TOO FAR: NOBODY HEARS HIM', C.orange);
        return;
      }
      bark(ctx, o.actText ?? 'WOOF!');
      if (talking) {
        ctx.notice(o.drowned ?? 'LOST UNDER THE NOISE. WAIT FOR A LULL', C.orange);
        return;
      }
      if (usedThisLull) return;
      usedThisLull = true;
      good++;
      o.onGood(ctx, w, good);
    },
    onUpdate: (ctx, w, dt) => {
      phaseT -= dt;
      if (phaseT <= 0) {
        talking = !talking;
        usedThisLull = false;
        phaseT = rand(talking ? L.TALK : L.QUIET);
        phraseT = 0;
      }
      if (talking) {
        phraseT -= dt;
        if (phraseT <= 0) {
          phraseT = L.PHRASE_EVERY;
          ctx.say(o.noise[k++ % o.noise.length]!, sourceAt(ctx), o.noiseColor ?? C.orange);
        }
      }
      w.data.lull = !talking;
      ctx.hud.setMode(
        talking
          ? { label: o.noiseLabel ?? 'NOISE', value: Math.min(1, phaseT / L.TALK[1]), color: 0xff7a1f }
          : { label: 'A LULL: NOW!', value: Math.min(1, phaseT / L.QUIET[1]), color: 0x5ac8ff },
      );
      ctx.hud.setObjective(`${o.objective} (${good}/${o.need})`);
      if (good >= o.need) w.complete = true;
      o.onUpdate?.(ctx, w, dt);
    },
  });
}

// ------------------------------------------------------------------ heard, not seen

/** A sound popping up at a (moving) place every STORY.HEAR_EVERY seconds: for hidden goals. */
export function sounder(text: string, color: string = C.cyan, every: number = STORY.HEAR_EVERY) {
  let t = 0;
  return (ctx: StoryScene, where: Point, dt: number): void => {
    t -= dt;
    if (t > 0) return;
    t = every;
    ctx.say(text, where, color);
  };
}

// ------------------------------------------------------------------ objects on the stage

/** A loose object on the stage (the red ball, the water bowl, a crate): returned so it can move. */
export function placeObject(ctx: StoryScene, key: SpriteKey, where: string | Point, tint?: number, variant = 0): PropEntity {
  const p = ctx.marker(where);
  const e = new PropEntity(key, variant, p.x, p.y, null, false);
  if (tint !== undefined) e.sprite.tint = tint;
  ctx.world!.addEntity(e);
  return e;
}

/**
 * `p` itself when someone can stand there (STORY.SPOT_ROOM of free ground, as the stage checks its
 * spots), else the walkable tile centre nearest to it: for a place worked out from where the player
 * happens to stand, which some ways of ending a walk put inside a wall or a solid prop.
 */
export function clearNear(ctx: StoryScene, p: Point): Point {
  return ctx.world!.map.circleBlocked(p.x, p.y, STORY.SPOT_ROOM) ? walkableNear(ctx, p) : p;
}

/**
 * Where someone who comes to speak beside the player stands, worked out from where the player
 * happens to be (`around`): the first of `offsets` from it where a body of `radius` fits and no
 * tall thing drawn in front of it (a house, a gate, a tree: they fade for the player only) hides a
 * figure of `box` (World.hidesSpot); else the walkable tile centre nearest to `around`, at least a
 * tile from it, that passes both; else clearNear of the first offset.
 */
export function inSightNear(ctx: StoryScene, around: Point, offsets: readonly Point[], radius: number = CAST_RADIUS, box: Rect = CAST_BOX): Point {
  const world = ctx.world!;
  const ok = (p: Point): boolean => !world.map.circleBlocked(p.x, p.y, radius) && !world.hidesSpot(p.x, p.y, box);
  const spots = offsets.map((o) => ({ x: around.x + o.x, y: around.y + o.y }));
  const fit = spots.find(ok);
  if (fit) return fit;
  let best: Point | null = null;
  let bd = Infinity;
  for (let j = Math.floor(around.y) - 3; j <= Math.floor(around.y) + 3; j++)
    for (let i = Math.floor(around.x) - 3; i <= Math.floor(around.x) + 3; i++) {
      const p = { x: i + 0.5, y: j + 0.5 };
      const d = Math.hypot(p.x - around.x, p.y - around.y);
      if (d >= 1 && d < bd && world.map.isWalkable(i, j) && ok(p)) [best, bd] = [p, d];
    }
  return best ?? clearNear(ctx, spots[0]!);
}

/** The walkable tile center nearest to a point (for things that land where a script puts them). */
export function walkableNear(ctx: StoryScene, p: Point, maxR = 6): Point {
  const map = ctx.world!.map;
  const i0 = Math.floor(p.x);
  const j0 = Math.floor(p.y);
  for (let r = 0; r <= maxR; r++) {
    let best: Point | null = null;
    let bd = Infinity;
    for (let j = j0 - r; j <= j0 + r; j++) {
      for (let i = i0 - r; i <= i0 + r; i++) {
        if (Math.max(Math.abs(i - i0), Math.abs(j - j0)) !== r || !map.isWalkable(i, j)) continue;
        const d = Math.hypot(i + 0.5 - p.x, j + 0.5 - p.y);
        if (d < bd) [best, bd] = [{ x: i + 0.5, y: j + 0.5 }, d];
      }
    }
    if (best) return best;
  }
  return { x: ctx.player.gx, y: ctx.player.gy };
}
