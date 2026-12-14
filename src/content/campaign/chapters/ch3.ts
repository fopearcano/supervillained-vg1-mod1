import { carry, dropCarried } from '../../../story/steps/carry';
import { call, fx, objective } from '../../../story/steps/control';
import { card } from '../../../story/steps/card';
import { say } from '../../../story/steps/dialogue';
import { bandSpot, placeThing, playInstrument } from '../../../story/band';
import type { BandThing } from '../../../story/bandThing';
import { walk, type Pickup } from '../../../story/walk/walkStep';
import { C } from '../../../ui/widgets/retro';
import { STORY } from '../../../config';
import type { Point } from '../../../entities/actor';
import { LIDO_PLACES as L, ST_MARKS_PLACES as M, VENICE_PLACES } from '../../maps/venicePlan';
import { CHAPTER_TITLES } from '../titles';
import type { ChapterDef } from '../types';
import { distTo, followLeader, lullWalk, patrol } from './helpers';
import { errand, type ErrandDef } from './errand';
import { JACK_AT_THE_TREATS, WATSON_AT_THE_TREATS } from './raiders';

const tents = (spots: ReadonlyArray<string | Point>, who: string, amount: (k: number) => string): Pickup[] => spots.map((m, k) => ({ at: m, kind: 'coin', label: `${who}: ${amount(k)}` }));

/**
 * The Venetians in Saint Mark's (stMarks), round the crossing, none standing in front of another
 * (tests/venicePlan.test.ts); the first the nearest to THE FRONT ('2'). In 3.3, and in the church
 * at the end of 3.4.
 */
const CROWD = M.CROWD;

/** A walk's objective done with: off the HUD while the scene goes on without one. */
const DONE = () => objective('');

/**
 * The marshal at the landing (lido), L.MARSHAL: he and the Doge wait there. Zampano hands him the
 * bowl from in front of him, the landing's start S (30 px below him on screen): reaching the
 * marshal's own spot from the camp, up-screen, left him behind the marshal, hidden.
 */
const THE_MARSHAL = { reach: 'S', radius: 0.6, label: 'THE MARSHAL' };

/**
 * 3.2's errand: the fares over the whole island, the Venetian toughs, the island dogs and
 * Bagnaskiz's toll (ADAPTATION). Exported for tests/errand.test.ts.
 */
export const FARES_ERRAND: ErrandDef = {
  objective: 'ROUND ONE: EVERY PILGRIM ON THE ISLAND PAYS HIS FARE',
  counter: 'FARES',
  seed: 32,
  kit: 'surcoat',
  things: [
    // The camp's two battalions; the second's (Bagnaskiz's beat); anywhere on the island.
    { sprite: 'coin', kind: 'coin', label: 'A PILGRIM: WHAT HE HAS', count: 14, area: { x: 24, y: 11, w: 45, h: 23 } },
    { sprite: 'coin', kind: 'coin', label: 'A SQUIRE: HALF HIS WAGES', count: 8, area: { x: 55, y: 13, w: 9, h: 10 } },
    { sprite: 'coin', kind: 'coin', label: 'A PILGRIM: HIS LAST DENIER', count: 8 },
  ],
  need: 26,
  foes: [
    // By the landing; Bagnaskiz in the second battalion; the first lane; the dunes; the empty pitches.
    { who: 'venetian', at: { x: 38.5, y: 31.0 } },
    { who: 'bagnaskiz', at: { x: 59.5, y: 16.5 }, toll: true },
    { who: 'venetian', at: { x: 25.5, y: 19.5 } },
    { who: 'hound', at: { x: 30.5, y: 9.0 } },
    { who: 'hound', at: { x: 60.5, y: 9.0 } },
    { who: 'hound', at: { x: 67.5, y: 20.5 } },
  ],
  fight: { hp: 1, speed: 1.3, health: 6, routLines: ['MAD DOG OF THE PILGRIMS!', 'THE DOGE WILL HEAR OF THIS!', 'KEEP YOUR FARES, THEN!', 'YIP! YIP!'] },
};

/**
 * Level 3 — Venice, summer 1202: the price of passage. The fleet is ready and the army is not:
 * fewer men came than the ships were built for, and the debt follows them onto the island.
 * Villehardouin supplies the contract (he signed it); Clari supplies its lived consequences
 * (the collections, the island, "no one knew the plan except the leaders").
 */
export const CH3: ChapterDef = {
  number: 3,
  title: CHAPTER_TITLES[2],
  intro: 'VENICE, SUMMER 1202. THE VENETIANS HAVE KEPT THEIR WORD: THE FLEET IS BUILT, EVERY PLANK OF IT. NOW THE PILGRIMS HAVE TO KEEP THEIRS.',
  cast: "SBRIMBRULON AS PIERRE D'AMIENS; BAGNASKIZ AS THE MARSHAL, VILLEHARDOUIN; AN OLD, BLIND, VERY SHREWD DOG AS THE DOGE, ENRICO DANDOLO",
  theme: 'venice',
  music: 'level3',
  // The bullies in costume at the treats, in turn (story/walk/forage.ts).
  raiders: [JACK_AT_THE_TREATS, WATSON_AT_THE_TREATS],
  professor: {
    text: 'THIRTY-FOUR THOUSAND STILL OWED, SAYS THE MARSHAL. THIRTY-SIX, SAYS CLARI. TWO THOUSAND MARKS APART, AND BOTH OF THEM WERE COUNTING. ON THE ISLAND THE NUMBER THAT MATTERED WAS HOW MUCH BREAD CAME OVER.',
  },
  subLevels: [
    {
      id: '3.1',
      title: 'Look at those ships',
      happens:
        'THROUGH VENICE TO THE QUAY, BEHIND PIERRE. A BELL IS CLANGING SOMEWHERE, AND ZAMPANO KNOWS THAT SOUND. LOOK AT THE SHIPS: THE GREAT SHIPS, THE GALLEYS, THE TRANSPORTS WITH A DOOR IN THE SIDE FOR THE HORSES. WHAT HE LOOKS AT WITH WONDER GOES INTO A BOOK. THEN PIERRE WILL ASK HIM TO TURN AROUND.',
      source:
        "CLARI XI (MUNRO): FAR FEWER CAME THAN THE FLEET WAS BUILT FOR (HIS FIGURE, ABOUT 1,000 KNIGHTS, IS A CLAIM; THE TREATY WAS FOR 4,500, VILLEHARDOUIN PP. 6-7). CLARI 13: EACH HIGH MAN HAS 'HIS OWN TRANSPORT TO CARRY HIS HORSES'. VILLEHARDOUIN PP. 13-16: MANY SAILED FROM OTHER PORTS. THE DOOR IN THE TRANSPORT'S SIDE AND THE BELL THAT CLANGS LIKE THE BOWL ARE ADAPTATION, AND SO IS THE WAY THROUGH THE CAMPI TO THE QUAY. THE SQUEAKING PULLEY ON THE PIER (THE ONE-DOG BAND) IS ADAPTATION.",
      script: () => {
        // The One-Dog Band: a squeaking pulley on the tip of the last pier of the Molo ('8'), beside
        // the great ships, off Pierre's way (ADAPTATION). Played with LOOK or BARK beside it, in the
        // walk after his; never needed.
        let PULLEY: Point = { x: 0, y: 0 };
        let pulley: BandThing | null = null;
        const squeak = bandSpot({
          id: 'squeak-pulley',
          at: () => PULLEY,
          hint: 'SOMETHING ON THE PIER SQUEAKS',
          thing: () => pulley,
          play: (ctx) => {
            ctx.player.startAction('sniff', 0.7);
            pulley?.strike();
            playInstrument(ctx, 'squeak-pulley');
            ctx.say('EE-YIK!', PULLEY, '#e0c890');
          },
        });
        return [
        call((ctx) => {
          ctx.setStage('venice', { at: 'S' });
          ctx.addActor('sbrim', 'sbrimbrulonKnight', { x: ctx.marker('S').x - 0.8, y: ctx.marker('S').y - 0.6 }, { kind: 'idle', face: 'player' });
          PULLEY = ctx.marker('8');
          pulley = placeThing(ctx, 'pulley', PULLEY);
        }),
        say('sbrimbrulon', 'STAY BEHIND ME, LITTLE ONE. AND LOOK AT THOSE SHIPS: THE RICH SHIPS, THE GREAT DROMONS, THE UISSIERS THAT CARRY THE HORSES, AND THE GALLEYS.'),
        followLeader({
          objective: 'WALK THROUGH VENICE BEHIND PIERRE',
          leader: 'sbrim',
          // Inland from the squero: Campo Bragora, the calle to San Zaccaria, the canons' yard behind
          // the church, the Piazza, the Piazzetta, then the Molo ('7'), where the fleet is moored.
          path: [...VENICE_PLACES.LEAD, '7'],
          onReach: (ctx, k) => {
            const lines: Record<number, string> = { 1: 'HALF A LOAF TODAY. THE COOK SAYS TOMORROW TOO.', 10: 'THEY BUILT IT ALL FOR US. EVERY PLANK.', 11: 'WE WAIT HERE UNTIL WE ARE TOLD.' };
            const s = ctx.actor('sbrim');
            if (lines[k]) ctx.say(lines[k]!, { x: s.gx, y: s.gy }, C.cyan);
          },
          // A bell somewhere, heard rather than seen until the campanile comes into view (ADAPTATION).
          onUpdate: (ctx, w, dt) => {
            w.data.t = ((w.data.t as number) ?? 0) + dt;
            if ((w.data.t as number) > STORY.BELL_EVERY) {
              w.data.t = 0;
              ctx.game.audio.play('clang');
              ctx.say('CLONG.', { x: ctx.player.gx, y: ctx.player.gy }, '#c8d0ff');
            }
          },
        }),
        // From here on Pierre keeps beside him, so what he says next is said at his side.
        call((ctx) => ctx.actor('sbrim').setBehavior({ kind: 'follow', target: ctx.player, distance: 1.6, speed: 2.4, trail: true })),
        walk({
          objective: 'LOOK AT THE SHIPS',
          action: 'LOOK',
          pickups: [
            { at: '1', kind: 'marvel', label: 'THE HORSE TRANSPORTS', text: 'THE UISSIERS. A DOOR IN THE SIDE. THE HORSES WALK IN; ONE DAY THE KNIGHTS WILL RIDE OUT OF IT', effects: { marvel: 'THE HORSE TRANSPORTS', sentiment: 3 } },
            { at: '2', kind: 'marvel', label: 'THE GALLEYS', text: 'LONG, LOW AND ALL OARS', effects: { marvel: 'THE GALLEYS', sentiment: 3 } },
            { at: '3', kind: 'marvel', label: 'THE GREAT SHIPS', text: 'TALLER THAN THE CHURCH AT HOME', effects: { marvel: 'THE GREAT SHIPS', sentiment: 3 } },
          ],
          onAction: (ctx) => ctx.say('OOOH.', { x: ctx.player.gx, y: ctx.player.gy }, C.yellow),
          ...squeak,
        }),
        DONE(),
        fx({ item: 'THE WONDERS BOOK' }),
        card('WONDERS BOOK', 'HIS BOOK OF MARVELS IS OPEN. EVERYTHING HE LOOKS AT GOES IN.', { color: C.yellow, seconds: 2.2 }),
        say('sbrimbrulon', 'NOW TURN AROUND. COUNT THE EMPTY BERTHS.'),
        walk({
          objective: 'COUNT THE EMPTY BERTHS',
          // Back east along the riva, over the bridges, to the berths of the Castello shore.
          pickups: [
            { at: '4', kind: 'spot', label: 'AN EMPTY BERTH' },
            { at: '5', kind: 'spot', label: 'ANOTHER EMPTY BERTH' },
            { at: '6', kind: 'spot', label: 'EMPTY, EMPTY, EMPTY' },
          ],
        }),
        DONE(),
        card('EVERY SHIP', 'AND ALMOST NONE OF THE MEN WHO WERE SUPPOSED TO PAY FOR THEM', { color: C.orange, seconds: 2.6 }),
        say('zampano', 'THERE WERE SHIPS, AND THEY WERE TALLER THAN THE CHURCH.', { remembered: true }),
        ];
      },
    },
    {
      id: '3.2',
      title: 'The price of passage',
      happens:
        "THE MARSHAL EXPLAINS THE CONTRACT HE SIGNED: SO MUCH A HORSE, SO MUCH A MAN, 85,000 MARKS. NOT ENOUGH MEN CAME TO PAY IT. TAKE THE COLLECTING BOWL ROUND TWICE. FIRST THE PILGRIMS, TENT BY TENT ACROSS THE WHOLE ISLAND, PAST VENETIAN TOUGHS WHO SAY THE MONEY IS VENICE'S ALREADY, ISLAND DOGS WHO WANT ANYTHING THAT SHINES, AND BAGNASKIZ, WHO WANTS HIS TOLL. THEN THE GREAT LORDS AND THEIR PLATE. KEEP COUNT. THE MARSHAL IS KEEPING HIS OWN.",
      source:
        'VILLEHARDOUIN PP. 6-7 (THE TREATY: 4 MARKS A HORSE, 2 A MAN, 85,000 MARKS) AND PP. 15-16 (MORE THAN HALF MISSING; THE RICH GIVE THEIR PLATE; 34,000 STILL OWED). CLARI XI-XII (MUNRO): 50,000 STILL DUE AFTER THE FIRST COLLECTION, 36,000 AFTER THE SECOND. THE SCENE KEEPS BOTH COUNTS. THE CAMP ON THE ISLE OF SAINT NICHOLAS: CLARI 10-13 (SEE 3.4); VILLEHARDOUIN PP. 13-14: THE PILGRIMS ARE LODGED ON THE ISLAND OF SAINT NICHOLAS. THE MARKET ON THE ISLAND IS ADAPTATION. THE FARES GATHERED OVER THE WHOLE ISLAND, THE EMPTY PITCHES, THE VENETIAN TOUGHS AND THE ISLAND DOGS ARE ADAPTATION. BAGNASKIZ AND HIS TOLL IN THE ERRAND ARE ADAPTATION.',
      script: () => [
        call((ctx) => {
          ctx.setStage('lido');
          ctx.addActor('marshal', 'bagnaskizMarshal', L.MARSHAL, { kind: 'idle', face: 'player' });
        }),
        say('marshal', 'I SIGNED IT MYSELF. FOUR MARKS A HORSE, TWO A MAN, FOOD FOR NINE MONTHS. EIGHTY-FIVE THOUSAND MARKS. WE PROMISED THE WHOLE ARMY WOULD COME.'),
        say('marshal', 'A MARK IS NOT A COIN, LITTLE KNIGHT. IT IS A WEIGHT OF SILVER. AND WHATEVER WE WIN, WE SHARE HALF AND HALF WITH VENICE, AS LONG AS OUR COMPANY LASTS.'),
        say('marshal', 'THE WHOLE ARMY DID NOT COME. TAKE THE BOWL AROUND.'),
        carry('COLLECTING BOWL'),
        walk({ objective: 'ROUND ONE: THE PILGRIMS PAY THEIR FARES', pickups: tents(['1', '2', '3', '4', '5', '6'], 'A PILGRIM', () => 'WHAT HE HAS') }),
        walk({ objective: 'SHOW THE MARSHAL THE BOWL', goal: THE_MARSHAL }),
        DONE(),
        say('marshal', 'SIX TENTS. THE WHOLE ISLAND IS CAMP, FROM THE LAGOON TO THE SEA, AND EVERY PILGRIM ON IT OWES HIS FARE. GO ROUND ALL OF IT.'),
        // The fares of the whole camp (an errand, the Green Zone's treats and bully): ADAPTATION.
        card('THE ISLAND OF SAINT NICHOLAS', 'WHAT CAME OF THE ARMY IS CAMPED ON IT, TENT BY TENT. SOME PITCHES STAND EMPTY.', { color: C.yellow, seconds: 2.6 }),
        // The same island from San Nicolo's precinct: the marshal stays at the landing.
        call((ctx) => {
          ctx.setStage('lido', { at: L.NICOLO, face: 'SE' });
          ctx.addActor('pierre', 'sbrimbrulonKnight', L.PIERRE_NICOLO, { kind: 'idle', face: 'player' });
        }),
        carry('COLLECTING BOWL'),
        say('sbrimbrulon', "THE DOGE HAS MEN ON THE ISLAND, LITTLE ONE. THEY SAY THE FARES ARE VENICE'S ALREADY, AND THEY DO NOT WAIT FOR THE COUNT. AND THE ISLAND DOGS CARRY OFF ANYTHING THAT SHINES."),
        say('voice', 'AMONG THE ISLAND DOGS, THE PUG AGAIN. THIS BOWL IS FOR COINS. HE DOES NOT MIND WHAT IS IN A BOWL.'),
        errand(FARES_ERRAND),
        DONE(),
        card('50,000 STILL OWED', "BY CLARI'S COUNT", { color: C.red, seconds: 2.2 }),
        call((ctx) => {
          ctx.setStage('lido');
          ctx.addActor('marshal', 'bagnaskizMarshal', L.MARSHAL, { kind: 'idle', face: 'player' });
          ctx.addActor('pierre', 'sbrimbrulonKnight', '0', { kind: 'idle', face: 'player' });
        }),
        say('sbrimbrulon', 'A FULL BOWL, AND NOT HALF OF WHAT WE OWE. THE MEN WHO DID NOT COME DO NOT PAY.'),
        carry('COLLECTING BOWL'),
        say('marshal', 'AGAIN. THIS TIME THE GREAT LORDS. THEIR PLATE, THEIR CUPS, WHATEVER SHINES.'),
        walk({ objective: 'ROUND TWO: THE GREAT LORDS GIVE UP THEIR PLATE', pickups: tents(L.LORD, 'A LORD', (k) => `${['HIS CUPS', 'HIS PLATE', 'HIS SPURS', 'HIS BELT', 'HIS RINGS'][k]}`) }),
        card('36,000 STILL OWED', "BY CLARI'S COUNT", { color: C.red, seconds: 2.2 }),
        walk({ objective: 'HAND THE BOWL TO THE MARSHAL', goal: THE_MARSHAL }),
        DONE(),
        dropCarried(),
        say('marshal', 'THIRTY-FOUR THOUSAND STILL OWED.'),
        say('zampano', 'I COUNTED THIRTY-SIX.'),
        say('marshal', 'THEN ONE OF US IS WRONG, AND IT IS NOT THE ONE WHO SIGNED. THIS IS THE FAULT OF THE MEN WHO SAILED FROM OTHER PORTS.'),
        fx({ flags: { shortfall: 36000 } }),
        say('zampano', 'THERE WAS A BOWL, AND IT WAS ALWAYS EMPTY.', { remembered: true }),
      ],
    },
    {
      id: '3.3',
      title: 'The art of weeping',
      happens:
        "HOW DID SIX ENVOYS WITH NO MONEY GET A FLEET? THE MARSHAL TELLS IT: SAINT MARK'S, 1201. ZAMPANO WAS NOT THERE, SO HE PLAYS IT AS HE IS TOLD IT. TAKE THE MARSHAL'S PLACE AT THE FRONT, KNEEL, WAIT UNTIL THE CHURCH FALLS QUIET, THEN WEEP. WEEPING IS AN ART, AND IT IS CATCHING.",
      source:
        "VILLEHARDOUIN PP. 7-8: THE ENVOYS ASK THE COUNCIL, THEN THE PEOPLE AT SAINT MARK'S, 1201; 'THE SIX ENVOYS KNELT AT THE FEET OF THE PEOPLE, WEEPING MANY TEARS' (P. 8). PLAYED AS THE MARSHAL'S RECOLLECTION, NOT AS SOMETHING ZAMPANO SAW; THE CHANT, THE CROWD'S NOISE AND THE SPREADING TEARS ARE ADAPTATION.",
      script: () => {
        let moved = 0;
        let spreadT = 0;
        return [
          card('SAINT MARK\'S, 1201', 'THE MARSHAL REMEMBERS. ZAMPANO WAS NOT THERE.', { color: '#f0d8a0', seconds: 2.4 }),
          call((ctx) => {
            // Inside Saint Mark's, among the envoys at the crossing, the altar up-right (NE).
            ctx.setStage('stMarks', { at: 'S' });
            ctx.addActor('marshal', 'bagnaskizMarshal', '7', { kind: 'idle', face: 'NE' });
            ctx.addActor('e1', 'knight', M.ENVOY1, { kind: 'idle', face: 'NE' });
            ctx.addActor('e2', 'knight', M.ENVOY2, { kind: 'idle', face: 'NE' });
            CROWD.forEach((m, k) => ctx.addActor(`v${k}`, 'venetian', m, { kind: 'idle', face: 'player' }));
            ctx.addActor('cantor', 'venetian', '4', { kind: 'idle', face: 'S' });
          }),
          say('marshal', 'I WAS AT THE FRONT. WE HAD NO MONEY, ONLY OUR CASE: OUTREMER, AND JERUSALEM IN THRALL TO THE TURKS. YOU TELL IT. TAKE MY PLACE.'),
          walk({ objective: 'TAKE HIS PLACE AT THE FRONT OF THE ENVOYS', goal: { reach: '2', label: 'THE FRONT' }, forage: false }),
          lullWalk({
            objective: 'KNEEL. WAIT UNTIL THE CHURCH FALLS QUIET, THEN WEEP',
            action: 'WEEP',
            source: 'cantor',
            stand: '2',
            range: 2.5,
            noise: ['KYRIE ELEISON!', 'THE DOGE! THE DOGE!', 'MAKE WAY!', 'MURMUR, MURMUR...'],
            noiseLabel: 'THE CROWD',
            drowned: 'A SOB UNDER A CHANT GETS LOST. WAIT',
            actText: '(HE KNEELS AND WEEPS) PITY FOR JERUSALEM, IN THRALL TO THE TURKS!',
            need: 2,
            onGood: (ctx, _w, n) => {
              ctx.apply({ sentiment: 5 });
              if (n === 1) {
                moved = 1;
                const v = ctx.actor('v0');
                v.emote('hurt', 1);
                ctx.say('SOB...', { x: v.gx, y: v.gy }, C.cyan);
                ctx.notice('THE FIRST VENETIAN IS MOVED. HIS NEIGHBOUR LOOKS AT HIM', C.cyan);
              } else moved = CROWD.length;
            },
            onUpdate: (ctx, _w, dt) => {
              spreadT -= dt;
              if (spreadT > 0 || moved < 1) return;
              spreadT = 0.5;
              for (let k = 0; k < Math.min(moved, CROWD.length); k++) {
                const v = ctx.actors.get(`v${k}`);
                if (v && Math.random() < 0.5) ctx.say(k % 2 ? 'SOB!' : 'YES!', { x: v.gx, y: v.gy }, C.cyan);
              }
            },
            forage: false,
          }),
          DONE(),
          card('YES! YES!', 'THE WHOLE CHURCH ANSWERS', { color: C.cyan, seconds: 2.2 }),
          fx({ flags: { weptWell: true } }),
          say('marshal', 'THAT IS HOW IT WAS. THE SHIPS WERE PROMISED THAT DAY. SO WAS THE MONEY.'),
          card('THE ISLAND, 1202', 'THE MEMORY ENDS. THE BILL DOES NOT.', { color: '#9aa4c0', seconds: 2 }),
          say('zampano', "I WAS WEEPING VERY WELL, IN SOMEBODY ELSE'S STORY.", { remembered: true }),
        ];
      },
    },
    {
      id: '3.4',
      title: 'Nobody leaves the Lido',
      happens:
        "THE DOGE WANTS HIS MONEY, AND UNTIL HE HAS IT THE ARMY STAYS ON THE ISLAND. HE THREATENS THE BREAD; HIS BOATMEN UNLOAD IT ALL THE SAME. AT THE LANDING, BRING BISCUIT, BREAD AND WATER FOR PIERRE'S MEN, PAST BOATMEN WHO WANT IT BACK AND THE HUNGRY DOGS OF THE ISLAND. THEN FOLLOW A BREAD SELLER, UNSEEN, TO THE COUNCIL AWNING, AND LISTEN. THE LEADERS ARE DECIDING SOMETHING, AND THEY ARE DECIDING IT QUIETLY.",
      source:
        "CLARI 10-13 (DEREMILITARI; XI-XIII IN MUNRO): THE ISLE OF SAINT NICHOLAS; THE DOGE DEMANDS THE SUM PROMISED AND THREATENS THE FOOD, WHICH STILL ARRIVES; THE DEBT TO BE PAID FROM CONQUESTS; WINTER; ZARA; 'NO ONE IN THE ARMY KNEW THIS PLAN, EXCEPT THE LEADERS'. VILLEHARDOUIN PP. 16-17: ZARA, HELD BY THE KING OF HUNGARY; THE DOGE TAKES THE CROSS AT SAINT MARK'S, SEWN ON 'A GREAT COTTON HAT' (P. 17): ON A SUNDAY HE SPEAKS TO THE PEOPLE FROM THE READING-DESK, THEN TAKES THE CROSS IN THE CHURCH (PP. 16-17). WHERE THE AMBO STANDS IN THE CHURCH IS CONJECTURE. THE MARKET ON THE ISLAND IS ADAPTATION. THE LANDING, THE SHIP'S BISCUIT, BREAD AND WATER CARRIED FROM THE BOATS, THE BOATMEN AND THE DOGS ARE ADAPTATION. SO IS THE BREAD SELLER FOLLOWED UNSEEN TO THE COUNCIL, WHO WAITS FOR THE GUARD TO TURN HIS BACK.",
      script: () => {
        let listen = 0;
        return [
          call((ctx) => {
            ctx.setStage('lido');
            ctx.addActor('doge', 'doge', L.MARSHAL, { kind: 'idle', face: 'player' });
          }),
          say('doge', 'YOU ORDERED SHIPS FOR AN ARMY. I BUILT THEM. FOR A YEAR AND A HALF NO MERCHANT OF MINE HAS TRADED. NOW PAY WHAT YOU PROMISED.'),
          say('doge', 'AND UNTIL YOU PAY, NOT A LOAF CROSSES THE LAGOON.'),
          say('voice', 'NOBODY LEAVES THE ISLAND. THE CAMP COUNTS ITS BREAD.'),
          // The food the Doge threatens, which still arrives (an errand, the Green Zone's treats and bully): ADAPTATION.
          card('THE LANDING', 'THE BOATS COME ALL THE SAME. ON THE LAGOON SIDE THEY UNLOAD BISCUIT, BREAD AND WATER, AND THE WHOLE ISLAND IS HUNGRY.', { color: C.yellow, seconds: 2.6 }),
          // The Venetians' market by the boats' jetty, at the island's south end.
          call((ctx) => {
            ctx.setStage('lido', { at: L.MARKET, face: 'E' });
            ctx.addActor('pierre', 'sbrimbrulonKnight', L.PIERRE_MARKET, { kind: 'idle', face: 'player' });
          }),
          say('sbrimbrulon', 'THE DOGE SAYS NO BREAD, AND HIS BOATMEN UNLOAD IT ANYWAY. UNPAID, THEY WILL TAKE IT BACK IF THEY CAN. THE DOGS OF THE ISLAND ARE HUNGRY TOO. BRING WHAT YOU CAN TO OUR TENTS, LITTLE ONE.'),
          errand({
            objective: "BRING THE BOATS' FOOD FOR PIERRE'S MEN",
            counter: 'FOOD',
            seed: 34,
            kit: 'lance',
            things: [
              // Ship's biscuit along the shore and its jetties; bread at the market and the boats'
              // jetty; water from the monks' well in San Nicolo's precinct.
              { sprite: 'biscuit', label: "SHIP'S BISCUIT", count: 8, area: { x: 28, y: 30, w: 22, h: 10 } },
              { sprite: 'loaf', label: 'A LOAF', count: 6, area: { x: 51, y: 28, w: 14, h: 11 } },
              { sprite: 'waterskin', label: 'A WATER SKIN', count: 4, area: { x: 9, y: 13, w: 14, h: 18 } },
            ],
            need: 16,
            foes: [
              // On the boats' jetty, on the lords' jetty, in the precinct, in the first battalion.
              { who: 'venetian', at: { x: 58.5, y: 36.5 } },
              { who: 'venetian', at: { x: 31.5, y: 32.5 } },
              { who: 'hound', at: { x: 20.5, y: 25.5 } },
              { who: 'hound', at: { x: 47.5, y: 24.5 } },
            ],
            fight: { hp: 1, speed: 1.3, health: 6, routLines: ['NO MONEY, NO BREAD!', 'TAKE IT, THEN, AND PAY!', 'MAD DOG OF THE PILGRIMS!', 'YIP! YIP!'] },
          }),
          DONE(),
          call((ctx) => {
            ctx.setStage('lido', { at: L.MARKET });
            ctx.addActor('seller', 'venetian', '9', { kind: 'idle', face: 'player' });
            const g = ctx.addActor('g1', 'knight', L.GUARD_A, patrol(ctx, [L.GUARD_A, L.GUARD_B], 1, 1.2));
            g.sight = { range: 3, halfAngle: 0.5 };
            ctx.addActor('pierre', 'sbrimbrulonKnight', L.PIERRE_MARKET, { kind: 'idle', face: 'player' });
          }),
          say('sbrimbrulon', 'HALF A LOAF TODAY. TOMORROW TOO. AND STILL NOBODY LEAVES THE ISLAND.'),
          say('voice', 'A BREAD SELLER SLIPS PAST THE TENTS. HE KNOWS WHERE THE LEADERS SIT.'),
          followLeader({
            objective: 'FOLLOW THE BREAD SELLER TO THE COUNCIL AWNING',
            leader: 'seller',
            // From the market up the camp's road, across the guard's beat, to the council awning. He
            // knows the guard's beat: he waits on the road for him to turn his back, then crosses
            // (`waitForGuards`). Seen, Zampano goes back to the last checkpoint the seller passed,
            // the seller waiting there for him (`checkpoints`). ADAPTATION.
            path: ['9', ...L.SEL, '8'],
            speed: 1.8,
            caught: 'restart',
            caughtText: 'A GUARD SAW YOU',
            checkpoints: true,
            waitForGuards: true,
          }),
          DONE(),
          call((ctx) => {
            ctx.actor('seller').setBehavior({ kind: 'goto', to: L.SELLER_AWAY, speed: 2 });
            ctx.addActor('council1', 'doge', L.COUNCIL_DOGE, { kind: 'idle', face: 'SW' });
            ctx.addActor('council2', 'bagnaskizMarshal', L.COUNCIL_MARSHAL, { kind: 'idle', face: 'W' });
          }),
          walk({
            objective: 'OVERHEAR THE COUNCIL (STAY CLOSE)',
            pilot: (ctx) => ({ target: ctx.marker('8'), hold: true }),
            onUpdate: (ctx, w, dt) => {
              const close = distTo(ctx, ctx.marker('8')) < 1.8;
              if (close) listen += dt;
              ctx.hud.setMode({ label: close ? 'LISTENING...' : 'GET CLOSE TO THE AWNING', value: listen / 5, color: 0xffe23a });
              if (close && Math.random() < dt * 0.8) ctx.say(['...THE DEBT...', '...WINTER...', '...THE KING OF HUNGARY...', '...ZARA...'][Math.floor(listen) % 4]!, ctx.marker('8'), '#f0d8a0');
              if (listen >= 5) w.complete = true;
            },
          }),
          DONE(),
          card('ZARA', '"WINTER IS COMING. HELP US TAKE BACK ZARA, AND THE DEBT CAN WAIT."', { color: C.orange }),
          fx({ flags: { zaraDeal: true } }),
          card('', 'NOBODY IN THE ARMY KNOWS THE PLAN, EXCEPT THE LEADERS', { color: '#9aa4c0', seconds: 2.4 }),
          // The plank runs from the jetty over its stub ('7') to the Doge's galley, up-left on screen.
          walk({ objective: 'BACK TO THE GANGPLANK', goal: { reach: '7', label: 'GANGPLANK', landmark: { style: 'gangplank', orientation: 'NW' } } }),
          DONE(),
          card("SAINT MARK'S", 'ON A SUNDAY THE OLD, BLIND DOGE TAKES THE CROSS, SEWN ON HIS GREAT COTTON HAT', { color: '#f0d8a0', seconds: 2.4 }),
          // In the church, before the ambo the Doge speaks from (stMarks '0'), the people round the
          // crossing as in 3.3 (none in front of the Doge: tests/venicePlan.test.ts).
          call((ctx) => {
            ctx.setStage('stMarks', { at: '2', face: 'SE' });
            ctx.addActor('doge2', 'doge', '0', { kind: 'idle', face: 'player' });
            CROWD.forEach((p, k) => ctx.addActor(`v${k}`, 'venetian', p, { kind: 'idle', face: 'player' }));
          }),
          say('doge', 'I AM OLD AND I CANNOT SEE. I WILL COME WITH YOU. SOMEBODY HAS TO STEER.'),
          say('zampano', 'WHERE ARE THE TURKS?'),
          say('voice', 'FIRST ZARA.', { remembered: true }),
        ];
      },
    },
  ],
};
