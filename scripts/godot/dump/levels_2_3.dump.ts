/**
 * Levels 2 and 3's closures (godot/src/content/campaign/chapters/ch2.gd and ch3.gd; godot/tests/unit/
 * test_ch2_ch3_hooks.gd), computed in the harness's Chromium with src/content/campaign/chapters/ch2.ts and ch3.ts on
 * the booted game, as scripts/godot/dump/level_1.dump.ts does for level 1: the walk hooks, the pilot hints, the lulls'
 * `onGood`, the followed leaders' `onReach` and `onUpdate`, the band spot's `at`, `thing` and `play`, and the run-time
 * steps (`call`), driven on paths the autopilot's trace may not take: the great helm still, walking and under a bark,
 * the voice behind a door; the vow drowned, too far and heard three times; the armour's charge walked and run; Pierre
 * followed to the road south; Pierre followed through Venice under the bell; the pulley squeaked; the island's calls and
 * the lords' plate; the weeping heard once, then by the whole church; the council overheard from too far, from exactly
 * 1.8 and from close.
 *
 * Each case (`cases`, the fixture `hooks`): one sub-level's script built once (`sub.script()`: its closures share the
 * script's `let`s), the steps at `picks` (checked: a walk by its objective, any other step by its kind) run in a
 * StoryScene over the page's game (a fresh campaign, the scene laid out W x H and entered by hand, never pushed) whose
 * sub-level is the real one with that script; then the ops applied in turn, each followed by a record. Every case
 * draws from the harness's stream seeded with 1 and counted.
 * The ops of level_1.dump.ts (["update", n], ["at", x, y], ["vel", vx, vy], ["actor", name, x, y], ["time", t],
 * ["action"], ["hook", dt], ["pilot"], ["complete"]) and: ["mark", m, dx, dy] Zampanò put at marker m plus (dx, dy);
 * ["hooks", n, dt] n calls of the running walk's onUpdate(ctx, w, dt); ["until", b] (written into the fixture as the
 * ["hooks", n, 1/60] it took) the running walk's onUpdate(ctx, w, 1/60) until its `w.data.lull` is b; ["run", 0|1]
 * Zampanò's `running`; ["perform", mode] the running walk's onPerform(ctx, w, mode), its answer recorded (`performed`);
 * ["lead", n, name] n logic steps of the scene, Zampanò put where `name` stands before each; ["leadAll", name, n, max]
 * (written as the ["lead", n, name] ops it took) such chunks until no walk runs, at most `max`.
 * A record after each op: { draws, popups, notices, actors: [name, gx, gy, its behaviour (every key: a point [x, y], a
 * list of points, its target "player" or the actor's name, the rest as it is), facing [x, y], emote [anim, seconds
 * left], sight [range, halfAngle] or null], things: the band's things on the stage [kind, gx, gy, cue, struck], gear:
 * [the visor's style, the head gear on the stage: [kind, mode]], visor, duck, hud: the HUD's mode [label, value, color]
 * or null, player [gx, gy, facing, state, speedMul, skin], step, walk: the running walk's [complete, data (keys sorted),
 * time] or null, hint (after ["pilot"]), performed (after ["perform"]), debug: debugState() but its `forage` }.
 */
import { CH2 } from '../../../src/content/campaign/chapters/ch2';
import { CH3 } from '../../../src/content/campaign/chapters/ch3';
import { LIDO_PLACES } from '../../../src/content/maps/venicePlan';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { ensureCharacters } from '../../../src/core/assets/build';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { CHARACTERS } from '../../../src/core/assets/manifest';
import type { Actor } from '../../../src/entities/actor';
import { HeadGear } from '../../../src/entities/headGear';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene } from '../../../src/story/engine/storyScene';
import { BandThing } from '../../../src/story/bandThing';
import type { WalkState } from '../../../src/story/walk/walkStep';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'levels_2_3';
const SRC = 'src/content/campaign/chapters/ch3.ts';
const DT = 1 / 60;
const W = 216;
const H = 400;
const SEED = 1;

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
    onPerform?: (ctx: StoryScene, w: WalkState, mode: string) => boolean;
    pilot?: (ctx: StoryScene, w: WalkState, p: null) => { target: { x: number; y: number }; act?: boolean; hold?: boolean } | null;
  };
  w: WalkState;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

/** Zampanò at each lord's tent of 3.2 (LIDO_PLACES.LORD), a step at each. */
function lords(): Op[] {
  const out: Op[] = [];
  for (const p of LIDO_PLACES.LORD) out.push(['at', p.x, p.y], ['update', 2]);
  return out;
}

const CASES: Case[] = [
  {
    name: '2.1-helmet',
    sub: '2.1',
    picks: [{ k: 0, kind: 'Object' }, { k: 4, walk: 'WALK TO THE CITY GATE. KEEP YOUR HEAD UP' }, { k: 5, kind: 'Object' }],
    ops: [
      ['update', 3],
      ['vel', 0, 0], ['hook', 0.5], ['hook', 0.5], ['hook', 0.25],
      ['vel', 1, 0], ['hook', 0.25], ['hook', 0.25], ['hook', 0.25],
      ['vel', 0.1, 0.1], ['hook', 0.5], ['hook', 0.25],
      ['vel', 0.2, 0], ['hook', 0.25],
      ['vel', 1, 0], ['action'], ['hook', 0.5], ['hook', 0.25], ['hook', 0.25], ['hook', 0.5],
      ['hook', 3], ['hook', 0.25],
      ['complete'], ['update', 3],
    ],
  },
  {
    name: '2.2-vow',
    sub: '2.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 3, walk: 'SHOUT YOUR VOW IN THE PAUSES BETWEEN HIS PHRASES' }, { k: 4, kind: 'Object' },
      { k: 6, kind: 'Object' }, { k: 8, kind: 'Object' }, { k: 11, kind: 'Object' }, { k: 17, kind: 'Object' }],
    ops: [
      ['update', 3],
      ['at', 9.5, 17], ['action'],
      ['at', 9.5, 10.5], ['action'],
      ['until', 1], ['action'], ['action'],
      ['until', 0], ['until', 1], ['action'],
      ['until', 0], ['until', 1], ['action'], ['hook', DT],
      ['update', 6],
    ],
  },
  {
    name: '2.3-armour',
    sub: '2.3',
    picks: [{ k: 0, kind: 'Object' }, { k: 3, kind: 'Object' }, { k: 7, kind: 'Object' }, { k: 17, walk: 'TRY OUT THE CHARGE: RUN DOWN THE ROAD' },
      { k: 18, kind: 'Object' }, { k: 21, kind: 'Object' }, { k: 25, kind: 'Object' }, { k: 29, walk: 'FALL IN BEHIND PIERRE. TO VENICE' },
      { k: 32, kind: 'Object' }],
    ops: [
      ['update', 3],
      ['hook', DT], ['run', 1], ['hook', DT], ['run', 0], ['hook', DT],
      ['mark', '6', 0, 0], ['update', 3], ['update', 3],
      ['leadAll', 'pierre', 30, 80],
      ['update', 3],
    ],
  },
  {
    name: '3.1-venice',
    sub: '3.1',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, walk: 'WALK THROUGH VENICE BEHIND PIERRE' }, { k: 3, kind: 'Object' }],
    ops: [['update', 2], ['hook', 3.25], ['hook', 0.5], ['leadAll', 'sbrim', 60, 80], ['update', 2]],
  },
  {
    name: '3.1-pulley',
    sub: '3.1',
    picks: [{ k: 0, kind: 'Object' }, { k: 3, kind: 'Object' }, { k: 4, walk: 'LOOK AT THE SHIPS' }],
    ops: [
      ['update', 3],
      ['perform', 'scene'], ['hook', DT],
      ['mark', '8', 1.5, 0], ['hook', DT], ['hook', DT],
      ['perform', 'look'], ['perform', 'scene'], ['hook', DT], ['update', 30], ['perform', 'bark'], ['update', 90],
      ['action'],
      ['mark', '1', 0, 0], ['update', 2], ['mark', '2', 0, 0], ['update', 2], ['mark', '3', 0, 0], ['update', 2],
      ['update', 3],
    ],
  },
  {
    name: '3.2-island',
    sub: '3.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 10, kind: 'Object' }, { k: 17, kind: 'Object' },
      { k: 21, walk: 'ROUND TWO: THE GREAT LORDS GIVE UP THEIR PLATE' }, { k: 23, walk: 'HAND THE BOWL TO THE MARSHAL' }],
    ops: [['update', 1], ['update', 1], ['update', 1], ['update', 2], ...lords(), ['update', 3], ['mark', 'S', 0, 0], ['update', 3], ['update', 3]],
  },
  {
    name: '3.3-weeping',
    sub: '3.3',
    picks: [{ k: 1, kind: 'Object' }, { k: 4, walk: 'KNEEL. WAIT UNTIL THE CHURCH FALLS QUIET, THEN WEEP' }, { k: 7, kind: 'Object' }],
    ops: [
      ['update', 3],
      ['hooks', 3, 0.25],
      ['mark', '2', 0, 0], ['action'],
      ['until', 1], ['action'],
      ['hook', 0.25], ['hook', 0.25], ['hooks', 4, 0.25],
      ['until', 0], ['until', 1], ['action'],
      ['hook', 0.25], ['hooks', 6, 0.25],
      ['mark', '2', 4, 0], ['action'],
      ['update', 4],
    ],
  },
  {
    name: '3.4-council',
    sub: '3.4',
    picks: [{ k: 0, kind: 'Object' }, { k: 5, kind: 'Object' }, { k: 9, kind: 'Object' }, { k: 14, kind: 'Object' },
      { k: 15, walk: 'OVERHEAR THE COUNCIL (STAY CLOSE)' }, { k: 18, kind: 'Object' }, { k: 23, kind: 'Object' }],
    ops: [
      ['update', 1], ['update', 1], ['update', 1], ['update', 2],
      ['pilot'],
      ['mark', '8', 3, 0], ['hook', 0.5], ['pilot'],
      ['mark', '8', 1.8, 0], ['hook', 0.5],
      ['mark', '8', 1, 0], ['hooks', 4, 0.5], ['hook', 0.5], ['hooks', 3, 0.5], ['hook', 0.5], ['hook', 0.5], ['hook', 0.5],
      ['update', 4],
    ],
  },
];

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

/** A behaviour's value: a point [x, y], a list of them, an entity by name ("player": Zampanò), the rest as it is. */
function valueOf(scene: StoryScene, v: unknown): unknown {
  if (typeof v === 'number') return d(v);
  if (Array.isArray(v)) return v.map((x) => valueOf(scene, x));
  if (v && typeof v === 'object') {
    if (v === scene.player) return 'player';
    if ('gx' in v && 'name' in v) return (v as { name: string }).name;
    const o = v as Record<string, unknown>;
    if (Object.keys(o).length === 2 && typeof o.x === 'number' && typeof o.y === 'number') return [d(o.x), d(o.y)];
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(o)) out[k] = valueOf(scene, x);
    return out;
  }
  return v;
}

function actorOf(scene: StoryScene, a: Actor): unknown[] {
  const p = a as unknown as { emoteAnim: string; emoteLeft: number };
  const b: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(a.behavior)) b[k] = valueOf(scene, v);
  return [a.name, d(a.gx), d(a.gy), b, [d(a.facing.x), d(a.facing.y)], [p.emoteAnim, d(p.emoteLeft)],
    a.sight ? [d(a.sight.range), d(a.sight.halfAngle)] : null];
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

function record(scene: StoryScene, draws: number, extra: Record<string, unknown>): Record<string, unknown> {
  const game = sv().game;
  const walk = walkOf(scene);
  const entities = scene.world?.entities ?? [];
  const mode = (scene.hud as unknown as { mode: { label: string; value: number; color: number } | null }).mode;
  const p = scene.world ? scene.player : null;
  const out: Record<string, unknown> = {
    draws,
    popups: (scene.popups as unknown as { live: Live[] }).live.map((x) => (x.obj.content ? x.obj.content.map((s) => s.text).join('') : null)),
    notices: priv(scene).notices.items.map((n) => n.words),
    actors: [...scene.actors.values()].map((a) => actorOf(scene, a)),
    things: entities.filter((e): e is BandThing => e instanceof BandThing)
      .map((e) => [e.kind, d(e.gx), d(e.gy), e.cue, d((e as unknown as { struck: number }).struck)]),
    gear: [scene.visorStyle, entities.filter((e): e is HeadGear => e instanceof HeadGear).map((e) => [e.kind, (e as unknown as { mode: string }).mode])],
    visor: d(scene.visor),
    duck: d((game.audio as unknown as { duck: number }).duck),
    hud: mode ? [mode.label, d(mode.value), d(mode.color)] : null,
    player: p ? [d(p.gx), d(p.gy), p.facing, p.state, d(p.speedMul), p.animator.key] : null,
    step: stepOf(scene),
    walk: walk ? [walk.w.complete, sortedData(walk.w.data), d(walk.w.time)] : null,
    debug: enc(debugOf(scene)),
  };
  return { ...out, ...extra };
}

/** The chapter of a sub-level id. */
function chapterOf(id: string): ChapterDef {
  return id.startsWith('2.') ? CH2 : CH3;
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
      const chapter = chapterOf(c.sub);
      const sub = chapter.subLevels.find((s) => s.id === c.sub)!;
      const all = sub.script();
      const picked = c.picks.map((p) => {
        const step = all[p.k];
        if (!step) throw new Error(`levels_2_3 ${c.name}: no step ${p.k}`);
        const name = step.constructor.name;
        if (p.walk !== undefined) {
          if (name !== 'WalkStep' || (step as unknown as WalkLike).def.objective !== p.walk) throw new Error(`levels_2_3 ${c.name}: step ${p.k} is not the walk ${p.walk}`);
        } else if (name !== p.kind) {
          throw new Error(`levels_2_3 ${c.name}: step ${p.k} is a ${name}, not ${p.kind}`);
        }
        return step;
      });
      const mine: SubLevelDef = { ...sub, script: () => picked };
      const scene = new StoryScene(game, newCampaign(), chapter, mine, { onFinished: () => {}, onMenu: () => {} });
      scene.resize(W, H);
      scene.enter();
      const records: unknown[] = [];
      const applied: Op[] = [];
      const push = (op: Op, extra: Record<string, unknown> = {}) => {
        applied.push(op);
        records.push(record(scene, n, extra));
      };
      for (const op of c.ops) {
        const walk = walkOf(scene);
        const needsWalk = ['time', 'action', 'hook', 'hooks', 'until', 'pilot', 'complete', 'perform'].includes(op[0]);
        if (needsWalk && !walk) throw new Error(`levels_2_3 ${c.name}: ${JSON.stringify(op)} with no walk running`);
        switch (op[0]) {
          case 'update':
            for (let s = 0; s < (op[1] as number); s++) scene.update(DT);
            push(op);
            break;
          case 'at':
            scene.player.setPosition(op[1] as number, op[2] as number);
            push(op);
            break;
          case 'mark': {
            const m = scene.marker(op[1] as string);
            scene.player.setPosition(m.x + (op[2] as number), m.y + (op[3] as number));
            push(op);
            break;
          }
          case 'vel':
            scene.player.vx = op[1] as number;
            scene.player.vy = op[2] as number;
            push(op);
            break;
          case 'run':
            scene.player.running = op[1] === 1;
            push(op);
            break;
          case 'actor':
            scene.actor(op[1] as string).setPosition(op[2] as number, op[3] as number);
            push(op);
            break;
          case 'time':
            walk!.w.time = op[1] as number;
            push(op);
            break;
          case 'action':
            walk!.def.onAction!(scene, walk!.w);
            push(op);
            break;
          case 'hook':
            walk!.def.onUpdate!(scene, walk!.w, op[1] as number);
            push(op);
            break;
          case 'hooks':
            for (let s = 0; s < (op[1] as number); s++) walk!.def.onUpdate!(scene, walk!.w, op[2] as number);
            push(op);
            break;
          case 'until': {
            const want = op[1] === 1;
            let k = 0;
            while (walk!.w.data.lull !== want) {
              if (++k > 2000) throw new Error(`levels_2_3 ${c.name}: the lull never turned ${want}`);
              walk!.def.onUpdate!(scene, walk!.w, DT);
            }
            push(['hooks', k, DT]);
            break;
          }
          case 'pilot': {
            const h = walk!.def.pilot!(scene, walk!.w, null);
            push(op, { hint: h ? [d(h.target.x), d(h.target.y), h.act ?? null, h.hold ?? null] : null });
            break;
          }
          case 'perform':
            push(op, { performed: walk!.def.onPerform!(scene, walk!.w, op[1] as string) });
            break;
          case 'complete':
            walk!.w.complete = true;
            push(op);
            break;
          case 'lead': {
            for (let s = 0; s < (op[1] as number); s++) {
              const a = scene.actor(op[2] as string);
              scene.player.setPosition(a.gx, a.gy);
              scene.update(DT);
            }
            push(op);
            break;
          }
          case 'leadAll': {
            const name = op[1] as string;
            const each = op[2] as number;
            const max = op[3] as number;
            let k = 0;
            while (walkOf(scene)) {
              if (++k > max) throw new Error(`levels_2_3 ${c.name}: ${name} still leading after ${max} chunks`);
              for (let s = 0; s < each; s++) {
                const a = scene.actor(name);
                scene.player.setPosition(a.gx, a.gy);
                scene.update(DT);
              }
              push(['lead', each, name]);
            }
            break;
          }
          default:
            throw new Error(`levels_2_3: unknown op ${op[0]}`);
        }
      }
      scene.exit();
      return { name: c.name, sub: c.sub, picks: c.picks.map((p) => p.k), ops: applied.map((o) => o.map((x) => (typeof x === 'number' ? d(x) : x))), records };
    } finally {
      Math.random = inner;
    }
  });
}

export async function dump(): Promise<Fixture[]> {
  await ensureCharacters(Object.keys(CHARACTERS));
  const cases = CASES.map(run);
  return [fixture(AREA, 'hooks', SRC, { bank: environmentArtBank(), seed: SEED, w: W, h: H, cases })];
}
