/**
 * The actors' fixtures (godot/src/entities/actor.gd; godot/tests/unit/test_actor.gd), computed in the harness's
 * Chromium with the real src/entities/actor.ts on the booted game (its textures registered, the story's stages parsed
 * as story/engine/stage.ts parses them).
 *
 * - `traces` (.json + .bin) and `traces_discrete`: CASES, one scripted run of an Actor each, every behaviour kind
 *   (idle, patrol, chase, flee, follow with and without a trail, wander, flail, goto, fly), the special figures
 *   (falcon, fortune, stag), knockback and the red flash, a foe's stagger and swing (a CombatRules.Foe set by hand: no
 *   fight before phase 08), a mounted man and a mounted dog (mount, the saddle, the rider's mask, dismount), emotes,
 *   playAction, endAction, a sped-up action, sitting after 3 s still; the wanderers of tests/wanderActor.test.ts and the
 *   followers of tests/followTrail.test.ts among them. Each case runs in `seeded(seed, ...)` (Math.random the
 *   harness's stream, counted: `draws`): the actor is made (`new Actor(name, who, x, y)`, then `setBehavior`), then
 *   `steps` steps of 1/60 s as the story steps it: the events of the step (`events`: [step, op, ...args]) applied
 *   first, then `savePrev()` (World.beginStep), the player (a plain Entity) moved along its path (straight at `speed`
 *   tiles/s to each point in turn, landing on it, as tests/followTrail.test.ts moves him), `actor.step(1/60, map,
 *   player)`, `actor.sync(1)` (World.render). Per step the .bin holds FIELDS (doubles; NaN for a point that is null)
 *   and `traces_discrete` one line: anim|dir|frame|arrived|patrolIndex|trail length|action locks|emoteAnim|mounted|
 *   steed frame (-1 on foot)|steed faces right|sprite x|sprite y|mask y ("" with no mask)|tint|sprite scale x|special
 *   frame (-1: an animated character)|position x|position y|draws|foot shadow visible|cull box x,y,w,h (booleans as
 *   0/1, frame: animationFrame(definition, time) of the animator, the special frame: the f of the special figure's
 *   texture `<figure>_<f>`).
 *   A behaviour is written with its points as {x, y} and a follower's `target` as "player" (the player itself).
 */
import { CITY_SPOTS } from '../../../src/content/maps/cityPlan';
import { STORY_MAPS } from '../../../src/content/maps/storyMaps';
import { textures } from '../../../src/core/assets';
import { animationDuration, animationFrame } from '../../../src/core/assets/animationTiming';
import { CHARACTERS, SPRITES, spriteName, type AnimName } from '../../../src/core/assets/manifest';
import type { Dir8 } from '../../../src/core/math/projection';
import { Actor, type Behavior, type Who } from '../../../src/entities/actor';
import { Entity } from '../../../src/entities/entity';
import type { SteedScheme } from '../../../src/entities/steed';
import type { Foe } from '../../../src/systems/combat';
import { parseAsciiMap } from '../../../src/systems/world/level';
import { GameMap } from '../../../src/systems/world/map';
import { binary, d, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'actor';
const SRC = 'src/entities/actor.ts, src/entities/steed.ts, src/entities/entity.ts';
const DT = 1 / 60;

/** A behaviour as the fixture writes it: points as {x, y}, a follower's target as "player". */
type Beh = Record<string, unknown>;

type Ev =
  | [number, 'behavior', Beh]
  | [number, 'behaviorSpeed', number]
  | [number, 'knock', number, number]
  | [number, 'flash', number | null]
  | [number, 'emote', 'bark' | 'hurt', number | null]
  | [number, 'playAction', AnimName, number | null]
  | [number, 'endAction']
  | [number, 'mount', SteedScheme]
  | [number, 'dismount']
  | [number, 'face', Dir8]
  | [number, 'faceToward', number, number]
  | [number, 'speedScale', number]
  | [number, 'animSpeed', number]
  | [number, 'actionRate', AnimName, number]
  | [number, 'foe', number, number, number, boolean]
  | [number, 'noFoe']
  | [number, 'teleport', number, number];

interface Case {
  name: string;
  map: 'city' | 'zara';
  seed: number;
  who: Who;
  at: [number, number];
  behavior: Beh;
  player: { at: [number, number]; path: [number, number][]; speed: number };
  events: Ev[];
  steps: number;
}

const p = (x: number, y: number) => ({ x, y });
const P1 = CITY_SPOTS.oath.p1;
const P2 = CITY_SPOTS.oath.p2;
const GATE_PATH: [number, number][] = [[46.5, 49.5], [44.5, 49.5], [42.5, 49.5], [40.6, 47.6]];

const CASES: Case[] = [
  {
    // A dog standing: turned to him as he goes round it, then NE, a bark, sitting after 3 s, a face() and faceToward.
    name: 'idle', map: 'city', seed: 11, who: 'jack', at: [56, 57], behavior: { kind: 'idle', face: 'player' },
    player: { at: [59, 57], path: [[56, 54.5], [53, 57], [56, 58.4], [59, 57]], speed: 2 },
    events: [[120, 'behavior', { kind: 'idle', face: 'NE' }], [200, 'behavior', { kind: 'idle' }], [210, 'face', 'SW'],
      [330, 'emote', 'bark', null], [380, 'faceToward', 60, 50], [381, 'faceToward', 56.0001, 57]],
    steps: 440,
  },
  {
    // Round a square in the open, pausing (and looking about) at each corner; then without `pause` (0.8 s).
    name: 'patrol', map: 'city', seed: 12, who: 'watson', at: [52, 50.2],
    behavior: { kind: 'patrol', points: [p(52, 50), p(58, 50), p(58, 51), p(52, 51)], speed: 2, pause: 0.5 },
    player: { at: [60, 57], path: [], speed: 0 },
    events: [[330, 'behavior', { kind: 'patrol', points: [p(55, 50.5), p(57, 50.5)], speed: 1.5 }]],
    steps: 520,
  },
  {
    // Chasing him within its radius and its leash, stopping short; home again when he leaves; then a chase with no
    // home (its own place), no leash, no stopAt.
    name: 'chase', map: 'city', seed: 13, who: 'jack', at: [56, 57],
    behavior: { kind: 'chase', speed: 2.5, radius: 4, home: p(56, 57), leash: 5, stopAt: 0.5 },
    player: { at: [63, 57], path: [[58, 57.2], [57, 56.6], [65, 57], [58.5, 57.5]], speed: 3 },
    events: [[330, 'behavior', { kind: 'chase', speed: 2, radius: 3 }]],
    steps: 480,
  },
  {
    // The cat flees him into a corner of the square (fleeDirection's draws, every 0.2 s); a bark it has no clip for.
    name: 'flee', map: 'city', seed: 14, who: 'cat', at: [47, 50], behavior: { kind: 'flee', speed: 3, radius: 3 },
    player: { at: [52, 50], path: [[47.6, 50.4], [46.2, 49.6], [50, 50.8]], speed: 1.6 },
    events: [[60, 'emote', 'bark', null]],
    steps: 360,
  },
  {
    // tests/followTrail.test.ts: up the Sphorakion street and in at Niketas's gate; the woman walks his trail.
    name: 'follow_trail', map: 'city', seed: 15, who: 'householdWoman', at: [47.2, 57.5],
    behavior: { kind: 'follow', target: 'player', distance: 1, speed: 3, side: 0.5, trail: true },
    player: { at: [46.5, 56.5], path: GATE_PATH, speed: 4 },
    events: [],
    steps: 620,
  },
  {
    // The same without the trail: pressed against the wall.
    name: 'follow_straight', map: 'city', seed: 16, who: 'householdWoman', at: [47.2, 57.5],
    behavior: { kind: 'follow', target: 'player', distance: 1, speed: 3, side: 0.5, trail: false },
    player: { at: [46.5, 56.5], path: GATE_PATH, speed: 4 },
    events: [],
    steps: 360,
  },
  {
    // Along the Mese, a dog falling in beside him (no target given: the player), running to catch up.
    name: 'follow', map: 'city', seed: 17, who: 'jack', at: [59.5, 40.2],
    behavior: { kind: 'follow', distance: 1, speed: 3, side: 0.5 },
    player: { at: [60.5, 40.5], path: [[75.5, 40.5], [70, 41.5]], speed: 4 },
    events: [[200, 'behaviorSpeed', 4.5]],
    steps: 420,
  },
  {
    // tests/wanderActor.test.ts, 7.8: the pilgrim and the knight by the houses at the Sphorakion crossroads.
    name: 'wander_pilgrim', map: 'city', seed: 1, who: 'pilgrim', at: [P1.x, P1.y],
    behavior: { kind: 'wander', center: p(P1.x, P1.y), radius: 1, speed: 0.8 },
    player: { at: [P1.x + 20, P1.y], path: [], speed: 0 },
    events: [],
    steps: 900,
  },
  {
    name: 'wander_knight', map: 'city', seed: 2, who: 'knight', at: [P2.x, P2.y],
    behavior: { kind: 'wander', center: p(P2.x, P2.y), radius: 1, speed: 0.8 },
    player: { at: [P2.x + 20, P2.y], path: [], speed: 0 },
    events: [],
    steps: 900,
  },
  {
    // 5.3's brawlers flailing round (11, 11.5) on Zara, half a tile from a tent.
    name: 'flail_venetian', map: 'zara', seed: 3, who: 'venetian', at: [10.6, 12.4],
    behavior: { kind: 'flail', center: p(11, 11.5), radius: 1.2, speed: 1.4 },
    player: { at: [31, 11.5], path: [], speed: 0 },
    events: [],
    steps: 600,
  },
  {
    name: 'flail_knight', map: 'zara', seed: 4, who: 'knight', at: [11.5, 11.5],
    behavior: { kind: 'flail', center: p(11, 11.5), radius: 1.2, speed: 1.4 },
    player: { at: [31, 11.5], path: [], speed: 0 },
    events: [],
    steps: 600,
  },
  {
    // A man running to a spot, then walking up the street; an action in place; slowed (speedScale); the behaviour's
    // speed changed while it runs (sackRace.ts does).
    name: 'goto', map: 'city', seed: 18, who: 'knight', at: [55.5, 57],
    behavior: { kind: 'goto', to: p(62, 57.2), speed: 3, run: true },
    player: { at: [50, 57], path: [], speed: 0 },
    events: [[150, 'behavior', { kind: 'goto', to: p(55, 50.5), speed: 1.5 }], [260, 'playAction', 'bark', null],
      [320, 'speedScale', 0.5], [340, 'behaviorSpeed', 2.5]],
    steps: 520,
  },
  {
    // The falcon: always just out of reach, circling its area, bobbing.
    name: 'fly', map: 'city', seed: 19, who: 'falcon', at: [58, 50.5],
    behavior: { kind: 'fly', speed: 3, keepAway: 2.5, center: p(58, 50.5), radius: 3 },
    player: { at: [64, 50.5], path: [[57, 50.5], [52, 50.5], [58, 50.6]], speed: 2 },
    events: [],
    steps: 480,
  },
  {
    // The stag going and coming back (mirrored as it faces left), then standing.
    name: 'stag', map: 'city', seed: 20, who: 'stag', at: [52, 57],
    behavior: { kind: 'goto', to: p(60, 57.5), speed: 2 },
    player: { at: [56, 50.5], path: [], speed: 0 },
    events: [[150, 'behavior', { kind: 'goto', to: p(52.2, 56.8), speed: 2.5 }], [300, 'behavior', { kind: 'idle', face: 'player' }]],
    steps: 360,
  },
  {
    name: 'fortune', map: 'city', seed: 21, who: 'fortune', at: [56, 57], behavior: { kind: 'idle', face: 'player' },
    player: { at: [59, 57], path: [[56, 54.5], [53, 57]], speed: 2 },
    events: [[150, 'behavior', { kind: 'idle', face: 'SW' }]],
    steps: 240,
  },
  {
    // Knocked into a wall and flashing red; a foe staggered (it stands), swinging (turned to him), routed (it moves).
    name: 'knock', map: 'city', seed: 22, who: 'jack', at: [55.5, 53.5],
    behavior: { kind: 'goto', to: p(55.5, 57), speed: 1 },
    player: { at: [57, 56], path: [[54.6, 55]], speed: 1 },
    events: [[20, 'knock', -6, 0], [20, 'flash', null], [90, 'knock', 3, 3], [90, 'flash', 0.4],
      [150, 'foe', 3, 0.5, 0, false], [190, 'foe', 3, 0, 0.4, false], [230, 'foe', 0, 0.3, 0, true], [260, 'noFoe'],
      [262, 'behavior', { kind: 'goto', to: p(55.5, 53.5), speed: 1.2 }]],
    steps: 340,
  },
  {
    // A man on a horse: faced by his idle behaviour as he mounts, cantering, turning, a bark in the saddle, standing,
    // off the horse, walking.
    name: 'mounted', map: 'city', seed: 23, who: 'knight', at: [55.5, 57], behavior: { kind: 'idle', face: 'NE' },
    player: { at: [50, 57], path: [], speed: 0 },
    events: [[0, 'mount', 'pierre'], [30, 'behavior', { kind: 'goto', to: p(62, 57.3), speed: 3, run: true }],
      [160, 'behavior', { kind: 'goto', to: p(57, 57), speed: 1.2 }], [260, 'emote', 'bark', 0.5],
      [300, 'behavior', { kind: 'idle' }], [360, 'dismount'], [370, 'behavior', { kind: 'goto', to: p(60, 57), speed: 1 }]],
    steps: 460,
  },
  {
    // A dog on a horse (no mask), facing the player as he mounts... after, a run, off the horse.
    name: 'mounted_dog', map: 'city', seed: 24, who: 'jack', at: [56, 57], behavior: { kind: 'goto', to: p(61, 57), speed: 2.5, run: true },
    player: { at: [50, 57], path: [], speed: 0 },
    events: [[0, 'mount', 'flanders'], [10, 'mount', 'greek'], [150, 'behavior', { kind: 'goto', to: p(57, 57.5), speed: 2 }],
      [240, 'dismount'], [241, 'dismount']],
    steps: 300,
  },
  {
    // tests/sbrimbrulonActor.test.ts: a sped-up squat on a run, an action cut short (endAction), the pee's own clip
    // length, a hurt gesture on the move, a zero-length bark refused, a clip the dog lacks, the tired clip, then sitting.
    name: 'actions', map: 'city', seed: 25, who: 'sbrimbrulon', at: [50, 57],
    behavior: { kind: 'goto', to: p(65, 57), speed: 6, run: true },
    player: { at: [50, 50.5], path: [], speed: 0 },
    events: [[0, 'playAction', 'poop', 0.6], [0, 'actionRate', 'poop', 0.6], [50, 'playAction', 'poop', 1.5], [50, 'animSpeed', 2],
      [60, 'endAction'], [100, 'playAction', 'pee', null], [200, 'emote', 'hurt', null], [230, 'emote', 'bark', 0],
      [231, 'playAction', 'slash', null], [240, 'behavior', { kind: 'idle' }], [260, 'playAction', 'tired', 0.5],
      [300, 'flash', null]],
    steps: 560,
  },
];

/** FIELDS, in the .bin's order per step. */
const FIELDS = ['gx', 'gy', 'z', 'facingX', 'facingY', 'time', 'knockX', 'knockY', 'hitFlash', 'pauseLeft', 'wanderHeld',
  'think', 'fleeDirX', 'fleeDirY', 'trailLook', 'emoteLeft', 'idleSeconds', 'animTime', 'animSpeed', 'wanderTargetX',
  'wanderTargetY', 'trailViaX', 'trailViaY'];

/** Actor's private members the fixture reads (at run time: the dump only reads them). */
interface ActorPrivate {
  knockX: number;
  knockY: number;
  hitFlash: number;
  patrolIndex: number;
  pauseLeft: number;
  wanderTarget: { x: number; y: number } | null;
  wanderHeld: number;
  think: number;
  fleeDir: { x: number; y: number };
  trail: { x: number; y: number }[];
  trailVia: { x: number; y: number } | null;
  trailLook: number;
  time: number;
  special: string | null;
  emoteLeft: number;
  emoteAnim: string;
  actionLocksMovement: boolean;
  idleSeconds: number;
  footShadow: { visible: boolean };
  steed: { frame: number; facingRight: boolean } | null;
  riderMask: { position: { y: number } } | null;
}

class Plain extends Entity {}

function stage(key: 'city' | 'zara'): GameMap {
  const def = STORY_MAPS[key];
  return new GameMap(parseAsciiMap(def.rows, { base: def.base, requireExit: false }));
}

function behavior(b: Beh, player: Entity): Behavior {
  const out: Record<string, unknown> = { ...b };
  if (b.target === 'player') out.target = player;
  return out as unknown as Behavior;
}

function apply(a: Actor, ev: Ev, player: Entity): void {
  switch (ev[1]) {
    case 'behavior': a.setBehavior(behavior(ev[2], player)); break;
    case 'behaviorSpeed': (a.behavior as { speed: number }).speed = ev[2]; break;
    case 'knock': a.knock(ev[2], ev[3]); break;
    case 'flash': if (ev[2] === null) a.flash(); else a.flash(ev[2]); break;
    case 'emote': if (ev[3] === null) a.emote(ev[2]); else a.emote(ev[2], ev[3]); break;
    case 'playAction': a.playAction(ev[2], ev[3] ?? undefined); break;
    case 'endAction': a.endAction(); break;
    case 'mount': a.mount(ev[2]); break;
    case 'dismount': a.dismount(); break;
    case 'face': a.face(ev[2]); break;
    case 'faceToward': a.faceToward(ev[2], ev[3]); break;
    case 'speedScale': a.speedScale = ev[2]; break;
    case 'animSpeed': a.animator!.speed = ev[2]; break;
    // The band's squat (ambush.ts) and combat.ts: the clip's length fitted to the action's time.
    case 'actionRate': a.animator!.speed = animationDuration(CHARACTERS[a.animator!.key].anims[ev[2]]!) / ev[3]; break;
    case 'foe': {
      const f: Foe = { hp: ev[2], maxHp: 3, stun: ev[3], cooldown: 0, windup: ev[4], windupTime: 0.5, routed: ev[5] };
      a.foe = f;
      break;
    }
    case 'noFoe': a.foe = null; break;
    case 'teleport': a.setPosition(ev[2], ev[3]); break;
  }
}

/** The f of a special figure's texture `<figure>_<f>` (-1 for an animated character). */
function specialFrame(a: Actor): number {
  const s = (a as unknown as ActorPrivate).special;
  if (!s) return -1;
  for (let f = 0; f < SPRITES[s as 'falcon'].variants; f++) if (textures.get(spriteName(s as 'falcon', f)) === a.sprite.texture) return f;
  throw new Error(`actor.dump: ${s}'s texture is none of its frames`);
}

function run(c: Case): { values: number[]; lines: string[] } {
  const values: number[] = [];
  const lines: string[] = [];
  const b = (x: boolean) => (x ? '1' : '0');
  seeded(c.seed, () => {
    const stream = Math.random;
    let draws = 0;
    Math.random = () => {
      draws++;
      return stream();
    };
    const map = stage(c.map);
    const player = new Plain();
    player.setPosition(c.player.at[0], c.player.at[1]);
    const a = new Actor(c.name, c.who, c.at[0], c.at[1]);
    a.setBehavior(behavior(c.behavior, player));
    const priv = a as unknown as ActorPrivate;
    let leg = 0;
    for (let k = 0; k < c.steps; k++) {
      for (const ev of c.events) if (ev[0] === k) apply(a, ev, player);
      a.savePrev();
      player.savePrev();
      const to = c.player.path[leg];
      if (to) {
        const dx = to[0] - player.gx;
        const dy = to[1] - player.gy;
        const dd = Math.hypot(dx, dy);
        const s = c.player.speed * DT;
        if (dd <= s) {
          player.gx = to[0];
          player.gy = to[1];
          leg++;
        } else {
          player.gx += (dx / dd) * s;
          player.gy += (dy / dd) * s;
        }
      }
      a.step(DT, map, player);
      a.sync(1);
      const wt = priv.wanderTarget;
      const tv = priv.trailVia;
      values.push(a.gx, a.gy, a.z, a.facing.x, a.facing.y, priv.time, priv.knockX, priv.knockY, priv.hitFlash,
        priv.pauseLeft, priv.wanderHeld, priv.think, priv.fleeDir.x, priv.fleeDir.y, priv.trailLook, priv.emoteLeft,
        priv.idleSeconds, a.animator ? a.animator.time : 0, a.animator ? a.animator.speed : 0, wt ? wt.x : NaN,
        wt ? wt.y : NaN, tv ? tv.x : NaN, tv ? tv.y : NaN);
      const an = a.animator;
      const steed = priv.steed;
      const mask = priv.riderMask;
      const box = a.cullBox;
      lines.push([
        an ? an.anim : '', an ? an.dir : '', an ? animationFrame(an.definition, an.time) : -1, b(a.arrived), priv.patrolIndex,
        priv.trail.length, b(priv.actionLocksMovement), priv.emoteAnim, b(a.mounted), steed ? steed.frame : -1,
        b(steed ? steed.facingRight : false), a.sprite.position.x, a.sprite.position.y, mask ? mask.position.y : '',
        a.sprite.tint, a.sprite.scale.x, specialFrame(a), a.position.x, a.position.y, draws, b(priv.footShadow.visible),
        `${box.x},${box.y},${box.w},${box.h}`,
      ].join('|'));
    }
    a.destroy();
    player.destroy();
  });
  return { values, lines };
}

function traces(): Fixture[] {
  const values: number[] = [];
  const lines: string[] = [];
  for (const c of CASES) {
    const r = run(c);
    if (r.lines.length !== c.steps) throw new Error(`actor.dump: ${c.name} took ${r.lines.length} steps`);
    values.push(...r.values);
    lines.push(...r.lines);
  }
  const layout = { dt: d(DT), fields: FIELDS, cases: CASES.map((c) => enc(c)) };
  return [binary(AREA, 'traces', SRC, layout, values), fixture(AREA, 'traces_discrete', SRC, lines)];
}

export function dump(): Fixture[] {
  return [...traces()];
}
