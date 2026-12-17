/**
 * Level 1's closures (godot/src/content/campaign/chapters/ch1.gd; godot/tests/unit/test_ch1_hooks.gd), computed in the
 * harness's Chromium with src/content/campaign/chapters/ch1.ts on the booted game: the walk hooks, the pilot hints and
 * the run-time steps of 1.1 to 1.5 driven on paths the autopilot's trace (`npm run godot:trace -- --story=1.1`) never
 * takes (the bucket's visor still and walking, barking in the bucket twice, the creaks of the dark corner, the race
 * lost and won, Jack's gate barked open, bumped into fourteen times and turned back from, Jack's cut-off and the jokes
 * from the lower lane, the bullies barked off near and far, nearest first with a tie, the ball picked up where Gomona
 * dropped it, the yawn on the way to the bed).
 *
 * Each case (`cases`, the fixture `hooks`): one sub-level's script built once (`sub.script()`: its closures share the
 * script's `let`s), the steps at `picks` (checked: a walk by its objective, any other step by its kind) run in a
 * StoryScene over the page's game (a fresh campaign, the scene laid out W x H and entered by hand, never pushed: the
 * page's title stays) whose sub-level is the real one with that script; then OPS applied in turn, each followed by a
 * record. Every case draws from the harness's stream seeded with 1 and counted.
 * OPS: ["update", n] n logic steps of the scene (`update(1/60)`: the runner starts and runs the steps, a walk its own
 * hooks); ["at", x, y] Zampanò put at (x, y) (`setPosition`); ["vel", vx, vy] his velocity; ["actor", name, x, y] an
 * actor put there; ["clock", t] the scene's clock (`time`: blockGap's bump interval reads it); ["time", t] the running
 * walk's `w.time`; ["action"], ["hook", dt], ["pilot"] the running walk's `onAction(ctx, w)`, `onUpdate(ctx, w, dt)`,
 * `pilot(ctx, w, null)` called directly (nothing else moves); ["complete"] its `w.complete = true`.
 * A record after each op: { draws, popups: each live popup's words, notices: the notices' words, actors: [name, gx, gy,
 * behaviour kind, its `to` [x, y] or null, speed or null, run or null], props: the bowl, the ball and the dog bed on
 * the stage [kind, gx, gy], visor, duck (the music's ducking), player [gx, gy], step: the running step [kind, a say's
 * text, a walk's objective and its goal's reach (a marker or [x, y])], walk: the running walk's [complete, its data
 * (keys sorted), time] or null, hint: what ["pilot"] returned ([target x, y, act, hold], null) else absent, debug: the
 * scene's debugState() but its `forage` }. Numbers as `d` writes them.
 */
import { CH1 } from '../../../src/content/campaign/chapters/ch1';
import type { SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { ensureCharacters } from '../../../src/core/assets/build';
import { environmentArtBank } from '../../../src/core/assets/environment';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import type { Actor, Behavior } from '../../../src/entities/actor';
import { PropEntity } from '../../../src/entities/prop';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene } from '../../../src/story/engine/storyScene';
import type { WalkState } from '../../../src/story/walk/walkStep';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'level_1';
const SRC = 'src/content/campaign/chapters/ch1.ts';
const DT = 1 / 60;
const W = 216;
const H = 400;
const SEED = 1;
const PROPS = ['bowl', 'ball', 'dogBed'];
const CAST: CharacterKey[] = ['zampano', 'watson', 'confusione', 'professor', 'jack', 'crowdA', 'crowdB', 'crowdC', 'bagnaskiz',
  'sbrimbrulon', 'santina', 'gomona', 'menomale'] as CharacterKey[];

type Op = [string, ...(number | string)[]];

/** A pick: the script's step k, a walk with this objective or a step of this kind ('Object': call, stage...). */
interface Pick {
  k: number;
  walk?: string;
  kind?: string;
}

interface Case {
  name: string;
  sub: string;
  picks: Pick[];
  ops: Op[];
}

interface Sv {
  game: Game;
}

interface WalkLike {
  def: {
    objective: string;
    goal?: { reach: string | { x: number; y: number } };
    onAction?: (ctx: StoryScene, w: WalkState) => void;
    onUpdate?: (ctx: StoryScene, w: WalkState, dt: number) => void;
    pilot?: (ctx: StoryScene, w: WalkState, p: null) => { target: { x: number; y: number }; act?: boolean; hold?: boolean } | null;
  };
  w: WalkState;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

/** The ops of Jack's gate bumped into: each push `EVERY` apart on the scene's clock (the 14th lets him through). */
function bumps(): Op[] {
  const out: Op[] = [];
  for (let k = 1; k <= 15; k++) {
    out.push(['clock', k * 10], ['at', k % 2 ? 7 : 8.25, 3.5], ['hook', DT]);
    // One push too soon after the first: pushed back, no NOPE.
    if (k === 1) out.push(['clock', 10.25], ['at', 7.5, 3.5], ['hook', DT]);
  }
  out.push(['hook', DT]);
  return out;
}

/** The jokes from the lower lane, every 2.4 s, five of them and the first again. */
function jokes(): Op[] {
  const out: Op[] = [['at', 15, 7]];
  for (let k = 0; k < 14; k++) out.push(['hook', 0.5]);
  // Exactly on the lane's edge (gy 6.6): not below it, no joke.
  out.push(['at', 15, 6.6], ['hook', 3]);
  return out;
}

const CASES: Case[] = [
  {
    name: '1.1-bucket',
    sub: '1.1',
    picks: [{ k: 0, kind: 'Object' }, { k: 1, kind: 'Object' }, { k: 5, kind: 'Object' }, { k: 8, walk: 'WALK HOME TO THE IVY GATE. KEEP YOUR HEAD UP' }],
    ops: [
      ['update', 4],
      ['vel', 0, 0], ['hook', 0.5], ['hook', 0.5],
      ['vel', 1, 0], ['hook', 0.25], ['hook', 0.25], ['hook', 0.25],
      ['vel', 0.1, 0.1], ['hook', 0.5], ['hook', 0.25],
      ['vel', 0.2, 0], ['hook', 0.25],
      ['vel', 0, 1], ['hook', 0.125],
      ['action'], ['vel', 1, 0], ['hook', 0.5], ['hook', 0.5], ['hook', 0.5],
      ['action'], ['hook', 0.25],
      ['time', 0.5], ['hook', DT], ['time', 0.7], ['hook', DT], ['hook', DT],
    ],
  },
  {
    name: '1.1-slap',
    sub: '1.1',
    picks: [{ k: 0, kind: 'Object' }, { k: 5, kind: 'Object' }, { k: 9, kind: 'Object' }, { k: 14, kind: 'Object' }],
    ops: [['update', 1], ['at', 8.25, 12.5], ['update', 2], ['actor', 'conf', 9.125, 12.25], ['update', 2]],
  },
  {
    name: '1.2-courage',
    sub: '1.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 7, walk: 'GO TO THE DARK CORNER. TREMBLE IF YOU MUST. DO NOT STOP, DO NOT CHARGE' }],
    ops: [['update', 3], ['hook', 0.75], ['hook', 0.75], ['hook', 0.75], ['hook', 0.75], ['hook', 0.75], ['hook', 0.75], ['hook', 2.2]],
  },
  {
    name: '1.2-race-lost',
    sub: '1.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 14, kind: 'Object' }, { k: 15, walk: 'FIRST TO THE DESK!' }, { k: 16, kind: 'Object' }, { k: 17, kind: 'Object' }],
    ops: [['update', 4], ['actor', 'conf', 5, 4], ['hook', DT], ['actor', 'conf', 5.4, 4], ['hook', DT], ['actor', 'conf', 1.5, 10.5], ['hook', DT],
      ['complete'], ['update', 4]],
  },
  {
    name: '1.2-race-won',
    sub: '1.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 14, kind: 'Object' }, { k: 15, walk: 'FIRST TO THE DESK!' }, { k: 16, kind: 'Object' }, { k: 17, kind: 'Object' }],
    ops: [['update', 4], ['actor', 'conf', 5.8, 4], ['hook', DT], ['actor', 'conf', 5.81, 4], ['hook', DT], ['complete'], ['update', 4]],
  },
  {
    name: '1.2-gate-bark',
    sub: '1.2',
    picks: [{ k: 34, kind: 'Object' }, { k: 41, walk: 'GET THROUGH THE GARDEN GATES TO THE BOWL. DO NOT TURN BACK' }],
    ops: [
      ['update', 3], ['pilot'], ['at', 6, 3.5], ['pilot'], ['at', 5, 3.5], ['pilot'],
      ['at', 4.25, 3.5], ['action'], ['at', 4.5, 3.5], ['action'],
      ['at', 6.25, 3.5], ['action'], ['action'], ['action'], ['action'], ['pilot'], ['hook', DT],
    ],
  },
  {
    name: '1.2-gate-push',
    sub: '1.2',
    picks: [{ k: 34, kind: 'Object' }, { k: 41, walk: 'GET THROUGH THE GARDEN GATES TO THE BOWL. DO NOT TURN BACK' }],
    // (The turned-back ops are filled in from the stage's S: see `turnBack`.)
    ops: [['update', 3]],
  },
  {
    name: '1.3-lane',
    sub: '1.3',
    picks: [{ k: 0, kind: 'Object' }, { k: 10, kind: 'Object' }, { k: 12, walk: "GO HOME BY SANTINA'S GATE. ANY WAY YOU CAN" }],
    ops: [
      ['update', 3], ['pilot'], ['at', 18.5, 5.5], ['pilot'], ['at', 15, 7], ['pilot'], ['at', 19.5, 7], ['pilot'], ['at', 20, 7], ['pilot'],
      ['at', 19.5, 5], ['pilot'], ['at', 12, 6], ['pilot'],
      ['clock', 10], ['at', 17.75, 3.5], ['hook', DT], ['clock', 20], ['at', 18.5, 3.5], ['hook', DT], ['clock', 30], ['at', 18.75, 4.5], ['hook', DT],
      ...jokes(),
    ],
  },
  {
    name: '1.4-bullies',
    sub: '1.4',
    picks: [{ k: 0, kind: 'Object' }, { k: 8, walk: 'BARK GOMONA AND MENOMALE AWAY FROM THE BALL' }, { k: 10, kind: 'Object' },
      { k: 11, kind: 'Object' }, { k: 12, kind: 'Object' }],
    ops: [
      ['update', 3], ['pilot'], ['hook', DT], ['time', 0.75], ['hook', DT], ['time', 0.9], ['hook', DT], ['hook', DT],
      ['actor', 'gomona', 14, 3.5], ['hook', DT],
      ['at', 25, 3.5], ['action'],
      ['actor', 'menomale', 18, 3.5], ['actor', 'gomona', 19, 3.5], ['at', 18.5, 3.5], ['pilot'],
      ['at', 18.25, 3.5], ['pilot'],
      ['at', 16.4, 3.5], ['action'],
      ['at', 18.5, 3.5], ['action'], ['pilot'], ['action'], ['hook', DT], ['action'], ['pilot'], ['action'],
      ['update', 4], ['complete'], ['update', 3],
    ],
  },
  {
    name: '1.4-gomona-first',
    sub: '1.4',
    picks: [{ k: 0, kind: 'Object' }, { k: 8, walk: 'BARK GOMONA AND MENOMALE AWAY FROM THE BALL' }, { k: 10, kind: 'Object' },
      { k: 11, kind: 'Object' }],
    ops: [
      ['update', 3], ['actor', 'menomale', 10, 3.5], ['at', 16.2, 3.5], ['action'], ['action'], ['pilot'], ['action'], ['hook', DT], ['pilot'],
      ['at', 12.5, 3.5], ['action'], ['pilot'], ['update', 4],
    ],
  },
  {
    name: '1.5-bed',
    sub: '1.5',
    picks: [{ k: 0, kind: 'Object' }, { k: 5, walk: 'FIND YOUR DOG BED' }, { k: 7, kind: 'Object' }],
    ops: [['update', 3], ['time', 1.2], ['hook', DT], ['time', 1.25], ['hook', DT], ['hook', DT], ['complete'], ['update', 3]],
  },
];

/** The turned-back ops of Jack's gate: Zampanò west of S (S.x - 1), then on the line (S.x - 0.2), twice each. */
function turnBack(scene: StoryScene): Op[] {
  const s = scene.marker('S');
  return [['at', s.x - 0.2, s.y], ['hook', DT], ['at', s.x - 1, s.y], ['hook', DT], ['hook', DT], ...bumps()];
}

/** The scene's private members the dump reads. */
interface ScenePrivate {
  runner: { current: Step | null };
  notices: { items: readonly { words: string }[] };
}

function priv(s: StoryScene): ScenePrivate {
  return s as unknown as ScenePrivate;
}

type Live = { obj: { content?: { text: string }[] } };

function walkOf(scene: StoryScene): WalkLike | null {
  let cur = priv(scene).runner.current as unknown as { inner?: Step; constructor: { name: string } } | null;
  if (cur && cur.constructor.name === 'ResumeStep') cur = cur.inner as unknown as typeof cur;
  return cur && cur.constructor.name === 'WalkStep' ? (cur as unknown as WalkLike) : null;
}

function stepOf(scene: StoryScene): unknown[] | null {
  const cur = priv(scene).runner.current as unknown as Record<string, unknown> | null;
  if (!cur) return null;
  const kind = (cur as { constructor: { name: string } }).constructor.name;
  const walk = walkOf(scene);
  if (walk) {
    const reach = walk.def.goal?.reach ?? null;
    return [kind, walk.def.objective, typeof reach === 'string' || reach === null ? reach : [d(reach.x), d(reach.y)]];
  }
  return [kind, typeof cur.text === 'string' ? cur.text : null];
}

function behaviorOf(a: Actor): unknown[] {
  const b = a.behavior as Behavior & { to?: { x: number; y: number }; speed?: number; run?: boolean };
  return [b.kind, b.to ? [d(b.to.x), d(b.to.y)] : null, b.speed ?? null, b.run ?? null];
}

function sortedData(data: Record<string, unknown>): unknown {
  const out: Record<string, unknown> = {};
  for (const k of Object.keys(data).sort()) out[k] = enc(data[k]);
  return out;
}

/** debugState() without `forage` (the walk's treats: the forage_walk fixtures' and the trace's). */
function debugOf(scene: StoryScene): Record<string, unknown> {
  const out = scene.debugState();
  delete out.forage;
  return out;
}

function record(scene: StoryScene, draws: number, hint?: unknown): Record<string, unknown> {
  const game = sv().game;
  const walk = walkOf(scene);
  const out: Record<string, unknown> = {
    draws,
    popups: (scene.popups as unknown as { live: Live[] }).live.map((x) => (x.obj.content ? x.obj.content.map((s) => s.text).join('') : null)),
    notices: priv(scene).notices.items.map((n) => n.words),
    actors: [...scene.actors.values()].map((a) => [a.name, d(a.gx), d(a.gy), ...behaviorOf(a)]),
    props: (scene.world?.entities ?? []).filter((e): e is PropEntity => e instanceof PropEntity && PROPS.includes(e.kind))
      .map((e) => [e.kind, d(e.gx), d(e.gy)]),
    visor: d(scene.visor),
    duck: d((game.audio as unknown as { duck: number }).duck),
    player: scene.world ? [d(scene.player.gx), d(scene.player.gy)] : null,
    step: stepOf(scene),
    walk: walk ? [walk.w.complete, sortedData(walk.w.data), d(walk.w.time)] : null,
    debug: enc(debugOf(scene)),
  };
  if (hint !== undefined) out.hint = hint;
  return out;
}

function run(c: Case): unknown {
  const game = sv().game;
  return seeded(SEED, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    try {
      const sub = CH1.subLevels.find((s) => s.id === c.sub)!;
      const all = sub.script();
      const picked = c.picks.map((p) => {
        const step = all[p.k];
        if (!step) throw new Error(`level_1 ${c.name}: no step ${p.k}`);
        const name = step.constructor.name;
        if (p.walk !== undefined) {
          if (name !== 'WalkStep' || (step as unknown as WalkLike).def.objective !== p.walk) throw new Error(`level_1 ${c.name}: step ${p.k} is not the walk ${p.walk}`);
        } else if (name !== p.kind) {
          throw new Error(`level_1 ${c.name}: step ${p.k} is a ${name}, not ${p.kind}`);
        }
        return step;
      });
      const mine: SubLevelDef = { ...sub, script: () => picked };
      const scene = new StoryScene(game, newCampaign(), CH1, mine, { onFinished: () => {}, onMenu: () => {} });
      scene.resize(W, H);
      scene.enter();
      const records: unknown[] = [];
      const ops: Op[] = [...c.ops];
      const applied: Op[] = [];
      for (let k = 0; k < ops.length; k++) {
        const op = ops[k]!;
        const walk = walkOf(scene);
        let hint: unknown;
        switch (op[0]) {
          case 'update':
            for (let s = 0; s < (op[1] as number); s++) scene.update(DT);
            if (c.name === '1.2-gate-push' && k === 0) ops.push(...turnBack(scene));
            break;
          case 'at':
            scene.player.setPosition(op[1] as number, op[2] as number);
            break;
          case 'vel':
            scene.player.vx = op[1] as number;
            scene.player.vy = op[2] as number;
            break;
          case 'actor':
            scene.actor(op[1] as string).setPosition(op[2] as number, op[3] as number);
            break;
          case 'clock':
            scene.time = op[1] as number;
            break;
          case 'time':
            walk!.w.time = op[1] as number;
            break;
          case 'action':
            walk!.def.onAction!(scene, walk!.w);
            break;
          case 'hook':
            walk!.def.onUpdate!(scene, walk!.w, op[1] as number);
            break;
          case 'pilot': {
            const h = walk!.def.pilot!(scene, walk!.w, null);
            hint = h ? [d(h.target.x), d(h.target.y), h.act ?? null, h.hold ?? null] : null;
            break;
          }
          case 'complete':
            walk!.w.complete = true;
            break;
          default:
            throw new Error(`level_1: unknown op ${op[0]}`);
        }
        applied.push(op);
        records.push(record(scene, n, hint));
      }
      scene.exit();
      return { name: c.name, sub: c.sub, picks: c.picks.map((p) => p.k), ops: applied.map((o) => o.map((x) => (typeof x === 'number' ? d(x) : x))), records };
    } finally {
      Math.random = inner;
    }
  });
}

export async function dump(): Promise<Fixture[]> {
  await ensureCharacters(CAST);
  const cases = CASES.map(run);
  return [fixture(AREA, 'hooks', SRC, { bank: environmentArtBank(), seed: SEED, w: W, h: H, cases })];
}
