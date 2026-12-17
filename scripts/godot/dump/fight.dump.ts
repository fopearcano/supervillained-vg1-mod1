/**
 * The fights inside a walk (src/story/walk/combat.ts, src/entities/markers/combatMarkers.ts; godot/src/story/walk/
 * combat.gd, class Combat, and godot/src/entities/markers/combat_markers.gd, class CombatMarkers;
 * godot/tests/unit/test_fight.gd), computed in the harness's Chromium on the booted game, as walk_step.dump.ts does:
 * a StoryScene made over `__sv.game` with a test chapter (of the run's level, no bullies at the treats) and its one
 * sub-level 'T.1', resized to W x H and entered by hand (never pushed), its script built from the run's SPEC with the
 * real step factories (stage, walk, card), the campaign given the `knight` ability for a knight's run (his skin set by
 * the stage's `skinKey`), the game's difficulty set for the run (and put back). Math.random is the harness's stream
 * seeded with the run's seed and counted.
 *
 * Each run (RUNS) steps the scene STEPS times as the game's loop steps it: the step's inputs applied first (the move
 * as `game.input.override = { x, y, run, guard }`, the presses as `game.input.trigger(action)`), then
 * `game.input.update(1/60)`, `scene.update(1/60)`, `scene.render(1, 1/60)`. A scripted run's inputs are worked out here
 * by a driver from the scene as it stands (the stick toward a target along the tiles `Autopilot.findPath` gives, the
 * presses and the shield from the fight's state; never a random number), and recorded: the Godot test replays them and
 * works out nothing. A run with a `pilot` is played by an Autopilot (`scene.pilot`), which sets the override itself.
 * The runs, one per fight style at least:
 * - bark2: 2.3's first fight (level 2, the road, not knighted: barking only; SWORD and SHIELD pressed: the notices
 *   once each; the action button and its switch), standing in their blows to a knockdown (its card, the reset), then
 *   barking them off (the rout lines' draw);
 * - parry: 2.3's second fight (the road, knighted, squires who parry): a knockdown, then blocks (a tap, then held),
 *   parried blows, the bash, strikes on the open;
 * - cutoff: Jack cutting across (the tourney, knighted): a run down, a run dodged (missed, winded), a tap of the shield
 *   kept up by the run coming (blocked), held after, strikes on the open;
 * - trick: Watson's dirty trick (the tourney, level 4, not knighted, the walk's coins): a pile dropped, walked into
 *   (yuck, his line after the gap), a trick stopped by a bark, a trick foiled (the store taken first), barked off;
 * - toll: Bagnaskiz's toll (the tourney, knighted, coins over the quota): a toll stopped by a bark, a toll foiled, two
 *   taken (the take and the again lines), then struck off (his own routed line);
 * - keep: `keepRouted` (one routed, a knockdown: he stays routed, the other comes back);
 * - squire: the same at SQUIRE (more hearts, slower swings, the knockdown forgiven: the routed stay routed, he gets up
 *   where he fell);
 * - cost: `swordCost` and its text (level 5, rout 0, a radius and a leash, a goal);
 * - pilot_parry, pilot_cutoff: the parry fight and a cut-off with a second foe (not knighted: the dodges) played by
 *   the Autopilot (skill 0.7, choice first, seed 1);
 * - the edges a mutation check found the runs missing: `edge` (standing foes exactly at the bark's radius and a hair
 *   past it, one in the sword's aim but out of its reach, barks pressed while it cools down), `cutoff_two` (a second
 *   run reaching him while he is just hit: through him, a miss), `toll_closed` (the quota met while a toll is under
 *   way: the store closes, he gives up); in `trick`, the pile entered while just hit (no yuck), the yuck's line held by
 *   the gap alone, the foiled line dropped by the rout;
 * - and those the review's mutation check found missing: `cutoff_down` (not knighted, one heart, no rout lines: a lad
 *   barked off with the default line, runs stood in to knockdowns with the lane's card, the routed lad back without
 *   keepRouted, the cut-off lines past their end), `cutoff_down_knight` (the knight's lane card), `leash` (a cutter and
 *   a toll-taker past the fight's leash from their homes: no run-up, no toll), `radius` (a cutter out of the fight's
 *   radius: no run-up), `mixed_trick` (a knight, level 4: Watson's trick waits for Jack's run, Jack's run-up for the
 *   trick; the knight's trick notice; it ends mid-squat) and `mixed_toll` (Bagnaskiz's toll waits for Jack's run; it
 *   ends mid-take).
 * After the last step every run records step STEPS + 1 after `runner.stop()` (what StoryScene.exit does first: the step
 * running stops; a walk: Combat.stop, the squat or take under way ended, the piles cleared, the foes disarmed).
 *
 * Per run, `run_<name>.json`: the spec, the level, the seed, knight, the difficulty, the pilot's policy, the art bank,
 * the steps; `runs`, `guards` (the scripted override's RUN and SHIELD flags, from the step named on) and `presses`
 * ([step, action]); `channels`, the discrete record, one list per channel (CHANNELS), each value written only when it
 * changes ([step, value], from step 0, the state after enter, to STEPS + 1, after the stop): `draws` (so far), `kind`
 * (the running step's TS class name), `walk` [collected, complete, pickups left], `player` [state, anim, facing,
 * guarding], `fight` [health, maxHealth, routed, need, won, guarding, tollsTaken, cutOffLine, hasTricks, hasTolls, told
 * (in order), the waiting line's text or null, each pile's [inside flag, its prop's depthBias]], `foes` (per foe
 * [label, hostile, behaviour kind, the sprite's tint, the animator's anim and speed, and its foe state or null: [hp,
 * maxHp, windupTime, routed, rush [phase, landed] or null, trick [phase, left] or null, toll [phase] or null]]),
 * `faces` (each foe's facing as the Dir8 it is drawn in: where a run-up, a squat, a take turn him), `notices` (their
 * words), `sounds` (played in the step), `calls` (the scene's says and notices of the step: ['say', text, colour],
 * ['notice', text, colour, delay]), `card` (the card layer [shown, what it shows]), `hud` [the objective, the mode
 * (label, value, colour) or null], `metrics` [restarts, caught], `meters` (the campaign's meters), `gfx` (the rings'
 * and the marks' instruction counts, null while the walk is not the running step); `near`: channels compared within
 * 1e-6 (transcendental results set once), `geo` (per foe its lane [from x, y, to x, y], trick [spot x, y, target x, y]
 * or toll [target x, y, stand x, y], the swing's angle), `bursts` (the particles' bursts of the step, [x, y, count]:
 * where a blow lands, a block, a yuck); `snaps` [step, rings, marks] every SNAP steps while the walk runs (a Graphics'
 * instructions as walk_markers.dump.ts writes them, with ["rect", x, y, w, h] shapes); `counts`, the number of
 * continuous values each step ([step, n], written when it changes); `fired`, `errors` (none). `run_<name>_cont.bin`
 * (binary, little-endian float64; the layout in `run_<name>_cont.json`): first a scripted run's moves (x, y for each of
 * steps 1..STEPS), then each step's continuous values (steps 0..STEPS + 1): his gx, gy, the camera's x, y and shakeX,
 * the fight's swing, barkRing, invuln, strikeCD, barkCD, guardPulse, trickVoice, each foe's gx, gy, stun, cooldown,
 * windup and the t of his move (rush, trick or toll; 0 without), each pile's x, y, and while the walk runs the sums of
 * the rings' and the marks' instructions (colour, alpha, width and every point of every shape: an ellipse as PIXI's
 * buildCircle builds it, a rect its x, y, w, h).
 *
 * `markers`: the drawings alone (FoeRings and FightMarks, each new): { ops, states } with ops [target, method, ...args]
 * and states[k] the Graphics after ops[k]: lanes (short, long, empty, k below 0 and past 1, running), tricks, tolls
 * (with and without feet, a tether too short for a dot), piles, windups (k 0 and 1), stuns, sword arcs (swing 0 to 1),
 * bark rings, shields (every facing, a drop), pips (whole, half, none left, a fractional maxHp, a low top), clears.
 */
import { buildCircle } from 'pixi.js';
import { COMBAT } from '../../../src/config';
import type { ChapterDef, SubLevelDef } from '../../../src/content/campaign/types';
import type { Game } from '../../../src/core/app/game';
import { environmentArtBank } from '../../../src/core/assets/environment';
import { ensureCharacters } from '../../../src/core/assets/build';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import { dirFromGridVector, type Dir8 } from '../../../src/core/math/projection';
import type { Actor, Behavior, Point, Who } from '../../../src/entities/actor';
import { FightMarks, FoeRings } from '../../../src/entities/markers/combatMarkers';
import type { Step } from '../../../src/story/engine/step';
import { StoryScene, type StageOptions, type StoryHooks } from '../../../src/story/engine/storyScene';
import { Autopilot } from '../../../src/story/pilot/autopilot';
import { card, type CardOptions } from '../../../src/story/steps/card';
import { stage } from '../../../src/story/steps/stage';
import { walk, type WalkDef } from '../../../src/story/walk/walkStep';
import { newCampaign } from '../../../src/systems/campaign/rules';
import { isOpen, newFoe, type Foe } from '../../../src/systems/combat';
import { laneSide, type Lane, type Rush } from '../../../src/systems/combat/cutOff';
import type { Trick } from '../../../src/systems/combat/dirtyTrick';
import type { Toll } from '../../../src/systems/combat/toll';
import { C } from '../../../src/ui/widgets/retro';
import { binary, d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'fight';
const SRC = 'src/story/walk/combat.ts, src/entities/markers/combatMarkers.ts';
const DT = 1 / 60;
/** The view the scenes are laid out for. */
const W = 216;
const H = 400;
/** A run's Graphics written whole every SNAP steps. */
const SNAP = 30;

interface Sv {
  game: Game;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

/** Runs `fn` with Math.random seeded (`seeded`) and counted: `draws()` is the number of draws so far. */
function counted<T>(seed: number, fn: (draws: () => number) => T): T {
  return seeded(seed, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    try {
      return fn(() => n);
    } finally {
      Math.random = inner;
    }
  });
}

// ------------------------------------------------------------------ Graphics

type Shape = { type: string; x: number; y: number; width: number; height: number; halfWidth: number; halfHeight: number; points: number[]; closePath?: boolean };
type Instr = {
  action: string;
  data: { style: { color: number; alpha: number; width: number; alignment: number }; path: { shapePath: { shapePrimitives: { shape: Shape }[] } } };
};
type Gfx = { context: { instructions: Instr[] } };

/** The instructions with a shape. */
function shaped(g: Gfx): Instr[] {
  return g.context.instructions.filter((ins) => ins.data.path.shapePath.shapePrimitives.length > 0);
}

/** A Graphics' contents (walk_markers.dump.ts's gfxOf, with rectangles). */
function gfxOf(g: Gfx): unknown[] {
  return shaped(g).map((ins) => {
    const shapes = ins.data.path.shapePath.shapePrimitives.map(({ shape: s }) => {
      if (s.type === 'ellipse') return ['ellipse', d(s.x), d(s.y), d(s.halfWidth), d(s.halfHeight)];
      if (s.type === 'polygon') return ['poly', s.closePath ?? true, s.points.map(d)];
      if (s.type === 'rectangle') return ['rect', d(s.x), d(s.y), d(s.width), d(s.height)];
      throw new Error(`fight dump: a ${s.type} shape`);
    });
    const stroke = ins.action === 'stroke';
    return [ins.action, d(ins.data.style.color), d(ins.data.style.alpha), stroke ? d(ins.data.style.width) : null, shapes, stroke ? d(ins.data.style.alignment) : null];
  });
}

/** The sum of a Graphics' numbers: each instruction's colour, alpha and width, every point of its shapes. */
function gfxSum(g: Gfx): number {
  let sum = 0;
  for (const ins of shaped(g)) {
    sum += ins.data.style.color + ins.data.style.alpha;
    if (ins.action === 'stroke') sum += ins.data.style.width;
    for (const { shape: s } of ins.data.path.shapePath.shapePrimitives) {
      if (s.type === 'ellipse') {
        const pts: number[] = [];
        if (buildCircle.build(s as never, pts)) for (const v of pts) sum += v;
      } else if (s.type === 'polygon') for (const v of s.points) sum += v;
      else if (s.type === 'rectangle') sum += s.x + s.y + s.width + s.height;
      else throw new Error(`fight dump: a ${s.type} shape`);
    }
  }
  return sum;
}

// ------------------------------------------------------------------ the spec

/** A step: [factory, ...arguments]. */
type Spec = [string, ...unknown[]];

function build(spec: Spec, walks: Step[]): Step {
  const [f, ...a] = spec;
  switch (f) {
    case 'stage':
      return stage(a[0] as never, (a[1] ?? []) as Array<{ name: string; who: Who; at: string | Point; face?: Dir8; behavior?: Behavior }>, (a[2] ?? {}) as StageOptions);
    case 'card':
      return card(a[0] as string, a[1] as string, a[2] as CardOptions);
    case 'walk': {
      const s = walk(a[0] as WalkDef);
      walks.push(s);
      return s;
    }
    default:
      throw new Error(`fight dump: no step ${f}`);
  }
}

const IDLE: Behavior = { kind: 'idle', face: 'player' };
const END: Spec = ['card', 'OVER', 'THE FIGHT IS OVER', { seconds: 0.5 }];

const BARK2: Spec[] = [
  ['stage', 'road', [
    { name: 'jack', who: 'jack', at: { x: 8.5, y: 21.5 }, behavior: IDLE },
    { name: 'lad1', who: 'pilgrim', at: { x: 6.5, y: 23.5 }, behavior: IDLE },
    { name: 'lad2', who: 'pilgrim', at: { x: 5.5, y: 25.5 }, behavior: IDLE },
  ], { skin: 'plain', at: 'S' }],
  ['walk', {
    objective: 'BARK JACK AND HIS LADS OFF THE ROAD',
    fight: {
      foes: ['jack', 'lad1', 'lad2'],
      hp: 1,
      speed: 1.4,
      routLines: ['MAD DOG!', 'KEEP YOUR TIN COAT!', 'ALL RIGHT! ALL RIGHT!'],
      knockedText: 'UP AGAIN. NO SHIELD YET: BARK BEFORE THEY COME TOO CLOSE.',
    },
  }],
  END,
];

const PARRY: Spec[] = [
  ['stage', 'road', [
    { name: 'sq1', who: 'knight', at: { x: 10.5, y: 9.5 }, behavior: IDLE },
    { name: 'sq2', who: 'pilgrim', at: { x: 5.5, y: 11.5 }, behavior: IDLE },
    { name: 'sq3', who: 'knight', at: { x: 10.5, y: 12.5 }, behavior: IDLE },
  ], { skinKey: 'zampanoKnight', at: '6' }],
  ['walk', {
    objective: 'SPAR UNTIL ALL THREE SQUIRES YIELD',
    fight: { foes: ['sq1', 'sq2', 'sq3'], hp: 2, speed: 1.2, health: 6, parry: true, routLines: ['I YIELD!', 'MERCY, SIR DOG!', 'ENOUGH, MESSIRE!'] },
  }],
  END,
];

const CUT_OFF_LINES = ['NOT THIS WAY, SIGNOR!', 'THIS WAY IS SHUT!', 'GO ROUND, LITTLE KNIGHT!'];
const TRICK_LINES = { go: 'BACK IN A MINUTE, MAN.', drop: 'OOPS, MAN.', stopped: 'ALL RIGHT, MAN. ALL RIGHT.', foiled: 'FAST, MAN.', yuck: 'MIND YOUR STEP, MAN.' };
const TOLL_LINES = {
  go: 'SIGNOR VILLANO. YOU KNOW THE TOLL.', take: 'THE USUAL APOLOGY.', again: 'AND THE OTHER ONE.', stopped: '...', foiled: 'YOU CAN PAY, LATER.', routed: 'SEE YOU AT THE BOWL.',
};

const CUTOFF: Spec[] = [
  ['stage', 'tourney', [{ name: 'jack', who: 'jack', at: { x: 20.5, y: 21.5 }, behavior: IDLE }], { skinKey: 'zampanoKnight', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'GET PAST JACK',
    fight: { foes: ['jack'], hp: 2, speed: 1.5, routLines: ['MAD DOG IN A TIN COAT!', 'KEEP YOUR BREAD!'], cutOff: ['jack'], cutOffLines: CUT_OFF_LINES, keepRouted: true },
    forage: false,
  }],
  END,
];

/** The walk's coins round the tourney's middle (the trick's and the toll's stores). */
const COINS = [
  { x: 17.5, y: 18.5 }, { x: 23.5, y: 18.5 }, { x: 17.5, y: 21.5 }, { x: 23.5, y: 21.5 }, { x: 20.5, y: 13.5 }, { x: 17.5, y: 27.5 }, { x: 23.5, y: 27.5 },
  { x: 20.5, y: 30.5 },
].map((at, k) => ({ at, kind: 'coin', label: `A COIN ${k + 1}` }));

const TRICK: Spec[] = [
  ['stage', 'tourney', [{ name: 'watson', who: 'watson', at: { x: 20.5, y: 16.5 }, behavior: IDLE }], { skin: 'plain', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'GATHER THE COINS',
    counter: 'COINS',
    pickups: COINS,
    fight: { foes: ['watson'], hp: 1, speed: 1.3, health: 9, routLines: ['MY DICE! MY DICE!', 'YIP! YIP!'], trick: ['watson'], trickLines: TRICK_LINES },
    forage: false,
  }],
  END,
];

const TOLL: Spec[] = [
  ['stage', 'tourney', [{ name: 'bagnaskiz', who: 'bagnaskiz', at: { x: 20.5, y: 16.5 }, behavior: IDLE }], { skinKey: 'zampanoKnight', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'GATHER THE COINS',
    counter: 'COINS',
    pickups: COINS,
    need: 4,
    fight: { foes: ['bagnaskiz'], hp: 1, speed: 1.2, health: 9, routLines: ['YIP! YIP!'], toll: ['bagnaskiz'], tollLines: TOLL_LINES, keepRouted: true },
    forage: false,
  }],
  END,
];

const TWO: Spec[] = [
  ['stage', 'tourney', [
    { name: 'b1', who: 'pilgrim', at: { x: 18.5, y: 21.5 }, behavior: IDLE },
    { name: 'b2', who: 'knight', at: { x: 23.5, y: 20.5 }, behavior: IDLE },
  ], { skinKey: 'zampanoKnight', at: { x: 20.5, y: 25.5 }, face: 'N' }],
];

const KEEP: Spec[] = [
  ...TWO,
  ['walk', { objective: 'SEE THEM OFF', fight: { foes: ['b1', 'b2'], hp: 1, speed: 1.3, health: 2, routLines: ['VENICE!', 'PICARDY!', 'NOT WORTH IT!'], keepRouted: true }, forage: false }],
  END,
];

const SQUIRE: Spec[] = [
  ...TWO,
  ['walk', { objective: 'SEE THEM OFF', fight: { foes: ['b1', 'b2'], hp: 1, speed: 1.3, health: 2, routLines: ['VENICE!', 'PICARDY!', 'NOT WORTH IT!'] }, forage: false }],
  END,
];

const COST: Spec[] = [
  ...TWO,
  ['walk', {
    objective: 'GET BACK TO YOUR QUARTERS THROUGH THE BRAWL',
    goal: { reach: { x: 20.5, y: 12.5 }, label: 'QUARTERS' },
    fight: {
      foes: ['b1', 'b2'],
      rout: 0,
      hp: 2,
      speed: 1.3,
      radius: 3.5,
      leash: 5,
      routLines: ['VENICE!', 'PICARDY!', 'NOT WORTH IT!'],
      swordCost: { grace: -1 },
      swordCostText: 'A SWORD ON A CHRISTIAN, AT ZARA: THE FORBIDDEN THING',
      knockedText: 'UP AGAIN. BARK THEM BACK OR RAISE THE SHIELD AND PUSH THROUGH.',
    },
  }],
  END,
];

const PILOT_CUTOFF: Spec[] = [
  ['stage', 'tourney', [
    { name: 'jack', who: 'jack', at: { x: 23.5, y: 21.5 }, behavior: IDLE },
    { name: 'lad', who: 'pilgrim', at: { x: 19.5, y: 23.5 }, behavior: IDLE },
  ], { skin: 'plain', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'BARK THEM OFF',
    fight: { foes: ['jack', 'lad'], hp: 2, speed: 1.4, health: 7, routLines: ['MAD DOG!', 'ALL RIGHT!'], cutOff: ['jack'], cutOffLines: CUT_OFF_LINES },
  }],
  END,
];

/**
 * Edges (each let a mutation through): on the tourney's last row, standing foes (speed 0) exactly BARK.RADIUS off (4.6
 * - 2.3 is exactly the double 2.3: hit), a hair past it (not), one inside the sword's aim (RANGE + 0.6) but out of its
 * reach (he turns to it), one far.
 */
const EDGE: Spec[] = [
  ['stage', 'tourney', [
    { name: 'a', who: 'pilgrim', at: { x: 2.3, y: 37.5 }, behavior: IDLE },
    { name: 'b', who: 'pilgrim', at: { x: 4.6, y: 35.1 }, behavior: IDLE },
    { name: 'd', who: 'pilgrim', at: { x: 6.5, y: 37.5 }, behavior: IDLE },
    { name: 'c', who: 'pilgrim', at: { x: 8.5, y: 37.5 }, behavior: IDLE },
  ], { skinKey: 'zampanoKnight', at: { x: 4.6, y: 37.5 }, face: 'N' }],
  ['walk', { objective: "AT ARM'S LENGTH", fight: { foes: ['a', 'b', 'd', 'c'], hp: 1, speed: 0, health: 9, routLines: ['A!', 'B!'] }, forage: false }],
  END,
];

/** Two cutting foes at once: the second run reaches him while he is just hit (it goes through him: a miss). */
const CUTOFF_TWO: Spec[] = [
  ['stage', 'tourney', [
    { name: 'jack', who: 'jack', at: { x: 20.5, y: 20.9 }, behavior: IDLE },
    { name: 'jack2', who: 'jack', at: { x: 25.4, y: 25.5 }, behavior: IDLE },
  ], { skin: 'plain', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'TWO OF THEM',
    fight: { foes: ['jack', 'jack2'], hp: 1, speed: 1.5, health: 9, routLines: ['MAD DOG!', 'ALL RIGHT!'], cutOff: ['jack', 'jack2'], cutOffLines: CUT_OFF_LINES },
    forage: false,
  }],
  END,
];

/**
 * Jack cutting across and a slow lad (not knighted, no rout lines: the default's; one heart): the lad barked off, a run
 * stood in to a knockdown (its card: the lane's line), the lad back (no keepRouted: the routed come back), more runs
 * and knockdowns, the lines on past their end.
 */
const CUTOFF_DOWN: Spec[] = [
  ['stage', 'tourney', [
    { name: 'jack', who: 'jack', at: { x: 20.5, y: 21.5 }, behavior: IDLE },
    { name: 'lad', who: 'pilgrim', at: { x: 22, y: 26.5 }, behavior: IDLE },
  ], { skin: 'plain', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'STAND IN THE LANE',
    fight: { foes: ['jack', 'lad'], hp: 1, speed: 0.4, health: 1, cutOff: ['jack'], cutOffLines: CUT_OFF_LINES },
    forage: false,
  }],
  END,
];

/** A knight run down to a knockdown (its card: the lane's line with the shield). */
const CUTOFF_DOWN_KNIGHT: Spec[] = [
  ['stage', 'tourney', [{ name: 'jack', who: 'jack', at: { x: 20.5, y: 21.5 }, behavior: IDLE }], { skinKey: 'zampanoKnight', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', { objective: 'STAND IN THE LANE', fight: { foes: ['jack'], hp: 2, speed: 1.5, health: 1, cutOff: ['jack'], cutOffLines: CUT_OFF_LINES }, forage: false }],
  END,
];

/**
 * The fight's leash (7.9's toll has one): Jack and Bagnaskiz at home, he 3.6 tiles from each home, past the leash (3.2)
 * and within the chase's radius and the toll's range: no run-up, no toll.
 */
const LEASH: Spec[] = [
  ['stage', 'tourney', [
    { name: 'jack', who: 'jack', at: { x: 20.5, y: 21.9 }, behavior: IDLE },
    { name: 'bagnaskiz', who: 'bagnaskiz', at: { x: 17.5, y: 23.5 }, behavior: IDLE },
  ], { skin: 'plain', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'GATHER TWO COINS',
    counter: 'COINS',
    pickups: COINS,
    need: 2,
    fight: { foes: ['jack', 'bagnaskiz'], hp: 1, speed: 1.3, leash: 3.2, cutOff: ['jack'], cutOffLines: CUT_OFF_LINES, toll: ['bagnaskiz'], tollLines: TOLL_LINES },
    forage: false,
  }],
  END,
];

/** The fight's radius (2.8, under FOE.CHASE_RADIUS): Jack at home 3 tiles off, out of it: no run-up. */
const RADIUS: Spec[] = [
  ['stage', 'tourney', [{ name: 'jack', who: 'jack', at: { x: 20.5, y: 22.5 }, behavior: IDLE }], { skin: 'plain', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', { objective: 'OUT OF HIS PATCH', fight: { foes: ['jack'], hp: 1, speed: 1.3, radius: 2.8, cutOff: ['jack'], cutOffLines: CUT_OFF_LINES }, forage: false }],
  END,
];

/**
 * One bully move at a time (a knight, level 4): Jack cutting across and Watson's dirty trick, both standing (speed 0:
 * their runs and trots keep their own speeds); he stays where he is: the trick waits for a run, a run-up for the trick;
 * the run ends mid-squat (its last step, then the stop).
 */
const MIXED_TRICK: Spec[] = [
  ['stage', 'tourney', [
    { name: 'jack', who: 'jack', at: { x: 20.5, y: 22 }, behavior: IDLE },
    { name: 'watson', who: 'watson', at: { x: 17.5, y: 22.5 }, behavior: IDLE },
  ], { skinKey: 'zampanoKnight', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'GATHER THE COINS',
    counter: 'COINS',
    pickups: COINS,
    fight: { foes: ['jack', 'watson'], hp: 2, speed: 0, health: 9, routLines: ['MY DICE! MY DICE!', 'YIP! YIP!'], cutOff: ['jack'], cutOffLines: CUT_OFF_LINES, trick: ['watson'], trickLines: TRICK_LINES },
    forage: false,
  }],
  END,
];

/**
 * The same with Bagnaskiz's toll (not knighted, a quota): Jack out of reach until he steps toward him just before the
 * toll is due; the toll waits for the run; the run ends mid-take (its last step, then the stop).
 */
const MIXED_TOLL: Spec[] = [
  ['stage', 'tourney', [
    { name: 'jack', who: 'jack', at: { x: 20.5, y: 20.5 }, behavior: IDLE },
    { name: 'bagnaskiz', who: 'bagnaskiz', at: { x: 17.5, y: 22.5 }, behavior: IDLE },
  ], { skin: 'plain', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'GATHER THE COINS',
    counter: 'COINS',
    pickups: COINS,
    need: 4,
    fight: { foes: ['jack', 'bagnaskiz'], hp: 2, speed: 0, health: 9, routLines: ['YIP! YIP!'], cutOff: ['jack'], cutOffLines: CUT_OFF_LINES, toll: ['bagnaskiz'], tollLines: TOLL_LINES },
    forage: false,
  }],
  END,
];

/** A toll under way when he meets the quota (the store no longer spare: it closes, he gives up). Not knighted. */
const TOLL_CLOSED: Spec[] = [
  ['stage', 'tourney', [{ name: 'bagnaskiz', who: 'bagnaskiz', at: { x: 20.5, y: 16.5 }, behavior: IDLE }], { skin: 'plain', at: { x: 20.5, y: 25.5 }, face: 'N' }],
  ['walk', {
    objective: 'GATHER TWO COINS',
    counter: 'COINS',
    pickups: COINS,
    need: 2,
    fight: { foes: ['bagnaskiz'], hp: 1, speed: 1.2, health: 9, routLines: ['YIP! YIP!'], toll: ['bagnaskiz'], tollLines: TOLL_LINES },
    forage: false,
  }],
  END,
];

// ------------------------------------------------------------------ the drivers (the scripted runs' inputs)

interface CombatPriv {
  foes: Actor[];
  health: number;
  maxHealth: number;
  routed: number;
  need: number;
  won: boolean;
  guarding: boolean;
  tollsTaken: number;
  swing: number;
  swingAngle: number;
  barkRing: number;
  invuln: number;
  strikeCD: number;
  barkCD: number;
  guardPulse: number;
  trickVoice: number;
  trickLine: { text: string } | null;
  told: Set<string>;
  cutOffLine: number;
  hasTricks: boolean;
  hasTolls: boolean;
  piles: Array<{ at: Point; inside: boolean; e: { depthBias: number } }>;
  markers: { rings: { g: Gfx }; marks: { g: Gfx } };
}

interface WalkPriv {
  w: { collected: number; complete: boolean };
  pickups: Array<{ gx: number; gy: number }>;
  combat: CombatPriv;
}

interface Drive {
  x: number;
  y: number;
  run: boolean;
  guard: boolean;
  press: string[];
}

/** Steers toward targets along findPath's tiles (the autopilot's way, without its noise). */
class Nav {
  private readonly finder = new Autopilot();
  private path: number[] = [];
  private key = '';
  private age = 0;

  steer(scene: StoryScene, target: Point, mag: number, arrive = 0.3): [number, number] | null {
    const p = scene.player;
    const map = scene.world!.map;
    if (Math.hypot(target.x - p.gx, target.y - p.gy) <= arrive) return null;
    const ti = Math.floor(target.x);
    const tj = Math.floor(target.y);
    const key = `${ti},${tj}`;
    if (key !== this.key || --this.age <= 0 || !this.path.length) {
      this.key = key;
      this.age = 20;
      this.path = this.finder.findPath(scene, Math.floor(p.gx), Math.floor(p.gy), ti, tj);
    }
    let wp: Point = target;
    while (this.path.length) {
      const k = this.path[0]!;
      const i = k % map.width;
      const j = (k - i) / map.width;
      const c = { x: i + 0.5, y: j + 0.5 };
      if (Math.hypot(c.x - p.gx, c.y - p.gy) < 0.45 && this.path.length > 1) {
        this.path.shift();
        continue;
      }
      wp = this.path.length === 1 ? target : c;
      break;
    }
    return stick(wp.x - p.gx, wp.y - p.gy, mag);
  }
}

/** A grid direction as the screen stick (the autopilot's `stick`), of magnitude `mag`. */
function stick(dx: number, dy: number, mag: number): [number, number] {
  const sx = dx - dy;
  const sy = (dx + dy) / 2;
  const l = Math.hypot(sx, sy);
  if (l < 1e-6) return [0, 0];
  return [(sx / l) * mag, (sy / l) * mag];
}

const still = (press: string[] = [], guard = false): Drive => ({ x: 0, y: 0, run: false, guard, press });
const go = (v: [number, number] | null, run = false, press: string[] = [], guard = false): Drive => (v ? { x: v[0], y: v[1], run, guard, press } : still(press, guard));
const num = (v: unknown): number => (v as number | undefined) ?? 0;
const at = (a: { gx: number; gy: number }): Point => ({ x: a.gx, y: a.gy });
const dist = (a: { gx: number; gy: number }, b: { gx: number; gy: number }): number => Math.hypot(a.gx - b.gx, a.gy - b.gy);

/** The walk runs (or runs on, resumed after a cut-in). */
function walking(scene: StoryScene): boolean {
  const cur = (scene as unknown as { runner: { current: (Step & { inner?: Step }) | null } }).runner.current;
  if (!cur) return false;
  const inner = cur.constructor.name === 'ResumeStep' ? cur.inner! : cur;
  return inner.constructor.name === 'WalkStep';
}

/** The nearest foe still standing. */
function nearestFoe(c: CombatPriv, p: { gx: number; gy: number }): Actor | null {
  let best: Actor | null = null;
  for (const a of c.foes) if (a.foe && !a.foe.routed && (!best || dist(a, p) < dist(best, p))) best = a;
  return best;
}

/** Where he waits out of a trickster's or a toll-taker's reach until his next move is due. */
const WAIT: Point = { x: 20.5, y: 28.5 };

/** Where he waits between moves: points round the tourney's middle (2.5 tiles off it), clear of the coins. */
const RING: Point[] = Array.from({ length: 8 }, (_, k) => ({ x: 20.5 + Math.round(Math.cos((k * Math.PI) / 4) * 250) / 100, y: 23.5 + Math.round(Math.sin((k * Math.PI) / 4) * 250) / 100 }));

/** Off `a`: nothing while he is `lo` tiles off or more, else a stick to the ring's point farthest from him. */
function keepOff(scene: StoryScene, nav: Nav, a: Actor, lo: number): [number, number] | null {
  const p = scene.player;
  if (dist(a, p) >= lo) return null;
  let best = RING[0]!;
  for (const q of RING) if (Math.hypot(q.x - a.gx, q.y - a.gy) > Math.hypot(best.x - a.gx, best.y - a.gy)) best = q;
  return nav.steer(scene, best, 1, 0.3);
}

type Driver = (k: number, scene: StoryScene, walk: WalkPriv, st: Record<string, unknown>) => Drive;

const DRIVERS: Record<string, () => Driver> = {
  // SWORD and SHIELD pressed (not had: the notices), the switch and the action button; into their blows to a
  // knockdown; then barking whoever comes near.
  bark2: () => {
    const nav = new Nav();
    const table: Record<number, string[]> = { 20: ['strike'], 30: ['guard'], 36: ['strike'], 40: ['switch'], 44: ['action'], 48: ['switch'], 52: ['action'], 56: ['switch'] };
    return (k, scene, walk) => {
      const press = [...(table[k] ?? [])];
      if (!walking(scene)) return still(press);
      const c = walk.combat;
      const p = scene.player;
      const n = nearestFoe(c, p);
      if (!n) return still(press);
      const dd = dist(n, p);
      if (scene.metrics.restarts === 0) return dd > 0.9 ? go(nav.steer(scene, at(n), 1, 0.9), false, press) : still(press);
      if (dd <= 2.0 && c.barkCD <= 0) press.push('bark');
      return dd > 1.6 ? go(nav.steer(scene, at(n), 1, 1.6), false, press) : still(press);
    };
  },
  // Into their blows to a knockdown; then blocks (a tap twice, then held), strikes on the open and now and then on
  // the closed (parried).
  parry: () => {
    const nav = new Nav();
    return (k, scene, walk, st) => {
      if (!walking(scene)) return still();
      const c = walk.combat;
      const p = scene.player;
      const n = nearestFoe(c, p);
      if (!n) return still();
      const dd = dist(n, p);
      if (scene.metrics.restarts === 0) return dd > 1.0 ? go(nav.steer(scene, at(n), 1, 1.0)) : still();
      const swing = c.foes.some((a) => a.foe && !a.foe.routed && a.foe.windup > 0 && dist(a, p) < COMBAT.FOE.REACH + 0.4);
      if (swing) {
        if (num(st.taps) < 2) {
          if (!c.guarding) {
            st.taps = num(st.taps) + 1;
            return still(['guard']);
          }
          return still();
        }
        return still([], true);
      }
      const press: string[] = [];
      if (dd <= 1.35 && c.strikeCD <= 0 && (isOpen(n.foe!) || k % 45 < 2)) press.push('strike');
      return dd > 1.1 ? go(nav.steer(scene, at(n), 1, 1.1), false, press) : still(press);
    };
  },
  // Jack's runs: the first stood in (run down), the second dodged (missed, winded: struck), the third a tap of the
  // shield (kept up while the run comes: blocked, struck), then the shield held; between runs kept off.
  cutoff: () => {
    const nav = new Nav();
    return (_k, scene, walk, st) => {
      if (!walking(scene)) return still();
      const c = walk.combat;
      const p = scene.player;
      const jack = c.foes[0]!;
      const f = jack.foe;
      if (!f || f.routed) return still();
      const r = f.rush!;
      if (r.phase === 'windup' && st.phase !== 'windup') st.runs = num(st.runs) + 1;
      st.phase = r.phase;
      const runs = num(st.runs);
      const dd = dist(jack, p);
      if (r.phase === 'windup' || r.phase === 'run') {
        if (runs === 1) return still();
        if (runs === 2) {
          if (!st.out) {
            const side = laneSide(r.lane, p.gx, p.gy);
            st.out = { x: p.gx + side.x * 2.2, y: p.gy + side.y * 2.2 };
          }
          return go(nav.steer(scene, st.out as Point, 1, 0.1), true);
        }
        if (runs === 3) return r.phase === 'windup' && !c.guarding ? still(['guard']) : still();
        return still([], true);
      }
      st.out = undefined;
      if (runs === 0) return still();
      // One blow per opening (a miss winded, a run broken on the shield).
      if (runs >= 2 && isOpen(f) && st.struck !== runs) {
        const strike = dd <= 1.35 && c.strikeCD <= 0;
        if (strike) st.struck = runs;
        return dd > 1.1 ? go(nav.steer(scene, at(jack), 1, 1.1), true, strike ? ['strike'] : []) : still(strike ? ['strike'] : []);
      }
      return go(keepOff(scene, nav, jack, 3.0));
    };
  },
  // Out of his reach while his next trick is not due (WAIT), near enough when it is; the first left to drop its pile,
  // walked into (yuck); the second stopped by a bark; the third foiled (the store taken first); then barked off and
  // the coins gathered. SWORD and SHIELD pressed (level 4: no notice).
  trick: () => {
    const nav = new Nav();
    return (k, scene, walk, st) => {
      const press = k === 15 ? ['strike'] : k === 16 ? ['guard'] : [];
      if (!walking(scene)) return still(press);
      const c = walk.combat;
      const p = scene.player;
      const wat = c.foes[0]!;
      const f = wat.foe;
      if (f && f.trick!.phase === 'go' && st.phase !== 'go') st.tricks = num(st.tricks) + 1;
      st.phase = f?.trick!.phase;
      const n = num(st.tricks);
      if (!f || f.routed) {
        let best: { gx: number; gy: number } | null = null;
        for (const e of walk.pickups) if (!best || dist(e, p) < dist(best, p)) best = e;
        return best ? go(nav.steer(scene, at(best), 1, 0.05), false, press) : still(press);
      }
      const t = f.trick!;
      const dd = dist(wat, p);
      if (t.phase !== 'ready') {
        if (n === 2) {
          if (dd <= 2.0 && c.barkCD <= 0) press.push('bark');
          return dd > 1.5 ? go(nav.steer(scene, at(wat), 1, 1.5), true, press) : still(press);
        }
        if (n === 3) return go(nav.steer(scene, t.target, 1, 0.05), true, press);
        return still(press);
      }
      if (n === 1 && c.piles.length && !st.yuck) {
        // The drop's line said first; then beside the pile till Watson's blow lands, into it while just hit (no yuck),
        // out, and in again once free with no line up (yuck: his line held by the gap alone).
        const pile = c.piles[0]!.at;
        const side = { x: pile.x + 1.0, y: pile.y };
        const caught = scene.metrics.caught;
        if (st.step === undefined) {
          if (c.trickLine || c.trickVoice > 0) return still(press);
          st.step = 'beside';
          st.caught = caught;
        }
        if (st.step === 'beside') {
          if (caught > num(st.caught)) st.step = 'dive';
          else return go(nav.steer(scene, side, 0.6, 0.05), false, press);
        }
        if (st.step === 'dive') {
          if (Math.hypot(p.gx - pile.x, p.gy - pile.y) < 0.3) st.step = 'out';
          else return go(nav.steer(scene, pile, 1, 0.02), false, press);
        }
        if (st.step === 'out') {
          if (Math.hypot(p.gx - pile.x, p.gy - pile.y) > 0.9 && c.invuln <= 0 && !c.trickLine && c.trickVoice <= 0) st.step = 'in';
          else return go(nav.steer(scene, side, 1, 0.05), false, press);
        }
        if (p.state === 'hurt') st.yuck = 1;
        return go(nav.steer(scene, pile, 0.6, 0.02), false, press);
      }
      if (n >= 3) {
        if (dd <= 2.0 && c.barkCD <= 0) press.push('bark');
        return dd > 1.5 ? go(nav.steer(scene, at(wat), 1, 1.5), false, press) : still(press);
      }
      // (Not for a retry: no spot yet, he tries again at once.)
      if (t.t > COMBAT.TRICK.RETRY) return go(nav.steer(scene, WAIT, 1, 0.3), true, press);
      return go(dd > 4.2 ? nav.steer(scene, at(wat), 0.7, 4.2) : null, false, press);
    };
  },
  // Out of his reach while his next toll is not due (WAIT), near enough when it is; the first stopped by a bark, the
  // second foiled (the store taken first), the third and the fourth let through (taken twice); then struck off and the
  // coins gathered.
  toll: () => {
    const nav = new Nav();
    return (_k, scene, walk, st) => {
      if (!walking(scene)) return still();
      const c = walk.combat;
      const p = scene.player;
      const bag = c.foes[0]!;
      const f = bag.foe;
      if (f && f.toll!.phase === 'go' && st.phase !== 'go') st.tolls = num(st.tolls) + 1;
      st.phase = f?.toll!.phase;
      const n = num(st.tolls);
      if (!f || f.routed) {
        let best: { gx: number; gy: number } | null = null;
        for (const e of walk.pickups) if (!best || dist(e, p) < dist(best, p)) best = e;
        return best ? go(nav.steer(scene, at(best), 1, 0.05)) : still();
      }
      const k = f.toll!;
      const dd = dist(bag, p);
      if (k.phase !== 'ready') {
        if (n === 1) {
          const press = dd <= 2.0 && c.barkCD <= 0 ? ['bark'] : [];
          return dd > 1.5 ? go(nav.steer(scene, at(bag), 1, 1.5), true, press) : still(press);
        }
        if (n === 2) return go(nav.steer(scene, k.target, 1, 0.05), true);
        return still();
      }
      if (n >= 4 && c.tollsTaken >= 2) {
        const press = dd <= 1.35 && c.strikeCD <= 0 ? ['strike'] : [];
        return dd > 1.1 ? go(nav.steer(scene, at(bag), 1, 1.1), false, press) : still(press);
      }
      // (Not for a retry: no store yet, he tries again at once.)
      if (k.t > COMBAT.TOLL.RETRY) return go(nav.steer(scene, WAIT, 1, 0.3), true);
      return go(dd > 4.4 ? nav.steer(scene, at(bag), 0.7, 4.4) : null);
    };
  },
  // A swing at nobody in reach with one in the aim (he turns to it), a bark at the radius's edges, barks pressed while
  // it cools down (refused until it has).
  // (The walk starts at the end of step 1: its first presses are read at step 2.)
  edge: () => (k) => still(k === 2 ? ['strike'] : k === 3 || (k >= 58 && k <= 72) ? ['bark'] : []),
  // Standing still in both lanes.
  hold: () => () => still(),
  // Back to where he started whenever a blow or a run has moved him.
  stay: () => {
    const nav = new Nav();
    const home: Point = { x: 20.5, y: 25.5 };
    return (_k, scene) => (walking(scene) ? go(nav.steer(scene, home, 1, 0.15)) : still());
  },
  // Where he started until step 165, then a step toward Jack (into his reach for a run-up), then there.
  approach: () => {
    const nav = new Nav();
    const home: Point = { x: 20.5, y: 25.5 };
    const near: Point = { x: 20.5, y: 24.9 };
    return (k, scene) => (walking(scene) ? go(nav.steer(scene, k < 165 ? home : near, 1, 0.05)) : still());
  },
  // The lad barked off while nobody has been knocked down; otherwise back where he started (into the next run).
  cutoffDown: () => {
    const nav = new Nav();
    const home: Point = { x: 20.5, y: 25.5 };
    return (_k, scene, walk) => {
      if (!walking(scene)) return still();
      const c = walk.combat;
      const p = scene.player;
      const lad = c.foes[1]!;
      const press = scene.metrics.restarts === 0 && lad.foe && !lad.foe.routed && dist(lad, p) <= 2.0 && c.barkCD <= 0 ? ['bark'] : [];
      return go(nav.steer(scene, home, 1, 0.15), false, press);
    };
  },
  // Out of his reach till his toll is due, near enough when it is; while he goes for his store, the two coins
  // nearest that are not his (the quota met: the store closes).
  tollClosed: () => {
    const nav = new Nav();
    return (_k, scene, walk) => {
      if (!walking(scene)) return still();
      const c = walk.combat;
      const p = scene.player;
      const bag = c.foes[0]!;
      const f = bag.foe!;
      const k = f.toll!;
      const dd = dist(bag, p);
      if (k.phase !== 'ready' && walk.w.collected < 2) {
        let best: { gx: number; gy: number } | null = null;
        for (const e of walk.pickups) {
          if (Math.abs(e.gx - k.target.x) < 1e-6 && Math.abs(e.gy - k.target.y) < 1e-6) continue;
          if (!best || dist(e, p) < dist(best, p)) best = e;
        }
        return best ? go(nav.steer(scene, at(best), 1, 0.05), true) : still();
      }
      if (walk.w.collected >= 2) return still();
      if (k.t > COMBAT.TOLL.RETRY) return go(nav.steer(scene, WAIT, 1, 0.3), true);
      return go(dd > 4.4 ? nav.steer(scene, at(bag), 0.7, 4.4) : null);
    };
  },
  // One routed with the sword; into the other's blows to a knockdown; then the other blocked (held) and struck.
  keep: () => {
    const nav = new Nav();
    return (_k, scene, walk) => {
      if (!walking(scene)) return still();
      const c = walk.combat;
      const p = scene.player;
      const n = nearestFoe(c, p);
      if (!n) return still();
      const dd = dist(n, p);
      if (c.routed === 0 && scene.metrics.restarts === 0) {
        const press = dd <= 1.35 && c.strikeCD <= 0 ? ['strike'] : [];
        return dd > 1.1 ? go(nav.steer(scene, at(n), 1, 1.1), false, press) : still(press);
      }
      if (scene.metrics.restarts === 0) return dd > 1.0 ? go(nav.steer(scene, at(n), 1, 1.0)) : still();
      if (n.foe!.windup > 0 && dd < COMBAT.FOE.REACH + 0.4) return still([], true);
      const press = dd <= 1.35 && c.strikeCD <= 0 ? ['strike'] : [];
      return dd > 1.1 ? go(nav.steer(scene, at(n), 1, 1.1), false, press) : still(press);
    };
  },
  // Up the middle to the quarters, striking whoever comes in reach (each blow landed costs), the shield up when a
  // blow comes; past three blows, straight on.
  cost: () => {
    const nav = new Nav();
    return (_k, scene, walk, st) => {
      if (!walking(scene)) return still();
      const c = walk.combat;
      const p = scene.player;
      const n = nearestFoe(c, p);
      const goal = { x: 20.5, y: 12.5 };
      if (n && num(st.blows) < 3) {
        const dd = dist(n, p);
        if (n.foe!.windup > 0 && dd < COMBAT.FOE.REACH + 0.4) return still([], true);
        if (dd <= 1.35 && c.strikeCD <= 0) {
          st.blows = num(st.blows) + 1;
          return still(['strike']);
        }
        if (dd < 2.5) return go(nav.steer(scene, at(n), 1, 1.1));
      }
      return go(nav.steer(scene, goal, 1, 0.1));
    };
  },
};

// ------------------------------------------------------------------ runs

interface Run {
  name: string;
  level: number;
  seed: number;
  knight: boolean;
  difficulty: 'squire' | 'knight' | 'crusader';
  pilot: { choice: 'first' | 'last' | 'random'; skill: number; seed: number } | null;
  /** The scripted run's driver (null with a pilot). */
  drive: string | null;
  steps: number;
  script: Spec[];
}

const PILOT = { choice: 'first' as const, skill: 0.7, seed: 1 };

const RUNS: Run[] = [
  { name: 'bark2', level: 2, seed: 401, knight: false, difficulty: 'knight', pilot: null, drive: 'bark2', steps: 1180, script: BARK2 },
  { name: 'parry', level: 2, seed: 402, knight: true, difficulty: 'knight', pilot: null, drive: 'parry', steps: 1360, script: PARRY },
  { name: 'cutoff', level: 2, seed: 403, knight: true, difficulty: 'knight', pilot: null, drive: 'cutoff', steps: 800, script: CUTOFF },
  { name: 'trick', level: 4, seed: 404, knight: false, difficulty: 'knight', pilot: null, drive: 'trick', steps: 1500, script: TRICK },
  { name: 'toll', level: 2, seed: 405, knight: true, difficulty: 'knight', pilot: null, drive: 'toll', steps: 2380, script: TOLL },
  { name: 'keep', level: 2, seed: 406, knight: true, difficulty: 'knight', pilot: null, drive: 'keep', steps: 620, script: KEEP },
  { name: 'squire', level: 2, seed: 407, knight: true, difficulty: 'squire', pilot: null, drive: 'keep', steps: 890, script: SQUIRE },
  { name: 'cost', level: 5, seed: 408, knight: true, difficulty: 'knight', pilot: null, drive: 'cost', steps: 250, script: COST },
  { name: 'pilot_parry', level: 2, seed: 409, knight: true, difficulty: 'knight', pilot: PILOT, drive: null, steps: 380, script: PARRY },
  { name: 'pilot_cutoff', level: 2, seed: 410, knight: false, difficulty: 'knight', pilot: PILOT, drive: null, steps: 460, script: PILOT_CUTOFF },
  { name: 'edge', level: 2, seed: 411, knight: true, difficulty: 'knight', pilot: null, drive: 'edge', steps: 100, script: EDGE },
  { name: 'cutoff_two', level: 2, seed: 412, knight: false, difficulty: 'knight', pilot: null, drive: 'hold', steps: 260, script: CUTOFF_TWO },
  { name: 'toll_closed', level: 2, seed: 413, knight: false, difficulty: 'knight', pilot: null, drive: 'tollClosed', steps: 600, script: TOLL_CLOSED },
  { name: 'cutoff_down', level: 2, seed: 414, knight: false, difficulty: 'knight', pilot: null, drive: 'cutoffDown', steps: 1150, script: CUTOFF_DOWN },
  { name: 'cutoff_down_knight', level: 2, seed: 415, knight: true, difficulty: 'knight', pilot: null, drive: 'hold', steps: 260, script: CUTOFF_DOWN_KNIGHT },
  { name: 'leash', level: 2, seed: 416, knight: false, difficulty: 'knight', pilot: null, drive: 'hold', steps: 240, script: LEASH },
  { name: 'radius', level: 2, seed: 417, knight: false, difficulty: 'knight', pilot: null, drive: 'hold', steps: 120, script: RADIUS },
  { name: 'mixed_trick', level: 4, seed: 418, knight: true, difficulty: 'knight', pilot: null, drive: 'stay', steps: 316, script: MIXED_TRICK },
  { name: 'mixed_toll', level: 2, seed: 419, knight: false, difficulty: 'knight', pilot: null, drive: 'approach', steps: 420, script: MIXED_TOLL },
];

/** A PixelText's words (its spans' text joined). */
function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

/** The discrete record's channels, in order. */
const CHANNELS = ['draws', 'kind', 'walk', 'player', 'fight', 'foes', 'faces', 'notices', 'sounds', 'calls', 'card', 'hud', 'metrics', 'meters', 'gfx'];
/** The channels compared within 1e-6. */
const NEAR = ['geo', 'bursts'];

interface ScenePrivate {
  runner: { current: Step | null };
  notices: { items: readonly { words: string }[] };
}

/** A foe's move's timer (0 without one). */
function moveT(f: Foe): number {
  return f.rush?.t ?? f.trick?.t ?? f.toll?.t ?? 0;
}

/** A foe's move's points (lane, spot and target, target and stand), or null without one. */
function moveGeo(f: Foe | null): number[] | null {
  if (!f) return null;
  const r: Rush | undefined = f.rush;
  if (r) return [r.lane.from.x, r.lane.from.y, r.lane.to.x, r.lane.to.y];
  const k: Trick | undefined = f.trick;
  if (k) return [k.spot.x, k.spot.y, k.target.x, k.target.y];
  const t: Toll | undefined = f.toll;
  if (t) return [t.target.x, t.target.y, t.stand.x, t.stand.y];
  return null;
}

function run(c: Run): Fixture[] {
  const game = sv().game;
  const errors: string[] = [];
  const errorWas = console.error;
  console.error = (...args: unknown[]) => {
    errors.push(args.map(String).join(' '));
  };
  const difficultyWas = game.difficulty;
  game.difficulty = c.difficulty;
  try {
    return runCounted(c, game, errors);
  } finally {
    console.error = errorWas;
    game.difficulty = difficultyWas;
  }
}

function runCounted(c: Run, game: Game, errors: string[]): Fixture[] {
  return counted(c.seed, (draws) => {
    const sounds: string[] = [];
    const audio = game.audio;
    const playWas = audio.play;
    audio.play = ((name: string, opts?: unknown) => {
      sounds.push(name);
      return (playWas as (n: string, o?: unknown) => unknown).call(audio, name, opts);
    }) as typeof audio.play;
    const state = newCampaign();
    if (c.knight) state.abilities.push('knight');
    const fired: string[] = [];
    const walks: Step[] = [];
    const sub: SubLevelDef = { id: 'T.1', title: 'Test scene', happens: 'A TEST.', source: 'ADAPTATION', script: () => c.script.map((s) => build(s, walks)) };
    const chapter = {
      number: c.level, title: 'Test level', intro: 'A TEST.', cast: 'NOBODY', theme: 'study', music: 'medieval', subLevels: [sub],
      professor: { text: 'A TEST.' }, raiders: [],
    } as unknown as ChapterDef;
    const hooks: StoryHooks = { onFinished: () => fired.push('finished'), onMenu: () => fired.push('menu') };
    const scene = new StoryScene(game, state, chapter, sub, hooks);
    scene.resize(W, H);
    const calls: unknown[] = [];
    const sayWas = scene.say.bind(scene);
    scene.say = (text: string, p: Point, color: string = C.white) => {
      calls.push(['say', text, color]);
      sayWas(text, p, color);
    };
    const noticeWas = scene.notice.bind(scene);
    scene.notice = (text: string, color: string = C.yellow, delay = 0) => {
      calls.push(['notice', text, color, d(delay)]);
      noticeWas(text, color, delay);
    };
    // The particles' bursts of the step: where (a blow, a block, a yuck) and how many.
    const bursts: unknown[] = [];
    const burstWas = scene.particles.burst.bind(scene.particles);
    scene.particles.burst = ((x: number, y: number, o: { count: number }) => {
      bursts.push([d(x), d(y), o.count]);
      (burstWas as (x: number, y: number, o: unknown) => void)(x, y, o);
    }) as typeof scene.particles.burst;
    const pilot = c.pilot ? new Autopilot({ choice: c.pilot.choice, skill: c.pilot.skill, ending: 'knight', seed: c.pilot.seed }) : null;
    game.input.clearPending();
    game.input.override = null;
    scene.pilot = pilot;
    const priv = scene as unknown as ScenePrivate;
    const channels: Record<string, unknown[]> = Object.fromEntries([...CHANNELS, ...NEAR].map((n) => [n, []]));
    const last: Record<string, string> = {};
    const counts: unknown[] = [];
    const cont: number[] = [];
    const moves: number[] = [];
    const runs: unknown[] = [];
    const guards: unknown[] = [];
    const presses: unknown[] = [];
    const snaps: unknown[] = [];
    let lastCount = -1;
    let lastRun: boolean | null = null;
    let lastGuard: boolean | null = null;
    const record = (k: number): void => {
      const cur = priv.runner.current;
      const wk = walks[0] as unknown as WalkPriv;
      const cb = wk.combat;
      const world = scene.world;
      const pl = world ? world.player : null;
      const mode = (scene.hud as unknown as { mode: { label: string; value: number; color: number } | null }).mode;
      const drawn = walking(scene);
      const m = scene.metrics;
      const row: Record<string, unknown> = {
        draws: draws(),
        kind: cur ? cur.constructor.name : null,
        walk: [wk.w.collected, wk.w.complete, wk.pickups.length],
        player: pl ? [pl.state, pl.animator.anim, pl.facing, pl.guarding] : null,
        fight: [d(cb.health), d(cb.maxHealth), cb.routed, cb.need, cb.won, cb.guarding, cb.tollsTaken, cb.cutOffLine, cb.hasTricks, cb.hasTolls,
          [...cb.told], cb.trickLine ? cb.trickLine.text : null, cb.piles.map((q) => [q.inside, d(q.e.depthBias)])],
        foes: cb.foes.map((a) => {
          const f = a.foe;
          return [a.label, a.hostile, a.behavior.kind, a.sprite.tint, a.animator ? a.animator.anim : null, a.animator ? d(a.animator.speed) : null,
            f ? [d(f.hp), d(f.maxHp), d(f.windupTime), f.routed, f.rush ? [f.rush.phase, f.rush.landed] : null, f.trick ? [f.trick.phase, f.trick.left] : null,
              f.toll ? [f.toll.phase] : null] : null];
        }),
        notices: priv.notices.items.map((n) => n.words),
        sounds: sounds.splice(0),
        calls: calls.splice(0),
        card: [(scene.cards as unknown as { root: { visible: boolean } }).root.visible, enc((scene.cards as unknown as { shown: Record<string, unknown> | null }).shown)],
        hud: [textOf((scene.hud as unknown as { objective: unknown }).objective), mode ? [mode.label, d(mode.value), mode.color] : null],
        metrics: [m.restarts, m.caught],
        meters: enc(scene.state.meters),
        gfx: drawn ? [shaped(cb.markers.rings.g).length, shaped(cb.markers.marks.g).length] : null,
        geo: [...cb.foes.map((a) => moveGeo(a.foe)), cb.swingAngle].map((v) => enc(v)),
        faces: cb.foes.map((a) => dirFromGridVector(a.facing.x, a.facing.y)),
        bursts: bursts.splice(0),
      };
      for (const n of [...CHANNELS, ...NEAR]) {
        const text = JSON.stringify(row[n]);
        if (text === last[n]) continue;
        last[n] = text;
        channels[n]!.push([k, row[n]]);
      }
      if (drawn && k % SNAP === 0) snaps.push([k, gfxOf(cb.markers.rings.g), gfxOf(cb.markers.marks.g)]);
      const cam = world ? [world.camera.x, world.camera.y, world.camera.shakeX] : [];
      const values = [pl ? pl.gx : 0, pl ? pl.gy : 0, ...cam, cb.swing, cb.barkRing, cb.invuln, cb.strikeCD, cb.barkCD, cb.guardPulse, cb.trickVoice,
        ...cb.foes.flatMap((a) => (a.foe ? [a.gx, a.gy, a.foe.stun, a.foe.cooldown, a.foe.windup, moveT(a.foe)] : [a.gx, a.gy, 0, 0, 0, 0])),
        ...cb.piles.flatMap((q) => [q.at.x, q.at.y]),
        ...(drawn ? [gfxSum(cb.markers.rings.g), gfxSum(cb.markers.marks.g)] : [])];
      if (values.length !== lastCount) {
        counts.push([k, values.length]);
        lastCount = values.length;
      }
      cont.push(...values);
    };
    scene.enter();
    if (walks.length !== 1) throw new Error(`fight dump: ${c.name}: ${walks.length} walks`);
    record(0);
    const driver = c.drive ? DRIVERS[c.drive]!() : null;
    const st: Record<string, unknown> = {};
    for (let k = 1; k <= c.steps; k++) {
      if (driver) {
        const dv = driver(k, scene, walks[0] as unknown as WalkPriv, st);
        game.input.override = { x: dv.x, y: dv.y, run: dv.run, guard: dv.guard };
        moves.push(dv.x, dv.y);
        if (dv.run !== lastRun) {
          runs.push([k, dv.run]);
          lastRun = dv.run;
        }
        if (dv.guard !== lastGuard) {
          guards.push([k, dv.guard]);
          lastGuard = dv.guard;
        }
        for (const a of dv.press) {
          presses.push([k, a]);
          game.input.trigger(a as 'action');
        }
      }
      game.input.update(DT);
      scene.update(DT);
      scene.render(1, DT);
      record(k);
    }
    // What a scene's exit does first (StoryScene.exit: `runner.stop()`): the step running stops (a walk: Combat.stop,
    // the squats and takes under way ended, the piles cleared, the foes disarmed), recorded as step STEPS + 1.
    (scene as unknown as { runner: { stop(): void } }).runner.stop();
    record(c.steps + 1);
    const out = {
      level: c.level,
      seed: c.seed,
      knight: c.knight,
      difficulty: c.difficulty,
      pilot: c.pilot ? enc(c.pilot) : null,
      bank: environmentArtBank(),
      steps: c.steps,
      script: enc(c.script),
      runs,
      guards,
      presses,
      channels,
      near: NEAR,
      snaps,
      counts,
      fired,
      errors: [...errors],
    };
    scene.exit();
    audio.play = playWas;
    game.input.clearPending();
    game.input.override = null;
    if (errors.length) throw new Error(`fight dump: ${c.name}: the TS logged ${errors.join(' | ')}`);
    const layout = { moves: moves.length, values: cont.length };
    return [fixture(AREA, `run_${c.name}`, SRC, out), binary(AREA, `run_${c.name}_cont`, SRC, layout, [...moves, ...cont])];
  });
}

// ------------------------------------------------------------------ the markers alone

type MarkOp = [string, string, ...unknown[]];

const DIRS: Dir8[] = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];

function markerOps(): MarkOp[] {
  const ops: MarkOp[] = [];
  const lane = (fx: number, fy: number, tx: number, ty: number): Lane => ({ from: { x: fx, y: fy }, to: { x: tx, y: ty } });
  // Lanes: long and short, empty, nearly empty, the fill below 0, between, past 1, running; a lane whose length leaves
  // a chevron exactly at its end's margin.
  for (const [l, k, running] of [
    [lane(3.5, 4.5, 9.25, 7.5), 0, false], [lane(3.5, 4.5, 9.25, 7.5), 0.37, false], [lane(3.5, 4.5, 9.25, 7.5), 1, true],
    [lane(-2.5, 6.5, -6.5, 1.25), -0.5, false], [lane(-2.5, 6.5, -6.5, 1.25), 1.7, true], [lane(1, 1, 1, 1), 0.5, false],
    [lane(1, 1, 1.0005, 1), 0.5, true], [lane(0, 0, 3.3, 0), 0.6, false], [lane(10.5, 2.5, 10.5, 4.5), 0.999, false],
    // A chevron exactly at the end's margin (4.3 - 0.3 is 4), one exactly at the fill's end (4 x 0.5 is 2).
    [lane(0, 0, 4.3, 0), 0.25, false], [lane(0, 0, 4, 0), 0.5, false],
  ] as Array<[Lane, number, boolean]>) {
    ops.push(['rings', 'clear']);
    ops.push(['rings', 'lane', l, k, running]);
  }
  ops.push(['rings', 'clear']);
  for (const [s, k] of [[{ x: 12, y: -40 }, 0], [{ x: -36.5, y: 88.25 }, 0.5], [{ x: 0, y: 0 }, 1]] as Array<[Point, number]>) {
    ops.push(['rings', 'trick', s, k]);
    ops.push(['rings', 'windup', s, k]);
    ops.push(['rings', 'stun', s]);
    ops.push(['rings', 'pile', s]);
  }
  ops.push(['rings', 'clear']);
  // Tolls: no feet, feet far (a tether), feet too near for a dot (n = 1), exactly 6 px (n = 2), negative places.
  for (const [s, feet, k] of [
    [{ x: 40, y: 60 }, null, 0], [{ x: 40, y: 60 }, { x: 8.5, y: 77.5 }, 0.25], [{ x: -40.5, y: -12 }, { x: -43, y: -13 }, 0.9],
    [{ x: 10, y: 10 }, { x: 16, y: 10 }, 1], [{ x: -7.5, y: 3.5 }, { x: 25.5, y: -30.5 }, 0],
  ] as Array<[Point, Point | null, number]>) {
    ops.push(['rings', 'toll', s, feet, k]);
  }
  ops.push(['rings', 'clear']);
  // The marks: sword arcs over the swing's life, bark rings, shields round the compass (a drop), pips.
  for (const [ps, angle, swing] of [
    [{ x: 0, y: 0 }, 0, 1], [{ x: 30.5, y: -12 }, 2.5, 0.75], [{ x: -16, y: 40 }, -1.9, 0.4], [{ x: 8, y: 8 }, 3.14159, 0.05], [{ x: 8, y: 8 }, 1, 0],
  ] as Array<[Point, number, number]>) {
    ops.push(['marks', 'clear']);
    ops.push(['marks', 'arc', ps, angle, swing]);
  }
  for (const [ps, ring] of [[{ x: 0, y: 0 }, 1], [{ x: -20.5, y: 14 }, 0.6], [{ x: 3, y: -3 }, 0.01]] as Array<[Point, number]>) ops.push(['marks', 'bark', ps, ring]);
  ops.push(['marks', 'clear']);
  DIRS.forEach((f, k) => {
    ops.push(['marks', 'shield', { gx: 4.5 + k * 0.25, gy: 9.25 - k * 0.5, facing: f }, k === 3 ? 7.5 : k === 6 ? -3 : 0]);
    if (k % 3 === 2) ops.push(['marks', 'clear']);
  });
  ops.push(['marks', 'shield', { gx: -3.5, gy: 2.5, facing: 'S' }, null]);
  ops.push(['marks', 'clear']);
  for (const [s, hp, maxHp, top] of [
    [{ x: 0, y: 0 }, 2, 2, 32], [{ x: 10.5, y: -20 }, 1.5, 2, 60], [{ x: -33, y: 50 }, 0, 3, 10], [{ x: 7, y: 7 }, 0.5, 2.5, null],
    [{ x: -2.5, y: 2.5 }, 1, 1, -8], [{ x: 5, y: 5 }, 3, 3, 31.5],
  ] as Array<[Point, number, number, number | null]>) {
    ops.push(['marks', 'pips', s, hp, maxHp, top]);
  }
  ops.push(['marks', 'clear']);
  return ops;
}

function markers(): Fixture {
  const rings = new FoeRings();
  const marks = new FightMarks();
  const gOf = (x: FoeRings | FightMarks): Gfx => (x as unknown as { g: Gfx }).g;
  const ops = markerOps();
  const states: unknown[] = [];
  for (const op of ops) {
    const [target, method, ...a] = op;
    if (target === 'rings') {
      const r = rings;
      if (method === 'clear') r.clear();
      else if (method === 'lane') r.drawLane(a[0] as Lane, a[1] as number, a[2] as boolean);
      else if (method === 'trick') r.drawTrick(a[0] as Point, a[1] as number);
      else if (method === 'windup') r.drawWindup(a[0] as Point, a[1] as number);
      else if (method === 'stun') r.drawStun(a[0] as Point);
      else if (method === 'pile') r.drawPile(a[0] as Point);
      else if (method === 'toll') r.drawToll(a[0] as Point, a[1] as Point | null, a[2] as number);
      else throw new Error(`fight dump: rings.${method}`);
      states.push(gfxOf(gOf(r)));
    } else {
      const g = marks;
      if (method === 'clear') g.clear();
      else if (method === 'arc') g.drawSwordArc(a[0] as Point, a[1] as number, a[2] as number);
      else if (method === 'bark') g.drawBarkRing(a[0] as Point, a[1] as number);
      else if (method === 'shield') {
        if (a[1] === null) g.drawShield(a[0] as { gx: number; gy: number; facing: Dir8 });
        else g.drawShield(a[0] as { gx: number; gy: number; facing: Dir8 }, a[1] as number);
      } else if (method === 'pips') {
        const f = newFoe(a[2] as number);
        f.hp = a[1] as number;
        if (a[3] === null) g.drawPips(a[0] as Point, f);
        else g.drawPips(a[0] as Point, f, a[3] as number);
      } else throw new Error(`fight dump: marks.${method}`);
      states.push(gfxOf(gOf(g)));
    }
  }
  rings.destroy();
  marks.destroy();
  return fixture(AREA, 'markers', 'src/entities/markers/combatMarkers.ts', { ops: enc(ops), states });
}

export async function dump(): Promise<Fixture[]> {
  const keys = ['zampano', 'zampanoKnight', 'jack', 'pilgrim', 'knight', 'watson', 'bagnaskiz'] as CharacterKey[];
  await ensureCharacters(keys);
  return [markers(), ...RUNS.flatMap(run)];
}
