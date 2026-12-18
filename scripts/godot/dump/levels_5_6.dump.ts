/**
 * Levels 5 and 6's closures (godot/src/content/campaign/chapters/ch5.gd and ch6.gd; godot/tests/unit/test_ch5_6_hooks.gd),
 * computed in the harness's Chromium with src/content/campaign/chapters/ch5.ts and ch6.ts on the booted game, as
 * level_4.dump.ts and levels_2_3.dump.ts do for theirs: the run-time steps (`call`: the marshal moved at 5.1, Pierre on
 * the wall and the porter at 5.2, the brawlers and b3 at 5.3, the streets and Aleaume, the letter's notice and the
 * envoy's line per tone at 5.4, the board and the chalk stub at 5.5, the camp at 6.1, Aleaume walking off after the
 * dice, Pierre beside the start, the kneeling leaders and Corfu at 6.3), the walk hooks (5.2's steady walk: its HUD
 * gauge, a wobble exactly at 0.3 and over it, one under 0.3 on both axes, the one warning; the cloth porter's line
 * every 1.4 s, exactly at 0; 5.3's brawl lines, drawn from Math.random, exactly at 0 too; 5.5's chalk: its pilot hint
 * far, exactly 1.2 away (Math.hypot) and closer, the CHALK too far and exactly at 1.5), the band spot of 5.5 (the stub: SCENE, LOOK, BARK, near and far), 6.2's trail (each
 * pickup spawning the next, none after the fourth), 6.3's followed Pierre, and the choices of 6.1 (the half loaf shared,
 * the dice), driven on paths the autopilot's trace may not take.
 *
 * Each case (`cases`, the fixture `hooks`): one sub-level's script built once (`sub.script()`: its closures share the
 * script's `let`s), the steps at `picks` (checked: a walk by its objective, any other step by its kind) run in a
 * StoryScene over the page's game (a fresh campaign, the scene laid out W x H and entered by hand, never pushed) whose
 * sub-level is the real one with that script; then the ops applied in turn, each followed by a record. Every case
 * draws from the harness's stream seeded with 1 and counted.
 * The ops of levels_2_3.dump.ts and level_4.dump.ts (["update", n], ["at", x, y], ["mark", m, dx, dy], ["vel", vx, vy],
 * ["actor", name, x, y], ["time", t], ["action"], ["hook", dt], ["hooks", n, dt], ["pilot"], ["complete"],
 * ["perform", mode], ["skip"], ["leadAll", name, n, max] written as the ["lead", n, name] ops it took) and:
 * ["flag", key, value] the scene's campaign flag set (5.4's letterTone, as the letter leaves it); ["force", k] the
 * running choice (AskStep) picks option k on its next update, as the autopilot's pick does.
 * A record after each op: level_4.dump.ts's (draws, popups, notices, actors, things, props, says, sounds, gear, visor,
 * duck, hud, player, step, walk, debug; `hint` after ["pilot"], `performed` after ["perform"]) with each notice as
 * [words, life, colour] (its life is its delay plus 2 s: 5.4's notice after the meters'; its colour: the wobble's and
 * the brawl's orange, the letter's yellow) and `pickups`: the running walk's
 * live pickups [label, text, gx, gy] (6.2's trail; null with no walk). To keep the area small a record writes a key's
 * value only where it changed since the case's previous record (by its JSON text), "=" where it did not (`draws` always:
 * the first record of a case writes every value).
 *
 * The fixture `games`: every `mini()` step of levels 5 and 6 (its index in the script), the game its factory makes
 * (none started): its class, objective, key objective, ending, outro, retry, hidesStage, hidesPlayer, hushMusic, its
 * options (`o`: the ladders') and its rewards (`rewards`: the letter's), and what the step's results earn (`options`).
 */
import { CH5 } from '../../../src/content/campaign/chapters/ch5';
import { CH6 } from '../../../src/content/campaign/chapters/ch6';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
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

const AREA = 'levels_5_6';
const SRC = 'src/content/campaign/chapters/ch5.ts';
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
  pickups: { def: { label?: string; text?: string }; gx: number; gy: number }[];
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

const STEADY = 'STEADY THE LADDER: STAND STILL';
const CLOTH = 'KEEP THE BOLT OF CLOTH IN VIEW, FROM THE HOUSE TO THE PILE';
const HEAR = 'HEAR THE ABBOT, THE MARSHAL AND THE VENETIAN';
const BRAWL = 'GET BACK TO YOUR QUARTERS THROUGH THE BRAWL';
const CHALK = 'CHALK THE UNPAID BALANCE ON THE ACCOUNT BOARD';
const STUB = 'LOOK AT THE CHALK STUB, OR GO ON TO THE CAMP';
const TRAIL = 'FOLLOW THE TALK TO THE COUNCIL TENT';
const PIERRE = 'FOLLOW PIERRE TO THE CAMP OF THOSE WHO WANT TO STAY';

/** 5.4: the envoy staged, then the call that reads the letter's tone (the letter itself left out). */
const LETTER_PICKS: Pick[] = [{ k: 0, kind: 'Object' }, { k: 3, kind: 'Object' }];
/** 5.4's ops after the flag (or none): the stage and the call, the notice in its delay and shown, the envoy's line, skipped. */
const LETTER_OPS: Op[] = [['update', 1], ['update', 1], ['update', 20], ['update', 20], ['skip'], ['update', 1]];
/** 6.1: the tents staged, then the half loaf's choice. */
const LOAF_PICKS: Pick[] = [{ k: 6, kind: 'Object' }, { k: 13, kind: 'AskStep' }];

const CASES: Case[] = [
  {
    name: '5.1-marshal',
    sub: '5.1',
    picks: [{ k: 0, kind: 'Object' }, { k: 13, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['update', 1]],
  },
  {
    // The ladder steadied: the gauge, a wobble exactly at 0.3 (none), one of 0.2 on both axes (Math.hypot 0.28: none)
    // and over it (the time back to 0, one warning), the gauge full past 3 s, then the walk ends standing still.
    name: '5.2-steady',
    sub: '5.2',
    picks: [{ k: 3, kind: 'Object' }, { k: 5, walk: STEADY }],
    ops: [
      ['update', 1], ['update', 1], ['pilot'],
      ['vel', 0, 0], ['hook', DT],
      ['time', 1.5], ['hook', DT],
      ['vel', 0.3, 0], ['hook', DT],
      ['vel', 0, -0.3], ['hook', DT],
      ['vel', 0.2, 0.2], ['hook', DT],
      ['vel', 0.2, 0.25], ['hook', DT],
      ['time', 2], ['vel', 1, 0], ['hook', DT],
      ['vel', 0, 0], ['time', 4], ['hook', DT],
      ['time', 0], ['update', 100], ['update', 100],
    ],
  },
  {
    // The porter's line: at once, then not until his 1.4 s are down to exactly 0; then followed to the pile.
    name: '5.2-cloth',
    sub: '5.2',
    picks: [{ k: 7, kind: 'Object' }, { k: 8, walk: CLOTH }],
    ops: [
      ['update', 1], ['update', 1],
      ['hook', 0.7], ['hook', 0.7], ['hook', 0.7], ['hook', DT], ['hook', 1.5],
      ['leadAll', 'porter', 30, 80], ['update', 2],
    ],
  },
  {
    name: '5.2-walls',
    sub: '5.2',
    picks: [{ k: 12, kind: 'Object' }],
    ops: [['update', 1], ['update', 1]],
  },
  {
    // The brawl's lines (a draw each): at once, exactly at 0 twice, then every 1.5 s; the brawl spills (b3, the
    // notice), the fight starts with him away from his quarters (S: reached at once there); the next morning's streets.
    name: '5.3-brawl',
    sub: '5.3',
    picks: [{ k: 0, kind: 'Object' }, { k: 1, kind: 'Object' }, { k: 3, walk: HEAR }, { k: 5, kind: 'Object' },
      { k: 7, walk: BRAWL }, { k: 9, kind: 'Object' }],
    ops: [
      ['update', 1], ['update', 1], ['update', 1],
      ['hook', DT], ['hook', 1.5], ['hook', 1], ['hook', 0.5], ['hooks', 12, 0.25],
      ['update', 30],
      ['complete'], ['update', 1], ['mark', '1', 0, 0], ['update', 1], ['update', 3], ['update', 3],
      ['complete'], ['update', 1], ['update', 1], ['update', 1],
    ],
  },
  { name: '5.4-honest', sub: '5.4', picks: LETTER_PICKS, ops: [['flag', 'letterTone', 'honest'], ...LETTER_OPS] },
  { name: '5.4-mixed', sub: '5.4', picks: LETTER_PICKS, ops: [['flag', 'letterTone', 'mixed'], ...LETTER_OPS] },
  { name: '5.4-excusing', sub: '5.4', picks: LETTER_PICKS, ops: [['flag', 'letterTone', 'excusing'], ...LETTER_OPS] },
  // No tone written (the letter skipped): the TS's `?? 'mixed'`.
  { name: '5.4-unset', sub: '5.4', picks: LETTER_PICKS, ops: LETTER_OPS },
  {
    // The board placed (no cue); the chalk's pilot hint far, near 1.2, exactly 1.2 away (Math.hypot of 0.72 and 0.96:
    // no act) and closer; the CHALK too far, then exactly at 1.5 (done); the stub placed, its band walk: SCENE far, near (the hint), LOOK, SCENE (his sniff for 0.6 s), BARK;
    // the camp.
    name: '5.5-chalk',
    sub: '5.5',
    picks: [{ k: 0, kind: 'Object' }, { k: 6, kind: 'Object' }, { k: 7, walk: CHALK }, { k: 9, kind: 'Object' }, { k: 10, walk: STUB }],
    ops: [
      ['update', 1], ['update', 1], ['update', 1],
      ['pilot'],
      ['mark', '1', 1.2, 0], ['pilot'],
      ['at', 10.219999999999999, 8.46], ['pilot'],
      ['mark', '1', 1, 0], ['pilot'],
      ['mark', '1', 1.75, 0], ['action'],
      ['mark', '1', 0, 1.5], ['action'],
      ['update', 2], ['update', 1], ['update', 1],
      ['perform', 'scene'], ['hook', DT],
      ['at', 10.9, 7.2], ['hook', DT], ['hook', DT],
      ['perform', 'look'], ['perform', 'scene'], ['hook', DT], ['update', 30], ['update', 6], ['update', 3],
      ['perform', 'bark'], ['update', 90],
      ['mark', '4', 0, 0], ['update', 3], ['update', 3],
    ],
  },
  {
    name: '6.1-camp',
    sub: '6.1',
    picks: [{ k: 0, kind: 'Object' }],
    ops: [['update', 1], ['update', 1]],
  },
  {
    // The dice: Aleaume walks off to 6.
    name: '6.1-dice',
    sub: '6.1',
    picks: LOAF_PICKS,
    ops: [['update', 1], ['update', 180], ['force', 1], ['update', 1], ['skip'], ['update', 1], ['update', 1], ['update', 30], ['skip'], ['skip'], ['update', 1]],
  },
  {
    // The half loaf shared (its cost), and the move beside Aleaume.
    name: '6.1-share',
    sub: '6.1',
    picks: LOAF_PICKS,
    ops: [['update', 1], ['update', 180], ['force', 0], ['update', 1], ['skip'], ['update', 1], ['update', 60], ['update', 60], ['skip'], ['skip'], ['update', 1]],
  },
  {
    // The talk followed: each "BONIFACE" picked up spawns the next (the cook, a tent, another, the council tent), and
    // none after the fourth.
    name: '6.2-trail',
    sub: '6.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, walk: TRAIL }],
    ops: [
      ['update', 1], ['update', 1],
      ['mark', '6', 0, 0], ['update', 2], ['skip'], ['update', 1],
      ['mark', '9', 0, 0], ['update', 2], ['skip'], ['update', 1],
      ['mark', '4', 0, 0], ['update', 2], ['skip'], ['update', 1],
      ['mark', '5', 0, 0], ['update', 2], ['skip'], ['update', 2],
    ],
  },
  {
    // The prince and the marquis; Pierre beside the start; followed to the other camp; the leaders kneel; Corfu (the
    // calls after the walk run in its last step).
    name: '6.3-follow',
    sub: '6.3',
    picks: [{ k: 0, kind: 'Object' }, { k: 4, kind: 'Object' }, { k: 6, walk: PIERRE }, { k: 7, kind: 'Object' }, { k: 14, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['update', 1], ['leadAll', 'pierre', 30, 80], ['update', 1], ['update', 1], ['update', 1], ['update', 1]],
  },
  {
    // The leaders kneeling, weeping (their emote's 1.2 s) beside the prince and the marquis.
    name: '6.3-kneel',
    sub: '6.3',
    picks: [{ k: 0, kind: 'Object' }, { k: 7, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['update', 30], ['update', 30], ['update', 15]],
  },
];

/** The scene's private members the dump reads. */
interface ScenePrivate {
  runner: { current: Step | null };
  notices: { items: readonly { words: string; life: number; color: string }[] };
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
    notices: priv(scene).notices.items.map((n) => [n.words, d(n.life), n.color]),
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
    pickups: walk ? walk.pickups.map((e) => [e.def.label ?? null, e.def.text ?? null, d(e.gx), d(e.gy)]) : null,
    debug: enc(debugOf(scene)),
  };
  return { ...out, ...extra };
}

/** The chapter of a sub-level id. */
function chapterOf(id: string): ChapterDef {
  return id.startsWith('5.') ? CH5 : CH6;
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
      const chapter = chapterOf(c.sub);
      const sub = chapter.subLevels.find((s) => s.id === c.sub)!;
      const all = sub.script();
      const picked = c.picks.map((p) => {
        const step = all[p.k];
        if (!step) throw new Error(`levels_5_6 ${c.name}: no step ${p.k}`);
        const name = step.constructor.name;
        if (p.walk !== undefined) {
          if (name !== 'WalkStep' || (step as unknown as WalkLike).def.objective !== p.walk) throw new Error(`levels_5_6 ${c.name}: step ${p.k} is not the walk ${p.walk}`);
        } else if (name !== p.kind) {
          throw new Error(`levels_5_6 ${c.name}: step ${p.k} is a ${name}, not ${p.kind}`);
        }
        return step;
      });
      const mine: SubLevelDef = { ...sub, script: () => picked };
      const scene = new StoryScene(game, newCampaign(), chapter, mine, { onFinished: () => {}, onMenu: () => {} });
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
      /** Each key's last value written (its JSON): a value the same as before is written "=" (see the header). */
      const last: Record<string, string> = {};
      const push = (op: Op, extra: Record<string, unknown> = {}) => {
        applied.push(op);
        const full = record(scene, n, says, sounds, extra);
        const out: Record<string, unknown> = {};
        for (const [k, v] of Object.entries(full)) {
          const text = JSON.stringify(v);
          out[k] = k !== 'draws' && last[k] === text ? '=' : v;
          last[k] = text;
        }
        records.push(out);
      };
      for (const op of c.ops) {
        const walk = walkOf(scene);
        const needsWalk = ['time', 'action', 'hook', 'hooks', 'pilot', 'complete', 'perform'].includes(op[0]);
        if (needsWalk && !walk) throw new Error(`levels_5_6 ${c.name}: ${JSON.stringify(op)} with no walk running`);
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
          case 'skip':
            scene.debugSkip();
            push(op);
            break;
          case 'flag':
            scene.state.flags[op[1] as string] = op[2] as string;
            push(op);
            break;
          case 'force': {
            const cur = priv(scene).runner.current as unknown as { forced: number; constructor: { name: string } } | null;
            if (!cur || cur.constructor.name !== 'AskStep') throw new Error(`levels_5_6 ${c.name}: ${JSON.stringify(op)} with no choice running`);
            cur.forced = op[1] as number;
            push(op);
            break;
          }
          case 'leadAll': {
            const name = op[1] as string;
            const each = op[2] as number;
            const max = op[3] as number;
            let k = 0;
            while (walkOf(scene)) {
              if (++k > max) throw new Error(`levels_5_6 ${c.name}: ${name} still leading after ${max} chunks`);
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
            throw new Error(`levels_5_6: unknown op ${op[0]}`);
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

/** Every mini() step of levels 5 and 6 and the game its factory makes (see the header). */
function games(): unknown[] {
  const out: unknown[] = [];
  for (const chapter of [CH5, CH6]) {
    for (const sub of chapter.subLevels) {
      sub.script().forEach((step, k) => {
        if (step.constructor.name !== 'MiniGameStep') return;
        const st = step as unknown as { factory: () => MiniGame; options: unknown };
        const g = st.factory();
        const own = g as unknown as { o?: unknown; rewards?: unknown };
        out.push({
          sub: sub.id, k, kind: g.constructor.name, objective: g.objective, keyObjective: g.keyObjective, ending: enc(g.ending),
          outro: d(g.outro), retry: g.retry, hidesStage: g.hidesStage, hidesPlayer: g.hidesPlayer, hushMusic: g.hushMusic,
          o: own.o === undefined ? null : enc(own.o), rewards: own.rewards === undefined ? null : enc(own.rewards),
          options: enc(st.options),
        });
        g.destroy();
      });
    }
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
