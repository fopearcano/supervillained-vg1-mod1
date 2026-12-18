/**
 * Level 7's closures (godot/src/content/campaign/chapters/ch7.gd; godot/tests/unit/test_ch7_hooks.gd), computed in the
 * harness's Chromium with src/content/campaign/chapters/ch7.ts on the booted game, as levels_5_6.dump.ts does for
 * levels 5 and 6, on paths the autopilot's trace may not take: 7.1's look (OOOH); 7.2's landing (followLeader's onReach
 * at every waypoint: the axe-men and the notice at k 1 only, the banner following the Doge), the skipped landing's
 * parapet, the stand's fight and the axe-men leaving; 7.3's charge, played whole beside Pierre and driven hook by hook
 * (the start; Flanders out, back, home (each of the battalion 0.59 and 0.61 from the camp's line), spurred (legT exactly
 * 3, then over it) and level (his gy exactly 1 from Pierre's, then 0.14); the envoys coming, spoken, Jack's taunt
 * exactly at 1.2 s and never twice, gone after 2.6 s (exactly 2.6: not yet); Pierre's legs hold, walk, gallop with
 * drawRein (from 3 tiles, 2, 0.5) and halt (0.16 from the hillock, then 0.14); Saint-Pol and the battalion kept level
 * (0.14 and 0.16 from their places); the herd's pull in each case (Flanders streaming back, Jack's taunt, the hold,
 * none); the line's notices (ahead, aside, behind at the hold and otherwise, exactly at REACT after a call, warnT
 * exactly 0), out of step within REACT of a call (nothing lost) and the nerve broken (OUT OF THE LINE, the rejoin); the
 * window's lines past the fourth; the halt held to exactly R.HALT (out of the line: back to 0); the pilot hint walking
 * and at a gallop), the pot set down (a far cook, a near one, l = 0) and its
 * band spot (KLANG); 7.4's visit (Watson following, OOOH); 7.5's chests, the Doge placed (inSightNear), the woman
 * (doneWhen exactly at LEAD_HOME.WITH and under it, the pointer exactly at BEHIND and past it, the hint once, the wait
 * at the gate to exactly LEAD_HOME.WAIT and her coming out beside him), the fire's startAfter (0.6 exactly, then over it)
 * and its start; 7.6's stick hint (touch and keys, RUN by stick or held, before 0.4 s, exactly at it, once) and
 * runCheck (YOU RAN, back at S), the usurper's tint; 7.7's oath (with and without the cloth route's flag), both routes
 * (comradeship true: the voice walk; unset: the rattle, exactly at its 0), the rings' band spot (CHIK-A-CHIK, the
 * particles' burst) and Aleaume facing him once arrived; 7.8's lull walk (the pilot's act with the knight's and the
 * alpha's ending, a call drowned, onGood with and without the Sentiment for the cost), the silence at 16 s (exactly
 * 16: not yet), the flee and the girl back, both branches; 7.9's lamp choice both ways, the burned quarter's set-up
 * (the Hercules replaced: `buildings`), the race's say lines after (lost 0 and more, kept and not: the race's state
 * stood in by the op ["race", lost, declared]), the dream's hold (below EXIT: the card's text, the foes placed, a
 * trial's gain, the next trial; at EXIT: nothing) and the showcase.
 *
 * Each case (`cases`, the fixture `hooks`): one sub-level's script built once (`sub.script()`: its closures share the
 * script's `let`s), the steps at `picks` (checked: a walk by its objective, any other step by its kind) run in a
 * StoryScene over the page's game (a fresh campaign, the scene laid out W x H and entered by hand, never pushed) whose
 * sub-level is the real one with that script; then the ops applied in turn, each followed by a record. Every case
 * draws from the harness's stream seeded with 1 and counted. An op the case writes as a function of the scene (a
 * place from a marker or an actor) is written to the fixture as the op it gave.
 * The ops of levels_5_6.dump.ts (["update", n], ["at", x, y], ["mark", m, dx, dy], ["actor", name, x, y],
 * ["time", t], ["action"], ["hook", dt], ["hooks", n, dt], ["pilot"], ["complete"], ["perform", mode], ["skip"],
 * ["flag", key, value] (any JSON value), ["force", k], ["leadAll", name, n, max] written as the ["lead", n, name] ops it
 * took) and: ["pilot", ending] the pilot's hint with an Autopilot whose policy has that ending (7.8's pilotActs reads
 * it; ["pilot"] hands null); ["rel", name, dx, dy] Zampano at the actor's place plus (dx, dy); ["actorRel", name, dx,
 * dy] the actor at Zampano's plus (dx, dy); ["besideAll", name, n, dx, dy, max] and ["besideTill", name, n, dx, dy, max,
 * label] (chunks of n steps, each step Zampano put at the actor's place plus (dx, dy) first, until the walk ends or the
 * HUD's label is `label`) written as the ["beside", n, name, dx, dy] ops they took; ["arrived", name, b] the actor's
 * `arrived`; ["meter", key, v] the campaign's meter; ["touch", b] the input's usingTouch; ["runMode", m] the settings'
 * controls.run; ["running", b] Zampano's `running`; ["pointer"], ["done"], ["startAfter"] the running walk's pointer,
 * doneWhen and fire.startAfter called (their answers in the record: `pointer` [x, y, label, ring] or null, `done`,
 * `startAfter`); ["pickup", k] Zampano at the running walk's live pickup k; ["thing", kind, dx, dy] Zampano at the
 * band's thing of that kind plus (dx, dy); ["race", lost, declared] 7.9's race (the script's SackRace, caught when its
 * walk() is called) given that state.
 * A record after each op: levels_5_6.dump.ts's (draws, popups, notices, things, props, says, gear, visor, duck, hud,
 * step, walk, pickups, debug; `hint` after a pilot, `performed` after a perform) with: each actor as [name, who, gx,
 * gy, behaviour, facing, emote, sight, steed (its scheme, or null), tint]; Zampano as [gx, gy, facing, state, speedMul,
 * skin, pushX, pushY, running, noRun, steed]; a card step as ["CardStep", big, small, options]; `sounds` as [name,
 * options or null]; `flags` (the campaign's, keys sorted); `carried` (the label over his head, or null); `showcase`
 * [visible, caption, hold]; and, for the cases that watch them, `buildings` (the stage's buildings' kinds, in order).
 * To keep the area small a record writes a key's value only where it changed since the case's previous record (by its
 * JSON text), "=" where it did not (`draws` always: the first record of a case writes every value); a list of the same
 * length as before is written element by element ("=" for an element the same), a table with the same keys in the same
 * order key by key (`changes`). Only the props a script or a walk put on the stage are written (not the map's, not the
 * world's wall blocks and trees: those can fade).
 *
 * The fixture `games`: every `mini()` step of level 7 (7.1's tug, 7.7's bridge and tug) as levels_5_6.dump.ts records
 * them.
 */
import { CH7 } from '../../../src/content/campaign/chapters/ch7';
import { CITY_SPOTS } from '../../../src/content/maps/cityPlan';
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
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { carrying } from '../../../src/story/steps/carry';
import type { WalkState } from '../../../src/story/walk/walkStep';
import { SackRace } from '../../../src/story/walk/sackRace';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { C } from '../../../src/ui/widgets/retro';
import { d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'level_7';
const SRC = 'src/content/campaign/chapters/ch7.ts';
const DT = 1 / 60;
const W = 216;
const H = 400;
const SEED = 1;

type Op = [string, ...(number | string | boolean | null)[]];
/** An op as a case writes it: the op, or a function of the scene giving it (written as the op it gave). */
type OpDef = Op | ((s: StoryScene) => Op);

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
  ops: OpDef[];
  /** Optional record keys this case writes (`buildings`). */
  watch?: string[];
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
    pilot?: (ctx: StoryScene, w: WalkState, p: Autopilot | null) => { target: { x: number; y: number }; act?: boolean; hold?: boolean; run?: boolean } | null;
    pointer?: (ctx: StoryScene, w: WalkState) => { at: { x: number; y: number }; label: string; ring?: boolean } | null;
    doneWhen?: (ctx: StoryScene, w: WalkState) => boolean;
    fire?: { startAfter: (w: WalkState) => boolean };
  };
  w: WalkState;
  pickups: { def: { label?: string; text?: string }; gx: number; gy: number }[];
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

// ------------------------------------------------------------------ the walks' objectives (the picks' checks)

const LOOK71 = 'LOOK FROM THE CAMP TOWARDS THE DOMES';
const LANDING = "FOLLOW THE DOGE'S BANNER THROUGH THE LANDING";
const STAND = 'HOLD YOUR GROUND BY THE BANNER';
const RIDE = 'RIDE LEVEL WITH PIERRE, AT HIS CALL';
const POT = "LOOK AT THE COOK'S POT, OR RIDE ON TO THE CANAL";
const VISIT = 'VISIT THE CITY. LOOK AT EVERYTHING';
const CHESTS = 'CARRY THE CHESTS OUT OF THE PALACE';
const LEAD = 'LEAD HER BACK TO THE COURTYARD ALONG THE STREET YOU LEARNED';
const WALK_IN = 'WALK INTO THE THRONE ROOM WITH THE ENVOYS';
const WALK_OUT = 'WALK OUT AT THE SAME PACE. DO NOT RUN';
const SLEEVE = "LOOK AT ALEAUME'S SLEEVE, OR GO TO THE GATE";
const LULL = 'WAIT FOR A LULL AND CALL THE PILGRIMS TO THEIR OATH, OR STAND SILENT';
const LAMP = 'THE LAMP IS LYING IN THE STREET. PICK IT UP';

// ------------------------------------------------------------------ places read from the scene

/** 7.3: the camp ('2'), Pierre, and the hillock he halts on (one tile left of '1', one below). */
const camp = (s: StoryScene) => s.marker('2');
const sbrim = (s: StoryScene) => s.actor('sbrim');
const hillock = (s: StoryScene) => ({ x: s.marker('1').x - 1, y: s.marker('1').y + 1 });

/** 7.3: the set-up, then the walk (picks of the charge's cases). */
const CHARGE_PICKS: Pick[] = [{ k: 0, kind: 'Object' }, { k: 6, walk: RIDE }];

/**
 * 7.3, hook by hook, to the envoys' line (shared by '7.3-legs' and '7.3-envoys'): the start; Flanders arrived (the
 * herd's sway at w.time 1.3): back, the hold called; f1 sent to the camp, then the two others; the three standing 0.59
 * from the camp's line, 0.6 (f1) and 0.61: not home; f2 0.5 from it: home, the envoys ride; e1 not arrived, arrived:
 * spoken. Zampano level at Pierre's right all along.
 */
const TO_ENVOYS: OpDef[] = [
  ['update', 1],
  ['rel', 'sbrim', 1.6, 0],
  ['pilot'],
  ['hook', DT],
  ['arrived', 'flanders', true],
  ['time', 1.3],
  ['hook', 0.5],
  ['arrived', 'f1', true],
  ['hook', DT],
  ['arrived', 'flanders', true],
  ['arrived', 'f2', true],
  ['hook', DT],
  (s) => ['actor', 'flanders', camp(s).x - 1, camp(s).y + 0.59],
  (s) => ['actor', 'f1', camp(s).x, camp(s).y],
  (s) => ['actor', 'f2', camp(s).x + 1, camp(s).y - 0.61],
  ['arrived', 'flanders', true],
  ['arrived', 'f1', true],
  ['arrived', 'f2', true],
  ['hook', DT],
  (s) => ['actor', 'f2', camp(s).x + 1, camp(s).y - 0.5],
  ['arrived', 'f2', true],
  ['hook', DT],
  ['hook', DT],
  ['arrived', 'e1', true],
  ['hook', DT],
];

/** Where Pierre's legs time stands after TO_ENVOYS (reset when Flanders turned back, in the hook of 0.5). */
const LEG_T_AT_ENVOYS = ((((0 + DT) + DT) + DT) + DT) + DT + DT;

/** The dt that takes `from` to exactly `to` (checked: the sum must come out exact). */
function exactDt(from: number, to: number): number {
  const dt = to - from;
  if (from + dt !== to) throw new Error(`level_7: ${from} + ${dt} is not ${to}`);
  return dt;
}

/** '7.3-legs' after the envoys: the taunt, gone, the hold to the walk, the spur, level, the gallop, the halt. */
function legsOps(): OpDef[] {
  let legT = LEG_T_AT_ENVOYS;
  const ops: OpDef[] = [];
  const hook = (dt: number) => {
    ops.push(['hook', dt]);
    legT += dt;
  };
  // Jack's taunt exactly at 1.2 (0.6 + 0.6), the taunt's pull (tauntT 1.2, then 0.6 after the step); no second taunt;
  // 1.2 + 1.4: just under 2.6, still spoken; then gone.
  hook(0.6);
  hook(0.6);
  hook(1.4);
  hook(DT);
  // The hold to HOLD (6 s since Flanders turned back): just under, then exactly.
  hook(5.999 - legT);
  if (!(legT < 6)) throw new Error(`level_7: legT ${legT}`);
  hook(exactDt(legT, 6));
  // At a walk (the cooks' notice, the window's first line); legT exactly 3: no spur; over it: spurred.
  legT = 0;
  hook(1.5);
  hook(1.5);
  if (legT !== 3) throw new Error(`level_7: legT ${legT}`);
  hook(DT);
  // Flanders exactly 1 from Pierre's gy (still spurred), then 0.14 (level: and kept there, within 0.15); f1 0.16 from
  // his place (goto), Saint-Pol 0.14 from his (idle).
  ops.push((s) => ['actor', 'flanders', sbrim(s).gx - 2.8, sbrim(s).gy + 1]);
  ops.push(['hook', DT]);
  ops.push((s) => ['actor', 'flanders', sbrim(s).gx - 2.8, sbrim(s).gy + 0.14]);
  ops.push((s) => ['actor', 'f1', sbrim(s).gx + 3.2, sbrim(s).gy + 0.16]);
  ops.push((s) => ['actor', 'stpol', sbrim(s).gx - 1.4, sbrim(s).gy - 0.14]);
  ops.push(['hook', DT]);
  // Level: the battalion kept at Pierre's pace; Saint-Pol 0.16 from his place.
  ops.push((s) => ['actor', 'stpol', sbrim(s).gx - 1.4, sbrim(s).gy - 0.16]);
  ops.push(['hook', DT]);
  // Pierre arrived: at full speed (the camp's prayer, both books once); the pilot at a gallop; drawRein from far, 2
  // tiles (2/3), 0.5 (the floor); the window's lines past the fourth (2.2 s each).
  ops.push(['arrived', 'sbrim', true]);
  ops.push(['hook', DT]);
  ops.push(['pilot']);
  ops.push((s) => ['actor', 'sbrim', hillock(s).x, hillock(s).y + 2]);
  ops.push(['rel', 'sbrim', 1.6, 0]);
  ops.push(['hook', 2.2]);
  ops.push((s) => ['actor', 'sbrim', hillock(s).x, hillock(s).y + 0.5]);
  ops.push(['rel', 'sbrim', 1.6, 0]);
  ops.push(['hook', 2.2]);
  ops.push(['hook', 2.2]);
  ops.push(['hook', 2.2]);
  // 0.16 from the hillock: on; 0.14: HALT (the canal's notice, the emperor's words), halted from that step's dt.
  ops.push((s) => ['actor', 'sbrim', hillock(s).x, hillock(s).y + 0.16]);
  ops.push(['rel', 'sbrim', 1.6, 0]);
  ops.push(['hook', DT]);
  ops.push((s) => ['actor', 'sbrim', hillock(s).x, hillock(s).y + 0.14]);
  ops.push(['rel', 'sbrim', 1.6, 0]);
  ops.push(['hook', 0.5]);
  // Out of the line: halted back to 0 (kept, the 0.5 would end it at 2.25); level again: 1.25, 2.25 (not yet), 2.5
  // exactly: done; the emperor turns for the city.
  ops.push(['rel', 'sbrim', 1.6, 2]);
  ops.push(['hook', DT]);
  ops.push(['rel', 'sbrim', 1.6, 0]);
  ops.push(['hook', 1.25]);
  ops.push(['hook', 1]);
  ops.push(['hook', 0.25]);
  ops.push(['update', 1]);
  ops.push(['update', 1]);
  return ops;
}

/** 7.3's pot set down by cook1 with Zampano at (dx, dy) from him (before the call runs), then its walk. */
function potCase(name: string, dx: number, dy: number, band: boolean): Case {
  const ops: OpDef[] = [['rel', 'cook1', dx, dy], ['update', 1], ['update', 1]];
  if (band) {
    ops.push(
      ['perform', 'scene'], ['hook', DT],
      ['thing', 'pot', 0.6, 0.4], ['hook', DT], ['hook', DT],
      ['perform', 'look'], ['perform', 'scene'], ['hook', DT], ['update', 30], ['update', 6],
      ['perform', 'bark'], ['update', 60],
    );
  }
  return { name, sub: '7.3', picks: [{ k: 0, kind: 'Object' }, { k: 14, kind: 'Object' }, { k: 15, walk: POT }], ops };
}

/** 7.9: the race's say lines after the errand, its state stood in (the errand started, its walk ended at once). */
function raceCase(name: string, lost: number, declared: number): Case {
  return {
    name,
    sub: '7.9',
    picks: [{ k: 7, kind: 'Object' }, { k: 16, kind: 'Object' }, { k: 17, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['race', lost, declared], ['complete'], ['update', 1], ['update', 1], ['skip'], ['skip'], ['skip'], ['update', 1]],
  };
}

const CASES: Case[] = [
  {
    name: '7.1-look',
    sub: '7.1',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, walk: LOOK71 }],
    ops: [['update', 1], ['action'], ['update', 1]],
  },
  {
    // The Doge led to the end of his path: onReach at each waypoint (the axe-men and the notice at k 1 only), the banner
    // following him; then the axe-men turned to face him (all there already).
    name: '7.2-landing',
    sub: '7.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 3, walk: LANDING }, { k: 4, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['leadAll', 'doge', 60, 40], ['update', 1], ['update', 1]],
  },
  {
    // The landing skipped: the axe-men put at the parapet, facing him; the stand's fight for a second, Zampano below the
    // parapet; ended with two of them come down; they go back up to the wall.
    name: '7.2-skipped',
    sub: '7.2',
    picks: [{ k: 0, kind: 'Object' }, { k: 4, kind: 'Object' }, { k: 6, walk: STAND }, { k: 7, kind: 'Object' }],
    ops: [
      ['update', 1], ['update', 1], ['at', 7.5, 7], ['update', 30], ['update', 30],
      ['actor', 'v0', 4.5, 8.5], ['actor', 'v1', 7.2, 9.1], ['complete'], ['update', 1], ['update', 1], ['update', 20],
    ],
  },
  {
    // The charge played whole, Zampano level at Pierre's right every step; the pilot walking, then at a gallop.
    name: '7.3-charge',
    sub: '7.3',
    picks: [...CHARGE_PICKS, { k: 7, kind: 'Object' }],
    ops: [
      ['update', 1], ['pilot'],
      ['besideTill', 'sbrim', 60, 1.6, 0, 120, 'NERVE - AT FULL SPEED'],
      ['pilot'],
      ['besideAll', 'sbrim', 60, 1.6, 0, 120],
      ['update', 1],
    ],
  },
  { name: '7.3-legs', sub: '7.3', picks: [...CHARGE_PICKS, { k: 7, kind: 'Object' }], ops: [...TO_ENVOYS, ...legsOps()] },
  {
    // Jack's taunt crossing 1.2 (at 1.3), spokenT exactly 2.6 (not gone), then over it (gone).
    name: '7.3-envoys',
    sub: '7.3',
    picks: CHARGE_PICKS,
    ops: [...TO_ENVOYS, ['hook', 1.3], ['hook', 1.3], ['hook', DT]],
  },
  {
    // The line: level (the start), ahead exactly at REACT after the start (REIN IN), aside (warnT 1.2: none; exactly 0:
    // BACK INTO THE LINE), level, behind at the ride out (SPUR ON), no pull all along; Flanders back (the hold called,
    // the herd's pull), behind 0.6 s after the call (nothing lost), then 2.4 s more (HOLD HIM) and the nerve broken: OUT
    // OF THE LINE, the rejoin, the walk resumed.
    name: '7.3-line',
    sub: '7.3',
    picks: CHARGE_PICKS,
    ops: [
      ['update', 1],
      ['rel', 'sbrim', 1.6, 0], ['hook', 0.6],
      ['rel', 'sbrim', 1.6, -2], ['hook', 0.6],
      ['rel', 'sbrim', 4, 0], ['hook', 1.2], ['hook', 1.2],
      ['rel', 'sbrim', 1.6, 0], ['hook', 2.4],
      ['rel', 'sbrim', 1.6, 2], ['hook', 2.4],
      ['arrived', 'flanders', true], ['rel', 'sbrim', 1.6, 0], ['hook', DT],
      ['rel', 'sbrim', 1.6, 2], ['hook', 0.6], ['hook', 2.4],
      ['skip'], ['update', 1], ['update', 1],
    ],
  },
  // Far: the pot 1.1 toward him lands in the tile before the one 1.2 would (walkableNear: tile centres).
  potCase('7.3-pot-far', 9.545, -2.98, true),
  potCase('7.3-pot-near', 0.8, 0.6, false),
  potCase('7.3-pot-zero', 0, 0, false),
  {
    name: '7.4-visit',
    sub: '7.4',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, kind: 'Object' }, { k: 4, walk: VISIT }],
    ops: [['update', 1], ['update', 1], ['action'], ['update', 30]],
  },
  {
    // The chests picked up one by one (each card skipped), set down, the Doge placed beside him, his line, gone.
    name: '7.5-chests',
    sub: '7.5',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, kind: 'Object' }, { k: 3, walk: CHESTS }, { k: 4, kind: 'Object' },
      { k: 5, kind: 'Object' }, { k: 6, kind: 'SayStep' }, { k: 7, kind: 'Object' }],
    ops: [
      ['update', 1], ['update', 1],
      ['pickup', 0], ['update', 1], ['skip'], ['update', 1],
      ['pickup', 0], ['update', 1], ['skip'], ['update', 1],
      ['pickup', 0], ['update', 1], ['skip'], ['update', 1], ['update', 1],
      ['skip'], ['update', 1],
    ],
  },
  {
    // The woman: near (no pointer, done), the fire's startAfter at 0.6 and over it; exactly WITH away (not done), just
    // under it (done); exactly BEHIND (no pointer, no hint), past it (the pointer, the hint once); at the gate with her
    // away: waited 3, then exactly WAIT (she comes out beside him); away from the gate: waited 0; the fire starts.
    name: '7.5-lead',
    sub: '7.5',
    picks: [{ k: 0, kind: 'Object' }, { k: 9, kind: 'Object' }, { k: 11, walk: LEAD }],
    ops: [
      ['update', 1], ['update', 1],
      ['pointer'], ['done'],
      ['time', 0.6], ['startAfter'], ['time', 0.6000000000000001], ['startAfter'], ['time', 0],
      ['at', 2.2, 30], ['actor', 'woman', 4.4, 30], ['done'], ['pointer'],
      ['actor', 'woman', 4.3999999, 30], ['done'],
      ['at', 6, 30], ['actor', 'woman', 12, 30], ['pointer'], ['hook', DT],
      ['actor', 'woman', 12.5, 30], ['pointer'], ['hook', DT], ['hook', DT],
      (s) => ['at', s.marker('9').x + 0.5, s.marker('9').y],
      ['actorRel', 'woman', 3, 0],
      ['hook', 3], ['hook', 3],
      ['actorRel', 'woman', 3, 0],
      ['hook', 1],
      (s) => ['at', s.marker('9').x + 2, s.marker('9').y],
      ['hook', 1],
      ['time', 0.6], ['update', 1],
    ],
  },
  {
    // RUN by the stick on a touch screen: nothing before 0.4 s, the hint exactly at 0.4, once; the walk out by keys: no hint.
    name: '7.6-stick',
    sub: '7.6',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, walk: WALK_IN }, { k: 5, walk: WALK_OUT }],
    ops: [
      ['update', 1], ['touch', true], ['runMode', 'stick'],
      ['time', 0.3], ['hook', DT], ['time', 0.4], ['hook', DT], ['time', 1], ['hook', DT],
      ['complete'], ['update', 1],
      ['touch', false], ['time', 0.5], ['hook', DT],
      ['complete'], ['update', 1],
    ],
  },
  {
    // RUN held, on a touch screen: no hint.
    name: '7.6-hold',
    sub: '7.6',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, walk: WALK_IN }],
    ops: [['update', 1], ['touch', true], ['runMode', 'hold'], ['time', 0.5], ['hook', DT]],
  },
  {
    // He ran: YOU RAN, back at S, the walk again; then the usurper, tinted.
    name: '7.6-ran',
    sub: '7.6',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, walk: WALK_IN }, { k: 9, kind: 'Object' }],
    ops: [
      ['update', 1], ['mark', '4', 0, 2], ['running', true], ['hook', DT],
      ['skip'], ['update', 1], ['update', 1], ['complete'], ['update', 1],
    ],
  },
  {
    // The oath sworn with the cloth route behind him: the notice.
    name: '7.7-oath-cloth',
    sub: '7.7',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, kind: 'AskStep' }, { k: 4, kind: 'Object' }],
    ops: [['flag', 'clothRoute', true], ['update', 1], ['update', 180], ['force', 0], ['update', 1], ['skip'], ['update', 1]],
  },
  {
    name: '7.7-oath',
    sub: '7.7',
    picks: [{ k: 0, kind: 'Object' }, { k: 4, kind: 'Object' }],
    ops: [['update', 1]],
  },
  {
    // Comradeship: his voice, the walk in; inside, Aleaume walking off (no facing), arrived (facing him); his sleeve:
    // SCENE far, near (the hint), SCENE (CHIK-A-CHIK, his hurt, the grit), BARK.
    name: '7.7-voice',
    sub: '7.7',
    picks: [{ k: 0, kind: 'Object' }, { k: 15, kind: 'Object' }, { k: 17, kind: 'Object' }, { k: 18, kind: 'Object' },
      { k: 20, kind: 'Object' }, { k: 22, walk: SLEEVE }],
    ops: [
      ['flag', 'comradeship', true],
      ['update', 1], ['update', 1], ['skip'], ['skip'], ['update', 1], ['mark', '2', 0, 0], ['update', 1], ['update', 1], ['update', 1],
      ['hook', DT], ['arrived', 'conf', true], ['hook', DT],
      ['rel', 'conf', 4, 0], ['perform', 'scene'],
      ['rel', 'conf', 0.8, 0.3], ['hook', DT], ['hook', DT],
      ['perform', 'scene'], ['hook', DT], ['update', 30], ['perform', 'bark'], ['update', 30],
    ],
  },
  {
    // No comradeship: the rattle of his mail (at once, not at 0.8, exactly at 0, again after 1.6).
    name: '7.7-rattle',
    sub: '7.7',
    picks: [{ k: 0, kind: 'Object' }, { k: 15, kind: 'Object' }, { k: 17, kind: 'Object' }],
    ops: [['update', 1], ['update', 1], ['skip'], ['skip'], ['hook', DT], ['hook', 0.8], ['hook', 0.8], ['hook', 1.6], ['hook', 0.5]],
  },
  {
    // The street; the pilot (talking: no act); drowned; a lull: the pilot's act for the knight, none for the alpha; the
    // call at the stand: onGood (-5 SENTIMENT), done; no silence after; the flee and the girl back; enforced.
    name: '7.8-called',
    sub: '7.8',
    picks: [{ k: 1, kind: 'Object' }, { k: 7, kind: 'Object' }, { k: 9, walk: LULL }, { k: 10, kind: 'Object' }, { k: 11, kind: 'Object' }],
    ops: [
      ['update', 1], ['update', 1],
      ['pilot', 'knight'],
      ['at', CITY_SPOTS.oath.stand.x, CITY_SPOTS.oath.stand.y],
      ['action'],
      ['hook', 10],
      ['pilot', 'knight'], ['pilot', 'alpha'],
      ['action'],
      ['hook', DT],
      ['time', 17], ['hook', DT],
      ['update', 1], ['update', 1], ['update', 1], ['skip'], ['update', 1],
    ],
  },
  {
    // The call with too little Sentiment: IT TAKES ALL HE HAS LEFT (and the oath kept all the same).
    name: '7.8-poor',
    sub: '7.8',
    picks: [{ k: 1, kind: 'Object' }, { k: 7, kind: 'Object' }, { k: 9, walk: LULL }],
    ops: [
      ['meter', 'sentiment', 4], ['update', 1], ['update', 1],
      ['at', CITY_SPOTS.oath.stand.x, CITY_SPOTS.oath.stand.y],
      ['hook', 10], ['action'], ['hook', DT],
    ],
  },
  {
    // Silence: nothing at 16 s exactly; past it Niketas calls them himself; the flee; the silent branch.
    name: '7.8-silent',
    sub: '7.8',
    picks: [{ k: 1, kind: 'Object' }, { k: 7, kind: 'Object' }, { k: 9, walk: LULL }, { k: 10, kind: 'Object' }, { k: 11, kind: 'Object' }],
    ops: [
      ['update', 1], ['update', 1],
      ['time', 16], ['hook', DT], ['time', 16.000000000000004], ['hook', DT],
      ['update', 1], ['update', 1], ['update', 1], ['skip'], ['update', 1],
    ],
  },
  {
    // The Hercules replaced; the lamp picked up; carried; declared; the burned quarter; carried again.
    name: '7.9-declared',
    sub: '7.9',
    picks: [{ k: 0, kind: 'Object' }, { k: 1, kind: 'Object' }, { k: 2, walk: LAMP }, { k: 3, kind: 'Object' }, { k: 4, kind: 'AskStep' },
      { k: 7, kind: 'Object' }, { k: 8, kind: 'Object' }],
    watch: ['buildings'],
    ops: [
      ['update', 0], ['update', 1], ['update', 1],
      ['pickup', 0], ['update', 1], ['skip'], ['update', 1], ['update', 1], ['update', 1],
      ['update', 180], ['force', 0], ['update', 1], ['skip'], ['skip'], ['update', 1], ['update', 1], ['update', 1],
    ],
  },
  {
    // Kept under the cloak: the label dropped, the hanged knight's card, his line; no lamp carried after.
    name: '7.9-kept',
    sub: '7.9',
    picks: [{ k: 0, kind: 'Object' }, { k: 2, walk: LAMP }, { k: 3, kind: 'Object' }, { k: 4, kind: 'AskStep' }, { k: 8, kind: 'Object' }],
    ops: [
      ['update', 1],
      ['pickup', 0], ['update', 1], ['skip'], ['update', 1], ['update', 1], ['update', 1],
      ['update', 180], ['force', 1], ['update', 1], ['update', 1], ['skip'], ['update', 1], ['skip'], ['skip'], ['update', 1], ['update', 1],
    ],
  },
  raceCase('7.9-race-none', 0, 0),
  raceCase('7.9-race-kept', 2, 5),
  raceCase('7.9-race-short', 1, 4),
  {
    // The dream holds him at 47.5 (the card, the shadows, the fight ended, +10), the next trial (NOT YET), its gain; at
    // EXIT the third never comes.
    name: '7.9-hold',
    sub: '7.9',
    picks: [{ k: 7, kind: 'Object' }, { k: 35, kind: 'Object' }],
    ops: [
      ['meter', 'supervillained', 47.5],
      ['update', 1], ['update', 1], ['update', 1], ['skip'], ['update', 1], ['update', 1], ['complete'], ['update', 1],
      ['update', 1], ['update', 1], ['update', 1], ['skip'], ['update', 1], ['update', 1], ['complete'], ['update', 1],
      ['meter', 'supervillained', 90], ['update', 1], ['update', 1],
    ],
  },
  {
    // The horses close up, held over the Venetian's line; the kings; let go (fading out).
    name: '7.9-showcase',
    sub: '7.9',
    picks: [{ k: 7, kind: 'Object' }, { k: 23, kind: 'Object' }, { k: 24, kind: 'SayStep' }, { k: 25, kind: 'Object' },
      { k: 26, kind: 'SayStep' }, { k: 27, kind: 'Object' }],
    ops: [['update', 1], ['update', 30], ['skip'], ['update', 1], ['skip'], ['update', 1], ['update', 30]],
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
  if (kind === 'CardStep') return [kind, cur.big, cur.small, enc(cur.opts)];
  return [kind, typeof cur.text === 'string' ? cur.text : null];
}

/**
 * A behaviour's value: a point [x, y], a list of them, an entity by name ("player": Zampanò), undefined as null (a key
 * the TS sets to undefined, the chase's `leash` with none: Godot keeps it as null), the rest as it is.
 */
function valueOf(scene: StoryScene, v: unknown): unknown {
  if (v === undefined) return null;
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
  const p = a as unknown as { emoteAnim: string; emoteLeft: number; steed: { scheme: string } | null };
  const b: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(a.behavior)) b[k] = valueOf(scene, v);
  return [a.name, a.who, d(a.gx), d(a.gy), b, [d(a.facing.x), d(a.facing.y)], [p.emoteAnim, d(p.emoteLeft)],
    a.sight ? [d(a.sight.range), d(a.sight.halfAngle)] : null, p.steed ? p.steed.scheme : null, a.sprite.tint as number];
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

function textOf(t: { content?: { text: string }[] }): string {
  return (t.content ?? []).map((s) => s.text).join('');
}

function record(scene: StoryScene, c: Case, draws: number, says: unknown[], sounds: unknown[], extra: Record<string, unknown>): Record<string, unknown> {
  const game = sv().game;
  const walk = walkOf(scene);
  const entities = scene.world?.entities ?? [];
  const mode = (scene.hud as unknown as { mode: { label: string; value: number; color: number } | null }).mode;
  const p = scene.world ? scene.player : null;
  const pp = p as unknown as { steed: { scheme: string } | null } | null;
  const show = scene.showcase as unknown as { visible: boolean; hold: boolean; caption: { content?: { text: string }[] } };
  const out: Record<string, unknown> = {
    draws,
    popups: (scene.popups as unknown as { live: Live[] }).live.map((x) => (x.obj.content ? x.obj.content.map((s) => s.text).join('') : null)),
    notices: priv(scene).notices.items.map((n) => [n.words, d(n.life), n.color]),
    actors: [...scene.actors.values()].map((a) => actorOf(scene, a)),
    things: entities.filter((e): e is BandThing => e instanceof BandThing)
      .map((e) => [e.kind, d(e.gx), d(e.gy), d(e.z), e.cue, d((e as unknown as { struck: number }).struck), e.lowered, e.mirrored]),
    props: entities.filter((e): e is PropEntity => e instanceof PropEntity && e.mapProp === null && !e.fadeable)
      .map((e) => [e.kind, variantOf(e), d(e.gx), d(e.gy)]),
    says: says.splice(0),
    sounds: sounds.splice(0),
    gear: [scene.visorStyle, entities.filter((e): e is HeadGear => e instanceof HeadGear).map((e) => [e.kind, (e as unknown as { mode: string }).mode])],
    visor: d(scene.visor),
    duck: d((game.audio as unknown as { duck: number }).duck),
    hud: mode ? [mode.label, d(mode.value), d(mode.color)] : null,
    player: p ? [d(p.gx), d(p.gy), p.facing, p.state, d(p.speedMul), p.animator.key, d(p.pushX), d(p.pushY), p.running, p.noRun,
      pp!.steed ? pp!.steed.scheme : null] : null,
    step: stepOf(scene),
    walk: walk ? [walk.w.complete, sortedData(walk.w.data), d(walk.w.time)] : null,
    pickups: walk ? walk.pickups.map((e) => [e.def.label ?? null, e.def.text ?? null, d(e.gx), d(e.gy)]) : null,
    debug: enc(debugOf(scene)),
    flags: sortedData(scene.state.flags as Record<string, unknown>),
    carried: scene.world ? carrying(scene) : null,
    showcase: [show.visible, textOf(show.caption), show.hold],
  };
  if (c.watch?.includes('buildings')) {
    out.buildings = scene.world ? (scene.world as unknown as { buildings: { kind: string }[] }).buildings.map((g) => g.kind) : null;
  }
  return { ...out, ...extra };
}

/**
 * A value as a record writes it against the case's previous one: "=" where its JSON text is the same; a list of the
 * same length element by element ("=" for an element the same); a table with the same keys in the same order key by
 * key; else the value whole.
 */
function changes(was: unknown, v: unknown): unknown {
  const same = (a: unknown, b: unknown) => JSON.stringify(a) === JSON.stringify(b);
  if (same(was, v)) return '=';
  if (Array.isArray(was) && Array.isArray(v) && was.length === v.length) return v.map((x, k) => (same(was[k], x) ? '=' : x));
  const plain = (x: unknown): x is Record<string, unknown> => !!x && typeof x === 'object' && !Array.isArray(x);
  if (plain(was) && plain(v) && same(Object.keys(was), Object.keys(v))) {
    const out: Record<string, unknown> = {};
    for (const [k, x] of Object.entries(v)) out[k] = same(was[k], x) ? '=' : x;
    return out;
  }
  return v;
}

function run(c: Case): unknown {
  const game = sv().game;
  const audio = game.audio;
  const playWas = audio.play;
  const raceWalk = SackRace.prototype.walk;
  return seeded(SEED, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    const sounds: unknown[] = [];
    audio.play = ((name: string, opts?: Record<string, unknown>) => {
      sounds.push([name, opts === undefined || Object.keys(opts).length === 0 ? null : enc(opts)]);
      return (playWas as (this: unknown, a: string, b?: unknown) => unknown).call(audio, name, opts);
    }) as typeof audio.play;
    let race: SackRace | null = null;
    SackRace.prototype.walk = function (this: SackRace) {
      race = this;
      return raceWalk.call(this);
    };
    const touchWas = game.input.usingTouch;
    const runWas = game.settings.controls.run;
    try {
      const sub = CH7.subLevels.find((s) => s.id === c.sub)!;
      const all = sub.script();
      SackRace.prototype.walk = raceWalk;
      const picked = c.picks.map((p) => {
        const step = all[p.k];
        if (!step) throw new Error(`level_7 ${c.name}: no step ${p.k}`);
        const name = step.constructor.name;
        if (p.walk !== undefined) {
          if (name !== 'WalkStep' || (step as unknown as WalkLike).def.objective !== p.walk) throw new Error(`level_7 ${c.name}: step ${p.k} is not the walk ${p.walk}`);
        } else if (name !== p.kind) {
          throw new Error(`level_7 ${c.name}: step ${p.k} is a ${name}, not ${p.kind}`);
        }
        return step;
      });
      const mine: SubLevelDef = { ...sub, script: () => picked };
      const scene = new StoryScene(game, newCampaign(), CH7, mine, { onFinished: () => {}, onMenu: () => {} });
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
      /** Each key's last value (see the header: "=" for what did not change). */
      const last: Record<string, unknown> = {};
      /** Each op and the step it left running (for the errors). */
      const trail: unknown[] = [];
      const push = (op: Op, extra: Record<string, unknown> = {}) => {
        applied.push(op);
        trail.push([op[0], stepOf(scene)?.slice(0, 2) ?? null]);
        const full = record(scene, c, n, says, sounds, extra);
        const out: Record<string, unknown> = {};
        for (const [k, v] of Object.entries(full)) {
          out[k] = k === 'draws' || !(k in last) ? v : changes(last[k], v);
          last[k] = v;
        }
        records.push(out);
      };
      /** Zampanò at the actor's place plus (dx, dy), then a step: `n` times. */
      const beside = (name: string, each: number, dx: number, dy: number) => {
        for (let s = 0; s < each; s++) {
          const a = scene.actor(name);
          scene.player.setPosition(a.gx + dx, a.gy + dy);
          scene.update(DT);
        }
      };
      const hudLabel = () => (scene.hud as unknown as { mode: { label: string } | null }).mode?.label ?? null;
      for (const def of c.ops) {
        const op = typeof def === 'function' ? def(scene) : def;
        const walk = walkOf(scene);
        const needsWalk = ['time', 'action', 'hook', 'hooks', 'pilot', 'complete', 'perform', 'pointer', 'done', 'startAfter', 'pickup', 'race'].includes(op[0]);
        if (needsWalk && !walk) throw new Error(`level_7 ${c.name}: ${JSON.stringify(op)} with no walk running (${JSON.stringify(trail)})`);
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
          case 'rel': {
            const a = scene.actor(op[1] as string);
            scene.player.setPosition(a.gx + (op[2] as number), a.gy + (op[3] as number));
            push(op);
            break;
          }
          case 'actor':
            scene.actor(op[1] as string).setPosition(op[2] as number, op[3] as number);
            push(op);
            break;
          case 'actorRel':
            scene.actor(op[1] as string).setPosition(scene.player.gx + (op[2] as number), scene.player.gy + (op[3] as number));
            push(op);
            break;
          case 'arrived':
            scene.actor(op[1] as string).arrived = op[2] as boolean;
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
            const pilot = op.length > 1 ? new Autopilot({ choice: 'first', skill: 0.7, ending: op[1] as 'knight' | 'alpha' }) : null;
            const h = walk!.def.pilot!(scene, walk!.w, pilot);
            push(op, { hint: h ? [d(h.target.x), d(h.target.y), h.act ?? null, h.hold ?? null, h.run ?? null] : null });
            break;
          }
          case 'pointer': {
            const q = walk!.def.pointer!(scene, walk!.w);
            push(op, { pointer: q ? [d(q.at.x), d(q.at.y), q.label, q.ring ?? null] : null });
            break;
          }
          case 'done':
            push(op, { done: walk!.def.doneWhen!(scene, walk!.w) });
            break;
          case 'startAfter':
            push(op, { startAfter: walk!.def.fire!.startAfter(walk!.w) });
            break;
          case 'complete':
            walk!.w.complete = true;
            push(op);
            break;
          case 'perform':
            push(op, { performed: walk!.def.onPerform!(scene, walk!.w, op[1] as string) });
            break;
          case 'pickup': {
            const e = walk!.pickups[op[1] as number];
            if (!e) throw new Error(`level_7 ${c.name}: no pickup ${op[1]}`);
            scene.player.setPosition(e.gx, e.gy);
            push(op);
            break;
          }
          case 'thing': {
            const t = (scene.world?.entities ?? []).find((e): e is BandThing => e instanceof BandThing && e.kind === op[1]);
            if (!t) throw new Error(`level_7 ${c.name}: no thing ${op[1]}`);
            scene.player.setPosition(t.gx + (op[2] as number), t.gy + (op[3] as number));
            push(op);
            break;
          }
          case 'race': {
            if (!race) throw new Error(`level_7 ${c.name}: no race`);
            const s = (race as unknown as { s: { lost: number; declared: number } }).s;
            s.lost = op[1] as number;
            s.declared = op[2] as number;
            push(op);
            break;
          }
          case 'skip':
            scene.debugSkip();
            push(op);
            break;
          case 'flag':
            scene.state.flags[op[1] as string] = op[2] as string;
            push(op);
            break;
          case 'meter':
            (scene.state.meters as unknown as Record<string, number>)[op[1] as string] = op[2] as number;
            push(op);
            break;
          case 'touch':
            game.input.usingTouch = op[1] as boolean;
            push(op);
            break;
          case 'runMode':
            (game.settings.controls as unknown as { run: string }).run = op[1] as string;
            push(op);
            break;
          case 'running':
            scene.player.running = op[1] as boolean;
            push(op);
            break;
          case 'force': {
            const cur = priv(scene).runner.current as unknown as { forced: number; constructor: { name: string } } | null;
            if (!cur || cur.constructor.name !== 'AskStep') throw new Error(`level_7 ${c.name}: ${JSON.stringify(op)} with no choice running`);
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
              if (++k > max) throw new Error(`level_7 ${c.name}: ${name} still leading after ${max} chunks`);
              for (let s = 0; s < each; s++) {
                const a = scene.actor(name);
                scene.player.setPosition(a.gx, a.gy);
                scene.update(DT);
              }
              push(['lead', each, name]);
            }
            break;
          }
          case 'besideAll':
          case 'besideTill': {
            const name = op[1] as string;
            const each = op[2] as number;
            const dx = op[3] as number;
            const dy = op[4] as number;
            const max = op[5] as number;
            const till = op[0] === 'besideTill' ? (op[6] as string) : null;
            let k = 0;
            while (walkOf(scene) && (till === null || hudLabel() !== till)) {
              if (++k > max) throw new Error(`level_7 ${c.name}: ${op[0]} still going after ${max} chunks`);
              beside(name, each, dx, dy);
              push(['beside', each, name, dx, dy]);
            }
            if (till !== null && hudLabel() !== till) throw new Error(`level_7 ${c.name}: the walk ended before ${till}`);
            break;
          }
          default:
            throw new Error(`level_7: unknown op ${op[0]}`);
        }
      }
      scene.exit();
      return {
        name: c.name, sub: c.sub, picks: c.picks.map((p) => p.k), watch: c.watch ?? [],
        ops: applied.map((o) => o.map((x) => (typeof x === 'number' ? d(x) : x))), records,
      };
    } finally {
      Math.random = inner;
      audio.play = playWas;
      SackRace.prototype.walk = raceWalk;
      game.input.usingTouch = touchWas;
      (game.settings.controls as unknown as { run: string }).run = runWas;
    }
  });
}

/** Every mini() step of level 7 and the game its factory makes (see the header). */
function games(): unknown[] {
  const out: unknown[] = [];
  for (const sub of CH7.subLevels) {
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
