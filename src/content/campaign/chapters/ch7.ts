import { STORY } from '../../../config';
import { gridToScreen } from '../../../core/math/projection';
import type { CharacterKey } from '../../../core/assets/manifest';
import type { Point } from '../../../entities/actor';
import type { PropEntity } from '../../../entities/prop';
import { carry, dropCarried } from '../../../story/steps/carry';
import { BridgeGame, TugGame, mini } from '../../../story/minigames';
import { ask, prof, say } from '../../../story/steps/dialogue';
import { branch, call, fx } from '../../../story/steps/control';
import { card } from '../../../story/steps/card';
import { sound } from '../../../story/steps/effects';
import { stage } from '../../../story/steps/stage';
import type { StoryScene } from '../../../story/engine/storyScene';
import { bandSpot, bandWalk, placeThing, playInstrument } from '../../../story/band';
import type { BandThing } from '../../../story/bandThing';
import { walk } from '../../../story/walk/walkStep';
import { SackRace, type SackRaceDef } from '../../../story/walk/sackRace';
import { C } from '../../../ui/widgets/retro';
import { canLeaveDream, dreamShortfall, spend } from '../../../systems/campaign/rules';
import type { Step } from '../../../story/engine/step';
import { CITY_SPOTS } from '../../maps/cityPlan';
import { CHAPTER_TITLES } from '../titles';
import type { ChapterDef } from '../types';
import { errand, TOLL_LINES, type ErrandDef, type ErrandThing } from './errand';
import { EMPEROR_AT_THE_TREATS, JACK_AT_THE_TREATS, WATSON_AT_THE_TREATS } from './raiders';
import { callSpeed, drawRein, herdPull, lineCheck, nerveStep, outOfStep, type ChargeCall } from '../../../systems/story/charge';
import { followLeader, inSightNear, lullWalk, placeObject, sounder, walkableNear } from './helpers';

/** The city's places that come back changed (7.4 → 7.9). */
const COLUMN = '5';
const HERCULES = '1';
/** Niketas's gate: in the courtyard's low wall, onto the Sphorakion street (the street at +i). */
const DOORWAY = '9';
/**
 * 7.8: the oath at the Sphorakion crossroads outside Niketas's gate, where his street meets the
 * lane to the Embolos; 7.9: the lamp in the street there the morning after (cityPlan.ts: everyone
 * within 5 of the player's gx - gy, so the narrowest view shows them all; tests/cityPlan.test.ts
 * checks where they stand and the straight lines they walk).
 */
const OATH_STREET = CITY_SPOTS.oath;
const LAMP_STREET = CITY_SPOTS.lamp;
/** 7.5: how far the woman he leads is from him (tiles). */
const womanAway = (ctx: StoryScene): number => {
  const w = ctx.actor('woman');
  return Math.hypot(w.gx - ctx.player.gx, w.gy - ctx.player.gy);
};
/** 7.5: where she comes out of the smoke beside him at the gate (the street side, '9' looks west). */
const WOMAN_BESIDE: readonly Point[] = [{ x: 1.1, y: 0 }, { x: 1, y: -0.8 }, { x: 1, y: 0.8 }, { x: 0.2, y: -1.1 }, { x: 0.2, y: 1.1 }];
/**
 * 7.5: where the Doge stands to speak, from wherever the last chest left Zampanò: up the screen a
 * little to his left (where he has always stood), else up a little to his right, to his left, to
 * his right, below him, further up (inSightNear: where he fits and the city gate or a house does
 * not hide him).
 */
export const DOGE_BESIDE: readonly Point[] = [
  { x: -1.2, y: -0.8 },
  { x: -0.8, y: -1.2 },
  { x: -1, y: 1 },
  { x: 1, y: -1 },
  { x: 0.9, y: 0.9 },
  { x: -1.6, y: -1.6 },
];
/** 7.6: the throne room's door at the foot of the carpet ('S'), crossed in and out with the envoys. */
const PALACE_DOOR = { style: 'palace', orientation: 'NE' } as const;

/**
 * Level 7 — Constantinople, June 1203 to May 1204: splendor, entry, conquest. Six phases: the
 * approach and reciprocal astonishment; the July 1203 action (the Doge's banner, Pierre's walk);
 * the restored city, open to visit; unpaid promises and fire; the coup and the April 1204
 * assaults (Aleaume's breach); the sack and the unequal distribution. Clari's wonder and
 * complaint meet Niketas Choniates's account of the same streets (docs/STORY.md, chapter 7).
 */
/** The shadows the dream sends at him while it holds him (the end of 7.9), one set per trial. */
const HOLD_TRIALS: ReadonlyArray<{ foes: Array<{ name: string; who: CharacterKey }>; lines: string[] }> = [
  { foes: [{ name: 'h1', who: 'jack' }, { name: 'h2', who: 'knight' }, { name: 'h3', who: 'knight' }], lines: ['GO ON, WAKE UP THEN!', 'HE STAYED!', 'NOT WORTH IT!'] },
  { foes: [{ name: 'h1', who: 'bagnaskizEmperor' }, { name: 'h2', who: 'varangian' }, { name: 'h3', who: 'varangian' }], lines: ['THE LITTLE ONE STANDS!', 'ENOUGH!', 'LET HIM GO HOME!'] },
  { foes: [{ name: 'h1', who: 'watson' }, { name: 'h2', who: 'jack' }, { name: 'h3', who: 'knight' }], lines: ['OOPS, MAN!', 'ALL RIGHT! ALL RIGHT!', 'MAD DOG!'] },
];

/**
 * The end of the dream (7.9): he cannot wake below STORY.SUPERVILLAINED.EXIT. Short of it, the
 * dream holds him: shadows of the band and the emperor come at him (a fight, non-lethal), and each
 * one he stands up to gives TRIAL_GAIN Supervillained, until he has enough to leave (ADAPTATION).
 */
function dreamHold(trial = 0): Step {
  return call((ctx) => {
    if (canLeaveDream(ctx.state)) return;
    const t = HOLD_TRIALS[trial % HOLD_TRIALS.length]!;
    const p = ctx.player;
    const ring = [{ x: 2.6, y: -0.8 }, { x: -2.4, y: 1.4 }, { x: 0.6, y: 2.8 }];
    ctx.insert([
      sound('glitch'),
      card(
        trial === 0 ? 'THE DREAM HOLDS HIM' : 'NOT YET',
        `HE CANNOT WAKE UP YET. SUPERVILLAINED ${ctx.state.meters.supervillained}: ${dreamShortfall(ctx.state)} SHORT OF ${STORY.SUPERVILLAINED.EXIT}. WHAT HE IS AFRAID OF COMES TO MEET HIM. STAND.`,
        { color: '#b070ff', seconds: 3, dim: 0.85, flash: trial === 0 },
      ),
      call((c) => t.foes.forEach((f, k) => c.addActor(f.name, f.who, walkableNear(c, { x: p.gx + ring[k]!.x, y: p.gy + ring[k]!.y }), { kind: 'idle', face: 'player' }))),
      walk({
        objective: 'FACE THEM. DO NOT RUN',
        fight: { foes: t.foes.map((f) => f.name), hp: 2, speed: 1.2, routLines: t.lines },
      }),
      call((c) => {
        for (const f of t.foes) c.removeActor(f.name);
        c.apply({ supervillained: STORY.SUPERVILLAINED.TRIAL_GAIN });
      }),
      dreamHold(trial + 1),
    ]);
  });
}

/**
 * The four small treasures in 7.9's ashes (ADAPTATION; where they are today: docs/STORY.md 7.9):
 * the enamel of the Archangel Michael, a silver paten (the Halberstadt diskos), a reliquary of
 * the True Cross (the Limburg staurotheke) and a bolt of samite.
 */
const PLUNDER_THINGS = [
  { sprite: 'enamel', detail: 'enamelDetail', label: 'AN ENAMEL OF THE ARCHANGEL' },
  { sprite: 'diskos', detail: 'diskosDetail', label: 'A SILVER PATEN' },
  { sprite: 'staurotheke', detail: 'staurothekeDetail', label: 'A RELIQUARY OF THE CROSS' },
  { sprite: 'samite', detail: 'samiteDetail', label: 'A BOLT OF SAMITE' },
] as const satisfies readonly ErrandThing[];

/**
 * 7.9's errand: what the looters left in the burned quarter, Jack among them, and Bagnaskiz
 * under a different crown taking his toll (ADAPTATION). Exported for tests/errand.test.ts.
 */
export const ASHES_ERRAND: ErrandDef = {
  objective: 'GATHER WHAT LIES IN THE ASHES',
  counter: 'FOR THE PILE',
  seed: 79,
  kit: 'horseshoe',
  things: [
    // The city's treasures north of the avenue (the plunder of 1204: Constantinople_1204_Objects.zip,
    // each seen close up when picked up), lamps between the avenue and the abbey's street, a few of
    // both round the south square. Fewer than before the sacks (7.9's race, ASHES_SACKS): the runners
    // are the other half of it. Split by kind, in the same areas and numbers, they lie where the
    // relics lay (errandPickups draws the places one by one from the seed).
    ...PLUNDER_THINGS.map((t, k) => ({ ...t, count: [2, 2, 2, 1][k]!, area: { x: 1, y: 1, w: 50, h: 23 } })),
    // Three of them by the crowned Bagnaskiz's spot (21.5, 34.5): his toll has stores to take.
    { sprite: 'lamp', label: 'A CHURCH LAMP', count: 3, area: { x: 1, y: 24, w: 50, h: 18 }, at: [{ x: 24.5, y: 31.5 }, { x: 18.5, y: 35.5 }, { x: 25.5, y: 37.5 }] },
    { ...PLUNDER_THINGS[3]!, count: 1, area: { x: 22, y: 42, w: 28, h: 9 } },
    { ...PLUNDER_THINGS[1]!, count: 1, area: { x: 22, y: 42, w: 28, h: 9 } },
    { sprite: 'lamp', label: 'A CHURCH LAMP', count: 1, area: { x: 22, y: 42, w: 28, h: 9 } },
  ],
  need: 12,
  foes: [
    { who: 'jack', at: { x: 29.5, y: 31.5 }, cutOff: true },
    { who: 'pilgrim', at: { x: 30.5, y: 13.5 } },
    { who: 'pilgrim', at: { x: 14.5, y: 15.5 } },
    { who: 'venetian', at: { x: 45.5, y: 20.5 } },
    { who: 'crowdA', at: { x: 4.5, y: 30.5 } },
    { who: 'bagnaskizEmperor', at: { x: 21.5, y: 34.5 }, toll: true },
    { who: 'knight', at: { x: 40.5, y: 45.5 } },
  ],
  // Looters, not soldiers: one sword blow or two good barks, and they give up away from their spot.
  fight: {
    hp: 1,
    speed: 1.3,
    radius: 4.5,
    leash: 7,
    health: 7,
    routLines: ['I WAS BRINGING IT IN!', 'IT WAS LYING THERE!', 'ALL RIGHT! ALL RIGHT!', 'NOBODY SAW ME!', 'KEEP YOUR OATH, THEN!'],
    // Crowned, the toll's lines change where the crown shows.
    tollLines: { ...TOLL_LINES, stopped: 'A DIFFERENT CROWN, THEN.', foiled: 'EVERYONE WILL PAY, LATER.' },
  },
};

/**
 * 7.9, the sacks in the burned quarter (story/walk/sackRace.ts): looters run for the ships along
 * the streets, door to quay (the vertical streets at x 8 and 22, the avenues at y 8-9, 24-27 and
 * 40-41, the quay from x 44); the posts where a sack is declared are the pile, before the
 * abbey, and two of the marshal's men on the middle street. ADAPTATION.
 */
export const ASHES_SACKS: SackRaceDef = {
  paths: [
    [{ x: 8.5, y: 2.5 }, { x: 8.5, y: 8.5 }, { x: 44.5, y: 8.5 }],
    [{ x: 22.5, y: 1.5 }, { x: 22.5, y: 9.5 }, { x: 44.5, y: 9.5 }],
    [{ x: 22.5, y: 16.5 }, { x: 22.5, y: 25.5 }, { x: 44.5, y: 25.5 }],
    [{ x: 8.5, y: 33.5 }, { x: 8.5, y: 40.5 }, { x: 44.5, y: 40.5 }],
    [{ x: 8.5, y: 16.5 }, { x: 8.5, y: 26.5 }, { x: 44.5, y: 26.5 }],
    [{ x: 22.5, y: 48.5 }, { x: 22.5, y: 41.5 }, { x: 44.5, y: 41.5 }],
    [{ x: 1.5, y: 24.5 }, { x: 44.5, y: 24.5 }],
    [{ x: 1.5, y: 41.5 }, { x: 44.5, y: 41.5 }],
  ],
  runners: ['pilgrim', 'crowdA', 'knight', 'venetian'],
  lines: ['IT WAS LYING IN THE STREET!', 'I WAS TAKING IT TO THE PILE! THE OTHER PILE!', 'NOBODY MADE ME SWEAR!', 'TAKE IT, THEN! THERE IS MORE!'],
  // Watson runs one, as he dragged the bowl (1.3) and the bucket (4.2).
  special: { run: 3, who: 'watson', line: 'OOPS, MAN.' },
  posts: [
    { at: '0', label: 'THE PILE' },
    { at: { x: 22.5, y: 11.5 }, label: 'A POST', who: 'knight' },
    { at: { x: 22.5, y: 29.5 }, label: 'A POST', who: 'knight' },
  ],
};

export const CH7: ChapterDef = {
  number: 7,
  title: CHAPTER_TITLES[6],
  intro: 'JUNE 1203 TO SPRING 1204. THE CITY FILLS THE SCREEN AND LOOKS BACK. IT WILL TAKE A YEAR, THREE EMPERORS CALLED ALEXIOS, A FIRE AND A HOLE IN A WALL BEFORE THE SMALL KNIGHT IS INSIDE IT. BY THEN IT IS NOT THE SAME CITY.',
  cast: "SBRIMBRULON AS PIERRE D'AMIENS; CONFUSIONE AS ALEAUME; BAGNASKIZ AS THE MARSHAL, AND HIS FACE ON ALEXIOS III AND ALEXIOS V; THE YOUNG ALEXIOS IV; NIKETAS CHONIATES AS HIMSELF; WATSON; JACK; SANTINA AT A WINDOW",
  theme: 'constantinople',
  music: 'level7',
  // The bullies in costume at the treats, in turn (story/walk/forage.ts).
  raiders: [EMPEROR_AT_THE_TREATS, JACK_AT_THE_TREATS, WATSON_AT_THE_TREATS],
  professor: {
    text: 'CLARI SAYS NO HARM WAS DONE TO POOR OR RICH. NIKETAS SAYS NO ONE WAS WITHOUT A SHARE IN THE GRIEF. THEY WERE IN THE SAME CITY ON THE SAME DAYS, YOU UNDERSTAND. ONE OF THEM WAS STANDING IN HIS OWN DOORWAY.',
  },
  subLevels: [
    {
      id: '7.1',
      title: 'Looking both ways',
      happens:
        'THE FLEET COMES IN SIGHT OF THE CITY. THE CREWS LOOK AT IT WITH WONDER, AND EVERY WALL AND ROOF IS FULL OF PEOPLE LOOKING BACK. LOOK AT THE WALLS, THE ROOFS AND THE DOMES. THEN ROW THE YOUNG ALEXIOS ALONG THE WALLS, SO THAT THE CITY CAN SEE ITS PRINCE AND OPEN ITS GATES.',
      source:
        "CLARI 40-41 (DEREMILITARI): THE PEOPLE WATCH FROM THE WALLS AND THE ROOFTOPS, AND THE CREWS LOOK ON THE CITY WITH WONDER; TEN GALLEYS SHOW THE YOUNG MAN AND THE CITY WILL NOT KNOW HIM. VILLEHARDOUIN PP. 35-36: THE SAME SHOWING. NIKETAS CHONIATES APPEARS AS HIMSELF; HIS LINES ARE ORIGINAL.",
      script: () => [
        call((ctx) => {
          // On the Golden Horn's quay, outside the sea wall (the camp's side of the water).
          ctx.setStage('city', { at: CITY_SPOTS.start71 });
          ctx.bleach = -0.6;
        }),
        card('CONSTANTINOPLE', 'THE CITY FILLS THE SCREEN, AND LOOKS BACK', { color: C.yellow, seconds: 2.2 }),
        walk({
          objective: 'LOOK FROM THE CAMP TOWARDS THE DOMES',
          action: 'LOOK',
          pickups: [
            { at: CITY_SPOTS.walls71, kind: 'marvel', label: 'THE GREAT WALLS', text: 'TOWER AFTER TOWER, AS FAR AS THE SEA', effects: { marvel: 'THE GREAT WALLS', sentiment: 3 } },
            { at: CITY_SPOTS.roofs71, kind: 'marvel', label: 'THE CITY OF ROOFS', text: 'EVERY ROOF IS FULL OF PEOPLE STARING BACK', effects: { marvel: 'THE CITY OF ROOFS', sentiment: 3 } },
            { at: '4', kind: 'marvel', label: 'THE GOLDEN DOMES', text: 'THEY SHINE EVEN WHEN THE SUN DOES NOT', effects: { marvel: 'THE GOLDEN DOMES', sentiment: 3 } },
          ],
          onAction: (ctx) => ctx.say('OOOH.', { x: ctx.player.gx, y: ctx.player.gy }, C.yellow),
        }),
        card('NIKETAS CHONIATES', 'AN OFFICIAL OF THE EMPIRE, AND A HISTORIAN. NOBODY FROM THE LAWN: THE DREAM HAS NO FACE TO LEND HIM.', { color: '#c8a0ff', seconds: 3 }),
        say('niketas', 'THE BEGINNING OF JULY, IN THE YEAR 6711 SINCE THE CREATION OF THE WORLD. FROM OUR ROOFS THEY LOOK LIKE A FAIR THAT HAS LOST ITS WAY.'),
        say('niketas', 'THOSE OF THE WEST. LATINS. BARBARIANS WITH SHAVEN CHEEKS, SO THEY ALL LOOK YOUNG. WHO ARE THEY BRINGING US?'),
        say('voice', 'ROW THE YOUNG ALEXIOS ALONG THE WALLS. HIS SUBJECTS WILL RECOGNISE HIM.'),
        mini(
          () =>
            new TugGame({
              objective: 'ROW THE YOUNG ALEXIOS ALONG THE WALLS',
              label: { touch: 'ROW! (TAP)', keys: 'ROW! (SPACE)' },
              lost: 'THE SHOUTS SEND THE BOAT BACK',
              friend: 'prince',
            }),
          { lost: { sentiment: 3 } },
        ),
        say('niketas', 'WHO IS THAT BOY? WE ROMANS HAVE AN EMPEROR.'),
        card('NOBODY KNOWS HIM', 'NO AMOUNT OF ROWING WILL MAKE HIM WELCOME', { color: C.red, seconds: 2.4 }),
        say('zampano', 'THERE WAS A PRINCE, AND NOBODY HAD EVER SEEN HIM.', { remembered: true }),
      ],
    },
    {
      id: '7.2',
      title: "The Doge's banner",
      happens:
        'THE ASSAULT FROM THE SEA. THE OLD, BLIND DOGE HAS HIMSELF PUT ASHORE WITH THE BANNER OF SAINT MARK: FOLLOW IT THROUGH THE LANDING. WHEN THE AXE-BEARING GUARDS COME DOWN FROM THE PARAPET, HOLD YOUR GROUND BESIDE THE BANNER, SHIELD UP, UNTIL THE VENETIANS HAVE THE TOWERS. THEN THERE WILL BE WORD TO CARRY TO THE CAMP ON THE LAND SIDE, AND IT IS NOT GOOD.',
      source:
        "VILLEHARDOUIN PP. 41-45: THE ASSAULT OF 17 JULY; THE DOGE LANDS WITH THE STANDARD OF SAINT MARK ('MORE THAN FORTY PEOPLE TOLD HIM': HE DID NOT SEE IT HIMSELF); THE VENETIANS TAKE TOWERS; ALEXIOS III COMES OUT. CLARI 44 AND 46: HIS ESTIMATE OF THE EMPEROR'S HORSEMEN (A CLAIM); THE VENETIANS FIRE PART OF THE CITY 'AS LARGE AS THE CITY OF ARRAS'. THE STAND BY THE BANNER AGAINST THE AXE-MEN IS ADAPTATION.",
      script: () => {
        let banner: PropEntity | null = null;
        return [
          call((ctx) => {
            ctx.setStage('field', { at: 'S' });
            ctx.addActor('doge', 'doge', { x: ctx.marker('S').x - 0.6, y: ctx.marker('S').y - 1 }, { kind: 'idle', face: 'N' });
            banner = placeObject(ctx, 'banner', { x: ctx.marker('S').x - 0.3, y: ctx.marker('S').y - 1.1 });
          }),
          card('17 JULY 1203', 'THE SEA WALLS', { color: C.orange, seconds: 1.8 }),
          say('doge', 'I AM OLD AND BLIND. GIVE ME THE BANNER OF SAINT MARK AND PUT ME ASHORE.'),
          followLeader({
            objective: "FOLLOW THE DOGE'S BANNER THROUGH THE LANDING",
            leader: 'doge',
            path: ['3', { x: 8.5, y: 12.5 }, '1'],
            speed: 1.9,
            onReach: (ctx, k) => {
              if (k !== 1) return;
              ['8', '9', '7'].forEach((m, n) => ctx.addActor(`v${n}`, 'varangian', m, { kind: 'idle', face: 'S' }));
              ctx.notice('THE AXE-BEARING BARBARIANS, DANES AND ENGLISH, AT THE PARAPET', C.red);
            },
            onUpdate: (ctx) => {
              const d = ctx.actor('doge');
              banner?.setPosition(d.gx + 0.3, d.gy - 0.1);
            },
          }),
          call((ctx) => {
            // (They appeared at the parapet during the landing; a skipped landing still has them.)
            ['8', '9', '7'].forEach((m, n) => {
              const a = ctx.actors.get(`v${n}`) ?? ctx.addActor(`v${n}`, 'varangian', m, { kind: 'idle', face: 'S' });
              a.setBehavior({ kind: 'idle', face: 'player' });
            });
          }),
          card('THE AXES COME DOWN', 'THE GUARDS LEAVE THE PARAPET. STAND BY THE BANNER, SHIELD UP, UNTIL THE VENETIANS HOLD THE TOWERS.', { color: C.red, seconds: 2.6 }),
          walk({
            objective: 'HOLD YOUR GROUND BY THE BANNER',
            survive: 18,
            fight: {
              foes: ['v0', 'v1', 'v2'],
              rout: 0,
              hp: 3,
              speed: 1.2,
              radius: 6,
              leash: 9,
              parry: true,
              routLines: ['BACK TO THE WALL!', 'TO THE EMPEROR!', 'THE TOWERS ARE LOST!'],
              knockedText: 'UP AGAIN. THE RING UNDER AN AXE-MAN FILLS: SHIELD UP.',
            },
          }),
          call((ctx) => {
            for (const n of ['v0', 'v1', 'v2']) ctx.actor(n).setBehavior({ kind: 'goto', to: { x: ctx.actor(n).gx, y: 3.5 }, speed: 1.6 });
          }),
          card('THE TOWERS', 'THE VENETIANS TAKE TOWERS ALONG THE SEA WALL. THE AXE-MEN FALL BACK.', { color: C.orange, seconds: 2.2 }),
          say('marshal', "(LATER, IN THE MARSHAL'S BOOK) I DID NOT SEE THE BANNER ON THE TOWER MYSELF. MORE THAN FORTY PEOPLE TOLD ME."),
          say('doge', 'GO. TELL THE CAMP ON THE LAND SIDE. WHAT COMES OUT OF THAT GATE IS NOT SMALL.'),
          carry('WORD FOR THE CAMP'),
          walk({ objective: 'CARRY WORD TO THE LANDWARD CAMP', goal: { reach: '2', label: 'LANDWARD CAMP', landmark: { style: 'camp', orientation: 'NE' } } }),
          dropCarried(),
          card('A MUCH LARGER FORCE', 'HAS COME OUT TO MEET THEM. CLARI WILL SAY A HUNDRED THOUSAND HORSEMEN.', { color: C.red, seconds: 2.4 }),
          say('zampano', 'THERE WAS A BANNER, AND A BLIND MAN WAS CARRYING IT.', { remembered: true }),
        ];
      },
    },
    {
      id: '7.3',
      title: 'Stay beside Pierre',
      happens:
        "THE EMPEROR ALEXIOS III RIDES OUT AT LAST, WITH BAGNASKIZ'S FACE, AND THE BATTALIONS RIDE TO MEET HIM: ZAMPANO ON A HORSE AMONG THEM, AT PIERRE'S SHOULDER. THE COUNT OF FLANDERS HAS THE VANGUARD. RIDE LEVEL WITH PIERRE AT THE PACE HE CALLS: HOLD, AT A WALK, AT FULL SPEED, HALT. WHATEVER THE OTHER HORSES DO, WHOEVER COMES TO FETCH HIM BACK, STAY BESIDE PIERRE. HIGH ON THE WALLS A WOMAN IS WATCHING, AND THE WIND TAKES MOST OF WHAT SHE SAYS.",
      source:
        "CLARI 47-48 (DEREMILITARI): TWO COMMANDERS TO EACH BATTALION, AND WHAT THEY COMMANDED WAS DONE; 'NOR WAS THERE A HORSE THAT WAS NOT COVERED WITH EMBLAZONED TRAPPINGS'; SERJEANTS OF FOOT 'AT THE TAILS OF THE HORSES'; THE BATTALIONS 'SO WELL RANGED AND CLOSE PRESSED THAT THERE WAS NONE SO RASH AS TO DARE RIDE BEFORE ANOTHER'; FLANDERS, WHO HAD THE VANGUARD, RIDES FIRST, THEN TURNS BACK TO THE PALISADES OF THE CAMP AND SENDS MESSENGERS; SAINT-POL AND PETER WILL NOT 'TURN BACK ONE STEP'; 'RIDE YE FORWARD IN GOD'S NAME, AT FULL SPEED!' (BARBERO READS THE SAME ORDER 'AT A WALK': A KEPT DISAGREEMENT, AND THE DREAM RIDES BOTH); THE LADIES AT THE WINDOWS (47); FLANDERS, SHAMED BY HIS OWN KNIGHTS, PRICKS HIS HORSE AND OVERTAKES THEM; THE GREAT CANAL BETWEEN THEM AND THE EMPEROR, WHO GOES BACK INTO CONSTANTINOPLE (48). CLARI 45: GROOMS AND COOKS WITH 'COPPER POTS AND WITH PESTLES'. VILLEHARDOUIN PP. 43-44: ALEXIOS III COMES OUT, THEN RETURNS TO THE CITY. ZAMPANO IN THE SADDLE, THE PULL OF THE HERD, PIERRE'S CALLS AS A RIDE, JACK AS AN ENVOY, THE EMPEROR'S WORDS, THE WINDOW AND SANTINA'S FACE ARE ADAPTATION. THE COOK'S POT SET DOWN AFTER THE RIDE (THE ONE-DOG BAND) IS ADAPTATION.",
      script: () => {
        const R = STORY.CHARGE;
        // The charge's state: rebuilt with the script, so RESTART SCENE starts it again.
        let started = false;
        let nerve = 1;
        let warnT = 0;
        let order: ChargeCall = 'walk';
        let sinceCall = 0;
        let leg: 'out' | 'hold' | 'walk' | 'gallop' | 'halt' = 'out';
        let legT = 0;
        let halted = 0;
        let fl: 'out' | 'back' | 'home' | 'spur' | 'level' = 'out';
        let envoys: 'waiting' | 'coming' | 'spoken' | 'gone' = 'waiting';
        let spokenT = 0;
        let tauntT = 0;
        let windowT = 1.5;
        let windowLine = -1;
        let bothBooks = false;
        const WINDOW_LINES = ['(...THE WIND TAKES HER WORDS...)', '(...SOMETHING ABOUT A RED BALL...)', '(...THE WIND TAKES HER WORDS...)', '(...NOTHING MEANS ANYTHING...)'];
        const CALL_LABEL: Record<ChargeCall, string> = { walk: 'AT A WALK', hold: 'HOLD', gallop: 'AT FULL SPEED', halt: 'HALT' };
        // The One-Dog Band after the ride: the cook's campaign pot (set down by `cook1`) and the
        // walk on to the canal bank, clear of wherever the ride halted.
        const POT_GOAL = { x: 11.5, y: 12.5 };
        let potAt = { x: 0, y: 0 };
        let pot: BandThing | null = null;
        const klang = bandSpot({
          id: 'campaign-pot',
          at: () => potAt,
          hint: 'A POT WITH A DENT IN IT',
          thing: () => pot,
          play: (ctx) => {
            ctx.player.startAction('sniff', 0.6);
            pot?.strike();
            playInstrument(ctx, 'campaign-pot');
            ctx.say('KLANG.', potAt, '#b8b8c8');
          },
        });
        const BATTALION = ['flanders', 'f1', 'f2'] as const;
        const ENVOYS = ['e1', 'e2'] as const;
        const LEVEL_DX = [-2.8, 3.2, 4.4];
        /** Zampano's place: this far across from Pierre, on his right. */
        const MY_DX = 1.6;
        /** Pierre's line: one tile left of the hillock's marker, all the way up the plain. */
        const lineX = (ctx: StoryScene) => ctx.marker('1').x - 1;
        /** The way they ride: from the start toward the hillock. */
        const wayOf = (ctx: StoryScene): Point => {
          const s0 = ctx.marker('S');
          const g = ctx.marker('1');
          const l = Math.hypot(g.x - s0.x, g.y - s0.y) || 1;
          return { x: (g.x - s0.x) / l, y: (g.y - s0.y) / l };
        };
        const hillock = (ctx: StoryScene): Point => ({ x: lineX(ctx), y: ctx.marker('1').y + 1 });
        const shout = (ctx: StoryScene, next: ChargeCall, line: string) => {
          order = next;
          sinceCall = 0;
          const sb = ctx.actor('sbrim');
          ctx.say(line, { x: sb.gx, y: sb.gy }, C.yellow);
          ctx.game.audio.play('bark', { volume: 0.5, rate: 0.8 });
        };
        /** Beside Pierre, his horse level with Pierre's (the broken line's way back). */
        const rejoin = (ctx: StoryScene) => {
          const sb = ctx.actor('sbrim');
          ctx.player.setPosition(sb.gx + MY_DX, sb.gy);
          ctx.world!.snapCamera();
          nerve = 1;
          sinceCall = 0;
          halted = 0;
          ctx.metrics.restarts++;
        };
        /** Keeps a rider level with Pierre, `dx` tiles across his line, a little faster than he goes. */
        const keepLevel = (ctx: StoryScene, name: string, dx: number, speed: number) => {
          const sb = ctx.actor('sbrim');
          const a = ctx.actor(name);
          const to = { x: sb.gx + dx, y: sb.gy };
          if (Math.hypot(to.x - a.gx, to.y - a.gy) < 0.15) a.setBehavior({ kind: 'idle', face: 'NE' });
          else a.setBehavior({ kind: 'goto', to, speed, run: speed > R.WALK });
        };
        return [
          call((ctx) => {
            ctx.setStage('plain');
            const x = lineX(ctx);
            const s0 = ctx.marker('S');
            ctx.player.mount('zampano');
            // The emperor's side, beyond the great canal: Bagnaskiz in the saddle, his riders, the axe-men.
            ctx.addActor('emperor', 'bagnaskizEmperor', '9', { kind: 'idle', face: 'SW' });
            ctx.actor('emperor').mount('greek');
            [
              ['g1', { x: 7.5, y: 7.5 }],
              ['g2', { x: 15.5, y: 7.5 }],
              ['g3', { x: 11.5, y: 8.5 }],
            ].forEach(([name, at]) => {
              // His riders: the Varangian guard in the saddle (the city's own face, the bread
              // seller of the cast's `greek`, stays in the streets: 7.9).
              ctx.addActor(name as string, 'varangian', at as Point, { kind: 'idle', face: 'SW' });
              ctx.actor(name as string).mount('greek');
            });
            ctx.addActor('v1', 'varangian', '8', { kind: 'idle', face: 'S' });
            ctx.addActor('v2', 'varangian', '7', { kind: 'idle', face: 'S' });
            ctx.addActor('window', 'santina', '0', { kind: 'idle', face: 'SW' });
            // Our line: Pierre, Saint-Pol at his other side; Flanders's battalion ahead of them, with
            // the vanguard; his envoys at the camp; the cooks on foot behind.
            ctx.addActor('sbrim', 'sbrimbrulonKnight', { x, y: s0.y }, { kind: 'idle', face: 'NE' });
            ctx.actor('sbrim').mount('pierre');
            ctx.addActor('stpol', 'knight', { x: x - 1.4, y: s0.y }, { kind: 'idle', face: 'NE' });
            ctx.actor('stpol').mount('stpol');
            ctx.addActor('flanders', 'knight', { x: x + 1, y: s0.y - 4 }, { kind: 'idle', face: 'NE' });
            ctx.addActor('f1', 'knight', { x, y: s0.y - 5 }, { kind: 'idle', face: 'NE' });
            ctx.addActor('f2', 'knight', { x: x + 2, y: s0.y - 5 }, { kind: 'idle', face: 'NE' });
            const camp = ctx.marker('2');
            ctx.addActor('e1', 'knight', { x: camp.x - 1, y: camp.y }, { kind: 'idle', face: 'NE' });
            // The second envoy has Jack's face: the bully as the herd (ADAPTATION).
            ctx.addActor('e2', 'jackKnight', { x: camp.x + 1, y: camp.y }, { kind: 'idle', face: 'NE' });
            for (const n of [...BATTALION, ...ENVOYS]) ctx.actor(n).mount('flanders');
            ctx.addActor('cook1', 'cook', { x: x - 0.6, y: s0.y + 2.2 }, { kind: 'idle', face: 'NE' });
            ctx.addActor('cook2', 'cook', { x: x + 1.8, y: s0.y + 2.6 }, { kind: 'idle', face: 'NE' });
          }),
          card('A FAMILIAR FACE', 'BAGNASKIZ, AS THE EMPEROR ALEXIOS III, THE UNCLE ON THE THRONE', { color: '#c070f0', seconds: 2.2 }),
          say('emperor', 'I RIDE OUT. ALL OF YOU. AT THEM.'),
          card('EVERY HORSE IN ITS HOUSINGS', 'TWO COMMANDERS TO EACH BATTALION. WHAT THEY CALL, ALL DO.', { color: C.yellow, seconds: 2.4 }),
          say('sbrimbrulon', 'IN GOD\'S NAME, STAY AT MY SHOULDER, LITTLE ONE. RIDE WHEN I RIDE, STOP WHEN I STOP. NOBODY RIDES BEFORE ANOTHER.'),
          say('knight', 'FLANDERS HAS THE VANGUARD! HE RIDES FIRST!'),
          walk({
            objective: 'RIDE LEVEL WITH PIERRE, AT HIS CALL',
            speed: R.MOUNT,
            // On horseback: no treats on the plain, none he could eat (story/walk/forage.ts).
            forage: false,
            pilot: (ctx) => {
              const sb = ctx.actor('sbrim');
              return { target: { x: sb.gx + MY_DX, y: sb.gy }, hold: true, run: order === 'gallop' };
            },
            onUpdate: (ctx, w, dt) => {
              const p = ctx.player;
              const sb = ctx.actor('sbrim');
              const x = lineX(ctx);
              const camp = ctx.marker('2');
              const way = wayOf(ctx);
              if (!started) {
                started = true;
                ctx.actor('sbrim').setBehavior({ kind: 'goto', to: { x, y: ctx.marker('4').y }, speed: R.WALK });
                BATTALION.forEach((n, k) => ctx.actor(n).setBehavior({ kind: 'goto', to: { x: x + k - 0.5, y: ctx.marker('3').y }, speed: R.FLANDERS, run: true }));
                ctx.actor('cook1').setBehavior({ kind: 'follow', target: sb, distance: 2.6, speed: 2.4, side: -0.8 });
                ctx.actor('cook2').setBehavior({ kind: 'follow', target: sb, distance: 3, speed: 2.4, side: 1.6 });
              }
              sinceCall += dt;
              legT += dt;

              // The Count of Flanders: out with the vanguard, back to the camp, then round again.
              const fa = ctx.actor('flanders');
              if (fl === 'out' && fa.arrived) {
                fl = 'back';
                ctx.say("LORD, NOT SO FAR FROM THE HOST! BACK TO THE CAMP!", { x: fa.gx, y: fa.gy }, '#e8c040');
                BATTALION.forEach((n, k) => ctx.actor(n).setBehavior({ kind: 'goto', to: { x: x + 4.5 + k * 0.8, y: sb.gy - 0.5 }, speed: R.FLANDERS, run: true }));
                ctx.notice('THE COUNT OF FLANDERS TURNS BACK! HIS HORSES STREAM PAST', C.orange);
                leg = 'hold';
                legT = 0;
                ctx.actor('sbrim').setBehavior({ kind: 'idle', face: 'NE' });
                shout(ctx, 'hold', 'HOLD! WE DO NOT TURN BACK!');
              } else if (fl === 'back') {
                BATTALION.forEach((n, k) => {
                  const a = ctx.actor(n);
                  if (a.arrived && a.behavior.kind === 'goto' && a.behavior.to.y < camp.y - 1) a.setBehavior({ kind: 'goto', to: { x: camp.x + k - 1, y: camp.y }, speed: R.FLANDERS, run: true });
                });
                if (BATTALION.every((n) => ctx.actor(n).arrived && Math.abs(ctx.actor(n).gy - camp.y) < 0.6)) fl = 'home';
              }

              // His envoys ride up while they hold, ask them to turn back, and are answered.
              if (fl === 'home' && envoys === 'waiting') {
                envoys = 'coming';
                ENVOYS.forEach((n, k) => ctx.actor(n).setBehavior({ kind: 'goto', to: { x: sb.gx + MY_DX + 2 + k, y: sb.gy + 0.6 + k * 0.6 }, speed: R.FLANDERS, run: true }));
              } else if (envoys === 'coming' && ctx.actor('e1').arrived) {
                envoys = 'spoken';
                spokenT = 0;
                const e = ctx.actor('e1');
                ctx.say('TURN BACK, FOR GOD\'S SAKE! DO NOT SHAME HIM!', { x: e.gx, y: e.gy }, '#e8c040');
                ctx.say('WE WILL NOT TURN BACK ONE STEP.', { x: sb.gx, y: sb.gy }, C.yellow);
              } else if (envoys === 'spoken') {
                // Jack has his say once the envoy's line is gone (they stand side by side).
                const was = spokenT;
                spokenT += dt;
                if (was < 1.2 && spokenT >= 1.2) {
                  const j = ctx.actor('e2');
                  ctx.say("EVERYONE'S GOING BACK, LITTLE KNIGHT. LAST ONE HOME IS PIERRE'S LAPDOG!", { x: j.gx, y: j.gy }, '#ff8a3a');
                  tauntT = R.TAUNT_TIME;
                }
                if (spokenT > 2.6) {
                  envoys = 'gone';
                  ENVOYS.forEach((n, k) => ctx.actor(n).setBehavior({ kind: 'goto', to: { x: camp.x + k * 2 - 1, y: camp.y }, speed: R.FLANDERS, run: true }));
                }
              }

              // Pierre's legs: hold, then on at a walk, then at full speed, then halt on the hillock.
              if (leg === 'hold' && envoys === 'gone' && legT >= R.HOLD) {
                leg = 'walk';
                legT = 0;
                sb.setBehavior({ kind: 'goto', to: { x, y: ctx.marker('3').y }, speed: R.WALK });
                shout(ctx, 'walk', "RIDE ON, IN GOD'S NAME! AT A WALK!");
                ctx.notice('THE GROOMS AND COOKS COME TOO, WITH POTS AND PESTLES', C.yellow, 1.2);
              } else if (leg === 'walk' && sb.arrived) {
                leg = 'gallop';
                legT = 0;
                shout(ctx, 'gallop', 'AT FULL SPEED!');
                ctx.say('LORD GOD, KEEP THEM TODAY, AND ALL THEIR COMPANY!', camp, '#f0d8a0');
                if (!bothBooks) {
                  bothBooks = true;
                  ctx.notice('ONE BOOK SAYS AT A WALK, ANOTHER AT FULL SPEED. THE DREAM RIDES BOTH', '#c8a0ff', 0.6);
                }
              }
              if (leg === 'gallop') {
                const h = hillock(ctx);
                const left = Math.hypot(h.x - sb.gx, h.y - sb.gy);
                if (left < 0.15) {
                  leg = 'halt';
                  legT = 0;
                  sb.setBehavior({ kind: 'idle', face: 'NE' });
                  shout(ctx, 'halt', 'HALT! HERE, ON THE HILLOCK.');
                  ctx.notice('THE GREAT CANAL LIES BETWEEN THEM AND THE EMPEROR', C.cyan, 0.8);
                  ctx.say('TURN BACK, SIGNOR VILLANO. YOUR COUNT DID.', ctx.marker('9'), '#c070f0');
                } else sb.setBehavior({ kind: 'goto', to: h, speed: R.GALLOP * drawRein(left, R.DRAW, R.FLOOR), run: true });
              }

              // Saint-Pol keeps his place; Flanders, shamed by his own knights, comes round.
              const sbSpeed = callSpeed(order, R.WALK, R.GALLOP);
              keepLevel(ctx, 'stpol', -1.4, sbSpeed * 1.3 + 0.4);
              if (leg === 'walk' && fl === 'home' && legT > 3) {
                fl = 'spur';
                ctx.notice('SHAMED BY HIS OWN KNIGHTS, FLANDERS SPURS AFTER THEM', C.cyan);
              }
              if (fl === 'spur' || fl === 'level') {
                // Flanders on Saint-Pol's far side, his two knights beyond Zampano: all inside the cleared ride.
                BATTALION.forEach((n, k) => keepLevel(ctx, n, LEVEL_DX[k]!, fl === 'spur' ? R.SPUR : sbSpeed * 1.3 + 0.4));
                if (fl === 'spur' && Math.abs(ctx.actor('flanders').gy - sb.gy) < 1) {
                  fl = 'level';
                  ctx.notice('FLANDERS OVERTAKES THEM AND RIDES BESIDE THEM', C.cyan);
                }
              }

              // His horse wants to go with the herd while Flanders's battalion streams back, and
              // still a little while they hold.
              tauntT = Math.max(0, tauntT - dt);
              const pull = tauntT > 0 ? R.HERD * R.TAUNT_PULL : fl === 'back' ? R.HERD : leg === 'hold' ? R.HERD * 0.5 : 0;
              if (pull > 0) {
                const v = herdPull({ x: p.gx, y: p.gy }, camp, pull, w.time);
                p.pushX += v.x;
                p.pushY += v.y;
              }

              // The line: level with Pierre, his nerve.
              const c = lineCheck({ x: p.gx, y: p.gy }, { x: sb.gx, y: sb.gy }, way, R.BAND, R.SIDE);
              nerve = nerveStep(nerve, c.level, sinceCall, R.REACT, R.GAIN, R.LOSE, dt);
              warnT -= dt;
              const off = sinceCall < R.REACT ? null : outOfStep(c, R.BAND);
              if (off && warnT <= 0) {
                warnT = 2.4;
                ctx.notice(
                  off === 'ahead' ? 'NONE RIDES BEFORE ANOTHER: REIN IN' : off === 'aside' ? 'BACK INTO THE LINE, AT HIS SHOULDER' : leg === 'hold' ? 'HE WANTS TO GO WITH THE HERD: HOLD HIM' : 'YOU DROP BACK: SPUR ON',
                  C.orange,
                );
              }
              ctx.hud.setMode({ label: `NERVE - ${CALL_LABEL[order]}`, value: nerve, color: 0xff7a1f });

              // The window, high on the walls, while they ride up the plain.
              windowT -= dt;
              if (windowT <= 0 && (leg === 'walk' || leg === 'gallop' || leg === 'halt')) {
                windowT = R.WINDOW;
                // Every other gust leaves a scrap: what he did with her ball (1.4) is still with him.
                windowLine = (windowLine + 1) % WINDOW_LINES.length;
                ctx.say(WINDOW_LINES[windowLine]!, ctx.marker('0'), '#c8a0ff');
              }

              if (nerve <= 0) {
                ctx.metrics.nerveBroken++;
                ctx.interrupt([card('OUT OF THE LINE', 'BACK BESIDE PIERRE: RIDE AT HIS CALL', { color: C.red, seconds: 2 }), call(() => rejoin(ctx))]);
                return;
              }
              if (leg === 'halt') {
                halted = c.level ? halted + dt : 0;
                if (halted >= R.HALT) w.complete = true;
              }
            },
          }),
          call((ctx) => {
            ctx.actor('emperor').setBehavior({ kind: 'goto', to: { x: ctx.marker('9').x, y: ctx.marker('9').y - 2 }, speed: 2.2 });
            ctx.actor('v1').setBehavior({ kind: 'goto', to: { x: ctx.marker('8').x, y: ctx.marker('8').y - 2 }, speed: 2 });
            ctx.actor('v2').setBehavior({ kind: 'goto', to: { x: ctx.marker('7').x, y: ctx.marker('7').y - 2 }, speed: 2 });
            for (const n of ['g1', 'g2', 'g3']) {
              const a = ctx.actor(n);
              a.setBehavior({ kind: 'goto', to: { x: a.gx, y: a.gy - 3 }, speed: 2.4 });
            }
            ctx.apply({ supervillained: 15, value: 'Physical courage', flags: { vanguard: true } });
          }),
          card('THE EMPEROR TURNS FOR THE CITY', 'NOBODY STRIKES A BLOW', { color: C.cyan, seconds: 2.4 }),
          say('zampano', 'THERE WERE A LOT OF THEM, AND THEY WERE SHOUTING.'),
          say('sbrimbrulon', 'LET THEM SHOUT. WE WENT ON. AT A WALK, AND THEN NOT AT A WALK.'),
          say('zampano', 'THE LADIES ON THE WALLS THOUGHT WE LOOKED LIKE ANGELS. ESPECIALLY ONE OF US.'),
          say('sbrimbrulon', 'WHO TOLD YOU THAT?'),
          say('zampano', 'I COULD TELL.'),
          // The One-Dog Band: the cooks stop behind the line, and one sets down his pot, dented
          // where the pestle goes (ADAPTATION; never needed: the canal bank ends the walk).
          call((ctx) => {
            const cook = ctx.actor('cook1');
            for (const n of ['cook1', 'cook2']) ctx.actor(n).setBehavior({ kind: 'idle', face: 'player' });
            // Set down in front of the cook, on Zampano's side, where it can be seen.
            const dx = ctx.player.gx - cook.gx;
            const dy = ctx.player.gy - cook.gy;
            const l = Math.hypot(dx, dy) || 1;
            const step = Math.min(1.1, l / 2);
            potAt = walkableNear(ctx, { x: cook.gx + (dx / l) * step, y: cook.gy + (dy / l) * step });
            pot = placeThing(ctx, 'pot', potAt);
          }),
          bandWalk(klang, {
            objective: "LOOK AT THE COOK'S POT, OR RIDE ON TO THE CANAL",
            goal: { reach: POT_GOAL, label: 'THE GREAT CANAL' },
            speed: R.MOUNT,
            forage: false,
          }),
          say('zampano', 'THERE WAS A WINDOW, AND THE WIND TOOK WHAT SHE SAID.', { remembered: true }),
        ];
      },
    },
    {
      id: '7.4',
      title: 'A city to visit',
      happens:
        'THE UNCLE HAS FLED, THE FATHER IS OUT OF PRISON AND THE PRINCE IS CROWNED. FOR A WHILE THERE IS PEACE, AND THE PILGRIMS ARE VISITORS. WALK THE CITY WITH WATSON AND LOOK AT EVERYTHING: A PALACE, A BRONZE GIANT, A COLUMN NOBODY CAN READ, A COURTYARD WITH A LAMP IN IT. REMEMBER THE STREET. HE WILL NEED IT.',
      source:
        "VILLEHARDOUIN PP. 45-48: ALEXIOS III FLEES; ISAAC IS ENTHRONED; THE YOUNG ALEXIUS IS CROWNED (1 AUGUST 1203). CLARI 80 NAMES THE PALACE OF THE LION'S MOUTH; CLARI 92: PILLARS ON WHICH THINGS TO COME WERE 'PORTRAYED AND WRITTEN', READABLE ONLY AFTERWARDS (THE STARTING POINT OF THE COLUMN). CHONIATES (DESTROYED MONUMENTS, PARA. 3): THE GREAT HERCULES. NIKETAS'S COURTYARD, THE LAMP AND THE VISIT ARE ADAPTATION.",
      script: () => [
        stage('city', [
          // Beside him at the Perama landing, outside the gate to the Embolos.
          { name: 'watson', who: 'watson', at: CITY_SPOTS.watson, face: 'S' },
          // In his gateway, looking out at the street.
          { name: 'niketas', who: 'niketas', at: DOORWAY, face: 'SE' },
        ], { at: 'S' }),
        card('ALEXIOS III FLEES', 'ISAAC II IS BROUGHT OUT OF PRISON. HIS SON IS CROWNED ALEXIOS IV.', { color: C.yellow, seconds: 2.4 }),
        // Round the city's corners by his trail (a big city: STORY.TRAIL).
        call((ctx) => ctx.actor('watson').setBehavior({ kind: 'follow', target: ctx.player, distance: 1.4, speed: 3, side: -0.8, trail: true })),
        say('watson', 'MAN, IT IS PEACE. WE ARE VISITORS NOW. DO NOT TOUCH ANYTHING.'),
        walk({
          objective: 'VISIT THE CITY. LOOK AT EVERYTHING',
          action: 'LOOK',
          pickups: [
            { at: '8', kind: 'marvel', label: "THE PALACE OF THE LION'S MOUTH", text: 'A PALACE BY THE SEA, WITH MORE ROOMS THAN THE CAMP HAS TENTS', effects: { marvel: "THE PALACE OF THE LION'S MOUTH", sentiment: 3 } },
            { at: HERCULES, kind: 'marvel', label: 'THE BRONZE HERCULES', text: 'A BRONZE GIANT IN A LION SKIN, TIRED, LEANING ON NOTHING', effects: { marvel: 'THE BRONZE HERCULES', sentiment: 3 } },
            { at: COLUMN, kind: 'marvel', label: 'THE CARVED COLUMN', text: 'SHIPS, LADDERS, LITTLE MEN CLIMBING. NOBODY CAN SAY WHAT IT MEANS', effects: { marvel: 'THE CARVED COLUMN', sentiment: 3 } },
            { at: CITY_SPOTS.courtyard, kind: 'marvel', label: "NIKETAS'S COURTYARD", text: 'A LAMP, A FIG TREE, AND A PURPLE CUSHION EXACTLY LIKE THE ONE AT HOME', effects: { marvel: 'A LAMP IN A COURTYARD', sentiment: 4 } },
          ],
          onAction: (ctx) => ctx.say('OOOH.', { x: ctx.player.gx, y: ctx.player.gy }, C.yellow),
        }),
        say('niketas', 'YOU MAY LOOK. YOUR PRINCE HAS PROMISED YOUR PEOPLE A GREAT DEAL OF OUR MONEY. LOOK WHILE IT IS STILL HERE.'),
        say('zampano', 'I HAVE A CUSHION LIKE THAT.'),
        say('niketas', 'THEN YOU KNOW WHAT IT IS TO COME HOME TO ONE.'),
        fx({ flags: { visitedCity: true } }),
        say('zampano', 'THERE WAS A CITY, AND IT LET ME IN TO LOOK.', { remembered: true }),
      ],
    },
    {
      id: '7.5',
      title: 'Unpaid promises',
      happens:
        "THE NEW EMPEROR STARTS TO PAY WHAT HE PROMISED. CARRY THE CHESTS OUT OF THE PALACE, AND FEEL THE WEIGHT OF EACH ONE. THE DOGE HAS SOMETHING TO SAY ABOUT IT, FROM A GALLEY. THEN SOME PILGRIMS GO TO BURN THE MOSQUE OF THE CITY'S MUSLIMS, THEIR GREEK NEIGHBOURS COME OUT TO DEFEND IT, AND A FIRE STARTS THAT BURNS FOR TWO DAYS. IN THE SMOKE, A WOMAN OF NIKETAS'S HOUSEHOLD CANNOT FIND HER STREET. ZAMPANO KNOWS IT: LEAD HER HOME.",
      source:
        "CLARI LVI AND LIX (MUNRO): A FIRST PAYMENT, THEN NO MORE; THE DOGE REBUKES THE YOUNG EMPEROR FROM HIS GALLEYS. VILLEHARDOUIN PP. 48-53: ALEXIUS CANNOT PAY; A RIOT BETWEEN GREEKS AND LATINS, A FIRE THAT BURNS TWO DAYS, THE LATINS OF THE CITY FLEE TO THE CAMP, 'THUS WAS THERE DIVISION BETWEEN THE GREEKS AND THE FRANKS'. BARBERO'S LECTURE ON THE FOURTH CRUSADE: CRUSADERS SET OUT TO BURN THE MOSQUE, THE GREEKS DEFEND THEIR MUSLIM NEIGHBOURS, THE FIRE BURNS THE FORUM OF CONSTANTINE AND PART OF THE HIPPODROME; NIKETAS LOSES HIS PALACE IN IT. REPLACES THE OLD CLIGES EPISODE. THE CHESTS, THE WOMAN AND WHERE THE FIRE STARTS ON THE STAGE (THE EMBOLOS, UP FROM PERAMA BY THE MOSQUE) ARE ADAPTATION.",
      script: () => [
        stage('city', [], { at: '8' }),
        say('voice', 'THE FIRST PAYMENT. ALEXIOS IV SENDS IT OUT OF THE PALACE IN CHESTS.'),
        carry('A CHEST'),
        walk({
          objective: 'CARRY THE CHESTS OUT OF THE PALACE',
          pickups: [
            // In the Boukoleon's forecourt, the last by its harbour (the Doge's galley).
            { at: CITY_SPOTS.chests[0], kind: 'coin', label: 'A CHEST', text: 'FULL. HALF OF IT IS ALREADY THE VENETIANS\'.' },
            { at: CITY_SPOTS.chests[1], kind: 'coin', label: 'ANOTHER CHEST', text: 'HALF FULL. "THE REST AFTER THE HARVEST."' },
            { at: CITY_SPOTS.chests[2], kind: 'coin', label: 'THE LAST CHEST', text: 'EMPTY, WITH AN APOLOGY IN IT.' },
          ],
        }),
        dropCarried(),
        call((ctx) => ctx.addActor('doge', 'doge', inSightNear(ctx, { x: ctx.player.gx, y: ctx.player.gy }, DOGE_BESIDE), { kind: 'idle', face: 'player' })),
        say('doge', '(FROM HIS GALLEY, TO THE YOUNG EMPEROR) WE PULLED YOU OUT OF THE MUD, BOY. WE CAN PUT YOU BACK IN IT.'),
        call((ctx) => ctx.removeActor('doge')),
        card('THE MOSQUE', "SOME PILGRIMS GO TO BURN THE MOSQUE OF THE CITY'S MUSLIMS. THEIR GREEK NEIGHBOURS COME TO DEFEND IT. IN THE FIGHT, A FIRE. IT BURNS FOR TWO DAYS.", { color: C.red, seconds: 3 }),
        call((ctx) => {
          ctx.player.setPosition(ctx.marker('3').x, ctx.marker('3').y);
          ctx.world!.snapCamera();
          ctx.fog = STORY.SMOKE;
          // In front of him on his left, in the Mese's roadway between the bread stalls; round the
          // corners by his trail (STORY.TRAIL).
          ctx.addActor('woman', 'householdWoman', { x: ctx.player.gx - 0.4, y: ctx.player.gy + 0.8 }, { kind: 'follow', target: ctx.player, distance: 1, speed: 3, side: 0.5, trail: true });
        }),
        say('householdWoman', "(A WOMAN OF NIKETAS'S HOUSEHOLD) I CANNOT SEE MY OWN STREET. YOU WALKED IT WITH YOUR SAILOR. TAKE ME BACK TO THE COURTYARD."),
        walk({
          objective: 'LEAD HER BACK TO THE COURTYARD ALONG THE STREET YOU LEARNED',
          goal: { reach: DOORWAY, label: 'THE COURTYARD', landmark: { style: 'courtyard', orientation: 'NW' } },
          checkpoints: ['2'],
          // From the Embolos, down from Perama where the mosque was (the Horn side): it comes up
          // towards the Mese as he goes along it.
          fire: { from: '6', spread: 0.35, startAfter: (w) => w.time > 0.6 },
          // He leads her: done only with her beside him at the gate. He runs faster than she can
          // follow; far behind, the pointer shows her, and he is told once (STORY.LEAD_HOME).
          doneWhen: (ctx) => womanAway(ctx) < STORY.LEAD_HOME.WITH,
          pointer: (ctx) => (womanAway(ctx) > STORY.LEAD_HOME.BEHIND ? { at: { x: ctx.actor('woman').gx, y: ctx.actor('woman').gy }, label: 'SHE IS BEHIND' } : null),
          onUpdate: (ctx, w, dt) => {
            // Never a walk that cannot end: waiting at the gate, should she not come (held in the
            // smoke by a corner), she comes out of it beside him.
            const gate = ctx.marker(DOORWAY);
            const waiting = Math.hypot(gate.x - ctx.player.gx, gate.y - ctx.player.gy) < STORY.GOAL_RADIUS && womanAway(ctx) >= STORY.LEAD_HOME.WITH;
            w.data.waited = waiting ? ((w.data.waited as number | undefined) ?? 0) + dt : 0;
            if ((w.data.waited as number) >= STORY.LEAD_HOME.WAIT) {
              const at = inSightNear(ctx, { x: ctx.player.gx, y: ctx.player.gy }, WOMAN_BESIDE);
              ctx.actor('woman').setPosition(at.x, at.y);
              w.data.waited = 0;
            }
            if (w.data.leadHint || womanAway(ctx) <= STORY.LEAD_HOME.BEHIND) return;
            w.data.leadHint = true;
            ctx.notice('SHE CANNOT KEEP UP IN THE SMOKE. SLOW DOWN', C.orange);
          },
        }),
        call((ctx) => (ctx.fog = 0)),
        say('householdWoman', 'THE HOUSE HAS BURNED. THE FIG TREE IS GONE. THE LAMP IS STILL HERE.'),
        say('householdWoman', 'YOUR PEOPLE ARE LEAVING THE CITY FOR YOUR CAMP. GO WITH THEM. DO NOT COME BACK.'),
        card('DIVISION', 'BETWEEN THE GREEKS AND THE FRANKS, AS THE MARSHAL WILL PUT IT', { color: '#c8a0ff', seconds: 2.2 }),
        say('zampano', 'THERE WAS A CITY, AND IT WAS ON FIRE, AND I KNEW ONE STREET.', { remembered: true }),
      ],
    },
    {
      id: '7.6',
      title: 'A third Alexios',
      happens:
        'THE YOUNG EMPEROR HAS STOPPED PAYING, AND THE MARSHAL IS ONE OF THE ENVOYS SENT TO TELL HIM SO, IN HIS OWN PALACE, AMONG HIS OWN GUARDS. WALK IN WITH THEM. HEAR IT SAID. THEN WALK OUT AT THE SAME PACE: ENVOYS DO NOT RUN. AFTER THAT THE CITY CHANGES EMPERORS AGAIN, AND THE DREAM IS RUNNING SHORT OF FACES.',
      source:
        "VILLEHARDOUIN PP. 53-56: THE DEFIANCE DELIVERED IN BLACHERNAE BY CONON OF BETHUNE, GEOFFROI DE VILLEHARDOUIN AND MILES OF BRABANT WITH THREE VENETIANS; THE FIRE-SHIPS; MOURZUPHLES SEIZES POWER (JANUARY 1204), ALEXIOS IV IS STRANGLED, ISAAC DIES. CLARI 61-62: MOURZUPHLES HAS BOTH STRANGLED (HIS VERSION). THE WALKING RULE IS ADAPTATION.",
      script: () => {
        // With CONTROLS > RUN: PUSH STICK a full push runs: tell a touch player once per walk.
        const stickHint = (ctx: StoryScene, w: { time: number; data: Record<string, unknown> }) => {
          if (w.data.stickHint || w.time < 0.4) return;
          w.data.stickHint = true;
          if (ctx.game.input.usingTouch && ctx.game.settings.controls.run === 'stick') ctx.notice('PUSH LIGHTLY: A FULL PUSH RUNS', C.cyan);
        };
        const runCheck = (ctx: StoryScene) => {
          if (!ctx.player.running) return;
          ctx.metrics.ran++;
          ctx.interrupt([card('YOU RAN', 'ENVOYS DO NOT RUN. AGAIN.', { color: C.red, seconds: 1.6 }), call(() => ctx.player.setPosition(ctx.marker('S').x, ctx.marker('S').y))]);
        };
        return [
          call((ctx) => {
            ctx.setStage('palace');
            // The throne room's door, at the foot of the carpet: he walks in through it and out.
            ctx.ensureExitLandmark(PALACE_DOOR, ctx.marker('S'));
            ctx.addActor('alexios', 'prince', '1', { kind: 'idle', face: 'S' });
            ['2', '3', '5', '6'].forEach((m, k) => ctx.addActor(`g${k}`, 'varangian', m, { kind: 'idle', face: 'player' }));
            ctx.addActor('envoy', 'bagnaskizMarshal', { x: ctx.marker('S').x - 0.8, y: ctx.marker('S').y }, { kind: 'follow', target: ctx.player, distance: 1, speed: 2.2, side: -0.8 });
            ctx.addActor('envoy2', 'knight', { x: ctx.marker('S').x + 0.8, y: ctx.marker('S').y }, { kind: 'follow', target: ctx.player, distance: 1, speed: 2.2, side: 0.8 });
          }),
          say('marshal', 'HE HAS NOT PAID. WE GO IN AND TELL HIM SO. WALK IN WITH US. WALK OUT AT THE SAME PACE.'),
          walk({ objective: 'WALK INTO THE THRONE ROOM WITH THE ENVOYS', goal: { reach: '4', radius: 1 }, onUpdate: (ctx, w) => (stickHint(ctx, w), runCheck(ctx)) }),
          say('marshal', 'YOU SWORE TO PAY. YOU HAVE NOT PAID. FROM NOW ON WE ARE NO LONGER YOUR FRIENDS. THAT IS OUR CHALLENGE.'),
          say('prince', '(ALEXIOS IV) ...'),
          walk({ objective: 'WALK OUT AT THE SAME PACE. DO NOT RUN', goal: { reach: 'S', radius: 1, landmark: PALACE_DOOR }, onUpdate: (ctx, w) => (stickHint(ctx, w), runCheck(ctx)) }),
          card('ALIVE', 'THEY WALK OUT ALIVE. NOBODY CAN BELIEVE IT.', { color: C.green, seconds: 2 }),
          card('AT NIGHT', 'SHIPS ON FIRE COME DRIFTING DOWN ON THE FLEET. THE VENETIANS TOW THEM AWAY.', { color: C.red, seconds: 2.4 }),
          card('JANUARY 1204', 'MOURTZOUPHLOS TAKES THE THRONE AS ALEXIOS V. ALEXIOS IV IS STRANGLED. ISAAC II DIES.', { color: '#c070f0', seconds: 2.8 }),
          call((ctx) => {
            const u = ctx.addActor('usurper', 'bagnaskizEmperor', { x: ctx.player.gx - 1.4, y: ctx.player.gy - 1 }, { kind: 'idle', face: 'player' });
            u.sprite.tint = 0xffd890;
          }),
          card('THE DREAM RUNS OUT OF FACES', 'BAGNASKIZ AGAIN, UNDER A DIFFERENT CROWN: MOURTZOUPHLOS, ALEXIOS V', { color: '#c070f0', seconds: 2.4 }),
          say('emperor', 'A DIFFERENT CROWN, LITTLE KNIGHT. LEAVE MY LAND IN EIGHT DAYS.'),
          card('THE GATES CLOSE', 'TO THE PILGRIMS', { color: C.red, seconds: 2 }),
          say('zampano', 'THERE WAS A THRONE, AND I WALKED OUT OF IT AT A WALK.', { remembered: true }),
        ];
      },
    },
    {
      id: '7.7',
      title: 'The hole in the wall',
      happens:
        "BEFORE THE ASSAULT EVERYONE SWEARS: ALL BOOTY BROUGHT IN AND DECLARED, AND NO HAND ON A WOMAN, A PRIEST OR A NUN. THE FIRST ASSAULT FAILS, AND THE WALLS RING WITH MOCKERY. ON THE MONDAY THE SHIPS GO AT THE TOWERS AGAIN, AND ZAMPANO IS AT THE ROPES OF THE BISHOP OF SOISSONS' FLYING BRIDGE: DROP IT ON THE TOWER WHEN THE SEA BEARS IT HIGH AGAINST AN OPENING THE AXES DO NOT HOLD, THEN HOLD HER THERE WHILE THE MEN GO OVER. BELOW THE WALL, PIERRE'S MEN HACK A HOLE IN A WALLED-UP GATE. NOBODY DARES GO IN FIRST. SOMEBODY HAS TO.",
      source:
        "CLARI 68 (THE AGREEMENT: BOOTY DECLARED UNDER OATH, WOMEN AND CLERGY PROTECTED), 70-71 (MOURTZOUPHLOS'S SCARLET TENTS ON A HILLOCK; THE FRIDAY ASSAULT FAILS, THE GREEKS MOCK), 72-73 (ABSOLUTION; THE WOMEN SENT AWAY), 74 (ONLY A FEW SHIPS CAN REACH THE TOWERS; THE BISHOP OF SOISSONS' SHIP FALLS FOUL OF ONE 'EVEN AS THE SEA, WHICH IS NEVER QUIET, BARE IT ON'; ANDREW OF DUREBOISE LAYS HOLD 'WITH FEET AND HANDS'; 'THE OTHER KNIGHT CAME IN AFTER THE FIRST, AND AFTER HIM CAME IN FOLK A PLENTY'; MOURTZOUPHLOS ON HIS HILLOCK, HIS TRUMPETS SOUNDING, SENDING HIS MEN 'GO THITHER! COME HITHER!'), 75-76 (PETER OF AMIENS AT THE FALSE POSTERN; ALEAUME OF CLARI, A CLERK, GOES IN ON HANDS AND FEET WHILE HIS BROTHER ROBERT HOLDS HIM BY THE FOOT), 77-79. VILLEHARDOUIN PP. 59-63: THE COVENANT; THE ASSAULTS; 12 APRIL 1204. CONFUSIONE PLAYS ALEAUME; THE DEED IS ALEAUME'S, NOT ZAMPANO'S. ZAMPANO AT THE BRIDGE'S ROPES, THE SEA'S SWING AND THE HOLD AS A GAME, AND BAGNASKIZ'S WORDS AS THE EMPEROR ARE ADAPTATION. ALEAUME SHAKING THE WALL'S GRIT OUT OF HIS SLEEVE (THE ONE-DOG BAND) IS ADAPTATION.",
      script: () => {
        const rattle = sounder('...RATTLE...', '#b8b8c8');
        // The One-Dog Band: inside the wall, by either route, Aleaume shakes the grit of the wall
        // out of his sleeve and his mail rings on (ADAPTATION; never needed: the gate ends the walk).
        const rings = bandSpot({
          id: 'mail-rings',
          at: (ctx) => {
            const c = ctx.actor('conf');
            return { x: c.gx, y: c.gy };
          },
          radius: STORY.BAND.PERSON_RADIUS,
          hint: "HIS MAIL IS FULL OF WALL",
          play: (ctx) => {
            const c = ctx.actor('conf');
            ctx.player.startAction('sniff', 0.6);
            c.emote('hurt', 0.5);
            playInstrument(ctx, 'mail-rings');
            ctx.say('CHIK-A-CHIK.', { x: c.gx, y: c.gy }, '#d8dce4');
            const s = gridToScreen(c.gx, c.gy);
            ctx.particles.burst(s.x + 4, s.y - 14, { count: 9, textures: ['pixel'], colors: [0xa89878, 0x8a7a60, 0xc8b898], speed: [8, 26], life: [0.5, 0.9], gravity: 90 });
          },
        });
        return [
          // From the assault on the host is in arms: Aleaume in his mail (it rattles), Jack too.
          stage('breach', [
            { name: 'legate', who: 'bishop', at: '3', face: 'SE' },
            { name: 'conf', who: 'confusioneKnight', at: '4', face: 'SW' },
            { name: 'jack', who: 'jackKnight', at: { x: 9.5, y: 10.5 }, face: 'N' },
          ]),
          say('bishop', 'SWEAR IT ON THE SAINTS. EVERYTHING TAKEN IS BROUGHT IN AND DECLARED. NO HAND ON A WOMAN. NO HAND ON A PRIEST OR A NUN.'),
          ask('bishop', 'SWEAR.', [{ label: 'SO HELP ME GOD.', effects: { grace: 5, flags: { sworn: true } } }]),
          say('jack', 'SO HELP ME GOD. (HE IS CROSSING HIS FINGERS.)'),
          call((ctx) => {
            if (ctx.state.flags.clothRoute) ctx.notice('EVERYTHING BROUGHT IN: LIKE THE BOLT OF CLOTH AT ZARA', C.yellow);
          }),
          card('THE FRIDAY ASSAULT FAILS', 'FROM THE WALLS: "WOOF! WOOF!" THEY ARE MOCKING HIS BARK. HE HAS HEARD THAT BEFORE.', { color: C.orange, seconds: 2.6 }),
          card('SUNDAY', 'THE BISHOPS ABSOLVE THE HOST AND SEND THE WOMEN AWAY FROM THE CAMP', { color: '#f0d8a0', seconds: 2.4 }),
          card('MONDAY, 12 APRIL 1204', 'THE SHIPS GO IN AGAIN SIDE BY SIDE, THEIR BRIDGES MENDED. ONLY FOUR OR FIVE OF THEM CAN REACH THE TOWERS, SO HIGH ARE THEY.', { color: C.yellow, seconds: 2.8 }),
          say('emperor', '(ON HIS HILLOCK, UNDER HIS SCARLET TENTS, HIS TRUMPETS SOUNDING) GO THITHER! COME HITHER! AND YOU, LITTLE DOG, AT THE ROPES: SIT.'),
          card("THE BISHOP OF SOISSONS' SHIP", 'ZAMPANO AT THE ROPES OF HER FLYING BRIDGE. THE SEA, WHICH IS NEVER QUIET, BEARS HER ON TOWARD A TOWER.', { color: C.cyan, seconds: 2.6 }),
          mini(() => new BridgeGame(), { won: { supervillained: 3 }, rough: { supervillained: 2 } }),
          card('THE TOWER IS TAKEN', 'WHEN THE SEA BEARS THE SHIP BACK, THE TOWER QUAKES SO THAT THEY CUT HER ADRIFT. THE GREEKS FORSAKE THE WHOLE TOWER.', { color: C.cyan, seconds: 2.8 }),
          card('BELOW THE WALL', "PIERRE COMES DOWN TO THE STRIP OF GROUND BETWEEN THE SEA AND THE WALL. HIS MEN HACK A HOLE IN A WALLED-UP GATE. ON THE OTHER SIDE, A CROWD. NOBODY DARES GO IN.", { color: C.yellow, seconds: 2.8 }),
          say('confusione', 'I DARE. ON HANDS AND FEET.'),
          mini(
            () =>
              new TugGame({
                objective: 'HOLD ALEAUME BACK BY THE FOOT',
                label: { touch: 'MASH TO HOLD HIM BACK!', keys: 'SPACE! HOLD HIM BACK!' },
                lost: 'HE WRIGGLES FREE',
                friend: 'confusioneKnight',
              }),
            { lost: { sentiment: 6 } },
          ),
          call((ctx) => ctx.actor('conf').setBehavior({ kind: 'goto', to: ctx.marker('2'), speed: 2.6 })),
          say('zampano', 'I HAD HIS FOOT. I HAD IT.'),
          branch(
            (s) => s.flags.comradeship === true,
            [
              say('confusione', '(FROM INSIDE THE WALL) BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE.'),
              walk({ objective: 'FOLLOW HIS VOICE IN', goal: { reach: '2', radius: 0.9, landmark: { style: 'breach', orientation: 'NE' } }, noRun: true }),
            ],
            [
              say('voice', 'HE IS GONE INTO THE DARK WITHOUT A WORD. ONLY HIS MAIL RATTLES.'),
              walk({
                objective: 'FOLLOW THE RATTLE OF HIS MAIL',
                goal: { reach: '2', radius: 0.9, hidden: true, landmark: { style: 'breach', orientation: 'NE' } },
                noRun: true,
                onUpdate: (ctx, _w, dt) => {
                  const c = ctx.actor('conf');
                  rattle(ctx, { x: c.gx, y: c.gy }, dt);
                },
              }),
            ],
          ),
          fx({ supervillained: 10, value: 'Comradeship', flags: { followed: true } }),
          card('WITHIN THE WALL', 'ALEAUME WAITS FOR HIM. BEHIND THEM, A GATE IS BROKEN OPEN.', { color: C.cyan, seconds: 2.2 }),
          call((ctx) => ctx.actor('conf').setBehavior({ kind: 'goto', to: { x: 7.5, y: 1.6 }, speed: 1.6 })),
          say('confusione', 'HALF THE WALL IS IN MY SLEEVE.'),
          bandWalk(rings, {
            objective: "LOOK AT ALEAUME'S SLEEVE, OR GO TO THE GATE",
            goal: { reach: '1', label: 'THE GATE', landmark: { style: 'brokenGate', orientation: 'NE' } },
            noRun: true,
            onUpdate: (ctx) => {
              const c = ctx.actor('conf');
              if (c.arrived) c.faceToward(ctx.player.gx, ctx.player.gy);
            },
          }),
          card('THAT NIGHT', 'MOURTZOUPHLOS FLEES THE CITY', { color: '#c070f0', seconds: 2 }),
          say('zampano', 'THERE WAS A HOLE, AND MY BROTHER WAS IN IT. HE IS NOT MY BROTHER.', { remembered: true }),
        ];
      },
    },
    {
      id: '7.8',
      title: 'Whose street was it?',
      happens:
        'THE CITY HAS FALLEN. CLARI WILL WRITE THAT NO HARM WAS DONE TO POOR OR RICH, AND FILL HIS BOOK WITH WONDERS: LOOK AT THEM. THEN LISTEN. THE STREETS ARE LOUD, AND BEFORE THE ASSAULT THE WHOLE HOST SWORE AN OATH: NO HAND ON A WOMAN. IF IT HAS TO BE SAID AGAIN, IT WILL ONLY BE HEARD IN A LULL. HE CAN SAY IT, OR STAND AND SAY NOTHING.',
      source:
        "CLARI 80 (THE TAKING; 'NO MISCHIEF WAS DONE TO POOR OR TO RICH'; THE HIGH MEN SEIZE THE BEST HOUSES). CHONIATES, THE SACK (MUNRO PP. 15-16): IMAGES TRODDEN, THE ALTAR OF THE GREAT CHURCH BROKEN AND SHARED OUT, MULES IN THE SANCTUARY, 'NO ONE WAS WITHOUT A SHARE IN THE GRIEF'. THE TWO ACCOUNTS ARE KEPT APART. NIKETAS'S FLIGHT AS BARBERO TELLS IT FROM NIKETAS (LECTURE ON THE FOURTH CRUSADE): THE HOUSE WITH A DARK ENTRANCE, THE VENETIAN FRIEND WHO KEEPS THE LOOTERS AWAY, THE GIRLS WITH MUD ON THEIR FACES, A GIRL DRAGGED INTO A HOUSE AND LET GO WHEN NIKETAS REMINDS HER CAPTOR OF THE OATH, 'THESE ABOMINATIONS'. ZAMPANO'S CALL AND JACK'S ROLE ARE INVENTED.",
      script: () => {
        let called = false;
        return [
          fx({ flags: { oath: 'undecided' } }),
          stage('city', [], { at: 'S' }),
          card('THE CITY IS TAKEN', '"NO HARM WAS DONE TO POOR OR RICH," THE SMALL KNIGHT WILL WRITE. HE FILLS HIS BOOK.', { color: C.orange, seconds: 2.8 }),
          walk({
            objective: 'FILL THE WONDERS BOOK',
            action: 'LOOK',
            pickups: [
              { at: '0', kind: 'marvel', label: 'THE GREAT CHURCH', text: 'A DOME LIKE THE SKY, HUNG ON NOTHING', effects: { marvel: 'THE GREAT CHURCH', sentiment: 5 } },
              { at: '7', kind: 'marvel', label: 'THE HIPPODROME', text: 'TIERS OF SEATS, AND BRONZE FIGURES EVERYWHERE', effects: { marvel: 'THE HIPPODROME', sentiment: 5 } },
            ],
            onAction: (ctx) => ctx.say('MERVEILLE!', { x: ctx.player.gx, y: ctx.player.gy }, C.yellow),
          }),
          sound('glitch'),
          call((ctx) => ctx.game.transition.play(null, 0.6, 1)),
          card('TURN THE PAGE', "THE SAME STREETS, AS NIKETAS WILL WRITE THEM: MULES LED INTO THE GREAT CHURCH, ITS ALTAR BROKEN UP AND SHARED OUT, NO ONE WITHOUT A SHARE IN THE GRIEF.", { color: '#c8a0ff', seconds: 3.4 }),
          call((ctx) => {
            const o = OATH_STREET;
            ctx.addActor('niketas', 'niketas', DOORWAY, { kind: 'idle', face: 'SE' });
            ctx.addActor('venetian', 'venetian', o.venetian, { kind: 'idle', face: 'SE' });
            ctx.addActor('family', 'greek', o.family, { kind: 'idle', face: 'SE' });
            // In arms, as at the breach (7.7).
            const jack = ctx.addActor('jack', 'jackKnight', o.jack, { kind: 'goto', to: o.jackTo, speed: 0.45 });
            ctx.addActor('girl', 'householdWoman', o.girl, { kind: 'follow', target: jack, distance: 0.7, speed: 0.6 });
            // In the street and the lane, by the houses, not in them.
            ctx.addActor('p1', 'pilgrim', o.p1, { kind: 'wander', center: o.p1, radius: 1, speed: 0.8 });
            ctx.addActor('p2', 'knight', o.p2, { kind: 'wander', center: o.p2, radius: 1, speed: 0.8 });
            ctx.player.setPosition(o.player.x, o.player.y);
            ctx.world!.snapCamera();
          }),
          say('voice', "NIKETAS'S HOUSE BURNED IN THE FIRE; HE AND HIS FRIENDS HAVE SHELTERED IN ONE WITH A DARK ENTRANCE, AND THE LAMP CAME WITH THEM. NOW THE HOUSEHOLD IS LEAVING ON FOOT, A VENETIAN FRIEND IN FRONT, THE GIRLS IN THE MIDDLE WITH MUD ON THEIR FACES. JACK DRAGS ONE OF THEM OUT OF THE GROUP."),
          lullWalk({
            objective: 'WAIT FOR A LULL AND CALL THE PILGRIMS TO THEIR OATH, OR STAND SILENT',
            action: 'CALL',
            source: 'p1',
            stand: OATH_STREET.stand,
            range: 3.6,
            noise: ['LOOT!', 'THIS WAY!', 'GOLD!', 'WHO HAS A SACK?'],
            noiseLabel: 'THE STREET IS LOUD',
            drowned: 'NOBODY HEARS HIM OVER THE LOOTING. WAIT FOR A LULL',
            actText: 'NO HAND ON A WOMAN! YOU SWORE!',
            need: 1,
            pilotActs: (p) => p.policy.ending === 'knight',
            onGood: (ctx) => {
              if (!spend(ctx.state, 'sentiment', STORY.COST.OATH_BARK)) ctx.notice('IT TAKES ALL HE HAS LEFT', C.orange);
              else ctx.notice(`-${STORY.COST.OATH_BARK} SENTIMENT`, C.red);
              called = true;
              ctx.apply({ flags: { oath: 'enforced' }, supervillained: 15, grace: 5, standing: -6, value: 'Kept oaths', remembered: 'NO HAND ON A WOMAN! YOU SWORE! (IN HIS OWN WORDS)' });
            },
            onUpdate: (ctx, w) => {
              // Silence: Niketas calls them himself.
              if (!called && w.time > 16) {
                ctx.say('YOU SWORE AN OATH! LET HER GO!', ctx.marker(DOORWAY), '#f0f0f0');
                ctx.apply({ flags: { oath: 'silent' }, remembered: '"YOU SWORE AN OATH! LET HER GO!" (NIKETAS, OVERHEARD)' });
                w.complete = true;
              }
            },
          }),
          call((ctx) => {
            ctx.actor('jack').setBehavior({ kind: 'flee', speed: 3, radius: 6 });
            ctx.actor('girl').setBehavior({ kind: 'goto', to: OATH_STREET.girlBack, speed: 1.6 });
          }),
          branch(
            (s) => s.flags.oath === 'enforced',
            [say('knight', '(THE PILGRIMS) HE IS RIGHT. WE SWORE. LET HER GO, JACK.'), say('jack', 'ALL RIGHT! ALL RIGHT! I WAS ONLY... CARRYING HER. FOR SAFETY.')],
            [say('knight', '(THE PILGRIMS) THE GREEK IS RIGHT. WE SWORE. LET HER GO, JACK.'), say('voice', 'ZAMPANO SAID NOTHING. HE HEARD EVERY WORD.')],
          ),
          say('niketas', 'SHE IS BACK WITH HER FAMILY. OUR HOUSE IS NOT. THESE THINGS THE ARMIES OF THE WEST DID TO A CHRISTIAN PEOPLE. I WILL WRITE DOWN WHO SPOKE, AND WHO DID NOT.'),
          say('zampano', 'THERE WAS A DOORWAY, AND IT WAS SOMEBODY ELSE\'S.', { remembered: true }),
        ];
      },
    },
    {
      id: '7.9',
      title: 'The common pile',
      happens:
        "THE LAMP FROM NIKETAS'S COURTYARD IS LYING IN THE STREET. EVERYTHING TAKEN WAS SWORN TO THE COMMON PILE: CARRY IT THERE, OR KEEP IT UNDER THE CLOAK. THEN THE BURNED QUARTER: GATHER WHAT LIES IN THE ASHES, SEE OFF JACK AND THE LOOTERS, AND STOP THE SACKS RUNNING FOR THE SHIPS. BAGNASKIZ IS THERE UNDER ANOTHER CROWN, STILL TAKING HIS TOLL. AT THE PILE, SEE WHO GETS WHAT. THEN THE DREAM ENDS, BUT ONLY FOR A DOG SUPERVILLAINED AT 90 OR MORE: SHORT OF IT, THE DREAM SENDS WHAT HE FEARS, UNTIL HE STANDS.",
      source:
        "CLARI 81 (THE TREASURE GUARDED IN AN ABBEY; THE BEST TAKEN BY THE GUARDS AND THE RICH; THE POOR KNIGHTS GET ONLY THE COARSE SILVER), 92 (THE PILLARS, READ AFTER THE EVENT), 98 (ALEAUME CLAIMS A KNIGHT'S SHARE AND SAINT-POL ALLOWS IT), 105 (THE POOR KNIGHTS' COMPLAINT). VILLEHARDOUIN PP. 65-66 (COVETOUSNESS; THINGS KEPT BACK; THE COUNT OF SAINT-POL HANGS A KNIGHT WITH HIS SHIELD AT HIS NECK). CHONIATES, DESTROYED MONUMENTS (PARAS. 2-3): BRONZE STATUES THROWN INTO THE FIRE AND TURNED INTO COINAGE; THE HERCULES THROWN DOWN. THE LAMP, THE CHOICE AND THE DREAM'S HOLD ARE ADAPTATION; SO ARE THE BURNED QUARTER ON THE WAY TO THE PILE, THE TREASURES AND LAMPS IN ITS ASHES (AN ENAMEL OF THE ARCHANGEL MICHAEL, A SILVER PATEN, A RELIQUARY OF THE CROSS, A BOLT OF SAMITE), THE BRONZE HORSES OF THE HIPPODROME AND THE PORPHYRY TETRARCHS AT THE PILE, GOING TO VENICE, AND THE LOOTERS (THE OATH TO BRING EVERYTHING IN: CLARI 68), THE LOOTERS RUNNING FOR THE SHIPS WITH SACKS, THE POSTS WHERE A SACK IS DECLARED AND WATSON AMONG THE RUNNERS. BAGNASKIZ AND HIS TOLL IN THE ERRAND ARE ADAPTATION.",
      script: () => {
        // The sacks of this play (a fresh race each time the scene starts).
        const race = new SackRace(ASHES_SACKS);
        return [
          // Aleaume still in the mail of the breach (7.7): he claims a knight's share at the pile.
          stage('city', [{ name: 'conf', who: 'confusioneKnight', at: LAMP_STREET.conf, face: 'SW' }], { at: LAMP_STREET.start }),
          // The bronze Hercules has been thrown down in the night: an empty pedestal in the Hippodrome.
          call((ctx) => ctx.world!.replaceBuilding('hercules', 'pedestal')),
          walk({
            objective: 'THE LAMP IS LYING IN THE STREET. PICK IT UP',
            pickups: [{ at: LAMP_STREET.lamp, kind: 'spot', label: "THE LAMP FROM NIKETAS'S COURTYARD", text: 'STILL WARM FROM LAST NIGHT', sprite: 'lamp' }],
          }),
          carry('A LAMP'),
          ask('confusione', 'WE SWORE TO BRING EVERYTHING IN, BROTHER. EVERYTHING. EVEN LAMPS.', [
            {
              label: '(CARRY IT TO THE COMMON PILE, AS SWORN.)',
              effects: { grace: 6, flags: { lamp: 'declared' }, value: 'An honest share' },
              then: [say('confusione', 'IT WILL END UP IN SOMEBODY ELSE\'S HOUSE. BUT NOT BY US.')],
            },
            {
              label: '(HIDE IT UNDER YOUR CLOAK.)',
              effects: { grace: -8, coins: 3, flags: { lamp: 'kept' } },
              then: [
                // Out of sight: the label goes, the lamp stays under the cloak.
                dropCarried(),
                card('', 'THAT AFTERNOON THE COUNT OF SAINT-POL HANGS A KNIGHT WHO KEPT THINGS BACK, WITH HIS SHIELD AT HIS NECK', { color: C.red, seconds: 2.8 }),
                say('zampano', '(UNDER THE CLOAK, THE LAMP IS VERY HEAVY.)'),
              ],
            },
          ]),
          walk({
            objective: 'GO BY THE PLACES YOU VISITED',
            action: 'LOOK',
            pickups: [
              { at: HERCULES, kind: 'marvel', label: 'AN EMPTY PEDESTAL', text: 'THE BRONZE HERCULES IS GONE. THROWN DOWN, AND MELTED FOR COIN, THEY SAY', effects: { marvel: 'AN EMPTY PEDESTAL', sentiment: 4 } },
              { at: COLUMN, kind: 'spot', label: 'THE CARVED COLUMN', text: 'SHIPS, LADDERS, LITTLE MEN CLIMBING. NOW EVERYONE SAYS THEY KNEW WHAT IT MEANT', effects: { flags: { columnAgain: true } } },
            ],
            onAction: (ctx) => ctx.say('...', { x: ctx.player.gx, y: ctx.player.gy }),
          }),
          // The burned quarter on the way to the pile (an errand, the Green Zone's treats and bully): ADAPTATION.
          card('THE BURNED QUARTER', 'ON THE WAY TO THE PILE. THE LOOTERS HAVE BEEN THROUGH IT ALL NIGHT, AND DROPPED HALF OF WHAT THEY TOOK.', { color: C.orange, seconds: 2.6 }),
          call((ctx) => {
            ctx.setStage('burnedQuarter', { at: 'S', face: 'N' });
            const s = ctx.marker('S');
            ctx.addActor('conf', 'confusioneKnight', { x: s.x + 1, y: s.y + 0.4 }, { kind: 'idle', face: 'player' });
            ctx.addActor('guard1', 'knight', '2', { kind: 'idle', face: 'N' });
            ctx.addActor('guard2', 'knight', '3', { kind: 'idle', face: 'N' });
            // The pile itself, before the abbey (Clari 81: the treasure gathered in an abbey, under guard):
            // the gold and the silk; beside it the two things too big for a sack, and a Venetian by them.
            const p = ctx.marker('0');
            placeObject(ctx, 'diskos', { x: p.x - 0.35, y: p.y + 0.3 });
            placeObject(ctx, 'lamp', { x: p.x + 0.3, y: p.y - 0.35 });
            placeObject(ctx, 'coin', { x: p.x + 0.35, y: p.y + 0.35 });
            placeObject(ctx, 'samite', { x: p.x - 0.3, y: p.y - 0.4 });
            // The horses clear of the guard at '2'; the Venetian behind them (a smaller gx + gy), so they
            // hide his legs and he does not hide them.
            placeObject(ctx, 'bronzeHorses', { x: p.x - 4.5, y: p.y + 1.2 });
            placeObject(ctx, 'tetrarchs', { x: p.x + 3.5, y: p.y + 0.5 });
            ctx.addActor('merchant', 'venetian', { x: p.x - 5.2, y: p.y - 0.2 }, { kind: 'idle', face: 'SE' });
          }),
          // Declared, he still carries the lamp to the pile (the new stage took the label away).
          branch((s) => s.flags.lamp === 'declared', [carry('A LAMP')], []),
          say('confusione', 'THE BOOTY IS GATHERED IN THAT ABBEY, UNDER GUARD. WE SWORE TO BRING IN EVERYTHING, BROTHER: THE TREASURES AND THE LAMPS IN THE ASHES TOO.'),
          say('confusione', 'NOT EVERYONE SWORE AS LOUD AS WE DID. JACK IS OUT THERE WITH A SACK, AND HE HAS FRIENDS. ONE OF THEM STILL WEARS A CROWN.'),
          say('emperor', '(FROM THE ASHES, UNDER A DIFFERENT CROWN) SIGNOR VILLANO. YOU KNOW THE TOLL. EVEN NOW.'),
          say('confusione', 'AND WATCH THE STREETS TO THE QUAY. THEY RUN FOR THE SHIPS WITH SACKS, AND A SACK ON A SHIP IS A SACK NOBODY SHARES. BRING THEM TO THE PILE, OR TO ONE OF OUR POSTS.'),
          say('confusione', 'I WILL WAIT AT THE PILE. A CLERK HAS TO STAND IN LINE FOR HIS SHARE.'),
          call((ctx) => ctx.actor('conf').setBehavior({ kind: 'goto', to: ctx.marker('1'), speed: 2 })),
          card('SACKS FOR THE SHIPS', 'BARK AT A RUNNER, OR CATCH HIM, AND HE DROPS HIS SACK. CARRY IT TO THE PILE OR A POST: SLOWLY, AND WITH YOUR MOUTH FULL.', { color: C.orange, seconds: 2.6 }),
          errand({ ...ASHES_ERRAND, walk: { ...ASHES_ERRAND.walk, ...race.walk() } }),
          call((ctx) => {
            race.clear(ctx);
            const lost = race.lost;
            ctx.insert([
              ...(lost ? [say('emperor', '(FROM THE DECK OF A SHIP, WAVING) EVERYONE PAYS, SIGNOR VILLANO. SOME OF THEM PAY ME.')] : []),
              ...(race.kept
                ? [say('confusione', 'MOST OF IT REACHED THE PILE, BROTHER. WE SWORE, AND WE KEPT IT.'), fx({ grace: 2 })]
                : [say('confusione', `${lost} SACKS WENT TO THE SHIPS. WE SWORE. THEY DID NOT.`)]),
            ]);
          }),
          branch((s) => s.flags.lamp === 'kept', [say('zampano', '(EVERYTHING ELSE GOES TO THE PILE. UNDER THE CLOAK, ONE LAMP DOES NOT.)')], []),
          walk({ objective: 'GO TO THE COMMON PILE', goal: { reach: '0', label: 'THE PILE' } }),
          // Declared: he puts the lamp on the pile (kept: there is nothing over his head to drop).
          dropCarried(),
          call((ctx) => {
            if (ctx.state.flags.clothRoute) ctx.notice('LIKE THE BOLT OF CLOTH AT ZARA: FROM A HOUSE TO THE PILE', C.yellow);
          }),
          card('THE COMMON PILE', 'THE GOLD AND THE SILK STAY UNDER GUARD. THE POOR KNIGHTS RECEIVE THE COARSE SILVER.', { color: '#d8d8e8', seconds: 2.6 }),
          // What is too big for a sack goes to Venice (ADAPTATION: the bronze horses of the Hippodrome
          // and the porphyry Tetrarchs, today at San Marco), each seen close up.
          call((ctx) => ctx.showcase.show('bronzeHorsesDetail', 'THE HORSES OF THE HIPPODROME', { hold: true })),
          say('venetian', 'THE FOUR BRONZE HORSES COME DOWN FROM THE HIPPODROME. THEY GO TO VENICE, ON OUR SHIPS.'),
          call((ctx) => ctx.showcase.show('tetrarchsDetail', 'FOUR EMPERORS OF RED STONE', { hold: true })),
          say('venetian', 'AND THE FOUR KINGS OF RED STONE, HOLDING EACH OTHER. A CORNER OF SAN MARCO IS WAITING FOR THEM.'),
          call((ctx) => ctx.showcase.hide()),
          say('zampano', '(TOO BIG FOR A SACK. THEY NEED A SHIP. THEY HAVE ONE.)'),
          prof('THE HORSES AND THE FOUR EMPERORS ARE STILL AT SAN MARCO, YOU UNDERSTAND. A RELIQUARY OF THE CROSS IS AT LIMBURG NOW, A PATEN AT HALBERSTADT. NONE OF THEM WENT BACK.'),
          say('confusione', "A CLERK ASKED FOR A KNIGHT'S SHARE. THE COUNT OF SAINT-POL SAYS CLERKS SHARE LIKE KNIGHTS. I DID NOT ARGUE WITH HIM."),
          say('zampano', 'THEY DIVIDED THE HOUSES WHILE WE WERE AT THE WALLS. THE GOOD ONES WERE GONE BEFORE WE CAME DOWN.'),
          say('zampano', 'THE GOLD WENT TO LI RIKE HOMME. LI POVRE CHEVALIER GOT THE SILVER.'),
          fx({ coins: 2 }),
          say('zampano', 'THERE WAS GOLD, AND THEN THERE WAS SILVER, AND THEN THERE WAS ME.', { remembered: true }),
          // He leaves the dream only with Supervillained at 90 or more.
          dreamHold(),
          sound('glitch'),
          card('JERUSALEM', 'LOADING...', { color: '#f6c0e0', seconds: 2.4, dim: 0.9 }),
          card('', 'THE PASTEL CITY NEVER LOADS', { color: '#b070ff', seconds: 2, dim: 0.95, flash: true }),
        ];
      },
    },
  ],
};
