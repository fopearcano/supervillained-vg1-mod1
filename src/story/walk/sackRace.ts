import { STORY } from '../../config';
import { CHARACTERS } from '../../core/assets/manifest';
import type { Actor, Point, Who } from '../../entities/actor';
import { PropEntity } from '../../entities/prop';
import {
  blowAt,
  carriedSack,
  escaped,
  fall,
  newSackRace,
  oathKept,
  pilotAim,
  runnerSpeed,
  sackRaceDone,
  stepSackRace,
  type Sack,
  type SackEvent,
  type SackRaceState,
} from '../../systems/story/sackRace';
import type { ActionMode } from '../../ui/touch/touchControls';
import { C } from '../../ui/widgets/retro';
import type { StoryScene } from '../engine/storyScene';
import type { Autopilot } from '../pilot/autopilot';
import { carrying, setCarried } from '../steps/carry';
import type { PilotHint, WalkDef, WalkState } from './walkStep';

/** Where a sack is declared: the pile first, then the posts. */
export interface SackPost {
  at: string | Point;
  /** The pointer's name for it while he carries a sack. */
  label: string;
  /** Who stands guard there (the pile has its own guards in the script). */
  who?: Who;
}

/** The race's level data (7.9: content/campaign/chapters/ch7.ts). */
export interface SackRaceDef {
  /** Each runner's way, door to quay: straight segments on walkable ground. */
  paths: Point[][];
  /** Who runs the k-th sack (cycled), and what he says as he drops it (cycled). */
  runners: Who[];
  lines: string[];
  /** One run played by someone else, with his own line (Watson: "OOPS, MAN."). */
  special?: { run: number; who: Who; line: string };
  posts: SackPost[];
}

interface Runner {
  name: string;
  path: number;
  /** The point of his path he is going to. */
  leg: number;
  /** His sack while he has it (dropped: null, and he runs on empty-handed). */
  sack: Sack | null;
}

/**
 * How high over a runner's feet his sack rides (px): on a dog's back, on a man's head (that far
 * under the top of his body box, hat and all: the 120 px cast); and the heap's spacing at a post (tiles).
 */
const HEAD_Z = 24;
const MAN_HEAD = 22;
const HEAP = [
  { x: 0.55, y: 0.25 },
  { x: 0.25, y: 0.6 },
  { x: 0.75, y: 0.65 },
  { x: 0.5, y: 0.95 },
];

/**
 * A sack over a runner's head: it goes where he goes, each step of the world (World.endStep), so
 * it stays on him while a card holds the walk (KNOCKED DOWN) and the runners run on.
 */
class HeadSack extends PropEntity {
  constructor(private readonly runner: Actor) {
    super('sack', 0, runner.gx + 0.02, runner.gy + 0.02, null, false);
    const body = runner.animator ? CHARACTERS[runner.animator.key].body : undefined;
    this.z = body ? -body.box.y - MAN_HEAD : HEAD_Z;
    this.depthBias = 0.6;
  }

  override update(): void {
    this.gx = this.runner.gx + 0.02;
    this.gy = this.runner.gy + 0.02;
    // A man runner fades when Zampanò is behind him (the cast's dogs never do): his sack with him.
    this.fade = this.runner.fade;
  }
}

/**
 * 7.9, the sacks: the game glue of systems/story/sackRace.ts inside a walk (the burned quarter's
 * errand). The runners are actors walking their paths; a sack is a prop over a runner's head,
 * then lying in the street, then a label over Zampanò ("[A SACK]", the lamp's label back once it
 * is declared), then a heap at the post. `walk()` gives the walk's hooks; `clear()` takes the
 * runners and the sacks still about off the stage. One per play of the scene (a script makes it).
 */
export class SackRace {
  private readonly s: SackRaceState = newSackRace(STORY.SACKS);
  private readonly runners: Runner[] = [];
  private readonly props = new Map<Sack, PropEntity>();
  private readonly told = new Set<string>();
  private readonly heaps: number[] = [];
  private posts: Point[] = [];
  private starts: Point[] = [];
  private placed = false;
  /** What he carried before a sack (the lamp), and how he moved. */
  private before: string | null = null;
  private saved = { speed: 1, noRun: false };

  constructor(private readonly def: SackRaceDef) {}

  get declared(): number {
    return this.s.declared;
  }

  get lost(): number {
    return this.s.lost;
  }

  get kept(): boolean {
    return oathKept(this.s, STORY.SACKS);
  }

  /** The walk's hooks (merged into the errand's `walk`). */
  walk(): Pick<WalkDef, 'onUpdate' | 'onPerform' | 'onBlow' | 'onKnockedDown' | 'doneWhen' | 'pointer' | 'pilot'> {
    return {
      onUpdate: (ctx, w, dt) => this.update(ctx, w, dt),
      onPerform: (ctx, _w, mode) => this.perform(ctx, mode),
      onBlow: (ctx, _w, kind) => this.tell(ctx, blowAt(this.s, this.me(ctx), kind, STORY.SACKS)),
      onKnockedDown: (ctx) => this.tell(ctx, fall(this.s, this.me(ctx), STORY.SACKS)),
      doneWhen: () => sackRaceDone(this.s, STORY.SACKS),
      pointer: (ctx) => this.pointer(ctx),
      pilot: (ctx, _w, p) => this.pilot(ctx, p),
    };
  }

  /** The runners and the sacks still about leave the stage (the heaps at the posts stay). */
  clear(ctx: StoryScene): void {
    for (const r of this.runners) if (ctx.actors.has(r.name)) ctx.removeActor(r.name);
    this.runners.length = 0;
    for (const [k, e] of this.props) {
      if (k.where === 'declared') continue;
      ctx.world?.removeEntity(e);
      this.props.delete(k);
    }
    if (carriedSack(this.s)) this.restore(ctx);
  }

  private me(ctx: StoryScene): Point {
    return { x: ctx.player.gx, y: ctx.player.gy };
  }

  private place(ctx: StoryScene): void {
    this.placed = true;
    this.posts = this.def.posts.map((p) => ctx.marker(p.at));
    this.starts = this.def.paths.map((p) => p[0]!);
    this.def.posts.forEach((p, k) => {
      this.heaps.push(0);
      if (p.who) ctx.addActor(`sackPost${k}`, p.who, this.posts[k]!, { kind: 'idle', face: 'player' });
    });
  }

  private update(ctx: StoryScene, _w: WalkState, dt: number): void {
    if (!this.placed) this.place(ctx);
    const ev: SackEvent[] = [];
    // The runners: where they are, and on to the next point of their way (at the quay: gone).
    for (let n = this.runners.length - 1; n >= 0; n--) {
      const r = this.runners[n]!;
      const a = ctx.actors.get(r.name);
      if (!a) {
        this.runners.splice(n, 1);
        continue;
      }
      if (r.sack) {
        r.sack.x = a.gx;
        r.sack.y = a.gy;
      }
      if (!a.arrived) continue;
      const path = this.def.paths[r.path]!;
      r.leg++;
      if (r.leg < path.length) {
        a.setBehavior({ kind: 'goto', to: path[r.leg]!, speed: this.speedOf(r), run: true });
        continue;
      }
      if (r.sack) {
        ev.push(...escaped(this.s, r.sack));
        this.dropProp(ctx, r.sack);
      }
      ctx.removeActor(r.name);
      this.runners.splice(n, 1);
    }
    ev.push(...stepSackRace(this.s, this.me(ctx), this.starts, this.posts, dt, STORY.SACKS));
    this.tell(ctx, ev);
    // Their pace (a sprint when he comes near); the sacks over their heads follow them by themselves.
    for (const r of this.runners) {
      const a = ctx.actors.get(r.name);
      if (a?.behavior.kind === 'goto') a.behavior.speed = this.speedOf(r);
    }
  }

  private speedOf(r: Runner): number {
    return r.sack ? runnerSpeed(r.sack, STORY.SACKS) : STORY.SACKS.SPRINT;
  }

  /** With a sack in his mouth he cannot bark: a muffled woof, nothing more. */
  private perform(ctx: StoryScene, mode: ActionMode): boolean {
    if (!carriedSack(this.s) || (mode !== 'bark' && mode !== 'scene')) return false;
    ctx.game.audio.play('bark', { volume: 0.3, rate: 0.6 });
    ctx.say('MMPH!', this.me(ctx));
    this.once(ctx, 'mouth', 'YOUR MOUTH IS FULL: TAKE IT TO THE PILE OR A POST', C.cyan);
    return true;
  }

  private once(ctx: StoryScene, key: string, text: string, color: string): void {
    if (this.told.has(key)) return;
    this.told.add(key);
    ctx.notice(text, color);
  }

  private tell(ctx: StoryScene, events: readonly SackEvent[]): void {
    const world = ctx.world!;
    const audio = ctx.game.audio;
    for (const e of events) {
      const k = e.sack;
      switch (e.kind) {
        case 'start': {
          const special = this.def.special?.run === k.run ? this.def.special : null;
          const who = special?.who ?? this.def.runners[k.run % this.def.runners.length]!;
          const name = `sackRunner${k.run}`;
          const path = this.def.paths[k.path]!;
          ctx.addActor(name, who, path[0]!, { kind: 'goto', to: path[1] ?? path[0]!, speed: STORY.SACKS.SPEED, run: true });
          this.runners.push({ name, path: k.path, leg: 1, sack: k });
          const head = new HeadSack(ctx.actor(name));
          world.addEntity(head);
          this.props.set(k, head);
          audio.play('click', { volume: 0.4 });
          ctx.notice(this.told.has('start') ? 'ANOTHER SACK RUNS FOR THE SHIPS!' : 'A LOOTER RUNS FOR THE SHIPS WITH A SACK!', C.orange);
          this.told.add('start');
          break;
        }
        case 'sprint':
          break;
        case 'stopped': {
          const r = this.runners.find((x) => x.sack === k);
          const a = r ? ctx.actors.get(r.name) : undefined;
          if (r) r.sack = null;
          // Off his head (the head sack follows him) and into the street.
          this.dropProp(ctx, k);
          const lying = new PropEntity('sack', 0, k.x, k.y, null, false);
          lying.depthBias = -0.2;
          world.addEntity(lying);
          this.props.set(k, lying);
          audio.play('hit');
          if (a) this.speak(ctx, a, k);
          break;
        }
        case 'picked': {
          const e2 = this.props.get(k);
          if (e2) world.removeEntity(e2);
          this.props.delete(k);
          this.before = carrying(ctx);
          this.saved = { speed: ctx.player.speedMul, noRun: ctx.player.noRun };
          setCarried(ctx, 'A SACK', true);
          ctx.player.speedMul = this.saved.speed * STORY.SACKS.CARRY_SPEED;
          ctx.player.noRun = true;
          audio.play('treat');
          this.once(ctx, 'picked', 'A SACK: TO THE PILE, OR TO A POST', C.cyan);
          break;
        }
        case 'declared': {
          this.restore(ctx);
          const post = this.posts[e.post]!;
          const n = this.heaps[e.post]!++;
          const o = HEAP[n % HEAP.length]!;
          const heap = new PropEntity('sack', 0, post.x + o.x, post.y + o.y, null, false);
          world.addEntity(heap);
          this.props.set(k, heap);
          audio.play('coin');
          ctx.notice(`SACK DECLARED (${this.s.declared})`, C.cyan);
          break;
        }
        case 'lost':
          audio.play('hurt', { volume: 0.5 });
          ctx.notice('A SACK GOT AWAY', C.red);
          break;
        case 'fell': {
          this.restore(ctx);
          const lying = new PropEntity('sack', 0, k.x, k.y, null, false);
          lying.depthBias = -0.2;
          world.addEntity(lying);
          this.props.set(k, lying);
          ctx.notice('THE SACK FALLS', C.orange);
          break;
        }
      }
    }
  }

  /** Takes a sack's prop off the stage (it got away with its runner, or it leaves his head). */
  private dropProp(ctx: StoryScene, k: Sack): void {
    const e = this.props.get(k);
    if (e) ctx.world?.removeEntity(e);
    this.props.delete(k);
  }

  /** His label and his pace as they were before the sack. */
  private restore(ctx: StoryScene): void {
    setCarried(ctx, this.before);
    this.before = null;
    ctx.player.speedMul = this.saved.speed;
    ctx.player.noRun = this.saved.noRun;
  }

  private speak(ctx: StoryScene, a: Actor, k: Sack): void {
    const special = this.def.special?.run === k.run ? this.def.special : null;
    const line = special?.line ?? this.def.lines[k.run % this.def.lines.length]!;
    ctx.say(line, { x: a.gx, y: a.gy });
  }

  private pointer(ctx: StoryScene): { at: Point; label: string | null; ring?: boolean } | null {
    if (!this.placed) return null;
    const me = this.me(ctx);
    const near = <T extends Point>(xs: readonly T[]): T | null => {
      let best: T | null = null;
      for (const x of xs) if (!best || Math.hypot(x.x - me.x, x.y - me.y) < Math.hypot(best.x - me.x, best.y - me.y)) best = x;
      return best;
    };
    if (carriedSack(this.s)) {
      const p = near(this.posts);
      return p ? { at: p, label: this.def.posts[this.posts.indexOf(p)]!.label, ring: true } : null;
    }
    const lying = near(this.s.sacks.filter((k) => k.where === 'lying'));
    if (lying) return { at: { x: lying.x, y: lying.y }, label: 'A SACK' };
    const runner = near(this.s.sacks.filter((k) => k.where === 'running'));
    return runner ? { at: { x: runner.x, y: runner.y }, label: 'A SACK FOR THE SHIPS' } : null;
  }

  /** Autopilot: the race first (carry, pick up, chase a runner near enough); else the errand's. */
  private pilot(ctx: StoryScene, p: Autopilot): PilotHint | null {
    if (!this.placed) return null;
    const S = STORY.SACKS;
    const ahead = (k: Sack): Point => {
      const r = this.runners.find((x) => x.sack === k);
      const a = r ? ctx.actors.get(r.name) : undefined;
      const to = a?.behavior.kind === 'goto' ? a.behavior.to : null;
      if (!to) return { x: k.x, y: k.y };
      const d = Math.hypot(to.x - k.x, to.y - k.y);
      const lead = Math.min(d, runnerSpeed(k, S) * S.PILOT_LEAD);
      return d > 0 ? { x: k.x + ((to.x - k.x) / d) * lead, y: k.y + ((to.y - k.y) / d) * lead } : { x: k.x, y: k.y };
    };
    const aim = pilotAim(this.s, this.me(ctx), this.posts, ahead, S.PILOT_CHASE * (0.5 + 0.5 * p.policy.skill), S);
    return aim ? { target: aim.target, act: aim.act, run: aim.run } : null;
  }
}
