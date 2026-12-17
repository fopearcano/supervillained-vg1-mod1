/**
 * Level 4's closures (godot/src/content/campaign/chapters/ch4.gd; godot/tests/unit/test_ch4_hooks.gd), computed in the
 * harness's Chromium with src/content/campaign/chapters/ch4.ts on the booted game, as levels_2_3.dump.ts does for
 * levels 2 and 3: the run-time steps (`call`: the quays and Watson, the trumpet put in the trumpeter's hand, the horses
 * stood at their markers, the bowl and its CLONG. inserted, the deck-to-deck stage and the marshal), the band spot's
 * `at`, `thing`, `play` and its answer (the BAH! over the trumpet, or over Zampanò with no trumpet), and the band walk's
 * `onUpdate` (the bell lowered within LOWER_RADIUS, exactly at it not, and turned to the side he is on), driven on paths
 * the autopilot's trace never takes (the autopilot never barks at the trumpeter).
 *
 * Each case (`cases`, the fixture `hooks`): one sub-level's script built once (`sub.script()`: its closures share the
 * script's `let trumpet`), the steps at `picks` (checked: a walk by its objective, any other step by its kind) run in a
 * StoryScene over the page's game (a fresh campaign, the scene laid out W x H and entered by hand, never pushed) whose
 * sub-level is the real one with that script; then the ops applied in turn, each followed by a record. Every case
 * draws from the harness's stream seeded with 1 and counted.
 * The ops of levels_2_3.dump.ts (["update", n], ["at", x, y], ["mark", m, dx, dy], ["actor", name, x, y], ["hook", dt],
 * ["perform", mode]) and ["skip"]: the scene's debugSkip() (the running step ended, as SKIP does a line).
 * A record after each op: levels_2_3's (draws, popups, notices, actors, gear, visor, duck, hud, player, step, walk,
 * performed, debug) with the band's things as [kind, gx, gy, z, cue, struck, lowered, mirrored], and: `props` (the
 * objects a script put on the stage, not the map's: [kind, variant, gx, gy]), `says` (the scene's say() calls since
 * the last record: [text, x, y, colour]) and `sounds` (the names game.audio.play was asked for since the last record).
 *
 * The fixture `games`: every `mini()` step of 4.1, 4.2 and 4.3 (its index in the script), the game its factory makes
 * (none started): its class, objective, key objective, ending, outro, retry, hidesStage, hidesPlayer, hushMusic and its
 * options (`o`, the score as its number of notes), and what the step's results earn (`options`). Nothing else reads
 * which game a scene's factory makes for the beat games (test_rhythm.gd takes PARADE_RHYTHM and ROWING_RHYTHM directly).
 */
import { CH4 } from '../../../src/content/campaign/chapters/ch4';
import type { SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import type { MiniGame } from '../../../src/story/minigames/miniGame';
import { textures } from '../../../src/core/assets';
import { ensureCharacters } from '../../../src/core/assets/build';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { CHARACTERS, SPRITES, spriteName } from '../../../src/core/assets/manifest';
import type { Actor } from '../../../src/entities/actor';
import { HeadGear } from '../../../src/entities/headGear';
import { PropEntity } from '../../../src/entities/prop';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene } from '../../../src/story/engine/storyScene';
import { BandThing } from '../../../src/story/bandThing';
import type { WalkState } from '../../../src/story/walk/walkStep';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { C } from '../../../src/ui/widgets/retro';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'level_4';
const SRC = 'src/content/campaign/chapters/ch4.ts';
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
    onUpdate?: (ctx: StoryScene, w: WalkState, dt: number) => void;
    onPerform?: (ctx: StoryScene, w: WalkState, mode: string) => boolean;
  };
  w: WalkState;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

const STERN = 'GO TO THE STERN AND WATCH VENICE GO';
/**
 * 4.1's steps: 7 the ship staged, 8 Watson following and the trumpet placed, 12 the trumpeter idle, 13 the band walk,
 * 14 the bell raised.
 */
const TRUMPET_PICKS: Pick[] = [
  { k: 7, kind: 'Object' }, { k: 8, kind: 'Object' }, { k: 12, kind: 'Object' }, { k: 13, walk: STERN }, { k: 14, kind: 'Object' },
];

const CASES: Case[] = [
  {
    name: '4.1-quays',
    sub: '4.1',
    picks: [{ k: 0, kind: 'Object' }],
    ops: [['update', 1], ['update', 1]],
  },
  {
    name: '4.1-trumpet',
    sub: '4.1',
    picks: TRUMPET_PICKS,
    ops: [
      ['update', 1], ['mark', '8', 0, 4], ['update', 1], ['update', 1], ['update', 1],
      ['hook', DT],
      ['mark', '8', 1.5, 0], ['hook', DT],
      ['mark', '8', 0, 1.5], ['hook', DT],
      ['mark', '8', -1.5, 0], ['hook', DT],
      ['mark', '8', 0, -1.5], ['hook', DT],
      ['mark', '8', 2.5, 0.5], ['hook', DT],
      ['mark', '8', 0, 4], ['perform', 'bark'],
      ['mark', '8', 1.5, 0], ['perform', 'look'], ['perform', 'bark'], ['update', 10], ['update', 10], ['hook', DT],
      ['perform', 'scene'], ['perform', 'bark'], ['update', 20],
      ['mark', '8', 0, 4], ['hook', DT],
      ['mark', '4', 0, 0], ['update', 1], ['update', 1], ['update', 1],
    ],
  },
  {
    // The bell's edges: the trumpeter stood where the distance is exactly LOWER_RADIUS (2.6 - 0) and where Zampanò's
    // gx - gy equals his (1 - 3.4 = 2.6 - 5).
    name: '4.1-bell-edges',
    sub: '4.1',
    picks: TRUMPET_PICKS,
    ops: [
      ['update', 1], ['mark', '8', 0, 4], ['update', 1], ['update', 1], ['update', 1],
      ['actor', 'trumpeter', 2.6, 5], ['at', 0, 5], ['hook', DT],
      ['at', 0.25, 5], ['hook', DT],
      ['at', 1, 3.4], ['hook', DT],
      ['at', 1, 3.5], ['hook', DT],
      ['at', 1, 3.3], ['hook', DT],
    ],
  },
  {
    // No trumpet in his hand (the call that places it left out): the walk's rule does nothing, the BAH! over Zampanò.
    name: '4.1-no-trumpet',
    sub: '4.1',
    picks: [{ k: 7, kind: 'Object' }, { k: 12, kind: 'Object' }, { k: 13, walk: STERN }, { k: 14, kind: 'Object' }],
    ops: [
      ['update', 1], ['mark', '8', 1.5, 0], ['update', 1], ['update', 1],
      ['hook', DT], ['perform', 'bark'], ['update', 20], ['hook', DT],
      ['mark', '4', 0, 0], ['update', 1], ['update', 1], ['update', 1],
    ],
  },
  {
    // 4.2 after the skiff: the hay and water carried, the horses stood where he feeds them, the walk, the bowl and its CLONG.
    name: '4.2-horses',
    sub: '4.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 3, kind: 'Object' }, { k: 4, kind: 'Object' }, { k: 5, walk: 'FEED THE HORSES BELOW DECK' },
      { k: 6, kind: 'Object' }, { k: 7, kind: 'Object' }, { k: 8, kind: 'SayStep' }],
    ops: [
      ['update', 1], ['update', 1], ['update', 1],
      ['mark', '8', 0, 0], ['update', 2], ['skip'], ['mark', '2', 0, 0], ['update', 2], ['skip'], ['mark', '7', 0, 0], ['update', 2],
      ['update', 1], ['update', 1], ['update', 1],
      ['skip'], ['update', 1], ['update', 1], ['skip'], ['update', 1], ['skip'], ['update', 1],
    ],
  },
  {
    name: '4.3-deck-to-deck',
    sub: '4.3',
    picks: [{ k: 9, kind: 'Object' }],
    ops: [['update', 1], ['update', 1]],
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

/** The variant a prop's sprite shows (its texture is the registry's `<kind>_<v>`), or -1. */
function variantOf(e: PropEntity): number {
  const n = SPRITES[e.kind].variants;
  for (let v = 0; v < n; v++) if (textures.get(spriteName(e.kind, v)) === e.sprite.texture) return v;
  return -1;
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

function record(scene: StoryScene, draws: number, says: unknown[], sounds: string[], extra: Record<string, unknown>): Record<string, unknown> {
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
      .map((e) => [e.kind, d(e.gx), d(e.gy), d(e.z), e.cue, d((e as unknown as { struck: number }).struck), e.lowered, e.mirrored]),
    props: entities.filter((e): e is PropEntity => e instanceof PropEntity && e.mapProp === null)
      .map((e) => [e.kind, variantOf(e), d(e.gx), d(e.gy)]),
    says: says.splice(0),
    sounds: sounds.splice(0),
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

function run(c: Case): unknown {
  const game = sv().game;
  const audio = game.audio;
  const playWas = audio.play;
  return seeded(SEED, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    const sounds: string[] = [];
    audio.play = ((name: string, opts?: unknown) => {
      sounds.push(name);
      return (playWas as (this: unknown, a: string, b?: unknown) => unknown).call(audio, name, opts);
    }) as typeof audio.play;
    try {
      const sub = CH4.subLevels.find((s) => s.id === c.sub)!;
      const all = sub.script();
      const picked = c.picks.map((p) => {
        const step = all[p.k];
        if (!step) throw new Error(`level_4 ${c.name}: no step ${p.k}`);
        const name = step.constructor.name;
        if (p.walk !== undefined) {
          if (name !== 'WalkStep' || (step as unknown as WalkLike).def.objective !== p.walk) throw new Error(`level_4 ${c.name}: step ${p.k} is not the walk ${p.walk}`);
        } else if (name !== p.kind) {
          throw new Error(`level_4 ${c.name}: step ${p.k} is a ${name}, not ${p.kind}`);
        }
        return step;
      });
      const mine: SubLevelDef = { ...sub, script: () => picked };
      const scene = new StoryScene(game, newCampaign(), CH4, mine, { onFinished: () => {}, onMenu: () => {} });
      const says: unknown[] = [];
      const sayWas = scene.say.bind(scene);
      scene.say = (text: string, at: { x: number; y: number }, color?: string) => {
        says.push([text, d(at.x), d(at.y), color ?? C.white]);
        sayWas(text, at, color);
      };
      scene.resize(W, H);
      scene.enter();
      const records: unknown[] = [];
      const applied: Op[] = [];
      const push = (op: Op, extra: Record<string, unknown> = {}) => {
        applied.push(op);
        records.push(record(scene, n, says, sounds, extra));
      };
      for (const op of c.ops) {
        const walk = walkOf(scene);
        const needsWalk = ['hook', 'perform'].includes(op[0]);
        if (needsWalk && !walk) throw new Error(`level_4 ${c.name}: ${JSON.stringify(op)} with no walk running`);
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
          case 'actor':
            scene.actor(op[1] as string).setPosition(op[2] as number, op[3] as number);
            push(op);
            break;
          case 'hook':
            walk!.def.onUpdate!(scene, walk!.w, op[1] as number);
            push(op);
            break;
          case 'perform':
            push(op, { performed: walk!.def.onPerform!(scene, walk!.w, op[1] as string) });
            break;
          case 'skip':
            scene.debugSkip();
            push(op);
            break;
          default:
            throw new Error(`level_4: unknown op ${op[0]}`);
        }
      }
      scene.exit();
      return { name: c.name, sub: c.sub, picks: c.picks.map((p) => p.k), ops: applied.map((o) => o.map((x) => (typeof x === 'number' ? d(x) : x))), records };
    } finally {
      Math.random = inner;
      audio.play = playWas;
    }
  });
}

/** Every mini() step of level 4 and the game its factory makes (see the header). */
function games(): unknown[] {
  const out: unknown[] = [];
  for (const sub of CH4.subLevels) {
    sub.script().forEach((step, k) => {
      if (step.constructor.name !== 'MiniGameStep') return;
      const st = step as unknown as { factory: () => MiniGame; options: unknown };
      const g = st.factory();
      const o: Record<string, unknown> = {};
      for (const [key, v] of Object.entries((g as unknown as { o: Record<string, unknown> }).o)) {
        o[key] = key === 'score' ? (v as unknown[]).length : enc(v);
      }
      out.push({
        sub: sub.id, k, kind: g.constructor.name, objective: g.objective, keyObjective: g.keyObjective, ending: enc(g.ending),
        outro: d(g.outro), retry: g.retry, hidesStage: g.hidesStage, hidesPlayer: g.hidesPlayer, hushMusic: g.hushMusic,
        o, options: enc(st.options),
      });
      g.destroy();
    });
  }
  return out;
}

export async function dump(): Promise<Fixture[]> {
  await ensureCharacters(Object.keys(CHARACTERS));
  const cases = CASES.map(run);
  return [
    fixture(AREA, 'hooks', SRC, { bank: environmentArtBank(), seed: SEED, w: W, h: H, cases }),
    fixture(AREA, 'games', SRC, { games: games() }),
  ];
}
